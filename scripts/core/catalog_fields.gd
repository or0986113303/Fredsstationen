class_name CatalogFields
extends RefCounted
## The field tables of the four catalog entry types and the check of one entry against its table
## (specs/007-data-layer/contracts/catalog-format.md, messages D7 to D13, D15 and D17;
## research.md R4). Rules between fields and references are CatalogParser's.

enum Kind { ID, NUMBER, TEXT, LIST, FLAG, CHOICE }

const SKILL := &"skill"
const MONSTER := &"monster"
const ITEM := &"item"
const PLAYER := &"player"
## The upper limit of open-ended numbers: a format limit that keeps sums and percent products
## inside whole numbers (research.md R4).
const LIMIT := 1000000
## Numbers this far from zero are printed as floats in messages.
const PRINT_LIMIT := 1.0e15
const EFFECTS: Array[String] = ["damage", "heal"]
const CATEGORIES: Array[String] = ["weapon", "armor", "consumable", "material", "key_item"]
const INITIATIVES: Array[String] = ["high", "medium", "low"]

static var _tables: Dictionary = {}


## The rows of type's table in check order: {name, kind, required, low, high, applies, choices}.
## applies lists the effects or categories a field belongs to (empty: all).
static func table(type: StringName) -> Array:
	if _tables.is_empty():
		_build()
	return _tables[type]


## The field that selects the variant of type (effect, category), or "" when it has none.
static func variant_field(type: StringName) -> String:
	match type:
		SKILL:
			return "effect"
		ITEM:
			return "category"
	return ""


## Checks entry (a JSON object) against type's table and appends every problem, prefixed with
## place, to errors: at most one per field, in table order, then unknown fields in entry order. The
## id is left to the caller. Returns the valid values by field name: numbers as int, text as
## String, lists as Array of String, flags as bool.
static func check(
	type: StringName, entry: Dictionary, place: String, errors: PackedStringArray
) -> Dictionary:
	var values := {}
	var rows := table(type)
	var variant := _variant(type, entry)
	var known := {}
	for row: Dictionary in rows:
		var field: String = row.name
		known[field] = true
		if row.kind == Kind.ID:
			continue
		var applies: Array = row.applies
		var dependent := not applies.is_empty()
		if dependent and variant != "" and not applies.has(variant):
			if entry.has(field):
				errors.append("%s: %s does not apply to %s" % [place, field, variant])
			continue
		if not entry.has(field):
			if row.required and (not dependent or variant != ""):
				errors.append("%s: %s is missing" % [place, field])
			continue
		var problem := _problem(row, entry[field])
		if problem.is_empty():
			values[field] = _typed(row, entry[field])
		else:
			errors.append("%s: %s %s" % [place, field, problem])
	for field: Variant in entry:
		if not known.has(field):
			errors.append("%s: %s is not a known field" % [place, field])
	return values


## A number as the messages print it: whole numbers without a fraction.
static func number_text(value: float) -> String:
	if value == floorf(value) and absf(value) < PRINT_LIMIT:
		return str(int(value))
	return str(value)


## The valid variant of entry, or "" when type has none or it is missing or not a valid choice.
static func _variant(type: StringName, entry: Dictionary) -> String:
	var field := variant_field(type)
	if field.is_empty():
		return ""
	var value: Variant = entry.get(field)
	var choices := EFFECTS if type == SKILL else CATEGORIES
	return value if value is String and choices.has(value) else ""


