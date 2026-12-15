class_name Vision
extends RefCounted
## The symmetric visibility rule shared by the player's view and enemy perception (Spec 005).
## Rule: specs/005-field-of-view/research.md R1 to R3; guarantees:
## specs/005-field-of-view/contracts/vision-engine.md "Vision". Pure and stateless.


## True when b lies within sight_range of a: dx * dx + dy * dy <= r * (r + 1) (a round area).
static func in_range(a: Vector2i, b: Vector2i, sight_range: int) -> bool:
	var dx := b.x - a.x
	var dy := b.y - a.y
	return dx * dx + dy * dy <= sight_range * (sight_range + 1)


## True when the Bresenham line from a to b has no wall among its interior cells (endpoints
## excluded) and no diagonal step squeezes between two walls touching at a corner.
static func line_clear(layout: MapLayout, a: Vector2i, b: Vector2i) -> bool:
	var dx := absi(b.x - a.x)
	var dy := -absi(b.y - a.y)
	var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
	var error := dx + dy
	var cell := a
	while cell != b:
		var doubled := 2 * error
		var next := cell
		if doubled >= dy:
			error += dy
			next.x += step.x
		if doubled <= dx:
			error += dx
			next.y += step.y
		if next.x != cell.x and next.y != cell.y:
			var side_a := Vector2i(next.x, cell.y)
			var side_b := Vector2i(cell.x, next.y)
			if layout.is_wall(side_a) and layout.is_wall(side_b):
				return false
		cell = next
		if cell != b and layout.is_wall(cell):
			return false
	return true


## True when a sees b (and so b sees a): both in the map, b within range of a, and the line in
## at least one direction clear. A cell always sees itself.
static func sees(layout: MapLayout, a: Vector2i, b: Vector2i, sight_range: int) -> bool:
	if not layout.in_bounds(a) or not layout.in_bounds(b):
		return false
	if a == b:
		return true
	if not in_range(a, b, sight_range):
		return false
	return line_clear(layout, a, b) or line_clear(layout, b, a)


## One byte per cell of the layout (row-major), 1 where `from` sees the cell. Only the bounding
## square of the range around `from`, clipped to the map, is tested.
static func visible_cells(layout: MapLayout, from: Vector2i, sight_range: int) -> PackedByteArray:
	var cells := PackedByteArray()
	cells.resize(layout.width * layout.height)
	cells.fill(0)
	if not layout.in_bounds(from):
		return cells
	var low_x := maxi(0, from.x - sight_range)
	var high_x := mini(layout.width - 1, from.x + sight_range)
	var low_y := maxi(0, from.y - sight_range)
	var high_y := mini(layout.height - 1, from.y + sight_range)
	for y in range(low_y, high_y + 1):
		for x in range(low_x, high_x + 1):
			if sees(layout, from, Vector2i(x, y), sight_range):
				cells[y * layout.width + x] = 1
	return cells
