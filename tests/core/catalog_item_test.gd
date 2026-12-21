extends GdUnitTestSuite
## Items in the catalog (specs/007-data-layer/contracts/catalog-format.md "items.json", messages D16
## and D17; spec.md FR-014, FR-015): every category with its fields, the skills they name, file
## order and an empty list.

const K := preload("res://tests/core/catalog_fixtures.gd")


static func _item(id: String, category: String, extra: Dictionary = {}) -> Dictionary:
	var entry := {
		"id": id,
		"name_key": "item.%s.name" % id,
		"description_key": "item.%s.description" % id,
		"category": category,
		"weight": 100,
		"max_stack": 1,
		"permanent": false,
	}
	entry.merge(extra, true)
	return entry


static func _items() -> Array:
	return [
		_item("pipe", "weapon", {"weight": 1200, "skills": ["heavy_strike", "melee"]}),
		_item("jacket", "armor", {"defense": 1, "evasion": 5}),
		_item("bandage", "consumable", {"max_stack": 10, "skill": "first_aid"}),
		_item("scrap", "material", {"max_stack": 50, "weight": 0}),
		_item("key", "key_item", {"permanent": true}),
	]


func test_an_item_of_every_category_in_file_order() -> void:
	var data := K.demo()
	data.items = _items()
	var result := K.parse("items", data)
	assert_array(Array(result.errors)).is_empty()
	var catalog := result.catalog
	var ids: Array[StringName] = []
	var categories: Array[int] = []
	for item in catalog.items:
		ids.append(item.id)
		categories.append(item.category)
	assert_array(ids).contains_exactly([&"pipe", &"jacket", &"bandage", &"scrap", &"key"])
	(
		assert_array(categories)
		. contains_exactly(
			[
				Item.Category.WEAPON,
				Item.Category.ARMOR,
				Item.Category.CONSUMABLE,
				Item.Category.MATERIAL,
				Item.Category.KEY_ITEM,
			]
		)
	)


func test_the_values_of_each_category() -> void:
	var data := K.demo()
	data.items = _items()
	var catalog := K.parse("item_values", data).catalog
	var pipe := catalog.item(&"pipe")
	assert_str(pipe.name_key).is_equal("item.pipe.name")
	assert_str(pipe.description_key).is_equal("item.pipe.description")
	assert_int(pipe.weight).is_equal(1200)
	assert_int(pipe.max_stack).is_equal(1)
	assert_bool(pipe.permanent).is_false()
	assert_int(pipe.skills.size()).is_equal(2)
	assert_object(pipe.skills[0]).is_same(catalog.skill(&"heavy_strike"))
	assert_object(pipe.skills[1]).is_same(catalog.skill(&"melee"))
	var jacket := catalog.item(&"jacket")
	assert_int(jacket.defense).is_equal(1)
	assert_int(jacket.evasion).is_equal(5)
	assert_array(jacket.skills).is_empty()
	assert_object(jacket.skill).is_null()
	var bandage := catalog.item(&"bandage")
	assert_int(bandage.max_stack).is_equal(10)
	assert_object(bandage.skill).is_same(catalog.skill(&"first_aid"))
	assert_int(catalog.item(&"scrap").weight).is_equal(0)
	assert_bool(catalog.item(&"key").permanent).is_true()


func test_an_empty_item_list_is_valid() -> void:
	var result := K.parse("no_items", K.demo())
	assert_array(Array(result.errors)).is_empty()
	assert_array(result.catalog.items).is_empty()


func test_item_skill_references_must_name_skills() -> void:
	var data := K.demo()
	data.items = _items()
	data.items[0]["skills"] = ["heavy_strike", "spear"]
	data.items[2]["skill"] = "tonic"
	(
		assert_array(Array(K.parse("item_refs", data).errors))
		. contains_exactly(
			[
				"items.json: item 'pipe': skills names unknown skill 'spear'",
				"items.json: item 'bandage': skill names unknown skill 'tonic'",
			]
		)
	)


func test_a_reference_to_an_item_says_it_is_not_a_skill() -> void:
	var data := K.demo()
	data.items = _items()
	data.items[2]["skill"] = "scrap"
	data.monsters[0]["skills"] = ["pipe"]
	data.player["skills"] = ["heavy_strike", "key"]
	(
		assert_array(Array(K.parse("item_named", data).errors))
		. contains_exactly(
			[
				"monsters.json: monster 'raider': skills names 'pipe', which is an item, not a skill",
				"items.json: item 'bandage': skill names 'scrap', which is an item, not a skill",
				"player.json: skills names 'key', which is an item, not a skill",
			]
		)
	)


func test_a_weapon_with_an_empty_skill_list() -> void:
	var data := K.demo()
	data.items = _items()
	data.items[0]["skills"] = []
	assert_array(Array(K.parse("empty_weapon", data).errors)).contains_exactly(
		["items.json: item 'pipe': skills is empty"]
	)


func test_an_item_and_a_skill_may_share_an_id() -> void:
	var data := K.demo()
	data.items = [_item("blast", "material", {"max_stack": 5})]
	var result := K.parse("shared_id", data)
	assert_array(Array(result.errors)).is_empty()
	assert_object(result.catalog.item(&"blast")).is_not_null()
	assert_object(result.catalog.skill(&"blast")).is_not_null()


func test_item_entry_problems_use_the_item_place() -> void:
	var data := K.demo()
	data.items = _items()
	data.items[1].erase("id")
	data.items[3]["weight"] = -2
	data.items.append(_item("pipe", "material"))
	(
		assert_array(Array(K.parse("item_places", data).errors))
		. contains_exactly(
			[
				"items.json: item 1: has no id",
				"items.json: item 'scrap': weight -2 is outside 0..1000000",
				"items.json: item 'pipe': id is also used by item 0",
			]
		)
	)
