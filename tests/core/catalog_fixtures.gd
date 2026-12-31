extends RefCounted
## Builders of catalog folders for the catalog tests (not a test suite). Entries are dictionaries
## written as JSON files under user://catalog_tests/<name>/ (specs/007-data-layer/contracts/
## catalog-format.md). demo() holds the shipped demo values.

const ROOT := "user://catalog_tests"
const FILES := {
	"skills": "skills.json",
	"monsters": "monsters.json",
	"items": "items.json",
	"player": "player.json",
}


static func skill(
	id: String,
	reach: int = 1,
	accuracy: int = 80,
	damage: Array[int] = [2, 4],
	cost: int = 0,
	cooldown: int = 0,
	radius: int = 0,
) -> Dictionary:
	return {
		"id": id,
		"name_key": "skill.%s.name" % id,
		"description_key": "skill.%s.description" % id,
		"effect": "damage",
		"cost": cost,
		"cooldown": cooldown,
		"range": reach,
		"accuracy": accuracy,
		"damage_min": damage[0],
		"damage_max": damage[1],
		"radius": radius,
	}


static func heal(id: String, amount: Array[int], cost: int, cooldown: int) -> Dictionary:
	return {
		"id": id,
		"name_key": "skill.%s.name" % id,
		"description_key": "skill.%s.description" % id,
		"effect": "heal",
		"cost": cost,
		"cooldown": cooldown,
		"heal_min": amount[0],
		"heal_max": amount[1],
	}


## stats = [max_health, defense, evasion]; extra adds optional fields.
static func monster(
	id: String, glyph: String, stats: Array[int], skills: Array, extra: Dictionary = {}
) -> Dictionary:
	var entry := {
		"id": id,
		"name_key": "enemy.demo.%s.name" % id,
		"description_key": "enemy.demo.%s.description" % id,
		"glyph": glyph,
		"max_health": stats[0],
		"defense": stats[1],
		"evasion": stats[2],
		"skills": skills,
	}
	entry.merge(extra)
	return entry


static func player(skills: Array = [], stamina: Array[int] = [12, 1]) -> Dictionary:
	return {
		"name_key": "combat.name.player",
		"max_health": 20,
		"defense": 1,
		"evasion": 15,
		"max_stamina": stamina[0],
		"stamina_regain": stamina[1],
		"carry_limit": 3600,
		"melee": "melee",
		"ranged": "ranged",
		"skills": skills,
	}


## The shipped demo catalog (contracts/catalog-format.md "Demo data"), without items.
static func demo() -> Dictionary:
	return {
		"skills":
		[
			skill("melee", 1, 80, [2, 4]),
			skill("ranged", 6, 70, [1, 3]),
			skill("heavy_strike", 1, 75, [5, 8], 4, 3),
			heal("first_aid", [4, 7], 5, 6),
			skill("blast", 5, 75, [2, 4], 6, 4, 1),
			skill("raider_strike", 1, 70, [1, 3]),
			skill("brute_strike", 1, 60, [2, 4]),
			skill("scavenger_strike", 1, 60, [1, 2]),
		],
		"monsters":
		[
			monster(
				"raider",
				"E",
				[6, 0, 10],
				["raider_strike"],
				{"personality": "cautious", "initiative": "high"}
			),
			monster(
				"brute",
				"B",
				[12, 1, 0],
				["brute_strike"],
				{"personality": "steadfast", "initiative": "low"}
			),
			monster(
				"scavenger",
				"S",
				[4, 0, 15],
				["scavenger_strike"],
				{"personality": "timid", "initiative": "medium"}
			),
		],
		"items": [],
		"player": player(["heavy_strike", "first_aid", "blast"]),
	}


## demo() without personalities and initiatives, for worlds without behavior data.
static func plain() -> Dictionary:
	var data := demo()
	for entry: Dictionary in data.monsters:
		entry.erase("personality")
		entry.erase("initiative")
	return data


## Writes data to user://catalog_tests/<name>/ and returns the folder. A key of FILES that data
## lacks leaves its file out; a String value is written as it is (broken JSON), anything else as
## JSON. Old files of the folder are removed first.
static func write(name: String, data: Dictionary) -> String:
	var folder := "%s/%s" % [ROOT, name]
	DirAccess.make_dir_recursive_absolute(folder)
	for file: String in FILES.values():
		if FileAccess.file_exists("%s/%s" % [folder, file]):
			DirAccess.remove_absolute("%s/%s" % [folder, file])
	for key: String in FILES:
		if not data.has(key):
			continue
		var value: Variant = data[key]
		var text: String = value if value is String else JSON.stringify(value, "  ")
		var handle := FileAccess.open("%s/%s" % [folder, FILES[key]], FileAccess.WRITE)
		handle.store_string(text)
		handle.close()
	return folder


## Combat data naming the folder and monsters, with the demo seed and hit chance bounds.
static func combat(folder: String, monsters: Array[StringName]) -> CombatResource:
	var resource := CombatResource.new()
	resource.rng_seed = 20261213
	resource.hit_chance_min = 5
	resource.hit_chance_max = 95
	resource.catalog_dir = folder
	resource.monsters = monsters
	return resource


## A WorldEngine on maps (world_fixtures.map entries) with data written to the folder name. chance
## sets both hit chance bounds (100: every roll hits); monsters defaults to every monster of data in
## order; vision and behavior are optional.
static func engine(
	name: String,
	data: Dictionary,
	maps: Array,
	chance: int = 100,
	vision: VisionResource = null,
	behavior: BehaviorResource = null,
	monsters: Array[StringName] = [],
) -> WorldEngine:
	var ids: Array[StringName] = monsters.duplicate()
	if ids.is_empty():
		for entry: Dictionary in data.monsters:
			ids.append(StringName(entry.id))
	var resource := WorldResource.new()
	for entry: WorldMapResource in maps:
		resource.maps.append(entry)
	resource.combat = combat(write(name, data), ids)
	resource.combat.hit_chance_min = chance
	resource.combat.hit_chance_max = chance
	resource.vision = vision
	resource.behavior = behavior
	var result := WorldParser.parse(resource)
	assert(result.errors.is_empty(), "test world: %s" % [result.errors])
	return WorldEngine.new(result.world)


## plain() with a sturdy player (health 1000) for the skill tests.
static func sturdy() -> Dictionary:
	var data := plain()
	data.player["max_health"] = 1000
	return data


## The parse of data written to the folder name.
static func parse(name: String, data: Dictionary) -> CatalogParseResult:
	return CatalogParser.parse(write(name, data))
