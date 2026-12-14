extends GdUnitTestSuite
## Headless scene tests of the ranged key on the shared selection: shooting, too far, blocked and
## auto-targeting (specs/003-turn-based-combat/contracts/input-and-hud.md; User Story 2, revised
## 2026-12-14; research.md R13, R14).

const DEMO_SCENE := "res://scenes/demo/world_demo.tscn"
const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
## Player at (0, 0); ids: (3, 0) 0 behind a wall, (4, 1) 1 in range, (0, 2) 2 in range.
const FIELD: Array[String] = ["@.#E.", "....E", "E...."]
## Player at (0, 0); id 0 at (2, 0) is nearer but behind a wall, id 1 at (4, 2) is reachable.
const COVERED: Array[String] = ["@#E..", ".....", "....E"]
const FAR: Array[String] = ["@......E", "........", "........"]
## zh_TW "Raider" and the blocked line around it, from code points so this file stays ASCII.
const RAIDER_ZH: Array[int] = [0x63A0, 0x596A, 0x8005]
const BLOCKED_ZH: Array[int] = [0x6709, 0x7246, 0x64CB, 0x4F4F, 0xFF0C, 0x6253, 0x4E0D, 0x5230]

var _locale: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")


func after_test() -> void:
	TranslationServer.set_locale(_locale)


func _demo(rows: Array[String]) -> WorldDemo:
	var world := F.world([F.map(&"a", Vector2i(0, 0), rows)])
	world.combat = C.fixed(100, 2, 2)
	var demo := auto_free(load(DEMO_SCENE).instantiate()) as WorldDemo
	demo.world = world
	add_child(demo)
	return demo


func _line(demo: WorldDemo) -> String:
	return (demo.get_node("Hud/CombatLabel") as Label).text


func _turn(demo: WorldDemo) -> int:
	return demo.world_engine.state.turn


func _marked(demo: WorldDemo) -> Vector2i:
	return (demo.get_node("MapView") as MapView).marked


static func _chars(points: Array[int]) -> String:
	var text := ""
	for point in points:
		text += String.chr(point)
	return text


func test_the_ranged_key_shoots_the_selected_enemy_in_range() -> void:
	var demo := _demo(FIELD)
	demo.handle_click(Vector2i(4, 1))
	assert_bool(demo.handle_action(&"fire")).is_true()
	assert_int(_turn(demo)).is_equal(1)
	assert_str(_line(demo)).is_equal("You hit Raider for 2 damage.")
	assert_int(demo.targeting.selected).is_equal(1)
	assert_that(_marked(demo)).is_equal(demo.world_engine.enemy_cell(1))


func test_a_wall_on_the_line_uses_the_turn_and_says_so() -> void:
	var demo := _demo(FIELD)
	demo.handle_click(Vector2i(3, 0))
	assert_bool(demo.handle_action(&"fire")).is_true()
	assert_int(_turn(demo)).is_equal(1)
	assert_str(_line(demo)).is_equal("A wall blocks the attack on Raider.")
	assert_int(demo.targeting.selected).is_equal(0)


func test_an_enemy_out_of_range_uses_the_turn_and_says_so() -> void:
	var demo := _demo(FAR)
	demo.handle_click(Vector2i(7, 0))
	assert_bool(demo.handle_action(&"fire")).is_true()
	assert_int(_turn(demo)).is_equal(1)
	assert_str(_line(demo)).is_equal("Raider is too far away.")


func test_with_the_switch_on_the_ranged_key_selects_the_nearest_reachable_enemy() -> void:
	var demo := _demo(COVERED)
	demo.handle_action(&"toggle_auto_target")
	assert_bool(demo.handle_action(&"fire")).is_false()
	assert_int(_turn(demo)).is_equal(0)
	assert_int(demo.targeting.selected).is_equal(1)
	assert_that(_marked(demo)).is_equal(Vector2i(4, 2))
	assert_bool(demo.handle_action(&"fire")).is_true()
	assert_int(_turn(demo)).is_equal(1)
	assert_str(_line(demo)).is_equal("You hit Raider for 2 damage.")


func test_with_the_switch_off_and_nothing_selected_the_ranged_key_does_nothing() -> void:
	var demo := _demo(FIELD)
	assert_bool(demo.handle_action(&"fire")).is_false()
	assert_int(_turn(demo)).is_equal(0)
	assert_int(demo.targeting.selected).is_equal(Targeting.NONE)
	assert_str(_line(demo)).is_empty()


func test_the_blocked_line_in_traditional_chinese() -> void:
	TranslationServer.set_locale("zh_TW")
	var demo := _demo(FIELD)
	demo.handle_click(Vector2i(3, 0))
	demo.handle_action(&"fire")
	var expected := _chars(BLOCKED_ZH) + _chars(RAIDER_ZH) + String.chr(0x3002)
	assert_str(_line(demo)).is_equal(expected)
