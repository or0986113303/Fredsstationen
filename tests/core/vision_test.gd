extends GdUnitTestSuite
## Tests of Vision: range, lines, walls, corner gaps and visible cells
## (specs/005-field-of-view/contracts/vision-engine.md "Vision", research.md R1 to R3).

const V := preload("res://tests/core/vision_fixtures.gd")


func test_range_one_holds_the_eight_neighbors_only() -> void:
	var origin := Vector2i(5, 5)
	assert_bool(Vision.in_range(origin, Vector2i(6, 5), 1)).is_true()
	assert_bool(Vision.in_range(origin, Vector2i(6, 6), 1)).is_true()
	assert_bool(Vision.in_range(origin, Vector2i(7, 5), 1)).is_false()
	assert_bool(Vision.in_range(origin, origin, 1)).is_true()


func test_range_is_round_with_r_times_r_plus_one() -> void:
	var origin := Vector2i(0, 0)
	assert_bool(Vision.in_range(origin, Vector2i(2, 0), 2)).is_true()
	assert_bool(Vision.in_range(origin, Vector2i(2, 1), 2)).is_true()
	assert_bool(Vision.in_range(origin, Vector2i(2, 2), 2)).is_false()
	assert_bool(Vision.in_range(origin, Vector2i(8, 0), 8)).is_true()
	assert_bool(Vision.in_range(origin, Vector2i(6, 6), 8)).is_true()
	assert_bool(Vision.in_range(origin, Vector2i(7, 6), 8)).is_false()
	assert_bool(Vision.in_range(origin, Vector2i(9, 0), 8)).is_false()


func test_a_cell_sees_itself() -> void:
	var layout := V.layout(["###", "#.#", "###"])
	assert_bool(Vision.sees(layout, Vector2i(1, 1), Vector2i(1, 1), 1)).is_true()


func test_the_four_orthogonal_neighbors_are_always_seen() -> void:
	var layout := V.layout(["###", "#.#", "###"])
	var center := Vector2i(1, 1)
	for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		assert_bool(Vision.sees(layout, center, center + offset, 1)).is_true()


func test_a_wall_is_seen_but_not_seen_through() -> void:
	var layout := V.layout(["..#.."])
	assert_bool(Vision.sees(layout, Vector2i(0, 0), Vector2i(2, 0), 8)).is_true()
	assert_bool(Vision.sees(layout, Vector2i(0, 0), Vector2i(3, 0), 8)).is_false()
	assert_bool(Vision.sees(layout, Vector2i(0, 0), Vector2i(4, 0), 8)).is_false()


func test_a_wall_beyond_the_range_is_not_seen() -> void:
	var layout := V.layout([".#"])
	assert_bool(Vision.sees(layout, Vector2i(0, 0), Vector2i(1, 0), 1)).is_true()
	var longer := V.layout(["..#"])
	assert_bool(Vision.sees(longer, Vector2i(0, 0), Vector2i(2, 0), 1)).is_false()


func test_a_gap_between_two_walls_touching_at_a_corner_blocks_sight() -> void:
	var layout := V.layout([".#", "#."])
	assert_bool(Vision.line_clear(layout, Vector2i(0, 0), Vector2i(1, 1))).is_false()
	assert_bool(Vision.sees(layout, Vector2i(0, 0), Vector2i(1, 1), 8)).is_false()


func test_a_diagonal_step_past_one_wall_passes() -> void:
	var layout := V.layout([".#", ".."])
	assert_bool(Vision.sees(layout, Vector2i(0, 0), Vector2i(1, 1), 8)).is_true()


func test_a_crack_in_a_longer_line_blocks_everything_behind_it() -> void:
	var layout := V.layout(["....", ".#..", "..#.", "...."])
	assert_bool(Vision.sees(layout, Vector2i(0, 0), Vector2i(3, 3), 8)).is_false()


func test_out_of_bounds_cells_are_never_seen() -> void:
	var layout := V.layout(["...", "...", "..."])
	assert_bool(Vision.sees(layout, Vector2i(1, 1), Vector2i(-1, 1), 8)).is_false()
	assert_bool(Vision.sees(layout, Vector2i(1, 1), Vector2i(3, 1), 8)).is_false()


func test_visible_cells_marks_the_area_around_a_pillar() -> void:
	var layout := V.layout([".......", ".......", "...#...", ".......", "......."])
	var cells := Vision.visible_cells(layout, Vector2i(3, 0), 8)
	var rows := V.render(layout, cells)
	assert_str(rows[0]).is_equal("ooooooo")
	assert_str(rows[1]).is_equal("ooooooo")
	assert_str(rows[2]).is_equal("oooOooo")
	assert_str(rows[3].substr(3, 1)).is_equal(".")
	assert_str(rows[4].substr(3, 1)).is_equal(".")
	assert_str(rows[4].substr(0, 1)).is_equal("o")
	assert_str(rows[4].substr(6, 1)).is_equal("o")


func test_visible_cells_is_limited_by_the_range() -> void:
	var layout := V.layout([".......", ".......", ".......", ".......", "......."])
	var cells := Vision.visible_cells(layout, Vector2i(3, 2), 1)
	assert_array(V.render(layout, cells)).is_equal(
		[".......", "..ooo..", "..ooo..", "..ooo..", "......."]
	)


func test_visible_cells_equals_sees_for_every_cell() -> void:
	var layout := V.layout(["........", ".##..#..", "....#...", "..#....#", "........"])
	for origin_y in layout.height:
		for origin_x in layout.width:
			var origin := Vector2i(origin_x, origin_y)
			var cells := Vision.visible_cells(layout, origin, 4)
			for y in layout.height:
				for x in layout.width:
					var cell := Vector2i(x, y)
					var expected := Vision.sees(layout, origin, cell, 4)
					assert_bool(cells[y * layout.width + x] == 1).is_equal(expected)
