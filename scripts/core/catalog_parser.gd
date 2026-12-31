class_name CatalogParser
extends RefCounted
## Reads a catalog folder into a Catalog and reports every problem
## (specs/007-data-layer/contracts/catalog-format.md; research.md R2, R4): files first, then the
## entries in file order, then the references. Every entry with an id is kept with its valid
## values, so a broken entry causes no follow-up message for the entries that name it.

const SKILLS := "skills.json"
const MONSTERS := "monsters.json"
const ITEMS := "items.json"
const PLAYER := "player.json"
const PLAYER_ID := &"player"
const MELEE := &"melee"
const RANGED := &"ranged"


static func parse(folder: String) -> CatalogParseResult:
	var result := CatalogParseResult.new()
	var errors := result.errors
	var skill_data: Variant = _read(folder, SKILLS, true, result)
	var monster_data: Variant = _read(folder, MONSTERS, true, result)
	var item_data: Variant = _read(folder, ITEMS, true, result)
	var player_data: Variant = _read(folder, PLAYER, false, result)
	var catalog := result.catalog
	var broken := {}
	var skill_rows := _entries(skill_data, SKILLS, "skill", CatalogFields.SKILL, errors)
	for row: Dictionary in skill_rows:
		if row.kept:
			catalog.skills.append(_skill(row.id, row.values))
			if row.broken:
				broken[row.id] = true
	var monster_rows := _entries(monster_data, MONSTERS, "monster", CatalogFields.MONSTER, errors)
	var monsters: Array[Monster] = []
	for row: Dictionary in monster_rows:
		monsters.append(_monster(row.id, row.values))
		if row.kept:
			catalog.monsters.append(monsters.back())
	var item_rows := _entries(item_data, ITEMS, "item", CatalogFields.ITEM, errors)
	var items: Array[Item] = []
	for row: Dictionary in item_rows:
		items.append(_item(row.id, row.values))
		if row.kept:
			catalog.items.append(items.back())
	var player_values := {}
	if player_data is Dictionary:
		player_values = CatalogFields.check(CatalogFields.PLAYER, player_data, PLAYER, errors)
		CatalogRules.entry(CatalogFields.PLAYER, player_values, PLAYER, errors)
	# Without a readable skill file every skill reference is unknown: those follow-ups are left out.
	var refs := errors if skill_data is Array else PackedStringArray()
	for index in monster_rows.size():
		var row: Dictionary = monster_rows[index]
		var monster := monsters[index]
		for skill in _skills(catalog, row.values, "skills", row.place, refs):
			monster.attacks.append(skill)
		CatalogRules.monster(catalog, row.values, row.place, broken, refs)
	for index in item_rows.size():
		var row: Dictionary = item_rows[index]
		var item := items[index]
		for skill in _skills(catalog, row.values, "skills", row.place, refs):
			item.skills.append(skill)
		item.skill = _named(catalog, row.values, "skill", row.place, refs)
		CatalogRules.weapon(catalog, row.values, row.place, broken, refs)
	if player_data is Dictionary:
		catalog.player = _player(catalog, player_values, refs)
		CatalogRules.player(catalog, player_values, PLAYER, broken, refs)
	return result


## The JSON value of folder/file, or null after reporting D1, D2 or D3 and listing the file as
## unusable.
static func _read(
	folder: String, file: String, is_list: bool, result: CatalogParseResult
) -> Variant:
	var problem := ""
	var data: Variant = null
	var path := "%s/%s" % [folder, file]
	var handle: FileAccess = null
	if FileAccess.file_exists(path):
		handle = FileAccess.open(path, FileAccess.READ)
	var json := JSON.new()
	if handle == null:
		problem = "cannot be read"
	elif json.parse(handle.get_as_text()) != OK:
		# get_error_line() counts from 0; messages count lines from 1.
		problem = "line %d: %s" % [json.get_error_line() + 1, json.get_error_message()]
	else:
		data = json.data
		if is_list and not data is Array:
			problem = "is not a list"
		elif not is_list and not data is Dictionary:
			problem = "is not an object"
	if problem.is_empty():
		return data
	result.errors.append("%s: %s" % [file, problem])
	result.unusable.append(file)
	return null


## The object entries of one list file, as {id, values, place, broken, kept}, after checking every
## entry (D4 to D6, the field table and the entry rules). broken: the entry has any problem; kept:
## it has an id no earlier entry has. Entries that are not kept stay out of the catalog, but their
## references are still checked.
static func _entries(
	data: Variant, file: String, noun: String, type: StringName, errors: PackedStringArray
) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if not data is Array:
		return rows
	var first := {}
	for index in data.size():
		var entry: Variant = data[index]
		var place := "%s: %s %d" % [file, noun, index]
		if not entry is Dictionary:
			errors.append("%s: is not an object" % place)
			continue
		var before := errors.size()
		var id: Variant = entry.get("id")
		var has_id: bool = id is String and not id.is_empty()
		var kept := has_id
		if not has_id:
			errors.append("%s: has no id" % place)
		else:
			place = "%s: %s '%s'" % [file, noun, id]
			kept = not first.has(id)
			if not kept:
				errors.append("%s: id is also used by %s %d" % [place, noun, first[id]])
			else:
				first[id] = index
		var values := CatalogFields.check(type, entry, place, errors)
		CatalogRules.entry(type, values, place, errors)
		var row := {"id": StringName(id) if has_id else &"", "values": values, "place": place}
		row["broken"] = errors.size() > before
		row["kept"] = kept
		rows.append(row)
	return rows


