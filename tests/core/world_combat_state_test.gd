extends GdUnitTestSuite
## Tests of the combat parts of WorldParser, World, WorldState, MapState and Pursuer
## (specs/003-turn-based-combat/data-model.md "World", "Runtime state").

const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")


func _resource(combat: CombatResource) -> WorldResource:
	var resource := (
		F
		. world(
			[
				F.map(&"a", Vector2i(0, 0), ["E.B", ".@.", "..."]),
				F.map(&"b", Vector2i(1, 0), ["...", "..B", "..."]),
			]
		)
	)
	resource.combat = combat
	return resource


func _world() -> World:
	return WorldParser.parse(_resource(C.combat())).world


func _ints(list: Array) -> Array[int]:
	var values: Array[int] = []
	for value: int in list:
		values.append(value)
	return values


func test_glyphs_give_the_enemy_kinds() -> void:
	var result := WorldParser.parse(_resource(C.combat()))
	assert_array(result.errors).is_empty()
	var world := result.world
	assert_object(world.combat).is_not_null()
	assert_that(world.map_kinds[0]).is_equal(_ints([0, 1]))
	assert_that(world.map_kinds[1]).is_equal(_ints([1]))


func test_combat_errors_are_prefixed() -> void:
	var combat := C.combat()
	combat.hit_chance_min = -1
	combat.player.defense = -1
	var result := WorldParser.parse(_resource(combat))
	assert_object(result.world).is_null()
	(
		assert_array(result.errors)
		. contains(
			[
				"combat: hit chance minimum -1 is outside 0..100",
				"combat: player: defense -1 is negative",
			]
		)
	)


func test_a_glyph_of_no_kind_is_an_unknown_character_of_the_map() -> void:
	var combat := C.combat()
	combat.enemy_kinds.remove_at(1)
	var result := WorldParser.parse(_resource(combat))
	(
		assert_array(result.errors)
		. contains_exactly(
			[
				"map 'a': row 0, column 2: unknown character 'B' (use # . @ E)",
				"map 'b': row 1, column 2: unknown character 'B' (use # . @ E)",
				"the world has no player start '@'",
			]
		)
	)


func test_a_world_without_combat_keeps_the_spec_002_rules() -> void:
	var resource := F.world([F.map(&"a", Vector2i(0, 0), ["E.E", ".@.", "..."])])
	var world := WorldParser.parse(resource).world
	assert_object(world.combat).is_null()
	assert_that(world.map_kinds[0]).is_equal(_ints([0, 0]))
	var state := WorldState.initial(world)
	assert_int(state.player_health).is_equal(0)
	assert_that(state.maps[0].health).is_equal(_ints([0, 0]))
	assert_bool(state.is_defeated()).is_false()
	var errors := WorldParser.parse(_resource(null)).errors
	assert_array(errors).contains(["map 'a': row 0, column 2: unknown character 'B' (use # . @ E)"])


func test_initial_state_with_combat() -> void:
	var state := WorldState.initial(_world())
	assert_int(state.player_health).is_equal(20)
	assert_that(state.maps[0].kinds).is_equal(_ints([0, 1]))
	assert_that(state.maps[0].health).is_equal(_ints([6, 12]))
	assert_that(state.maps[1].kinds).is_equal(_ints([1]))
	assert_that(state.maps[1].health).is_equal(_ints([12]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261213
	assert_int(state.rng_state).is_equal(rng.state)
	assert_array(state.outcomes).is_empty()
	assert_bool(state.is_defeated()).is_false()
	state.player_health = 0
	assert_bool(state.is_defeated()).is_true()


func test_map_state_keeps_the_four_lists_aligned() -> void:
	var map := MapState.new()
	map.add(Vector2i(1, 1), Vector2i(1, 2), 1, 12)
	map.add(Vector2i(3, 3), Vector2i(3, 3))
	map.add(Vector2i(4, 4), Vector2i(4, 5), 0, 6)
	map.remove(1)
	var enemies: Array[Vector2i] = [Vector2i(1, 1), Vector2i(4, 4)]
	var homes: Array[Vector2i] = [Vector2i(1, 2), Vector2i(4, 5)]
	assert_that(map.enemies).is_equal(enemies)
	assert_that(map.homes).is_equal(homes)
	assert_that(map.kinds).is_equal(_ints([1, 0]))
	assert_that(map.health).is_equal(_ints([12, 6]))


func test_map_state_copy_and_equality_cover_kinds_and_health() -> void:
	var map := MapState.new()
	map.add(Vector2i(1, 1), Vector2i(1, 1), 1, 12)
	var copy := map.duplicate_state()
	assert_bool(copy.equals(map)).is_true()
	copy.health[0] = 11
	assert_bool(copy.equals(map)).is_false()
	assert_int(map.health[0]).is_equal(12)
	copy = map.duplicate_state()
	copy.kinds[0] = 0
	assert_bool(copy.equals(map)).is_false()


func test_pursuer_carries_kind_and_health() -> void:
	var pursuer := Pursuer.new(1, Vector2i(0, 2), 5, 3, Vector2i.RIGHT, 1, 9)
	var copy := pursuer.duplicate_pursuer()
	assert_int(copy.kind).is_equal(1)
	assert_int(copy.health).is_equal(9)
	assert_bool(copy.equals(pursuer)).is_true()
	copy.health = 8
	assert_bool(copy.equals(pursuer)).is_false()
	copy = pursuer.duplicate_pursuer()
	copy.kind = 0
	assert_bool(copy.equals(pursuer)).is_false()


func test_world_state_copy_and_equality_cover_the_combat_fields() -> void:
	var state := WorldState.initial(_world())
	state.outcomes.append(AttackOutcome.new(-1, 0, &"melee", true, 3, false))
	var copy := state.duplicate_state()
	assert_bool(copy.equals(state)).is_true()
	copy.player_health = 19
	assert_bool(copy.equals(state)).is_false()
	copy = state.duplicate_state()
	copy.rng_state += 1
	assert_bool(copy.equals(state)).is_false()
	copy = state.duplicate_state()
	copy.outcomes[0] = AttackOutcome.new(-1, 0, &"melee", true, 2, false)
	assert_bool(copy.equals(state)).is_false()
	assert_int(state.outcomes[0].damage).is_equal(3)
	copy = state.duplicate_state()
	copy.outcomes.clear()
	assert_bool(copy.equals(state)).is_false()


func test_attack_outcome_equality() -> void:
	var outcome := AttackOutcome.new(0, -1, &"melee", false, 0, false)
	assert_bool(outcome.equals(AttackOutcome.new(0, -1, &"melee", false, 0, false))).is_true()
	assert_bool(outcome.equals(AttackOutcome.new(1, -1, &"melee", false, 0, false))).is_false()
	assert_bool(outcome.equals(AttackOutcome.new(0, -1, &"ranged", false, 0, false))).is_false()
	assert_bool(outcome.equals(AttackOutcome.new(0, -1, &"melee", true, 0, false))).is_false()
	assert_bool(outcome.equals(AttackOutcome.new(0, -1, &"melee", false, 0, true))).is_false()
	assert_bool(outcome.equals(null)).is_false()
