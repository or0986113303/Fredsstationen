extends RefCounted
## Builders of combat data for the combat tests (not a test suite). Default values are those of
## specs/003-turn-based-combat/research.md R11.

const F := preload("res://tests/core/world_fixtures.gd")


static func attack(
	id: StringName, max_range: int, accuracy: int, damage_min: int, damage_max: int
) -> AttackResource:
	var resource := AttackResource.new()
	resource.id = id
	resource.max_range = max_range
	resource.accuracy = accuracy
	resource.damage_min = damage_min
	resource.damage_max = damage_max
	return resource


static func combatant(
	id: StringName,
	name_key: String,
	glyph: String,
	health: Array[int],
	attacks: Array[AttackResource],
) -> CombatantResource:
	var resource := CombatantResource.new()
	resource.id = id
	resource.name_key = name_key
	resource.glyph = glyph
	resource.max_health = health[0]
	resource.defense = health[1]
	resource.evasion = health[2]
	resource.attacks = attacks
	return resource


## Health 20, defense 1, evasion 15; melee 80 (2-4), ranged range 6, 70 (1-3).
static func player() -> CombatantResource:
	var attacks: Array[AttackResource] = [
		attack(&"melee", 1, 80, 2, 4), attack(&"ranged", 6, 70, 1, 3)
	]
	return combatant(&"player", "combat.name.player", "", [20, 1, 15], attacks)


## Glyph E, health 6, defense 0, evasion 10; melee 70 (1-3).
static func raider() -> CombatantResource:
	var attacks: Array[AttackResource] = [attack(&"melee", 1, 70, 1, 3)]
	return combatant(&"raider", "enemy.demo.raider.name", "E", [6, 0, 10], attacks)


## Glyph B, health 12, defense 1, evasion 0; melee 60 (2-4).
static func brute() -> CombatantResource:
	var attacks: Array[AttackResource] = [attack(&"melee", 1, 60, 2, 4)]
	return combatant(&"brute", "enemy.demo.brute.name", "B", [12, 1, 0], attacks)


## Seed 20261213, hit chance 5..95, the player, raider and brute.
static func combat() -> CombatResource:
	var resource := CombatResource.new()
	resource.rng_seed = 20261213
	resource.hit_chance_min = 5
	resource.hit_chance_max = 95
	resource.player = player()
	resource.enemy_kinds.append(raider())
	resource.enemy_kinds.append(brute())
	return resource


## combat() with both hit chance bounds set to chance (100: every attack hits, 0: every attack
## misses) and fixed damage rolls: player_damage for the player's attacks, enemy_damage for every
## kind's attacks.
static func fixed(chance: int, player_damage: int, enemy_damage: int) -> CombatResource:
	var resource := combat()
	resource.hit_chance_min = chance
	resource.hit_chance_max = chance
	for attack in resource.player.attacks:
		attack.damage_min = player_damage
		attack.damage_max = player_damage
	for kind in resource.enemy_kinds:
		for attack in kind.attacks:
			attack.damage_min = enemy_damage
			attack.damage_max = enemy_damage
	return resource


## A WorldEngine on the maps (world_fixtures.map entries) with the combat data; null combat gives
## a world without combat.
static func engine(maps: Array, resource: CombatResource) -> WorldEngine:
	var world_resource := F.world(maps)
	world_resource.combat = resource
	var result := WorldParser.parse(world_resource)
	assert(result.errors.is_empty(), "test world: %s" % [result.errors])
	return WorldEngine.new(result.world)
