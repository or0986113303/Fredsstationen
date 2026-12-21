extends GdUnitTestSuite
## Headless scene tests of the skills in the world demo (specs/007-data-layer/contracts/
## view-and-input.md "HUD of the world demo"; spec.md FR-019, User Story 2 scenario 4): stamina and
## skill lines, refusal and heal texts, the number keys and the layout in both languages.

const DEMO_SCENE := "res://scenes/demo/world_demo.tscn"
const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")
const K := preload("res://tests/core/catalog_fixtures.gd")

const NEXT: Array[String] = ["@E......", "........", "........"]
const SKILL_LABELS: Array[String] = ["StaminaLabel", "SkillList", "SkillKeysLabel"]
const VIEW := Rect2(0, 0, 640, 360)

var _locale: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")


func after_test() -> void:
	TranslationServer.set_locale(_locale)


static func _world(
	rows: Array[String], data: Dictionary = K.sturdy(), vision: VisionResource = null
) -> WorldResource:
	var station := F.map(&"station", Vector2i(0, 0), rows)
	station.name_key = "map.demo.station.name"
	var world := F.world([station])
	var ids: Array[StringName] = []
	for entry: Dictionary in data.monsters:
		ids.append(StringName(entry.id))
	world.combat = K.combat(K.write("demo_skill", data), ids)
	world.combat.hit_chance_min = 100
	world.combat.hit_chance_max = 100
	world.vision = vision
	return world


func _demo(world: WorldResource) -> WorldDemo:
	var demo := auto_free(load(DEMO_SCENE).instantiate()) as WorldDemo
	demo.world = world
	add_child(demo)
	return demo


func _label(demo: WorldDemo, label: String) -> Label:
	return demo.get_node("Hud/%s" % label) as Label


func _text(demo: WorldDemo, label: String) -> String:
	return _label(demo, label).text


func _select_raider(demo: WorldDemo) -> void:
	demo.handle_click(Vector2i(1, 0))


func test_stamina_and_one_line_per_numbered_skill() -> void:
	var demo := _demo(_world(NEXT))
	assert_str(_text(demo, "StaminaLabel")).is_equal("Stamina: 12/12")
	assert_str(_text(demo, "SkillList")).is_equal(
		"[1] Heavy Strike (4)\n[2] First Aid (5)\n[3] Blast (6)"
	)
	assert_str(_text(demo, "SkillKeysLabel")).is_equal("ui.demo.skill_keys")
	for label in SKILL_LABELS:
		assert_bool(_label(demo, label).visible).is_true()


func test_a_used_skill_shows_its_waiting_turns() -> void:
	var demo := _demo(_world(NEXT))
	_select_raider(demo)
	assert_bool(demo.handle_action(&"skill_1")).is_true()
	assert_str(_text(demo, "StaminaLabel")).is_equal("Stamina: 9/12")
	assert_str(_text(demo, "SkillList")).starts_with("[1] Heavy Strike (4) wait 3\n")
	demo.handle_action(&"wait_turn")
	assert_str(_text(demo, "SkillList")).starts_with("[1] Heavy Strike (4) wait 2\n")


func test_each_refusal_is_explained_until_the_next_input() -> void:
	var demo := _demo(_world(NEXT))
	assert_bool(demo.handle_action(&"skill_1")).is_false()
	assert_str(_text(demo, "CombatLabel")).is_equal("Select a target first.")
	assert_bool(demo.handle_action(&"skill_2")).is_false()
	assert_str(_text(demo, "CombatLabel")).is_equal("You are already at full health.")
	_select_raider(demo)
	assert_str(_text(demo, "CombatLabel")).is_equal("")
	assert_bool(demo.handle_action(&"skill_1")).is_true()
	assert_bool(demo.handle_action(&"skill_1")).is_false()
	assert_str(_text(demo, "CombatLabel")).is_equal("Heavy Strike is not ready yet. Turns left: 3")
	demo.world_engine.state.stamina = 2
	assert_bool(demo.handle_action(&"skill_3")).is_false()
	assert_str(_text(demo, "CombatLabel")).is_equal("Not enough stamina for Blast.")
	demo.handle_action(&"toggle_auto_target")
	assert_str(_text(demo, "CombatLabel")).is_not_equal("Not enough stamina for Blast.")


