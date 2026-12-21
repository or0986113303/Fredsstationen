extends GdUnitTestSuite
## Stamina, cooldowns, refusals and healing (specs/007-data-layer/contracts/skill-engine.md;
## spec.md User Story 2 scenarios 1 to 5, 7 and 9, FR-007 to FR-009). Demo skills: skill_1 heavy
## strike (cost 4, cooldown 3, range 1), skill_2 first aid (heal 4-7, cost 5, cooldown 6), skill_3
## blast; stamina 12, regain 1.

const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
const K := preload("res://tests/core/catalog_fixtures.gd")

const NEXT: Array[String] = ["@E....", "......", "......"]
const EMPTY: Array[String] = ["@.....", "......", "......"]
const FAR: Array[String] = ["@....E", "......", "......"]
const RAIDER := Vector2i(1, 0)


static func _engine(rows: Array[String], data: Dictionary = K.sturdy()) -> WorldEngine:
	return K.engine("limits", data, [F.map(&"field", Vector2i(0, 0), rows)])


static func _refusal(engine: WorldEngine, slot: StringName) -> int:
	return engine.skills.check(slot).refusal


func test_a_use_pays_the_cost_starts_the_cooldown_and_passes_one_turn() -> void:
	var engine := _engine(NEXT)
	assert_bool(engine.attack(&"skill_1", RAIDER)).is_true()
	assert_int(engine.state.turn).is_equal(1)
	# 12 - 4 paid, + 1 regained at the end of the turn.
	assert_int(engine.state.stamina).is_equal(9)
	assert_int(engine.skills.remaining(&"skill_1")).is_equal(3)
	assert_int(engine.skills.remaining(&"skill_3")).is_equal(0)
	assert_that(engine.state.outcomes[0].attack_id).is_equal(&"heavy_strike")


func test_a_cooldown_refuses_n_turns_and_is_ready_on_the_next() -> void:
	var engine := _engine(EMPTY)
	engine.state.player_health = 900
	assert_bool(engine.attack(&"skill_2")).is_true()
	for turn in 6:
		assert_int(_refusal(engine, &"skill_2")).is_equal(SkillTurn.Refusal.COOLDOWN)
		assert_int(engine.skills.remaining(&"skill_2")).is_equal(6 - turn)
		assert_bool(engine.attack(&"skill_2")).is_false()
		assert_bool(engine.wait()).is_true()
	assert_int(engine.skills.remaining(&"skill_2")).is_equal(0)
	assert_int(_refusal(engine, &"skill_2")).is_equal(SkillTurn.Refusal.NONE)
	assert_bool(engine.attack(&"skill_2")).is_true()


func test_stamina_returns_on_every_kind_of_turn_and_never_passes_the_maximum() -> void:
	var engine := _engine(FAR)
	engine.state.stamina = 5
	assert_bool(engine.wait()).is_true()
	assert_int(engine.state.stamina).is_equal(6)
	assert_bool(engine.try_move(Vector2i.DOWN)).is_true()
	assert_int(engine.state.stamina).is_equal(7)
	var raider := engine.enemy_cell(engine.enemy_ids()[0])
	assert_bool(engine.attack(&"ranged", raider)).is_true()
	assert_int(engine.state.stamina).is_equal(8)
	for turn in 10:
		engine.wait()
	assert_int(engine.state.stamina).is_equal(12)


func test_a_maximum_of_zero_and_a_regain_of_zero() -> void:
	var data := K.sturdy()
	data.skills.append(K.skill("jab", 1, 80, [1, 1], 0, 2))
	data.player = K.player(["jab"], [0, 0])
	data.player["max_health"] = 1000
	var engine := _engine(NEXT, data)
	assert_int(engine.state.stamina).is_equal(0)
	assert_bool(engine.attack(&"skill_1", RAIDER)).is_true()
	engine.wait()
	assert_int(engine.state.stamina).is_equal(0)
	var slow := K.sturdy()
	slow.player["stamina_regain"] = 0
	engine = _engine(NEXT, slow)
	assert_bool(engine.attack(&"skill_1", RAIDER)).is_true()
	engine.wait()
	engine.wait()
	assert_int(engine.state.stamina).is_equal(8)
	engine.reset()
	assert_int(engine.state.stamina).is_equal(12)


func test_refusals_come_in_the_order_cooldown_stamina_full_health() -> void:
	var engine := _engine(NEXT)
	assert_bool(engine.attack(&"skill_1", RAIDER)).is_true()
	engine.state.stamina = 0
	assert_int(_refusal(engine, &"skill_1")).is_equal(SkillTurn.Refusal.COOLDOWN)
	assert_int(_refusal(engine, &"skill_3")).is_equal(SkillTurn.Refusal.STAMINA)
	engine.state.player_health = 1000
	assert_int(_refusal(engine, &"skill_2")).is_equal(SkillTurn.Refusal.STAMINA)
	engine.state.stamina = 12
	assert_int(_refusal(engine, &"skill_2")).is_equal(SkillTurn.Refusal.FULL_HEALTH)
	var check := engine.skills.check(&"skill_2")
	assert_bool(check.known).is_true()
	assert_bool(check.needs_target).is_false()
	assert_bool(engine.skills.check(&"skill_3").needs_target).is_true()


