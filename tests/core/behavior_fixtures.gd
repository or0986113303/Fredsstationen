extends RefCounted
## Builders for the enemy behavior tests (not a test suite). Spec: specs/006-enemy-ai/data-model.md.

const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")

const NO_CELL := Vector2i(-1, -1)


static func personality(
	id: StringName, flee: StringName, threshold: int = 0
) -> PersonalityResource:
	var resource := PersonalityResource.new()
	resource.id = id
	resource.flee = flee
	resource.wounded_threshold = threshold
	return resource


## steadfast (never), cautious (wounded, 40) and timid (on_sight).
static func personalities() -> Array[PersonalityResource]:
	var list: Array[PersonalityResource] = [
		personality(&"steadfast", &"never"),
		personality(&"cautious", &"wounded", 40),
		personality(&"timid", &"on_sight"),
	]
	return list


## Behavior data with the three personalities of personalities().
static func behavior(
	radius: int = 0,
	pause_min: int = 0,
	pause_max: int = 0,
	rng_seed: int = 7,
	default_personality: StringName = &"steadfast",
	default_initiative: StringName = &"high",
) -> BehaviorResource:
	var resource := BehaviorResource.new()
	resource.rng_seed = rng_seed
	resource.wander_radius = radius
	resource.pause_min = pause_min
	resource.pause_max = pause_max
	resource.default_personality = default_personality
	resource.default_initiative = default_initiative
	resource.personalities = personalities()
	return resource


## combat_fixtures.fixed(chance, player_damage, enemy_damage) with initiative and personality set on
## the raider (kind 0, glyph E) and the brute (kind 1, glyph B); empty values keep the defaults.
static func combat(
	raider: Array[StringName] = [&"", &""],
	brute: Array[StringName] = [&"", &""],
	chance: int = 100,
	player_damage: int = 1,
	enemy_damage: int = 1,
) -> CombatResource:
	var resource := C.fixed(chance, player_damage, enemy_damage)
	resource.enemy_kinds[0].initiative = raider[0]
	resource.enemy_kinds[0].personality = raider[1]
	resource.enemy_kinds[1].initiative = brute[0]
	resource.enemy_kinds[1].personality = brute[1]
	return resource


## combat() plus a third kind, the scavenger (glyph S, health 4, melee 60 (1-2)), with the demo
## initiatives and personalities: raider high cautious, brute low steadfast, scavenger medium timid.
static func demo_kinds(chance: int = 70, player_damage: int = 1) -> CombatResource:
	var resource := combat([&"high", &"cautious"], [&"low", &"steadfast"], chance, player_damage)
	var attacks: Array[AttackResource] = [C.attack(&"melee", 1, 60, 1, 2)]
	var scavenger := C.combatant(
		&"scavenger", "enemy.demo.scavenger.name", "S", [4, 0, 15], attacks
	)
	scavenger.initiative = &"medium"
	scavenger.personality = &"timid"
	resource.enemy_kinds.append(scavenger)
	return resource


## A world resource on maps with vision, the behavior data and the optional combat data.
static func world(
	maps: Array,
	behavior_resource: BehaviorResource,
	combat_resource: CombatResource = null,
	vision_resource: VisionResource = null,
	distance: int = 6,
) -> WorldResource:
	var resource := V.world(maps, vision_resource, combat_resource, distance)
	resource.behavior = behavior_resource
	return resource


static func engine(
	maps: Array,
	behavior_resource: BehaviorResource,
	combat_resource: CombatResource = null,
	vision_resource: VisionResource = null,
	distance: int = 6,
) -> WorldEngine:
	var resource := world(maps, behavior_resource, combat_resource, vision_resource, distance)
	var result := WorldParser.parse(resource)
	assert(result.errors.is_empty(), "test world: %s" % [result.errors])
	return WorldEngine.new(result.world)


## A one-map engine on rows with vision and behavior (and optional combat).
static func single(
	rows: Array[String],
	behavior_resource: BehaviorResource,
	combat_resource: CombatResource = null,
	vision_resource: VisionResource = null,
) -> WorldEngine:
	var maps := [F.map(&"a", Vector2i(0, 0), rows)]
	return engine(maps, behavior_resource, combat_resource, vision_resource)


## The parse errors of a world resource.
static func errors(resource: WorldResource) -> PackedStringArray:
	return WorldParser.parse(resource).errors


## Moves the player of engine to cell (current map) and recomputes nothing else.
static func place(engine_under_test: WorldEngine, cell: Vector2i) -> void:
	engine_under_test.state.player = cell


## Sets the health of enemy index of the current map.
static func set_health(engine_under_test: WorldEngine, index: int, health: int) -> void:
	var state := engine_under_test.state
	state.maps[state.current_map].health[index] = health
