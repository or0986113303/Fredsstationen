extends GdUnitTestSuite
## Timing of the enemies' part (specs/006-enemy-ai/spec.md SC-004, research.md R15): a 40 x 22 map
## with walls and 12 enemies (4 wandering, 4 chasing, 4 flee-minded), 110 waits, the last 100 timed;
## the median wait must stay under 5 ms. The threshold is never raised (Constitution III).

const F := preload("res://tests/core/world_fixtures.gd")
const B := preload("res://tests/core/behavior_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")

const WIDTH := 40
const HEIGHT := 22
const WARM_UP := 10
const TIMED := 100
const MEDIAN_LIMIT_USEC := 5000
const MIN_TURNS_PER_MODE := 10
const CHASERS: Array[Vector2i] = [
	Vector2i(14, 11), Vector2i(26, 11), Vector2i(20, 5), Vector2i(20, 17)
]
const FLEERS: Array[Vector2i] = [
	Vector2i(16, 8), Vector2i(24, 8), Vector2i(16, 14), Vector2i(24, 14)
]
const WANDERERS: Array[Vector2i] = [
	Vector2i(4, 3), Vector2i(35, 3), Vector2i(4, 18), Vector2i(35, 18)
]


static func _rows() -> Array[String]:
	var grid: Array = []
	for y in HEIGHT:
		var row := []
		for x in WIDTH:
			row.append(".")
		grid.append(row)
	for y in range(3, 19):
		if y != 11:
			grid[y][10] = "#"
			grid[y][30] = "#"
	for x in range(12, 29):
		if x != 20:
			grid[2][x] = "#"
			grid[19][x] = "#"
	grid[11][20] = "@"
	for cell in CHASERS:
		grid[cell.y][cell.x] = "E"
	for cell in FLEERS:
		grid[cell.y][cell.x] = "B"
	for cell in WANDERERS:
		grid[cell.y][cell.x] = "S"
	var rows: Array[String] = []
	for row in grid:
		rows.append("".join(PackedStringArray(row)))
	return rows


static func _engine() -> WorldEngine:
	var combat := B.demo_kinds()
	combat.player.max_health = 1000000
	combat.enemy_kinds[0].personality = &"steadfast"
	combat.enemy_kinds[1].initiative = &"high"
	combat.enemy_kinds[1].personality = &"timid"
	var maps := [F.map(&"field", Vector2i(0, 0), _rows())]
	return B.engine(maps, B.behavior(6, 1, 2, 20261215), combat, V.vision(8, 6))


func test_the_median_wait_stays_under_five_milliseconds() -> void:
	var engine := _engine()
	assert_int(engine.state.enemy_count()).is_equal(12)
	for turn in WARM_UP:
		assert_bool(engine.wait()).is_true()
	var times: Array[int] = []
	var turns_with := {}
	for turn in TIMED:
		var turn_before := engine.state.turn
		var start := Time.get_ticks_usec()
		var waited := engine.wait()
		times.append(Time.get_ticks_usec() - start)
		assert_bool(waited).is_true()
		assert_int(engine.state.turn).is_equal(turn_before + 1)
		var modes := {}
		for mode in engine.state.maps[0].modes:
			modes[mode] = true
		for mode in modes:
			turns_with[mode] = turns_with.get(mode, 0) + 1
	times.sort()
	var median := (times[TIMED / 2 - 1] + times[TIMED / 2]) / 2
	prints("[performance] median wait %d usec over %d turns" % [median, TIMED])
	for mode in [
		EnemyBehavior.Mode.WANDERING, EnemyBehavior.Mode.CHASING, EnemyBehavior.Mode.FLEEING
	]:
		assert_int(turns_with.get(mode, 0)).is_greater_equal(MIN_TURNS_PER_MODE)
	assert_int(median).is_less(MEDIAN_LIMIT_USEC)
