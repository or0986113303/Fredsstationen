extends GdUnitTestSuite
## Tests of Targeting.handle: keys on the shared selection
## (specs/003-turn-based-combat/data-model.md "Targeting", the handle table; research.md R13).

const NEAREST_MELEE := 4
const NEAREST_RANGED := 7

## The attack ids ranked was called with, in order.
var _asked: Array[StringName] = []
var _empty := false


func before_test() -> void:
	_asked = []
	_empty = false


## Stands in for WorldEngine.enemy_ids: one id per attack, none when _empty.
func _ranked(attack_id: StringName) -> Array[int]:
	_asked.append(attack_id)
	if _empty:
		return []
	if attack_id == &"melee":
		return [NEAREST_MELEE, 9]
	if attack_id == &"ranged":
		return [NEAREST_RANGED, 9]
	return [NEAREST_MELEE, NEAREST_RANGED, 9]


func _handle(targeting: Targeting, action: StringName) -> Dictionary:
	return targeting.handle(action, _ranked)


func _selected(id: int, auto: bool = false) -> Targeting:
	var targeting := Targeting.new()
	targeting.auto_targeting = auto
	targeting.click(id)
	return targeting


func test_a_new_targeting_has_no_selection_and_the_switch_off() -> void:
	var targeting := Targeting.new()
	assert_int(targeting.selected).is_equal(Targeting.NONE)
	assert_bool(targeting.auto_targeting).is_false()


func test_moves_and_wait_pass_through_and_keep_the_selection() -> void:
	var targeting := _selected(3)
	var directions := {
		&"move_up": Vector2i.UP,
		&"move_down": Vector2i.DOWN,
		&"move_left": Vector2i.LEFT,
		&"move_right": Vector2i.RIGHT,
	}
	for action: StringName in directions:
		var command := _handle(targeting, action)
		assert_that(command.kind).is_equal(&"move")
		assert_that(command.direction).is_equal(directions[action])
	assert_that(_handle(targeting, &"wait_turn").kind).is_equal(&"wait")
	assert_int(targeting.selected).is_equal(3)
	assert_array(_asked).is_empty()


func test_restart_clears_the_selection_and_keeps_the_switch() -> void:
	var targeting := _selected(3, true)
	assert_that(_handle(targeting, &"restart").kind).is_equal(&"restart")
	assert_int(targeting.selected).is_equal(Targeting.NONE)
	assert_bool(targeting.auto_targeting).is_true()


func test_the_switch_flips_and_keeps_the_selection() -> void:
	var targeting := _selected(3)
	assert_that(_handle(targeting, &"toggle_auto_target").kind).is_equal(&"none")
	assert_bool(targeting.auto_targeting).is_true()
	_handle(targeting, &"toggle_auto_target")
	assert_bool(targeting.auto_targeting).is_false()
	assert_int(targeting.selected).is_equal(3)


func test_cancel_clears_the_selection() -> void:
	var targeting := _selected(3)
	assert_that(_handle(targeting, &"cancel").kind).is_equal(&"none")
	assert_int(targeting.selected).is_equal(Targeting.NONE)


func test_attack_keys_attack_the_selected_enemy() -> void:
	for auto: bool in [false, true]:
		var targeting := _selected(3, auto)
		var melee := _handle(targeting, &"attack_melee")
		assert_that(melee.kind).is_equal(&"attack")
		assert_that(melee.attack_id).is_equal(&"melee")
		assert_int(melee.enemy).is_equal(3)
		var ranged := _handle(targeting, &"fire")
		assert_that(ranged.kind).is_equal(&"attack")
		assert_that(ranged.attack_id).is_equal(&"ranged")
		assert_int(ranged.enemy).is_equal(3)
		assert_int(targeting.selected).is_equal(3)


func test_with_the_switch_on_the_melee_key_selects_the_nearest_melee_target() -> void:
	var targeting := Targeting.new()
	targeting.auto_targeting = true
	assert_that(_handle(targeting, &"attack_melee").kind).is_equal(&"none")
	assert_int(targeting.selected).is_equal(NEAREST_MELEE)
	assert_int(_asked.size()).is_equal(1)
	assert_that(_asked[0]).is_equal(&"melee")


func test_with_the_switch_on_the_ranged_key_selects_the_nearest_ranged_target() -> void:
	var targeting := Targeting.new()
	targeting.auto_targeting = true
	assert_that(_handle(targeting, &"fire").kind).is_equal(&"none")
	assert_int(targeting.selected).is_equal(NEAREST_RANGED)
	assert_int(_asked.size()).is_equal(1)
	assert_that(_asked[0]).is_equal(&"ranged")
	assert_that(_handle(targeting, &"fire").kind).is_equal(&"attack")


func test_with_the_switch_on_and_no_target_the_keys_select_nothing() -> void:
	_empty = true
	var targeting := Targeting.new()
	targeting.auto_targeting = true
	for action: StringName in [&"attack_melee", &"fire"]:
		assert_that(_handle(targeting, action).kind).is_equal(&"none")
		assert_int(targeting.selected).is_equal(Targeting.NONE)


func test_with_the_switch_off_and_nothing_selected_the_keys_do_nothing() -> void:
	var targeting := Targeting.new()
	for action: StringName in [&"attack_melee", &"fire"]:
		assert_that(_handle(targeting, action).kind).is_equal(&"none")
		assert_int(targeting.selected).is_equal(Targeting.NONE)
	assert_array(_asked).is_empty()


func test_other_actions_give_no_command() -> void:
	var targeting := _selected(3)
	for action: StringName in [&"confirm", &"unknown", &""]:
		assert_that(_handle(targeting, action).kind).is_equal(&"none")
		assert_int(targeting.selected).is_equal(3)