func test_a_heal_is_reported_in_the_combat_line() -> void:
	var demo := _demo(_world(["@.......", "........", ".......E"]))
	demo.world_engine.state.player_health = 990
	assert_bool(demo.handle_action(&"skill_2")).is_true()
	var healed := demo.world_engine.state.outcomes[0].healed
	assert_str(_text(demo, "CombatLabel")).is_equal("You recovered %d HP." % healed)


func test_outcomes_on_unseen_cells_are_left_out() -> void:
	var data := K.sturdy()
	data.skills.append(K.skill("burst", 5, 100, [2, 2], 0, 0, 2))
	data.player["skills"] = ["burst"]
	var rows: Array[String] = ["@....E", "#####.", ".....E"]
	var demo := _demo(_world(rows, data, V.vision(8, 1)))
	demo.handle_click(Vector2i(5, 0))
	assert_bool(demo.handle_action(&"skill_1")).is_true()
	assert_int(demo.world_engine.state.outcomes.size()).is_greater_equal(2)
	assert_str(_text(demo, "CombatLabel")).is_equal("You hit Raider for 2 damage.")


func test_number_keys_with_and_without_a_skill() -> void:
	var demo := _demo(_world(NEXT))
	_select_raider(demo)
	assert_bool(demo.handle_action(&"skill_4")).is_false()
	assert_int(demo.world_engine.state.turn).is_equal(0)
	assert_str(_text(demo, "CombatLabel")).is_equal("")
	assert_bool(demo.handle_action(&"skill_3")).is_true()
	assert_int(demo.world_engine.state.turn).is_equal(1)


func test_the_skill_labels_are_hidden_without_a_catalog() -> void:
	var world := F.world([F.map(&"station", Vector2i(0, 0), NEXT)])
	world.combat = C.fixed(100, 1, 1)
	var demo := _demo(world)
	for label in SKILL_LABELS:
		assert_bool(_label(demo, label).visible).override_failure_message(label).is_false()
	assert_bool(demo.handle_action(&"skill_1")).is_false()
	assert_str(_text(demo, "CombatLabel")).is_equal("")


func test_opening_the_catalog_clears_a_refusal() -> void:
	var demo := _demo(_world(NEXT))
	assert_bool(demo.handle_action(&"skill_2")).is_false()
	assert_str(_text(demo, "CombatLabel")).is_equal("You are already at full health.")
	demo.handle_action(&"toggle_catalog")
	assert_bool(demo.catalog_open()).is_true()
	demo.handle_action(&"cancel")
	assert_bool(demo.catalog_open()).is_false()
	assert_str(_text(demo, "CombatLabel")).is_equal("")


func test_a_broken_catalog_shows_the_data_error_and_refuses_the_catalog() -> void:
	var data := K.sturdy()
	data.skills[0]["damage_min"] = 9
	var demo := _demo(_world(NEXT, data))
	assert_object(demo.world_engine).is_null()
	assert_bool(_label(demo, "ErrorLabel").visible).is_true()
	assert_bool((demo.get_node("MapView") as Node2D).visible).is_false()
	for label in SKILL_LABELS:
		assert_bool(_label(demo, label).visible).override_failure_message(label).is_false()
	assert_bool(demo.handle_action(&"toggle_catalog")).is_false()
	assert_bool(demo.catalog_open()).is_false()


func test_the_texts_fit_the_view_in_both_languages() -> void:
	for locale: String in ["en", "zh_TW"]:
		TranslationServer.set_locale(locale)
		var demo := _demo(_world(NEXT))
		_select_raider(demo)
		demo.handle_action(&"skill_1")
		demo.handle_action(&"skill_1")
		await await_idle_frame()
		for label: Node in demo.get_node("Hud").get_children():
			var shown := label as Label
			if shown == null or not shown.visible:
				continue
			var rect := shown.get_global_rect()
			(
				assert_bool(VIEW.encloses(rect))
				. override_failure_message(
					"%s %s outside the view in %s" % [shown.name, rect, locale]
				)
				. is_true()
			)
		var list := _label(demo, "SkillList").get_global_rect()
		var map_left := (demo.get_node("MapView") as MapView).position.x
		assert_float(list.end.x).is_less_equal(map_left)
		remove_child(demo)
