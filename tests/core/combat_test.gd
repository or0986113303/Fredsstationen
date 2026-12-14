extends GdUnitTestSuite
## Tests of Combat: formulas, range and line of fire
## (specs/003-turn-based-combat/data-model.md "Combat", research.md R3 and R4).

const C := preload("res://tests/core/combat_fixtures.gd")


func _combat(low: int = 5, high: int = 95) -> Combat:
	var resource := C.combat()
	resource.hit_chance_min = low
	resource.hit_chance_max = high
	return CombatParser.parse(resource).combat


func _rng(value: int = 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = value
	return rng


func _target(defense: int, evasion: int) -> CombatantResource:
	var attacks: Array[AttackResource] = [C.attack(&"melee", 1, 50, 1, 1)]
	return C.combatant(&"target", "enemy.test.name", "T", [10, defense, evasion], attacks)


func _layout(rows: Array[String]) -> MapLayout:
	return MapLayoutParser.parse(PackedStringArray(rows), false).layout


func test_hit_chance_is_accuracy_minus_evasion_within_the_bounds() -> void:
	var combat := _combat()
	assert_int(combat.hit_chance(C.attack(&"a", 1, 80, 1, 1), _target(0, 15))).is_equal(65)
	assert_int(combat.hit_chance(C.attack(&"a", 1, 100, 1, 1), _target(0, 0))).is_equal(95)
	assert_int(combat.hit_chance(C.attack(&"a", 1, 0, 1, 1), _target(0, 50))).is_equal(5)


func test_bounds_of_one_hundred_always_hit() -> void:
	var combat := _combat(100, 100)
	var rng := _rng()
	var attack := C.attack(&"a", 1, 0, 2, 4)
	for i in 50:
		var outcome := combat.resolve(attack, _target(0, 100), rng)
		assert_bool(outcome.hit).is_true()
		assert_int(outcome.damage).is_between(2, 4)


func test_bounds_of_zero_always_miss() -> void:
	var combat := _combat(0, 0)
	var rng := _rng()
	var attack := C.attack(&"a", 1, 100, 2, 4)
	for i in 50:
		var outcome := combat.resolve(attack, _target(0, 0), rng)
		assert_bool(outcome.hit).is_false()
		assert_int(outcome.damage).is_equal(0)


func test_damage_is_the_roll_minus_defense_at_least_one() -> void:
	var combat := _combat(100, 100)
	var attack := C.attack(&"a", 1, 100, 3, 3)
	assert_int(combat.resolve(attack, _target(1, 0), _rng()).damage).is_equal(2)
	assert_int(combat.resolve(attack, _target(0, 0), _rng()).damage).is_equal(3)
	assert_int(combat.resolve(attack, _target(5, 0), _rng()).damage).is_equal(1)


func test_a_miss_takes_exactly_one_roll() -> void:
	var rng := _rng()
	_combat(0, 0).resolve(C.attack(&"a", 1, 100, 2, 4), _target(0, 0), rng)
	var expected := _rng()
	expected.randi_range(1, 100)
	assert_int(rng.state).is_equal(expected.state)


func test_a_hit_rolls_the_hit_then_the_damage() -> void:
	var rng := _rng()
	var outcome := _combat(100, 100).resolve(C.attack(&"a", 1, 0, 1, 9), _target(0, 0), rng)
	var expected := _rng()
	expected.randi_range(1, 100)
	var damage := expected.randi_range(1, 9)
	assert_int(outcome.damage).is_equal(damage)
	assert_int(rng.state).is_equal(expected.state)


func test_the_same_seed_gives_the_same_sequence() -> void:
	var combat := _combat()
	var attack := C.attack(&"a", 1, 60, 1, 6)
	var first := _rng(42)
	var second := _rng(42)
	for i in 30:
		var a := combat.resolve(attack, _target(1, 10), first)
		var b := combat.resolve(attack, _target(1, 10), second)
		assert_that(a).is_equal(b)


func test_in_range_uses_the_manhattan_distance() -> void:
	assert_bool(Combat.in_range(Vector2i(2, 2), Vector2i(2, 2), 1)).is_false()
	assert_bool(Combat.in_range(Vector2i(2, 2), Vector2i(3, 2), 1)).is_true()
	assert_bool(Combat.in_range(Vector2i(2, 2), Vector2i(3, 3), 1)).is_false()
	assert_bool(Combat.in_range(Vector2i(0, 0), Vector2i(3, 3), 6)).is_true()
	assert_bool(Combat.in_range(Vector2i(0, 0), Vector2i(4, 3), 6)).is_false()


func test_line_clear_along_a_row_and_through_a_wall() -> void:
	var layout := _layout([".....", "..#..", "....."])
	assert_bool(Combat.line_clear(layout, Vector2i(0, 0), Vector2i(4, 0))).is_true()
	assert_bool(Combat.line_clear(layout, Vector2i(0, 1), Vector2i(4, 1))).is_false()
	assert_bool(Combat.line_clear(layout, Vector2i(2, 0), Vector2i(2, 2))).is_false()


func test_line_clear_on_a_diagonal_line() -> void:
	var beside := _layout([".....", ".....", "..#.."])
	assert_bool(Combat.line_clear(beside, Vector2i(0, 0), Vector2i(4, 2))).is_true()
	var through := _layout([".....", "..#..", "....."])
	assert_bool(Combat.line_clear(through, Vector2i(0, 0), Vector2i(4, 2))).is_false()


func test_line_clear_ignores_the_endpoints() -> void:
	var layout := _layout(["#.#"])
	assert_bool(Combat.line_clear(layout, Vector2i(0, 0), Vector2i(2, 0))).is_true()
	assert_bool(Combat.line_clear(layout, Vector2i(0, 0), Vector2i(1, 0))).is_true()


func test_kind_of_glyph() -> void:
	var combat := _combat()
	assert_int(combat.kind_of_glyph("E")).is_equal(0)
	assert_int(combat.kind_of_glyph("B")).is_equal(1)
	assert_int(combat.kind_of_glyph("X")).is_equal(-1)
	assert_str(combat.glyphs()).is_equal("EB")


func test_attack_of() -> void:
	var combat := _combat()
	assert_int(Combat.attack_of(combat.player, &"ranged").max_range).is_equal(6)
	assert_int(Combat.attack_of(combat.player, &"melee").accuracy).is_equal(80)
	assert_object(Combat.attack_of(combat.player, &"none")).is_null()
