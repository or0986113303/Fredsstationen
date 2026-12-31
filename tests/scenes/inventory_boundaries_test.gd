extends GdUnitTestSuite
## Spec 008: shipped attack values, sight, bilingual feedback and legacy input.

const F := preload("res://tests/core/world_fixtures.gd")
const K := preload("res://tests/core/catalog_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
const DEMO := preload("res://scenes/demo/world_demo.tscn")
const WORLD := preload("res://data/world/demo_world.tres")
const GRID := preload("res://scenes/demo/grid_demo.tscn")
const ATTACKS := {&"melee": 1, &"ranged": 6, &"skill_1": 1, &"skill_3": 5, &"skill_4": 1}

var _locale: String
var _folder: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()


func after_test() -> void:
	TranslationServer.set_locale(_locale)


func _lane(distance: int, glyph := "E", wall := false) -> WorldEngine:
	if _folder.is_empty():
		var data := {}
		for key: String in K.FILES:
			var path := "res://data/catalog/" + str(K.FILES[key])
			data[key] = JSON.parse_string(FileAccess.get_file_as_string(path))
		# Isolate attack and perception boundaries from roaming, initiative and fleeing.
		for monster: Dictionary in data.monsters:
			monster.erase("initiative")
			monster.erase("personality")
		_folder = K.write("inventory_boundaries", data)
	var gap := ".".repeat(distance - 1)
	if wall:
		gap = "#" + gap.substr(1)
	var row := "@" + gap + glyph
	var resource := F.world([F.map(&"lane", Vector2i.ZERO, [row])])
	resource.combat = K.combat(_folder, WORLD.combat.monsters)
	resource.vision = WORLD.vision
	var engine := WorldEngine.new(WorldParser.parse(resource).world)
	engine.state.inventory.weapon_id = &"iron_pipe"
	engine.state.cooldowns[1] = 3
	return engine


func test_all_player_attacks_at_reach_and_one_beyond() -> void:
	for slot: StringName in ATTACKS:
		for extra in 2:
			var distance := int(ATTACKS[slot]) + extra
			var e := _lane(distance)
			var skill := e.skills.attack_in(slot) as Skill
			var cell := Vector2i(distance, 0)
			assert_int(skill.max_range).is_equal(ATTACKS[slot])
			assert_bool(e.is_visible(cell)).is_true()
			assert_bool(e.targets(slot).has(cell)).is_equal(extra == 0)
			assert_bool(e.attack(slot, cell)).is_true()
			assert_int(e.state.turn).is_equal(1)
			assert_int(e.skills.remaining(&"skill_2")).is_equal(2)
			var result := e.state.outcomes[0]
			assert_that(result.attack_id).is_equal(skill.id)
			if extra == 0:
				assert_int(result.reach).is_equal(AttackOutcome.Reach.REACHED)
				assert_int(e.skills.remaining(slot)).is_equal(skill.cooldown)
				assert_int(e.state.stamina).is_equal(mini(12, 13 - skill.cost))
			else:
				assert_int(result.reach).is_equal(AttackOutcome.Reach.TOO_FAR)
				assert_int(result.damage).is_zero()
				assert_int(e.skills.remaining(slot)).is_zero()
				assert_int(e.state.stamina).is_equal(12)


func test_wall_and_sight_limits_hide_targets_without_spending_a_turn() -> void:
	var edge := _lane(8)
	assert_bool(edge.is_visible(Vector2i(8, 0))).is_true()
	assert_int(edge.enemy_at(Vector2i(8, 0))).is_equal(0)
	for e: WorldEngine in [_lane(9), _lane(2, "E", true)]:
		var cell := e.state.maps[0].enemies[0]
		var saved := e.state.duplicate_state()
		assert_bool(e.is_visible(cell)).is_false()
		assert_int(e.enemy_at(cell)).is_equal(-1)
		assert_array(e.enemy_ids()).is_empty()
		for slot: StringName in ATTACKS:
			assert_array(e.targets(slot)).is_empty()
			assert_bool(e.attack(slot, cell)).is_false()
		assert_bool(e.state.equals(saved)).is_true()
	assert_bool(Vision.in_range(Vector2i.ZERO, Vector2i.ONE, 8)).is_true()
	assert_bool(Combat.in_range(Vector2i.ZERO, Vector2i.ONE, 1)).is_false()


func test_hostile_enemy_reach_and_sight_for_every_kind() -> void:
	for glyph in ["E", "B", "S"]:
		for distance: int in [1, 2, 4, 5]:
			var e := _lane(distance, glyph)
			var kind := e.state.maps[0].kinds[0]
			var attack := e.world.combat.enemy_kinds[kind].attacks[0]
			assert_int(attack.max_range).is_equal(1)
			assert_int(e.world.sight_of_kind(kind)).is_equal(4)
			e.wait()
			assert_int(e.state.outcomes.size()).is_equal(1 if distance == 1 else 0)
			if distance == 1:
				assert_that(e.state.outcomes[0].attack_id).is_equal(attack.id)
			var moved := distance > 1 and distance <= 4
			assert_int(e.state.maps[0].enemies[0].x).is_equal(distance - int(moved))
		var blocked := _lane(2, glyph, true)
		blocked.wait()
		assert_array(blocked.state.outcomes).is_empty()
		assert_vector(blocked.state.maps[0].last_known[0]).is_equal(MapState.NO_CELL)


func _demo(resource: WorldResource = null) -> WorldDemo:
	var demo := auto_free(DEMO.instantiate()) as WorldDemo
	if resource != null:
		demo.world = resource
	add_child(demo)
	return demo


func test_inventory_replaces_stale_skill_feedback_in_both_locales() -> void:
	for locale in ["en", "zh_TW"]:
		TranslationServer.set_locale(locale)
		var demo := _demo()
		var log_label := demo.get_node("Hud/CombatLabel") as Label
		demo.handle_action(&"skill_2")
		assert_str(log_label.text).is_equal(tr("skill.refused.full_health"))
		demo.handle_action(&"toggle_inventory")
		demo.handle_action(&"cancel")
		assert_str(log_label.text).is_empty()
		assert_int(demo.world_engine.state.turn).is_zero()


func test_translated_feedback_preview_and_free_browsing() -> void:
	var english := {}
	for locale in ["en", "zh_TW"]:
		TranslationServer.set_locale(locale)
		var demo := _demo()
		var panel := demo.get_node("Hud/InventoryPanel") as InventoryPanel
		for key: String in InventoryPanel.REFUSALS.values():
			assert_bool(tr(key) != key).is_true()
			if locale == "en":
				english[key] = tr(key)
			else:
				assert_bool(english[key] != tr(key)).is_true()
		var e := demo.world_engine
		var start := e.state.duplicate_state()
		demo.handle_action(&"toggle_inventory")
		demo.handle_action(&"toggle_gear")
		assert_str(panel.get("_message")).is_equal(tr("inventory.empty_slot"))
		demo.handle_action(&"toggle_pickup")
		for i in 2:
			demo.handle_action(&"move_down")
		for i in 12:
			demo.handle_action(&"move_right")
		assert_bool(demo.handle_action(&"ui_accept")).is_false()
		assert_str(panel.get("_message")).is_equal(tr("inventory.over_capacity"))
		assert_bool(e.state.equals(start)).is_true()
		demo.handle_action(&"move_down")
		assert_bool(demo.handle_action(&"ui_accept")).is_true()
		demo.handle_action(&"toggle_inventory")
		assert_bool(demo.handle_action(&"ui_accept")).is_false()
		assert_str(panel.get("_message")).is_equal(tr("inventory.permanent_item"))
		demo.handle_action(&"cancel")
		demo.handle_action(&"move_right")
		demo.handle_action(&"toggle_pickup")
		demo.handle_action(&"move_down")
		assert_bool(demo.handle_action(&"ui_accept")).is_true()
		demo.handle_action(&"toggle_inventory")
		var snapshot := e.state.duplicate_state()
		var plan := e.preview_gear(&"armor", &"padded_jacket")
		assert_int(plan.after.defense).is_equal(2)
		assert_bool(e.state.equals(snapshot)).is_true()
		demo.handle_action(&"move_down")
		assert_bool(demo.handle_action(&"toggle_gear")).is_true()
		assert_int(e.state.inventory.effective_player().defense).is_equal(plan.after.defense)


func test_legacy_input_does_not_open_a_panel_or_take_a_turn() -> void:
	var actions := [&"toggle_pickup", &"toggle_inventory", &"toggle_gear", &"ui_accept"]
	for combat in [null, C.fixed(100, 2, 1)]:
		var resource := F.world([F.map(&"legacy", Vector2i.ZERO, F.START)])
		resource.combat = combat
		var demo := _demo(resource)
		var before := demo.world_engine.state.duplicate_state()
		for action: StringName in actions:
			assert_bool(demo.handle_action(action)).is_false()
		assert_bool((demo.get_node("Hud/InventoryPanel") as Control).visible).is_false()
		assert_bool(demo.world_engine.state.equals(before)).is_true()
		assert_bool(demo.handle_action(&"move_right")).is_true()
	var grid := auto_free(GRID.instantiate()) as GridDemo
	add_child(grid)
	for action: StringName in actions:
		assert_bool(grid.handle_action(action)).is_false()
	assert_int(grid.turn_engine.state.turn).is_zero()
	assert_bool(grid.handle_action(&"wait_turn")).is_true()
	assert_int(grid.turn_engine.state.turn).is_equal(1)
