extends GdUnitTestSuite
## The shipped catalog (data/catalog/) and its use by the demo world (specs/007-data-layer/spec.md
## User Story 1 scenarios 2 and 3, User Story 3 scenario 4, SC-005, SC-007, FR-002, research.md
## R14): valid, the only definition of the demo's monsters and attacks, an item of every category,
## every text key in both languages, and changes in data alone reach the game.

const K := preload("res://tests/core/catalog_fixtures.gd")

const CATALOG := "res://data/catalog"
const DEMO_WORLD := "res://data/world/demo_world.tres"
const DEMO_COMBAT := "res://data/combat/demo_combat.tres"
const RAIDER := 0


## The shipped catalog files as data for catalog_fixtures.write().
static func _shipped() -> Dictionary:
	var data := {}
	for key: String in K.FILES:
		var text := FileAccess.get_file_as_string("%s/%s" % [CATALOG, K.FILES[key]])
		data[key] = JSON.parse_string(text)
	return data


## The demo world with its combat data pointed at folder and, when given, other maps.
static func _demo_with(folder: String, maps: Array[WorldMapResource] = []) -> WorldParseResult:
	var demo := load(DEMO_WORLD) as WorldResource
	var resource := WorldResource.new()
	resource.pursuit_distance = demo.pursuit_distance
	resource.maps = maps if not maps.is_empty() else demo.maps
	resource.vision = demo.vision
	resource.behavior = demo.behavior
	var monsters: Array[StringName] = demo.combat.monsters.duplicate()
	if maps.size() > 0 and not monsters.has(&"lurker"):
		monsters.append(&"lurker")
	resource.combat = K.combat(folder, monsters)
	resource.combat.rng_seed = demo.combat.rng_seed
	return WorldParser.parse(resource)


func test_the_shipped_catalog_has_no_errors() -> void:
	var result := CatalogParser.parse(CATALOG)
	assert_array(Array(result.errors)).is_empty()
	assert_int(result.catalog.skills.size()).is_equal(9)
	assert_object(result.catalog.skill(&"pipe_sweep")).is_not_null()
	assert_int(result.catalog.monsters.size()).is_equal(3)
	assert_object(result.catalog.player).is_not_null()


func test_the_demo_combat_data_only_names_the_catalog() -> void:
	var combat := load(DEMO_COMBAT) as CombatResource
	assert_object(combat.player).is_null()
	assert_array(combat.enemy_kinds).is_empty()
	assert_str(combat.catalog_dir).is_equal(CATALOG)
	assert_array(combat.monsters).contains_exactly([&"raider", &"brute", &"scavenger"])
	assert_int(combat.rng_seed).is_equal(20261213)
	assert_int(combat.hit_chance_min).is_equal(5)
	assert_int(combat.hit_chance_max).is_equal(95)


func test_the_demo_world_uses_the_catalog() -> void:
	var result := WorldParser.parse(load(DEMO_WORLD) as WorldResource)
	assert_array(Array(result.errors)).is_empty()
	var world := result.world
	assert_object(world.catalog).is_not_null()
	assert_that(world.combat.enemy_kinds[RAIDER].attacks[0].id).is_equal(&"raider_strike")
	assert_int(world.combat.numbered.size()).is_equal(3)


func test_a_changed_monster_value_reaches_every_enemy_of_its_kind() -> void:
	var data := _shipped()
	data.monsters[RAIDER]["max_health"] = 9
	var result := _demo_with(K.write("changed_raider", data))
	assert_array(Array(result.errors)).is_empty()
	var state := WorldState.initial(result.world)
	var raiders := 0
	for map_state in state.maps:
		for index in map_state.kinds.size():
			if map_state.kinds[index] == RAIDER:
				raiders += 1
				assert_int(map_state.health[index]).is_equal(9)
	assert_int(raiders).is_greater(1)


func test_a_new_monster_from_data_alone_appears_and_acts() -> void:
	var data := _shipped()
	data.monsters.append(K.monster("lurker", "L", [5, 0, 0], ["raider_strike"]))
	var demo := load(DEMO_WORLD) as WorldResource
	var maps: Array[WorldMapResource] = []
	for entry in demo.maps:
		var copy := WorldMapResource.new()
		copy.id = entry.id
		copy.name_key = entry.name_key
		copy.grid_cell = entry.grid_cell
		copy.layout = entry.layout
		maps.append(copy)
	var station := maps[0]
	var rows := PackedStringArray(station.layout.rows)
	var start := _start(rows)
	# The lurker starts on a floor cell next to the player, so it attacks on the first turn.
	for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var cell := start + offset
		if rows[cell.y][cell.x] == ".":
			rows[cell.y] = rows[cell.y].substr(0, cell.x) + "L" + rows[cell.y].substr(cell.x + 1)
			break
	var layout := MapLayoutResource.new()
	layout.rows = rows
	station.layout = layout
	var result := _demo_with(K.write("lurker", data), maps)
	assert_array(Array(result.errors)).is_empty()
	var engine := WorldEngine.new(result.world)
	var lurker := result.world.combat.enemy_kinds.size() - 1
	assert_that(result.world.combat.enemy_kinds[lurker].id).is_equal(&"lurker")
	assert_bool(engine.wait()).is_true()
	var attackers: Array[int] = []
	for outcome in engine.state.outcomes:
		attackers.append(outcome.attacker)
	assert_array(attackers).contains([lurker])


func test_the_shipped_catalog_has_an_item_of_every_category() -> void:
	var catalog := CatalogParser.parse(CATALOG).catalog
	var categories := {}
	for item in catalog.items:
		categories[item.category] = true
	for category: int in Item.Category.values():
		assert_bool(categories.has(category)).override_failure_message(str(category)).is_true()


func test_every_text_key_of_the_shipped_catalog_has_both_languages() -> void:
	var rows := _translation_rows()
	var catalog := CatalogParser.parse(CATALOG).catalog
	var keys: Array[String] = [catalog.player.combatant.name_key]
	var entries: Array = []
	entries.append_array(catalog.skills)
	entries.append_array(catalog.monsters)
	entries.append_array(catalog.items)
	for entry: Variant in entries:
		keys.append(entry.name_key)
		keys.append(entry.description_key)
	for monster in catalog.monsters:
		if monster.personality != &"":
			keys.append("personality.demo.%s" % monster.personality)
	for key in keys:
		assert_bool(rows.has(key)).override_failure_message("no row: %s" % key).is_true()
		if rows.has(key):
			assert_str(rows[key][0]).override_failure_message("no zh_TW: %s" % key).is_not_empty()
			assert_str(rows[key][1]).override_failure_message("no en: %s" % key).is_not_empty()


## The translation rows by key: [zh_TW, en].
static func _translation_rows() -> Dictionary:
	var rows := {}
	var file := FileAccess.open("res://translations/strings.csv", FileAccess.READ)
	var header := file.get_csv_line()
	var zh := header.find("zh_TW")
	var en := header.find("en")
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() > maxi(zh, en):
			rows[line[0]] = [line[zh], line[en]]
	return rows


static func _start(rows: PackedStringArray) -> Vector2i:
	for y in rows.size():
		var x := rows[y].find("@")
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i(-1, -1)
