extends GdUnitTestSuite
## PathStep: shortest ways, tie-break, flee step and wander candidates
## (specs/006-enemy-ai/contracts/behavior-engine.md "PathStep", research.md R2, R3, R5, R6).

const V := preload("res://tests/core/vision_fixtures.gd")

const OPEN_5: Array[String] = [".....", ".....", ".....", ".....", "....."]


func test_on_open_floor_the_step_is_the_greedy_step() -> void:
	var layout := V.layout(OPEN_5)
	var none: Array[Vector2i] = []
	for from in [Vector2i(0, 0), Vector2i(2, 2), Vector2i(4, 1), Vector2i(1, 4)]:
		for goal in [
			Vector2i(4, 4), Vector2i(0, 2), Vector2i(2, 0), Vector2i(3, 3), Vector2i(2, 4)
		]:
			if from == goal:
				continue
			var expected := EnemyStep.step_toward(layout, from, goal, none)
			assert_vector(PathStep.step_toward(layout, from, goal, none)).is_equal(expected)


func test_it_walks_around_the_end_of_a_wall() -> void:
	var layout := V.layout(["......", ".####.", "......"])
	var none: Array[Vector2i] = []
	# Greedy would stay: down is a wall and there is no horizontal distance. The left way is 6
	# steps, the right way 8; the step raises the straight-line distance.
	assert_vector(PathStep.step_toward(layout, Vector2i(2, 0), Vector2i(2, 2), none)).is_equal(
		Vector2i(1, 0)
	)


func test_it_leaves_a_u_shaped_wall_through_its_opening() -> void:
	var layout := V.layout([".......", ".#...#.", ".#...#.", ".#####.", "......."])
	var none: Array[Vector2i] = []
	# From inside the U to the cell below it: down is a wall, the shortest first steps are right,
	# left and up (12 steps each way); the fixed order after the greedy axes takes right.
	assert_vector(PathStep.step_toward(layout, Vector2i(3, 2), Vector2i(3, 4), none)).is_equal(
		Vector2i(4, 2)
	)


func test_the_tie_break_order_is_greedy_axis_then_other_axis() -> void:
	var layout := V.layout(["...", "...", "..."])
	var from := Vector2i(0, 0)
	var goal := Vector2i(2, 2)
	var none: Array[Vector2i] = []
	assert_vector(PathStep.step_toward(layout, from, goal, none)).is_equal(Vector2i(1, 0))
	var right: Array[Vector2i] = [Vector2i(1, 0)]
	assert_vector(PathStep.step_toward(layout, from, goal, right)).is_equal(Vector2i(0, 1))
	var both: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1)]
	assert_vector(PathStep.step_toward(layout, from, goal, both)).is_equal(from)


func test_a_blocked_first_step_takes_another_of_equal_length() -> void:
	var layout := V.layout(["...", "..."])
	var blocked: Array[Vector2i] = [Vector2i(1, 0)]
	assert_vector(PathStep.step_toward(layout, Vector2i(0, 0), Vector2i(2, 1), blocked)).is_equal(
		Vector2i(0, 1)
	)


func test_a_longer_free_step_is_never_taken() -> void:
	var layout := V.layout(["...", "..."])
	# The only shortest first step toward (2, 0) is right; down is free but longer.
	var blocked: Array[Vector2i] = [Vector2i(1, 0)]
	assert_vector(PathStep.step_toward(layout, Vector2i(0, 0), Vector2i(2, 0), blocked)).is_equal(
		Vector2i(0, 0)
	)


func test_an_unreachable_goal_or_the_own_cell_gives_no_move() -> void:
	var layout := V.layout(["..#.."])
	var none: Array[Vector2i] = []
	assert_vector(PathStep.step_toward(layout, Vector2i(0, 0), Vector2i(4, 0), none)).is_equal(
		Vector2i(0, 0)
	)
	assert_vector(PathStep.step_toward(layout, Vector2i(1, 0), Vector2i(1, 0), none)).is_equal(
		Vector2i(1, 0)
	)


