extends GdUnitTestSuite
## Gear transactions, combat and the actual world demo share the same equipment path.

const WORLD := preload("res://data/world/demo_world.tres")
const DEMO := preload("res://scenes/demo/world_demo.tscn")
const K := preload("res://tests/core/catalog_fixtures.gd")
const PIPE := &"iron_pipe"
const COAT := &"padded_jacket"


func _engine() -> Variant:
	var engine := WorldEngine.new(WorldParser.parse(WORLD).world)
	var bag := engine.state.inventory
	for id: StringName in [PIPE, COAT, &"scrap_metal"]:
		bag.add_items(bag.pack, bag.catalog.item(id), 2 if id == &"scrap_metal" else 1)
	return engine


func test_full_load_preview_swap_and_refusal() -> void:
	var e: Variant = _engine()
	assert_bool(e.has_method("gear")).is_true()
	if not e.has_method("gear"):
		return
	var before: WorldState = e.state.duplicate_state()
	var plan: Variant = e.preview_gear(&"armor", COAT)
	assert_int(plan.after.defense).is_equal(2)
	assert_bool(e.state.equals(before)).is_true()
	assert_str(e.gear(&"armor", COAT)).is_empty()
	assert_str(e.gear(&"weapon", PIPE)).is_empty()
	assert_int(e.state.inventory.weight()).is_equal(3600)
	assert_int(e.state.inventory.effective_player().defense).is_equal(2)
	assert_int(e.world.combat.player.defense).is_equal(1)
	before = e.state.duplicate_state()
	assert_str(e.gear(&"armor", PIPE)).is_equal("wrong_slot")
	assert_str(e.gear(&"weapon", &"bandage")).is_equal("wrong_slot")
	assert_str(e.gear(&"weapon", PIPE)).is_equal("already_equipped")
	assert_bool(e.state.equals(before)).is_true()
	for i in 3:
		assert_str(e.gear(&"armor")).is_empty()
		assert_int(e.state.inventory.effective_player().defense).is_equal(1)
		assert_str(e.gear(&"armor")).is_equal("empty_slot")
		assert_str(e.gear(&"armor", COAT)).is_empty()
	assert_int(e.state.turn).is_equal(8)
	assert_int(e.state.inventory.weight()).is_equal(3600)
	e.reset()
	assert_int(e.state.inventory.weight()).is_zero()


func test_armor_affects_same_turn_strike_without_mutating_base() -> void:
	var e: Variant = _engine()
	assert_bool(e.has_method("gear")).is_true()
	if not e.has_method("gear"):
		return
	var combat: Combat = e.world.combat
	combat.hit_chance_min = 100
	combat.hit_chance_max = 100
	var attack := combat.enemy_kinds[0].attacks[0]
	attack.damage_min = 6
	attack.damage_max = 6
	e.world.catalog.item(COAT).evasion = 5
	e.state.maps[0].enemies[0] = Vector2i(3, 2)
	var control := WorldEngine.new(e.world)
	control.state = e.state.duplicate_state()
	control.wait()
	assert_str(e.gear(&"armor", COAT)).is_empty()
	assert_int(e.state.player_health).is_equal(control.state.player_health + 1)
	assert_int(e.state.rng_state).is_equal(control.state.rng_state)
	assert_int(e.state.inventory.effective_player().evasion).is_equal(20)
	assert_int(combat.player.evasion).is_equal(15)
	assert_str(e.gear(&"armor")).is_empty()
	assert_int(e.state.outcomes[0].damage).is_equal(5)


