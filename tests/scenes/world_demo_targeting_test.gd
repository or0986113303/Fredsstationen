extends GdUnitTestSuite
## Headless scene tests of the shared selection in the world demo: clicks, the cycle key, the
## outline and when the selection ends (specs/003-turn-based-combat/contracts/input-and-hud.md;
## research.md R13).

const DEMO_SCENE := "res://scenes/demo/world_demo.tscn"
const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
const NO_CELL := Vector2i(-1, -1)
## Player at (0, 0); ids in reading order: (3, 0) 0 behind a wall, (4, 1) 1, (0, 2) 2.
const ROWS: Array[String] = ["@.#E.", "....E", "E...."]

var _locale: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")


func after_test() -> void:
	TranslationServer.set_locale(_locale)


func _demo(maps: Array, resource: CombatResource = null) -> WorldDemo:
	var world := F.world(maps)
	world.combat = resource if resource != null else C.fixed(0, 2, 2)
	var demo := auto_free(load(DEMO_SCENE).instantiate()) as WorldDemo
	demo.world = world
	add_child(demo)
	return demo


func _one_map() -> WorldDemo:
	return _demo([F.map(&"a", Vector2i(0, 0), ROWS)])


func _text(demo: WorldDemo, label: String) -> String:
	return (demo.get_node("Hud/%s" % label) as Label).text


func _marked(demo: WorldDemo) -> Vector2i:
	return (demo.get_node("MapView") as MapView).marked


func _turn(demo: WorldDemo) -> int:
	return demo.world_engine.state.turn


func test_a_click_on_an_enemy_selects_it_and_draws_the_outline() -> void:
	var demo := _one_map()
	assert_bool(demo.handle_click(Vector2i(4, 1))).is_false()
	assert_int(demo.targeting.selected).is_equal(1)
	assert_that(_marked(demo)).is_equal(Vector2i(4, 1))
	assert_int(_turn(demo)).is_equal(0)


func test_any_enemy_can_be_selected_also_behind_a_wall() -> void:
	var demo := _one_map()
	demo.handle_click(Vector2i(3, 0))
	assert_int(demo.targeting.selected).is_equal(0)
	assert_that(_marked(demo)).is_equal(Vector2i(3, 0))


func test_clicks_change_keep_or_clear_the_selection() -> void:
	var demo := _one_map()
	demo.handle_click(Vector2i(4, 1))
	demo.handle_click(Vector2i(0, 2))
	assert_int(demo.targeting.selected).is_equal(2)
	demo.handle_click(Vector2i(0, 2))
	assert_int(demo.targeting.selected).is_equal(2)
	for cell: Vector2i in [Vector2i(1, 0), Vector2i(2, 0), NO_CELL]:
		demo.handle_click(Vector2i(0, 2))
		assert_bool(demo.handle_click(cell)).is_false()
		assert_int(demo.targeting.selected).is_equal(Targeting.NONE)
		assert_that(_marked(demo)).is_equal(NO_CELL)
	assert_int(_turn(demo)).is_equal(0)


## Spec 006 (research.md R13): enemy 0 now walks around its wall to (3, 1), which holds enemy 1
## in place, so the moving enemy 2 is the one followed.
func test_the_outline_follows_the_selected_enemy() -> void:
	var demo := _one_map()
	demo.handle_click(Vector2i(0, 2))
	assert_bool(demo.handle_action(&"wait_turn")).is_true()
	var cell := demo.world_engine.enemy_cell(2)
	assert_that(cell).is_not_equal(Vector2i(0, 2))
	assert_int(demo.targeting.selected).is_equal(2)
	assert_that(_marked(demo)).is_equal(cell)


func test_the_selection_ends_when_its_enemy_is_defeated() -> void:
	var demo := _demo(
		[F.map(&"a", Vector2i(0, 0), ["@E...", ".....", "....E"])], C.fixed(100, 6, 2)
	)
	demo.handle_click(Vector2i(1, 0))
	demo.handle_action(&"attack_melee")
	assert_int(demo.targeting.selected).is_equal(Targeting.NONE)
	assert_that(_marked(demo)).is_equal(NO_CELL)


