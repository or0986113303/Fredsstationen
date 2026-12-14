extends GdUnitTestSuite
## Tests of WorldEngine.attack and WorldEngine.targets with the ranged attack (User Story 2
## scenarios 1-3; specs/003-turn-based-combat/data-model.md "WorldEngine (changed)").

const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")


func _engine(rows: Array[String], resource: CombatResource) -> WorldEngine:
	return C.engine([F.map(&"a", Vector2i(0, 0), rows)], resource)


func _signals(engine: WorldEngine) -> Array[int]:
	var count: Array[int] = [0]
	engine.state_changed.connect(func() -> void: count[0] += 1)
	return count


func _cells(list: Array) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Vector2i in list:
		cells.append(cell)
	return cells


func test_ranged_hit_within_range_with_a_clear_line() -> void:
	var engine := _engine(["@...E", ".....", "....."], C.fixed(100, 2, 2))
	var count := _signals(engine)
	assert_bool(engine.attack(&"ranged", Vector2i(4, 0))).is_true()
	var state := engine.state
	assert_int(state.turn).is_equal(1)
	assert_int(count[0]).is_equal(1)
	assert_int(state.outcomes.size()).is_equal(1)
	var outcome := state.outcomes[0]
	assert_that(outcome.attack_id).is_equal(&"ranged")
	assert_int(outcome.attacker).is_equal(AttackOutcome.PLAYER)
	assert_bool(outcome.hit).is_true()
	assert_int(outcome.damage).is_equal(2)
	assert_int(outcome.reach).is_equal(AttackOutcome.Reach.REACHED)
	assert_int(state.maps[0].health[0]).is_equal(4)


func test_enemies_on_the_line_do_not_block_it() -> void:
	var engine := _engine(["@.E.E", ".....", "....."], C.fixed(100, 2, 2))
	assert_bool(engine.attack(&"ranged", Vector2i(4, 0))).is_true()
	assert_int(engine.state.outcomes[0].target).is_equal(0)
	assert_int(engine.state.turn).is_equal(1)


func test_ranged_attack_on_the_neighbor_cell() -> void:
	var engine := _engine(["@E...", ".....", "....."], C.fixed(100, 2, 2))
	assert_bool(engine.attack(&"ranged", Vector2i(1, 0))).is_true()
	assert_that(engine.state.outcomes[0].attack_id).is_equal(&"ranged")


func test_ranged_attacks_without_an_enemy_on_the_cell_are_refused() -> void:
	var engine := _engine(["@......E", "........", "........"], C.fixed(100, 2, 2))
	var walled := _engine(["@.#.E", ".....", "....."], C.fixed(100, 2, 2))
	for subject: WorldEngine in [engine, walled]:
		var count := _signals(subject)
		var before := subject.state.duplicate_state()
		for cell: Vector2i in [Vector2i(3, 0), Vector2i(2, 0), Vector2i(1, 0), Vector2i(0, 0)]:
			assert_bool(subject.attack(&"ranged", cell)).is_false()
		assert_bool(subject.attack(&"ranged", Vector2i(9, 0))).is_false()
		assert_bool(subject.state.equals(before)).is_true()
		assert_int(count[0]).is_equal(0)


## research.md R14: an enemy out of range or behind a wall is attacked in vain; the turn runs
## without a roll, and "too far" is checked before "blocked".
func test_unreachable_enemies_use_the_turn_without_a_roll() -> void:
	var cases := [
		[["@......E", "........", "........"], Vector2i(7, 0), AttackOutcome.Reach.TOO_FAR],
		[["@.#.E", ".....", "....."], Vector2i(4, 0), AttackOutcome.Reach.BLOCKED],
		[["@.#....E", "........", "........"], Vector2i(7, 0), AttackOutcome.Reach.TOO_FAR],
	]
	for case: Array in cases:
		var rows: Array[String] = []
		rows.assign(case[0])
		var engine := _engine(rows, C.fixed(100, 2, 2))
		var count := _signals(engine)
		var rng_before := engine.state.rng_state
		assert_bool(engine.attack(&"ranged", case[1])).is_true()
		var state := engine.state
		assert_int(state.turn).is_equal(1)
		assert_int(count[0]).is_equal(1)
		assert_int(state.outcomes.size()).is_equal(1)
		assert_int(state.outcomes[0].reach).is_equal(case[2])
		assert_bool(state.outcomes[0].hit).is_false()
		assert_int(state.outcomes[0].damage).is_equal(0)
		assert_int(state.maps[0].health[0]).is_equal(6)
		assert_int(state.rng_state).is_equal(rng_before)


func test_targets_are_valid_cells_nearest_first_then_row_then_column() -> void:
	var rows: Array[String] = ["...E...", ".......", "E#.@..E", ".E...E.", "......."]
	var engine := _engine(rows, C.fixed(100, 2, 2))
	var expected := _cells([Vector2i(3, 0), Vector2i(6, 2), Vector2i(1, 3), Vector2i(5, 3)])
	assert_that(engine.targets(&"ranged")).is_equal(expected)


func test_targets_leave_out_enemies_out_of_range() -> void:
	var engine := _engine(["@.....E.E", ".........", "........."], C.fixed(100, 2, 2))
	assert_that(engine.targets(&"ranged")).is_equal(_cells([Vector2i(6, 0)]))
	assert_that(engine.targets(&"melee")).is_equal(_cells([]))


func test_targets_are_empty_without_combat_or_while_defeated() -> void:
	var plain := _engine(["@.E..", ".....", "....."], null)
	assert_array(plain.targets(&"ranged")).is_empty()
	var engine := _engine(["@.E..", ".....", "....."], C.fixed(100, 2, 2))
	assert_that(engine.targets(&"ranged")).is_equal(_cells([Vector2i(2, 0)]))
	engine.state.player_health = 0
	assert_array(engine.targets(&"ranged")).is_empty()
	assert_bool(engine.attack(&"ranged", Vector2i(2, 0))).is_false()


func test_a_ranged_kill_removes_the_enemy() -> void:
	var engine := _engine(["@...E", ".....", "....B"], C.fixed(100, 6, 2))
	assert_bool(engine.attack(&"ranged", Vector2i(4, 0))).is_true()
	assert_bool(engine.state.outcomes[0].defeated).is_true()
	assert_int(engine.state.enemy_count()).is_equal(1)
	assert_int(engine.state.maps[0].kinds[0]).is_equal(1)
