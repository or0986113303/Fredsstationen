class_name PathStep
extends RefCounted
## Shortest-way steps on a map layout: the chase and walk-home step, the flee step and the
## wander candidates. Rules: specs/006-enemy-ai/contracts/behavior-engine.md "PathStep",
## research.md R2 (tie-break), R5 (flee step) and R6 (wander candidates).

const ORDER: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
## Field value used for a floor cell the field does not reach (farther than every reached cell).
const FAR := 1 << 30


## The first step of a shortest way from `from` to `goal` over floor cells, not into `blocked`;
## `from` itself when `from == goal`, when the goal cannot be reached or when every shortest
## first step is blocked. The search starts at the goal even when the goal is occupied.
static func step_toward(
	layout: MapLayout, from: Vector2i, goal: Vector2i, blocked: Array[Vector2i]
) -> Vector2i:
	if from == goal:
		return from
	return _pick(layout, from, goal, _search(layout, goal, from), blocked)


## The distance in steps of every cell from source over floor cells, in row-major order; -1 for
## walls and for cells not reached.
static func distances(layout: MapLayout, source: Vector2i) -> PackedInt32Array:
	return _search(layout, source, Vector2i(-1, -1))


## step_toward with field = distances(layout, goal) computed once for several enemies.
static func step_with(
	layout: MapLayout,
	from: Vector2i,
	goal: Vector2i,
	field: PackedInt32Array,
	blocked: Array[Vector2i]
) -> Vector2i:
	if from == goal:
		return from
	return _pick(layout, from, goal, field, blocked)


## The free floor neighbor of `from` with the largest field value (a floor cell the field does not
## reach counts above every reached cell) when it is larger than the value of `from`; ties in the
## order right, left, down, up; otherwise `from` (cornered).
static func flee_step(
	layout: MapLayout, from: Vector2i, field: PackedInt32Array, blocked: Array[Vector2i]
) -> Vector2i:
	var best := from
	var best_value := _far_value(layout, field, from)
	for direction in ORDER:
		var cell := from + direction
		if not layout.is_floor(cell) or blocked.has(cell):
			continue
		var value := _far_value(layout, field, cell)
		if value > best_value:
			best = cell
			best_value = value
	return best


## The floor cells at most radius steps from home, in row-major order (home itself included).
static func cells_within(layout: MapLayout, home: Vector2i, radius: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if radius < 0 or not layout.is_floor(home):
		return result
	var field := _search(layout, home, Vector2i(-1, -1), radius)
	for y in layout.height:
		for x in layout.width:
			var value := field[y * layout.width + x]
			if value >= 0 and value <= radius:
				result.append(Vector2i(x, y))
	return result


## Breadth-first search from source over floor cells; stops once stop is labeled (pass a cell
## outside the map for the full field).
static func _search(
	layout: MapLayout, source: Vector2i, stop: Vector2i, radius: int = FAR
) -> PackedInt32Array:
	var width := layout.width
	var height := layout.height
	var field := PackedInt32Array()
	field.resize(width * height)
	field.fill(-1)
	if not layout.is_floor(source):
		return field
	field[_index(layout, source)] = 0
	var queue: Array[Vector2i] = [source]
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		var next_value := field[cell.y * width + cell.x] + 1
		# FIFO order means all cells at this radius have already been labeled.
		if next_value > radius:
			break
		for direction in ORDER:
			var next := cell + direction
			if next.x < 0 or next.x >= width or next.y < 0 or next.y >= height:
				continue
			var index := next.y * width + next.x
			if field[index] >= 0 or not layout.is_floor(next):
				continue
			field[index] = next_value
			if next == stop:
				return field
			queue.append(next)
	return field


## The first candidate neighbor of from one step closer to goal in field, not in blocked.
static func _pick(
	layout: MapLayout,
	from: Vector2i,
	goal: Vector2i,
	field: PackedInt32Array,
	blocked: Array[Vector2i]
) -> Vector2i:
	if not layout.is_floor(from):
		return from
	var own := field[_index(layout, from)]
	if own <= 0:
		return from
	for direction in _candidates(goal - from):
		var cell := from + direction
		if not layout.is_floor(cell) or blocked.has(cell):
			continue
		if field[_index(layout, cell)] == own - 1:
			return cell
	return from


## The four directions in tie-break order: the greedy axis toward the goal (the larger distance,
## horizontal on a tie), the other axis toward the goal, then right, left, down, up for the rest.
static func _candidates(distance: Vector2i) -> Array[Vector2i]:
	var horizontal := Vector2i(signi(distance.x), 0)
	var vertical := Vector2i(0, signi(distance.y))
	var result: Array[Vector2i] = []
	var axes: Array[Vector2i] = [horizontal, vertical]
	if absi(distance.y) > absi(distance.x):
		axes = [vertical, horizontal]
	for step in axes:
		if step != Vector2i.ZERO:
			result.append(step)
	for direction in ORDER:
		if not result.has(direction):
			result.append(direction)
	return result


static func _far_value(layout: MapLayout, field: PackedInt32Array, cell: Vector2i) -> int:
	var value := field[_index(layout, cell)]
	return FAR if value < 0 else value


static func _index(layout: MapLayout, cell: Vector2i) -> int:
	return cell.y * layout.width + cell.x
