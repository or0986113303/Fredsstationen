extends GdUnitTestSuite
## Tests of CombatParser: messages 11-21 of specs/003-turn-based-combat/contracts/combat-format.md
## (attacks and enemy kind ids and glyphs; split from combat_parser_test.gd at 20 tests).

const C := preload("res://tests/core/combat_fixtures.gd")


func _errors(resource: CombatResource) -> PackedStringArray:
	var result := CombatParser.parse(resource)
	if not result.errors.is_empty():
		assert_object(result.combat).is_null()
	return result.errors


func _raider_attack(resource: CombatResource) -> AttackResource:
	return resource.enemy_kinds[0].attacks[0]


func test_attack_without_id() -> void:
	var resource := C.combat()
	_raider_attack(resource).id = &""
	assert_array(_errors(resource)).contains_exactly(["enemy kind 'raider': attack 0 has no id"])


func test_attack_id_used_twice() -> void:
	var resource := C.combat()
	resource.enemy_kinds[0].attacks.append(C.attack(&"melee", 1, 50, 1, 1))
	assert_array(_errors(resource)).contains_exactly(
		["enemy kind 'raider': attack id 'melee' is used twice"]
	)


func test_range_below_one() -> void:
	var resource := C.combat()
	_raider_attack(resource).max_range = 0
	assert_array(_errors(resource)).contains_exactly(
		["enemy kind 'raider': attack 'melee': range 0 is below 1"]
	)


func test_accuracy_outside_the_bounds() -> void:
	var resource := C.combat()
	_raider_attack(resource).accuracy = 101
	assert_array(_errors(resource)).contains_exactly(
		["enemy kind 'raider': attack 'melee': accuracy 101 is outside 0..100"]
	)


func test_negative_minimum_damage() -> void:
	var resource := C.combat()
	_raider_attack(resource).damage_min = -1
	assert_array(_errors(resource)).contains_exactly(
		["enemy kind 'raider': attack 'melee': minimum damage -1 is negative"]
	)


func test_minimum_damage_above_the_maximum() -> void:
	var resource := C.combat()
	_raider_attack(resource).damage_min = 5
	_raider_attack(resource).damage_max = 3
	assert_array(_errors(resource)).contains_exactly(
		["enemy kind 'raider': attack 'melee': minimum damage 5 is above the maximum 3"]
	)


func test_enemy_kind_without_id() -> void:
	var resource := C.combat()
	resource.enemy_kinds[1].id = &""
	assert_array(_errors(resource)).contains_exactly(["enemy kind 1 has no id"])


func test_enemy_kind_id_used_twice() -> void:
	var resource := C.combat()
	resource.enemy_kinds[1].id = &"raider"
	assert_array(_errors(resource)).contains_exactly(
		["enemy kind id 'raider' is used by kinds 0 and 1"]
	)


func test_glyph_not_one_character() -> void:
	var resource := C.combat()
	resource.enemy_kinds[1].glyph = "BB"
	assert_array(_errors(resource)).contains_exactly(
		["enemy kind 'brute': glyph 'BB' is not one character"]
	)
	resource.enemy_kinds[1].glyph = ""
	assert_array(_errors(resource)).contains_exactly(
		["enemy kind 'brute': glyph '' is not one character"]
	)


func test_reserved_glyph() -> void:
	for glyph in ["#", ".", "@"]:
		var resource := C.combat()
		resource.enemy_kinds[1].glyph = glyph
		assert_array(_errors(resource)).contains_exactly(
			["enemy kind 'brute': glyph '%s' is reserved" % glyph]
		)


func test_glyph_used_twice() -> void:
	var resource := C.combat()
	resource.enemy_kinds[1].glyph = "E"
	assert_array(_errors(resource)).contains_exactly(
		["enemy kind 'brute': glyph 'E' is also used by 'raider'"]
	)
