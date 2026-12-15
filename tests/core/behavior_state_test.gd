extends GdUnitTestSuite
## The Spec 006 state fields: MapState lists, Pursuer fields, the behavior generator state and the
## initial hostility (specs/006-enemy-ai/data-model.md "MapState", "Pursuer", "WorldState").

const F := preload("res://tests/core/world_fixtures.gd")
const B := preload("res://tests/core/behavior_fixtures.gd")

const NO_CELL := Vector2i(-1, -1)
const WANDERING := EnemyBehavior.Mode.WANDERING
const CHASING := EnemyBehavior.Mode.CHASING


func _two() -> MapState:
	var map_state := MapState.new()
	map_state.add(Vector2i(1, 1), Vector2i(1, 1), 0, 6, 0)
	map_state.add(Vector2i(2, 2), Vector2i(3, 3), 1, 12, 1, NO_CELL, false, CHASING)
	return map_state


func test_add_keeps_the_new_lists_aligned_with_defaults() -> void:
	var map_state := _two()
	assert_array(map_state.hostile).is_equal([true, false])
	assert_array(map_state.modes).is_equal([WANDERING, CHASING])
	assert_array(map_state.wander_cells).is_equal([NO_CELL, NO_CELL])
	assert_array(map_state.pauses).is_equal([0, 0])


func test_remove_keeps_the_lists_aligned() -> void:
	var map_state := _two()
	map_state.wander_cells[1] = Vector2i(4, 4)
	map_state.pauses[1] = 2
	map_state.remove(0)
	assert_array(map_state.hostile).is_equal([false])
	assert_array(map_state.modes).is_equal([CHASING])
	assert_array(map_state.wander_cells).is_equal([Vector2i(4, 4)])
	assert_array(map_state.pauses).is_equal([2])


func test_a_copy_is_equal_and_independent() -> void:
	var map_state := _two()
	var copy := map_state.duplicate_state()
	assert_bool(copy.equals(map_state)).is_true()
	copy.hostile[0] = false
	assert_bool(map_state.hostile[0]).is_true()


func test_equals_sees_every_new_list() -> void:
	var map_state := _two()
	var changes: Array[Callable] = [
		func(m: MapState) -> void: m.hostile[0] = false,
		func(m: MapState) -> void: m.modes[0] = EnemyBehavior.Mode.FLEEING,
		func(m: MapState) -> void: m.wander_cells[0] = Vector2i(0, 0),
		func(m: MapState) -> void: m.pauses[0] = 1,
	]
	for change in changes:
		var copy := map_state.duplicate_state()
		change.call(copy)
		assert_bool(copy.equals(map_state)).is_false()


func test_a_pursuer_copies_and_compares_hostility_and_mode() -> void:
	var pursuer := Pursuer.new(1, Vector2i(0, 2), 5, 0, Vector2i.RIGHT, 0, 6, 3, true, CHASING)
	var copy := pursuer.duplicate_pursuer()
	assert_bool(copy.equals(pursuer)).is_true()
	assert_bool(copy.hostile).is_true()
	assert_int(copy.mode).is_equal(CHASING)
	copy.mode = WANDERING
	assert_bool(copy.equals(pursuer)).is_false()
	copy = pursuer.duplicate_pursuer()
	copy.hostile = false
	assert_bool(copy.equals(pursuer)).is_false()


func test_a_pursuer_defaults_to_hostile_and_wandering() -> void:
	var pursuer := Pursuer.new()
	assert_bool(pursuer.hostile).is_true()
	assert_int(pursuer.mode).is_equal(WANDERING)


func test_the_behavior_generator_state_is_copied_and_compared() -> void:
	var engine := B.single(["@..E"], B.behavior(2, 0, 1))
	var copy := engine.state.duplicate_state()
	assert_int(copy.behavior_rng_state).is_equal(engine.state.behavior_rng_state)
	assert_bool(copy.equals(engine.state)).is_true()
	copy.behavior_rng_state += 1
	assert_bool(copy.equals(engine.state)).is_false()


func test_the_initial_state_seeds_the_behavior_generator() -> void:
	var engine := B.single(["@..E"], B.behavior(2, 0, 1, 1234))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	assert_int(engine.state.behavior_rng_state).is_equal(rng.state)


func test_the_initial_hostility_follows_the_initiative() -> void:
	var combat := B.combat([&"high", &""], [&"medium", &""])
	var engine := B.single(["@..E", "B..."], B.behavior(), combat)
	assert_array(engine.state.maps[0].hostile).is_equal([true, false])
	var low := B.single(["@..E", "B..."], B.behavior(), B.combat([&"low", &""], [&"high", &""]))
	assert_array(low.state.maps[0].hostile).is_equal([false, true])
	assert_array(low.state.maps[0].modes).is_equal([WANDERING, WANDERING])


func test_without_behavior_data_every_enemy_is_hostile() -> void:
	var engine := B.single(["@..E", "B..."], null, B.combat())
	assert_array(engine.state.maps[0].hostile).is_equal([true, true])
