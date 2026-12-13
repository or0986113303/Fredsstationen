extends GdUnitTestSuite
## Tests of WorldState, MapState and Pursuer (specs/002-linked-maps/data-model.md "Runtime state").

const F := preload("res://tests/core/world_fixtures.gd")


func _world() -> World:
	var resource := (
		F
		. world(
			[
				F.map(&"a", Vector2i(0, 0), ["E..", ".@.", "..E"]),
				F.map(&"b", Vector2i(1, 0), ["...", "..E", "..."]),
			]
		)
	)
	return WorldParser.parse(resource).world


func _cells(list: Array) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Vector2i in list:
		cells.append(cell)
	return cells


func test_initial_state() -> void:
	var state := WorldState.initial(_world())
	assert_int(state.current_map).is_equal(0)
	assert_that(state.player).is_equal(Vector2i(1, 1))
	assert_int(state.turn).is_equal(0)
	assert_int(state.maps.size()).is_equal(2)
	assert_that(state.maps[0].enemies).is_equal(_cells([Vector2i(0, 0), Vector2i(2, 2)]))
	assert_that(state.maps[0].homes).is_equal(state.maps[0].enemies)
	assert_that(state.maps[1].enemies).is_equal(_cells([Vector2i(2, 1)]))
	assert_that(state.maps[1].homes).is_equal(_cells([Vector2i(2, 1)]))
	assert_array(state.transit).is_empty()
	assert_int(state.next_order).is_equal(0)


func test_homes_are_not_the_same_array_as_enemies() -> void:
	var state := WorldState.initial(_world())
	state.maps[0].enemies[0] = Vector2i(1, 0)
	assert_that(state.maps[0].homes[0]).is_equal(Vector2i(0, 0))


func test_current_view() -> void:
	var state := WorldState.initial(_world())
	state.current_map = 1
	state.player = Vector2i(0, 1)
	state.turn = 7
	var view := state.current_view()
	assert_that(view.player).is_equal(Vector2i(0, 1))
	assert_that(view.enemies).is_equal(_cells([Vector2i(2, 1)]))
	assert_int(view.turn).is_equal(7)
	view.enemies[0] = Vector2i(0, 0)
	view.player = Vector2i(2, 2)
	assert_that(state.maps[1].enemies[0]).is_equal(Vector2i(2, 1))
	assert_that(state.player).is_equal(Vector2i(0, 1))


func test_enemy_count_includes_pursuers_in_transit() -> void:
	var state := WorldState.initial(_world())
	assert_int(state.enemy_count()).is_equal(3)
	state.maps[0].enemies.remove_at(0)
	state.maps[0].homes.remove_at(0)
	state.transit.append(Pursuer.new(1, Vector2i(0, 0), 3, 0))
	assert_int(state.enemy_count()).is_equal(3)


func test_duplicate_is_deep() -> void:
	var state := WorldState.initial(_world())
	state.transit.append(Pursuer.new(1, Vector2i(0, 2), 4, 0))
	state.next_order = 1
	var copy := state.duplicate_state()
	assert_bool(copy.equals(state)).is_true()
	copy.maps[0].enemies[0] = Vector2i(1, 0)
	copy.maps[1].homes[0] = Vector2i(0, 0)
	copy.transit[0].due_turn = 9
	assert_that(state.maps[0].enemies[0]).is_equal(Vector2i(0, 0))
	assert_that(state.maps[1].homes[0]).is_equal(Vector2i(2, 1))
	assert_int(state.transit[0].due_turn).is_equal(4)


func test_equals_compares_every_field() -> void:
	var world := _world()
	var base := WorldState.initial(world)
	assert_bool(base.equals(WorldState.initial(world))).is_true()
	assert_bool(base.equals(null)).is_false()
	var changes: Array[Callable] = [
		func(s: WorldState) -> void: s.current_map = 1,
		func(s: WorldState) -> void: s.player = Vector2i(0, 1),
		func(s: WorldState) -> void: s.turn = 1,
		func(s: WorldState) -> void: s.maps[1].enemies[0] = Vector2i(1, 1),
		func(s: WorldState) -> void: s.maps[1].homes[0] = Vector2i(1, 1),
		func(s: WorldState) -> void: s.transit.append(Pursuer.new(0, Vector2i.ZERO, 1, 0)),
		func(s: WorldState) -> void: s.next_order = 5,
	]
	for change in changes:
		var other := WorldState.initial(world)
		change.call(other)
		assert_bool(base.equals(other)).is_false()


func test_equals_compares_pursuer_fields() -> void:
	var world := _world()
	var a := WorldState.initial(world)
	var b := WorldState.initial(world)
	a.transit.append(Pursuer.new(1, Vector2i(0, 1), 3, 2))
	b.transit.append(Pursuer.new(1, Vector2i(0, 1), 3, 2))
	assert_bool(a.equals(b)).is_true()
	b.transit[0].cell = Vector2i(0, 2)
	assert_bool(a.equals(b)).is_false()
