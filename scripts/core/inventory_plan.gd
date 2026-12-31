class_name InventoryPlan
extends RefCounted
## A successful action supplies a complete inventory. Gear previews also expose stats and skills.

var reason := ""
var after: CombatantResource
var candidate: InventoryState
var skills: Array[Skill] = []


static func slot_for(item: Item) -> StringName:
	if item != null:
		if item.category == Item.Category.WEAPON:
			return &"weapon"
		if item.category == Item.Category.ARMOR:
			return &"armor"
	return &""


func prepare(bag: InventoryState, slot: StringName, id: StringName) -> void:
	if slot not in [&"weapon", &"armor"]:
		reason = "wrong_slot"
		return
	var old := bag.worn(slot)
	if id == old:
		reason = "empty_slot" if id == &"" else "already_equipped"
		return
	if id != &"" and slot_for(bag.catalog.item(id)) != slot:
		reason = "wrong_slot"
		return
	var index := bag.pack.find_custom(func(stack: Dictionary) -> bool: return stack.item == id)
	if id != &"" and index < 0:
		reason = "insufficient_stock"
		return
	skills = bag.numbered(id if slot == &"weapon" else bag.weapon_id)
	if skills.size() > CatalogRules.MAX_NUMBERED:
		reason = "skill_limit"
		return
	candidate = bag.copy()
	if id != &"":
		candidate.pack.remove_at(index)
	if old != &"":
		candidate.add_items(candidate.pack, bag.catalog.item(old), 1)
	if slot == &"weapon":
		candidate.weapon_id = id
	else:
		candidate.armor_id = id
	after = candidate.effective_player()
