extends GdUnitTestSuite
## Shortest-way steps in the world engine: chasing, searching, forgetting, the walk home, the
## occupied home, worlds without vision, turn order and the reported mode
## (specs/006-enemy-ai/spec.md US1, FR-001 to FR-003, FR-011; research.md R3, R12).

const F := preload("res://tests/core/world_fixtures.gd")
const B := preload("res://tests/core/behavior_fixtures.gd")

const WANDERING := EnemyBehavior.Mode.WANDERING
const CHASING := EnemyBehavior.Mode.CHASING
const SEARCHING := EnemyBehavior.Mode.SEARCHING

## A raider at (2, 0) above a wall with a gap at both ends; the player sits in a closed room below,
## out of sight and out of reach.
const BEHIND_WALL: Array[String] = ["..E...", ".####.", "......", "######", "@....."]


func _enemies(engine: WorldEngine) -> Array[Vector2i]:
	return engine.state.maps[engine.state.current_map].enemies


## A clear line of sight is itself a way of Manhattan length, so a seen player is always chased
## along a straight-line-shortening step; the walls matter once sight is lost (the search below).
func test_a_seen_player_is_chased_and_remembered() -> void:
	var engine := B.single(["@....", ".....", "....E"], B.behavior())
	engine.wait()
	assert_array(_enemies(engine)).is_equal([Vector2i(3, 2)])
	assert_int(engine.enemy_mode(0)).is_equal(CHASING)
	assert_vector(engine.state.maps[0].last_known[0]).is_equal(Vector2i(0, 0))


func test_a_last_known_cell_behind_a_wall_is_searched_by_the_shortest_way() -> void:
	var engine := B.single(BEHIND_WALL, B.behavior())
	engine.state.maps[0].last_known[0] = Vector2i(2, 2)
	var way: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2)
	]
	for cell in way:
		engine.wait()
		assert_array(_enemies(engine)).is_equal([cell])
		assert_int(engine.enemy_mode(0)).is_equal(SEARCHING)
	engine.wait()
	assert_array(_enemies(engine)).is_equal([Vector2i(2, 2)])
	assert_int(engine.enemy_mode(0)).is_equal(SEARCHING)
	assert_vector(engine.state.maps[0].last_known[0]).is_equal(B.NO_CELL)
	engine.wait()
	assert_array(_enemies(engine)).is_equal([Vector2i(1, 2)])
	assert_int(engine.enemy_mode(0)).is_equal(WANDERING)


func test_an_unreachable_last_known_cell_is_forgotten() -> void:
	var engine := B.single(BEHIND_WALL, B.behavior())
	engine.state.maps[0].last_known[0] = Vector2i(5, 4)
	engine.wait()
	assert_array(_enemies(engine)).is_equal([Vector2i(2, 0)])
	assert_vector(engine.state.maps[0].last_known[0]).is_equal(B.NO_CELL)
	assert_int(engine.enemy_mode(0)).is_equal(SEARCHING)


func test_a_search_whose_only_first_step_is_taken_is_forgotten() -> void:
	var engine := B.single(["..EE.", "#####", "@...."], B.behavior())
	engine.state.maps[0].last_known[0] = Vector2i(4, 0)
	engine.wait()
	assert_array(_enemies(engine)).is_equal([Vector2i(2, 0), Vector2i(3, 0)])
	assert_vector(engine.state.maps[0].last_known[0]).is_equal(B.NO_CELL)
	assert_int(engine.enemy_mode(0)).is_equal(SEARCHING)


func test_an_adjacent_enemy_stays_without_combat() -> void:
	var engine := B.single(["@E.."], B.behavior())
	engine.wait()
	assert_array(_enemies(engine)).is_equal([Vector2i(1, 0)])
	assert_int(engine.enemy_mode(0)).is_equal(CHASING)


func test_an_adjacent_enemy_attacks_with_combat() -> void:
	var engine := B.single(["@E.."], B.behavior(), B.combat())
	var health := engine.state.player_health
	engine.wait()
	assert_array(_enemies(engine)).is_equal([Vector2i(1, 0)])
	assert_int(engine.state.player_health).is_equal(health - 1)
	assert_int(engine.enemy_mode(0)).is_equal(CHASING)


