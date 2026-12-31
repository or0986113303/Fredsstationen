class_name InventoryRules
extends RefCounted
## Check complete requests before changing stacks or spending a turn.


static func plan(state: WorldState, request: InventoryRequest) -> InventoryPlan:
	var result := InventoryPlan.new()
	var bag := state.inventory
	if state.is_defeated() or bag == null:
		result.reason = "unavailable"
	elif request.kind == InventoryRequest.Kind.GEAR:
		result.prepare(bag, request.slot, request.item_id)
	else:
		var key := Vector3i(state.player.x, state.player.y, state.current_map)
		var pickup := request.kind == InventoryRequest.Kind.PICKUP
		result.reason = _refusal(bag, key, request.item_id, request.quantity, pickup)
		if result.reason.is_empty():
			result.candidate = bag.copy()
			result.candidate.move_items(key, request.item_id, request.quantity, pickup)
	return result


static func _refusal(
	bag: InventoryState, key: Vector3i, id: StringName, quantity: int, pickup: bool
) -> String:
	var item := bag.catalog.item(id)
	if quantity <= 0:
		return "invalid_quantity"
	if item == null:
		return "unknown_item"
	var source: Array = bag.ground.get(key, []) if pickup else bag.pack
	if quantity > InventoryState.totals(source).get(id, 0):
		return "insufficient_stock"
	if not pickup and item.permanent:
		return "permanent_item"
	if pickup and bag.weight() + quantity * item.weight > bag.catalog.player.carry_limit:
		return "over_capacity"
	return ""


static func load_piles(
	resource: WorldResource, world: World, errors: PackedStringArray
) -> InventoryState:
	var bag := InventoryState.new(world.catalog) if world.catalog != null else null
	for offset in resource.starting_loadout.size():
		var row: Variant = resource.starting_loadout[offset]
		var problem := _load_entry(bag, row)
		if not problem.is_empty():
			var name := str(row.get("item", "?")) if row is Dictionary else "?"
			errors.append("loadout %d item '%s': %s" % [offset, name, problem])
	for index in resource.maps.size():
		var entry := resource.maps[index]
		for offset in entry.pickups.size():
			var row: Variant = entry.pickups[offset]
			var problem := _problem(row, world.maps[index].layout, world.catalog)
			if not problem.is_empty():
				errors.append("map '%s' pickup %d: %s" % [entry.id, offset, problem])
				continue
			var key := Vector3i(row.cell.x, row.cell.y, index)
			bag.add_items(
				bag.ground.get_or_add(key, []), world.catalog.item(row.item), int(row.count)
			)
	return bag


static func _problem(row: Variant, layout: MapLayout, catalog: Catalog) -> String:
	if catalog == null:
		return "pickups require a catalog"
	if not row is Dictionary or not row.get("cell") is Vector2i:
		return "expected a cell"
	if not layout.in_bounds(row.cell):
		return "cell %s is outside the map" % str(row.cell)
	if layout.is_wall(row.cell):
		return "cell %s is blocked" % str(row.cell)
	return _item_problem(row, catalog)


static func _load_entry(bag: InventoryState, row: Variant) -> String:
	if bag == null:
		return "starting items require a catalog"
	if not row is Dictionary:
		return "expected an item record"
	var problem := _item_problem(row, bag.catalog)
	if not problem.is_empty():
		return problem
	var item := bag.catalog.item(row.item)
	var count := int(row.count)
	if row.has("slot"):
		problem = _slot_problem(bag, item, count, row.slot)
		if not problem.is_empty():
			return problem
	if bag.weight() + item.weight * count > bag.catalog.player.carry_limit:
		return "overweight loadout"
	if not row.has("slot"):
		bag.add_items(bag.pack, item, count)
	elif row.slot == "weapon":
		bag.weapon_id = item.id
	else:
		bag.armor_id = item.id
	return ""


static func _slot_problem(bag: InventoryState, item: Item, count: int, slot: Variant) -> String:
	if not (slot is String or slot is StringName) or slot not in ["weapon", "armor"]:
		return "unknown equipment slot"
	if count != 1 or InventoryPlan.slot_for(item) != StringName(slot):
		return "expected one compatible item for %s" % slot
	if bag.worn(slot) != &"":
		return "slot %s already occupied" % slot
	if slot == "weapon" and bag.numbered(item.id).size() > CatalogRules.MAX_NUMBERED:
		return "skill_limit"
	return ""


static func _item_problem(row: Dictionary, catalog: Catalog) -> String:
	if not row.get("item") is String or catalog.item(row.item) == null:
		return "unknown item '%s'" % str(row.get("item", ""))
	var count: Variant = row.get("count")
	if (
		not (count is int or count is float)
		or not is_finite(count)
		or count < 1
		or count > CatalogFields.LIMIT
		or count != floorf(count)
	):
		return "invalid count %s" % str(count)
	return ""
