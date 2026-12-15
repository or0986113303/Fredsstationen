extends GdUnitTestSuite
## The vision fields of MapState and WorldState: defaults, copies and comparisons
## (specs/005-field-of-view/data-model.md "MapState", "WorldState").

const F := preload("res://tests/core/world_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")


static func _map_state() -> MapState:
	var state := MapState.new()
	state.add(Vector2i(1, 1), Vector2i(1, 1))
	state.add(Vector2i(2, 2), Vector2i(2, 2), 0, 0, 1, Vector2i(0, 0))
	return state


func test_add_keeps_no_last_known_cell_by_default() -> void:
	var state := _map_state()
	assert_array(state.last_known).is_equal([MapState.NO_CELL, Vector2i(0, 0)])


func test_remove_keeps_the_lists_aligned() -> void:
	var state := _map_state()
	state.remove(0)
	assert_array(state.enemies).is_equal([Vector2i(2, 2)])
	assert_array(state.last_known).is_equal([Vector2i(0, 0)])


func test_map_state_copies_are_independent_and_compare_vision_fields() -> void:
	var state := _map_state()
	state.seen = PackedByteArray([0, 1, 0])
	var copy := state.duplicate_state()
	assert_bool(copy.equals(state)).is_true()
	copy.last_known[0] = Vector2i(3, 3)
	assert_bool(copy.equals(state)).is_false()
	assert_vector(state.last_known[0]).is_equal(MapState.NO_CELL)
	copy = state.duplicate_state()
	copy.seen[0] = 1
	assert_bool(copy.equals(state)).is_false()
	assert_int(state.seen[0]).is_equal(0)


func test_initial_state_without_vision_has_no_vision_fields() -> void:
	var world := WorldParser.parse(F.square()).world
	var state := WorldState.initial(world)
	assert_bool(state.has_vision).is_false()
	assert_int(state.visible.size()).is_equal(0)
	for map in state.maps:
		assert_int(map.seen.size()).is_equal(0)
		for cell in map.last_known:
			assert_vector(cell).is_equal(MapState.NO_CELL)


func test_initial_state_with_vision_has_empty_memory_per_map() -> void:
	var resource := V.world(F.square().maps)
	var world := WorldParser.parse(resource).world
	var state := WorldState.initial(world)
	assert_bool(state.has_vision).is_true()
	for map in state.maps:
		assert_int(map.seen.size()).is_equal(9)
		assert_int(map.seen.count(1)).is_equal(0)
	assert_array(state.maps[1].last_known).is_equal([MapState.NO_CELL])


func test_world_state_copies_and_comparisons_include_the_visible_cells() -> void:
	var world := WorldParser.parse(V.world(F.square().maps)).world
	var state := WorldState.initial(world)
	state.visible = PackedByteArray([1, 0, 0, 0, 0, 0, 0, 0, 0])
	var copy := state.duplicate_state()
	assert_bool(copy.equals(state)).is_true()
	copy.visible[1] = 1
	assert_bool(copy.equals(state)).is_false()
	assert_int(state.visible[1]).is_equal(0)
	copy = state.duplicate_state()
	copy.has_vision = false
	assert_bool(copy.equals(state)).is_false()
