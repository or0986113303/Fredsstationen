extends GdUnitTestSuite
## Headless scene tests of the fog in the world demo: cell states, hidden enemies and selection
## (FR-004, FR-005; User Story 1 scenarios 4-6;
## specs/005-field-of-view/contracts/view-and-input.md).

const DEMO_SCENE := "res://scenes/demo/world_demo.tscn"
const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")
const NO_CELL := Vector2i(-1, -1)
## Player range 3: enemy 0 at (2, 0) is visible, enemy 1 at (8, 0) is not.
const ROWS: Array[String] = ["@.E.....E....."]

var _locale: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")


func after_test() -> void:
	TranslationServer.set_locale(_locale)


func _demo(world: WorldResource) -> WorldDemo:
	var demo := auto_free(load(DEMO_SCENE).instantiate()) as WorldDemo
	demo.world = world
	add_child(demo)
	return demo


func _vision_demo() -> WorldDemo:
	var maps := [F.map(&"a", Vector2i(0, 0), ROWS)]
	return _demo(V.world(maps, V.vision(3, 6), C.fixed(0, 2, 2)))


func _view(demo: WorldDemo) -> MapView:
	return demo.get_node("MapView") as MapView


func test_the_map_view_draws_the_engine_cell_states() -> void:
	var demo := _vision_demo()
	var states := demo.world_engine.cell_states()
	var width := demo.world_engine.world.map_size.x
	for x in width:
		assert_int(_view(demo).cell_state(Vector2i(x, 0))).is_equal(states[x])
	assert_int(_view(demo).cell_state(Vector2i(0, 0))).is_equal(2)
	assert_int(_view(demo).cell_state(Vector2i(13, 0))).is_equal(0)


func test_remembered_cells_show_terrain_without_enemies() -> void:
	var demo := _vision_demo()
	var state := demo.world_engine.state
	state.player = Vector2i(10, 0)
	state.maps[0].enemies[0] = Vector2i(1, 0)
	demo.handle_action(&"wait_turn")
	assert_vector(state.maps[0].enemies[0]).is_equal(Vector2i(2, 0))
	assert_int(_view(demo).cell_state(Vector2i(2, 0))).is_equal(1)
	assert_bool(_view(demo).enemy_drawn(0)).is_false()
	assert_bool(_view(demo).enemy_drawn(1)).is_true()


func test_only_enemies_on_visible_cells_are_drawn() -> void:
	var demo := _vision_demo()
	assert_bool(_view(demo).enemy_drawn(0)).is_true()
	assert_bool(_view(demo).enemy_drawn(1)).is_false()


func test_the_cycle_key_finds_only_visible_enemies() -> void:
	var demo := _vision_demo()
	demo.handle_action(&"target_next")
	assert_int(demo.targeting.selected).is_equal(0)
	demo.handle_action(&"target_next")
	assert_int(demo.targeting.selected).is_equal(0)


func test_a_click_on_a_hidden_enemy_clears_the_selection() -> void:
	var demo := _vision_demo()
	demo.handle_click(Vector2i(2, 0))
	assert_int(demo.targeting.selected).is_equal(0)
	demo.handle_click(Vector2i(8, 0))
	assert_int(demo.targeting.selected).is_equal(Targeting.NONE)
	assert_that(_view(demo).marked).is_equal(NO_CELL)


func test_a_selected_enemy_that_leaves_the_view_is_deselected_after_the_turn() -> void:
	var demo := _vision_demo()
	demo.handle_click(Vector2i(2, 0))
	demo.world_engine.state.maps[0].enemies[0] = Vector2i(13, 0)
	demo.handle_action(&"wait_turn")
	assert_int(demo.targeting.selected).is_equal(Targeting.NONE)
	assert_that(_view(demo).marked).is_equal(NO_CELL)


func test_an_invalid_sight_range_shows_the_data_error_instead_of_the_map() -> void:
	var maps := [F.map(&"a", Vector2i(0, 0), ROWS)]
	var demo := _demo(V.world(maps, V.vision(0, 6), C.fixed(0, 2, 2)))
	assert_object(demo.world_engine).is_null()
	assert_bool((demo.get_node("Hud/ErrorLabel") as Label).visible).is_true()
	assert_bool(_view(demo).visible).is_false()


func test_a_world_without_vision_draws_every_cell_as_visible() -> void:
	var world := F.world([F.map(&"a", Vector2i(0, 0), ROWS)])
	world.combat = C.fixed(0, 2, 2)
	var demo := _demo(world)
	assert_int(_view(demo).cell_state(Vector2i(13, 0))).is_equal(2)
	assert_bool(_view(demo).enemy_drawn(1)).is_true()
