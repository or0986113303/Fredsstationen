extends GdUnitTestSuite
## Tests of the enemy attack, the player's defeat and restart (User Story 1 scenarios 6-8 and the
## edge cases; specs/003-turn-based-combat/data-model.md "WorldEngine (changed)").

const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")


func _engine(rows: Array[String], resource: CombatResource) -> WorldEngine:
	return C.engine([F.map(&"a", Vector2i(0, 0), rows)], resource)


func _signals(engine: WorldEngine) -> Array[int]:
	var count: Array[int] = [0]
	engine.state_changed.connect(func() -> void: count[0] += 1)
	return count


func test_an_adjacent_enemy_attacks_instead_of_stepping() -> void:
	var engine := _engine(["@E...", ".....", "....E"], C.fixed(100, 1, 3))
	assert_bool(engine.wait()).is_true()
	var state := engine.state
	assert_that(state.maps[0].enemies[0]).is_equal(Vector2i(1, 0))
	assert_that(state.maps[0].enemies[1]).is_equal(Vector2i(3, 2))
	assert_int(state.outcomes.size()).is_equal(1)
	assert_int(state.outcomes[0].attacker).is_equal(0)
	assert_int(state.outcomes[0].target).is_equal(AttackOutcome.PLAYER)
	assert_int(state.outcomes[0].damage).is_equal(2)
	assert_int(state.player_health).is_equal(18)


func test_enemies_on_other_maps_never_attack() -> void:
	var engine := (
		C
		. engine(
			[
				F.map(&"a", Vector2i(0, 0), ["@..", "...", "..."]),
				F.map(&"b", Vector2i(1, 0), [".E.", "E..", "..."]),
			],
			C.fixed(100, 1, 3)
		)
	)
	assert_bool(engine.wait()).is_true()
	assert_array(engine.state.outcomes).is_empty()
	assert_int(engine.state.player_health).is_equal(20)


func test_the_defeating_attack_ends_the_turn() -> void:
	var engine := (
		C
		. engine(
			[
				F.map(&"a", Vector2i(0, 0), [".E.", "E@.", "..."]),
				F.map(&"b", Vector2i(1, 0), ["E..", "...", "..."]),
			],
			C.fixed(100, 1, 2)
		)
	)
	var state := engine.state
	state.player_health = 1
	state.maps[1].enemies[0] = Vector2i(2, 2)
	state.transit.append(Pursuer.new(1, Vector2i(1, 1), 1, 0, Vector2i.RIGHT, 0, 6))
	var count := _signals(engine)
	assert_bool(engine.wait()).is_true()
	assert_int(state.outcomes.size()).is_equal(1)
	assert_bool(state.outcomes[0].defeated).is_true()
	assert_bool(state.is_defeated()).is_true()
	assert_that(state.maps[1].enemies[0]).is_equal(Vector2i(2, 2))
	assert_int(state.transit.size()).is_equal(1)
	assert_int(state.turn).is_equal(1)
	assert_int(count[0]).is_equal(1)


func test_while_defeated_only_reset_works() -> void:
	var engine := _engine(["@E.", "...", "..."], C.fixed(100, 1, 2))
	engine.state.player_health = 0
	var before := engine.state.duplicate_state()
	var count := _signals(engine)
	assert_bool(engine.try_move(Vector2i.DOWN)).is_false()
	assert_bool(engine.wait()).is_false()
	assert_bool(engine.attack(&"melee", Vector2i(1, 0))).is_false()
	assert_array(engine.targets(&"melee")).is_empty()
	assert_bool(engine.state.equals(before)).is_true()
	assert_int(count[0]).is_equal(0)
	engine.reset()
	assert_int(engine.state.player_health).is_equal(20)
	assert_bool(engine.state.is_defeated()).is_false()
	assert_int(count[0]).is_equal(1)


func test_reset_restores_health_defeated_enemies_and_the_generator() -> void:
	var engine := _engine(["@E.", "...", "..B"], C.combat())
	var start := engine.state.duplicate_state()
	engine.state.maps[0].health[0] = 1
	engine.state.player_health = 5
	engine.state.rng_state += 99
	engine.state.maps[0].remove(1)
	engine.reset()
	assert_bool(engine.state.equals(start)).is_true()


func test_a_pursuer_keeps_its_health_and_attacks_from_the_turn_after_arrival() -> void:
	var engine := (
		C
		. engine(
			[
				F.map(&"a", Vector2i(0, 0), ["...", "E.@", "..."]),
				F.map(&"b", Vector2i(1, 0), F.OPEN),
			],
			C.fixed(100, 1, 2)
		)
	)
	var state := engine.state
	state.maps[0].health[0] = 3
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
	assert_int(state.transit.size()).is_equal(1)
	assert_int(state.transit[0].health).is_equal(3)
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
	assert_bool(engine.wait()).is_true()
	var arrived: Array[Vector2i] = [Vector2i(0, 1)]
	assert_that(state.maps[1].enemies).is_equal(arrived)
	assert_that(state.maps[1].health[0]).is_equal(3)
	assert_array(state.outcomes).is_empty()
	assert_bool(engine.wait()).is_true()
	assert_int(state.outcomes.size()).is_equal(1)
	assert_int(state.outcomes[0].attacker).is_equal(0)
	assert_int(state.player_health).is_equal(19)


func test_the_same_actions_after_reset_give_the_same_outcomes() -> void:
	var engine := _engine(["@E...", "E....", "..B.."], C.combat())
	var first := _play(engine)
	engine.reset()
	var second := _play(engine)
	assert_int(first.size()).is_equal(second.size())
	for index in first.size():
		assert_bool(first[index].equals(second[index])).is_true()


## Eight turns of melee on whatever is to the right or below, otherwise waits; the state after
## each turn.
func _play(engine: WorldEngine) -> Array[WorldState]:
	var states: Array[WorldState] = []
	for i in 8:
		var player := engine.state.player
		if not engine.attack(&"melee", player + Vector2i.RIGHT):
			if not engine.attack(&"melee", player + Vector2i.DOWN):
				engine.wait()
		states.append(engine.state.duplicate_state())
	return states
