extends GdUnitTestSuite
## Enemy perception and the last known cell (FR-006, FR-007; User Story 2 scenarios 1, 2, 4-7, 9;
## specs/005-field-of-view/research.md R6; reviews C01, C04 and design review C02).

const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")
const NO_CELL := MapState.NO_CELL
## 10 x 4, open; the enemy starts (and lives) at (9, 0).
const OPEN: Array[String] = ["@........E", "..........", "..........", ".........."]


static func _open(enemy_range: int = 2) -> WorldEngine:
	return V.single(OPEN, V.vision(8, enemy_range))


func test_an_enemy_that_sees_the_player_chases_and_records_the_cell() -> void:
	var engine := V.single(["@.....E"], V.vision(8, 6))
	engine.wait()
	assert_vector(engine.state.maps[0].enemies[0]).is_equal(Vector2i(5, 0))
	assert_vector(engine.state.maps[0].last_known[0]).is_equal(Vector2i(0, 0))


func test_an_adjacent_enemy_always_sees_and_attacks() -> void:
	var engine := V.single(["@E"], V.vision(8, 1), C.fixed(100, 1, 3))
	engine.wait()
	assert_int(engine.state.outcomes.size()).is_equal(1)
	assert_int(engine.state.player_health).is_less(20)
	assert_vector(engine.state.maps[0].last_known[0]).is_equal(Vector2i(0, 0))


func test_an_unseeing_enemy_without_memory_walks_home_even_toward_the_player() -> void:
	var engine := V.single(["@...E......"], V.vision(8, 2))
	engine.state.maps[0].enemies[0] = Vector2i(7, 0)
	engine.wait()
	assert_vector(engine.state.maps[0].enemies[0]).is_equal(Vector2i(6, 0))
	assert_vector(engine.state.maps[0].last_known[0]).is_equal(NO_CELL)


func test_an_unseeing_enemy_at_home_stays() -> void:
	var engine := _open()
	engine.wait()
	assert_vector(engine.state.maps[0].enemies[0]).is_equal(Vector2i(9, 0))


func test_an_unseeing_enemy_steps_toward_its_last_known_cell_not_the_player() -> void:
	var engine := _open()
	engine.state.maps[0].last_known[0] = Vector2i(9, 3)
	engine.wait()
	assert_vector(engine.state.maps[0].enemies[0]).is_equal(Vector2i(9, 1))
	assert_vector(engine.state.maps[0].last_known[0]).is_equal(Vector2i(9, 3))


func test_it_follows_its_memory_when_the_player_stands_beyond_it_in_a_corridor() -> void:
	var engine := V.single(["@........E"], V.vision(8, 2))
	engine.state.maps[0].last_known[0] = Vector2i(5, 0)
	engine.wait()
	assert_vector(engine.state.maps[0].enemies[0]).is_equal(Vector2i(8, 0))
	assert_vector(engine.state.maps[0].last_known[0]).is_equal(Vector2i(5, 0))


func test_landing_on_the_last_known_cell_clears_it_with_one_step() -> void:
	var engine := _open()
	engine.state.maps[0].enemies[0] = Vector2i(9, 2)
	engine.state.maps[0].last_known[0] = Vector2i(9, 3)
	engine.wait()
	assert_vector(engine.state.maps[0].enemies[0]).is_equal(Vector2i(9, 3))
	assert_vector(engine.state.maps[0].last_known[0]).is_equal(NO_CELL)
	engine.wait()
	assert_vector(engine.state.maps[0].enemies[0]).is_equal(Vector2i(9, 2))


func test_a_hidden_crossing_right_after_the_arrival_is_not_followed() -> void:
	var maps := [
		F.map(&"a", Vector2i(0, 0), [".....@", "......", "...E.."]),
		F.map(&"b", Vector2i(1, 0), ["......", "......", "......"]),
	]
	var engine := V.engine(maps, V.vision(8, 1))
	engine.state.maps[0].last_known[0] = Vector2i(4, 2)
	engine.wait()
	assert_vector(engine.state.maps[0].last_known[0]).is_equal(NO_CELL)
	engine.try_move(Vector2i.RIGHT)
	assert_int(engine.state.current_map).is_equal(1)
	assert_int(engine.state.transit.size()).is_equal(0)
	assert_int(engine.state.maps[0].enemies.size()).is_equal(1)


func test_a_refused_step_clears_the_memory_and_the_walk_home_starts_next() -> void:
	var engine := V.single(["@#....", ".#E...", ".#...."], V.vision(8, 1))
	engine.state.maps[0].homes[0] = Vector2i(4, 1)
	engine.state.maps[0].last_known[0] = Vector2i(0, 1)
	engine.wait()
	assert_vector(engine.state.maps[0].enemies[0]).is_equal(Vector2i(2, 1))
	assert_vector(engine.state.maps[0].last_known[0]).is_equal(NO_CELL)
	engine.wait()
	assert_vector(engine.state.maps[0].enemies[0]).is_equal(Vector2i(3, 1))


func test_seeing_the_player_again_replaces_the_memory() -> void:
	var engine := _open()
	engine.state.maps[0].last_known[0] = Vector2i(9, 3)
	engine.state.player = Vector2i(8, 1)
	engine.wait()
	assert_vector(engine.state.maps[0].last_known[0]).is_equal(Vector2i(8, 1))


func test_sight_is_checked_after_the_players_action() -> void:
	var engine := V.single(["@...E"], V.vision(8, 2))
	engine.state.player = Vector2i(1, 0)
	engine.try_move(Vector2i.RIGHT)
	assert_vector(engine.state.maps[0].last_known[0]).is_equal(Vector2i(2, 0))
	assert_vector(engine.state.maps[0].enemies[0]).is_equal(Vector2i(3, 0))


func test_enemies_on_other_maps_follow_their_memory_then_go_home() -> void:
	var maps := [
		F.map(&"a", Vector2i(0, 0), ["@.....", "......", "......"]),
		F.map(&"b", Vector2i(1, 0), ["E.....", "......", "......"]),
	]
	var engine := V.engine(maps, V.vision(8, 6))
	engine.state.maps[1].last_known[0] = Vector2i(2, 0)
	engine.wait()
	assert_vector(engine.state.maps[1].enemies[0]).is_equal(Vector2i(1, 0))
	engine.wait()
	assert_vector(engine.state.maps[1].enemies[0]).is_equal(Vector2i(2, 0))
	assert_vector(engine.state.maps[1].last_known[0]).is_equal(NO_CELL)
	engine.wait()
	assert_vector(engine.state.maps[1].enemies[0]).is_equal(Vector2i(1, 0))


func test_a_world_without_vision_keeps_the_spec_002_chase() -> void:
	var engine := C.engine([F.map(&"a", Vector2i(0, 0), OPEN)], null)
	engine.wait()
	assert_vector(engine.state.maps[0].enemies[0]).is_equal(Vector2i(8, 0))
