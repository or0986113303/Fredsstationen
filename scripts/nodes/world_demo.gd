class_name WorldDemo
extends Node2D
## The joined maps demo: loads the world, owns the WorldEngine, turns input actions and mouse
## clicks into engine calls through Targeting (the shared selection) and shows the HUD (turn, map
## name and, with combat, health, the attack keys and the combat line; with a catalog, stamina and
## the skills). Contracts: specs/002-linked-maps/contracts/input-and-hud.md,
## specs/003-turn-based-combat/contracts/input-and-hud.md and
## specs/007-data-layer/contracts/view-and-input.md.

## Labels shown only when the world has combat data.
const COMBAT_LABELS: Array[String] = [
	"HealthLabel", "CombatLabel", "AttackKeyLabel", "AutoTargetLabel", "CombatKeysLabel"
]
## Labels shown only when the combat data comes from a catalog (Spec 007).
const CATALOG_LABELS: Array[String] = ["StaminaLabel", "SkillList", "SkillKeysLabel"]
## The translation key of each refusal reason (SkillTurn.Refusal).
const REFUSAL_KEYS := {
	SkillTurn.Refusal.COOLDOWN: "skill.refused.cooldown",
	SkillTurn.Refusal.STAMINA: "skill.refused.stamina",
	SkillTurn.Refusal.FULL_HEALTH: "skill.refused.full_health",
	SkillTurn.Refusal.NO_TARGET: "skill.refused.no_target",
}

@export var world: WorldResource
## Seconds a move key is held before it repeats.
@export var repeat_delay: float = 0.25
## Seconds between repeats while the key stays held.
@export var repeat_interval: float = 0.12

## Null when the world is invalid.
var world_engine: WorldEngine
## The selection and the auto-targeting switch; the switch is kept across a restart.
var targeting := Targeting.new()

var _input := TurnInput.new()
var _shown_map: int = -1
## The first left click of the frame waits for _process and is applied only when no key action
## came in the same frame (one action per frame).
var _click_pending := false
var _clicked_cell := Vector2i(-1, -1)
## The text of the last refused skill use, shown in the combat line until the next input.
var _refusal_text := ""

@onready var _inventory: InventoryPanel = $Hud/InventoryPanel
@onready var _map_view: MapView = $MapView
@onready var _turn_label: Label = $Hud/TurnLabel
@onready var _map_label: Label = $Hud/MapLabel
@onready var _error_label: Label = $Hud/ErrorLabel
@onready var _health_label: Label = $Hud/HealthLabel
@onready var _combat_label: Label = $Hud/CombatLabel
@onready var _attack_key_label: Label = $Hud/AttackKeyLabel
@onready var _auto_target_label: Label = $Hud/AutoTargetLabel
@onready var _stamina_label: Label = $Hud/StaminaLabel
@onready var _skill_list: Label = $Hud/SkillList
@onready var _catalog_screen: CatalogScreen = $Hud/CatalogScreen


func _ready() -> void:
	var result := WorldParser.parse(world if world != null else WorldResource.new())
	for message in result.warnings:
		push_warning("World data: %s" % message)
	_show_combat_hud(result.world != null and result.world.combat != null)
	_show_catalog_hud(result.world != null and result.world.catalog != null)
	if not result.errors.is_empty():
		for message in result.errors:
			push_error("World data: %s" % message)
		_error_label.visible = true
		_map_view.visible = false
		_turn_label.visible = false
		_map_label.visible = false
		return
	world_engine = WorldEngine.new(result.world)
	world_engine.state_changed.connect(_on_state_changed)
	_on_state_changed()
	_center_map()


## The display name of the first key bound to action in the InputMap ("F", "T"), or "" when
## none; read on every HUD update, so a rebinding needs no text change.
static func key_of(action: StringName) -> String:
	if not InputMap.has_action(action):
		return ""
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return (event as InputEventKey).as_text_physical_keycode()
	return ""


## Whether the catalog screen is open (Spec 007).
func catalog_open() -> bool:
	return _catalog_screen.visible


