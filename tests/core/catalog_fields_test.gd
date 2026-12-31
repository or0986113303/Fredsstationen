extends GdUnitTestSuite
## The field check of one catalog entry (specs/007-data-layer/contracts/catalog-format.md, the four
## field tables and messages D7 to D13 and D15; spec.md FR-017, FR-023, SC-003). Expected limits are
## written here from the contract, not read from CatalogFields.

const PLACE := "skills.json: skill 'x'"
const MAX := 1000000

## type, variant (the base entry used), field, lowest, highest.
const NUMBERS: Array = [
	[&"skill", "damage", "cost", 0, MAX],
	[&"skill", "damage", "cooldown", 0, MAX],
	[&"skill", "damage", "range", 1, MAX],
	[&"skill", "damage", "accuracy", 0, 100],
	[&"skill", "damage", "damage_min", 0, MAX],
	[&"skill", "damage", "damage_max", 0, MAX],
	[&"skill", "damage", "radius", 0, MAX],
	[&"skill", "heal", "cost", 0, MAX],
	[&"skill", "heal", "cooldown", 0, MAX],
	[&"skill", "heal", "heal_min", 1, MAX],
	[&"skill", "heal", "heal_max", 1, MAX],
	[&"monster", "", "max_health", 1, MAX],
	[&"monster", "", "defense", 0, MAX],
	[&"monster", "", "evasion", 0, 100],
	[&"monster", "", "sight_range", 0, 40],
	[&"item", "material", "weight", 0, MAX],
	[&"item", "material", "max_stack", 1, MAX],
	[&"item", "armor", "defense", 0, MAX],
	[&"item", "armor", "evasion", 0, 100],
	[&"player", "", "max_health", 1, MAX],
	[&"player", "", "defense", 0, MAX],
	[&"player", "", "evasion", 0, 100],
	[&"player", "", "max_stamina", 0, MAX],
	[&"player", "", "stamina_regain", 0, MAX],
	[&"player", "", "carry_limit", 1, MAX],
]
## type, variant, field, kind word of D8, a value of the wrong kind.
const KINDS: Array = [
	[&"skill", "damage", "name_key", "text", 3],
	[&"skill", "damage", "description_key", "text", true],
	[&"skill", "damage", "effect", "text", 1],
	[&"skill", "damage", "cost", "a number", "4"],
	[&"skill", "damage", "range", "a number", true],
	[&"skill", "heal", "heal_max", "a number", [1]],
	[&"monster", "", "glyph", "text", 5],
	[&"monster", "", "skills", "a list", "strike"],
	[&"monster", "", "personality", "text", 1],
	[&"monster", "", "initiative", "text", {}],
	[&"item", "material", "category", "text", 2],
	[&"item", "material", "permanent", "true or false", 0],
	[&"item", "material", "weight", "a number", null],
	[&"item", "weapon", "skills", "a list", {}],
	[&"item", "consumable", "skill", "text", ["mend"]],
	[&"player", "", "melee", "text", 1],
	[&"player", "", "skills", "a list", "mend"],
	[&"player", "", "max_stamina", "a number", "12"],
]


static func _base(type: StringName, variant: String) -> Dictionary:
	var entry := {"id": "x", "name_key": "n", "description_key": "d"}
	match type:
		&"skill":
			entry.merge({"effect": variant, "cost": 0, "cooldown": 0})
			if variant == "damage":
				entry.merge(
					{"range": 1, "accuracy": 50, "damage_min": 1, "damage_max": 2, "radius": 0}
				)
			else:
				entry.merge({"heal_min": 1, "heal_max": 2})
		&"monster":
			entry.merge(
				{"glyph": "E", "max_health": 3, "defense": 0, "evasion": 0, "skills": ["strike"]}
			)
		&"item":
			entry.merge({"category": variant, "weight": 1, "max_stack": 1, "permanent": false})
			if variant == "weapon":
				entry["skills"] = ["strike"]
			elif variant == "armor":
				entry.merge({"defense": 1, "evasion": 0})
			elif variant == "consumable":
				entry["skill"] = "mend"
		&"player":
			entry = {
				"name_key": "n",
				"max_health": 20,
				"defense": 0,
				"evasion": 0,
				"max_stamina": 12,
				"stamina_regain": 1,
				"carry_limit": 3600,
				"melee": "melee",
				"ranged": "ranged",
				"skills": ["mend"],
			}
	return entry


