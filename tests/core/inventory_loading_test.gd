extends GdUnitTestSuite
## Spec 008 D03 and SC-001. Use real catalog parsing and the world loading boundary.

const K := preload("res://tests/core/catalog_fixtures.gd")
const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
const CELL := Vector2i(1, 1)
const KEY := Vector3i(1, 1, 0)


func _data() -> Dictionary:
	var data := K.plain()
	for file in ["skills", "items"]:
		var path := "res://data/catalog/%s.json" % file
		data[file] = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data


func _resource(data: Dictionary) -> WorldResource:
	var map := F.map(&"home", Vector2i.ZERO, ["#..", ".@.", "..."])
	var resource := F.world([map])
	resource.combat = K.combat(K.write("inventory_load", data), [&"raider"])
	return resource


func _invalid(resource: WorldResource, entry: String, reason: String) -> void:
	var parsed := WorldParser.parse(resource)
	assert_object(parsed.world).is_null()
	var messages := " ".join(parsed.errors)
	assert_str(messages).contains(entry)
	assert_str(messages).contains(reason)


func test_limit_and_weapon_cost_boundaries() -> void:
	for limit in [null, 0, -1, 1.5, "12"]:
		var invalid := _data()
		if limit == null:
			invalid.player.erase("carry_limit")
		else:
			invalid.player.carry_limit = limit
		_invalid(_resource(invalid), "player", "carry_limit")
	var data := _data()
	for skill in data.skills:
		if skill.id == "pipe_sweep":
			skill.cost = 12
			assert_object(WorldParser.parse(_resource(data)).world).is_not_null()
			skill.cost = 13
			_invalid(_resource(data), "pipe_sweep", "above max_stamina 12")


func test_pickup_errors_name_the_entry_and_reason() -> void:
	var resource := _resource(_data())
	for row in [
		["lost", 1, CELL, "lost"],
		["bandage", 0, CELL, "invalid count"],
		["bandage", -1, CELL, "invalid count"],
		["bandage", 1.5, CELL, "invalid count"],
		["bandage", 1, Vector2i.ZERO, "blocked"],
		["bandage", 1, Vector2i(-1, 1), "outside"],
		["bandage", 1, Vector2i(3, 1), "outside"],
		["bandage", 1, Vector2i(1, -1), "outside"],
		["bandage", 1, Vector2i(1, 3), "outside"],
	]:
		resource.maps[0].pickups = [{"item": row[0], "count": row[1], "cell": row[2]}]
		_invalid(resource, "map 'home' pickup 0", row[3])


func test_catalog_failure_never_disables_inventory_validation() -> void:
	var resource := _resource(_data())
	resource.combat.catalog_dir = "user://catalog_tests/no_such_folder_008"
	_invalid(resource, "combat", "skills.json")
	for combat in [null, C.fixed(100, 2, 1)]:
		resource.combat = combat
		resource.maps[0].pickups = []
		var world := WorldParser.parse(resource).world
		assert_object(world).is_not_null()
		assert_object(world.starting_inventory).is_null()
		resource.maps[0].pickups = [{"item": "bandage", "count": 1, "cell": CELL}]
		_invalid(resource, "pickup 0", "catalog")


