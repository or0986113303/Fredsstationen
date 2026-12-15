extends GdUnitTestSuite
## Pursuit across an edge with hostility: peaceful enemies stay, provoked ones pursue and arrive
## hostile with their mode (specs/006-enemy-ai/spec.md US3 scenario 7, FR-011; research.md R8;
## contracts/behavior-engine.md "Departure check and pursuit").

const F := preload("res://tests/core/world_fixtures.gd")
const B := preload("res://tests/core/behavior_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")

const CHASING := EnemyBehavior.Mode.CHASING
const MEDIUM: Array[StringName] = [&"medium", &""]


## Map a holds the player at its right edge and a raider two cells to the left; map b is open.
func _maps() -> Array:
	return [
		F.map(&"a", Vector2i(0, 0), ["......", "...E.@", "......"]),
		F.map(&"b", Vector2i(1, 0), ["......", "......", "......"]),
	]


func test_a_peaceful_enemy_neither_records_the_departure_nor_pursues() -> void:
	var engine := B.engine(_maps(), B.behavior(), B.combat(MEDIUM))
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
	assert_int(engine.state.current_map).is_equal(1)
	assert_int(engine.state.transit.size()).is_equal(0)
	assert_int(engine.state.maps[0].enemies.size()).is_equal(1)
	assert_vector(engine.state.maps[0].last_known[0]).is_equal(B.NO_CELL)


func test_a_provoked_enemy_pursues_and_arrives_hostile_with_its_mode() -> void:
	var engine := B.engine(_maps(), B.behavior(), B.combat(MEDIUM))
	engine.attack(&"ranged", Vector2i(3, 1))
	assert_bool(engine.enemy_hostile(0)).is_true()
	assert_int(engine.enemy_mode(0)).is_equal(CHASING)
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
	assert_int(engine.state.transit.size()).is_equal(1)
	var pursuer := engine.state.transit[0]
	assert_bool(pursuer.hostile).is_true()
	assert_int(pursuer.mode).is_equal(CHASING)
	assert_bool(engine.enemy_hostile(0)).is_true()
	assert_int(engine.enemy_mode(0)).is_equal(CHASING)
	# Step off the arrival cell (the facing cell the player stands on) so the pursuer can appear.
	assert_bool(engine.try_move(Vector2i.UP)).is_true()
	var turns := 0
	while not engine.state.transit.is_empty() and turns < 10:
		engine.wait()
		turns += 1
	var arrived := engine.state.maps[1]
	assert_array(arrived.ids).is_equal([0])
	assert_bool(arrived.hostile[0]).is_true()
	assert_vector(arrived.last_known[0]).is_equal(B.NO_CELL)
	assert_vector(arrived.wander_cells[0]).is_equal(B.NO_CELL)
	assert_int(arrived.pauses[0]).is_equal(0)


func test_an_arrival_reports_the_mode_it_left_with_until_it_acts() -> void:
	var engine := B.engine(_maps(), B.behavior(), B.combat(MEDIUM))
	engine.attack(&"ranged", Vector2i(3, 1))
	engine.try_move(Vector2i.RIGHT)
	# Walk away so the arrival does not see the player in its first turn on map b.
	var turns := 0
	while not engine.state.transit.is_empty() and turns < 10:
		engine.try_move(Vector2i.UP if engine.state.player.y > 0 else Vector2i.RIGHT)
		turns += 1
	assert_int(engine.state.maps[1].ids.size()).is_equal(1)
	assert_int(engine.enemy_mode(0)).is_equal(CHASING)


func test_a_flee_minded_enemy_within_the_distance_neither_records_nor_pursues() -> void:
	var engine := B.engine(_maps(), B.behavior(), B.combat([&"high", &"timid"]))
	_map_a(engine).last_known[0] = Vector2i(5, 1)
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
	assert_int(engine.state.transit.size()).is_equal(0)
	assert_vector(_map_a(engine).last_known[0]).is_equal(B.NO_CELL)
	var cell := _map_a(engine).enemies[0]
	for turn in 3:
		engine.wait()
	assert_vector(_map_a(engine).last_known[0]).is_equal(B.NO_CELL)
	assert_vector(_map_a(engine).enemies[0]).is_equal(cell)


func test_a_flee_minded_enemy_beyond_the_distance_records_nothing() -> void:
	var engine := B.engine(_maps(), B.behavior(), B.combat([&"high", &"timid"]), null, 1)
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
	assert_int(engine.state.transit.size()).is_equal(0)
	assert_vector(_map_a(engine).last_known[0]).is_equal(B.NO_CELL)


func _map_a(engine: WorldEngine) -> MapState:
	return engine.state.maps[0]


func test_without_behavior_data_the_spec_005_pursuit_is_kept() -> void:
	var engine := V.engine(_maps())
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
	assert_int(engine.state.transit.size()).is_equal(1)
	assert_bool(engine.state.transit[0].hostile).is_true()
