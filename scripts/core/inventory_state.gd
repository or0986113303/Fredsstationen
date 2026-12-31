class_name InventoryState
extends RefCounted
## Ordered stacks. Each map cell has an independent pile, keyed by (x, y, map).

var catalog: Catalog
var pack: Array = []
var ground: Dictionary = {}
var next_serial := 1
var weapon_id := &""
var armor_id := &""


func _init(definitions: Catalog) -> void:
	catalog = definitions


func copy() -> InventoryState:
	var result := InventoryState.new(catalog)
	result.pack = pack.duplicate(true)
	result.ground = ground.duplicate(true)
	result.next_serial = next_serial
	result.weapon_id = weapon_id
	result.armor_id = armor_id
	return result


func equals(other: InventoryState) -> bool:
	return (
		other != null
		and weapon_id == other.weapon_id
		and armor_id == other.armor_id
		and pack == other.pack
		and ground == other.ground
		and next_serial == other.next_serial
	)


func worn(slot: StringName) -> StringName:
	return weapon_id if slot == &"weapon" else armor_id


func effective_player() -> CombatantResource:
	var base := catalog.player.combatant
	var armor := catalog.item(armor_id)
	if armor == null:
		return base
	var player := base.duplicate() as CombatantResource
	player.defense += armor.defense
	player.evasion += armor.evasion
	return player


func numbered(weapon: StringName) -> Array[Skill]:
	var learned := catalog.player.numbered
	var item := catalog.item(weapon)
	if item == null:
		return learned
	var result := learned.duplicate()
	for skill in item.skills:
		if (
			skill not in result
			and skill not in [catalog.player.slots[&"melee"], catalog.player.slots[&"ranged"]]
		):
			result.append(skill)
	return result


func weight() -> int:
	var grams := 0
	for stack in pack:
		grams += catalog.item(stack.item).weight * stack.count
	for id in [weapon_id, armor_id]:
		if id != &"":
			grams += catalog.item(id).weight
	return grams


static func totals(stacks: Array) -> Dictionary:
	var counts := {}
	for stack in stacks:
		counts[stack.item] = counts.get(stack.item, 0) + stack.count
	return counts


func add_items(stacks: Array, item: Item, quantity: int) -> void:
	for stack in stacks:
		if stack.item == item.id:
			var added := mini(quantity, item.max_stack - stack.count)
			stack.count += added
			quantity -= added
			if quantity == 0:
				return
	while quantity > 0:
		var added := mini(quantity, item.max_stack)
		stacks.append({"item": item.id, "count": added, "serial": next_serial})
		next_serial += 1
		quantity -= added


## Called only after the entire request has passed InventoryRules._refusal.
func move_items(key: Vector3i, id: StringName, quantity: int, pickup: bool) -> void:
	var pile: Array = ground.get_or_add(key, [])
	var source := pile if pickup else pack
	var remaining := quantity
	for stack in source:
		if stack.item == id:
			var taken := mini(remaining, stack.count)
			stack.count -= taken
			remaining -= taken
			if remaining == 0:
				break
	source.assign(source.filter(func(stack: Dictionary) -> bool: return stack.count > 0))
	add_items(pack if pickup else pile, catalog.item(id), quantity)
	if pile.is_empty():
		ground.erase(key)
