extends GdUnitTestSuite
## Reading a catalog folder (specs/007-data-layer/contracts/catalog-format.md, messages D1 to D6,
## D16 and D17; spec.md FR-001, FR-003, FR-010, FR-012): typed entries in file order, the player's
## slots, and the file and entry problems.

const K := preload("res://tests/core/catalog_fixtures.gd")


func _errors(name: String, data: Dictionary) -> Array:
	return Array(K.parse(name, data).errors)


func test_the_demo_catalog_reads_without_errors_in_file_order() -> void:
	var result := K.parse("demo", K.demo())
	assert_array(Array(result.errors)).is_empty()
	var catalog := result.catalog
	var ids: Array[StringName] = []
	for skill in catalog.skills:
		ids.append(skill.id)
	(
		assert_array(ids)
		. contains_exactly(
			[
				&"melee",
				&"ranged",
				&"heavy_strike",
				&"first_aid",
				&"blast",
				&"raider_strike",
				&"brute_strike",
				&"scavenger_strike",
			]
		)
	)
	assert_int(catalog.monsters.size()).is_equal(3)
	assert_that(catalog.monsters[2].id).is_equal(&"scavenger")
	assert_array(catalog.items).is_empty()


func test_skill_values_are_typed() -> void:
	var catalog := K.parse("skills", K.demo()).catalog
	var blast := catalog.skill(&"blast")
	assert_int(blast.effect).is_equal(Skill.Effect.DAMAGE)
	assert_int(blast.max_range).is_equal(5)
	assert_int(blast.accuracy).is_equal(75)
	assert_int(blast.damage_min).is_equal(2)
	assert_int(blast.damage_max).is_equal(4)
	assert_int(blast.radius).is_equal(1)
	assert_int(blast.cost).is_equal(6)
	assert_int(blast.cooldown).is_equal(4)
	assert_str(blast.name_key).is_equal("skill.blast.name")
	assert_str(blast.description_key).is_equal("skill.blast.description")
	var aid := catalog.skill(&"first_aid")
	assert_int(aid.effect).is_equal(Skill.Effect.HEAL)
	assert_int(aid.heal_min).is_equal(4)
	assert_int(aid.heal_max).is_equal(7)


func test_monster_values_and_skills() -> void:
	var catalog := K.parse("monsters", K.demo()).catalog
	var brute := catalog.monster(&"brute")
	assert_str(brute.glyph).is_equal("B")
	assert_int(brute.max_health).is_equal(12)
	assert_int(brute.defense).is_equal(1)
	assert_int(brute.evasion).is_equal(0)
	assert_that(brute.personality).is_equal(&"steadfast")
	assert_that(brute.initiative).is_equal(&"low")
	assert_int(brute.sight_range).is_equal(0)
	assert_int(brute.attacks.size()).is_equal(1)
	assert_object(brute.attacks[0]).is_same(catalog.skill(&"brute_strike"))
	assert_str(brute.description_key).is_equal("enemy.demo.brute.description")


func test_optional_monster_fields_default_to_the_world() -> void:
	var data := K.demo()
	data.monsters = [K.monster("lone", "L", [3, 0, 0], ["melee"], {"sight_range": 6})]
	var catalog := K.parse("optional", data).catalog
	var lone := catalog.monster(&"lone")
	assert_int(lone.sight_range).is_equal(6)
	assert_that(lone.personality).is_equal(&"")
	assert_that(lone.initiative).is_equal(&"")


func test_the_player_has_slots_and_numbered_skills() -> void:
	var catalog := K.parse("player", K.demo()).catalog
	var player := catalog.player
	assert_int(player.max_stamina).is_equal(12)
	assert_int(player.stamina_regain).is_equal(1)
	assert_object(player.slots[&"melee"]).is_same(catalog.skill(&"melee"))
	assert_object(player.slots[&"ranged"]).is_same(catalog.skill(&"ranged"))
	assert_object(player.slots[&"skill_1"]).is_same(catalog.skill(&"heavy_strike"))
	assert_object(player.slots[&"skill_3"]).is_same(catalog.skill(&"blast"))
	assert_bool(player.slots.has(&"skill_4")).is_false()
	assert_int(player.numbered.size()).is_equal(3)
	assert_object(player.numbered[1]).is_same(catalog.skill(&"first_aid"))
	var combatant := player.combatant
	assert_that(combatant.id).is_equal(&"player")
	assert_str(combatant.name_key).is_equal("combat.name.player")
	assert_int(combatant.max_health).is_equal(20)
	assert_int(combatant.defense).is_equal(1)
	assert_int(combatant.evasion).is_equal(15)
	var attack_ids: Array[StringName] = []
	for attack in combatant.attacks:
		attack_ids.append(attack.id)
	assert_array(attack_ids).contains_exactly(
		[&"melee", &"ranged", &"heavy_strike", &"first_aid", &"blast"]
	)