## The text after the field name for an invalid value, or "" when it is valid.
static func _problem(row: Dictionary, value: Variant) -> String:
	match row.kind:
		Kind.NUMBER:
			if not (value is float or value is int):
				return "is not a number"
			var number := float(value)
			if number != floorf(number):
				return "%s is not a whole number" % number_text(number)
			if number < row.low or number > row.high:
				return "%s is outside %d..%d" % [number_text(number), row.low, row.high]
		Kind.TEXT:
			if not value is String:
				return "is not text"
			if value.is_empty():
				return "is empty"
		Kind.CHOICE:
			if not value is String:
				return "is not text"
			if not row.choices.has(value):
				return "'%s' is not one of %s" % [value, ", ".join(row.choices)]
		Kind.FLAG:
			if not value is bool:
				return "is not true or false"
		Kind.LIST:
			if not value is Array:
				return "is not a list"
			for item: Variant in value:
				if not item is String or item.is_empty():
					return "is not a list of text"
			if value.size() < row.low:
				return "is empty"
	return ""


static func _typed(row: Dictionary, value: Variant) -> Variant:
	match row.kind:
		Kind.NUMBER:
			return int(value)
		Kind.LIST:
			var ids: Array[String] = []
			for item: String in value:
				ids.append(item)
			return ids
	return value


static func _build() -> void:
	var names := [_id(), _text("name_key"), _text("description_key")]
	var damage: Array[String] = ["damage"]
	var heal: Array[String] = ["heal"]
	_tables[SKILL] = (
		names
		+ [
			_choice("effect", EFFECTS),
			_number("cost"),
			_number("cooldown"),
			_number("range", 1, LIMIT, damage),
			_number("accuracy", 0, 100, damage),
			_number("damage_min", 0, LIMIT, damage),
			_number("damage_max", 0, LIMIT, damage),
			_number("radius", 0, LIMIT, damage),
			_number("heal_min", 1, LIMIT, heal),
			_number("heal_max", 1, LIMIT, heal),
		]
	)
	var optional_sight := _number("sight_range", 0, MapLayoutParser.MAX_WIDTH)
	optional_sight.required = false
	var personality := _text("personality")
	personality.required = false
	var initiative := _choice("initiative", INITIATIVES)
	initiative.required = false
	_tables[MONSTER] = (
		names
		+ [
			_text("glyph"),
			_number("max_health", 1),
			_number("defense"),
			_number("evasion", 0, 100),
			_list("skills", 1),
			optional_sight,
			personality,
			initiative,
		]
	)
	var weapon: Array[String] = ["weapon"]
	var armor: Array[String] = ["armor"]
	var consumable: Array[String] = ["consumable"]
	var granted := _list("skills", 1)
	granted.applies = weapon
	var performed := _text("skill")
	performed.applies = consumable
	_tables[ITEM] = (
		names
		+ [
			_choice("category", CATEGORIES),
			_number("weight"),
			_number("max_stack", 1),
			_row("permanent", Kind.FLAG),
			granted,
			_number("defense", 0, LIMIT, armor),
			_number("evasion", 0, 100, armor),
			performed,
		]
	)
	_tables[PLAYER] = [
		_text("name_key"),
		_number("max_health", 1),
		_number("defense"),
		_number("evasion", 0, 100),
		_number("max_stamina"),
		_number("stamina_regain"),
		_number("carry_limit", 1),
		_text("melee"),
		_text("ranged"),
		_list("skills", 0),
	]


static func _row(field: String, kind: Kind) -> Dictionary:
	return {
		"name": field,
		"kind": kind,
		"required": true,
		"low": 0,
		"high": LIMIT,
		"applies": [],
		"choices": [],
	}


static func _id() -> Dictionary:
	return _row("id", Kind.ID)


static func _text(field: String) -> Dictionary:
	return _row(field, Kind.TEXT)


static func _number(
	field: String, low: int = 0, high: int = LIMIT, applies: Array[String] = []
) -> Dictionary:
	var row := _row(field, Kind.NUMBER)
	row.low = low
	row.high = high
	row.applies = applies
	return row


static func _list(field: String, shortest: int) -> Dictionary:
	var row := _row(field, Kind.LIST)
	row.low = shortest
	return row


static func _choice(field: String, choices: Array[String]) -> Dictionary:
	var row := _row(field, Kind.CHOICE)
	row.choices = choices
	return row