func test_the_walk_home_goes_around_a_wall() -> void:
	var engine := B.single(BEHIND_WALL, B.behavior())
	_enemies(engine)[0] = Vector2i(2, 2)
	var way: Array[Vector2i] = [
		Vector2i(1, 2), Vector2i(0, 2), Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 0)
	]
	for cell in way:
		engine.wait()
		assert_array(_enemies(engine)).is_equal([cell])
		assert_int(engine.enemy_mode(0)).is_equal(WANDERING)
	engine.wait()
	assert_array(_enemies(engine)).is_equal([Vector2i(2, 0)])
	engine.wait()
	assert_array(_enemies(engine)).is_equal([Vector2i(2, 0)])


func test_an_enemy_next_to_its_occupied_home_waits_and_then_enters() -> void:
	var engine := B.single(["E..", "E..", "###", "@.."], B.behavior())
	var enemies := _enemies(engine)
	enemies[0] = Vector2i(1, 0)
	enemies[1] = Vector2i(0, 0)
	engine.wait()
	assert_array(_enemies(engine)).is_equal([Vector2i(1, 0), Vector2i(0, 1)])
	assert_int(engine.enemy_mode(0)).is_equal(WANDERING)
	engine.wait()
	assert_array(_enemies(engine)).is_equal([Vector2i(0, 0), Vector2i(0, 1)])


func test_without_vision_enemies_chase_by_the_shortest_way() -> void:
	var resource := F.world([F.map(&"a", Vector2i(0, 0), ["..E...", ".####.", "..@..."])])
	var engine := WorldEngine.new(WorldParser.parse(resource).world)
	engine.wait()
	assert_array(_enemies(engine)).is_equal([Vector2i(1, 0)])
	assert_int(engine.enemy_mode(0)).is_equal(CHASING)


func test_without_vision_enemies_walk_home_by_the_shortest_way() -> void:
	var resource := (
		F
		. world(
			[
				F.map(&"a", Vector2i(0, 0), ["@.....", "......", "......"]),
				F.map(&"b", Vector2i(1, 0), ["..E...", ".####.", "......"]),
			]
		)
	)
	var engine := WorldEngine.new(WorldParser.parse(resource).world)
	engine.state.maps[1].enemies[0] = Vector2i(2, 2)
	engine.wait()
	assert_array(engine.state.maps[1].enemies).is_equal([Vector2i(1, 2)])
	assert_int(engine.enemy_mode(0)).is_equal(WANDERING)


func test_an_earlier_enemy_new_cell_blocks_a_later_one() -> void:
	var engine := B.single(["@..", ".E.", "E.."], B.behavior())
	engine.wait()
	assert_array(_enemies(engine)).is_equal([Vector2i(0, 1), Vector2i(0, 2)])
	assert_int(engine.enemy_mode(0)).is_equal(CHASING)
	assert_int(engine.enemy_mode(1)).is_equal(CHASING)


func test_an_enemy_skipped_by_the_fatal_attack_keeps_its_mode() -> void:
	var engine := B.single(["@E...E"], B.behavior(), B.combat())
	engine.state.player_health = 1
	engine.state.maps[0].modes[1] = SEARCHING
	engine.wait()
	assert_bool(engine.state.is_defeated()).is_true()
	assert_int(engine.enemy_mode(0)).is_equal(CHASING)
	assert_int(engine.enemy_mode(1)).is_equal(SEARCHING)
	assert_array(_enemies(engine)).is_equal([Vector2i(1, 0), Vector2i(5, 0)])


func test_the_mode_of_an_unknown_id_is_minus_one() -> void:
	var engine := B.single(["@E.."], B.behavior())
	assert_int(engine.enemy_mode(0)).is_equal(WANDERING)
	assert_int(engine.enemy_mode(7)).is_equal(-1)
	assert_int(engine.enemy_mode(-1)).is_equal(-1)
