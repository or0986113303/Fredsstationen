extends GdUnitTestSuite
## Headless scene checks of the enemy behavior in the world demo with the shipped data
## (specs/006-enemy-ai/quickstart.md, contracts/view.md).

const DEMO_SCENE := "res://scenes/demo/world_demo.tscn"
const F := preload("res://tests/core/world_fixtures.gd")
const B := preload("res://tests/core/behavior_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")


func _demo(world: WorldResource) -> WorldDemo:
	var demo := auto_free(load(DEMO_SCENE).instantiate()) as WorldDemo
	demo.world = world
	add_child(demo)
	return demo


func _view(demo: WorldDemo) -> MapView:
	return demo.get_node("MapView") as MapView


func test_peaceful_enemies_are_drawn_smaller_until_provoked() -> void:
	var maps := [F.map(&"a", Vector2i(0, 0), ["@E..B"])]
	var combat := B.combat([&"medium", &""], [&"high", &""])
	var demo := _demo(B.world(maps, B.behavior(), combat))
	var view := _view(demo)
	assert_bool(view.enemy_peaceful(0)).is_true()
	assert_bool(view.enemy_peaceful(1)).is_false()
	assert_bool(demo.world_engine.attack(&"melee", Vector2i(1, 0))).is_true()
	assert_bool(view.enemy_peaceful(0)).is_false()


func test_without_the_hostile_argument_every_enemy_is_drawn_as_before() -> void:
	var view := auto_free(MapView.new()) as MapView
	var layout := V.layout(["@E.E"])
	view.show_state(layout, GameState.initial(layout))
	assert_bool(view.enemy_peaceful(0)).is_false()
	assert_bool(view.enemy_peaceful(1)).is_false()
	assert_bool(view.enemy_peaceful(5)).is_false()


func test_an_invalid_behavior_value_shows_the_data_error_instead_of_the_map() -> void:
	var maps := [F.map(&"a", Vector2i(0, 0), ["@E..B"])]
	var demo := _demo(B.world(maps, B.behavior(41), B.combat()))
	assert_object(demo.world_engine).is_null()
	assert_bool((demo.get_node("Hud/ErrorLabel") as Label).visible).is_true()
	assert_bool(_view(demo).visible).is_false()


func test_the_view_has_a_color_for_the_third_kind() -> void:
	var view := auto_free(MapView.new()) as MapView
	assert_int(view.kind_colors.size()).is_greater_equal(3)
	assert_int(view.peaceful_inset).is_greater(view.actor_inset)


func _shipped_demo() -> WorldDemo:
	var demo := auto_free(load(DEMO_SCENE).instantiate()) as WorldDemo
	add_child(demo)
	return demo


func test_the_demo_runs_twenty_waits_on_the_shipped_data() -> void:
	var demo := _shipped_demo()
	assert_object(demo.world_engine).is_not_null()
	var engine := demo.world_engine
	var spent := 0
	for turn in 20:
		if engine.wait():
			spent += 1
		else:
			assert_bool(engine.state.is_defeated()).is_true()
	assert_int(engine.state.turn).is_equal(spent)
	assert_int(engine.state.enemy_count()).is_greater(0)