func test_starting_pack_and_both_slots_share_one_limit_and_reset() -> void:
	var data := _data()
	data.player.carry_limit = 3050
	var resource := _resource(data)
	assert_bool("starting_loadout" in resource).is_true()
	if not "starting_loadout" in resource:
		return
	var rows := [
		{"item": "iron_pipe", "count": 1, "slot": "weapon"},
		{"item": "padded_jacket", "count": 1, "slot": "armor"},
		{"item": "bandage", "count": 1},
	]
	resource.set("starting_loadout", rows)
	var engine := WorldEngine.new(WorldParser.parse(resource).world)
	var start := engine.state.duplicate_state()
	assert_int(start.inventory.weight()).is_equal(3050)
	assert_int(start.inventory.effective_player().defense).is_equal(2)
	assert_bool(engine.skills.check_numbered(4).known).is_true()
	assert_str(engine.gear(&"armor")).is_empty()
	assert_str(engine.transfer(&"bandage", 1, false)).is_empty()
	engine.reset()
	assert_bool(engine.state.equals(start)).is_true()
	data.player.carry_limit = 3049
	resource.combat = _resource(data).combat
	_invalid(resource, "loadout 2", "overweight")
	for row in [
		{"item": "iron_pipe", "count": 1, "slot": "armor"},
		{"item": "iron_pipe", "count": 2, "slot": "weapon"},
		{"item": "lost", "count": 1},
		{"item": "bandage", "count": 0.5},
	]:
		resource.set("starting_loadout", [row])
		_invalid(resource, "loadout 0", str(row.item))
	resource.set("starting_loadout", [rows[0], rows[0]])
	_invalid(resource, "loadout 1", "occupied")
	resource.combat = null
	_invalid(resource, "loadout 0", "catalog")


func test_starting_weapon_rejects_tenth_distinct_skill() -> void:
	var data := _data()
	for i in 6:
		var id := "extra_%d" % i
		data.skills.append(K.skill(id))
		data.player.skills.append(id)
	var resource := _resource(data)
	assert_object(WorldParser.parse(resource).world).is_not_null()
	resource.set("starting_loadout", [{"item": "iron_pipe", "slot": "weapon", "count": 1}])
	_invalid(resource, "loadout 0", "skill_limit")


func test_oldest_first_conservation_and_one_gram_boundaries() -> void:
	var data := _data()
	data.player.carry_limit = 101
	for item in data.items:
		if item.id == "scrap_metal":
			item.weight = 1
	var resource := _resource(data)
	resource.maps[0].pickups = [
		{"item": "scrap_metal", "count": 103, "cell": CELL},
		{"item": "station_key", "count": 1, "cell": CELL},
	]
	var e := WorldEngine.new(WorldParser.parse(resource).world)
	var orig := e.state.inventory
	var pile: Array = orig.ground[KEY]
	assert_int(pile.size()).is_equal(4)
	for i in 4:
		assert_int(pile[i].count).is_equal([50, 50, 3, 1][i])
		assert_int(pile[i].serial).is_equal(i + 1)
	assert_that(pile[3].item).is_equal(&"station_key")
	var id := &"scrap_metal"
	assert_str(e.transfer(id, 100, true)).is_empty()
	assert_int(e.state.inventory.weight()).is_equal(100)
	assert_int(e.state.inventory.ground[KEY][0].serial).is_equal(3)
	assert_str(e.transfer(id, 1, true)).is_empty()
	assert_int(e.state.inventory.weight()).is_equal(101)
	var full := e.state.duplicate_state()
	assert_str(e.transfer(id, 1, true)).is_equal("over_capacity")
	assert_str(e.transfer(id, 3, true)).is_equal("insufficient_stock")
	assert_str(e.transfer(&"station_key", 1, false)).is_equal("insufficient_stock")
	assert_bool(e.state.equals(full)).is_true()
	assert_str(e.transfer(id, 99, false)).is_empty()
	var bag := e.state.inventory
	assert_int(bag.pack[0].serial).is_equal(6)
	assert_int(bag.pack[0].count).is_equal(1)
	assert_int(bag.pack[1].count).is_equal(1)
	assert_int(bag.ground[KEY][0].count).is_equal(50)
	assert_int(bag.ground[KEY][0].serial).is_equal(3)
	assert_int(InventoryState.totals(bag.ground[KEY])[id]).is_equal(101)
	assert_int(e.state.turn).is_equal(3)
	assert_str(e.transfer(&"station_key", 1, true)).is_empty()
	assert_str(e.transfer(&"station_key", 2, false)).is_equal("insufficient_stock")
	assert_str(e.transfer(&"station_key", 1, false)).is_equal("permanent_item")
	assert_int(e.state.turn).is_equal(4)
	assert_int(InventoryState.totals(orig.ground[KEY])[id]).is_equal(103)
	assert_array(orig.pack).is_empty()
