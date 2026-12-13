extends GdUnitTestSuite
## Tests of pursuit across edges (User Story 2; specs/002-linked-maps/data-model.md
## "WorldEngine turn", research.md R4).

const F := preload("res://tests/core/world_fixtures.gd")
const OPEN4: Array[String] = ["....", "....", "....", "...."]


func _engine(maps: Array, distance: int = 6) -> WorldEngine:
	var result := WorldParser.parse(F.world(maps, distance))
	assert_array(result.errors).is_empty()
	return WorldEngine.new(result.world)


func _cells(list: Array) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Vector2i in list:
		cells.append(cell)
	return cells


func test_enemy_on_the_edge_appears_at_the_end_of_the_crossing_turn() -> void:
	var engine := _engine(
		[
			F.map(&"a", Vector2i(0, 0), ["...E", "...@", "....", "...."]),
			F.map(&"b", Vector2i(1, 0), OPEN4),
		]
	)
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
	assert_array(engine.state.maps[0].enemies).is_empty()
	assert_that(engine.state.maps[1].enemies).is_equal(_cells([Vector2i(0, 0)]))
	assert_array(engine.state.transit).is_empty()
	assert_int(engine.state.enemy_count()).is_equal(1)


func test_enemy_three_cells_away_appears_after_three_more_turns_and_then_acts() -> void:
	var engine := _engine(
		[
			F.map(&"a", Vector2i(0, 0), ["......", ".....@", "..E..."]),
			F.map(&"b", Vector2i(1, 0), ["......", "......", "......"]),
		]
	)
	engine.try_move(Vector2i.RIGHT)  # turn 1: crossing, pursuer due at turn 4
	assert_int(engine.state.transit.size()).is_equal(1)
	assert_int(engine.state.transit[0].due_turn).is_equal(4)
	engine.try_move(Vector2i.RIGHT)  # turn 2
	engine.try_move(Vector2i.RIGHT)  # turn 3
	assert_array(engine.state.maps[1].enemies).is_empty()
	engine.wait()  # turn 4: appears on the cell facing its row, does not act yet
	assert_that(engine.state.maps[1].enemies).is_equal(_cells([Vector2i(0, 2)]))
	assert_array(engine.state.transit).is_empty()
	engine.wait()  # turn 5: chases the player at (2, 1)
	assert_that(engine.state.maps[1].enemies).is_equal(_cells([Vector2i(1, 2)]))


func test_pursuit_distance_comes_from_the_world_data() -> void:
	var rows: Array[String] = [".E.......", "........@", "..E......"]
	var open: Array[String] = [".........", ".........", "........."]
	var engine := _engine([F.map(&"a", Vector2i(0, 0), rows), F.map(&"b", Vector2i(1, 0), open)])
	engine.try_move(Vector2i.RIGHT)
	# (1, 0) is 7 cells from the right edge and stays; (2, 2) is 6 away and pursues.
	assert_that(engine.state.maps[0].enemies).is_equal(_cells([Vector2i(1, 0)]))
	assert_int(engine.state.transit.size()).is_equal(1)
	assert_that(engine.state.transit[0].cell).is_equal(Vector2i(0, 2))
	var near := _engine([F.map(&"a", Vector2i(0, 0), rows), F.map(&"b", Vector2i(1, 0), open)], 5)
	near.try_move(Vector2i.RIGHT)
	assert_int(near.state.maps[0].enemies.size()).is_equal(2)
	assert_array(near.state.transit).is_empty()


func test_wall_on_the_facing_cell_gives_the_nearest_floor_cell_of_the_edge() -> void:
	var engine := _engine(
		[
			F.map(&"a", Vector2i(0, 0), ["..@", "E..", "..."]),
			F.map(&"b", Vector2i(1, 0), ["...", "#..", "..."]),
		]
	)
	engine.try_move(Vector2i.RIGHT)
	# (0, 0) and (0, 2) are both one cell away: the smaller index wins.
	assert_that(engine.state.transit[0].cell).is_equal(Vector2i(0, 0))