func test_hidden_timers_and_reordered_slots() -> void:
	for waits in [0, 2]:
		var e: Variant = _engine()
		assert_bool(e.has_method("gear")).is_true()
		if not e.has_method("gear"):
			return
		assert_str(e.gear(&"weapon", PIPE)).is_empty()
		assert_int(e.skills.numbered().size()).is_equal(4)
		assert_that(e.skills.attack_in(&"skill_4").id).is_equal(&"pipe_sweep")
		e.state.maps[0].enemies[0] = Vector2i(3, 2)
		assert_bool(e.attack(&"skill_4", Vector2i(3, 2))).is_true()
		assert_int(e.skills.remaining(&"skill_4")).is_equal(4)
		e.state.cooldowns[0] = 7
		assert_str(e.gear(&"weapon")).is_empty()
		assert_bool(e.skills.check_numbered(4).known).is_false()
		assert_bool(e.skills.check_numbered(1).known).is_true()
		for i in waits:
			e.wait()
		var other := Item.new()
		other.category = Item.Category.WEAPON
		other.id = &"staff"
		other.skills.append(e.world.catalog.skill(&"raider_strike"))
		other.skills.append(e.world.catalog.skill(&"pipe_sweep"))
		e.world.catalog.items.append(other)
		e.state.inventory.add_items(e.state.inventory.pack, other, 1)
		assert_str(e.gear(&"weapon", other.id)).is_empty()
		assert_int(e.skills.remaining(&"skill_5")).is_equal(2 - waits)
		assert_int(e.skills.remaining(&"skill_1")).is_equal(5 - waits)
		var copy: WorldState = e.state.duplicate_state()
		if waits == 0:
			assert_int(e.skills.check_numbered(5).refusal).is_equal(SkillTurn.Refusal.COOLDOWN)
			assert_bool(e.attack(&"skill_5", Vector2i(3, 2))).is_false()
			assert_bool(copy.equals(e.state)).is_true()
		else:
			assert_int(e.skills.check_numbered(5).refusal).is_equal(SkillTurn.Refusal.NONE)
		copy.cooldowns[3] += 1
		assert_bool(copy.equals(e.state)).is_false()


func test_nine_distinct_allowed_ten_refused_and_atomic_swap() -> void:
	var e: Variant = _engine()
	assert_bool(e.has_method("gear")).is_true()
	if not e.has_method("gear"):
		return
	var other := Item.new()
	other.id = &"staff"
	other.category = Item.Category.WEAPON
	other.skills.append(e.world.catalog.skill(&"melee"))
	other.skills.append(e.world.catalog.skill(&"heavy_strike"))
	for i in 7:
		var skill := Skill.new()
		skill.id = StringName("extra_%d" % i)
		other.skills.append(skill)
	e.world.catalog.items.append(other)
	e.state.inventory.add_items(e.state.inventory.pack, other, 1)
	e.gear(&"weapon", PIPE)
	var snapshot: WorldState = e.state.duplicate_state()
	assert_str(e.gear(&"weapon", other.id)).is_equal("skill_limit")
	assert_bool(snapshot.equals(e.state)).is_true()
	other.skills.pop_back()
	assert_str(e.gear(&"weapon", other.id)).is_empty()
	assert_int(e.skills.numbered().size()).is_equal(9)
	assert_int(InventoryState.totals(e.state.inventory.pack)[PIPE]).is_equal(1)
	assert_int(e.state.inventory.weight()).is_equal(3600)


func test_weapon_skill_above_max_stamina_is_invalid() -> void:
	var data := K.demo()
	data.skills.append(K.skill("costly", 1, 80, [2, 4], 13))
	data.items = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog/items.json"))
	data.items[0].skills = ["costly"]
	var result := K.parse("gear_cost", data)
	assert_bool("costly" in str(result.errors)).is_true()


func test_pack_shortcut_equips_and_removes_selected_slot() -> void:
	var demo := auto_free(DEMO.instantiate()) as WorldDemo
	add_child(demo)
	var e := demo.world_engine
	assert_bool(e.try_move(Vector2i.RIGHT)).is_true()
	assert_str(e.transfer(PIPE, 1, true)).is_empty()
	demo.handle_action(&"toggle_inventory")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Q
	key.pressed = true
	var input := TurnInput.new()
	assert_bool(input.on_input(key)).is_true()
	assert_bool(demo.handle_action(input.next_action(0))).is_true()
	assert_bool(e.skills.check_numbered(4).known).is_true()
	assert_bool(demo.handle_action(&"toggle_gear")).is_true()
	assert_bool(e.skills.check_numbered(4).known).is_false()
	assert_int(e.state.turn).is_equal(4)
