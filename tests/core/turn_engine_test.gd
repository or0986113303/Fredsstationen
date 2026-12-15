extends GdUnitTestSuite
## Tests of TurnEngine (specs/001-grid-turn-movement/data-model.md "TurnEngine",
## contracts/turn-engine.md).

## Map, length and reset point of the seeded replay (FR-013, SC-004, SC-005).
const REPLAY_MAP: Array[String] = [
	"##############",
	"#@.....#.....#",
	"#..##..#..E..#",
	"#......#.....#",
	"#.E..........#",
	"#....####..E.#",
	"#..E.........#",
	"##############",
]
const REPLAY_ACTIONS := 200
const REPLAY_RESET_AT := 120


func _engine(rows: Array[String]) -> TurnEngine:
	var result := MapLayoutParser.parse(PackedStringArray(rows))
	assert_array(result.errors).is_empty()
	return TurnEngine.new(result.layout)


## Counts state_changed emissions; read the count with [0].
func _count_signals(engine: TurnEngine) -> Array[int]:
	var count: Array[int] = [0]
	engine.state_changed.connect(func() -> void: count[0] += 1)
	return count


func test_starts_at_the_layout_starts() -> void:
	var engine := _engine(["#####", "#@.E#", "#####"])
	assert_that(engine.state.player).is_equal(Vector2i(1, 1))
	assert_int(engine.state.turn).is_equal(0)


func test_move_into_floor_moves_and_spends_a_turn() -> void:
	var engine := _engine(["#####", "#@..#", "#...#", "#####"])
	var count := _count_signals(engine)
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
	assert_that(engine.state.player).is_equal(Vector2i(2, 1))
	assert_int(engine.state.turn).is_equal(1)
	assert_int(count[0]).is_equal(1)


func test_move_into_wall_is_refused() -> void:
	var engine := _engine(["#####", "#@..#", "#####"])
	var count := _count_signals(engine)
	assert_bool(engine.try_move(Vector2i.UP)).is_false()
	assert_that(engine.state.player).is_equal(Vector2i(1, 1))
	assert_int(engine.state.turn).is_equal(0)
	assert_int(count[0]).is_equal(0)


func test_move_off_the_edge_is_refused() -> void:
	var engine := _engine(["@.."])
	var count := _count_signals(engine)
	assert_bool(engine.try_move(Vector2i.LEFT)).is_false()
	assert_bool(engine.try_move(Vector2i.UP)).is_false()
	assert_bool(engine.try_move(Vector2i.DOWN)).is_false()
	assert_that(engine.state.player).is_equal(Vector2i(0, 0))
	assert_int(engine.state.turn).is_equal(0)
	assert_int(count[0]).is_equal(0)


func test_move_into_an_enemy_is_refused() -> void:
	var engine := _engine(["@E."])
	var count := _count_signals(engine)
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_false()
	assert_that(engine.state.player).is_equal(Vector2i(0, 0))
	assert_that(engine.state.enemies[0]).is_equal(Vector2i(1, 0))
	assert_int(engine.state.turn).is_equal(0)
	assert_int(count[0]).is_equal(0)


func test_repeated_moves_go_one_cell_each() -> void:
	var engine := _engine(["@...."])
	for i in 4:
		assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
		assert_that(engine.state.player).is_equal(Vector2i(i + 1, 0))
		assert_int(engine.state.turn).is_equal(i + 1)
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_false()
	assert_int(engine.state.turn).is_equal(4)


func test_non_unit_direction_is_refused() -> void:
	var engine := _engine([".....", "..@..", "....."])
	var count := _count_signals(engine)
	for direction: Vector2i in [Vector2i.ZERO, Vector2i(1, 1), Vector2i(2, 0), Vector2i(0, -2)]:
		assert_bool(engine.try_move(direction)).is_false()
	assert_that(engine.state.player).is_equal(Vector2i(2, 1))
	assert_int(engine.state.turn).is_equal(0)
	assert_int(count[0]).is_equal(0)


func test_reset_restores_the_start() -> void:
	var engine := _engine(["#######", "#@....#", "#....E#", "#######"])
	engine.try_move(Vector2i.RIGHT)
	engine.try_move(Vector2i.DOWN)
	var count := _count_signals(engine)
	engine.reset()
	assert_that(engine.state.player).is_equal(engine.layout.player_start)
	assert_array(engine.state.enemies).is_equal(engine.layout.enemy_starts)
	assert_int(engine.state.turn).is_equal(0)
	assert_int(count[0]).is_equal(1)


func _cells(list: Array) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Vector2i in list:
		cells.append(cell)
	return cells


