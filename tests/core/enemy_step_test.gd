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
