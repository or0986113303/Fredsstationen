extends GdUnitTestSuite
## Field-of-view timing on the largest map (SC-005; research.md R11; tasks.md T032). The engine
## plays the turns; the test then times the vision work of each turn again from the recorded
## cells, so no timing code lives in scripts/core/.

const V := preload("res://tests/core/vision_fixtures.gd")
const PLAYER_RANGE := 8
const ENEMY_RANGE := 6
const TURNS := 110
const WARM_UP := 10
const LIMIT_USEC := 5000
const PLAYER := Vector2i(20, 11)
## The enemy that starts out of sight with a remembered cell next to the player.
const ROAMER := Vector2i(5, 11)
const ENEMIES: Array[Vector2i] = [
	ROAMER,
	Vector2i(20, 5),
	Vector2i(26, 11),
	Vector2i(14, 14),
	Vector2i(27, 16),
	Vector2i(33, 4),
	Vector2i(2, 2),
	Vector2i(38, 20),
	Vector2i(10, 20),
	Vector2i(30, 1),
	Vector2i(1, 15),
	Vector2i(35, 13),
]


## 40 x 22 rows: wall pillars where x % 7 == 3 and y % 5 == 2, the player and the enemies.
func _rows() -> Array[String]:
	var rows: Array[String] = []
	for y in MapLayoutParser.MAX_HEIGHT:
		var row := ""
		for x in MapLayoutParser.MAX_WIDTH:
			var cell := Vector2i(x, y)
			if cell == PLAYER:
				row += "@"
			elif ENEMIES.has(cell):
				row += "E"
			elif x % 7 == 3 and y % 5 == 2:
				row += "#"
			else:
				row += "."
		rows.append(row)
	return rows


func test_the_vision_work_of_a_turn_takes_under_five_milliseconds() -> void:
	var engine := V.single(_rows(), V.vision(PLAYER_RANGE, ENEMY_RANGE))
	var layout := engine.world.maps[0].layout
	var map_state := engine.state.maps[0]
	assert_int(map_state.enemies.size()).is_equal(12)
	map_state.last_known[map_state.enemies.find(ROAMER)] = PLAYER + Vector2i.LEFT
	var crossed := false
	var samples: Array[int] = []
	for turn in TURNS:
		var before: Array[Vector2i] = engine.state.maps[0].enemies.duplicate()
		assert_bool(engine.wait()).is_true()
		var player := engine.state.player
		var after := engine.state.maps[0].enemies
		for index in before.size():
			var was_in := Vision.in_range(before[index], player, ENEMY_RANGE)
			if not was_in and Vision.in_range(after[index], player, ENEMY_RANGE):
				crossed = true
		if turn < WARM_UP:
			continue
		var start := Time.get_ticks_usec()
		Vision.visible_cells(layout, player, PLAYER_RANGE)
		for cell in before:
			Vision.sees(layout, cell, player, ENEMY_RANGE)
		samples.append(Time.get_ticks_usec() - start)
	assert_bool(crossed).is_true()
	samples.sort()
	var median := samples[int(samples.size() / 2.0)]
	print("vision work per turn: median %d usec over %d turns" % [median, samples.size()])
	assert_int(median).is_less(LIMIT_USEC)
