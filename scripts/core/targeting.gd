class_name Targeting
extends RefCounted
## The player's selection in the combat demo: one enemy id that every attack key acts on, and the
## auto-targeting switch. Turns input actions into commands for WorldEngine; a mouse click only
## selects. Behavior: specs/003-turn-based-combat/data-model.md "Targeting" (research.md R13), with
## the number keys of specs/007-data-layer/contracts/skill-engine.md "Targeting.handle".

## No enemy selected.
const NONE := -1
const DIRECTIONS := {
	&"move_up": Vector2i.UP,
	&"move_down": Vector2i.DOWN,
	&"move_left": Vector2i.LEFT,
	&"move_right": Vector2i.RIGHT,
}
const ATTACKS := {&"attack_melee": &"melee", &"fire": &"ranged"}
## The number key actions and their numbers (Spec 007); the action name is also the slot name.
const SKILL_KEYS := {
	&"skill_1": 1,
	&"skill_2": 2,
	&"skill_3": 3,
	&"skill_4": 4,
	&"skill_5": 5,
	&"skill_6": 6,
	&"skill_7": 7,
	&"skill_8": 8,
	&"skill_9": 9,
}

## The selected enemy's id (WorldEngine ids), or NONE.
var selected: int = NONE
## Auto-targeting on: an attack key with nothing selected selects the nearest enemy that attack
## can reach. A player setting: a restart of the world keeps it.
var auto_targeting: bool = false


## The command for one input action: {kind: none / move / wait / attack / restart / refused,
## direction, attack_id, enemy, refusal}. ranked.call(slot) returns WorldEngine.enemy_ids(slot) and
## is called only when the action needs it. check.call(number) is SkillTurn.check_numbered; without
## it the number keys do nothing. A refused command names the slot in attack_id.
func handle(action: StringName, ranked: Callable, check: Callable = Callable()) -> Dictionary:
	if DIRECTIONS.has(action):
		return _command(&"move", DIRECTIONS[action])
	if ATTACKS.has(action):
		return _use_attack(ATTACKS[action], ranked)
	if SKILL_KEYS.has(action):
		return _use_skill(action, SKILL_KEYS[action], ranked, check)
	match action:
		&"wait_turn":
			return _command(&"wait")
		&"restart":
			clear()
			return _command(&"restart")
		&"toggle_auto_target":
			auto_targeting = not auto_targeting
		&"cancel":
			clear()
		&"target_next":
			_select_next(ranked.call(&""))
	return _command(&"none")


## A mouse click on the enemy with enemy_id (NONE for an empty cell, a wall or outside the map):
## selects another enemy, keeps the selected one, clears on NONE. Never an attack.
func click(enemy_id: int) -> void:
	selected = enemy_id


## Clears the selection when its enemy is not in ids (defeated, or no longer on the current map).
func keep_only(ids: Array[int]) -> void:
	if not ids.has(selected):
		clear()


func clear() -> void:
	selected = NONE


## An attack key: the attack on the selected enemy; with nothing selected and auto-targeting on,
## selects the nearest enemy the attack can reach instead.
func _use_attack(attack_id: StringName, ranked: Callable) -> Dictionary:
	if selected != NONE:
		var command := _command(&"attack")
		command.attack_id = attack_id
		command.enemy = selected
		return command
	if auto_targeting:
		var ids: Array[int] = ranked.call(attack_id)
		if not ids.is_empty():
			selected = ids[0]
	return _command(&"none")


## A number key (research.md R9): the check comes first, so a refused use never changes the
## selection; a heal needs no target; a damage skill works like an attack key, and without any
## target it is refused for NO_TARGET.
func _use_skill(slot: StringName, number: int, ranked: Callable, check: Callable) -> Dictionary:
	var answer: Dictionary = check.call(number) if check.is_valid() else {"known": false}
	if not answer.known:
		return _command(&"none")
	if answer.refusal != SkillTurn.Refusal.NONE:
		return _refused(slot, answer.refusal)
	var command := _command(&"attack")
	command.attack_id = slot
	if not answer.needs_target:
		return command
	if selected == NONE and auto_targeting:
		var ids: Array[int] = ranked.call(slot)
		if not ids.is_empty():
			selected = ids[0]
			return _command(&"none")
	if selected == NONE:
		return _refused(slot, SkillTurn.Refusal.NO_TARGET)
	command.enemy = selected
	return command


static func _refused(slot: StringName, refusal: SkillTurn.Refusal) -> Dictionary:
	var command := _command(&"refused")
	command.attack_id = slot
	command.refusal = refusal
	return command


## The next enemy of ids (wrapping), the first when the selection is not among them, none when
## ids is empty.
func _select_next(ids: Array[int]) -> void:
	if ids.is_empty():
		clear()
		return
	selected = ids[(ids.find(selected) + 1) % ids.size()]


static func _command(kind: StringName, direction: Vector2i = Vector2i.ZERO) -> Dictionary:
	return {
		"kind": kind,
		"direction": direction,
		"attack_id": &"",
		"enemy": NONE,
		"refusal": SkillTurn.Refusal.NONE,
	}
