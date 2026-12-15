extends RefCounted
## Builders for the field-of-view tests (not a test suite). Spec:
## specs/005-field-of-view/data-model.md.

const F := preload("res://tests/core/world_fixtures.gd")


## A MapLayout from rows ('#' wall, '.' floor, '@' and 'E' allowed); the player is optional.
static func layout(rows: Array[String]) -> MapLayout:
	var result := MapLayoutParser.parse(PackedStringArray(rows), false)
	assert(result.errors.is_empty(), "test layout: %s" % [result.errors])
	return result.layout


static func vision(player_range: int = 8, enemy_range: int = 6) -> VisionResource:
	var resource := VisionResource.new()
	resource.player_sight_range = player_range
	resource.enemy_sight_range = enemy_range
	return resource


## world_fixtures.world(maps) with the vision data and the optional combat data.
static func world(
	maps: Array,
	vision_resource: VisionResource = null,
	combat: CombatResource = null,
	distance: int = 6,
) -> WorldResource:
	var resource := F.world(maps, distance)
	resource.vision = vision_resource if vision_resource != null else vision()
	resource.combat = combat
	return resource


## A WorldEngine on the maps with vision (default ranges unless given) and optional combat.
static func engine(
	maps: Array,
	vision_resource: VisionResource = null,
	combat: CombatResource = null,
	distance: int = 6,
) -> WorldEngine:
	var result := WorldParser.parse(world(maps, vision_resource, combat, distance))
	assert(result.errors.is_empty(), "test world: %s" % [result.errors])
	return WorldEngine.new(result.world)


## A one-map engine on rows with vision.
static func single(
	rows: Array[String],
	vision_resource: VisionResource = null,
	combat: CombatResource = null,
) -> WorldEngine:
	return engine([F.map(&"a", Vector2i(0, 0), rows)], vision_resource, combat)


## Renders cells (one byte per cell, row-major) over the layout as rows: '#' a wall, 'o' a cell
## whose byte is not 0, '.' any other cell. A wall with a non-zero byte is drawn as 'O'.
static func render(map_layout: MapLayout, cells: PackedByteArray) -> Array[String]:
	var rows: Array[String] = []
	for y in map_layout.height:
		var row := ""
		for x in map_layout.width:
			var cell := Vector2i(x, y)
			var marked := cells[y * map_layout.width + x] != 0
			if map_layout.is_wall(cell):
				row += "O" if marked else "#"
			else:
				row += "o" if marked else "."
		rows.append(row)
	return rows