func test_a_refused_use_changes_nothing_and_sends_no_signal() -> void:
	var engine := _engine(NEXT)
	assert_bool(engine.attack(&"skill_1", RAIDER)).is_true()
	engine.state.stamina = 3
	var before := engine.state.duplicate_state()
	var signals := [0]
	engine.state_changed.connect(func() -> void: signals[0] += 1)
	assert_bool(engine.attack(&"skill_1", RAIDER)).is_false()
	assert_bool(engine.attack(&"skill_3", RAIDER)).is_false()
	engine.state.player_health = 1000
	assert_bool(engine.attack(&"skill_2")).is_false()
	assert_bool(engine.attack(&"skill_9", RAIDER)).is_false()
	assert_bool(engine.state.equals(before)).is_true()
	assert_int(signals[0]).is_equal(0)


func test_a_heal_rolls_its_amount_and_stops_at_the_maximum() -> void:
	var engine := _engine(EMPTY)
	engine.state.player_health = 990
	assert_bool(engine.attack(&"skill_2")).is_true()
	var gained := engine.state.player_health - 990
	assert_int(gained).is_between(4, 7)
	assert_int(engine.state.outcomes.size()).is_equal(1)
	var outcome := engine.state.outcomes[0]
	assert_int(outcome.attacker).is_equal(AttackOutcome.PLAYER)
	assert_int(outcome.target).is_equal(AttackOutcome.PLAYER)
	assert_bool(outcome.hit).is_true()
	assert_int(outcome.healed).is_equal(gained)
	assert_int(engine.state.stamina).is_equal(8)
	engine = _engine(EMPTY)
	engine.state.player_health = 998
	assert_bool(engine.attack(&"skill_2")).is_true()
	assert_int(engine.state.player_health).is_equal(1000)
	assert_int(engine.state.outcomes[0].healed).is_equal(2)


func test_an_unreachable_target_spends_the_turn_without_cost_cooldown_or_roll() -> void:
	var engine := _engine(FAR)
	engine.state.stamina = 6
	var rng_before := engine.state.rng_state
	assert_bool(engine.attack(&"skill_1", Vector2i(5, 0))).is_true()
	assert_int(engine.state.turn).is_equal(1)
	assert_int(engine.state.stamina).is_equal(7)
	assert_int(engine.skills.remaining(&"skill_1")).is_equal(0)
	assert_int(engine.state.outcomes[0].reach).is_equal(AttackOutcome.Reach.TOO_FAR)
	assert_int(engine.state.rng_state).is_equal(rng_before)


func test_limits_continue_across_map_edges() -> void:
	var west := F.map(&"west", Vector2i(0, 0), ["..E", "..@", "..."])
	var east := F.map(&"east", Vector2i(1, 0), F.OPEN)
	var engine := K.engine("edges", K.sturdy(), [west, east])
	assert_bool(engine.attack(&"skill_1", Vector2i(2, 0))).is_true()
	assert_int(engine.skills.remaining(&"skill_1")).is_equal(3)
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
	assert_int(engine.state.current_map).is_equal(1)
	assert_int(engine.skills.remaining(&"skill_1")).is_equal(2)
	assert_int(engine.state.stamina).is_equal(10)


func test_a_restart_fills_stamina_and_readies_every_skill() -> void:
	var engine := _engine(NEXT)
	assert_bool(engine.attack(&"skill_1", RAIDER)).is_true()
	engine.reset()
	assert_int(engine.state.stamina).is_equal(12)
	for slot: StringName in [&"skill_1", &"skill_2", &"skill_3"]:
		assert_int(engine.skills.remaining(slot)).is_equal(0)
	assert_array(Array(engine.state.cooldowns)).contains_exactly([0, 0, 0])


func test_every_slot_is_unknown_while_defeated() -> void:
	var engine := _engine(NEXT)
	engine.state.player_health = 0
	for slot: StringName in [&"melee", &"ranged", &"skill_1", &"skill_2", &"skill_3"]:
		assert_bool(engine.skills.check(slot).known).override_failure_message(slot).is_false()
	assert_bool(engine.skills.check_numbered(1).known).is_false()
	assert_bool(engine.attack(&"skill_1", RAIDER)).is_false()


func test_numbered_checks_and_unknown_slots() -> void:
	var engine := _engine(NEXT)
	assert_bool(engine.skills.check_numbered(3).known).is_true()
	assert_bool(engine.skills.check_numbered(4).known).is_false()
	assert_bool(engine.skills.check_numbered(0).known).is_false()
	assert_bool(engine.skills.check(&"skill_4").known).is_false()
	assert_bool(engine.skills.check(&"melee").known).is_true()
	assert_int(engine.skills.check(&"melee").refusal).is_equal(SkillTurn.Refusal.NONE)


func test_inline_attacks_are_never_refused() -> void:
	var engine := C.engine([F.map(&"field", Vector2i(0, 0), NEXT)], C.fixed(100, 1, 1))
	for slot: StringName in [&"melee", &"ranged"]:
		var check := engine.skills.check(slot)
		assert_bool(check.known).is_true()
		assert_bool(check.needs_target).is_true()
		assert_int(check.refusal).is_equal(SkillTurn.Refusal.NONE)
	assert_bool(engine.skills.check_numbered(1).known).is_false()
	assert_int(engine.state.stamina).is_equal(0)
	assert_array(Array(engine.state.cooldowns)).is_empty()
	assert_bool(engine.attack(&"melee", RAIDER)).is_true()
	assert_int(engine.state.stamina).is_equal(0)
