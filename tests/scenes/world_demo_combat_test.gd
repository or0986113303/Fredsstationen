extends GdUnitTestSuite
## Headless scene tests of the combat HUD and the melee path of the world demo on the shared
## selection (specs/003-turn-based-combat/contracts/input-and-hud.md; User Story 1, revised
## 2026-12-14).

const DEMO_SCENE := "res://scenes/demo/world_demo.tscn"
const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
const RAIDER := Vector2i(1, 0)
const SIDE_BY_SIDE: Array[String] = ["@E...", ".....", "....."]
## zh_TW "Raider" and the too-far line, built from code points so this file stays ASCII.
const RAIDER_ZH: Array[int] = [0x63A0, 0x596A, 0x8005]
const TOO_FAR_ZH: Array[int] = [0x592A, 0x9060, 0x4E86, 0xFF0C, 0x6253, 0x4E0D, 0x5230, 0x3002]

var _locale: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")


func after_test() -> void:
	TranslationServer.set_locale(_locale)


func _demo(world: WorldResource) -> WorldDemo:
	var demo := auto_free(load(DEMO_SCENE).instantiate()) as WorldDemo
	demo.world = world
	add_child(demo)
	return demo


## One map: the player with a raider on its right; every attack hits, the player deals 2, the
## raider 2 (1 after the player's defense).
func _fight(resource: CombatResource = null, rows: Array[String] = []) -> WorldResource:
	var layout := rows if not rows.is_empty() else SIDE_BY_SIDE
	var station := F.map(&"station", Vector2i(0, 0), layout)
	station.name_key = "map.demo.station.name"
	var world := F.world([station])
	world.combat = resource if resource != null else C.fixed(100, 2, 2)
	return world


func _text(demo: WorldDemo, label: String) -> String:
	return (demo.get_node("Hud/%s" % label) as Label).text


func _shown(demo: WorldDemo, label: String) -> bool:
	return (demo.get_node("Hud/%s" % label) as Label).visible


func _marked(demo: WorldDemo) -> Vector2i:
	return (demo.get_node("MapView") as MapView).marked


static func _chars(points: Array[int]) -> String:
	var text := ""
	for point in points:
		text += String.chr(point)
	return text


func test_the_player_health_from_the_data_is_shown() -> void:
	var resource := C.fixed(100, 2, 2)
	resource.player.max_health = 35
	var demo := _demo(_fight(resource))
	assert_str(_text(demo, "HealthLabel")).is_equal("HP: 35/35")


func test_the_hud_shows_health_and_the_combat_keys() -> void:
	var demo := _demo(_fight())
	assert_str(_text(demo, "HealthLabel")).is_equal("HP: 20/20")
	assert_str(_text(demo, "AttackKeyLabel")).is_equal("Melee [F]")
	assert_str(_text(demo, "AutoTargetLabel")).is_equal("Auto-target [T]: off")
	assert_str(_text(demo, "CombatLabel")).is_empty()
	# The label holds the key and is translated when drawn (auto-translate).
	assert_str(_text(demo, "CombatKeysLabel")).is_equal("ui.demo.combat_keys")
	assert_str(TranslationServer.translate(_text(demo, "CombatKeysLabel"))).is_equal(
		"Click/Tab: select   F: melee   E: shoot   Esc: deselect   T: auto-target"
	)
	assert_object(demo.get_node_or_null("Hud/TargetLabel")).is_null()


func test_the_key_names_come_from_the_input_map() -> void:
	assert_str(WorldDemo.key_of(&"attack_melee")).is_equal("F")
	assert_str(WorldDemo.key_of(&"toggle_auto_target")).is_equal("T")
	assert_str(WorldDemo.key_of(&"no_such_action")).is_empty()


func test_select_then_the_melee_key_attacks_and_keeps_the_selection() -> void:
	var demo := _demo(_fight())
	assert_bool(demo.handle_click(RAIDER)).is_false()
	assert_that(_marked(demo)).is_equal(RAIDER)
	assert_bool(demo.handle_action(&"attack_melee")).is_true()
	assert_str(_text(demo, "TurnLabel")).is_equal("Turn: 1")
	assert_str(_text(demo, "CombatLabel")).is_equal(
		"You hit Raider for 2 damage.  Raider hit You for 1 damage."
	)
	assert_str(_text(demo, "HealthLabel")).is_equal("HP: 19/20")
	assert_int(demo.targeting.selected).is_equal(0)
	assert_that(_marked(demo)).is_equal(RAIDER)


func test_a_miss_is_described() -> void:
	var demo := _demo(_fight(C.fixed(0, 2, 2)))
	demo.handle_click(RAIDER)
	demo.handle_action(&"attack_melee")
	assert_str(_text(demo, "CombatLabel")).is_equal("You missed Raider.  Raider missed You.")


