extends GdUnitTestSuite
## Tests of MapLayoutParser and MapLayout
## (specs/001-grid-turn-movement/contracts/map-layout-format.md).


func _parse(rows: Array[String]) -> MapLayoutParseResult:
	return MapLayoutParser.parse(PackedStringArray(rows))


func _cells(list: Array) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Vector2i in list:
		cells.append(cell)
	return cells


func test_valid_map_gives_size_walls_and_starts() -> void:
	var result := _parse(["#####", "#@.E#", "#E..#", "#####"])
	assert_array(result.errors).is_empty()
	var layout := result.layout
	assert_int(layout.width).is_equal(5)
	assert_int(layout.height).is_equal(4)
	assert_that(layout.player_start).is_equal(Vector2i(1, 1))
	assert_bool(layout.is_wall(Vector2i(0, 0))).is_true()
	assert_bool(layout.is_wall(Vector2i(4, 2))).is_true()
	assert_bool(layout.is_floor(Vector2i(2, 1))).is_true()
	assert_bool(layout.is_floor(Vector2i(1, 1))).is_true()
	assert_bool(layout.is_floor(Vector2i(3, 1))).is_true()


func test_enemy_starts_are_in_reading_order() -> void:
	var result := _parse(["#E#", "E@E", "#E#"])
	var expected := _cells([Vector2i(1, 0), Vector2i(0, 1), Vector2i(2, 1), Vector2i(1, 2)])
	assert_array(result.layout.enemy_starts).is_equal(expected)


func test_queries_outside_the_map() -> void:
	var layout := _parse(["@."]).layout
	assert_bool(layout.in_bounds(Vector2i(1, 0))).is_true()
	assert_bool(layout.in_bounds(Vector2i(2, 0))).is_false()
	assert_bool(layout.in_bounds(Vector2i(-1, 0))).is_false()
	assert_bool(layout.in_bounds(Vector2i(0, 1))).is_false()
	assert_bool(layout.is_wall(Vector2i(0, -1))).is_true()
	assert_bool(layout.is_floor(Vector2i(5, 5))).is_false()


func test_no_rows() -> void:
	var result := _parse([])
	assert_array(result.errors).contains_exactly(["the map has no rows"])
	assert_object(result.layout).is_null()


func test_empty_first_row() -> void:
	var result := _parse(["", "#@#"])
	assert_array(result.errors).contains(["row 0 is empty"])
	assert_object(result.layout).is_null()


func test_row_of_a_different_length() -> void:
	var result := _parse(["###", "#@", "###"])
	assert_array(result.errors).contains_exactly(
		["row 1 has 2 cells, expected 3 (the length of row 0)"]
	)
	assert_object(result.layout).is_null()


func test_unknown_character() -> void:
	var result := _parse(["#@x#"])
	assert_array(result.errors).contains_exactly(
		["row 0, column 2: unknown character 'x' (use # . @ E)"]
	)
	assert_object(result.layout).is_null()


func test_no_player_start() -> void:
	var result := _parse(["#.E#"])
	assert_array(result.errors).contains_exactly(["the map has no player start '@'"])
	assert_object(result.layout).is_null()


func test_second_player_start() -> void:
	var result := _parse(["@..", "..@"])
	assert_array(result.errors).contains_exactly(
		["row 1, column 2: a second player start '@' (the first is at row 0, column 0)"]
	)
	assert_object(result.layout).is_null()


func test_map_too_wide() -> void:
	var result := _parse(["@" + ".".repeat(40)])
	assert_array(result.errors).contains_exactly(
		["the map is 41 x 1 cells; at most 40 x 22 fit the screen"]
	)
	assert_object(result.layout).is_null()


func test_map_too_high() -> void:
	var rows: Array[String] = ["@"]
	for i in 22:
		rows.append(".")
	var result := _parse(rows)
	assert_array(result.errors).contains_exactly(
		["the map is 1 x 23 cells; at most 40 x 22 fit the screen"]
	)