func test_an_occupied_goal_is_still_the_source_of_the_search() -> void:
	var layout := V.layout(["..."])
	var player: Array[Vector2i] = [Vector2i(2, 0)]
	assert_vector(PathStep.step_toward(layout, Vector2i(0, 0), Vector2i(2, 0), player)).is_equal(
		Vector2i(1, 0)
	)
	assert_vector(PathStep.step_toward(layout, Vector2i(1, 0), Vector2i(2, 0), player)).is_equal(
		Vector2i(1, 0)
	)


func test_distances_count_steps_and_mark_walls_and_unreached_cells() -> void:
	var field := PathStep.distances(V.layout([".#.", "..."]), Vector2i(0, 0))
	assert_array(Array(field)).is_equal([0, -1, 4, 1, 2, 3])
	var split := PathStep.distances(V.layout(["..#.."]), Vector2i(0, 0))
	assert_array(Array(split)).is_equal([0, 1, -1, -1, -1])


func test_step_with_a_field_equals_step_toward() -> void:
	var layout := V.layout(["......", ".####.", "......"])
	var none: Array[Vector2i] = []
	var goal := Vector2i(2, 2)
	var field := PathStep.distances(layout, goal)
	for from in [Vector2i(2, 0), Vector2i(5, 0), Vector2i(0, 1), Vector2i(4, 2)]:
		assert_vector(PathStep.step_with(layout, from, goal, field, none)).is_equal(
			PathStep.step_toward(layout, from, goal, none)
		)


func test_the_flee_step_takes_the_farthest_free_neighbor() -> void:
	var layout := V.layout(OPEN_5)
	var player := Vector2i(2, 2)
	var field := PathStep.distances(layout, player)
	var blocked: Array[Vector2i] = [player]
	# (4, 2), (3, 1) and (3, 3) are all 2 away; right comes first in the order.
	assert_vector(PathStep.flee_step(layout, Vector2i(3, 2), field, blocked)).is_equal(
		Vector2i(4, 2)
	)


func test_the_flee_step_runs_along_a_corridor() -> void:
	var layout := V.layout(["....."])
	var field := PathStep.distances(layout, Vector2i(0, 0))
	var blocked: Array[Vector2i] = [Vector2i(0, 0)]
	assert_vector(PathStep.flee_step(layout, Vector2i(2, 0), field, blocked)).is_equal(
		Vector2i(3, 0)
	)


func test_a_cornered_enemy_does_not_move() -> void:
	var layout := V.layout(["....."])
	var field := PathStep.distances(layout, Vector2i(3, 0))
	var blocked: Array[Vector2i] = [Vector2i(3, 0)]
	assert_vector(PathStep.flee_step(layout, Vector2i(4, 0), field, blocked)).is_equal(
		Vector2i(4, 0)
	)
	var dead_end := V.layout(["#.#", "...", "..."])
	var below := PathStep.distances(dead_end, Vector2i(1, 2))
	var taken: Array[Vector2i] = [Vector2i(1, 2), Vector2i(0, 1), Vector2i(2, 1)]
	assert_vector(PathStep.flee_step(dead_end, Vector2i(1, 1), below, taken)).is_equal(
		Vector2i(1, 0)
	)


func test_a_flee_step_never_enters_a_blocked_cell() -> void:
	var layout := V.layout(["....."])
	var field := PathStep.distances(layout, Vector2i(0, 0))
	var blocked: Array[Vector2i] = [Vector2i(0, 0), Vector2i(3, 0)]
	assert_vector(PathStep.flee_step(layout, Vector2i(2, 0), field, blocked)).is_equal(
		Vector2i(2, 0)
	)


func test_cells_within_use_walking_distance_in_reading_order() -> void:
	var open := V.layout(["...", "...", "..."])
	assert_array(PathStep.cells_within(open, Vector2i(1, 1), 0)).is_equal([Vector2i(1, 1)])
	assert_array(PathStep.cells_within(open, Vector2i(1, 1), 1)).is_equal(
		[Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)]
	)
	var walled := V.layout([".#.", "..."])
	assert_array(PathStep.cells_within(walled, Vector2i(0, 0), 2)).is_equal(
		[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]
	)
	var closet := V.layout(["#.#", "###"])
	assert_array(PathStep.cells_within(closet, Vector2i(1, 0), 4)).is_equal([Vector2i(1, 0)])
