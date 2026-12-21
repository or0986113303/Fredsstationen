class_name CombatParser
extends RefCounted
## Turns a CombatResource into a Combat and reports every problem, in the order of
## specs/003-turn-based-combat/contracts/combat-format.md.

const RESERVED_GLYPHS := ["#", ".", "@"]
const MELEE := &"melee"
const RANGED := &"ranged"


## entry is the catalog player when resource is the effective data of a catalog (CombatSource);
## then only the hit chance bounds are checked here, the rest by CatalogParser and CombatSource
## (specs/007-data-layer/research.md R3).
static func parse(resource: CombatResource, entry: PlayerEntry = null) -> CombatParseResult:
	var result := CombatParseResult.new()
	var errors := result.errors
	check_bounds(resource, errors)
	if entry != null:
		if errors.is_empty():
			result.combat = Combat.new(resource, entry)
		return result
	if resource.player == null:
		errors.append("there is no player")
	if resource.enemy_kinds.is_empty():
		errors.append("there are no enemy kinds")
	if resource.player != null:
		_check_combatant(resource.player, "player", errors)
	for index in resource.enemy_kinds.size():
		var kind := _kind(resource, index)
		_check_combatant(kind, _kind_name(kind, index), errors)
	for index in resource.enemy_kinds.size():
		_check_kind(resource, index, errors)
	if resource.player != null:
		_check_player_attacks(resource.player, errors)
	if errors.is_empty():
		result.combat = Combat.new(resource)
	return result


## Messages of the hit chance bounds; also run by WorldParser while catalog data has errors.
static func check_bounds(resource: CombatResource, errors: PackedStringArray) -> void:
	if not _percent(resource.hit_chance_min):
		errors.append("hit chance minimum %d is outside 0..100" % resource.hit_chance_min)
	if not _percent(resource.hit_chance_max):
		errors.append("hit chance maximum %d is outside 0..100" % resource.hit_chance_max)
	if resource.hit_chance_min > resource.hit_chance_max:
		errors.append(
			(
				"hit chance minimum %d is above the maximum %d"
				% [resource.hit_chance_min, resource.hit_chance_max]
			)
		)


## Messages 6-16: the values of one combatant and of each of its attacks.
static func _check_combatant(
	combatant: CombatantResource, who: String, errors: PackedStringArray
) -> void:
	if combatant.max_health < 1:
		errors.append("%s: maximum health %d is below 1" % [who, combatant.max_health])
	if combatant.defense < 0:
		errors.append("%s: defense %d is negative" % [who, combatant.defense])
	if not _percent(combatant.evasion):
		errors.append("%s: evasion %d is outside 0..100" % [who, combatant.evasion])
	if combatant.name_key.is_empty():
		errors.append("%s: has no name key" % who)
	if combatant.attacks.is_empty():
		errors.append("%s: has no attacks" % who)
	var seen := {}
	for index in combatant.attacks.size():
		var attack := combatant.attacks[index]
		if attack == null:
			attack = AttackResource.new()
		if attack.id == &"":
			errors.append("%s: attack %d has no id" % [who, index])
		elif seen.has(attack.id):
			errors.append("%s: attack id '%s' is used twice" % [who, attack.id])
		seen[attack.id] = true
		_check_attack(attack, "%s: %s" % [who, _attack_name(attack, index)], errors)


## Messages 13-16.
static func _check_attack(attack: AttackResource, where: String, errors: PackedStringArray) -> void:
	if attack.max_range < 1:
		errors.append("%s: range %d is below 1" % [where, attack.max_range])
	if not _percent(attack.accuracy):
		errors.append("%s: accuracy %d is outside 0..100" % [where, attack.accuracy])
	if attack.damage_min < 0:
		errors.append("%s: minimum damage %d is negative" % [where, attack.damage_min])
	if attack.damage_min > attack.damage_max:
		errors.append(
			(
				"%s: minimum damage %d is above the maximum %d"
				% [where, attack.damage_min, attack.damage_max]
			)
		)


## Messages 17-21: the id and glyph of the enemy kind at index.
static func _check_kind(resource: CombatResource, index: int, errors: PackedStringArray) -> void:
	var kind := _kind(resource, index)
	if kind.id == &"":
		errors.append("enemy kind %d has no id" % index)
	else:
		for earlier in index:
			if _kind(resource, earlier).id == kind.id:
				errors.append(
					"enemy kind id '%s' is used by kinds %d and %d" % [kind.id, earlier, index]
				)
				break
	var who := _kind_name(kind, index)
	if kind.sight_range < 0 or kind.sight_range > MapLayoutParser.MAX_WIDTH:
		errors.append(
			(
				"%s: sight range %d is outside 0..%d (0 uses the world's enemy sight range)"
				% [who, kind.sight_range, MapLayoutParser.MAX_WIDTH]
			)
		)
	if kind.glyph.length() != 1:
		errors.append("%s: glyph '%s' is not one character" % [who, kind.glyph])
		return
	if RESERVED_GLYPHS.has(kind.glyph):
		errors.append("%s: glyph '%s' is reserved" % [who, kind.glyph])
		return
	for earlier in index:
		var other := _kind(resource, earlier)
		if other.glyph == kind.glyph:
			errors.append("%s: glyph '%s' is also used by '%s'" % [who, kind.glyph, other.id])
			return


## Messages 22-24.
static func _check_player_attacks(player: CombatantResource, errors: PackedStringArray) -> void:
	var melee := Combat.attack_of(player, MELEE)
	if melee == null:
		errors.append("player: has no attack 'melee'")
	elif melee.max_range != 1:
		errors.append("player: attack 'melee' has range %d, expected 1" % melee.max_range)
	if Combat.attack_of(player, RANGED) == null:
		errors.append("player: has no attack 'ranged'")


## The kind at index; an empty slot of the array counts as a kind with default values.
static func _kind(resource: CombatResource, index: int) -> CombatantResource:
	var kind := resource.enemy_kinds[index]
	return kind if kind != null else CombatantResource.new()


static func _kind_name(kind: CombatantResource, index: int) -> String:
	if kind.id == &"":
		return "enemy kind %d" % index
	return "enemy kind '%s'" % kind.id


static func _attack_name(attack: AttackResource, index: int) -> String:
	if attack.id == &"":
		return "attack %d" % index
	return "attack '%s'" % attack.id


static func _percent(value: int) -> bool:
	return value >= 0 and value <= 100
