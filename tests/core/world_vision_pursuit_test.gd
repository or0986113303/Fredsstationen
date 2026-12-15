extends GdUnitTestSuite
## The departure sight check and pursuit by chasing enemies only (FR-008; User Story 2 scenario 8;
## specs/005-field-of-view/research.md R7; reviews C02 and C07).

const F := preload("res://tests/core/world_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")
const NO_CELL := MapState.NO_CELL
## The player stands on the right edge of map a at (7, 1); the enemy at (4, 1) sees it.
const OPEN_A: Array[String] = ["........", "....E..@", "........"]
## The same with a wall column at x = 5 between the enemy and the player.
const WALLED_A: Array[String] = [".....#..", "....E#.@", ".....#.."]
const B: Array[String] = ["........", "........", "........"]


static func _maps(rows_a: Array[String]) -> Array:
	return [F.map(&"a", Vector2i(0, 0), rows_a), F.map(&"b", Vector2i(1, 0), B)]


static func _engine(rows_a: Array[String], distance: int = 6) -> WorldEngine:
	return V.engine(_maps(rows_a), V.vision(8, 6), null, distance)


func test_an_enemy_that_sees_only_the_departure_cell_pursues() -> void:
	var engine := _engine(OPEN_A)
	assert_vector(engine.state.maps[0].last_known[0]).is_equal(NO_CELL)
	engine.try_move(Vector2i.RIGHT)
	assert_int(engine.state.transit.size()).is_equal(1)
	assert_int(engine.state.maps[0].enemies.size()).is_equal(0)


func test_the_same_enemy_behind_a_wall_stays() -> void:
	var engine := _engine(WALLED_A)
	engine.try_move(Vector2i.RIGHT)
	assert_int(engine.state.transit.size()).is_equal(0)
	assert_int(engine.state.maps[0].enemies.size()).is_equal(1)
	assert_vector(engine.state.maps[0].last_known[0]).is_equal(NO_CELL)


func test_an_enemy_with_an_older_memory_pursues_without_sight() -> void:
	var engine := _engine(WALLED_A)
	engine.state.maps[0].last_known[0] = Vector2i(2, 2)
	engine.try_move(Vector2i.RIGHT)
	assert_int(engine.state.transit.size()).is_equal(1)


func test_an_enemy_beyond_the_distance_remembers_the_departure_cell_and_walks_there() -> void:
	var engine := _engine(OPEN_A, 2)
	engine.state.maps[0].last_known[0] = Vector2i(0, 1)
	engine.try_move(Vector2i.RIGHT)
	assert_int(engine.state.transit.size()).is_equal(0)
	assert_vector(engine.state.maps[0].last_known[0]).is_equal(Vector2i(7, 1))
	assert_vector(engine.state.maps[0].enemies[0]).is_equal(Vector2i(5, 1))


func test_a_pursuer_joins_the_new_map_without_memory() -> void:
	var engine := _engine(OPEN_A)
	engine.try_move(Vector2i.RIGHT)
	engine.try_move(Vector2i.DOWN)
	engine.try_move(Vector2i.DOWN)
	var turns := 0
	while engine.state.maps[1].enemies.is_empty() and turns < 10:
		engine.try_move(Vector2i.RIGHT)
		turns += 1
	assert_int(engine.state.maps[1].enemies.size()).is_equal(1)
	assert_vector(engine.state.maps[1].last_known[0]).is_equal(NO_CELL)


func test_a_world_without_vision_keeps_the_spec_002_pursuit() -> void:
	var result := WorldParser.parse(F.world(_maps(WALLED_A)))
	var engine := WorldEngine.new(result.world)
	engine.try_move(Vector2i.RIGHT)
	assert_int(engine.state.transit.size()).is_equal(1)
