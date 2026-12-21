class_name CatalogView
extends RefCounted
## The rows the catalog screen shows for one entry (specs/007-data-layer/contracts/
## view-and-input.md "CatalogView.rows"; research.md R10): exactly the fields that apply to the
## entry's effect or category, in table order. A row is {label_key, value} for a number or the
## glyph, {label_key, value_keys} for translated values and the names of referenced entries.

const FIELD := "catalog.field.%s"
const VALUE := "catalog.value.%s"
const WORLD_DEFAULT := "catalog.value.world_default"
const PERSONALITY := "personality.demo.%s"
const EFFECTS := {Skill.Effect.DAMAGE: "damage", Skill.Effect.HEAL: "heal"}


## The rows of a Skill, Monster or Item; empty for anything else.
static func rows(entry: Variant) -> Array[Dictionary]:
	if entry is Skill:
		return _skill(entry)
	if entry is Monster:
		return _monster(entry)
	if entry is Item:
		return _item(entry)
	return []


static func _skill(skill: Skill) -> Array[Dictionary]:
	var found: Array[Dictionary] = [
		_keys("effect", [VALUE % EFFECTS[skill.effect]]),
		_number("cost", skill.cost),
		_number("cooldown", skill.cooldown),
	]
	if skill.effect == Skill.Effect.HEAL:
		found.append(_number("heal_min", skill.heal_min))
		found.append(_number("heal_max", skill.heal_max))
		return found
	found.append(_number("range", skill.max_range))
	found.append(_number("accuracy", skill.accuracy))
	found.append(_number("damage_min", skill.damage_min))
	found.append(_number("damage_max", skill.damage_max))
	found.append(_number("radius", skill.radius))
	return found


static func _monster(monster: Monster) -> Array[Dictionary]:
	var sight := _number("sight_range", monster.sight_range)
	if monster.sight_range == 0:
		sight = _keys("sight_range", [WORLD_DEFAULT])
	var personality := WORLD_DEFAULT
	if monster.personality != &"":
		personality = PERSONALITY % monster.personality
	var initiative := WORLD_DEFAULT
	if monster.initiative != &"":
		initiative = VALUE % monster.initiative
	return [
		_number("glyph", monster.glyph),
		_number("max_health", monster.max_health),
		_number("defense", monster.defense),
		_number("evasion", monster.evasion),
		_keys("skills", _names(monster.attacks)),
		sight,
		_keys("personality", [personality]),
		_keys("initiative", [initiative]),
	]


static func _item(item: Item) -> Array[Dictionary]:
	var category: String = CatalogFields.CATEGORIES[item.category]
	var found: Array[Dictionary] = [
		_keys("category", [VALUE % category]),
		_number("weight", item.weight),
		_number("max_stack", item.max_stack),
		_keys("permanent", [VALUE % ("yes" if item.permanent else "no")]),
	]
	match item.category:
		Item.Category.WEAPON:
			found.append(_keys("skills", _names(item.skills)))
		Item.Category.ARMOR:
			found.append(_number("defense_bonus", item.defense))
			found.append(_number("evasion_bonus", item.evasion))
		Item.Category.CONSUMABLE:
			var names: Array[String] = []
			if item.skill != null:
				names.append(item.skill.name_key)
			found.append(_keys("skill", names))
	return found


static func _names(skills: Array) -> Array[String]:
	var names: Array[String] = []
	for skill: AttackResource in skills:
		names.append(skill.name_key)
	return names


static func _number(field: String, value: Variant) -> Dictionary:
	return {"label_key": FIELD % field, "value": value}


static func _keys(field: String, keys: Array) -> Dictionary:
	return {"label_key": FIELD % field, "value_keys": keys}
