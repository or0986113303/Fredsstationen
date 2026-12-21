extends GdUnitTestSuite
## A world's use of its catalog (specs/007-data-layer/contracts/catalog-format.md, messages D30 to
## D34; spec.md SC-003, User Story 4 scenarios 1 to 3): the world-level problems, the Spec 006 check
## of personalities for the named monsters, and one load that reports every mistake in order.

const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
const B := preload("res://tests/core/behavior_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")
const K := preload("res://tests/core/catalog_fixtures.gd")

const EMPTY: Array[String] = ["@..", "...", "..."]
const RAIDERS: Array[String] = ["@.E", "...", "..."]


static func _parse(
	data: Dictionary,
	monsters: Array[StringName],
	rows: Array[String] = EMPTY,
	behavior: BehaviorResource = null,
) -> WorldParseResult:
	var resource := F.world([F.map(&"field", Vector2i(0, 0), rows)])
	resource.combat = K.combat(K.write("world", data), monsters)
	if behavior != null:
		resource.vision = V.vision()
		resource.behavior = behavior
	return WorldParser.parse(resource)


func _expect(result: WorldParseResult, messages: Array) -> void:
	assert_array(Array(result.errors)).contains_exactly(messages)
	assert_object(result.world).is_null()


func test_d30_a_catalog_and_inline_data_together() -> void:
	var resource := F.world([F.map(&"field", Vector2i(0, 0), RAIDERS)])
	resource.combat = K.combat(K.write("d30", K.plain()), [&"raider"])
	resource.combat.player = C.player()
	var result := WorldParser.parse(resource)
	_expect(result, ["combat: combat data has both a catalog and its own player or enemy kinds"])
	resource.combat.player = null
	resource.combat.enemy_kinds.append(C.raider())
	_expect(
		WorldParser.parse(resource),
		["combat: combat data has both a catalog and its own player or enemy kinds"]
	)


func test_d31_a_world_that_names_no_monsters() -> void:
	_expect(_parse(K.plain(), []), ["combat: the world names no monsters"])


func test_d32_an_unknown_monster() -> void:
	_expect(
		_parse(K.plain(), [&"raider", &"ghost"], RAIDERS),
		["combat: the world names unknown monster 'ghost'"]
	)


func test_d33_a_monster_named_twice() -> void:
	_expect(
		_parse(K.plain(), [&"raider", &"brute", &"raider"], RAIDERS),
		["combat: the world names monster 'raider' twice"]
	)


func test_d34_two_named_monsters_share_a_glyph() -> void:
	var data := K.plain()
	data.monsters[1]["glyph"] = "E"
	_expect(
		_parse(data, [&"raider", &"brute"], RAIDERS),
		["combat: monsters 'raider' and 'brute' both use glyph 'E'"]
	)
	var result := _parse(data, [&"raider", &"scavenger"], RAIDERS)
	assert_array(Array(result.errors)).is_empty()


## The map holds no monster, so only the guard of D32 is checked here.
func test_hit_chance_bounds_are_checked_while_the_catalog_has_errors() -> void:
	var resource := F.world([F.map(&"field", Vector2i(0, 0), RAIDERS)])
	var data := K.plain()
	data.skills[0]["cooldown"] = 1.5
	resource.combat = K.combat(K.write("bounds", data), [&"raider"])
	resource.combat.hit_chance_min = -1
	_expect(
		WorldParser.parse(resource),
		[
			"combat: skills.json: skill 'melee': cooldown 1.5 is not a whole number",
			"combat: hit chance minimum -1 is outside 0..100",
		]
	)


func test_no_unknown_monster_messages_when_monsters_json_is_unusable() -> void:
	var data := K.plain()
	data.erase("monsters")
	_expect(_parse(data, [&"raider", &"brute"]), ["combat: monsters.json: cannot be read"])


## Expected green before Phase 6: it checks the wiring of Phase 3 (only named monsters reach the
## Spec 006 behavior check), not a new rule; the red run of 2026-12-21 showed it passing.
func test_an_unknown_personality_is_reported_for_named_monsters_only() -> void:
	var data := K.demo()
	data.monsters[0]["personality"] = "brave"
	data.monsters[2]["personality"] = "lazy"
	_expect(
		_parse(data, [&"raider", &"brute"], RAIDERS, B.behavior()),
		["behavior: enemy kind 'raider': personality 'brave' is not a personality id"]
	)


func test_one_load_reports_every_mistake_in_the_order_of_the_contract() -> void:
	var data := K.plain()
	data.skills[2]["cooldown"] = 1.5
	data.monsters[1]["evasion"] = -3
	data.items = [
		{
			"id": "vest",
			"name_key": "item.vest.name",
			"description_key": "item.vest.description",
			"category": "armor",
			"weight": 10,
			"max_stack": 1,
			"permanent": false,
			"defense": 0,
			"evasion": 0,
		}
	]
	data.player["max_stamina"] = 4
	data.monsters[2]["skills"] = ["blast"]
	_expect(
		_parse(data, [&"raider", &"brute", &"scavenger", &"ghost"], RAIDERS),
		[
			"combat: skills.json: skill 'heavy_strike': cooldown 1.5 is not a whole number",
			"combat: monsters.json: monster 'brute': evasion -3 is outside 0..100",
			"combat: items.json: item 'vest': defense and evasion are both 0",
			"combat: monsters.json: monster 'scavenger': first skill 'blast' is not a basic damage skill",
			"combat: player.json: skill 'first_aid' costs 5, above max_stamina 4",
			"combat: player.json: skill 'blast' costs 6, above max_stamina 4",
			"combat: the world names unknown monster 'ghost'",
		]
	)
