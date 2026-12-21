extends GdUnitTestSuite
## The rules between fields and the references of a catalog (specs/007-data-layer/contracts/
## catalog-format.md, messages D14 and D18 to D29; spec.md FR-004, FR-010, FR-013, FR-015,
## FR-017): each names the entry, the field and the other id, and a broken entry causes no
## follow-up message for the entries that name it.

const K := preload("res://tests/core/catalog_fixtures.gd")


static func _item(id: String, category: String, extra: Dictionary = {}) -> Dictionary:
	var entry := {
		"id": id,
		"name_key": "item.%s.name" % id,
		"description_key": "item.%s.description" % id,
		"category": category,
		"weight": 10,
		"max_stack": 1,
		"permanent": false,
	}
	entry.merge(extra, true)
	return entry


static func _errors(name: String, data: Dictionary) -> Array:
	return Array(K.parse(name, data).errors)


func _expect(name: String, data: Dictionary, messages: Array) -> void:
	assert_array(_errors(name, data)).contains_exactly(messages)


func test_d14_swapped_bounds() -> void:
	var data := K.demo()
	data.skills[0]["damage_min"] = 5
	data.skills[3]["heal_min"] = 8
	_expect(
		"d14",
		data,
		[
			"skills.json: skill 'melee': damage_min 5 is above damage_max 4",
			"skills.json: skill 'first_aid': heal_min 8 is above heal_max 7",
		]
	)


func test_d18_an_id_twice_in_one_list() -> void:
	var data := K.demo()
	data.monsters[0]["skills"] = ["raider_strike", "melee", "raider_strike"]
	data.player["skills"] = ["blast", "blast"]
	data.items = [_item("pipe", "weapon", {"skills": ["melee", "melee"]})]
	_expect(
		"d18",
		data,
		[
			"monsters.json: monster 'raider': skills names 'raider_strike' twice",
			"items.json: item 'pipe': skills names 'melee' twice",
			"player.json: skills names 'blast' twice",
		]
	)


func test_d19_map_characters() -> void:
	var data := K.demo()
	data.monsters[0]["glyph"] = "EE"
	data.monsters[1]["glyph"] = "#"
	data.monsters[2]["glyph"] = "@"
	_expect(
		"d19",
		data,
		[
			"monsters.json: monster 'raider': glyph 'EE' is not one character",
			"monsters.json: monster 'brute': glyph '#' is reserved",
			"monsters.json: monster 'scavenger': glyph '@' is reserved",
		]
	)


func test_d20_the_first_monster_skill_must_be_basic() -> void:
	var data := K.demo()
	data.monsters[0]["skills"] = ["blast", "raider_strike"]
	data.monsters[1]["skills"] = ["first_aid"]
	data.monsters[2]["skills"] = ["scavenger_strike", "blast"]
	_expect(
		"d20",
		data,
		[
			"monsters.json: monster 'raider': first skill 'blast' is not a basic damage skill",
			"monsters.json: monster 'brute': first skill 'first_aid' is not a basic damage skill",
		]
	)


func test_d21_to_d24_item_rules() -> void:
	var data := K.demo()
	data.items = [
		_item("salve", "weapon", {"skills": ["first_aid"]}),
		_item("vest", "armor", {"defense": 0, "evasion": 0}),
		_item("sword", "weapon", {"skills": ["melee"], "max_stack": 2}),
		_item("helm", "armor", {"defense": 1, "evasion": 0, "max_stack": 3}),
		_item("key", "key_item", {"max_stack": 5}),
		_item("pass", "key_item"),
	]
	_expect(
		"d21",
		data,
		[
			"items.json: item 'vest': defense and evasion are both 0",
			"items.json: item 'sword': max_stack 2 must be 1 for weapon",
			"items.json: item 'helm': max_stack 3 must be 1 for armor",
			"items.json: item 'key': max_stack 5 must be 1 for key_item",
			"items.json: item 'key': permanent must be true for key_item",
			"items.json: item 'pass': permanent must be true for key_item",
			"items.json: item 'salve': skills has no damage skill",
		]
	)


