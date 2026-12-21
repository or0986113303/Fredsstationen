extends GdUnitTestSuite
## The effective combat data of a world (specs/007-data-layer/data-model.md "CombatSource";
## research.md R3; spec.md FR-002, FR-003, FR-021): catalog data plays with the same values as equal
## inline data, kinds follow the world's monster list, inline data and worlds without combat keep
## their rules.

const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
const B := preload("res://tests/core/behavior_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")
const K := preload("res://tests/core/catalog_fixtures.gd")

const ROWS: Array[String] = [
	"............",
	".E....@...B.",
	"............",
	"....S.......",
]
const DEMO_IDS: Array[StringName] = [&"raider", &"brute", &"scavenger"]


## The inline equivalent of the demo catalog: the Spec 006 demo kinds with the demo attacks.
static func _inline() -> CombatResource:
	var resource := C.combat()
	resource.enemy_kinds[0].initiative = &"high"
	resource.enemy_kinds[0].personality = &"cautious"
	resource.enemy_kinds[1].initiative = &"low"
	resource.enemy_kinds[1].personality = &"steadfast"
	var attacks: Array[AttackResource] = [C.attack(&"melee", 1, 60, 1, 2)]
	var scavenger := C.combatant(
		&"scavenger", "enemy.demo.scavenger.name", "S", [4, 0, 15], attacks
	)
	scavenger.initiative = &"medium"
	scavenger.personality = &"timid"
	resource.enemy_kinds.append(scavenger)
	return resource


static func _world(combat: CombatResource) -> WorldParseResult:
	var resource := F.world([F.map(&"field", Vector2i(0, 0), ROWS)])
	resource.combat = combat
	resource.vision = V.vision(8, 4)
	resource.behavior = B.behavior(3, 1, 2)
	return WorldParser.parse(resource)


static func _catalog_world(monsters: Array[StringName] = DEMO_IDS) -> WorldParseResult:
	return _world(K.combat(K.write("source", K.demo()), monsters))


func test_catalog_data_gives_the_values_of_equal_inline_data() -> void:
	var from_catalog := _catalog_world()
	var inline := _world(_inline())
	assert_array(Array(from_catalog.errors)).is_empty()
	assert_array(Array(inline.errors)).is_empty()
	var a := from_catalog.world.combat
	var b := inline.world.combat
	assert_int(a.rng_seed).is_equal(b.rng_seed)
	assert_int(a.hit_chance_min).is_equal(b.hit_chance_min)
	assert_int(a.hit_chance_max).is_equal(b.hit_chance_max)
	_assert_same_combatant(a.player, b.player, 2)
	assert_int(a.enemy_kinds.size()).is_equal(b.enemy_kinds.size())
	for kind in a.enemy_kinds.size():
		_assert_same_combatant(a.enemy_kinds[kind], b.enemy_kinds[kind], 1)
		assert_str(a.enemy_kinds[kind].glyph).is_equal(b.enemy_kinds[kind].glyph)


func test_catalog_data_gives_the_same_sight_behavior_and_map_kinds() -> void:
	var a := _catalog_world().world
	var b := _world(_inline()).world
	assert_array(a.enemy_sight).is_equal(b.enemy_sight)
	assert_array(a.behavior.initiative).is_equal(b.behavior.initiative)
	assert_array(a.behavior.flee).is_equal(b.behavior.flee)
	assert_array(a.behavior.threshold).is_equal(b.behavior.threshold)
	assert_array(a.map_kinds).is_equal(b.map_kinds)
	assert_array(a.map_kinds[0]).contains_exactly([0, 1, 2])


func test_the_kind_order_follows_the_world_monster_list() -> void:
	var rows: Array[String] = ["@.S.E", ".....", "....."]
	var resource := F.world([F.map(&"field", Vector2i(0, 0), rows)])
	resource.combat = K.combat(K.write("order", K.plain()), [&"scavenger", &"raider"])
	var result := WorldParser.parse(resource)
	assert_array(Array(result.errors)).is_empty()
	var kinds := result.world.combat.enemy_kinds
	assert_int(kinds.size()).is_equal(2)
	assert_that(kinds[0].id).is_equal(&"scavenger")
	assert_that(kinds[1].id).is_equal(&"raider")
	assert_array(result.world.map_kinds[0]).contains_exactly([0, 1])


func test_a_catalog_world_keeps_its_catalog_and_player_slots() -> void:
	var world := _catalog_world().world
	assert_object(world.catalog).is_not_null()
	assert_object(world.catalog.skill(&"blast")).is_not_null()
	var combat := world.combat
	assert_object(combat.slots[&"melee"]).is_same(world.catalog.skill(&"melee"))
	assert_object(combat.slots[&"skill_2"]).is_same(world.catalog.skill(&"first_aid"))
	assert_int(combat.numbered.size()).is_equal(3)
	assert_int(combat.max_stamina).is_equal(12)
	assert_int(combat.stamina_regain).is_equal(1)


func test_inline_data_is_used_as_it_is_with_one_slot_per_attack() -> void:
	var inline := _inline()
	var source := CombatSource.resolve(inline)
	assert_object(source.resource).is_same(inline)
	assert_object(source.catalog).is_null()
	assert_array(Array(source.errors)).is_empty()
	var world := _world(inline).world
	assert_object(world.catalog).is_null()
	var combat := world.combat
	assert_array(combat.slots.keys()).contains_exactly([&"melee", &"ranged"])
	assert_object(combat.slots[&"ranged"]).is_same(inline.player.attacks[1])
	assert_array(combat.numbered).is_empty()
	assert_int(combat.max_stamina).is_equal(0)
	assert_int(combat.stamina_regain).is_equal(0)


func test_worlds_without_combat_still_load() -> void:
	var result := WorldParser.parse(F.square())
	assert_array(Array(result.errors)).is_empty()
	assert_object(result.world.combat).is_null()
	assert_object(result.world.catalog).is_null()


func test_catalog_problems_are_combat_problems_and_refuse_the_world() -> void:
	var data := K.demo()
	data.skills[0]["accuracy"] = 101
	var resource := F.world([F.map(&"field", Vector2i(0, 0), ROWS)])
	resource.combat = K.combat(K.write("broken", data), DEMO_IDS)
	resource.vision = V.vision(8, 4)
	resource.behavior = B.behavior()
	var result := WorldParser.parse(resource)
	assert_array(Array(result.errors)).contains_exactly(
		["combat: skills.json: skill 'melee': accuracy 101 is outside 0..100"]
	)
	assert_object(result.world).is_null()


func _assert_same_combatant(a: CombatantResource, b: CombatantResource, attacks: int) -> void:
	assert_that(a.id).is_equal(b.id)
	assert_str(a.name_key).is_equal(b.name_key)
	assert_int(a.max_health).is_equal(b.max_health)
	assert_int(a.defense).is_equal(b.defense)
	assert_int(a.evasion).is_equal(b.evasion)
	assert_int(a.sight_range).is_equal(b.sight_range)
	assert_that(a.personality).is_equal(b.personality)
	assert_that(a.initiative).is_equal(b.initiative)
	for index in attacks:
		var x := a.attacks[index]
		var y := b.attacks[index]
		assert_int(x.max_range).is_equal(y.max_range)
		assert_int(x.accuracy).is_equal(y.accuracy)
		assert_int(x.damage_min).is_equal(y.damage_min)
		assert_int(x.damage_max).is_equal(y.damage_max)
