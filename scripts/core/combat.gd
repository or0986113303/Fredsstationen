class_name Combat
extends RefCounted
## Validated combat data plus the rules that use it. Read-only after CombatParser created it.
## Formulas: specs/003-turn-based-combat/data-model.md "Combat" and research.md R3, R4.

var rng_seed: int
var hit_chance_min: int
var hit_chance_max: int
var player: CombatantResource
## Index = enemy kind; the first is the default kind.
var enemy_kinds: Array[CombatantResource] = []
## Spec 007 (specs/007-data-layer/data-model.md "World data"): the player's attacks by slot (melee,
## ranged, skill_1 ...; research.md R5), the skills of keys 1 to 9, and the stamina values. Inline
## data: one slot per attack id, no numbered skills, stamina 0 and 0.
var slots: Dictionary = {}
var numbered: Array[Skill] = []
var max_stamina: int = 0
var stamina_regain: int = 0


## entry is the catalog player of catalog data, null for inline data.
func _init(resource: CombatResource, entry: PlayerEntry = null) -> void:
	rng_seed = resource.rng_seed
	hit_chance_min = resource.hit_chance_min
	hit_chance_max = resource.hit_chance_max
	player = resource.player
	enemy_kinds = resource.enemy_kinds
	if entry != null:
		slots = entry.slots
		numbered = entry.numbered
		max_stamina = entry.max_stamina
		stamina_regain = entry.stamina_regain
		return
	for attack in player.attacks:
		slots[attack.id] = attack


## The player's attack in slot, or null when the slot is empty.
func attack_in(slot: StringName) -> AttackResource:
	return slots.get(slot)


## The index of the enemy kind with that glyph, or -1 when none.
func kind_of_glyph(glyph: String) -> int:
	for index in enemy_kinds.size():
		if enemy_kinds[index].glyph == glyph:
			return index
	return -1


## Every kind's glyph in kind order, for MapLayoutParser.parse.
func glyphs() -> String:
	var text := ""
	for kind in enemy_kinds:
		text += kind.glyph
	return text


## The combatant's attack with that id, or null.
static func attack_of(combatant: CombatantResource, id: StringName) -> AttackResource:
	for attack in combatant.attacks:
		if attack.id == id:
			return attack
	return null


## Accuracy minus the target's evasion, kept within the combat's bounds.
func hit_chance(attack: AttackResource, target: CombatantResource) -> int:
	return clampi(attack.accuracy - target.evasion, hit_chance_min, hit_chance_max)


## One hit roll; on a hit one damage roll reduced by the target's defense, at least 1.
## Returns {hit: bool, damage: int}; a miss takes no damage roll.
func resolve(
	attack: AttackResource, target: CombatantResource, rng: RandomNumberGenerator
) -> Dictionary:
	var hit := rng.randi_range(1, 100) <= hit_chance(attack, target)
	if not hit:
		return {"hit": false, "damage": 0}
	var roll := rng.randi_range(attack.damage_min, attack.damage_max)
	return {"hit": true, "damage": maxi(1, roll - target.defense)}


## True when the Manhattan distance between the cells is between 1 and attack_range.
static func in_range(from: Vector2i, to: Vector2i, attack_range: int) -> bool:
	var distance := absi(to.x - from.x) + absi(to.y - from.y)
	return distance >= 1 and distance <= attack_range


## True when no cell of the Bresenham line between the cells is a wall, endpoints excluded.
static func line_clear(layout: MapLayout, from: Vector2i, to: Vector2i) -> bool:
	var dx := absi(to.x - from.x)
	var dy := -absi(to.y - from.y)
	var step := Vector2i(signi(to.x - from.x), signi(to.y - from.y))
	var error := dx + dy
	var cell := from
	while true:
		var doubled := 2 * error
		if doubled >= dy:
			error += dy
			cell.x += step.x
		if doubled <= dx:
			error += dx
			cell.y += step.y
		if cell == to:
			return true
		if layout.is_wall(cell):
			return false
	return true