static func _skill(id: StringName, values: Dictionary) -> Skill:
	var skill := Skill.new()
	skill.id = id
	skill.name_key = values.get("name_key", "")
	skill.description_key = values.get("description_key", "")
	skill.effect = Skill.Effect.HEAL if values.get("effect") == "heal" else Skill.Effect.DAMAGE
	skill.cost = values.get("cost", 0)
	skill.cooldown = values.get("cooldown", 0)
	skill.max_range = values.get("range", skill.max_range)
	skill.accuracy = values.get("accuracy", skill.accuracy)
	skill.damage_min = values.get("damage_min", skill.damage_min)
	skill.damage_max = values.get("damage_max", skill.damage_max)
	skill.radius = values.get("radius", 0)
	skill.heal_min = values.get("heal_min", 0)
	skill.heal_max = values.get("heal_max", 0)
	return skill


## A monster without its attacks; parse() adds the named skills.
static func _monster(id: StringName, values: Dictionary) -> Monster:
	var monster := Monster.new()
	monster.id = id
	monster.name_key = values.get("name_key", "")
	monster.description_key = values.get("description_key", "")
	monster.glyph = values.get("glyph", "")
	monster.max_health = values.get("max_health", monster.max_health)
	monster.defense = values.get("defense", 0)
	monster.evasion = values.get("evasion", 0)
	monster.sight_range = values.get("sight_range", 0)
	monster.personality = StringName(values.get("personality", ""))
	monster.initiative = StringName(values.get("initiative", ""))
	return monster


## An item without its skills; parse() adds the skills it names.
static func _item(id: StringName, values: Dictionary) -> Item:
	var item := Item.new()
	item.id = id
	item.name_key = values.get("name_key", "")
	item.description_key = values.get("description_key", "")
	var category := CatalogFields.CATEGORIES.find(values.get("category", ""))
	item.category = (category if category >= 0 else Item.Category.MATERIAL) as Item.Category
	item.weight = values.get("weight", 0)
	item.max_stack = values.get("max_stack", 1)
	item.permanent = values.get("permanent", false)
	item.defense = values.get("defense", 0)
	item.evasion = values.get("evasion", 0)
	return item


## The player's combatant, slots and numbered skills, with the named skills that exist (D16).
static func _player(catalog: Catalog, values: Dictionary, errors: PackedStringArray) -> PlayerEntry:
	var entry := PlayerEntry.new()
	entry.max_stamina = values.get("max_stamina", 0)
	entry.stamina_regain = values.get("stamina_regain", 0)
	entry.carry_limit = values.get("carry_limit", 0)
	var combatant := CombatantResource.new()
	combatant.id = PLAYER_ID
	combatant.name_key = values.get("name_key", "")
	combatant.max_health = values.get("max_health", combatant.max_health)
	combatant.defense = values.get("defense", 0)
	combatant.evasion = values.get("evasion", 0)
	entry.combatant = combatant
	for slot: StringName in [MELEE, RANGED]:
		var skill := _named(catalog, values, String(slot), PLAYER, errors)
		if skill != null:
			entry.slots[slot] = skill
			combatant.attacks.append(skill)
	for skill in _skills(catalog, values, "skills", PLAYER, errors):
		entry.numbered.append(skill)
		entry.slots[StringName("skill_%d" % entry.numbered.size())] = skill
		combatant.attacks.append(skill)
	return entry


## The skills named by the list field of values that exist, in order; D16 for the others.
static func _skills(
	catalog: Catalog, values: Dictionary, field: String, place: String, errors: PackedStringArray
) -> Array[Skill]:
	var found: Array[Skill] = []
	for id: String in values.get(field, []):
		var skill := catalog.skill(StringName(id))
		if skill == null:
			errors.append(_unknown(catalog, place, field, id))
		else:
			found.append(skill)
	return found


## The skill named by the text field of values, or null (D16 when it is set but unknown).
static func _named(
	catalog: Catalog, values: Dictionary, field: String, place: String, errors: PackedStringArray
) -> Skill:
	if not values.has(field):
		return null
	var skill := catalog.skill(StringName(values[field]))
	if skill == null:
		errors.append(_unknown(catalog, place, field, values[field]))
	return skill


## Message D16 for a reference to id that is not a skill, in its item form when an item has it.
static func _unknown(catalog: Catalog, place: String, field: String, id: String) -> String:
	if catalog.item(StringName(id)) != null:
		return "%s: %s names '%s', which is an item, not a skill" % [place, field, id]
	return "%s: %s names unknown skill '%s'" % [place, field, id]
