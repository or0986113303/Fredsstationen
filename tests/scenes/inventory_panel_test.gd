extends GdUnitTestSuite
## Pack actions in the shipped world, including the real turn and input paths.

const DEMO := preload("res://scenes/demo/world_demo.tscn")
const WORLD := preload("res://data/world/demo_world.tres")
const K := preload("res://tests/core/catalog_fixtures.gd")


func _demo() -> WorldDemo:
	var demo := auto_free(DEMO.instantiate()) as WorldDemo
	add_child(demo)
	return demo


func test_browsing_blocks_world_actions_and_closes_without_a_turn() -> void:
	var demo := _demo()
	var engine := demo.world_engine
	var start := engine.state.player
	demo.handle_action(&"toggle_inventory")
	var panel := demo.get_node_or_null("Hud/InventoryPanel") as Control
	assert_object(panel).is_not_null()
	if panel == null:
		return
	assert_bool(panel.visible).is_true()
	demo.handle_action(&"move_right")
	demo.handle_action(&"wait_turn")
	demo.handle_action(&"toggle_catalog")
	assert_bool(demo.catalog_open()).is_false()
	assert_vector(engine.state.player).is_equal(start)
	assert_int(engine.state.turn).is_zero()
	demo.handle_action(&"cancel")
	assert_bool(panel.visible).is_false()


func test_capacity_and_refusals_are_atomic() -> void:
	var engine := _demo().world_engine
	assert_bool(engine.has_method("transfer")).is_true()
	if not engine.has_method("transfer"):
		return
	var id := &"scrap_metal"
	assert_str(engine.call("transfer", id, 12, true)).is_empty()
	var bag: Variant = engine.state.get("inventory")
	assert_int(bag.weight()).is_equal(3600)
	var rng := engine.state.rng_state
	assert_str(engine.call("transfer", id, 1, true)).is_equal("over_capacity")
	assert_str(engine.call("transfer", id, 13, false)).is_equal("insufficient_stock")
	assert_str(engine.call("transfer", id, 0, false)).is_equal("invalid_quantity")
	assert_int(engine.state.turn).is_equal(1)
	assert_int(engine.state.rng_state).is_equal(rng)
	assert_int(bag.pack[0].count).is_equal(12)
	assert_str(engine.call("transfer", id, 2, false)).is_empty()
	assert_int(engine.state.turn).is_equal(2)
	assert_int(engine.state.get("inventory").weight()).is_equal(3000)


func test_split_merge_restart_and_isolation() -> void:
	var a := _demo().world_engine
	var b := WorldEngine.new(a.world)
	assert_bool(a.has_method("transfer")).is_true()
	if not a.has_method("transfer"):
		return
	assert_str(a.call("transfer", &"bandage", 9, true)).is_empty()
	assert_str(a.call("transfer", &"bandage", 2, true)).is_empty()
	var bag: Variant = a.state.get("inventory")
	assert_int(bag.pack[0].count).is_equal(10)
	assert_int(bag.pack[1].count).is_equal(1)
	assert_str(a.call("transfer", &"bandage", 11, false)).is_empty()
	assert_str(a.call("transfer", &"station_key", 1, true)).is_empty()
	assert_str(a.call("transfer", &"station_key", 1, false)).is_equal("permanent_item")
	assert_int(a.state.turn).is_equal(4)
	assert_int(b.state.get("inventory").weight()).is_zero()
	a.reset()
	assert_int(a.state.get("inventory").weight()).is_zero()
	assert_str(a.call("transfer", &"station_key", 1, true)).is_empty()


func test_catalog_requires_a_positive_limit() -> void:
	var data := K.demo()
	data.player.erase("carry_limit")
	assert_bool(K.parse("missing_limit", data).errors.is_empty()).is_false()
	data.player.carry_limit = 0
	assert_bool(K.parse("zero_limit", data).errors.is_empty()).is_false()
	data.player.carry_limit = 3600
	assert_bool(K.parse("valid_limit", data).errors.is_empty()).is_true()


func test_world_rejects_bad_ground_entries_before_play() -> void:
	var resource := WORLD.duplicate_deep() as WorldResource
	var station := resource.maps[0]
	assert_bool("pickups" in station).is_true()
	if not "pickups" in station:
		return
	for row in [
		["unknown", 1, Vector2i(2, 2)],
		["bandage", 0, Vector2i(2, 2)],
		["bandage", 1.5, Vector2i(2, 2)],
		["bandage", 1, Vector2i.ZERO],
		["bandage", 1, Vector2i(-1, 2)],
	]:
		station.set("pickups", [{"item": row[0], "count": row[1], "cell": row[2]}])
		var path := "user://inventory_invalid.tres"
		assert_int(ResourceSaver.save(resource, path)).is_equal(OK)
		var loaded := (
			ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as WorldResource
		)
		var parsed := WorldParser.parse(loaded)
		assert_object(parsed.world).is_null()
		assert_bool(parsed.errors.is_empty()).is_false()


func test_keyboard_transfer_and_copy() -> void:
	var demo := _demo()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_I
	key.pressed = true
	var input := TurnInput.new()
	assert_bool(input.on_input(key)).is_true()
	demo.handle_action(input.next_action(0))
	assert_bool(demo.handle_action(&"ui_accept")).is_false()
	assert_int(demo.world_engine.state.turn).is_zero()
	key.physical_keycode = KEY_G
	assert_bool(input.on_input(key)).is_true()
	var pickup := input.next_action(0)
	assert_str(str(pickup)).is_equal("toggle_pickup")
	if pickup != &"toggle_pickup":
		return
	assert_bool(demo.handle_action(pickup)).is_false()
	assert_int(demo.world_engine.state.turn).is_zero()
	assert_bool(demo.handle_action(&"ui_accept")).is_true()
	var state := demo.world_engine.state
	var copy := state.duplicate_state()
	assert_bool(copy.equals(state)).is_true()
	copy.get("inventory").pack[0].count += 1
	assert_bool(copy.equals(state)).is_false()
	assert_int(state.get("inventory").pack[0].count).is_equal(1)
	copy = state.duplicate_state()
	copy.get("inventory").next_serial += 1
	assert_bool(copy.equals(state)).is_false()
	demo.handle_action(&"toggle_inventory")
	assert_bool(demo.handle_action(&"ui_accept")).is_true()
	assert_int(state.inventory.weight()).is_zero()
	assert_int(state.turn).is_equal(2)


func test_only_visible_piles_have_markers() -> void:
	var view := _demo().get_node("MapView")
	assert_bool(view.has_method("pile_visible")).is_true()
	if view.has_method("pile_visible"):
		assert_bool(view.call("pile_visible", Vector2i(2, 2))).is_true()
		assert_bool(view.call("pile_visible", Vector2i(15, 2))).is_false()
