extends GdUnitTestSuite
## Tests of WorldEngine crossing edges (User Story 1;
## specs/002-linked-maps/data-model.md "WorldEngine turn").

const F := preload("res://tests/core/world_fixtures.gd")
const PARITY_SEED := 20261213
const PARITY_ACTIONS := 50


func _engine(maps: Array, distance: int = 6) -> WorldEngine:
	var result := WorldParser.parse(F.world(maps, distance))
	assert_array(result.errors).is_empty()
	return WorldEngine.new(result.world)


## Center map holding the player, with a neighbor on every side.
func _plus() -> WorldEngine:
	return _engine(
		[
			F.map(&"center", Vector2i(1, 1), F.START),
			F.map(&"east", Vector2i(2, 1), F.OPEN),
			F.map(&"west", Vector2i(0, 1), F.OPEN),
			F.map(&"south", Vector2i(1, 2), F.OPEN),
			F.map(&"north", Vector2i(1, 0), F.OPEN),
		]
	)


func _signals(engine: WorldEngine) -> Array[int]:
	var count: Array[int] = [0]
	engine.state_changed.connect(func() -> void: count[0] += 1)
	return count


func test_cross_right_enters_the_neighbor() -> void:
	var engine := _engine(
		[F.map(&"a", Vector2i(0, 0), ["...", "..@", "..."]), F.map(&"b", Vector2i(1, 0), F.OPEN)]
	)
	var count := _signals(engine)
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
	assert_int(engine.state.current_map).is_equal(1)
	assert_that(engine.state.player).is_equal(Vector2i(0, 1))
	assert_int(engine.state.turn).is_equal(1)
	assert_int(count[0]).is_equal(1)


func test_cross_in_every_direction() -> void:
	var cases := {
		Vector2i.RIGHT: [1, Vector2i(0, 1)],
		Vector2i.LEFT: [2, Vector2i(2, 1)],
		Vector2i.DOWN: [3, Vector2i(1, 0)],
		Vector2i.UP: [4, Vector2i(1, 2)],
	}
	for direction: Vector2i in cases:
		var engine := _plus()
		assert_bool(engine.try_move(direction)).is_true()
		assert_bool(engine.try_move(direction)).is_true()
		assert_int(engine.state.current_map).is_equal(cases[direction][0])
		assert_that(engine.state.player).is_equal(cases[direction][1])
		assert_int(engine.state.turn).is_equal(2)


func test_no_neighbor_refuses_the_move() -> void:
	var engine := _engine([F.map(&"a", Vector2i(0, 0), ["@..", "...", "..."])])
	var before := engine.state.duplicate_state()
	var count := _signals(engine)
	assert_bool(engine.try_move(Vector2i.UP)).is_false()
	assert_bool(engine.try_move(Vector2i.LEFT)).is_false()
	assert_bool(engine.state.equals(before)).is_true()
	assert_int(count[0]).is_equal(0)


func test_wall_on_the_facing_cell_refuses_the_crossing() -> void:
	var engine := _engine(
		[
			F.map(&"a", Vector2i(0, 0), ["...", "..@", "..."]),
			F.map(&"b", Vector2i(1, 0), ["...", "#..", "..."]),
		]
	)
	var count := _signals(engine)
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_false()
	assert_int(engine.state.current_map).is_equal(0)
	assert_int(engine.state.turn).is_equal(0)
	assert_int(count[0]).is_equal(0)


func test_enemy_on_the_facing_cell_moves_the_arrival_along_the_opening() -> void:
	var engine := _engine(
		[
			F.map(&"a", Vector2i(0, 0), ["...", "..@", "..."]),
			F.map(&"b", Vector2i(1, 0), ["...", "E..", "..."]),
		]
	)
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
	assert_int(engine.state.current_map).is_equal(1)
	# (0, 0) and (0, 2) are both one cell away: the smaller index wins.
	assert_that(engine.state.player).is_equal(Vector2i(0, 0))
	var full := _engine(
		[
			F.map(&"a", Vector2i(0, 0), ["...", "..@", "..."]),
			F.map(&"b", Vector2i(1, 0), ["E..", "E..", "E.."]),
		]
	)
	var count := _signals(full)
	assert_bool(full.try_move(Vector2i.RIGHT)).is_false()
	assert_int(full.state.current_map).is_equal(0)
	assert_int(full.state.turn).is_equal(0)
	assert_int(count[0]).is_equal(0)