func test_d25_and_d26_the_melee_and_ranged_slots() -> void:
	var data := K.demo()
	data.player["melee"] = "ranged"
	data.player["ranged"] = "blast"
	data.player["skills"] = ["heavy_strike", "first_aid"]
	_expect(
		"d25",
		data,
		[
			"player.json: melee 'ranged' has range 6, expected 1",
			"player.json: ranged 'blast' is not a basic damage skill",
		]
	)
	data.player["melee"] = "first_aid"
	data.player["ranged"] = "ranged"
	data.player["skills"] = ["heavy_strike"]
	_expect("d25_heal", data, ["player.json: melee 'first_aid' is not a basic damage skill"])


func test_d27_at_most_nine_numbered_skills() -> void:
	var data := K.demo()
	var many: Array = []
	for index in 10:
		var id := "jab_%d" % index
		data.skills.append(K.skill(id))
		many.append(id)
	data.player["skills"] = many
	_expect("d27", data, ["player.json: skills has 10 entries, at most 9"])


func test_d28_a_slot_skill_in_the_numbered_list() -> void:
	var data := K.demo()
	data.player["skills"] = ["melee", "heavy_strike", "ranged"]
	_expect(
		"d28",
		data,
		[
			"player.json: skills names 'melee', which is already the melee skill",
			"player.json: skills names 'ranged', which is already the ranged skill",
		]
	)


func test_d29_a_cost_the_player_can_never_pay() -> void:
	var data := K.demo()
	data.player["max_stamina"] = 5
	_expect("d29", data, ["player.json: skill 'blast' costs 6, above max_stamina 5"])
	data.player["max_stamina"] = 0
	data.player["skills"] = []
	_expect("d29_zero", data, [])


func test_a_broken_skill_causes_no_follow_up_messages() -> void:
	var data := K.demo()
	data.skills[2]["cost"] = 2.5
	data.skills[4]["effect"] = "fire"
	data.skills[5]["radius"] = -1
	data.player["max_stamina"] = 1
	data.items = [_item("pipe", "weapon", {"skills": ["blast"]})]
	_expect(
		"follow_up",
		data,
		[
			"skills.json: skill 'heavy_strike': cost 2.5 is not a whole number",
			"skills.json: skill 'blast': effect 'fire' is not one of damage, heal",
			"skills.json: skill 'raider_strike': radius -1 is outside 0..1000000",
			"player.json: skill 'first_aid' costs 5, above max_stamina 1",
		]
	)


func test_a_duplicate_entry_still_has_its_references_checked() -> void:
	var data := K.demo()
	data.monsters.append(K.monster("raider", "R", [6, 0, 10], ["ghost_strike", "blast"]))
	var result := K.parse("duplicate", data)
	(
		assert_array(Array(result.errors))
		. contains_exactly(
			[
				"monsters.json: monster 'raider': id is also used by monster 0",
				"monsters.json: monster 'raider': skills names unknown skill 'ghost_strike'",
			]
		)
	)
	assert_int(result.catalog.monsters.size()).is_equal(3)
	assert_str(result.catalog.monster(&"raider").glyph).is_equal("E")


func test_an_entry_without_an_id_still_has_its_references_checked() -> void:
	var data := K.demo()
	var salve := _item("salve", "consumable", {"skill": "ghost"})
	salve.erase("id")
	data.items = [_item("pipe", "weapon", {"skills": ["melee"]}), salve]
	var result := K.parse("no_id", data)
	(
		assert_array(Array(result.errors))
		. contains_exactly(
			[
				"items.json: item 1: has no id",
				"items.json: item 1: skill names unknown skill 'ghost'",
			]
		)
	)
	assert_int(result.catalog.items.size()).is_equal(1)


func test_rules_between_fields_come_with_their_entry() -> void:
	var data := K.demo()
	data.skills[0]["damage_min"] = 9
	data.skills[1]["accuracy"] = 101
	data.monsters[0]["skills"] = ["blast"]
	_expect(
		"order",
		data,
		[
			"skills.json: skill 'melee': damage_min 9 is above damage_max 4",
			"skills.json: skill 'ranged': accuracy 101 is outside 0..100",
			"monsters.json: monster 'raider': first skill 'blast' is not a basic damage skill",
		]
	)
