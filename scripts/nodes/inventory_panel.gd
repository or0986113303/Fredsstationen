class_name InventoryPanel
extends Control
## Enter transfers items and Q changes equipment. Both lists follow stack creation order.

const MINT := Color("72e1c0")
const GOLD := Color("ffca75")
const INK := Color("0e1721")
const PAPER := Color("edf5f6")
const MUTED := Color("a5b8cb")
const ROWS := 6
const SLOTS: Array[StringName] = [&"weapon", &"armor"]
const REFUSALS := {
	"wrong_slot": "inventory.wrong_slot",
	"empty_slot": "inventory.empty_slot",
	"already_equipped": "inventory.already_equipped",
	"skill_limit": "inventory.skill_limit",
	"invalid_quantity": "inventory.invalid_quantity",
	"unknown_item": "inventory.unknown_item",
	"permanent_item": "inventory.permanent_item",
	"insufficient_stock": "inventory.insufficient_stock",
	"over_capacity": "inventory.over_capacity",
	"unavailable": "inventory.unavailable",
}

var _engine: WorldEngine
var _pickup := true
var _index := 0
var _quantity := 1
var _message := ""


func open(engine: WorldEngine, pickup: bool) -> void:
	_engine = engine
	_pickup = pickup
	_reset_selection()
	show()
	queue_redraw()


func _reset_selection() -> void:
	_index = 0
	_quantity = 1
	_message = ""


func _stacks(ground: bool) -> Array:
	var state := _engine.state
	if not ground:
		return state.inventory.pack
	return state.inventory.ground.get(
		Vector3i(state.player.x, state.player.y, state.current_map), []
	)


func handle_action(action: StringName) -> bool:
	queue_redraw()
	if action in [&"toggle_inventory", &"toggle_pickup", &"cancel"]:
		var pickup := action == &"toggle_pickup"
		if action == &"cancel" or pickup == _pickup:
			hide()
		else:
			open(_engine, pickup)
		return false
	if action == &"target_next":
		_pickup = not _pickup
		_reset_selection()
		return false
	return _select(action)


func _select(action: StringName) -> bool:
	var stacks := _stacks(_pickup)
	var count := stacks.size() + (0 if _pickup else SLOTS.size())
	_message = ""
	if count == 0:
		return false
	if action in [&"move_up", &"move_down"]:
		_index = posmod(_index + (1 if action == &"move_down" else -1), count)
		_quantity = 1
		return false
	if not _pickup and action == &"toggle_gear":
		return _change_gear(stacks)
	if _index >= stacks.size():
		return false
	var id: StringName = stacks[_index].item
	var available: int = InventoryState.totals(stacks)[id]
	match action:
		&"move_left", &"move_right":
			_quantity = clampi(_quantity + (1 if action == &"move_right" else -1), 1, available)
		&"ui_accept":
			return _transfer(id, stacks)
	return false


func _transfer(id: StringName, stacks: Array) -> bool:
	var serial: int = stacks[_index].serial
	var reason := _engine.transfer(id, _quantity, _pickup)
	if not reason.is_empty():
		_message = tr(REFUSALS[reason])
		return false
	_message = tr("inventory.taken" if _pickup else "inventory.dropped").format(
		{"name": tr(_engine.world.catalog.item(id).name_key), "n": _quantity}
	)
	# Commit replaces the bag. Resolve the selected row in the new source.
	var rows := _stacks(_pickup)
	var found := rows.find_custom(func(row: Dictionary) -> bool: return row.serial == serial)
	_index = found if found >= 0 else mini(_index, maxi(0, rows.size() - 1))
	_quantity = 1
	if _engine.state.is_defeated():
		hide()
	return true


func _slot(stacks: Array) -> StringName:
	if _index >= stacks.size():
		return SLOTS[_index - stacks.size()]
	return InventoryPlan.slot_for(_engine.world.catalog.item(stacks[_index].item))


func _change_gear(stacks: Array) -> bool:
	var slot := _slot(stacks)
	var removing := _index >= stacks.size()
	var id: StringName = &"" if removing else stacks[_index].item
	var reason := _engine.gear(slot, id)
	if not reason.is_empty():
		_message = tr(REFUSALS[reason])
		return false
	var count := _stacks(false).size()
	_index = count - 1 if removing else count + SLOTS.find(slot)
	_quantity = 1
	if _engine.state.is_defeated():
		hide()
	return true


func _text(x: int, y: int, value: String, color: Color, span: int, pixels := 14) -> void:
	draw_string(
		ThemeDB.fallback_font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, span, pixels, color
	)


