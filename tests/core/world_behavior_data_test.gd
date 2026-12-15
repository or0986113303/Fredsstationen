extends GdUnitTestSuite
## Every behavior value in the data reaches the rules (specs/006-enemy-ai/spec.md US5 scenarios 1
## and 3, SC-006; contracts/behavior-format.md).

const B := preload("res://tests/core/behavior_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")

const CHASING := EnemyBehavior.Mode.CHASING
const FLEEING := EnemyBehavior.Mode.FLEEING
const WANDERING := EnemyBehavior.Mode.WANDERING
## A raider at (2, 0) in a corridor; the player is below a wall, out of sight.
const HIDDEN: Array[String] = ["..E..", "#####", "@...."]
## A raider in sight three cells from the player.
const SEEN: Array[String] = ["@..E.."]


func _map(engine: WorldEngine) -> MapState:
	return engine.state.maps[engine.state.current_map]


func test_the_wander_radius_decides_whether_an_enemy_moves() -> void:
	var still := B.single(HIDDEN, B.behavior(0))
	var moving := B.single(HIDDEN, B.behavior(1))
	still.wait()
	moving.wait()
	assert_vector(_map(still).enemies[0]).is_equal(Vector2i(2, 0))
	assert_vector(_map(moving).enemies[0]).is_not_equal(Vector2i(2, 0))


func test_the_pause_bounds_decide_the_pause_after_landing() -> void:
	for bounds: Array in [[0, 0], [3, 3]]:
		var engine := B.single(HIDDEN, B.behavior(1, bounds[0], bounds[1]))
		engine.wait()
		assert_int(_map(engine).pauses[0]).is_equal(bounds[0])


func test_the_seed_decides_the_wander_cells() -> void:
	var cells := {}
	for rng_seed in [1, 2, 3, 4, 5, 6]:
		var engine := B.single(HIDDEN, B.behavior(2, 0, 0, rng_seed))
		engine.wait()
		cells[_map(engine).enemies[0]] = true
	assert_int(cells.size()).is_greater(1)


func test_the_wounded_threshold_decides_when_an_enemy_flees() -> void:
	for case: Array in [[40, CHASING], [60, FLEEING]]:
		var behavior := B.behavior()
		behavior.personalities[1].wounded_threshold = case[0]
		var engine := B.single(SEEN, behavior, B.combat([&"high", &"cautious"]))
		B.set_health(engine, 0, 3)
		engine.wait()
		assert_int(engine.enemy_mode(0)).is_equal(case[1])


func test_the_kind_initiative_decides_whether_an_enemy_chases() -> void:
	for case: Array in [[&"high", CHASING], [&"medium", WANDERING], [&"low", WANDERING]]:
		var engine := B.single(SEEN, B.behavior(), B.combat([case[0], &""]))
		engine.wait()
		assert_int(engine.enemy_mode(0)).is_equal(case[1])


func test_the_kind_personality_decides_whether_an_enemy_flees() -> void:
	for case: Array in [[&"steadfast", CHASING], [&"timid", FLEEING]]:
		var engine := B.single(SEEN, B.behavior(), B.combat([&"high", case[0]]))
		engine.wait()
		assert_int(engine.enemy_mode(0)).is_equal(case[1])


func test_a_spec_005_world_behaves_as_high_never_flee_radius_zero() -> void:
	var engine := V.single(["@..E..", "......"], null, B.combat())
	assert_bool(engine.world.has_behavior).is_false()
	assert_bool(engine.enemy_hostile(0)).is_true()
	B.set_health(engine, 0, 1)
	var rng_state := engine.state.behavior_rng_state
	engine.wait()
	assert_int(engine.enemy_mode(0)).is_equal(CHASING)
	var hidden := V.single(HIDDEN)
	hidden.wait()
	assert_vector(_map(hidden).enemies[0]).is_equal(Vector2i(2, 0))
	assert_int(engine.state.behavior_rng_state).is_equal(rng_state)


func test_a_world_without_combat_uses_the_defaults() -> void:
	var peaceful := B.single(SEEN, B.behavior(0, 0, 0, 7, &"steadfast", &"medium"))
	peaceful.wait()
	assert_bool(peaceful.enemy_hostile(0)).is_false()
	assert_int(peaceful.enemy_mode(0)).is_equal(WANDERING)
	var timid := B.single(SEEN, B.behavior(0, 0, 0, 7, &"timid", &"high"))
	timid.wait()
	assert_int(timid.enemy_mode(0)).is_equal(FLEEING)