func test_the_selection_ends_when_the_player_changes_map() -> void:
	var demo := _demo(
		[
			F.map(&"a", Vector2i(0, 0), ["E...@", ".....", "....."]),
			F.map(&"b", Vector2i(1, 0), [".....", ".....", "....."]),
		]
	)
	demo.handle_click(Vector2i(0, 0))
	assert_bool(demo.handle_action(&"move_right")).is_true()
	assert_int(demo.world_engine.state.current_map).is_equal(1)
	assert_int(demo.targeting.selected).is_equal(Targeting.NONE)
	assert_that(_marked(demo)).is_equal(NO_CELL)


func test_the_selection_ends_on_a_map_change_even_when_its_enemy_follows_at_once() -> void:
	var demo := _demo(
		[
			F.map(&"a", Vector2i(0, 0), ["....E", "....@", "....."]),
			F.map(&"b", Vector2i(1, 0), [".....", ".....", "....."]),
		]
	)
	demo.handle_click(Vector2i(4, 0))
	assert_bool(demo.handle_action(&"move_right")).is_true()
	# The selected enemy stood on the crossed edge and arrived on map b in the same turn.
	assert_that(demo.world_engine.enemy_cell(0)).is_not_equal(NO_CELL)
	assert_int(demo.targeting.selected).is_equal(Targeting.NONE)
	assert_that(_marked(demo)).is_equal(NO_CELL)


func test_restart_clears_the_selection_and_keeps_the_switch() -> void:
	var demo := _one_map()
	demo.handle_action(&"toggle_auto_target")
	demo.handle_click(Vector2i(4, 1))
	assert_bool(demo.handle_action(&"restart")).is_true()
	assert_int(demo.targeting.selected).is_equal(Targeting.NONE)
	assert_that(_marked(demo)).is_equal(NO_CELL)
	assert_str(_text(demo, "AutoTargetLabel")).is_equal("Auto-target [T]: on")


func test_the_cycle_key_selects_the_nearest_then_the_next() -> void:
	var demo := _one_map()
	for expected: int in [2, 0, 1, 2]:
		assert_bool(demo.handle_action(&"target_next")).is_false()
		assert_int(demo.targeting.selected).is_equal(expected)
		assert_that(_marked(demo)).is_equal(demo.world_engine.enemy_cell(expected))
	assert_int(_turn(demo)).is_equal(0)


func test_the_switch_changes_the_label_and_keeps_the_selection() -> void:
	var demo := _one_map()
	demo.handle_click(Vector2i(4, 1))
	assert_bool(demo.handle_action(&"toggle_auto_target")).is_false()
	assert_str(_text(demo, "AutoTargetLabel")).is_equal("Auto-target [T]: on")
	demo.handle_action(&"toggle_auto_target")
	assert_str(_text(demo, "AutoTargetLabel")).is_equal("Auto-target [T]: off")
	assert_int(demo.targeting.selected).is_equal(1)
	assert_that(_marked(demo)).is_equal(Vector2i(4, 1))


func test_cell_at_maps_positions_to_cells() -> void:
	var view := _one_map().get_node("MapView") as MapView
	assert_that(view.cell_at(Vector2(0, 0))).is_equal(Vector2i(0, 0))
	assert_that(view.cell_at(Vector2(17, 33))).is_equal(Vector2i(1, 2))
	assert_that(view.cell_at(Vector2(79.5, 47.9))).is_equal(Vector2i(4, 2))
	for outside: Vector2 in [Vector2(-0.5, 4), Vector2(4, -1), Vector2(80, 0), Vector2(0, 48)]:
		assert_that(view.cell_at(outside)).is_equal(NO_CELL)