static func _check(type: StringName, entry: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	CatalogFields.check(type, entry, PLACE, errors)
	return errors


func _expect(type: StringName, entry: Dictionary, message: String) -> void:
	var errors := _check(type, entry)
	(
		assert_array(Array(errors))
		. override_failure_message("%s %s: %s" % [type, entry, errors])
		. contains_exactly(["%s: %s" % [PLACE, message]])
	)


func test_valid_entries_of_every_type_and_variant_have_no_problem() -> void:
	for pair: Array in [
		[&"skill", "damage"],
		[&"skill", "heal"],
		[&"monster", ""],
		[&"item", "weapon"],
		[&"item", "armor"],
		[&"item", "consumable"],
		[&"item", "material"],
		[&"item", "key_item"],
		[&"player", ""],
	]:
		var errors := _check(pair[0], _base(pair[0], pair[1]))
		assert_array(Array(errors)).override_failure_message(str(pair)).is_empty()


func test_the_lowest_and_highest_value_of_every_number_are_accepted() -> void:
	for row: Array in NUMBERS:
		for value: int in [row[3], row[4]]:
			var entry := _base(row[0], row[1])
			entry[row[2]] = float(value)
			var errors := _check(row[0], entry)
			(
				assert_array(Array(errors))
				. override_failure_message("%s = %d" % [row, value])
				. is_empty()
			)


func test_one_below_and_one_above_every_number_are_refused() -> void:
	for row: Array in NUMBERS:
		for value: int in [row[3] - 1, row[4] + 1]:
			var entry := _base(row[0], row[1])
			entry[row[2]] = float(value)
			_expect(row[0], entry, "%s %d is outside %d..%d" % [row[2], value, row[3], row[4]])


func test_every_required_field_that_is_missing_is_reported() -> void:
	for pair: Array in [
		[&"skill", "damage"],
		[&"skill", "heal"],
		[&"monster", ""],
		[&"item", "weapon"],
		[&"item", "armor"],
		[&"item", "consumable"],
		[&"player", ""],
	]:
		for field: String in _base(pair[0], pair[1]):
			if field == "id":
				continue
			var entry := _base(pair[0], pair[1])
			entry.erase(field)
			_expect(pair[0], entry, "%s is missing" % field)


func test_the_optional_monster_fields_may_be_left_out_or_set() -> void:
	var entry := _base(&"monster", "")
	assert_array(Array(_check(&"monster", entry))).is_empty()
	entry.merge({"sight_range": 4.0, "personality": "timid", "initiative": "low"})
	var errors := PackedStringArray()
	var values := CatalogFields.check(&"monster", entry, PLACE, errors)
	assert_array(Array(errors)).is_empty()
	assert_int(values.sight_range).is_equal(4)
	assert_str(values.personality).is_equal("timid")
	assert_str(values.initiative).is_equal("low")


func test_a_value_of_the_wrong_kind_is_reported() -> void:
	for row: Array in KINDS:
		var entry := _base(row[0], row[1])
		entry[row[2]] = row[4]
		_expect(row[0], entry, "%s is not %s" % [row[2], row[3]])


func test_a_list_of_ids_holds_only_text() -> void:
	var entry := _base(&"monster", "")
	entry["skills"] = ["strike", 2]
	_expect(&"monster", entry, "skills is not a list of text")
	entry["skills"] = ["strike", ""]
	_expect(&"monster", entry, "skills is not a list of text")


func test_fractions_are_refused_and_never_rounded() -> void:
	for value: float in [1.5, 1.001]:
		var entry := _base(&"skill", "damage")
		entry["cooldown"] = value
		_expect(&"skill", entry, "cooldown %s is not a whole number" % str(value))
	var item := _base(&"item", "material")
	item["weight"] = 0.5
	_expect(&"item", item, "weight 0.5 is not a whole number")


func test_whole_floats_are_whole_numbers() -> void:
	var entry := _base(&"skill", "damage")
	entry["cooldown"] = 2.0
	# Too close to 1 for a 64-bit float: the recorded exception of FR-023.
	entry["cost"] = 1.00000000000000001
	var errors := PackedStringArray()
	var values := CatalogFields.check(&"skill", entry, PLACE, errors)
	assert_array(Array(errors)).is_empty()
	assert_int(values.cooldown).is_equal(2)
	assert_int(values.cost).is_equal(1)
	assert_bool(values.cooldown is int).is_true()


func test_an_unknown_field_is_reported() -> void:
	var entry := _base(&"skill", "damage")
	entry["coldown"] = 2
	_expect(&"skill", entry, "coldown is not a known field")
	var player := _base(&"player", "")
	player["id"] = "player"
	_expect(&"player", player, "id is not a known field")


func test_a_field_of_another_effect_or_category_is_reported() -> void:
	var heal := _base(&"skill", "heal")
	heal["range"] = 3
	_expect(&"skill", heal, "range does not apply to heal")
	var damage := _base(&"skill", "damage")
	damage["heal_max"] = 3
	_expect(&"skill", damage, "heal_max does not apply to damage")
	var material := _base(&"item", "material")
	material["skill"] = "mend"
	_expect(&"item", material, "skill does not apply to material")
	var weapon := _base(&"item", "weapon")
	weapon["defense"] = 1
	_expect(&"item", weapon, "defense does not apply to weapon")


func test_an_unknown_choice_is_reported() -> void:
	var monster := _base(&"monster", "")
	monster["initiative"] = "fast"
	_expect(&"monster", monster, "initiative 'fast' is not one of high, medium, low")
	var item := _base(&"item", "weapon")
	item["category"] = "tool"
	_expect(
		&"item", item, "category 'tool' is not one of weapon, armor, consumable, material, key_item"
	)


func test_an_unknown_effect_skips_the_fields_that_depend_on_it() -> void:
	var skill := {
		"id": "x",
		"name_key": "n",
		"description_key": "d",
		"effect": "poison",
		"cost": 0,
		"cooldown": 0,
		"heal_max": 3,
	}
	_expect(&"skill", skill, "effect 'poison' is not one of damage, heal")
	skill.erase("effect")
	_expect(&"skill", skill, "effect is missing")


func test_empty_text_is_reported() -> void:
	for pair: Array in [
		[&"skill", "damage", "name_key"],
		[&"monster", "", "description_key"],
		[&"monster", "", "glyph"],
		[&"monster", "", "personality"],
		[&"item", "consumable", "skill"],
		[&"player", "", "ranged"],
	]:
		var entry := _base(pair[0], pair[1])
		entry[pair[2]] = ""
		_expect(pair[0], entry, "%s is empty" % pair[2])


func test_each_field_reports_at_most_one_problem() -> void:
	var entry := _base(&"skill", "damage")
	entry["accuracy"] = 150.5
	entry["cost"] = -0.5
	var errors := _check(&"skill", entry)
	(
		assert_array(Array(errors))
		. contains_exactly(
			[
				"%s: cost -0.5 is not a whole number" % PLACE,
				"%s: accuracy 150.5 is not a whole number" % PLACE,
			]
		)
	)


func test_problems_of_several_fields_are_all_reported_in_table_order() -> void:
	var entry := _base(&"monster", "")
	entry.erase("glyph")
	entry["evasion"] = 101
	entry["skills"] = 3
	entry["colour"] = "red"
	var errors := _check(&"monster", entry)
	(
		assert_array(Array(errors))
		. contains_exactly(
			[
				"%s: glyph is missing" % PLACE,
				"%s: evasion 101 is outside 0..100" % PLACE,
				"%s: skills is not a list" % PLACE,
				"%s: colour is not a known field" % PLACE,
			]
		)
	)


func test_valid_values_are_returned_typed() -> void:
	var errors := PackedStringArray()
	var entry := _base(&"item", "weapon")
	entry["weight"] = 1200.0
	var values := CatalogFields.check(&"item", entry, PLACE, errors)
	assert_array(Array(errors)).is_empty()
	assert_bool(values.weight is int).is_true()
	assert_int(values.weight).is_equal(1200)
	assert_str(values.category).is_equal("weapon")
	assert_bool(values.permanent).is_false()
	assert_array(values.skills).contains_exactly(["strike"])
	assert_bool(values.has("id")).is_false()