func test_taken_arrival_cell_waits_a_turn() -> void:
	var engine := _engine(
		[
			F.map(&"a", Vector2i(0, 0), ["...", "..@", "..E"]),
			F.map(&"b", Vector2i(1, 0), ["...", "...", "E.."]),
		]
	)
	engine.try_move(Vector2i.RIGHT)
	assert_that(engine.state.maps[1].enemies).is_equal(_cells([Vector2i(0, 2)]))
	assert_int(engine.state.transit.size()).is_equal(1)
	assert_int(engine.state.transit[0].due_turn).is_equal(2)


func test_arrival_cell_holding_the_player_waits_until_the_player_leaves() -> void:
	var engine := _engine(
		[
			F.map(&"a", Vector2i(0, 0), ["...", ".E@", "..."]),
			F.map(&"b", Vector2i(1, 0), F.OPEN),
		]
	)
	engine.try_move(Vector2i.RIGHT)  # pursuer due at turn 2 on (0, 1), where the player stands
	engine.wait()
	assert_array(engine.state.maps[1].enemies).is_empty()
	assert_int(engine.state.transit[0].due_turn).is_equal(3)
	engine.try_move(Vector2i.RIGHT)
	assert_that(engine.state.maps[1].enemies).is_equal(_cells([Vector2i(0, 1)]))
	assert_array(engine.state.transit).is_empty()


func test_pursuers_due_in_the_same_turn_appear_in_creation_order() -> void:
	var engine := _engine(
		[
			F.map(&"a", Vector2i(0, 0), ["..E", "..@", "..E"]),
			F.map(&"b", Vector2i(1, 0), F.OPEN),
		]
	)
	engine.try_move(Vector2i.RIGHT)
	assert_that(engine.state.maps[1].enemies).is_equal(_cells([Vector2i(0, 0), Vector2i(0, 2)]))


func test_pursuer_joins_after_the_maps_enemies_with_an_inward_home() -> void:
	var engine := _engine(
		[
			F.map(&"a", Vector2i(0, 0), ["....", "...@", "...E", "...."]),
			F.map(&"b", Vector2i(1, 0), ["....", "....", "....", "..E."]),
		]
	)
	engine.try_move(Vector2i.RIGHT)
	var b := engine.state.maps[1]
	assert_that(b.enemies[1]).is_equal(Vector2i(0, 2))
	assert_that(b.homes).is_equal(_cells([Vector2i(2, 3), Vector2i(1, 2)]))


func test_pursuer_arrives_after_the_player_left_and_walks_off_the_opening() -> void:
	var engine := _engine(
		[
			F.map(&"a", Vector2i(0, 0), ["....", "...@", "E...", "...."]),
			F.map(&"b", Vector2i(1, 0), OPEN4),
		]
	)
	engine.try_move(Vector2i.RIGHT)  # turn 1: pursuer due at turn 4
	engine.try_move(Vector2i.LEFT)  # turn 2: back on a
	engine.wait()  # turn 3
	engine.wait()  # turn 4: appears on b although the player is on a
	assert_int(engine.state.current_map).is_equal(0)
	assert_that(engine.state.maps[1].enemies).is_equal(_cells([Vector2i(0, 2)]))
	assert_that(engine.state.maps[1].homes).is_equal(_cells([Vector2i(1, 2)]))
	engine.wait()  # turn 5: walks home, off the opening
	assert_that(engine.state.maps[1].enemies).is_equal(_cells([Vector2i(1, 2)]))


func test_crossing_back_makes_the_new_maps_enemies_pursue() -> void:
	var engine := _engine(
		[
			F.map(&"a", Vector2i(0, 0), ["...E", "...@", "....", "...."]),
			F.map(&"b", Vector2i(1, 0), OPEN4),
		]
	)
	engine.try_move(Vector2i.RIGHT)  # the enemy follows onto b at (0, 0)
	assert_bool(engine.try_move(Vector2i.LEFT)).is_true()  # it is 0 from b's left edge
	assert_array(engine.state.maps[1].enemies).is_empty()
	assert_that(engine.state.maps[0].enemies).is_equal(_cells([Vector2i(3, 0)]))
	assert_int(engine.state.enemy_count()).is_equal(1)
