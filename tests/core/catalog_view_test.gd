extends GdUnitTestSuite
## The rows the catalog screen shows for an entry (specs/007-data-layer/contracts/view-and-input.md
## "CatalogView.rows"; spec.md FR-018, FR-022): exactly the fields that apply, numbers as values,
## translated values and referenced names as keys.

const K := preload("res://tests/core/catalog_fixtures.gd")


static func _catalog() -> Catalog:
	var data := K.demo()
	data.monsters.append(K.monster("lone", "L", [3, 0, 5], ["melee", "ranged"], {"sight_range": 6}))
	data.items = [
		{
			"id": "pipe",
			"name_key": "item.pipe.name",
			"description_key": "item.pipe.description",
			"category": "weapon",
			"weight": 1200,
			"max_stack": 1,
			"permanent": false,
			"skills": ["heavy_strike", "melee"],
		},
		{
			"id": "jacket",
			"name_key": "item.jacket.name",
			"description_key": "item.jacket.description",
			"category": "armor",
			"weight": 1800,
			"max_stack": 1,
			"permanent": false,
			"defense": 1,
			"evasion": 0,
		},
		{
			"id": "bandage",
			"name_key": "item.bandage.name",
			"description_key": "item.bandage.description",
			"category": "consumable",
			"weight": 50,
			"max_stack": 10,
			"permanent": false,
			"skill": "first_aid",
		},
		{
			"id": "scrap",
			"name_key": "item.scrap.name",
			"description_key": "item.scrap.description",
			"category": "material",
			"weight": 300,
			"max_stack": 50,
			"permanent": false,
		},
		{
			"id": "key",
			"name_key": "item.key.name",
			"description_key": "item.key.description",
			"category": "key_item",
			"weight": 20,
			"max_stack": 1,
			"permanent": true,
		},
	]
	var result := K.parse("view", data)
	assert(result.errors.is_empty(), str(result.errors))
	return result.catalog


static func _n(field: String, value: Variant) -> Dictionary:
	return {"label_key": "catalog.field.%s" % field, "value": value}


static func _k(field: String, keys: Array) -> Dictionary:
	return {"label_key": "catalog.field.%s" % field, "value_keys": keys}


func test_a_damage_skill() -> void:
	(
		assert_array(CatalogView.rows(_catalog().skill(&"blast")))
		. is_equal(
			[
				_k("effect", ["catalog.value.damage"]),
				_n("cost", 6),
				_n("cooldown", 4),
				_n("range", 5),
				_n("accuracy", 75),
				_n("damage_min", 2),
				_n("damage_max", 4),
				_n("radius", 1),
			]
		)
	)


func test_a_heal_skill() -> void:
	(
		assert_array(CatalogView.rows(_catalog().skill(&"first_aid")))
		. is_equal(
			[
				_k("effect", ["catalog.value.heal"]),
				_n("cost", 5),
				_n("cooldown", 6),
				_n("heal_min", 4),
				_n("heal_max", 7),
			]
		)
	)


func test_a_monster_with_its_own_values() -> void:
	(
		assert_array(CatalogView.rows(_catalog().monster(&"scavenger")))
		. is_equal(
			[
				_n("glyph", "S"),
				_n("max_health", 4),
				_n("defense", 0),
				_n("evasion", 15),
				_k("skills", ["skill.scavenger_strike.name"]),
				_k("sight_range", ["catalog.value.world_default"]),
				_k("personality", ["personality.demo.timid"]),
				_k("initiative", ["catalog.value.medium"]),
			]
		)
	)


func test_a_monster_with_the_world_defaults() -> void:
	(
		assert_array(CatalogView.rows(_catalog().monster(&"lone")))
		. is_equal(
			[
				_n("glyph", "L"),
				_n("max_health", 3),
				_n("defense", 0),
				_n("evasion", 5),
				_k("skills", ["skill.melee.name", "skill.ranged.name"]),
				_n("sight_range", 6),
				_k("personality", ["catalog.value.world_default"]),
				_k("initiative", ["catalog.value.world_default"]),
			]
		)
	)


func test_a_weapon_and_an_armor() -> void:
	var catalog := _catalog()
	(
		assert_array(CatalogView.rows(catalog.item(&"pipe")))
		. is_equal(
			[
				_k("category", ["catalog.value.weapon"]),
				_n("weight", 1200),
				_n("max_stack", 1),
				_k("permanent", ["catalog.value.no"]),
				_k("skills", ["skill.heavy_strike.name", "skill.melee.name"]),
			]
		)
	)
	(
		assert_array(CatalogView.rows(catalog.item(&"jacket")))
		. is_equal(
			[
				_k("category", ["catalog.value.armor"]),
				_n("weight", 1800),
				_n("max_stack", 1),
				_k("permanent", ["catalog.value.no"]),
				_n("defense_bonus", 1),
				_n("evasion_bonus", 0),
			]
		)
	)


func test_a_consumable_a_material_and_a_key_item() -> void:
	var catalog := _catalog()
	(
		assert_array(CatalogView.rows(catalog.item(&"bandage")))
		. is_equal(
			[
				_k("category", ["catalog.value.consumable"]),
				_n("weight", 50),
				_n("max_stack", 10),
				_k("permanent", ["catalog.value.no"]),
				_k("skill", ["skill.first_aid.name"]),
			]
		)
	)
	(
		assert_array(CatalogView.rows(catalog.item(&"scrap")))
		. is_equal(
			[
				_k("category", ["catalog.value.material"]),
				_n("weight", 300),
				_n("max_stack", 50),
				_k("permanent", ["catalog.value.no"]),
			]
		)
	)
	(
		assert_array(CatalogView.rows(catalog.item(&"key")))
		. is_equal(
			[
				_k("category", ["catalog.value.key_item"]),
				_n("weight", 20),
				_n("max_stack", 1),
				_k("permanent", ["catalog.value.yes"]),
			]
		)
	)


func test_every_label_key_is_a_catalog_field() -> void:
	var catalog := _catalog()
	var entries: Array = []
	entries.append_array(catalog.skills)
	entries.append_array(catalog.monsters)
	entries.append_array(catalog.items)
	var csv := FileAccess.get_file_as_string("res://translations/strings.csv")
	for entry: Variant in entries:
		for row: Dictionary in CatalogView.rows(entry):
			assert_str(csv).contains("\n%s," % row.label_key)
			for key: String in row.get("value_keys", []):
				if key.begins_with("catalog."):
					assert_str(csv).contains("\n%s," % key)