func test_largest_map_is_accepted() -> void:
	var rows: Array[String] = ["@" + ".".repeat(39)]
	for i in 21:
		rows.append(".".repeat(40))
	var result := _parse(rows)
	assert_array(result.errors).is_empty()
	assert_object(result.layout).is_not_null()


func test_every_problem_is_reported() -> void:
	var result := _parse(["#x#", "#."])
	(
		assert_array(result.errors)
		. contains_exactly_in_any_order(
			[
				"row 0, column 1: unknown character 'x' (use # . @ E)",
				"row 1 has 2 cells, expected 3 (the length of row 0)",
				"the map has no player start '@'",
			]
		)
	)
	assert_object(result.layout).is_null()


func test_changed_row_changes_the_layout() -> void:
	var before := _parse(["#####", "#@..#", "#####"]).layout
	var after := _parse(["#####", "#@#E#", "#####"]).layout
	assert_bool(before.is_wall(Vector2i(2, 1))).is_false()
	assert_bool(after.is_wall(Vector2i(2, 1))).is_true()
	assert_array(before.enemy_starts).is_empty()
	assert_array(after.enemy_starts).is_equal(_cells([Vector2i(3, 1)]))


# Spec 002: maps of a world may have no player start (research R2).


func test_without_require_player_a_missing_player_start_is_allowed() -> void:
	var result := MapLayoutParser.parse(PackedStringArray(["#.E#", "#..#"]), false)
	assert_array(result.errors).is_empty()
	assert_bool(result.layout.has_player_start).is_false()
	assert_that(result.layout.enemy_starts).is_equal(_cells([Vector2i(2, 0)]))


func test_without_require_player_a_player_start_is_reported() -> void:
	var result := MapLayoutParser.parse(PackedStringArray(["@.", ".."]), false)
	assert_array(result.errors).is_empty()
	assert_bool(result.layout.has_player_start).is_true()
	assert_that(result.layout.player_start).is_equal(Vector2i(0, 0))


func test_without_require_player_a_second_player_start_is_still_an_error() -> void:
	var result := MapLayoutParser.parse(PackedStringArray(["@.@"]), false)
	assert_array(result.errors).contains_exactly(
		["row 0, column 2: a second player start '@' (the first is at row 0, column 0)"]
	)


func test_default_still_requires_a_player_start() -> void:
	var result := _parse(["...", ".E."])
	assert_array(result.errors).contains_exactly(["the map has no player start '@'"])
	assert_bool(_parse(["@"]).layout.has_player_start).is_true()


## Spec 003: enemy kinds by glyph (specs/003-turn-based-combat/data-model.md "MapLayout").
func test_enemy_glyphs_are_recorded_per_start_in_reading_order() -> void:
	var result := MapLayoutParser.parse(PackedStringArray(["B.E", ".@.", "E.B"]), true, "EB")
	assert_array(result.errors).is_empty()
	var layout := result.layout
	var expected := _cells([Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(2, 2)])
	assert_array(layout.enemy_starts).is_equal(expected)
	assert_array(layout.enemy_glyphs).is_equal(PackedStringArray(["B", "E", "E", "B"]))
	var plain := _parse(["E@E"]).layout
	assert_array(plain.enemy_glyphs).is_equal(PackedStringArray(["E", "E"]))


func test_a_glyph_outside_the_list_is_an_unknown_character() -> void:
	var result := MapLayoutParser.parse(PackedStringArray(["@.B"]), true, "E")
	assert_array(result.errors).contains_exactly(
		["row 0, column 2: unknown character 'B' (use # . @ E)"]
	)
	var listed := MapLayoutParser.parse(PackedStringArray(["@.x"]), true, "EB")
	assert_array(listed.errors).contains_exactly(
		["row 0, column 2: unknown character 'x' (use # . @ E B)"]
	)
