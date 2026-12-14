extends GdUnitTestSuite
## Tests of WorldEngine.attack with melee (User Story 1 scenarios 1-5;
## specs/003-turn-based-combat/data-model.md "WorldEngine (changed)").

const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")


func _engine(rows: Array[String], resource: CombatResource) -> WorldEngine:
	return C.engine([F.map(&"a", Vector2i(0, 0), rows)], resource)


func _signals(engine: WorldEngine) -> Array[int]:
	var count: Array[int] = [0]
	engine.state_changed.connect(func() -> void: count[0] += 1)
	return count


func _ints(list: Array) -> Array[int]:
	var values: Array[int] = []
	for value: int in list:
		values.append(value)
	return values


func _expect_outcome(
	outcome: AttackOutcome, attacker: int, target: int, hit: bool, damage: int, defeated: bool
) -> void:
	assert_int(outcome.attacker).is_equal(attacker)
	assert_int(outcome.target).is_equal(target)
	assert_bool(outcome.hit).is_equal(hit)
	assert_int(outcome.damage).is_equal(damage)
	assert_bool(outcome.defeated).is_equal(defeated)
	assert_int(outcome.reach).is_equal(AttackOutcome.Reach.REACHED)


func test_melee_hit_on_a_neighbor() -> void:
	var engine := _engine(["@E...", ".....", "....."], C.fixed(100, 2, 2))
	var count := _signals(engine)
	assert_bool(engine.attack(&"melee", Vector2i(1, 0))).is_true()
	var state := engine.state
	assert_that(state.maps[0].health).is_equal(_ints([4]))
	assert_int(state.turn).is_equal(1)
	assert_int(count[0]).is_equal(1)
	assert_int(state.outcomes.size()).is_equal(2)
	_expect_outcome(state.outcomes[0], AttackOutcome.PLAYER, 0, true, 2, false)
	assert_that(state.outcomes[0].attack_id).is_equal(&"melee")
	_expect_outcome(state.outcomes[1], 0, AttackOutcome.PLAYER, true, 1, false)
	assert_int(state.player_health).is_equal(19)


func test_melee_miss_on_a_neighbor() -> void:
	var engine := _engine(["@E...", ".....", "....."], C.fixed(0, 2, 2))
	assert_bool(engine.attack(&"melee", Vector2i(1, 0))).is_true()
	var state := engine.state
	assert_that(state.maps[0].health).is_equal(_ints([6]))
	_expect_outcome(state.outcomes[0], AttackOutcome.PLAYER, 0, false, 0, false)
	_expect_outcome(state.outcomes[1], 0, AttackOutcome.PLAYER, false, 0, false)
	assert_int(state.player_health).is_equal(20)
	assert_int(state.turn).is_equal(1)


func test_attacks_without_a_valid_target_are_refused() -> void:
	var engine := _engine(["@E.", "#..", "E.."], C.fixed(100, 2, 2))
	var count := _signals(engine)
	var before := engine.state.duplicate_state()
	var cases := [
		[&"melee", Vector2i(1, 1)],
		[&"melee", Vector2i(0, 1)],
		[&"melee", Vector2i(-1, 0)],
		[&"kick", Vector2i(1, 0)],
	]
	for case: Array in cases:
		assert_bool(engine.attack(case[0], case[1])).is_false()
	assert_bool(engine.state.equals(before)).is_true()
	assert_int(count[0]).is_equal(0)


## research.md R14: an enemy too far for the melee attack is attacked in vain; the turn runs.
func test_melee_on_an_enemy_too_far_uses_the_turn_without_a_roll() -> void:
	var engine := _engine(["@..", "...", "E.."], C.fixed(100, 2, 2))
	var count := _signals(engine)
	var rng_before := engine.state.rng_state
	assert_bool(engine.attack(&"melee", Vector2i(0, 2))).is_true()
	var state := engine.state
	assert_int(state.turn).is_equal(1)
	assert_int(count[0]).is_equal(1)
	assert_int(state.outcomes.size()).is_equal(1)
	var outcome := state.outcomes[0]
	assert_int(outcome.reach).is_equal(AttackOutcome.Reach.TOO_FAR)
	assert_bool(outcome.hit).is_false()
	assert_int(outcome.damage).is_equal(0)
	assert_that(outcome.attack_id).is_equal(&"melee")
	assert_that(state.maps[0].health).is_equal(_ints([6]))
	assert_int(state.rng_state).is_equal(rng_before)
	assert_that(state.maps[0].enemies[0]).is_equal(Vector2i(0, 1))


func test_a_world_without_combat_refuses_attacks() -> void:
	var engine := _engine(["@E.", "...", "..."], null)
	var count := _signals(engine)
	assert_bool(engine.attack(&"melee", Vector2i(1, 0))).is_false()
	assert_array(engine.targets(&"melee")).is_empty()
	assert_int(engine.state.turn).is_equal(0)
	assert_int(count[0]).is_equal(0)


func test_moving_into_an_enemy_is_still_refused() -> void:
	var engine := _engine(["@E.", "...", "..."], C.fixed(100, 2, 2))
	var before := engine.state.duplicate_state()
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_false()
	assert_bool(engine.state.equals(before)).is_true()


func test_a_defeated_enemy_is_removed_with_its_home_kind_and_health() -> void:
	var engine := _engine(["@E.", "...", "..B"], C.fixed(100, 6, 1))
	assert_int(engine.state.enemy_count()).is_equal(2)
	assert_bool(engine.attack(&"melee", Vector2i(1, 0))).is_true()
	var map := engine.state.maps[0]
	assert_int(map.enemies.size()).is_equal(1)
	assert_int(map.homes.size()).is_equal(1)
	assert_that(map.homes[0]).is_equal(Vector2i(2, 2))
	assert_that(map.kinds).is_equal(_ints([1]))
	assert_that(map.health).is_equal(_ints([12]))
	_expect_outcome(engine.state.outcomes[0], AttackOutcome.PLAYER, 0, true, 6, true)
	assert_int(engine.state.enemy_count()).is_equal(1)


func test_damage_is_reduced_by_the_target_defense() -> void:
	var engine := _engine(["@B.", "...", "..."], C.fixed(100, 3, 1))
	assert_bool(engine.attack(&"melee", Vector2i(1, 0))).is_true()
	assert_that(engine.state.maps[0].health).is_equal(_ints([10]))
	_expect_outcome(engine.state.outcomes[0], AttackOutcome.PLAYER, 1, true, 2, false)