## Applies one action at once; returns whether the game state changed (a change of the selection
## or of the switch alone returns false). While the catalog screen is open every action goes to it
## and nothing else changes (specs/007-data-layer/contracts/view-and-input.md).
func handle_action(action: StringName) -> bool:
	if world_engine == null:
		return false
	if catalog_open():
		_catalog_screen.handle_action(action)
		return false
	if _inventory.visible:
		_input.stop()
		return _inventory.handle_action(action)
	if action == &"toggle_inventory" or action == &"toggle_pickup":
		if world_engine.state.inventory != null and not world_engine.state.is_defeated():
			_refusal_text = ""
			_update_combat_hud()
			_input.stop()
			_click_pending = false
			_inventory.open(world_engine, action == &"toggle_pickup")
		return false
	if action == &"toggle_catalog":
		# C is an input too: a shown refusal ends here (view-and-input.md).
		_refusal_text = ""
		if world_engine.world.combat != null:
			_update_combat_hud()
		_open_catalog()
		return false
	_refusal_text = ""
	var command := targeting.handle(
		action, world_engine.enemy_ids, world_engine.skills.check_numbered
	)
	if command.kind == &"refused":
		_refusal_text = _refusal(command.attack_id, command.refusal)
	var changed := _apply(command)
	if not changed:
		_show_map()
		_update_combat_hud()
	return changed


## Applies a left click on cell (a map cell, or (-1, -1) outside the map): selects the enemy there,
## or clears the selection on a cell without one. A click never changes the game state, so this
## always returns false. Ignored in a world without combat.
func handle_click(cell: Vector2i) -> bool:
	if (
		world_engine == null
		or world_engine.world.combat == null
		or catalog_open()
		or _inventory.visible
	):
		return false
	targeting.click(world_engine.enemy_at(cell))
	_refusal_text = ""
	_show_map()
	_update_combat_hud()
	return false


## Opens the catalog screen in a world with a catalog while the player is not defeated; a held move
## stops.
func _open_catalog() -> void:
	if world_engine.world.catalog == null or world_engine.state.is_defeated():
		return
	_input.stop()
	var shortcuts := {}
	var numbered := world_engine.skills.numbered()
	for index in numbered.size():
		var key := key_of(StringName("skill_%d" % (index + 1)))
		if not key.is_empty():
			shortcuts[numbered[index].id] = key
	_catalog_screen.open(world_engine.world.catalog, shortcuts)


func _apply(command: Dictionary) -> bool:
	match command.kind:
		&"move":
			return world_engine.try_move(command.direction)
		&"wait":
			return world_engine.wait()
		&"attack":
			if command.enemy == Targeting.NONE:
				return world_engine.attack(command.attack_id)
			return world_engine.attack(command.attack_id, world_engine.enemy_cell(command.enemy))
		&"restart":
			world_engine.reset()
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if _input.on_input(event):
		get_viewport().set_input_as_handled()
		return
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		if not _click_pending:
			var local := _map_view.make_input_local(button) as InputEventMouseButton
			_clicked_cell = _map_view.cell_at(local.position)
			_click_pending = true
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_input.repeat_delay = repeat_delay
	_input.repeat_interval = repeat_interval
	var action := _input.next_action(delta)
	var clicked := _click_pending
	_click_pending = false
	if action != TurnInput.NO_ACTION:
		handle_action(action)
	elif clicked:
		handle_click(_clicked_cell)


## After every turn and restart: a map change ends the selection (a pursuer on the crossed edge
## arrives with its id in the same turn); otherwise a defeated enemy's selection ends.
func _on_state_changed() -> void:
	var state := world_engine.state
	if state.current_map != _shown_map:
		targeting.clear()
		_shown_map = state.current_map
	else:
		targeting.keep_only(world_engine.enemy_ids())
	_show_map()
	_turn_label.text = tr("ui.hud.turn").format({"turn": state.turn})
	_map_label.text = tr(world_engine.world.maps[state.current_map].name_key)
	_update_combat_hud()


## Draws the current map with its actors, the enemy kinds, the outline of the selected enemy and,
## with vision, the fog (specs/005-field-of-view/contracts/view-and-input.md) and hostility
## (specs/006-enemy-ai/contracts/view.md).
func _show_map() -> void:
	var state := world_engine.state
	var layout := world_engine.world.maps[state.current_map].layout
	_map_view.piles.clear()
	if state.inventory != null:
		for key: Vector3i in state.inventory.ground:
			if key.z == state.current_map:
				_map_view.piles.append(Vector2i(key.x, key.y))
	_map_view.show_state(
		layout,
		state.current_view(),
		state.maps[state.current_map].kinds,
		world_engine.enemy_cell(targeting.selected),
		world_engine.cell_states(),
		state.maps[state.current_map].hostile
	)


