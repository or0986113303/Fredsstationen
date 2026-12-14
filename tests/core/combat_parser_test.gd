extends GdUnitTestSuite
## Tests of CombatParser: messages 1-10 and 22-24 of
## specs/003-turn-based-combat/contracts/combat-format.md (11-21: combat_parser_attack_test.gd).

const C := preload("res://tests/core/combat_fixtures.gd")


func _errors(resource: CombatResource) -> PackedStringArray:
	var result := CombatParser.parse(resource)
	if not result.errors.is_empty():
		assert_object(result.combat).is_null()
	return result.errors


func test_valid_data_gives_the_combat() -> void:
	var result := CombatParser.parse(C.combat())
	assert_array(result.errors).is_empty()
	var combat := result.combat
	assert_int(combat.rng_seed).is_equal(20261213)
	assert_int(combat.hit_chance_min).is_equal(5)
	assert_int(combat.hit_chance_max).is_equal(95)
	assert_int(combat.player.max_health).is_equal(20)
	assert_int(combat.enemy_kinds.size()).is_equal(2)
	assert_str(combat.enemy_kinds[1].glyph).is_equal("B")


func test_hit_chance_minimum_outside_the_bounds() -> void:
	var resource := C.combat()
	resource.hit_chance_min = -1
	assert_array(_errors(resource)).contains_exactly(["hit chance minimum -1 is outside 0..100"])


func test_hit_chance_maximum_outside_the_bounds() -> void:
	var resource := C.combat()
	resource.hit_chance_max = 101
	assert_array(_errors(resource)).contains_exactly(["hit chance maximum 101 is outside 0..100"])


func test_hit_chance_minimum_above_the_maximum() -> void:
	var resource := C.combat()
	resource.hit_chance_min = 60
	resource.hit_chance_max = 50
	assert_array(_errors(resource)).contains_exactly(
		["hit chance minimum 60 is above the maximum 50"]
	)


func test_no_player() -> void:
	var resource := C.combat()
	resource.player = null
	assert_array(_errors(resource)).contains_exactly(["there is no player"])


func test_no_enemy_kinds() -> void:
	var resource := C.combat()
	resource.enemy_kinds.clear()
	assert_array(_errors(resource)).contains_exactly(["there are no enemy kinds"])


func test_maximum_health_below_one() -> void:
	var resource := C.combat()
	resource.player.max_health = 0
	resource.enemy_kinds[0].max_health = -2
	(
		assert_array(_errors(resource))
		. contains_exactly(
			[
				"player: maximum health 0 is below 1",
				"enemy kind 'raider': maximum health -2 is below 1",
			]
		)
	)


func test_negative_defense() -> void:
	var resource := C.combat()
	resource.player.defense = -1
	assert_array(_errors(resource)).contains_exactly(["player: defense -1 is negative"])


func test_evasion_outside_the_bounds() -> void:
	var resource := C.combat()
	resource.enemy_kinds[1].evasion = 101
	assert_array(_errors(resource)).contains_exactly(
		["enemy kind 'brute': evasion 101 is outside 0..100"]
	)


func test_no_name_key() -> void:
	var resource := C.combat()
	resource.player.name_key = ""
	assert_array(_errors(resource)).contains_exactly(["player: has no name key"])


func test_no_attacks() -> void:
	var resource := C.combat()
	resource.enemy_kinds[0].attacks.clear()
	assert_array(_errors(resource)).contains_exactly(["enemy kind 'raider': has no attacks"])


func test_player_without_melee() -> void:
	var resource := C.combat()
	resource.player.attacks.remove_at(0)
	assert_array(_errors(resource)).contains_exactly(["player: has no attack 'melee'"])


func test_player_melee_range_other_than_one() -> void:
	var resource := C.combat()
	resource.player.attacks[0].max_range = 2
	assert_array(_errors(resource)).contains_exactly(
		["player: attack 'melee' has range 2, expected 1"]
	)


func test_player_without_ranged() -> void:
	var resource := C.combat()
	resource.player.attacks.remove_at(1)
	assert_array(_errors(resource)).contains_exactly(["player: has no attack 'ranged'"])


func test_every_error_is_collected_in_order() -> void:
	var resource := C.combat()
	resource.hit_chance_min = -1
	resource.player.defense = -1
	resource.enemy_kinds[1].glyph = "#"
	resource.player.attacks.remove_at(1)
	(
		assert_array(_errors(resource))
		. contains_exactly(
			[
				"hit chance minimum -1 is outside 0..100",
				"player: defense -1 is negative",
				"enemy kind 'brute': glyph '#' is reserved",
				"player: has no attack 'ranged'",
			]
		)
	)
