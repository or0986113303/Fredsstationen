extends GdUnitTestSuite
## Spec 008: real input, a controlled two-map journey and the fatal-turn boundary.

const DEMO := preload("res://scenes/demo/world_demo.tscn")
const F := preload("res://tests/core/world_fixtures.gd")
const K := preload("res://tests/core/catalog_fixtures.gd")
const PIPE := &"iron_pipe"
const COAT := &"padded_jacket"
const SWEEP := &"pipe_sweep"


func _demo(resource: WorldResource = null) -> WorldDemo:
	var demo := auto_free(DEMO.instantiate()) as WorldDemo
	if resource != null:
		demo.world = resource
	add_child(demo)
	return demo


func _key(demo: WorldDemo, code: Key) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.keycode = code
	key.pressed = true
	demo._unhandled_input(key)
	demo._process(0)


func _catalog_key(demo: WorldDemo, expected: String) -> void:
	var saved := demo.world_engine.state.duplicate_state()
	_key(demo, KEY_C)
	var screen := demo.get_node("Hud/CatalogScreen") as CatalogScreen
	var catalog := demo.world_engine.world.catalog
	screen.select_index(catalog.items.size() + 2 + catalog.skills.find(catalog.skill(SWEEP)))
	assert_object(screen.selected_entry).is_same(catalog.skill(SWEEP))
	var label := screen.get_node_or_null("Shortcut") as Label
	assert_object(label).is_not_null()
	if label != null:
		assert_str(label.text).is_equal(expected)
	_key(demo, KEY_ESCAPE)
	assert_bool(demo.world_engine.state.equals(saved)).is_true()


func test_station_keyboard_journey_and_catalog() -> void:
	var demo := _demo()
	var e := demo.world_engine
	var start := e.state.duplicate_state()
	var hud := demo.get_node("Hud/SkillList") as Label
	for key: Key in [KEY_D, KEY_G, KEY_ENTER, KEY_ENTER, KEY_I, KEY_Q, KEY_UP, KEY_Q, KEY_ESCAPE]:
		_key(demo, key)
	assert_int(e.state.turn).is_equal(5)
	assert_that(e.state.inventory.weapon_id).is_equal(PIPE)
	assert_that(e.state.inventory.armor_id).is_equal(COAT)
	assert_int(e.state.inventory.weight()).is_equal(3000)
	assert_bool(tr("skill.pipe_sweep.name") in hud.text).is_true()
	_catalog_key(demo, "[4]")
	for step in 3:
		_key(demo, KEY_S)
	for step in 45:
		if e.state.current_map != 0 or e.state.is_defeated():
			break
		var adjacent := e.enemy_ids(&"melee")
		if adjacent.is_empty():
			_key(demo, KEY_D)
		else:
			demo.handle_click(e.enemy_cell(adjacent[0]))
			_key(
				demo,
				KEY_4 if e.skills.remaining(&"skill_4") == 0 and e.state.stamina >= 5 else KEY_F
			)
	assert_int(e.state.current_map).is_equal(1)
	assert_int(e.state.inventory.weight()).is_equal(3000)
	_catalog_key(demo, "[4]")
	for key: Key in [KEY_I, KEY_Q, KEY_ESCAPE]:
		_key(demo, key)
	assert_bool(e.skills.check_numbered(4).known).is_false()
	assert_bool(tr("skill.pipe_sweep.name") in hud.text).is_false()
	_catalog_key(demo, "")
	_key(demo, KEY_R)
	assert_bool(e.state.equals(start)).is_true()
	_catalog_key(demo, "")


func _world(fatal: bool) -> WorldResource:
	var data := K.plain()
	for file in ["skills", "items"]:
		data[file] = JSON.parse_string(
			FileAccess.get_file_as_string("res://data/catalog/%s.json" % file)
		)
	var spare: Dictionary = data.items[0].duplicate(true)
	spare.id = "spare"
	spare.weight = 100
	spare.skills = ["heavy_strike"]
	data.items.append(spare)
	data.player.max_health = 200
	data.monsters[0].max_health = 1
	for skill: Dictionary in data.skills:
		if skill.id == "raider_strike":
			skill.damage_min = 6
			skill.damage_max = 6
	var west := F.map(&"west", Vector2i.ZERO, ["...", ".E@", "..."])
	if fatal:
		west.layout.rows = PackedStringArray(["..E", ".E@", "..."])
	var east := F.map(&"east", Vector2i.RIGHT, ["...", ".E.", "..."])
	var resource := F.world([west, east], 0)
	resource.combat = K.combat(K.write("inventory_journey", data), [&"raider"])
	resource.combat.hit_chance_min = 100
	resource.combat.hit_chance_max = 100
	for id in ["iron_pipe", "padded_jacket", "spare", "bandage"]:
		west.pickups.append({"cell": Vector2i(2, 1), "item": id, "count": 1})
	return resource


