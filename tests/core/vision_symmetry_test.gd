extends GdUnitTestSuite
## Symmetry of the visibility rule (FR-002, SC-001; specs/005-field-of-view/research.md R1, R12,
## tasks.md T004): in_range for every offset and range, the range-independent line part for every
## pair of cells, the production sees in both directions on the shipped maps, and visible_cells
## against sees.

const V := preload("res://tests/core/vision_fixtures.gd")
const SHIPPED_MAPS: Array[String] = [
	"res://data/maps/world/station.tres",
	"res://data/maps/world/woods.tres",
	"res://data/maps/world/ruins.tres",
	"res://data/maps/world/marsh.tres",
]
const MAX_RANGE := 40


static func _small_maps() -> Array[MapLayout]:
	return [
		V.layout(["........", ".#....#.", "...##...", ".#....#.", "........"]),
		V.layout(["#.######", "#......#", "####.#.#", "#....#..", "#.####.#"]),
		V.layout([".#.#....", "#.#.#...", ".#...#..", "....#.#.", "...#...."]),
	]


static func _shipped_layouts() -> Array[MapLayout]:
	var layouts: Array[MapLayout] = []
	for path in SHIPPED_MAPS:
		var resource := load(path) as MapLayoutResource
		# Spec 006 added the scavenger glyph S to the shipped maps.
		var result := MapLayoutParser.parse(resource.rows, false, "EBS")
		layouts.append(result.layout)
	return layouts


static func _cells(layout: MapLayout) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in layout.height:
		for x in layout.width:
			cells.append(Vector2i(x, y))
	return cells


static func _line_part(layout: MapLayout, a: Vector2i, b: Vector2i) -> bool:
	return Vision.line_clear(layout, a, b) or Vision.line_clear(layout, b, a)


func test_in_range_is_symmetric_for_every_offset_and_range() -> void:
	var failures := 0
	for r in range(1, MAX_RANGE + 1):
		for dy in range(-MAX_RANGE, MAX_RANGE + 1):
			for dx in range(-MAX_RANGE, MAX_RANGE + 1):
				var a := Vector2i(0, 0)
				var b := Vector2i(dx, dy)
				if Vision.in_range(a, b, r) != Vision.in_range(b, a, r):
					failures += 1
	assert_int(failures).is_equal(0)


func test_sees_is_symmetric_for_every_pair_and_range_on_small_maps() -> void:
	for layout in _small_maps():
		var cells := _cells(layout)
		var failures := 0
		for a in cells:
			for b in cells:
				for r in range(1, MAX_RANGE + 1):
					if Vision.sees(layout, a, b, r) != Vision.sees(layout, b, a, r):
						failures += 1
		assert_int(failures).is_equal(0)


func test_sees_is_the_range_and_the_line_part_on_small_maps() -> void:
	for layout in _small_maps():
		var cells := _cells(layout)
		var failures := 0
		for a in cells:
			for b in cells:
				var line := _line_part(layout, a, b)
				for r in range(1, MAX_RANGE + 1):
					if Vision.sees(layout, a, b, r) != (Vision.in_range(a, b, r) and line):
						failures += 1
		assert_int(failures).is_equal(0)


func test_production_sees_is_symmetric_on_every_shipped_map() -> void:
	for layout in _shipped_layouts():
		var cells := _cells(layout)
		var failures := 0
		for i in cells.size():
			for j in range(i + 1, cells.size()):
				var a := cells[i]
				var b := cells[j]
				var forward := Vision.sees(layout, a, b, MAX_RANGE)
				if forward != Vision.sees(layout, b, a, MAX_RANGE):
					failures += 1
				if forward != (Vision.in_range(a, b, MAX_RANGE) and _line_part(layout, a, b)):
					failures += 1
		assert_int(failures).is_equal(0)


func test_shipped_maps_hold_blocked_pairs_within_range() -> void:
	var blocked := 0
	for layout in _shipped_layouts():
		var cells := _cells(layout)
		for i in range(0, cells.size(), 7):
			for j in range(i + 1, cells.size(), 5):
				if not _line_part(layout, cells[i], cells[j]):
					blocked += 1
	assert_int(blocked).is_greater(0)


func test_visible_cells_matches_sees_on_small_maps() -> void:
	for layout in _small_maps():
		var cells := _cells(layout)
		var failures := 0
		for r: int in [1, 8, MAX_RANGE]:
			for a in cells:
				var visible := Vision.visible_cells(layout, a, r)
				for b in cells:
					var marked := visible[b.y * layout.width + b.x] == 1
					if marked != Vision.sees(layout, a, b, r):
						failures += 1
		assert_int(failures).is_equal(0)
