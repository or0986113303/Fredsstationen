extends GdUnitTestSuite
## Tests of TurnInput, the input path shared by the demos
## (specs/002-linked-maps/contracts/input-and-hud.md "Input").

const ACTIONS: Array[StringName] = [
	&"move_up", &"move_down", &"move_left", &"move_right", &"wait_turn", &"restart"
]


func after_test() -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)


func _pressed(action: StringName, echo: bool = false) -> InputEvent:
	if echo:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_RIGHT
		key.pressed = true
		key.echo = true
		return key
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func test_first_action_in_a_frame_wins() -> void:
	var input := TurnInput.new()
	assert_bool(input.on_input(_pressed(&"move_right"))).is_true()
	assert_bool(input.on_input(_pressed(&"move_down"))).is_true()
	assert_that(input.next_action(0.0)).is_equal(&"move_right")
	assert_that(input.next_action(0.0)).is_equal(TurnInput.NO_ACTION)


func test_echo_events_are_ignored() -> void:
	var input := TurnInput.new()
	assert_bool(input.on_input(_pressed(&"move_right", true))).is_false()
	assert_that(input.next_action(0.0)).is_equal(TurnInput.NO_ACTION)


func test_other_events_are_not_actions() -> void:
	var input := TurnInput.new()
	var motion := InputEventMouseMotion.new()
	assert_bool(input.on_input(motion)).is_false()
	var released := InputEventAction.new()
	released.action = &"move_left"
	released.pressed = false
	assert_bool(input.on_input(released)).is_false()
	assert_that(input.next_action(0.0)).is_equal(TurnInput.NO_ACTION)


func test_held_move_repeats_after_the_delay_then_every_interval() -> void:
	var input := TurnInput.new()
	Input.action_press(&"move_right")
	input.on_input(_pressed(&"move_right"))
	assert_that(input.next_action(0.0)).is_equal(&"move_right")
	assert_that(input.next_action(0.2)).is_equal(TurnInput.NO_ACTION)
	assert_that(input.next_action(0.06)).is_equal(&"move_right")  # 0.26 s
	assert_that(input.next_action(0.1)).is_equal(TurnInput.NO_ACTION)  # 0.36 s
	assert_that(input.next_action(0.02)).is_equal(&"move_right")  # 0.38 s
	Input.action_release(&"move_right")
	assert_that(input.next_action(0.5)).is_equal(TurnInput.NO_ACTION)
	assert_that(input.next_action(0.5)).is_equal(TurnInput.NO_ACTION)


func test_repeat_timing_is_configurable() -> void:
	var input := TurnInput.new()
	input.repeat_delay = 0.5
	input.repeat_interval = 0.1
	Input.action_press(&"move_up")
	input.on_input(_pressed(&"move_up"))
	assert_that(input.next_action(0.0)).is_equal(&"move_up")
	assert_that(input.next_action(0.4)).is_equal(TurnInput.NO_ACTION)
	assert_that(input.next_action(0.1)).is_equal(&"move_up")
	assert_that(input.next_action(0.1)).is_equal(&"move_up")


func test_wait_and_restart_never_repeat() -> void:
	for action: StringName in [&"wait_turn", &"restart"]:
		var input := TurnInput.new()
		Input.action_press(action)
		input.on_input(_pressed(action))
		assert_that(input.next_action(0.0)).is_equal(action)
		for step in 5:
			assert_that(input.next_action(0.3)).is_equal(TurnInput.NO_ACTION)
		Input.action_release(action)
