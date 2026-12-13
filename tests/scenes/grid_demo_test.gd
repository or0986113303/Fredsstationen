extends GdUnitTestSuite
## Headless scene tests of the demo (scenes/demo/grid_demo.tscn): input map, action handler,
## HUD and the input path of specs/001-grid-turn-movement/contracts/input-and-hud.md.

const DEMO_SCENE := "res://scenes/demo/grid_demo.tscn"
const MOVE_ACTIONS: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right"]
const OTHER_ACTIONS: Array[StringName] = [&"wait_turn", &"restart"]

var _locale: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")


func after_test() -> void:
	for action: StringName in MOVE_ACTIONS + OTHER_ACTIONS:
		Input.action_release(action)
	TranslationServer.set_locale(_locale)


## Instantiates the demo with the given map rows (or its own map) and adds it to the tree.
func _demo(rows: Array[String] = []) -> GridDemo:
	var demo := auto_free(load(DEMO_SCENE).instantiate()) as GridDemo
	if not rows.is_empty():
		var map := MapLayoutResource.new()
		map.rows = PackedStringArray(rows)
		demo.map = map
	add_child(demo)
	return demo


func _turn_text(demo: GridDemo) -> String:
	return (demo.get_node("Hud/TurnLabel") as Label).text


func _pressed(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _keys(action: StringName) -> Array[int]:
	var keys: Array[int] = []
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			keys.append((event as InputEventKey).physical_keycode)
	keys.sort()
	return keys


func test_every_action_has_its_keys() -> void:
	var expected := {
		&"move_up": [KEY_W, KEY_UP],
		&"move_down": [KEY_S, KEY_DOWN],
		&"move_left": [KEY_A, KEY_LEFT],
		&"move_right": [KEY_D, KEY_RIGHT],
		&"wait_turn": [KEY_SPACE, KEY_PERIOD],
		&"restart": [KEY_R],
	}
	for action: StringName in expected:
		assert_bool(InputMap.has_action(action)).is_true()
		var keys: Array = expected[action]
		keys.sort()
		assert_array(_keys(action)).is_equal(keys)


func test_demo_starts_at_turn_zero() -> void:
	var demo := _demo()
	assert_object(demo.turn_engine).is_not_null()
	assert_int(demo.turn_engine.state.turn).is_equal(0)
	assert_str(_turn_text(demo)).is_equal("Turn: 0")


func test_move_updates_state_and_hud_before_returning() -> void:
	var demo := _demo(["#####", "#@..#", "#####"])
	assert_bool(demo.handle_action(&"move_right")).is_true()
	assert_that(demo.turn_engine.state.player).is_equal(Vector2i(2, 1))
	assert_str(_turn_text(demo)).is_equal("Turn: 1")


func test_blocked_move_returns_false() -> void:
	var demo := _demo(["#####", "#@..#", "#####"])
	assert_bool(demo.handle_action(&"move_up")).is_false()
	assert_str(_turn_text(demo)).is_equal("Turn: 0")


func test_turn_counter_in_traditional_chinese() -> void:
	TranslationServer.set_locale("zh_TW")
	var demo := _demo(["#####", "#@..#", "#####"])
	# "Turn: {turn}" in zh_TW, built from code points so the file stays ASCII.
	var prefix := String.chr(0x56DE) + String.chr(0x5408) + String.chr(0xFF1A)
	assert_str(_turn_text(demo)).is_equal(prefix + "0")
	demo.handle_action(&"move_right")
	assert_str(_turn_text(demo)).is_equal(prefix + "1")


func test_invalid_map_shows_the_error() -> void:
	var demo := _demo(["#.#"])
	assert_object(demo.turn_engine).is_null()
	assert_bool((demo.get_node("Hud/ErrorLabel") as Label).visible).is_true()
	assert_bool((demo.get_node("MapView") as Node2D).visible).is_false()
	assert_bool(demo.handle_action(&"move_right")).is_false()


func test_two_moves_in_one_frame_move_once() -> void:
	var demo := _demo(["#####", "#@..#", "#...#", "#####"])
	demo._unhandled_input(_pressed(&"move_right"))
	demo._unhandled_input(_pressed(&"move_down"))
	demo._process(0.0)
	assert_that(demo.turn_engine.state.player).is_equal(Vector2i(2, 1))
	assert_int(demo.turn_engine.state.turn).is_equal(1)
	demo._process(0.0)
	assert_int(demo.turn_engine.state.turn).is_equal(1)


func test_echo_event_is_ignored() -> void:
	var demo := _demo(["#####", "#@..#", "#####"])
	var echo := InputEventKey.new()
	echo.physical_keycode = KEY_D
	echo.pressed = true
	echo.echo = true
	demo._unhandled_input(echo)
	demo._process(0.0)
	assert_int(demo.turn_engine.state.turn).is_equal(0)


func test_held_move_repeats_after_the_delay() -> void:
	var demo := _demo(["@........."])
	Input.action_press(&"move_right")
	demo._unhandled_input(_pressed(&"move_right"))
	demo._process(0.0)
	assert_int(demo.turn_engine.state.turn).is_equal(1)
	demo._process(0.1)
	demo._process(0.1)
	assert_int(demo.turn_engine.state.turn).is_equal(1)
	demo._process(0.06)  # 0.26 s held: past the 0.25 s delay
	assert_int(demo.turn_engine.state.turn).is_equal(2)
	demo._process(0.1)  # 0.36 s: before 0.25 + 0.12
	assert_int(demo.turn_engine.state.turn).is_equal(2)
	demo._process(0.02)  # 0.38 s
	assert_int(demo.turn_engine.state.turn).is_equal(3)
	demo._process(0.12)  # 0.50 s: past 0.25 + 2 * 0.12
	assert_int(demo.turn_engine.state.turn).is_equal(4)
	Input.action_release(&"move_right")
	demo._process(0.5)
	assert_int(demo.turn_engine.state.turn).is_equal(4)
	assert_that(demo.turn_engine.state.player).is_equal(Vector2i(4, 0))


func test_wait_advances_the_counter() -> void:
	var demo := _demo(["#####", "#@..#", "#...E", "#####"])
	assert_bool(demo.handle_action(&"wait_turn")).is_true()
	assert_that(demo.turn_engine.state.player).is_equal(Vector2i(1, 1))
	assert_str(_turn_text(demo)).is_equal("Turn: 1")


func test_restart_shows_the_start() -> void:
	var demo := _demo(["#####", "#@..#", "#...E", "#####"])
	demo.handle_action(&"move_right")
	demo.handle_action(&"wait_turn")
	assert_bool(demo.handle_action(&"restart")).is_true()
	assert_that(demo.turn_engine.state.player).is_equal(Vector2i(1, 1))
	assert_array(demo.turn_engine.state.enemies).is_equal(demo.turn_engine.layout.enemy_starts)
	assert_str(_turn_text(demo)).is_equal("Turn: 0")


func test_wait_and_restart_do_not_repeat_when_held() -> void:
	var demo := _demo(["@........E"])
	Input.action_press(&"wait_turn")
	demo._unhandled_input(_pressed(&"wait_turn"))
	demo._process(0.0)
	for i in 4:
		demo._process(0.3)
	assert_int(demo.turn_engine.state.turn).is_equal(1)
	Input.action_press(&"restart")
	demo._unhandled_input(_pressed(&"restart"))
	demo._process(0.0)
	demo.handle_action(&"move_right")
	for i in 4:
		demo._process(0.3)
	assert_int(demo.turn_engine.state.turn).is_equal(1)
	assert_that(demo.turn_engine.state.player).is_equal(Vector2i(1, 0))
