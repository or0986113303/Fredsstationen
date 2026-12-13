extends RefCounted
## Builders of world data for the world tests (not a test suite).

const OPEN: Array[String] = ["...", "...", "..."]
const START: Array[String] = ["...", ".@.", "..."]


static func map(id: StringName, cell: Vector2i, rows: Array[String]) -> WorldMapResource:
	var layout := MapLayoutResource.new()
	layout.rows = PackedStringArray(rows)
	var entry := WorldMapResource.new()
	entry.id = id
	entry.name_key = "map.test.%s.name" % id
	entry.grid_cell = cell
	entry.layout = layout
	return entry


static func world(maps: Array, distance: int = 6) -> WorldResource:
	var resource := WorldResource.new()
	resource.pursuit_distance = distance
	for entry: WorldMapResource in maps:
		resource.maps.append(entry)
	return resource


static func square() -> WorldResource:
	return world(
		[
			map(&"a", Vector2i(0, 0), START),
			map(&"b", Vector2i(1, 0), ["...", "..E", "..."]),
			map(&"c", Vector2i(0, 1), OPEN),
			map(&"d", Vector2i(1, 1), OPEN),
		]
	)
