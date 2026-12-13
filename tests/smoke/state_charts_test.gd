extends GdUnitTestSuite
## Smoke test of the Godot State Charts plugin (addons/godot_state_charts): a chart enters its
## initial state and an event takes a transition.


func _build_chart() -> StateChart:
	var chart := StateChart.new()
	var root := CompoundState.new()
	root.name = "Root"
	var idle := AtomicState.new()
	idle.name = "Idle"
	var walk := AtomicState.new()
	walk.name = "Walk"
	var to_walk := Transition.new()
	to_walk.name = "ToWalk"
	to_walk.event = &"walk"
	to_walk.to = NodePath("../../Walk")
	idle.add_child(to_walk)
	root.add_child(idle)
	root.add_child(walk)
	root.initial_state = NodePath("Idle")
	chart.add_child(root)
	return chart


func test_chart_enters_initial_state_and_takes_a_transition() -> void:
	var chart: StateChart = auto_free(_build_chart())
	add_child(chart)
	await get_tree().process_frame
	var idle: StateChartState = chart.get_node("Root/Idle")
	var walk: StateChartState = chart.get_node("Root/Walk")
	assert_bool(idle.active).is_true()
	assert_bool(walk.active).is_false()

	chart.send_event(&"walk")
	await get_tree().process_frame
	assert_bool(idle.active).is_false()
	assert_bool(walk.active).is_true()
