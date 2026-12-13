extends GdUnitTestSuite
## Headless scene tests of the world demo (scenes/demo/world_demo.tscn): HUD with the map name,
## crossing drawn in the same frame (specs/002-linked-maps/contracts/input-and-hud.md).

const DEMO_SCENE := "res://scenes/demo/world_demo.tscn"
const F := preload("res://tests/core/world_fixtures.gd")

var _locale: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")


func after_test() -> void:
	TranslationServer.set_locale(_locale)


## Instantiates the demo with the given world (or its own) and adds it to the tree.
func _demo(world: WorldResource = null) -> WorldDemo:
	var demo := auto_free(load(DEMO_SCENE).instantiate()) as WorldDemo
	if world != null:
		demo.world = world
	add_child(demo)
	return demo


## Two maps side by side; the player stands on the right edge of the first one.
func _pair() -> WorldResource:
	var station := F.map(&"station", Vector2i(0, 0), ["..@", "..."])
	station.name_key = "map.demo.station.name"
	var woods := F.map(&"woods", Vector2i(1, 0), ["...", "..."])
	woods.name_key = "map.demo.woods.name"
	return F.world([station, woods])


func _label(demo: WorldDemo, path: String) -> Label:
	return demo.get_node("Hud/%s" % path) as Label


func test_demo_starts_on_the_start_map_at_turn_zero() -> void:
	var demo := _demo()
	assert_object(demo.world_engine).is_not_null()
	assert_str(_label(demo, "TurnLabel").text).is_equal("Turn: 0")
	assert_str(_label(demo, "MapLabel").text).is_equal("Station")


func test_map_name_in_traditional_chinese() -> void:
	TranslationServer.set_locale("zh_TW")
	var demo := _demo(_pair())
	# The zh_TW names of "Station" and "Woods", built from code points so the file stays ASCII.
	assert_str(_label(demo, "MapLabel").text).is_equal(String.chr(0x8ECA) + String.chr(0x7AD9))
	demo.handle_action(&"move_right")
	assert_str(_label(demo, "MapLabel").text).is_equal(String.chr(0x6797) + String.chr(0x5730))


func test_crossing_updates_the_view_and_hud_before_returning() -> void:
	var demo := _demo(_pair())
	assert_bool(demo.handle_action(&"move_right")).is_true()
	assert_str(_label(demo, "MapLabel").text).is_equal("Woods")
	assert_str(_label(demo, "TurnLabel").text).is_equal("Turn: 1")
	var view := demo.get_node("MapView") as MapView
	assert_object(view._layout).is_same(demo.world_engine.world.maps[1].layout)
	assert_that(view._state.player).is_equal(Vector2i(0, 0))


func test_refused_crossing_changes_nothing() -> void:
	var demo := _demo(_pair())
	assert_bool(demo.handle_action(&"move_up")).is_false()
	assert_str(_label(demo, "MapLabel").text).is_equal("Station")
	assert_str(_label(demo, "TurnLabel").text).is_equal("Turn: 0")


func test_restart_after_a_crossing_shows_the_start_map_at_turn_zero() -> void:
	var demo := _demo(_pair())
	demo.handle_action(&"move_right")
	demo.handle_action(&"wait_turn")
	assert_bool(demo.handle_action(&"restart")).is_true()
	assert_str(_label(demo, "MapLabel").text).is_equal("Station")
	assert_str(_label(demo, "TurnLabel").text).is_equal("Turn: 0")
	var view := demo.get_node("MapView") as MapView
	assert_object(view._layout).is_same(demo.world_engine.world.maps[0].layout)
	assert_that(view._state.player).is_equal(Vector2i(2, 0))


func test_invalid_world_shows_the_error_and_hides_the_map() -> void:
	# Two maps on one grid cell: an error, whatever the maps hold.
	var demo := _demo(
		F.world([F.map(&"a", Vector2i(0, 0), F.START), F.map(&"b", Vector2i(0, 0), F.OPEN)])
	)
	assert_object(demo.world_engine).is_null()
	assert_bool(_label(demo, "ErrorLabel").visible).is_true()
	assert_bool((demo.get_node("MapView") as MapView).visible).is_false()
	assert_bool(_label(demo, "TurnLabel").visible).is_false()
	assert_bool(_label(demo, "MapLabel").visible).is_false()
	assert_bool(demo.handle_action(&"move_right")).is_false()


func test_input_path_applies_one_action_per_frame() -> void:
	var demo := _demo(_pair())
	var event := InputEventAction.new()
	event.action = &"move_right"
	event.pressed = true
	demo._unhandled_input(event)
	demo._unhandled_input(event)
	demo._process(0.0)
	assert_int(demo.world_engine.state.turn).is_equal(1)
	assert_int(demo.world_engine.state.current_map).is_equal(1)
