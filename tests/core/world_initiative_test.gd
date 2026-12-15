extends GdUnitTestSuite
## Initiative and provocation: peaceful enemies ignore the player, rolled attacks make them
## hostile until restart (specs/006-enemy-ai/spec.md US3, FR-005, FR-006, FR-011; research.md R8).

const B := preload("res://tests/core/behavior_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")

const WANDERING := EnemyBehavior.Mode.WANDERING
const CHASING := EnemyBehavior.Mode.CHASING
const SEARCHING := EnemyBehavior.Mode.SEARCHING
const MEDIUM: Array[StringName] = [&"medium", &""]
const LOW: Array[StringName] = [&"low", &""]
const DEFAULT: Array[StringName] = [&"", &""]


func _map(engine: WorldEngine) -> MapState:
	return engine.state.maps[engine.state.current_map]


func test_high_initiative_chases_from_the_start() -> void:
	var engine := B.single(["@...E"], B.behavior(), B.combat())
	assert_bool(engine.enemy_hostile(0)).is_true()
	engine.wait()
	assert_array(_map(engine).enemies).is_equal([Vector2i(3, 0)])
	assert_int(engine.enemy_mode(0)).is_equal(CHASING)


func test_a_peaceful_enemy_next_to_the_player_ignores_them() -> void:
	var engine := B.single(["@E...", "....."], B.behavior(2, 0, 1), B.combat(MEDIUM))
	var health := engine.state.player_health
	for turn in 10:
		engine.wait()
		assert_vector(_map(engine).last_known[0]).is_equal(B.NO_CELL)
		assert_int(engine.enemy_mode(0)).is_equal(WANDERING)
	assert_int(engine.state.player_health).is_equal(health)
	assert_bool(engine.enemy_hostile(0)).is_false()


func test_a_peaceful_low_enemy_walks_home_past_the_player() -> void:
	var engine := B.single(["@....", "....B"], B.behavior(2, 0, 1), B.combat(DEFAULT, LOW))
	_map(engine).enemies[0] = Vector2i(1, 1)
	for turn in 3:
		engine.wait()
	assert_array(_map(engine).enemies).is_equal([Vector2i(4, 1)])
	assert_vector(_map(engine).last_known[0]).is_equal(B.NO_CELL)
	assert_int(engine.enemy_mode(0)).is_equal(WANDERING)


func test_a_hit_provokes_and_the_enemy_acts_as_hostile_in_the_same_turn() -> void:
	var engine := B.single(["@E...", "....."], B.behavior(2, 0, 1), B.combat(MEDIUM))
	_map(engine).wander_cells[0] = Vector2i(4, 1)
	var health := engine.state.player_health
	assert_bool(engine.attack(&"melee", Vector2i(1, 0))).is_true()
	assert_bool(engine.enemy_hostile(0)).is_true()
	assert_vector(_map(engine).wander_cells[0]).is_equal(B.NO_CELL)
	assert_vector(_map(engine).last_known[0]).is_equal(Vector2i(0, 0))
	assert_int(engine.state.player_health).is_equal(health - 1)
	assert_int(engine.enemy_mode(0)).is_equal(CHASING)


func test_a_miss_provokes_too() -> void:
	var engine := B.single(["@E..."], B.behavior(), B.combat(MEDIUM, DEFAULT, 0))
	engine.attack(&"melee", Vector2i(1, 0))
	assert_bool(engine.state.outcomes[0].hit).is_false()
	assert_bool(engine.enemy_hostile(0)).is_true()


func test_attacks_that_do_not_reach_do_not_provoke() -> void:
	var too_far := B.single(["@.E.."], B.behavior(), B.combat(MEDIUM))
	assert_bool(too_far.attack(&"melee", Vector2i(2, 0))).is_true()
	assert_int(too_far.state.outcomes[0].reach).is_equal(AttackOutcome.Reach.TOO_FAR)
	assert_bool(too_far.enemy_hostile(0)).is_false()
	# The enemy sees the player along its own line; the player's line of fire hits (2, 1).
	var blocked := B.single(["@....", "..#.E"], B.behavior(), B.combat(MEDIUM))
	assert_bool(blocked.attack(&"ranged", Vector2i(4, 1))).is_true()
	assert_int(blocked.state.outcomes[0].reach).is_equal(AttackOutcome.Reach.BLOCKED)
	assert_bool(blocked.enemy_hostile(0)).is_false()


