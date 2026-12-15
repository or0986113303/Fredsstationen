extends GdUnitTestSuite
## The player's view and the per-map memory in WorldEngine (FR-001, FR-003; User Story 1 scenarios
## 1-3, 7, 8; specs/005-field-of-view/contracts/vision-engine.md, research.md R8, design review
## C01).

const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")
const VISIBLE := 2
const REMEMBERED := 1
const UNKNOWN := 0
## 10 x 3, a wall column at x = 5 in the first two rows.
const ROWS: Array[String] = ["@....#....", ".....#....", ".........."]


static func _state_at(engine: WorldEngine, cell: Vector2i) -> int:
	var width := engine.world.map_size.x
	return engine.cell_states()[cell.y * width + cell.x]


static func _engine(rows: Array[String] = ROWS, player_range: int = 2) -> WorldEngine:
	return V.single(rows, V.vision(player_range, 6))


static func _two_maps() -> WorldEngine:
	var maps := [
		F.map(&"a", Vector2i(0, 0), ["..@", "...", "..."]),
		F.map(&"b", Vector2i(1, 0), ["...", "...", "..."]),
	]
	return V.engine(maps, V.vision(1, 6))


func test_the_view_after_construction_is_the_round_area_around_the_start() -> void:
	var engine := _engine()
	assert_array(V.render(engine.world.maps[0].layout, engine.state.visible)).is_equal(
		["ooo..#....", "ooo..#....", "oo........"]
	)
	assert_int(engine.state.maps[0].seen.count(1)).is_equal(8)


func test_every_cell_has_one_of_three_states_and_the_player_is_visible() -> void:
	var engine := _engine()
	engine.try_move(Vector2i.RIGHT)
	engine.try_move(Vector2i.RIGHT)
	engine.try_move(Vector2i.RIGHT)
	assert_int(_state_at(engine, engine.state.player)).is_equal(VISIBLE)
	assert_int(_state_at(engine, Vector2i(0, 0))).is_equal(REMEMBERED)
	assert_int(_state_at(engine, Vector2i(9, 2))).is_equal(UNKNOWN)
	for value in engine.cell_states():
		assert_int(value).is_between(UNKNOWN, VISIBLE)


func test_a_wall_in_range_is_seen_and_the_cells_behind_it_are_not() -> void:
	var engine := _engine(ROWS, 3)
	for step in 3:
		engine.try_move(Vector2i.RIGHT)
	assert_int(_state_at(engine, Vector2i(5, 0))).is_equal(VISIBLE)
	assert_int(_state_at(engine, Vector2i(6, 0))).is_equal(UNKNOWN)


func test_the_view_follows_wait_turns_and_keeps_the_memory() -> void:
	var engine := _engine()
	var before := engine.state.visible.duplicate()
	engine.wait()
	assert_array(Array(engine.state.visible)).is_equal(Array(before))
	assert_int(engine.state.maps[0].seen.count(1)).is_equal(8)


func test_a_crossing_shows_the_new_map_and_keeps_the_old_memory() -> void:
	var engine := _two_maps()
	var seen_a := engine.state.maps[0].seen.count(1)
	engine.try_move(Vector2i.RIGHT)
	assert_int(engine.state.current_map).is_equal(1)
	assert_int(_state_at(engine, Vector2i(0, 0))).is_equal(VISIBLE)
	assert_int(_state_at(engine, Vector2i(2, 2))).is_equal(UNKNOWN)
	assert_int(engine.state.maps[0].seen.count(1)).is_equal(seen_a)
	assert_int(engine.state.maps[1].seen.count(1)).is_greater(0)


func test_returning_to_a_map_shows_its_remembered_cells() -> void:
	var engine := _two_maps()
	engine.try_move(Vector2i.RIGHT)
	engine.try_move(Vector2i.LEFT)
	assert_int(engine.state.current_map).is_equal(0)
	engine.try_move(Vector2i.LEFT)
	engine.try_move(Vector2i.LEFT)
	assert_int(_state_at(engine, Vector2i(2, 0))).is_equal(REMEMBERED)
	assert_int(_state_at(engine, Vector2i(2, 2))).is_equal(UNKNOWN)


func test_reset_forgets_every_map_and_keeps_only_the_start_view() -> void:
	var engine := _two_maps()
	engine.try_move(Vector2i.RIGHT)
	engine.try_move(Vector2i.DOWN)
	engine.reset()
	var fresh := _two_maps()
	assert_bool(engine.state.equals(fresh.state)).is_true()
	assert_int(engine.state.maps[1].seen.count(1)).is_equal(0)


func test_a_fatal_turn_after_a_move_shows_the_view_of_the_final_cell() -> void:
	var engine := V.single(["@.E......."], V.vision(2, 6), C.fixed(100, 1, 100))
	assert_int(_state_at(engine, Vector2i(3, 0))).is_equal(UNKNOWN)
	engine.try_move(Vector2i.RIGHT)
	assert_bool(engine.state.is_defeated()).is_true()
	assert_int(_state_at(engine, Vector2i(3, 0))).is_equal(VISIBLE)
	var frozen := engine.cell_states()
	assert_bool(engine.wait()).is_false()
	assert_array(Array(engine.cell_states())).is_equal(Array(frozen))


func test_a_fatal_turn_after_a_crossing_shows_the_destination_view() -> void:
	var maps := [
		F.map(&"a", Vector2i(0, 0), ["..@", "..."]),
		F.map(&"b", Vector2i(1, 0), [".E.", "..."]),
	]
	var engine := V.engine(maps, V.vision(2, 6), C.fixed(100, 1, 100))
	engine.try_move(Vector2i.RIGHT)
	assert_bool(engine.state.is_defeated()).is_true()
	assert_int(engine.state.current_map).is_equal(1)
	assert_int(_state_at(engine, Vector2i(2, 0))).is_equal(VISIBLE)
	assert_int(engine.state.maps[1].seen.count(1)).is_greater(0)


func test_cell_states_marks_visible_remembered_and_unknown() -> void:
	var engine := _engine()
	engine.try_move(Vector2i.DOWN)
	engine.try_move(Vector2i.DOWN)
	engine.try_move(Vector2i.RIGHT)
	engine.try_move(Vector2i.RIGHT)
	engine.try_move(Vector2i.RIGHT)
	var counts := {VISIBLE: 0, REMEMBERED: 0, UNKNOWN: 0}
	for value in engine.cell_states():
		counts[value] += 1
	assert_int(counts[VISIBLE]).is_greater(0)
	assert_int(counts[REMEMBERED]).is_greater(0)
	assert_int(counts[UNKNOWN]).is_greater(0)


func test_a_world_without_vision_has_no_cell_states_and_sees_everything() -> void:
	var engine := C.engine([F.map(&"a", Vector2i(0, 0), ROWS)], null)
	assert_int(engine.cell_states().size()).is_equal(0)
	assert_bool(engine.is_visible(Vector2i(9, 2))).is_true()
	assert_int(engine.state.visible.size()).is_equal(0)