func test_fatal_removal_wait_control_and_surviving_arrival() -> void:
	for health in [1, 100]:
		var demo := _demo(_world(true))
		var e := demo.world_engine
		var start := e.state.duplicate_state()
		assert_str(e.transfer(COAT, 1, true)).is_empty()
		assert_str(e.gear(&"armor", COAT)).is_empty()
		e.state.player_health = health
		e.state.cooldowns[0] = 4
		var due := Pursuer.new(0, Vector2i(0, 0), e.state.turn + 1, 0, Vector2i.RIGHT, 0, 1, 99)
		e.state.transit.append(due)
		var before := e.state.duplicate_state()
		var control := WorldEngine.new(e.world)
		control.state = before.duplicate_state()
		control.state.inventory.armor_id = &""
		control.wait()
		assert_bool(control.state.rng_state != before.rng_state).is_true()
		var signals: Array[WorldState] = []
		var observer := func() -> void: signals.append(e.state.duplicate_state())
		e.state_changed.connect(observer)
		_key(demo, KEY_I)
		_key(demo, KEY_UP)
		_key(demo, KEY_Q)
		e.state_changed.disconnect(observer)
		assert_int(signals.size()).is_equal(1)
		assert_bool(signals[0].equals(e.state)).is_true()
		assert_int(e.state.turn).is_equal(before.turn + 1)
		assert_int(e.skills.remaining(&"skill_1")).is_equal(3)
		assert_int(e.state.rng_state).is_equal(control.state.rng_state)
		assert_int(e.state.behavior_rng_state).is_equal(control.state.behavior_rng_state)
		assert_int(e.state.outcomes[0].damage).is_equal(5)
		assert_int(e.state.outcomes.size()).is_equal(1 if health == 1 else 2)
		assert_bool(e.state.maps[0].ids.has(99)).is_equal(health > 1)
		if health > 1:
			assert_array(e.state.transit).is_empty()
			continue
		assert_bool(e.state.is_defeated()).is_true()
		assert_bool(e.state.transit[0].equals(before.transit[0])).is_true()
		var dead := e.state.duplicate_state()
		assert_str(e.gear(&"armor", COAT)).is_equal("unavailable")
		assert_str(e.transfer(PIPE, 1, true)).is_equal("unavailable")
		for key: Key in [KEY_I, KEY_G, KEY_Q, KEY_ENTER, KEY_D, KEY_1]:
			_key(demo, key)
		assert_bool((demo.get_node("Hud/InventoryPanel") as Control).visible).is_false()
		assert_bool(e.state.equals(dead)).is_true()
		_key(demo, KEY_R)
		assert_bool(e.state.equals(start)).is_true()


func _definitions(world: World) -> Array:
	var values := [
		world.combat.player.defense, world.combat.player.evasion, world.catalog.player.carry_limit
	]
	for item in world.catalog.items:
		values.append(
			[
				item.id,
				item.weight,
				item.max_stack,
				item.defense,
				item.evasion,
				item.skills.duplicate()
			]
		)
	for skill in world.catalog.skills:
		values.append([skill.id, skill.cost, skill.cooldown, skill.max_range, skill.damage_max])
	return values


func test_two_round_trips_ten_swaps_and_restart_isolation() -> void:
	var demo := _demo(_world(false))
	var a := demo.world_engine
	var b := WorldEngine.new(a.world)
	var first := a.state.duplicate_state()
	var second := b.state.duplicate_state()
	var initial := a.world.starting_inventory.copy()
	var definitions := _definitions(a.world)
	var turns: Array[int] = []
	var observer := func() -> void:
		turns.append(a.state.turn)
		assert_bool(b.state.equals(second)).is_true()
		assert_bool(a.world.starting_inventory.equals(initial)).is_true()
		assert_bool(_definitions(a.world) == definitions).is_true()
	a.state_changed.connect(observer)
	for id: StringName in [PIPE, COAT, &"spare", &"bandage"]:
		assert_str(a.transfer(id, 1, true)).is_empty()
	assert_str(a.gear(&"weapon", PIPE)).is_empty()
	assert_str(a.gear(&"armor", COAT)).is_empty()
	assert_bool(a.attack(&"skill_4", Vector2i(1, 1))).is_true()
	assert_int(a.skills.remaining(&"skill_4")).is_equal(4)
	assert_int(a.state.stamina).is_equal(8)
	assert_bool(a.try_move(Vector2i.RIGHT)).is_true()
	assert_int(a.skills.remaining(&"skill_4")).is_equal(3)
	assert_str(a.transfer(&"bandage", 1, false)).is_empty()
	var drop := Vector3i(0, 1, 1)
	for index in 10:
		var pipe := index % 2 == 1
		assert_str(a.gear(&"weapon", PIPE if pipe else &"spare")).is_empty()
		var bag := a.state.inventory
		assert_int(bag.weight()).is_equal(3100)
		assert_int(bag.effective_player().defense).is_equal(2)
		assert_that(bag.armor_id).is_equal(COAT)
		assert_bool(a.skills.check_numbered(4).known).is_equal(pipe)
		assert_int(bag.pack.size()).is_equal(1)
		assert_that(bag.pack[0].item).is_equal(&"spare" if pipe else PIPE)
	demo.handle_click(Vector2i(1, 1))
	_key(demo, KEY_4)
	assert_that(a.state.outcomes[0].attack_id).is_equal(SWEEP)
	assert_int(a.skills.remaining(&"skill_4")).is_equal(4)
	for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.LEFT]:
		assert_bool(a.try_move(direction)).is_true()
		assert_int(a.state.current_map).is_equal(0 if direction == Vector2i.LEFT else 1)
		assert_int(a.state.inventory.ground.size()).is_equal(1)
		assert_that(a.state.inventory.ground[drop][0].item).is_equal(&"bandage")
		assert_int(a.state.inventory.ground[drop][0].count).is_equal(1)
		assert_int(a.state.inventory.weight()).is_equal(3100)
		if direction == Vector2i.LEFT:
			assert_str(a.transfer(&"bandage", 1, true)).is_equal("insufficient_stock")
	assert_int(a.state.turn).is_equal(23)
	assert_int(turns.size()).is_equal(23)
	a.reset()
	assert_bool(a.state.equals(first)).is_true()
	assert_str(a.transfer(PIPE, 1, true)).is_empty()
	assert_int(a.state.inventory.weight()).is_equal(1200)
	assert_int(turns.size()).is_equal(25)
	a.state_changed.disconnect(observer)
