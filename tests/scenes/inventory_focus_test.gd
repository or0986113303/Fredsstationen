extends GdUnitTestSuite
## A committed plan replaces the bag. Resolve the next action against its new rows.

const DEMO := preload("res://scenes/demo/world_demo.tscn")


func _demo() -> WorldDemo:
	var demo := auto_free(DEMO.instantiate()) as WorldDemo
	add_child(demo)
	return demo


func test_removing_the_last_visible_row_selects_the_previous_row() -> void:
	var demo := _demo()
	demo.handle_action(&"move_right")
	demo.handle_action(&"toggle_pickup")
	demo.handle_action(&"move_down")
	assert_bool(demo.handle_action(&"ui_accept")).is_true()
	assert_bool(demo.handle_action(&"ui_accept")).is_true()
	assert_int(demo.world_engine.state.inventory.weight()).is_equal(3000)
	demo.handle_action(&"toggle_inventory")
	demo.handle_action(&"move_down")
	assert_bool(demo.handle_action(&"ui_accept")).is_true()
	assert_bool(demo.handle_action(&"ui_accept")).is_true()
	assert_int(demo.world_engine.state.inventory.weight()).is_zero()


func test_consuming_an_earlier_stack_keeps_focus_on_the_surviving_serial() -> void:
	var demo := _demo()
	demo.handle_action(&"toggle_pickup")
	demo.handle_action(&"move_down")
	for i in 9:
		demo.handle_action(&"move_right")
	assert_bool(demo.handle_action(&"ui_accept")).is_true()
	assert_bool(demo.handle_action(&"ui_accept")).is_true()
	var bag := demo.world_engine.state.inventory
	assert_int(InventoryState.totals(bag.pack).get(&"bandage", 0)).is_equal(11)
	assert_int(bag.weight()).is_equal(550)
