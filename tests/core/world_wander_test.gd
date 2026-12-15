extends GdUnitTestSuite
## Wandering near home with the seeded behavior generator: picks, steps, pauses, dropped wander
## cells, the walk home without wandering and replays (specs/006-enemy-ai/spec.md US2, FR-004,
## FR-009; research.md R6, R7).

const B := preload("res://tests/core/behavior_fixtures.gd")

const WANDERING := EnemyBehavior.Mode.WANDERING
const CHASING := EnemyBehavior.Mode.CHASING
const SEARCHING := EnemyBehavior.Mode.SEARCHING

## A raider at (2, 0) in a corridor; the player sits below a wall, out of sight and out of reach.
const CORRIDOR: Array[String] = ["..E..", "#####", "@...."]
## A raider at (3, 3) in an open room; the player sits below a wall.
const ROOM: Array[String] = [
	".......",
	".......",
	".......",
	"...E...",
	".......",
	".......",
	".......",
	"#######",
	"@......",
]


func _map(engine: WorldEngine) -> MapState:
	return engine.state.maps[engine.state.current_map]


func _model(rng_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return rng


func test_a_pick_excludes_the_current_cell_and_steps_at_once() -> void:
	var engine := B.single(CORRIDOR, B.behavior(1, 2, 2, 11))
	var model := _model(11)
	var candidates: Array[Vector2i] = [Vector2i(1, 0), Vector2i(3, 0)]
	var target := candidates[model.randi_range(0, 1)]
	var pause := model.randi_range(2, 2)
	engine.wait()
	var map_state := _map(engine)
	assert_array(map_state.enemies).is_equal([target])
	assert_vector(map_state.wander_cells[0]).is_equal(B.NO_CELL)
	assert_int(map_state.pauses[0]).is_equal(pause)
	assert_int(engine.enemy_mode(0)).is_equal(WANDERING)
	assert_int(engine.state.behavior_rng_state).is_equal(model.state)


func test_the_enemy_stays_exactly_the_pause_then_picks_again() -> void:
	var engine := B.single(CORRIDOR, B.behavior(1, 2, 2, 11))
	engine.wait()
	var landed := _map(engine).enemies[0]
	var state_after_landing := engine.state.behavior_rng_state
	for turn in 2:
		engine.wait()
		assert_array(_map(engine).enemies).is_equal([landed])
		assert_int(engine.enemy_mode(0)).is_equal(WANDERING)
		assert_int(engine.state.behavior_rng_state).is_equal(state_after_landing)
	assert_int(_map(engine).pauses[0]).is_equal(0)
	engine.wait()
	assert_int(engine.state.behavior_rng_state).is_not_equal(state_after_landing)
	assert_array(_map(engine).enemies).is_not_equal([landed])


func test_a_pause_of_zero_picks_again_on_the_next_action() -> void:
	var engine := B.single(CORRIDOR, B.behavior(1, 0, 0, 11))
	for turn in 6:
		var before := _map(engine).enemies[0]
		engine.wait()
		assert_vector(_map(engine).enemies[0]).is_not_equal(before)
		assert_int(_map(engine).pauses[0]).is_equal(0)


func test_landing_draws_a_pause_within_the_bounds() -> void:
	var engine := B.single(ROOM, B.behavior(2, 1, 3, 5))
	var drawn := 0
	for turn in 80:
		var before := _map(engine).pauses[0]
		engine.wait()
		var after := _map(engine).pauses[0]
		if before == 0 and _map(engine).wander_cells[0] == B.NO_CELL and after > 0:
			drawn += 1
			assert_int(after).is_between(1, 3)
	assert_int(drawn).is_greater(0)


func test_no_candidate_is_a_pause_without_a_draw() -> void:
	var engine := B.single(["#E#", "###", "@.."], B.behavior(1, 1, 3))
	var rng_state := engine.state.behavior_rng_state
	engine.wait()
	assert_array(_map(engine).enemies).is_equal([Vector2i(1, 0)])
	assert_vector(_map(engine).wander_cells[0]).is_equal(B.NO_CELL)
	assert_int(engine.enemy_mode(0)).is_equal(WANDERING)
	assert_int(engine.state.behavior_rng_state).is_equal(rng_state)


func test_a_taken_wander_cell_is_dropped_without_a_pause() -> void:
	var combat := B.combat([&"", &""], [&"low", &""])
	var engine := B.single([".E..B", "#####", "@...."], B.behavior(3, 1, 3), combat)
	_map(engine).wander_cells[0] = Vector2i(4, 0)
	var rng_state := engine.state.behavior_rng_state
	engine.wait()
	assert_array(_map(engine).enemies).is_equal([Vector2i(1, 0), Vector2i(4, 0)])
	assert_vector(_map(engine).wander_cells[0]).is_equal(B.NO_CELL)
	assert_int(_map(engine).pauses[0]).is_equal(0)
	assert_int(engine.state.behavior_rng_state).is_equal(rng_state)


func test_a_blocked_step_drops_the_wander_cell_without_a_pause() -> void:
	var combat := B.combat([&"", &""], [&"low", &""])
	var engine := B.single(["EB..", "####", "@..."], B.behavior(2, 1, 3), combat)
	_map(engine).wander_cells[0] = Vector2i(2, 0)
	var rng_state := engine.state.behavior_rng_state
	engine.wait()
	assert_array(_map(engine).enemies).is_equal([Vector2i(0, 0), Vector2i(1, 0)])
	assert_vector(_map(engine).wander_cells[0]).is_equal(B.NO_CELL)
	assert_int(_map(engine).pauses[0]).is_equal(0)
	assert_int(engine.state.behavior_rng_state).is_equal(rng_state)


func test_seeing_the_player_drops_the_wander_cell_and_the_pause() -> void:
	var engine := B.single(CORRIDOR, B.behavior(2, 1, 3))
	_map(engine).wander_cells[0] = Vector2i(4, 0)
	_map(engine).pauses[0] = 3
	B.place(engine, Vector2i(0, 0))
	engine.wait()
	assert_vector(_map(engine).wander_cells[0]).is_equal(B.NO_CELL)
	assert_int(_map(engine).pauses[0]).is_equal(0)
	assert_int(engine.enemy_mode(0)).is_equal(CHASING)
	assert_array(_map(engine).enemies).is_equal([Vector2i(1, 0)])


func test_after_forgetting_the_player_it_picks_again_near_home() -> void:
	var engine := B.single(ROOM, B.behavior(2, 1, 3))
	_map(engine).last_known[0] = Vector2i(3, 8)
	var rng_state := engine.state.behavior_rng_state
	engine.wait()
	assert_int(engine.enemy_mode(0)).is_equal(SEARCHING)
	assert_int(engine.state.behavior_rng_state).is_equal(rng_state)
	engine.wait()
	assert_int(engine.enemy_mode(0)).is_equal(WANDERING)
	assert_int(engine.state.behavior_rng_state).is_not_equal(rng_state)
	var layout := engine.world.maps[0].layout
	var near := PathStep.cells_within(layout, Vector2i(3, 3), 2)
	assert_bool(near.has(_map(engine).enemies[0])).is_true()


func test_radius_zero_walks_home_without_a_draw() -> void:
	var engine := B.single(ROOM, B.behavior(0, 1, 3))
	_map(engine).enemies[0] = Vector2i(0, 0)
	var rng_state := engine.state.behavior_rng_state
	for turn in 8:
		engine.wait()
		assert_int(engine.enemy_mode(0)).is_equal(WANDERING)
	assert_array(_map(engine).enemies).is_equal([Vector2i(3, 3)])
	assert_int(engine.state.behavior_rng_state).is_equal(rng_state)


func test_low_initiative_walks_home_without_a_draw() -> void:
	var rows: Array[String] = [".....", "..B..", ".....", "#####", "@...."]
	var combat := B.combat([&"", &""], [&"low", &""])
	var engine := B.single(rows, B.behavior(2, 1, 3), combat)
	_map(engine).enemies[0] = Vector2i(0, 0)
	var rng_state := engine.state.behavior_rng_state
	for turn in 6:
		engine.wait()
	assert_array(_map(engine).enemies).is_equal([Vector2i(2, 1)])
	assert_int(engine.state.behavior_rng_state).is_equal(rng_state)
	assert_vector(_map(engine).wander_cells[0]).is_equal(B.NO_CELL)


func test_wander_cells_never_lie_beyond_the_radius() -> void:
	var rows: Array[String] = [
		"........", "..##....", "..#.E...", "..#.....", "........", "########", "@......."
	]
	var engine := B.single(rows, B.behavior(2, 0, 1, 3))
	var layout := engine.world.maps[0].layout
	var near := PathStep.cells_within(layout, Vector2i(4, 2), 2)
	for turn in 80:
		engine.wait()
		var cell := _map(engine).wander_cells[0]
		# Only the wander cells are bound: a shortest way between two of them may pass behind a wall.
		assert_bool(cell == B.NO_CELL or near.has(cell)).is_true()


func _cells_over(engine: WorldEngine, turns: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for turn in turns:
		engine.wait()
		cells.append(_map(engine).enemies[0])
	return cells


func test_the_same_seed_repeats_and_another_seed_changes_the_wander() -> void:
	var first := B.single(ROOM, B.behavior(2, 0, 2, 41))
	var second := B.single(ROOM, B.behavior(2, 0, 2, 41))
	var other := B.single(ROOM, B.behavior(2, 0, 2, 42))
	var first_cells := _cells_over(first, 40)
	assert_array(_cells_over(second, 40)).is_equal(first_cells)
	assert_bool(second.state.equals(first.state)).is_true()
	assert_array(_cells_over(other, 40)).is_not_equal(first_cells)


func test_wandering_leaves_the_combat_generator_alone() -> void:
	var engine := B.single(ROOM, B.behavior(2, 0, 2), B.combat())
	var rng_state := engine.state.rng_state
	for turn in 30:
		engine.wait()
	assert_int(engine.state.rng_state).is_equal(rng_state)
