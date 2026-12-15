extends GdUnitTestSuite
## Tests of the walk home of enemies on maps the player is not on (User Story 2 scenario 5;
## specs/002-linked-maps/data-model.md "WorldEngine turn", step 1).

const F := preload("res://tests/core/world_fixtures.gd")
const OPEN9: Array[String] = [".........", ".........", ".........", ".........", "........."]


## Map a holds the player at (8, 1) and the rows given for row 2; map b is open. No pursuit.
func _engine(row: String) -> WorldEngine:
	var rows: Array[String] = [".........", "........@", row, ".........", "........."]
	var result := WorldParser.parse(
		F.world([F.map(&"a", Vector2i(0, 0), rows), F.map(&"b", Vector2i(1, 0), OPEN9)], 0)
	)
	assert_array(result.errors).is_empty()
	return WorldEngine.new(result.world)


func _turns(engine: WorldEngine, count: int) -> void:
	for step in count:
		engine.wait()


func test_enemy_walks_one_cell_a_turn_toward_home() -> void:
	var engine := _engine(".E.......")
	engine.state.maps[0].enemies[0] = Vector2i(6, 2)
	engine.try_move(Vector2i.RIGHT)  # the crossing turn counts
	_turns(engine, 2)
	assert_that(engine.state.maps[0].enemies[0]).is_equal(Vector2i(3, 2))
	_turns(engine, 2)
	assert_that(engine.state.maps[0].enemies[0]).is_equal(Vector2i(1, 2))
	_turns(engine, 3)
	assert_that(engine.state.maps[0].enemies[0]).is_equal(Vector2i(1, 2))


func test_returning_player_finds_enemies_where_the_walk_took_them() -> void:
	var engine := _engine(".E.......")
	engine.state.maps[0].enemies[0] = Vector2i(6, 2)
	engine.try_move(Vector2i.RIGHT)
	_turns(engine, 2)
	assert_bool(engine.try_move(Vector2i.LEFT)).is_true()
	assert_int(engine.state.current_map).is_equal(0)
	# Chases again from (3, 2) toward the player at (8, 1).
	assert_that(engine.state.maps[0].enemies[0]).is_equal(Vector2i(4, 2))


## Spec 006 (research.md R13): the walk home takes the shortest way around the wall at (3, 2).
func test_a_wall_in_the_way_is_walked_around() -> void:
	var engine := _engine(".E.#.....")
	engine.state.maps[0].enemies[0] = Vector2i(6, 2)
	engine.try_move(Vector2i.RIGHT)
	_turns(engine, 2)
	assert_that(engine.state.maps[0].enemies[0]).is_equal(Vector2i(4, 3))
	_turns(engine, 4)
	assert_that(engine.state.maps[0].enemies[0]).is_equal(Vector2i(1, 2))


func test_enemies_on_home_stay_and_others_do_not_step_onto_them() -> void:
	var engine := _engine(".EE......")
	engine.state.maps[0].enemies[0] = Vector2i(3, 2)
	engine.try_move(Vector2i.RIGHT)
	_turns(engine, 3)
	var enemies := engine.state.maps[0].enemies
	assert_that(enemies[0]).is_equal(Vector2i(3, 2))
	assert_that(enemies[1]).is_equal(Vector2i(2, 2))
	var homes: Array[Vector2i] = [Vector2i(1, 2), Vector2i(2, 2)]
	assert_that(engine.state.maps[0].homes).is_equal(homes)