func _draw() -> void:
	if _engine == null:
		return
	var bag := _engine.state.inventory
	var limit := bag.catalog.player.carry_limit
	var weight := bag.weight()
	draw_rect(Rect2(0, 0, 640, 360), Color(0.02, 0.04, 0.08, 0.82))
	draw_rect(Rect2(16, 16, 608, 328), INK)
	draw_rect(Rect2(16, 16, 608, 328), Color("476273"), false, 1)
	_text(32, 48, tr("inventory.title"), PAPER, 185, 20)
	_text(220, 46, tr("ui.hud.turn").format({"turn": _engine.state.turn}), MUTED, 120)
	_text(345, 46, "%d / %d g" % [weight, limit], PAPER, 142)
	draw_rect(Rect2(487, 36, 120, 8), Color("304355"))
	draw_rect(Rect2(487, 36, 120.0 * weight / limit, 8), GOLD if weight == limit else MINT)
	_draw_list(32, true)
	_draw_list(326, false)
	var stacks := _stacks(_pickup)
	if not _pickup and _slot(stacks) != &"":
		_draw_preview(stacks)
	elif _index < stacks.size():
		var item := bag.catalog.item(stacks[_index].item)
		var available: int = InventoryState.totals(stacks)[item.id]
		var verb := tr("inventory.pickup" if _pickup else "inventory.drop")
		_text(36, 261, "%s   <  %d / %d  >" % [verb, _quantity, available], GOLD, 272, 16)
		_text(338, 261, tr("inventory.weight").format({"g": item.weight * _quantity}), PAPER, 260)
		if _message.is_empty():
			_text(36, 287, tr(item.description_key), MUTED, 568, 13)
	if not _message.is_empty():
		_text(36, 287, _message, GOLD, 568, 13)
	draw_line(Vector2(32, 301), Vector2(608, 301), Color("304355"))
	_text(36, 326, tr("inventory.keys"), MINT, 570, 13)


func _draw_list(x: int, ground: bool) -> void:
	var active := ground == _pickup
	var accent := GOLD if ground else MINT
	var stacks := _stacks(ground)
	draw_rect(Rect2(x, 61, 282, 175), Color("192837"))
	draw_rect(Rect2(x, 61, 282, 2), accent if active else Color("304355"))
	var title := tr("inventory.ground" if ground else "inventory.pack")
	_text(x + 10, 83, title, accent if active else MUTED, 180)
	if not ground:
		_draw_slots(x, stacks.size())
	if stacks.is_empty():
		_text(x + 10, 113, tr("inventory.empty"), MUTED, 240)
		return
	var rows := ROWS if ground else ROWS - 2
	var first := maxi(0, mini(_index, stacks.size() - 1) - rows + 1) if active else 0
	if active and _index < stacks.size():
		_text(x + 210, 83, "%d / %d" % [_index + 1, stacks.size()], accent, 70, 12)
	for row in range(first, mini(stacks.size(), first + rows)):
		var stack: Dictionary = stacks[row]
		var item := _engine.world.catalog.item(stack.item)
		var y := 106 + (row - first) * 22
		var selected := active and row == _index
		if selected:
			draw_rect(Rect2(x + 4, y - 16, 274, 21), accent)
		_text(x + 10, y, tr(item.name_key), INK if selected else PAPER, 140)
		_text(x + 155, y, "x%d" % stack.count, INK if selected else PAPER, 56)
		_text(x + 209, y, "%d g" % item.weight, INK if selected else MUTED, 70, 12)


func _draw_slots(x: int, count: int) -> void:
	var bag := _engine.state.inventory
	for i in SLOTS.size():
		var y := 196 + 22 * i
		var selected := not _pickup and _index == count + i
		var item := bag.catalog.item(bag.worn(SLOTS[i]))
		var label := tr("inventory.weapon" if i == 0 else "inventory.armor")
		draw_rect(Rect2(x + 4, y - 16, 274, 21), MINT if selected else INK)
		_text(x + 10, y, label, INK if selected else MINT, 80, 13)
		_text(x + 92, y, tr(item.name_key) if item else "-", INK if selected else PAPER, 116, 13)
		if item:
			_text(x + 209, y, "%d g" % item.weight, INK if selected else MUTED, 70, 12)


## Gear rows show one copy, but Enter can transfer several copies of the same item.
func gear_drop_hint() -> String:
	if _pickup or _engine == null:
		return ""
	var pack := _engine.state.inventory.pack
	if _index >= pack.size() or _slot(pack) == &"":
		return ""
	var available: int = InventoryState.totals(pack)[pack[_index].item]
	return "%s  < %d / %d >" % [tr("inventory.drop_hint"), _quantity, available]


func _draw_preview(stacks: Array) -> void:
	if _index < stacks.size():
		_text(423, 261, gear_drop_hint(), MINT, 183, 13)
	var removing := _index >= stacks.size()
	var id: StringName = &"" if removing else stacks[_index].item
	var slot := _slot(stacks)
	var plan := _engine.preview_gear(slot, id)
	if not plan.reason.is_empty():
		if plan.reason == "empty_slot":
			var hint_key := "inventory.pickup_hint" if stacks.is_empty() else "inventory.slot_hint"
			_text(36, 261, tr(hint_key), MUTED, 570)
		elif _message.is_empty():
			_text(36, 261, tr(REFUSALS[plan.reason]), GOLD, 380)
		return
	var before := _engine.state.inventory.effective_player()
	var verb := tr("inventory.remove" if removing else "inventory.equip")
	_text(36, 261, verb, GOLD, 125)
	var stats := tr("inventory.stats").format(
		{
			"d": before.defense,
			"new_d": plan.after.defense,
			"e": before.evasion,
			"new_e": plan.after.evasion
		}
	)
	_text(166, 261, stats, PAPER, 252, 13)
	if not _message.is_empty():
		return
	var changes := PackedStringArray()
	var current := _engine.skills.numbered()
	for skill in current:
		if skill not in plan.skills:
			changes.append("- " + tr(skill.name_key))
	for skill in plan.skills:
		if skill not in current:
			changes.append("+ " + tr(skill.name_key))
	_text(36, 287, "    ".join(changes), MUTED, 570, 13)
