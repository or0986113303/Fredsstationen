class_name WorldParser
extends RefCounted
## Turns a WorldResource into a World and reports every problem.
## Format and messages: specs/002-linked-maps/contracts/world-format.md.

const DIRECTIONS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]


static func parse(resource: WorldResource) -> WorldParseResult:
	var result := WorldParseResult.new()
	if resource.maps.is_empty():
		result.errors.append("the world has no maps")
		return result
	if resource.pursuit_distance < 0:
		result.errors.append("pursuit distance %d is negative" % resource.pursuit_distance)
	if resource.vision != null:
		_check_sight(resource.vision.player_sight_range, "player", result)
		_check_sight(resource.vision.enemy_sight_range, "enemy", result)
	# Spec 007: every later step reads the effective combat data (research.md R3).
	var source := CombatSource.resolve(resource.combat)
	var effective: CombatResource = source.resource
	var catalog: Catalog = source.catalog
	var parsed_behavior := BehaviorParser.parse(
		resource.behavior, effective, resource.vision != null
	)
	for message in parsed_behavior.errors:
		result.errors.append("behavior: %s" % message)
	for message: String in source.errors:
		result.errors.append("combat: %s" % message)
	var combat: Combat = null
	if effective != null and source.errors.is_empty():
		var entry: PlayerEntry = catalog.player if catalog != null else null
		var parsed_combat := CombatParser.parse(effective, entry)
		for message in parsed_combat.errors:
			result.errors.append("combat: %s" % message)
		combat = parsed_combat.combat
	elif catalog != null:
		# The bounds do not depend on the catalog, so they are reported with its errors (FR-017).
		var bounds := PackedStringArray()
		CombatParser.check_bounds(effective, bounds)
		for message in bounds:
			result.errors.append("combat: %s" % message)
	var glyphs := _enemy_glyphs(effective)

	var maps: Array[WorldMap] = []
	var index_by_id := {}
	var index_by_cell := {}
	var size := Vector2i(-1, -1)
	var size_map := &""
	var start := -1
	for index in resource.maps.size():
		var entry := resource.maps[index]
		var id := entry.id
		if id == &"":
			result.errors.append("map %d has no id" % index)
		elif index_by_id.has(id):
			result.errors.append(
				"map id '%s' is used by maps %d and %d" % [id, index_by_id[id], index]
			)
		else:
			index_by_id[id] = index
		if entry.name_key.is_empty():
			result.errors.append("map '%s' has no name key" % id)
		if index_by_cell.has(entry.grid_cell):
			var other: StringName = resource.maps[index_by_cell[entry.grid_cell]].id
			result.errors.append(
				(
					"maps '%s' and '%s' are both on world cell (%d, %d)"
					% [other, id, entry.grid_cell.x, entry.grid_cell.y]
				)
			)
		else:
			index_by_cell[entry.grid_cell] = index
		if entry.layout == null:
			result.errors.append("map '%s' has no layout" % id)
			continue
		var parsed := MapLayoutParser.parse(entry.layout.rows, false, glyphs)
		if not parsed.errors.is_empty():
			for message in parsed.errors:
				result.errors.append("map '%s': %s" % [id, message])
			continue
		var layout := parsed.layout
		var layout_size := Vector2i(layout.width, layout.height)
		if size.x < 0:
			size = layout_size
			size_map = id
		elif layout_size != size:
			result.errors.append(
				(
					"map '%s' is %d x %d cells, expected %d x %d (the size of map '%s')"
					% [id, layout_size.x, layout_size.y, size.x, size.y, size_map]
				)
			)
		if layout.has_player_start:
			if start >= 0:
				result.errors.append(
					(
						"map '%s' has a second player start (the first is on map '%s')"
						% [id, resource.maps[start].id]
					)
				)
			else:
				start = index
		maps.append(WorldMap.new(id, entry.name_key, entry.grid_cell, layout))

	if start < 0:
		result.errors.append("the world has no player start '@'")
	if not result.errors.is_empty():
		return result

	var world := World.new(maps, size, resource.pursuit_distance, start)
	if combat != null:
		world.combat = combat
		world.catalog = catalog
		for index in maps.size():
			var kinds: Array[int] = []
			for glyph in maps[index].layout.enemy_glyphs:
				kinds.append(combat.kind_of_glyph(glyph))
			world.map_kinds[index] = kinds
	if resource.vision != null:
		_set_vision(world, resource.vision)
	world.has_behavior = resource.behavior != null
	world.behavior = parsed_behavior.behavior
	_warn_unreachable(world, result)
	world.starting_inventory = InventoryRules.load_piles(resource, world, result.errors)
	if result.errors.is_empty():
		result.world = world
	return result


