extends GdUnitTestSuite
## Area damage (specs/007-data-layer/contracts/skill-engine.md "area_targets", research.md R8;
## spec.md User Story 2 scenarios 6 and 8, FR-005, FR-006). "burst" is skill_1: range 5, the given
## radius, damage 2, no cost or cooldown.

const F := preload("res://tests/core/world_fixtures.gd")
const B := preload("res://tests/core/behavior_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")
const K := preload("res://tests/core/catalog_fixtures.gd")


static func _data(radius: int, health: int = 6) -> Dictionary:
	var data := K.sturdy()
	data.skills.append(K.skill("burst", 5, 100, [2, 2], 0, 0, radius))
	data.player["skills"] = ["burst"]
	for entry: Dictionary in data.monsters:
		entry["max_health"] = health
	return data


static func _engine(
	rows: Array[String], data: Dictionary, chance: int = 100, vision: VisionResource = null
) -> WorldEngine:
	return K.engine("area", data, [F.map(&"field", Vector2i(0, 0), rows)], chance, vision)


static func _player_outcomes(engine: WorldEngine) -> Array[AttackOutcome]:
	var found: Array[AttackOutcome] = []
	for outcome in engine.state.outcomes:
		if outcome.attacker == AttackOutcome.PLAYER:
			found.append(outcome)
	return found


static func _cells(engine: WorldEngine, ids: Array[int]) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for id in ids:
		cells.append(engine.enemy_cell(id))
	return cells


func test_radius_zero_strikes_the_target_alone() -> void:
	var engine := _engine(["@..EE...", "........"], _data(0))
	var burst: Skill = engine.world.combat.attack_in(&"skill_1")
	(
		assert_array(_cells(engine, engine.skills.area_targets(burst, Vector2i(3, 0))))
		. contains_exactly([Vector2i(3, 0)])
	)
	assert_bool(engine.attack(&"skill_1", Vector2i(3, 0))).is_true()
	assert_int(_player_outcomes(engine).size()).is_equal(1)


func test_distance_and_walls_count_from_the_target_cell() -> void:
	var rows: Array[String] = [
		"@.......",
		"........",
		".E.E#E..",
		"...E....",
		"........",
	]
	var engine := _engine(rows, _data(2))
	var burst: Skill = engine.world.combat.attack_in(&"skill_1")
	var targets := _cells(engine, engine.skills.area_targets(burst, Vector2i(3, 2)))
	# The target first, then by row and column; (5, 2) is behind the wall as seen from the target.
	assert_array(targets).contains_exactly([Vector2i(3, 2), Vector2i(1, 2), Vector2i(3, 3)])
	assert_bool(engine.attack(&"skill_1", Vector2i(3, 2))).is_true()
	var outcomes := _player_outcomes(engine)
	assert_int(outcomes.size()).is_equal(3)
	for outcome in outcomes:
		assert_bool(outcome.hit).is_true()
		assert_int(outcome.damage).is_equal(2)
	# (3, 3) is 6 steps from the player, outside the skill's range of 5, and is struck anyway.
	(
		assert_int(engine.state.maps[0].health[engine.state.maps[0].enemies.find(Vector2i(3, 3))])
		. is_equal(4)
	)


func test_an_enemy_the_player_cannot_shoot_is_struck() -> void:
	var rows: Array[String] = [
		"@...E...",
		"..#.....",
		"....E...",
	]
	var engine := _engine(rows, _data(2))
	var layout := engine.world.maps[0].layout
	assert_bool(Combat.line_clear(layout, Vector2i(0, 0), Vector2i(4, 2))).is_false()
	assert_bool(engine.attack(&"skill_1", Vector2i(4, 0))).is_true()
	assert_int(_player_outcomes(engine).size()).is_equal(2)


