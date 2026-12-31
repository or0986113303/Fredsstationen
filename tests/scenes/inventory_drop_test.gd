extends GdUnitTestSuite
## C01: the displayed gear drop quantity must match the committed transfer.

const DEMO := preload("res://scenes/demo/world_demo.tscn")
const COAT := &"padded_jacket"


func test_show_selected_quantity_before_dropping_two_identical_jackets() -> void:
	var demo := auto_free(DEMO.instantiate()) as WorldDemo
	demo.world = demo.world.duplicate_deep() as WorldResource
	demo.world.starting_loadout = [{"item": "padded_jacket", "count": 2}]
	add_child(demo)
	var panel := demo.get_node("Hud/InventoryPanel") as InventoryPanel
	var state := demo.world_engine.state
	assert_int(state.inventory.weight()).is_equal(3600)
	demo.handle_action(&"toggle_inventory")
	assert_bool(panel.has_method("gear_drop_hint")).is_true()
	if not panel.has_method("gear_drop_hint"):
		return
	assert_str(panel.call("gear_drop_hint")).contains("1 / 2")
	demo.handle_action(&"move_right")
	assert_str(panel.call("gear_drop_hint")).contains("2 / 2")
	assert_int(state.turn).is_zero()
	assert_bool(demo.handle_action(&"ui_accept")).is_true()
	assert_int(state.turn).is_equal(1)
	assert_array(state.inventory.pack).is_empty()
	var pile: Array = state.inventory.ground[Vector3i(2, 2, 0)]
	assert_int(InventoryState.totals(pile)[COAT]).is_equal(2)
	assert_str(panel.call("gear_drop_hint")).is_empty()