func test_every_enemy_acts_once_after_a_move() -> void:
	var engine := _engine(["@.....", "......", ".....E", "....E."])
	assert_bool(engine.try_move(Vector2i.DOWN)).is_true()
	assert_array(engine.state.enemies).is_equal(_cells([Vector2i(4, 2), Vector2i(3, 3)]))


func test_enemies_act_in_order_on_the_updated_state() -> void:
	# Both enemies want (1, 1) once the player is at (0, 0); the first in reading order takes it,
	# the second falls back to its other axis.
	var engine := _engine(["....", "@.E.", ".E.."])
	assert_bool(engine.try_move(Vector2i.UP)).is_true()
	assert_array(engine.state.enemies).is_equal(_cells([Vector2i(1, 1), Vector2i(0, 2)]))


func test_a_refused_move_runs_no_enemy() -> void:
	var engine := _engine(["######", "#@#..#", "#...E#", "######"])
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_false()
	assert_array(engine.state.enemies).is_equal(_cells([Vector2i(4, 2)]))


func test_state_changed_comes_after_every_enemy() -> void:
	var engine := _engine(["@.....", "......", ".....E", "....E."])
	var seen: Array[GameState] = []
	var record := func() -> void: seen.append(engine.state.duplicate_state())
	engine.state_changed.connect(record)
	engine.try_move(Vector2i.DOWN)
	engine.state_changed.disconnect(record)
	assert_int(seen.size()).is_equal(1)
	assert_bool(seen[0].equals(engine.state)).is_true()
	assert_array(seen[0].enemies).is_equal(_cells([Vector2i(4, 2), Vector2i(3, 3)]))
	assert_int(seen[0].turn).is_equal(1)


func test_wait_keeps_the_player_and_runs_the_enemies() -> void:
	var engine := _engine(["@.......E"])
	for i in 4:
		engine.wait()
	assert_int(engine.state.turn).is_equal(4)
	var count := _count_signals(engine)
	engine.wait()
	assert_that(engine.state.player).is_equal(Vector2i(0, 0))
	assert_array(engine.state.enemies).is_equal(_cells([Vector2i(3, 0)]))
	assert_int(engine.state.turn).is_equal(5)
	assert_int(count[0]).is_equal(1)


func test_reset_after_moves_and_waits() -> void:
	var engine := _engine(["#######", "#@....#", "#.#..E#", "#.....#", "#######"])
	var start := engine.state.duplicate_state()
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
	engine.wait()
	assert_bool(engine.try_move(Vector2i.LEFT)).is_true()
	engine.wait()
	assert_int(engine.state.turn).is_equal(4)
	engine.reset()
	assert_bool(engine.state.equals(start)).is_true()


## Plays the seeded action sequence on a new engine; checks the invariant after every turn.
func _replay(seed_value: int) -> Array[GameState]:
	var engine := _engine(REPLAY_MAP)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var directions: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	var states: Array[GameState] = []
	for i in REPLAY_ACTIONS:
		if i == REPLAY_RESET_AT:
			engine.reset()
		var choice := rng.randi_range(0, 4)
		if choice < 4:
			engine.try_move(directions[choice])
		else:
			engine.wait()
		_assert_invariant(engine)
		states.append(engine.state.duplicate_state())
	return states


## Every actor is on a floor cell inside the map, and no two actors share a cell (SC-005).
func _assert_invariant(engine: TurnEngine) -> void:
	var cells: Array[Vector2i] = [engine.state.player]
	cells.append_array(engine.state.enemies)
	for cell in cells:
		assert_bool(engine.layout.in_bounds(cell)).is_true()
		assert_bool(engine.layout.is_floor(cell)).is_true()
	for i in cells.size():
		for j in range(i + 1, cells.size()):
			assert_that(cells[i]).is_not_equal(cells[j])


func test_same_inputs_give_the_same_states() -> void:
	var first := _replay(20261213)
	var second := _replay(20261213)
	assert_int(first.size()).is_equal(REPLAY_ACTIONS)
	for i in REPLAY_ACTIONS:
		assert_bool(first[i].equals(second[i])).is_true()
	# The run is not trivial: turns were spent before and after the reset, and enemies moved.
	assert_int(first[REPLAY_RESET_AT - 1].turn).is_greater(0)
	assert_int(first[-1].turn).is_greater(0)
	var starts := _engine(REPLAY_MAP).layout.enemy_starts
	assert_bool(first[REPLAY_RESET_AT - 1].enemies == starts).is_false()


func test_reset_in_the_middle_of_a_run_restarts_the_count() -> void:
	var states := _replay(7)
	assert_int(states[REPLAY_RESET_AT].turn).is_less_equal(1)