func test_a_defeated_peaceful_enemy_is_removed() -> void:
	var engine := B.single(["@E..."], B.behavior(), B.combat(MEDIUM, DEFAULT, 100, 6))
	engine.attack(&"melee", Vector2i(1, 0))
	assert_array(_map(engine).enemies).is_empty()
	assert_array(_map(engine).hostile).is_empty()
	assert_bool(engine.enemy_hostile(0)).is_false()
	assert_int(engine.enemy_mode(0)).is_equal(-1)


func test_a_provoked_enemy_stays_hostile_after_forgetting() -> void:
	var rows: Array[String] = ["@E...", ".....", "#####", "....."]
	var engine := B.single(rows, B.behavior(2, 0, 1), B.combat(MEDIUM))
	engine.attack(&"melee", Vector2i(1, 0))
	B.place(engine, Vector2i(0, 3))
	_map(engine).last_known[0] = B.NO_CELL
	engine.wait()
	assert_int(engine.enemy_mode(0)).is_equal(WANDERING)
	assert_bool(engine.enemy_hostile(0)).is_true()
	B.place(engine, Vector2i(0, 1))
	engine.wait()
	assert_int(engine.enemy_mode(0)).is_equal(CHASING)


func test_a_high_enemy_hit_from_beyond_its_sight_searches_the_player_cell() -> void:
	var engine := B.single(["@.....E"], B.behavior(), B.combat(), V.vision(8, 4))
	engine.attack(&"ranged", Vector2i(6, 0))
	assert_bool(engine.state.outcomes[0].hit).is_true()
	assert_vector(_map(engine).last_known[0]).is_equal(Vector2i(0, 0))
	assert_array(_map(engine).enemies).is_equal([Vector2i(5, 0)])
	assert_int(engine.enemy_mode(0)).is_equal(SEARCHING)


func test_restart_makes_medium_and_low_enemies_peaceful_again() -> void:
	var engine := B.single(["@E..B"], B.behavior(), B.combat(MEDIUM, LOW))
	engine.attack(&"melee", Vector2i(1, 0))
	assert_bool(engine.enemy_hostile(0)).is_true()
	engine.reset()
	assert_bool(engine.enemy_hostile(0)).is_false()
	assert_bool(engine.enemy_hostile(1)).is_false()
	assert_int(engine.enemy_mode(0)).is_equal(WANDERING)


func test_a_provoked_low_enemy_goes_home_once_it_forgets() -> void:
	var rows: Array[String] = ["@B...", ".....", "#####", "....."]
	var engine := B.single(rows, B.behavior(2, 0, 1), B.combat(DEFAULT, LOW))
	engine.attack(&"melee", Vector2i(1, 0))
	assert_bool(engine.enemy_hostile(0)).is_true()
	_map(engine).enemies[0] = Vector2i(3, 1)
	B.place(engine, Vector2i(0, 3))
	_map(engine).last_known[0] = B.NO_CELL
	var rng_state := engine.state.behavior_rng_state
	for turn in 3:
		engine.wait()
	assert_array(_map(engine).enemies).is_equal([Vector2i(1, 0)])
	assert_int(engine.state.behavior_rng_state).is_equal(rng_state)
	assert_bool(engine.enemy_hostile(0)).is_true()


func test_visible_peaceful_enemies_can_be_selected_and_attacked() -> void:
	var engine := B.single(["@E...", "....B"], B.behavior(), B.combat(MEDIUM, LOW))
	assert_array(engine.enemy_ids()).is_equal([0, 1])
	assert_array(engine.targets(&"melee")).is_equal([Vector2i(1, 0)])
	assert_int(engine.enemy_at(Vector2i(4, 1))).is_equal(1)
	assert_bool(engine.attack(&"ranged", Vector2i(4, 1))).is_true()
	assert_bool(engine.state.outcomes[0].hit).is_true()


func test_provocation_shows_in_the_mode_only_after_the_next_action() -> void:
	# The raider kills the player before the provoked brute acts, so the brute keeps its mode.
	var engine := B.single(["@E", "B."], B.behavior(), B.combat(DEFAULT, MEDIUM))
	engine.state.player_health = 1
	engine.attack(&"melee", Vector2i(0, 1))
	assert_bool(engine.state.is_defeated()).is_true()
	assert_bool(engine.enemy_hostile(1)).is_true()
	assert_int(engine.enemy_mode(1)).is_equal(WANDERING)


func test_unknown_ids_are_not_hostile() -> void:
	var engine := B.single(["@E..."], B.behavior())
	assert_bool(engine.enemy_hostile(5)).is_false()
	assert_bool(engine.enemy_hostile(-1)).is_false()