func test_the_player_is_never_struck_by_the_area() -> void:
	var engine := _engine(["@E......", "........"], _data(2))
	assert_bool(engine.attack(&"skill_1", Vector2i(1, 0))).is_true()
	var outcomes := _player_outcomes(engine)
	assert_int(outcomes.size()).is_equal(1)
	assert_int(outcomes[0].target).is_not_equal(AttackOutcome.PLAYER)


func test_each_enemy_rolls_hit_then_damage_before_the_next() -> void:
	var rows: Array[String] = ["@..EE...", "........"]
	var engine := _engine(rows, _data(1), 50)
	var start := engine.state.duplicate_state()
	var found := false
	var rng := RandomNumberGenerator.new()
	for try_seed in range(1, 400):
		engine.state = start.duplicate_state()
		rng.seed = try_seed
		engine.state.rng_state = rng.state
		engine.attack(&"skill_1", Vector2i(3, 0))
		var outcomes := _player_outcomes(engine)
		if not outcomes[0].hit and outcomes[1].hit:
			found = true
			break
	assert_bool(found).is_true()
	# The same rolls again: target hit roll (miss, no damage roll), then the neighbor's hit and
	# damage rolls.
	var replay := RandomNumberGenerator.new()
	replay.state = rng.state
	assert_bool(replay.randi_range(1, 100) <= 50).is_false()
	assert_bool(replay.randi_range(1, 100) <= 50).is_true()
	assert_int(_player_outcomes(engine)[1].damage).is_equal(replay.randi_range(2, 2))
	assert_int(_player_outcomes(engine)[0].damage).is_equal(0)


func test_enemies_defeated_inside_the_area_are_removed() -> void:
	var engine := _engine(["@..EE...", "...E...."], _data(1, 1))
	assert_bool(engine.attack(&"skill_1", Vector2i(3, 0))).is_true()
	var outcomes := _player_outcomes(engine)
	assert_int(outcomes.size()).is_equal(3)
	for outcome in outcomes:
		assert_bool(outcome.defeated).is_true()
	assert_array(engine.state.maps[0].enemies).is_empty()


func test_peaceful_enemies_in_the_area_are_provoked_and_others_stay_peaceful() -> void:
	var data := _data(1, 12)
	data.monsters = K.demo().monsters
	data.monsters[1]["max_health"] = 12
	var rows: Array[String] = ["@..BB...", "........", "......B."]
	var maps := [F.map(&"field", Vector2i(0, 0), rows)]
	var engine := K.engine("peaceful", data, maps, 100, V.vision(8, 4), B.behavior())
	var ids := engine.enemy_ids()
	for id in ids:
		assert_bool(engine.enemy_hostile(id)).is_false()
	assert_bool(engine.attack(&"skill_1", Vector2i(3, 0))).is_true()
	assert_bool(engine.enemy_hostile(engine.enemy_at(Vector2i(3, 0)))).is_true()
	var far := -1
	for id in ids:
		if engine.enemy_cell(id) == Vector2i(6, 2):
			far = id
	assert_bool(engine.enemy_hostile(far)).is_false()
	var hostile := 0
	for id in ids:
		hostile += 1 if engine.enemy_hostile(id) else 0
	assert_int(hostile).is_equal(2)


func test_an_unseen_enemy_is_struck_but_marked_unseen() -> void:
	var rows: Array[String] = [
		"@....E",
		"#####.",
		".....E",
	]
	var engine := _engine(rows, _data(2), 100, V.vision(8, 4))
	assert_bool(engine.is_visible(Vector2i(5, 2))).is_false()
	assert_bool(engine.is_visible(Vector2i(5, 0))).is_true()
	assert_bool(engine.attack(&"skill_1", Vector2i(5, 0))).is_true()
	var outcomes := _player_outcomes(engine)
	assert_int(outcomes.size()).is_equal(2)
	assert_bool(outcomes[0].seen).is_true()
	assert_bool(outcomes[1].seen).is_false()
	assert_bool(outcomes[1].hit).is_true()