func test_crossing_back_returns_to_the_cell_left_from() -> void:
	var engine := _engine(
		[F.map(&"a", Vector2i(0, 0), ["...", "..@", "..."]), F.map(&"b", Vector2i(1, 0), F.OPEN)]
	)
	engine.try_move(Vector2i.RIGHT)
	assert_bool(engine.try_move(Vector2i.LEFT)).is_true()
	assert_int(engine.state.current_map).is_equal(0)
	assert_that(engine.state.player).is_equal(Vector2i(2, 1))
	assert_int(engine.state.turn).is_equal(2)


func test_moves_and_waits_inside_a_map_follow_spec_001() -> void:
	var engine := _engine([F.map(&"a", Vector2i(0, 0), ["@.#", "...", "..E"])])
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
	assert_that(engine.state.player).is_equal(Vector2i(1, 0))
	# Larger distance is vertical: the enemy steps up first.
	assert_that(engine.state.maps[0].enemies[0]).is_equal(Vector2i(2, 1))
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_false()
	assert_bool(engine.try_move(Vector2i.DOWN)).is_true()
	engine.wait()
	assert_int(engine.state.turn).is_equal(3)
	assert_that(engine.state.player).is_equal(Vector2i(1, 1))
	# Next to the player: it waits.
	assert_that(engine.state.maps[0].enemies[0]).is_equal(Vector2i(2, 1))


func test_non_unit_directions_are_refused() -> void:
	var engine := _engine([F.map(&"a", Vector2i(0, 0), F.START)])
	for direction in [Vector2i.ZERO, Vector2i(1, 1), Vector2i(2, 0)]:
		assert_bool(engine.try_move(direction)).is_false()
	assert_int(engine.state.turn).is_equal(0)


func test_after_crossing_only_the_new_maps_enemies_chase() -> void:
	var engine := _engine(
		[
			F.map(&"a", Vector2i(0, 0), ["E...", "...@", "...."]),
			F.map(&"b", Vector2i(1, 0), ["....", "...E", "...."]),
		],
		0
	)
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
	assert_that(engine.state.maps[1].enemies[0]).is_equal(Vector2i(2, 1))
	assert_that(engine.state.maps[0].enemies[0]).is_equal(Vector2i(0, 0))


## Spec 006 (research.md R12, R13): the world engine takes shortest-way steps while TurnEngine
## keeps the greedy step, so the two agree only on open floor: the parity runs on demo_map with
## its inner walls cleared (the border kept). Steps around walls: world_vision_replay_test and
## path_step_exhaustive_test.
func test_one_map_world_matches_the_turn_engine() -> void:
	var demo_rows := (load("res://data/maps/demo_map.tres") as MapLayoutResource).rows
	var rows := PackedStringArray()
	for y in demo_rows.size():
		var row := demo_rows[y]
		if y > 0 and y < demo_rows.size() - 1:
			row = row[0] + row.substr(1, row.length() - 2).replace("#", ".") + row[-1]
		rows.append(row)
	var turn_engine := TurnEngine.new(MapLayoutParser.parse(rows).layout)
	var map_rows: Array[String] = []
	map_rows.assign(rows)
	var world_engine := _engine([F.map(&"only", Vector2i.ZERO, map_rows)])
	var rng := RandomNumberGenerator.new()
	rng.seed = PARITY_SEED
	var moves: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	for step in PARITY_ACTIONS:
		var choice := rng.randi_range(0, 4)
		if choice == 4:
			turn_engine.wait()
			world_engine.wait()
		else:
			var moved := turn_engine.try_move(moves[choice])
			assert_bool(world_engine.try_move(moves[choice])).is_equal(moved)
		assert_bool(world_engine.state.current_view().equals(turn_engine.state)).is_true()
