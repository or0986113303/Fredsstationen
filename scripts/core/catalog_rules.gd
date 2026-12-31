class_name CatalogRules
extends RefCounted
## The rules between the fields of one catalog entry and the rules of its references
## (specs/007-data-layer/contracts/catalog-format.md, messages D14 and D18 to D29). CatalogParser
## calls entry() right after each entry's field check and the reference rules after every file is
## read. values are the valid values CatalogFields.check() returned, so a rule whose fields are
## invalid is skipped; broken holds the ids of skills with any problem, whose use adds no
## follow-up message.

const MAX_NUMBERED := 9
const SINGLE: Array[String] = ["weapon", "armor", "key_item"]
const SLOTS: Array[String] = ["melee", "ranged"]


## Messages D14, D18, D19, D22 to D24 and D27 for one entry of type.
static func entry(
	type: StringName, values: Dictionary, place: String, errors: PackedStringArray
) -> void:
	match type:
		CatalogFields.SKILL:
			_bounds(values, "damage", place, errors)
			_bounds(values, "heal", place, errors)
		CatalogFields.MONSTER:
			_twice(values, place, errors)
			_glyph(values, place, errors)
		CatalogFields.ITEM:
			_twice(values, place, errors)
			_item(values, place, errors)
		CatalogFields.PLAYER:
			_twice(values, place, errors)
			var count: int = values.get("skills", []).size()
			if count > MAX_NUMBERED:
				errors.append(
					"%s: skills has %d entries, at most %d" % [place, count, MAX_NUMBERED]
				)


## Message D20: the first skill of a monster is the one it attacks with.
static func monster(
	catalog: Catalog,
	values: Dictionary,
	place: String,
	broken: Dictionary,
	errors: PackedStringArray
) -> void:
	var ids: Array = values.get("skills", [])
	if ids.is_empty():
		return
	var skill := _usable(catalog, ids[0], broken)
	if skill != null and not skill.is_basic():
		errors.append("%s: first skill '%s' is not a basic damage skill" % [place, ids[0]])


## Message D21: a weapon grants at least one damage skill (skipped while a named skill is unknown
## or broken).
static func weapon(
	catalog: Catalog,
	values: Dictionary,
	place: String,
	broken: Dictionary,
	errors: PackedStringArray
) -> void:
	if values.get("category", "") != "weapon" or not values.has("skills"):
		return
	for id: String in values.skills:
		var skill := _usable(catalog, id, broken)
		if skill == null or skill.effect == Skill.Effect.DAMAGE:
			return
	errors.append("%s: skills has no damage skill" % place)


## Messages D25, D26, D28 and D29 for the player entry at place.
static func player(
	catalog: Catalog,
	values: Dictionary,
	place: String,
	broken: Dictionary,
	errors: PackedStringArray
) -> void:
	for slot in SLOTS:
		var skill := _usable(catalog, values.get(slot, ""), broken)
		if skill == null:
			continue
		if not skill.is_basic():
			errors.append("%s: %s '%s' is not a basic damage skill" % [place, slot, values[slot]])
		elif slot == "melee" and skill.max_range != 1:
			errors.append(
				"%s: melee '%s' has range %d, expected 1" % [place, values[slot], skill.max_range]
			)
	var numbered: Array = values.get("skills", [])
	for id: String in numbered:
		for slot in SLOTS:
			if values.get(slot, "") == id:
				errors.append(
					"%s: skills names '%s', which is already the %s skill" % [place, id, slot]
				)
	if values.has("max_stamina"):
		_costs(catalog, values, place, broken, errors)


## Message D29 for every distinct skill of the player, slots first.
static func _costs(
	catalog: Catalog,
	values: Dictionary,
	place: String,
	broken: Dictionary,
	errors: PackedStringArray
) -> void:
	var limit: int = values.max_stamina
	var ids: Array = []
	for slot in SLOTS:
		if values.has(slot):
			ids.append(values[slot])
	ids.append_array(values.get("skills", []))
	for item in catalog.items:
		if item.category == Item.Category.WEAPON:
			for skill in item.skills:
				ids.append(String(skill.id))
	var seen := {}
	for id: String in ids:
		if seen.has(id):
			continue
		seen[id] = true
		var skill := _usable(catalog, id, broken)
		if skill != null and skill.cost > limit:
			errors.append(
				"%s: skill '%s' costs %d, above max_stamina %d" % [place, id, skill.cost, limit]
			)


## The skill id names when it exists and has no problem, else null.
static func _usable(catalog: Catalog, id: String, broken: Dictionary) -> Skill:
	if id.is_empty() or broken.has(StringName(id)):
		return null
	return catalog.skill(StringName(id))


## Message D14 for the prefix's min and max fields.
static func _bounds(
	values: Dictionary, prefix: String, place: String, errors: PackedStringArray
) -> void:
	var low_field := "%s_min" % prefix
	var high_field := "%s_max" % prefix
	if not values.has(low_field) or not values.has(high_field):
		return
	if values[low_field] > values[high_field]:
		errors.append(
			(
				"%s: %s %d is above %s %d"
				% [place, low_field, values[low_field], high_field, values[high_field]]
			)
		)


## Message D18, once for each id the skills list names more than once.
static func _twice(values: Dictionary, place: String, errors: PackedStringArray) -> void:
	var count := {}
	for id: String in values.get("skills", []):
		count[id] = count.get(id, 0) + 1
		if count[id] == 2:
			errors.append("%s: skills names '%s' twice" % [place, id])


## Message D19.
static func _glyph(values: Dictionary, place: String, errors: PackedStringArray) -> void:
	if not values.has("glyph"):
		return
	var glyph: String = values.glyph
	if glyph.length() != 1:
		errors.append("%s: glyph '%s' is not one character" % [place, glyph])
	elif CombatParser.RESERVED_GLYPHS.has(glyph):
		errors.append("%s: glyph '%s' is reserved" % [place, glyph])


## Messages D22 to D24.
static func _item(values: Dictionary, place: String, errors: PackedStringArray) -> void:
	var category: String = values.get("category", "")
	if category == "armor" and values.has("defense") and values.has("evasion"):
		if values.defense == 0 and values.evasion == 0:
			errors.append("%s: defense and evasion are both 0" % place)
	if SINGLE.has(category) and values.has("max_stack") and values.max_stack != 1:
		errors.append("%s: max_stack %d must be 1 for %s" % [place, values.max_stack, category])
	if category == "key_item" and values.has("permanent") and not values.permanent:
		errors.append("%s: permanent must be true for key_item" % place)
