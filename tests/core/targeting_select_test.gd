extends GdUnitTestSuite
## Tests of the selection itself: the cycle key, mouse clicks, keep_only and clear
## (specs/003-turn-based-combat/data-model.md "Targeting"; research.md R13). Replaces
## targeting_auto_test.gd, whose input modes no longer exist.

var _all: Array[int] = []


func before_test() -> void:
	_all = [5, 2, 8]


## Stands in for WorldEngine.enemy_ids(&""): every enemy of the map, nearest first.
func _ranked(_attack_id: StringName) -> Array[int]:
	return _all.duplicate()


func _next(targeting: Targeting) -> Dictionary:
	return targeting.handle(&"target_next", _ranked)


func test_the_cycle_key_selects_the_nearest_then_the_next_and_wraps() -> void:
	var targeting := Targeting.new()
	for expected: int in [5, 2, 8, 5]:
		assert_that(_next(targeting).kind).is_equal(&"none")
		assert_int(targeting.selected).is_equal(expected)


func test_the_cycle_key_starts_again_when_the_selection_vanished() -> void:
	var targeting := Targeting.new()
	targeting.click(7)
	_next(targeting)
	assert_int(targeting.selected).is_equal(5)


func test_the_cycle_key_follows_the_order_of_the_moment() -> void:
	var targeting := Targeting.new()
	_next(targeting)
	_all = [2, 5, 8]
	_next(targeting)
	assert_int(targeting.selected).is_equal(8)


func test_the_cycle_key_clears_on_a_map_without_enemies() -> void:
	var targeting := Targeting.new()
	targeting.click(5)
	_all = []
	_next(targeting)
	assert_int(targeting.selected).is_equal(Targeting.NONE)


func test_the_cycle_key_works_with_the_switch_on() -> void:
	var targeting := Targeting.new()
	targeting.auto_targeting = true
	_next(targeting)
	assert_int(targeting.selected).is_equal(5)


func test_a_click_selects_and_changes_the_selection() -> void:
	var targeting := Targeting.new()
	targeting.click(2)
	assert_int(targeting.selected).is_equal(2)
	targeting.click(8)
	assert_int(targeting.selected).is_equal(8)


func test_a_click_on_the_selected_enemy_changes_nothing() -> void:
	var targeting := Targeting.new()
	targeting.click(2)
	targeting.click(2)
	assert_int(targeting.selected).is_equal(2)


func test_a_click_on_no_enemy_clears_the_selection() -> void:
	var targeting := Targeting.new()
	targeting.click(2)
	targeting.click(Targeting.NONE)
	assert_int(targeting.selected).is_equal(Targeting.NONE)


func test_clicks_select_with_the_switch_on() -> void:
	var targeting := Targeting.new()
	targeting.auto_targeting = true
	targeting.click(8)
	assert_int(targeting.selected).is_equal(8)
	assert_bool(targeting.auto_targeting).is_true()


func test_keep_only_keeps_a_listed_selection_and_clears_another() -> void:
	var targeting := Targeting.new()
	targeting.click(2)
	targeting.keep_only(_all)
	assert_int(targeting.selected).is_equal(2)
	var others: Array[int] = [5, 8]
	targeting.keep_only(others)
	assert_int(targeting.selected).is_equal(Targeting.NONE)


func test_keep_only_without_a_selection_changes_nothing() -> void:
	var targeting := Targeting.new()
	targeting.keep_only(_all)
	assert_int(targeting.selected).is_equal(Targeting.NONE)


func test_clear_drops_the_selection_and_keeps_the_switch() -> void:
	var targeting := Targeting.new()
	targeting.auto_targeting = true
	targeting.click(2)
	targeting.clear()
	assert_int(targeting.selected).is_equal(Targeting.NONE)
	assert_bool(targeting.auto_targeting).is_true()
