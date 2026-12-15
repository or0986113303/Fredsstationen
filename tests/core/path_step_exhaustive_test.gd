extends GdUnitTestSuite
## Every ordered pair of floor cells on the shipped world maps and on three test maps: the step
## reaches a reachable goal in exactly the shortest number of steps and never moves for an
## unreachable one (specs/006-enemy-ai/spec.md SC-001).

const V := preload("res://tests/core/vision_fixtures.gd")

const SHIPPED: Array[String] = [
	"res://data/maps/world/station.tres",
	"res://data/maps/world/woods.tres",
	"res://data/maps/world/marsh.tres",
	"res://data/maps/world/ruins.tres",
]
const U_SHAPE: Array[String] = [".......", ".#...#.", ".#...#.", ".#####.", "......."]
const SPIRAL: Array[String] = [
	".......", ".#####.", ".#...#.", ".#.#.#.", ".#.#...", ".#.####", "......."
]
const ISLANDS: Array[String] = ["..#..", "..#..", "#####", "..#..", "..#.."]


## On the shipped maps one step from every cell is checked against the field of the goal: each
## step lands one closer, so repeated steps reach the goal in exactly field[from] steps.
func test_on_the_shipped_maps_every_step_is_one_step_closer() -> void:
	for path in SHIPPED:
		var resource: MapLayoutResource = load(path)
		var parsed := MapLayoutParser.parse(resource.rows, false, "EBS")
		assert_array(parsed.errors).is_empty()
		var problems := _check_one_step(parsed.layout)
		assert_array(problems).override_failure_message("%s: %s" % [path, problems]).is_empty()


## On the small test maps the repeated step_toward itself is walked for every pair.
func test_on_the_test_maps_repeated_steps_reach_the_goal_in_the_shortest_count() -> void:
	for rows: Array[String] in [U_SHAPE, SPIRAL, ISLANDS]:
		var layout := V.layout(rows)
		var problems := _walk_every_pair(layout)
		assert_array(problems).override_failure_message("%s: %s" % [rows, problems]).is_empty()


func _floor_cells(layout: MapLayout) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in layout.height:
		for x in layout.width:
			if layout.is_floor(Vector2i(x, y)):
				cells.append(Vector2i(x, y))
	return cells


func _check_one_step(layout: MapLayout) -> Array[String]:
	var problems: Array[String] = []
	var none: Array[Vector2i] = []
	var cells := _floor_cells(layout)
	for goal in cells:
		var field := PathStep.distances(layout, goal)
		for from in cells:
			var own := field[from.y * layout.width + from.x]
			var step := PathStep.step_with(layout, from, goal, field, none)
			if own <= 0:
				if step != from:
					problems.append("%s -> %s moved to %s" % [from, goal, step])
				continue
			var next := field[step.y * layout.width + step.x]
			var length := absi(step.x - from.x) + absi(step.y - from.y)
			if length != 1 or next != own - 1:
				problems.append("%s -> %s stepped to %s" % [from, goal, step])
		if problems.size() > 5:
			break
	return problems


func _walk_every_pair(layout: MapLayout) -> Array[String]:
	var problems: Array[String] = []
	var none: Array[Vector2i] = []
	var cells := _floor_cells(layout)
	for goal in cells:
		var field := PathStep.distances(layout, goal)
		for from in cells:
			var expected := field[from.y * layout.width + from.x]
			var cell := from
			var steps := 0
			var limit := cells.size()
			while cell != goal and steps <= limit:
				var next := PathStep.step_toward(layout, cell, goal, none)
				if next == cell:
					break
				cell = next
				steps += 1
			if expected < 0 and cell != from:
				problems.append("%s -> %s moved toward an unreachable goal" % [from, goal])
			elif expected >= 0 and (cell != goal or steps != expected):
				problems.append(
					"%s -> %s took %d steps, expected %d" % [from, goal, steps, expected]
				)
	return problems