## Messages V1 and V2 (specs/005-field-of-view/contracts/vision-format.md).
static func _check_sight(value: int, who: String, result: WorldParseResult) -> void:
	if value < 1 or value > MapLayoutParser.MAX_WIDTH:
		result.errors.append(
			"vision: %s sight range %d is outside 1..%d" % [who, value, MapLayoutParser.MAX_WIDTH]
		)


## Fills the vision fields of world: the player's range and one range per enemy kind (the kind's
## own when not 0, otherwise the default; one entry, the default, without combat).
static func _set_vision(world: World, vision: VisionResource) -> void:
	world.has_vision = true
	world.player_sight = vision.player_sight_range
	world.enemy_sight.clear()
	if world.combat == null:
		world.enemy_sight.append(vision.enemy_sight_range)
		return
	for kind in world.combat.enemy_kinds:
		var own := kind.sight_range
		world.enemy_sight.append(own if own > 0 else vision.enemy_sight_range)


## The characters that mark enemy starts: "E" without combat data, otherwise the glyph of every
## kind that is one unreserved character (so a broken kind does not add map errors of its own).
static func _enemy_glyphs(combat: CombatResource) -> String:
	if combat == null:
		return MapLayoutParser.ENEMY
	var glyphs := ""
	for kind in combat.enemy_kinds:
		if kind == null or kind.glyph.length() != 1:
			continue
		if CombatParser.RESERVED_GLYPHS.has(kind.glyph) or glyphs.contains(kind.glyph):
			continue
		glyphs += kind.glyph
	return glyphs


## Adds a warning for every map that no chain of crossings reaches from the starting map.
static func _warn_unreachable(world: World, result: WorldParseResult) -> void:
	var reached := {world.start_map: true}
	var queue: Array[int] = [world.start_map]
	while not queue.is_empty():
		var current: int = queue.pop_front()
		for direction in DIRECTIONS:
			var next := world.neighbor(current, direction)
			if next < 0 or reached.has(next):
				continue
			if _has_crossing(world, current, next, direction):
				reached[next] = true
				queue.append(next)
	var start_id := world.maps[world.start_map].id
	for index in world.maps.size():
		if not reached.has(index):
			result.warnings.append(
				(
					"map '%s' cannot be reached from the starting map '%s'"
					% [world.maps[index].id, start_id]
				)
			)


## True when at least one edge cell of `from` in direction and the cell facing it on `to` are
## both floor.
static func _has_crossing(world: World, from: int, to: int, direction: Vector2i) -> bool:
	var size := world.map_size
	var count := size.y if direction.x != 0 else size.x
	for i in count:
		var cell := Vector2i(i, 0)
		if direction == Vector2i.RIGHT:
			cell = Vector2i(size.x - 1, i)
		elif direction == Vector2i.LEFT:
			cell = Vector2i(0, i)
		elif direction == Vector2i.DOWN:
			cell = Vector2i(i, size.y - 1)
		var facing := world.entry_cell(cell, direction)
		if world.maps[from].layout.is_floor(cell) and world.maps[to].layout.is_floor(facing):
			return true
	return false
