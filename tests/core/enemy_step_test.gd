extends GdUnitTestSuite
## Tests of EnemyStep.choose (specs/001-grid-turn-movement/research.md R3,
## data-model.md "EnemyStep").


## The cell enemy index ends on when it acts first on the map given by rows.
func _choose(rows: Array[String], index: int = 0) -> Vector2i:
	var layout := MapLayoutParser.parse(PackedStringArray(rows)).layout
	return EnemyStep.choose(layout, GameState.initial(layout), index)


func test_steps_toward_the_player_on_an_open_row() -> void:
	assert_that(_choose(["E..@"])).is_equal(Vector2i(1, 0))


func test_prefers_the_axis_with_the_larger_distance() -> void:
	assert_that(_choose(["@...", "....", "....", ".E.."])).is_equal(Vector2i(1, 2))


func test_prefers_horizontal_on_a_tie() -> void:
	assert_that(_choose(["@...", "....", "..E."])).is_equal(Vector2i(1, 2))


func test_falls_back_to_the_other_axis_when_blocked_by_a_wall() -> void:
	assert_that(_choose(["@....", ".....", "..#E."])).is_equal(Vector2i(3, 1))


func test_stays_when_blocked_and_the_other_axis_is_aligned() -> void:
	assert_that(_choose(["@#E"])).is_equal(Vector2i(2, 0))


func test_stays_next_to_the_player() -> void:
	assert_that(_choose(["@E."])).is_equal(Vector2i(1, 0))
	assert_that(_choose([".@.", ".E."])).is_equal(Vector2i(1, 1))


func test_falls_back_when_another_enemy_holds_the_cell() -> void:
	assert_that(_choose(["@...", "..EE"], 1)).is_equal(Vector2i(3, 0))


func test_stays_when_another_enemy_blocks_and_the_other_axis_is_aligned() -> void:
	assert_that(_choose(["@.EE"], 1)).is_equal(Vector2i(3, 0))


func test_stays_when_surrounded() -> void:
	assert_that(_choose(["@....", "..#..", ".#E#.", "..#.."])).is_equal(Vector2i(2, 2))


func test_never_ends_on_a_wall_outside_or_on_the_player() -> void:
	var rows: Array[String] = ["#######", "#..#..#", "#.#..##", "#...#.#", "#######"]
	for player_y in 5:
		for player_x in 7:
			for enemy_y in 5:
				for enemy_x in 7:
					var player := Vector2i(player_x, player_y)
					var enemy := Vector2i(enemy_x, enemy_y)
					var grid := rows.duplicate()
					if grid[player_y][player_x] != "." or grid[enemy_y][enemy_x] != ".":
						continue
					if player == enemy:
						continue
					grid[player_y] = _set_char(grid[player_y], player_x, "@")
					grid[enemy_y] = _set_char(grid[enemy_y], enemy_x, "E")
					var layout := MapLayoutParser.parse(PackedStringArray(grid)).layout
					var target := EnemyStep.choose(layout, GameState.initial(layout), 0)
					assert_bool(layout.is_floor(target)).is_true()
					assert_that(target).is_not_equal(player)
					var moved := absi(target.x - enemy.x) + absi(target.y - enemy.y)
					assert_int(moved).is_less_equal(1)


func _set_char(row: String, column: int, character: String) -> String:
	return row.substr(0, column) + character + row.substr(column + 1)


# Spec 002: EnemyStep.step_toward, shared by chasing and walking home (research R5).


func _layout(rows: Array[String]) -> MapLayout:
	return MapLayoutParser.parse(PackedStringArray(rows), false).layout


func _blocked(list: Array) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Vector2i in list:
		cells.append(cell)
	return cells


func _step(layout: MapLayout, from: Vector2i, target: Vector2i, blocked: Array = []) -> Vector2i:
	return EnemyStep.step_toward(layout, from, target, _blocked(blocked))


func test_step_toward_a_target_cell() -> void:
	var layout := _layout(["....", "....", "...."])
	assert_that(_step(layout, Vector2i(3, 0), Vector2i(0, 0))).is_equal(Vector2i(2, 0))
	assert_that(_step(layout, Vector2i(0, 0), Vector2i(1, 2))).is_equal(Vector2i(0, 1))


func test_step_toward_prefers_horizontal_on_a_tie() -> void:
	var layout := _layout(["...", "...", "..."])
	assert_that(_step(layout, Vector2i(2, 2), Vector2i(0, 0))).is_equal(Vector2i(1, 2))


func test_step_toward_falls_back_when_blocked() -> void:
	var layout := _layout(["....", "..#."])
	assert_that(_step(layout, Vector2i(3, 1), Vector2i(0, 0))).is_equal(Vector2i(3, 0))
	var open := _layout(["....", "...."])
	var blocked := [Vector2i(2, 1)]
	assert_that(_step(open, Vector2i(3, 1), Vector2i(0, 0), blocked)).is_equal(Vector2i(3, 0))


func test_step_toward_stays_when_blocked_and_aligned() -> void:
	var layout := _layout(["#.#.", "...."])
	assert_that(_step(layout, Vector2i(3, 0), Vector2i(1, 0))).is_equal(Vector2i(3, 0))
	var open := _layout(["...."])
	var blocked := [Vector2i(2, 0)]
	assert_that(_step(open, Vector2i(3, 0), Vector2i(0, 0), blocked)).is_equal(Vector2i(3, 0))


func test_step_toward_stays_on_the_target() -> void:
	var layout := _layout(["..."])
	assert_that(_step(layout, Vector2i(1, 0), Vector2i(1, 0))).is_equal(Vector2i(1, 0))


func test_choose_equals_step_toward_with_the_player_as_target() -> void:
	var rows: Array[String] = ["######", "#..#.#", "#.#..#", "#....#", "######"]
	for player_y in 5:
		for player_x in 6:
			for enemy_y in 5:
				for enemy_x in 6:
					var player := Vector2i(player_x, player_y)
					var enemy := Vector2i(enemy_x, enemy_y)
					if rows[player_y][player_x] != "." or rows[enemy_y][enemy_x] != ".":
						continue
					if player == enemy:
						continue
					var grid := rows.duplicate()
					grid[player_y] = _set_char(grid[player_y], player_x, "@")
					grid[enemy_y] = _set_char(grid[enemy_y], enemy_x, "E")
					var layout := MapLayoutParser.parse(PackedStringArray(grid)).layout
					var state := GameState.initial(layout)
					var expected := _step(layout, enemy, player, [player, enemy])
					assert_that(EnemyStep.choose(layout, state, 0)).is_equal(expected)