func test_a_player_without_numbered_skills() -> void:
	var data := K.demo()
	data.player = K.player([], [0, 0])
	var result := K.parse("no_skills", data)
	assert_array(Array(result.errors)).is_empty()
	assert_array(result.catalog.player.numbered).is_empty()
	assert_int(result.catalog.player.slots.size()).is_equal(2)


func test_a_missing_file_cannot_be_read() -> void:
	for key: String in K.FILES:
		var data := K.demo()
		data.erase(key)
		assert_array(_errors("missing_" + key, data)).contains_exactly(
			["%s: cannot be read" % K.FILES[key]]
		)


func test_broken_json_names_its_line() -> void:
	var data := K.demo()
	data.monsters = '[\n  {"id": "raider",\n  "glyph": }\n]'
	var errors := _errors("broken", data)
	assert_int(errors.size()).is_equal(1)
	assert_str(errors[0]).starts_with("monsters.json: line 3: ")
	data.monsters = "[1, }"
	errors = _errors("broken", data)
	assert_int(errors.size()).is_equal(1)
	assert_str(errors[0]).starts_with("monsters.json: line 1: ")


func test_the_wrong_outer_form() -> void:
	var data := K.demo()
	data.skills = {"id": "melee"}
	data.player = [K.player()]
	var errors := _errors("outer", data)
	assert_array(errors).contains(["skills.json: is not a list", "player.json: is not an object"])


func test_an_entry_that_is_not_an_object() -> void:
	var data := K.demo()
	data.monsters.insert(1, "brute")
	assert_array(_errors("entry", data)).contains_exactly(
		["monsters.json: monster 1: is not an object"]
	)


func test_an_entry_without_an_id() -> void:
	var data := K.demo()
	data.monsters[0].erase("id")
	data.monsters[1]["id"] = ""
	data.monsters[2]["id"] = 7
	(
		assert_array(_errors("no_id", data))
		. contains_exactly(
			[
				"monsters.json: monster 0: has no id",
				"monsters.json: monster 1: has no id",
				"monsters.json: monster 2: has no id",
			]
		)
	)


func test_an_id_used_twice_in_one_type() -> void:
	var data := K.demo()
	data.skills.append(K.skill("blast"))
	assert_array(_errors("twice", data)).contains_exactly(
		["skills.json: skill 'blast': id is also used by skill 4"]
	)


func test_the_same_id_in_two_types_is_allowed() -> void:
	var data := K.demo()
	data.monsters.append(K.monster("blast", "X", [2, 0, 0], ["melee"]))
	assert_array(_errors("two_types", data)).is_empty()


func test_an_unknown_skill_is_named_with_the_entry() -> void:
	var data := K.demo()
	data.monsters[0]["skills"] = ["raider_slash"]
	data.player["ranged"] = "bow"
	data.player["skills"] = ["heavy_strike", "fireball"]
	(
		assert_array(_errors("unknown", data))
		. contains_exactly(
			[
				"monsters.json: monster 'raider': skills names unknown skill 'raider_slash'",
				"player.json: ranged names unknown skill 'bow'",
				"player.json: skills names unknown skill 'fireball'",
			]
		)
	)


func test_a_monster_with_an_empty_skill_list() -> void:
	var data := K.demo()
	data.monsters[1]["skills"] = []
	assert_array(_errors("empty_skills", data)).contains_exactly(
		["monsters.json: monster 'brute': skills is empty"]
	)


func test_files_come_first_then_entries_in_file_order() -> void:
	var data := K.demo()
	data.erase("items")
	data.skills[2]["cost"] = -1
	data.monsters[0]["evasion"] = 200
	(
		assert_array(_errors("order", data))
		. contains_exactly(
			[
				"items.json: cannot be read",
				"skills.json: skill 'heavy_strike': cost -1 is outside 0..1000000",
				"monsters.json: monster 'raider': evasion 200 is outside 0..100",
			]
		)
	)


func test_a_broken_entry_is_kept_so_references_to_it_resolve() -> void:
	var data := K.demo()
	data.skills[5]["accuracy"] = 1.5
	var result := K.parse("best_effort", data)
	assert_array(Array(result.errors)).contains_exactly(
		["skills.json: skill 'raider_strike': accuracy 1.5 is not a whole number"]
	)
	assert_object(result.catalog.skill(&"raider_strike")).is_not_null()
	assert_object(result.catalog.monster(&"raider").attacks[0]).is_not_null()