func test_a_defeated_enemy_is_described_and_no_longer_selected() -> void:
	var demo := _demo(_fight(C.fixed(100, 6, 2)))
	demo.handle_click(RAIDER)
	demo.handle_action(&"attack_melee")
	assert_str(_text(demo, "CombatLabel")).is_equal(
		"You hit Raider for 6 damage. Raider is defeated."
	)
	assert_int(demo.targeting.selected).is_equal(Targeting.NONE)
	assert_that(_marked(demo)).is_equal(Vector2i(-1, -1))


func test_the_melee_key_without_a_selection_does_nothing() -> void:
	var demo := _demo(_fight())
	assert_bool(demo.handle_action(&"attack_melee")).is_false()
	assert_str(_text(demo, "TurnLabel")).is_equal("Turn: 0")
	assert_str(_text(demo, "CombatLabel")).is_empty()


func test_the_melee_key_on_an_enemy_too_far_uses_the_turn() -> void:
	var rows: Array[String] = ["@.E..", ".....", "....."]
	var demo := _demo(_fight(null, rows))
	demo.handle_click(Vector2i(2, 0))
	assert_bool(demo.handle_action(&"attack_melee")).is_true()
	assert_str(_text(demo, "TurnLabel")).is_equal("Turn: 1")
	assert_str(_text(demo, "CombatLabel")).is_equal("Raider is too far away.")
	assert_str(_text(demo, "HealthLabel")).is_equal("HP: 20/20")


func test_cancel_clears_the_selection() -> void:
	var demo := _demo(_fight())
	demo.handle_click(RAIDER)
	assert_bool(demo.handle_action(&"cancel")).is_false()
	assert_int(demo.targeting.selected).is_equal(Targeting.NONE)
	assert_that(_marked(demo)).is_equal(Vector2i(-1, -1))
	assert_str(_text(demo, "TurnLabel")).is_equal("Turn: 0")
	assert_bool(demo.handle_action(&"attack_melee")).is_false()


func test_defeat_shows_the_line_and_only_restart_works() -> void:
	var demo := _demo(_fight())
	demo.world_engine.state.player_health = 1
	assert_bool(demo.handle_action(&"wait_turn")).is_true()
	assert_str(_text(demo, "CombatLabel")).is_equal("You are defeated. Press R to restart.")
	assert_str(_text(demo, "HealthLabel")).is_equal("HP: 0/20")
	assert_bool(demo.handle_action(&"move_down")).is_false()
	assert_bool(demo.handle_action(&"wait_turn")).is_false()
	demo.handle_click(RAIDER)
	assert_bool(demo.handle_action(&"attack_melee")).is_false()
	assert_bool(demo.handle_action(&"restart")).is_true()
	assert_str(_text(demo, "HealthLabel")).is_equal("HP: 20/20")
	assert_str(_text(demo, "CombatLabel")).is_empty()


func test_health_in_traditional_chinese() -> void:
	TranslationServer.set_locale("zh_TW")
	var demo := _demo(_fight())
	# "HP" + full-width colon + "20/20", the colon built from its code point (file stays ASCII).
	assert_str(_text(demo, "HealthLabel")).is_equal("HP" + String.chr(0xFF1A) + "20/20")


func test_the_too_far_line_in_traditional_chinese() -> void:
	TranslationServer.set_locale("zh_TW")
	var rows: Array[String] = ["@.E..", ".....", "....."]
	var demo := _demo(_fight(null, rows))
	demo.handle_click(Vector2i(2, 0))
	demo.handle_action(&"attack_melee")
	assert_str(_text(demo, "CombatLabel")).is_equal(_chars(RAIDER_ZH) + _chars(TOO_FAR_ZH))


func test_invalid_combat_data_shows_the_error() -> void:
	var resource := C.combat()
	resource.hit_chance_min = -1
	var demo := _demo(_fight(resource))
	assert_object(demo.world_engine).is_null()
	assert_bool(_shown(demo, "ErrorLabel")).is_true()
	assert_bool(_shown(demo, "HealthLabel")).is_false()
	assert_bool(_shown(demo, "AttackKeyLabel")).is_false()


func test_a_world_without_combat_hides_the_combat_hud() -> void:
	var world := _fight()
	world.combat = null
	var demo := _demo(world)
	for label in [
		"HealthLabel", "CombatLabel", "AttackKeyLabel", "AutoTargetLabel", "CombatKeysLabel"
	]:
		assert_bool(_shown(demo, label)).is_false()
	assert_bool(demo.handle_action(&"move_down")).is_true()
