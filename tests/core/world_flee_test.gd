extends GdUnitTestSuite
## Personalities: flee-minded hostile enemies step away, attack only when cornered next to the
## player and never keep a last known cell (specs/006-enemy-ai/spec.md US4, FR-007, FR-011;
## research.md R5, R9).

const B := preload("res://tests/core/behavior_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")

const WANDERING := EnemyBehavior.Mode.WANDERING
const CHASING := EnemyBehavior.Mode.CHASING
const FLEEING := EnemyBehavior.Mode.FLEEING
const TIMID: Array[StringName] = [&"high", &"timid"]
const CAUTIOUS: Array[StringName] = [&"high", &"cautious"]
const STEADFAST: Array[StringName] = [&"high", &"steadfast"]


func _map(engine: WorldEngine) -> MapState:
	return engine.state.maps[engine.state.current_map]


func _timid(rows: Array[String]) -> WorldEngine:
	return B.single(rows, B.behavior(), B.combat(TIMID))


func test_in_an_open_room_the_enemy_steps_to_the_farthest_cell() -> void:
	var engine := _timid([".....", ".....", "..@E.", ".....", "....."])
	engine.wait()
	assert_array(_map(engine).enemies).is_equal([Vector2i(4, 2)])
	assert_int(engine.enemy_mode(0)).is_equal(FLEEING)
	assert_vector(_map(engine).last_known[0]).is_equal(B.NO_CELL)


func test_in_a_corridor_the_enemy_runs_along_it() -> void:
	var engine := _timid(["@.E.."])
	engine.wait()
	assert_array(_map(engine).enemies).is_equal([Vector2i(3, 0)])


func test_at_a_dead_end_away_from_the_player_the_enemy_stays() -> void:
	var engine := _timid(["@..E"])
	var health := engine.state.player_health
	engine.wait()
	assert_array(_map(engine).enemies).is_equal([Vector2i(3, 0)])
	assert_int(engine.enemy_mode(0)).is_equal(FLEEING)
	assert_int(engine.state.player_health).is_equal(health)


func test_next_to_the_player_with_a_farther_cell_it_steps_away() -> void:
	var engine := _timid(["@E.."])
	var health := engine.state.player_health
	engine.wait()
	assert_array(_map(engine).enemies).is_equal([Vector2i(2, 0)])
	assert_int(engine.state.player_health).is_equal(health)


func test_cornered_next_to_the_player_it_attacks() -> void:
	var engine := _timid(["@E"])
	var health := engine.state.player_health
	engine.wait()
	assert_array(_map(engine).enemies).is_equal([Vector2i(1, 0)])
	assert_int(engine.state.player_health).is_equal(health - 1)
	assert_int(engine.enemy_mode(0)).is_equal(FLEEING)


func test_cornered_without_combat_it_stays() -> void:
	var behavior := B.behavior(0, 0, 0, 7, &"timid")
	var engine := B.single(["@E"], behavior)
	engine.wait()
	assert_array(_map(engine).enemies).is_equal([Vector2i(1, 0)])
	assert_int(engine.enemy_mode(0)).is_equal(FLEEING)


func test_without_sight_a_flee_minded_enemy_forgets_and_wanders() -> void:
	var engine := _timid(["..E..", "#####", "@...."])
	_map(engine).last_known[0] = Vector2i(4, 0)
	engine.wait()
	assert_array(_map(engine).enemies).is_equal([Vector2i(2, 0)])
	assert_vector(_map(engine).last_known[0]).is_equal(B.NO_CELL)
	assert_int(engine.enemy_mode(0)).is_equal(WANDERING)


func test_a_hit_across_the_threshold_makes_it_flee_at_once() -> void:
	var engine := B.single(["@E..."], B.behavior(), B.combat(CAUTIOUS))
	B.set_health(engine, 0, 3)
	engine.attack(&"melee", Vector2i(1, 0))
	assert_int(_map(engine).health[0]).is_equal(2)
	assert_vector(_map(engine).last_known[0]).is_equal(B.NO_CELL)
	assert_array(_map(engine).enemies).is_equal([Vector2i(2, 0)])
	assert_int(engine.enemy_mode(0)).is_equal(FLEEING)


func test_above_the_threshold_a_cautious_enemy_chases() -> void:
	var engine := B.single(["@..E"], B.behavior(), B.combat(CAUTIOUS))
	B.set_health(engine, 0, 3)
	engine.wait()
	assert_array(_map(engine).enemies).is_equal([Vector2i(2, 0)])
	assert_int(engine.enemy_mode(0)).is_equal(CHASING)


func test_a_never_flee_enemy_wounded_to_one_keeps_chasing() -> void:
	var engine := B.single(["@..E"], B.behavior(), B.combat(STEADFAST))
	B.set_health(engine, 0, 1)
	engine.wait()
	assert_array(_map(engine).enemies).is_equal([Vector2i(2, 0)])
	assert_int(engine.enemy_mode(0)).is_equal(CHASING)


func test_a_peaceful_timid_enemy_flees_only_once_provoked() -> void:
	var engine := B.single(["@.E.."], B.behavior(), B.combat([&"medium", &"timid"]))
	engine.wait()
	assert_array(_map(engine).enemies).is_equal([Vector2i(2, 0)])
	assert_int(engine.enemy_mode(0)).is_equal(WANDERING)
	engine.attack(&"ranged", Vector2i(2, 0))
	assert_bool(engine.enemy_hostile(0)).is_true()
	assert_vector(_map(engine).last_known[0]).is_equal(B.NO_CELL)
	assert_array(_map(engine).enemies).is_equal([Vector2i(3, 0)])
	assert_int(engine.enemy_mode(0)).is_equal(FLEEING)


func test_a_flee_minded_enemy_hit_from_beyond_its_sight_records_nothing() -> void:
	var engine := B.single(["@.....E"], B.behavior(), B.combat(TIMID), V.vision(8, 3))
	engine.attack(&"ranged", Vector2i(6, 0))
	assert_bool(engine.state.outcomes[0].hit).is_true()
	assert_vector(_map(engine).last_known[0]).is_equal(B.NO_CELL)
	assert_array(_map(engine).enemies).is_equal([Vector2i(6, 0)])
	assert_int(engine.enemy_mode(0)).is_equal(WANDERING)


func test_reacquiring_sight_applies_the_current_personality() -> void:
	var rows: Array[String] = ["....E", ".....", "#####", "@...."]
	var engine := B.single(rows, B.behavior(), B.combat(CAUTIOUS))
	_map(engine).last_known[0] = Vector2i(0, 1)
	engine.wait()
	assert_vector(_map(engine).enemies[0]).is_equal(Vector2i(3, 0))
	B.set_health(engine, 0, 2)
	B.place(engine, Vector2i(1, 1))
	engine.wait()
	assert_int(engine.enemy_mode(0)).is_equal(FLEEING)
	assert_vector(_map(engine).last_known[0]).is_equal(B.NO_CELL)
	assert_vector(_map(engine).enemies[0]).is_equal(Vector2i(4, 0))