func _update_combat_hud() -> void:
	var combat := world_engine.world.combat
	if combat == null:
		return
	var state := world_engine.state
	_health_label.text = (tr("ui.hud.health").format(
		{"health": maxi(state.player_health, 0), "max": combat.player.max_health}
	))
	_combat_label.text = _refusal_text if not _refusal_text.is_empty() else _combat_line(state)
	_attack_key_label.text = tr("ui.hud.attack_key").format({"key": key_of(&"attack_melee")})
	var on := tr("ui.hud.on" if targeting.auto_targeting else "ui.hud.off")
	_auto_target_label.text = (tr("ui.hud.auto_target").format(
		{"key": key_of(&"toggle_auto_target"), "state": on}
	))
	if world_engine.world.catalog != null:
		_update_skill_hud()


## Stamina and one line per numbered skill: key, name, cost and the turns still to wait.
func _update_skill_hud() -> void:
	var combat := world_engine.world.combat
	var state := world_engine.state
	_stamina_label.text = (tr("ui.hud.stamina").format(
		{"stamina": state.stamina, "max": combat.max_stamina}
	))
	var lines := PackedStringArray()
	var numbered := world_engine.skills.numbered()
	for index in numbered.size():
		var slot := StringName("skill_%d" % (index + 1))
		var skill := numbered[index]
		var turns := world_engine.skills.remaining(slot)
		var values := {
			"key": key_of(slot), "name": tr(skill.name_key), "cost": skill.cost, "turns": turns
		}
		lines.append(tr("ui.hud.skill_wait" if turns > 0 else "ui.hud.skill").format(values))
	_skill_list.text = "\n".join(lines)


## The text for a refused use of slot.
func _refusal(slot: StringName, refusal: SkillTurn.Refusal) -> String:
	var used := world_engine.skills.attack_in(slot)
	var values := {
		"name": tr(used.name_key) if used != null else "",
		"turns": world_engine.skills.remaining(slot),
	}
	return tr(REFUSAL_KEYS[refusal]).format(values)


## The outcomes of the last turn joined by two spaces, or the defeat line while defeated; outcomes
## on cells the player did not see are left out (Spec 007).
func _combat_line(state: WorldState) -> String:
	if state.is_defeated():
		return tr("combat.log.player_defeated")
	var parts := PackedStringArray()
	for outcome in state.outcomes:
		if outcome.seen:
			parts.append(_describe(outcome))
	return "  ".join(parts)


func _describe(outcome: AttackOutcome) -> String:
	var names := {"attacker": _name(outcome.attacker), "target": _name(outcome.target)}
	if outcome.attacker == AttackOutcome.PLAYER and outcome.target == AttackOutcome.PLAYER:
		names["healed"] = outcome.healed
		return tr("combat.log.heal").format(names)
	match outcome.reach:
		AttackOutcome.Reach.TOO_FAR:
			return tr("combat.log.too_far").format(names)
		AttackOutcome.Reach.BLOCKED:
			return tr("combat.log.blocked").format(names)
	if not outcome.hit:
		return tr("combat.log.miss").format(names)
	names["damage"] = outcome.damage
	var text := tr("combat.log.hit").format(names)
	if outcome.defeated and outcome.target != AttackOutcome.PLAYER:
		text += " " + tr("combat.log.defeated").format(names)
	return text


func _name(kind: int) -> String:
	var combat := world_engine.world.combat
	if kind == AttackOutcome.PLAYER:
		return tr(combat.player.name_key)
	return tr(combat.enemy_kinds[kind].name_key)


func _show_combat_hud(shown: bool) -> void:
	for label in COMBAT_LABELS:
		(get_node("Hud/%s" % label) as Label).visible = shown


func _show_catalog_hud(shown: bool) -> void:
	for label in CATALOG_LABELS:
		(get_node("Hud/%s" % label) as Label).visible = shown


## Every map has the same size, so the map is centered once.
func _center_map() -> void:
	var view_size := get_viewport_rect().size
	_map_view.position = ((view_size - _map_view.map_size()) / 2.0).floor()
