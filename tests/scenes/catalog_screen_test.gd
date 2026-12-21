extends GdUnitTestSuite
## The catalog screen in the world demo (specs/007-data-layer/contracts/view-and-input.md "Catalog
## screen"; spec.md User Story 3 scenarios 1 to 3, FR-018): groups, order and names, the rows of
## every shipped entry, opening and closing, and no effect on the world while open.

const DEMO_SCENE := "res://scenes/demo/world_demo.tscn"
const DEMO_WORLD := "res://data/world/demo_world.tres"
const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
const K := preload("res://tests/core/catalog_fixtures.gd")

const NEXT: Array[String] = ["@E......", "........", "........"]

var _locale: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")


func after_test() -> void:
	TranslationServer.set_locale(_locale)
	Input.action_release(&"move_down")


func _demo(world: WorldResource = null) -> WorldDemo:
	var demo := auto_free(load(DEMO_SCENE).instantiate()) as WorldDemo
	demo.world = world if world != null else load(DEMO_WORLD) as WorldResource
	add_child(demo)
	return demo


static func _small(data: Dictionary = K.plain()) -> WorldResource:
	var world := F.world([F.map(&"station", Vector2i(0, 0), NEXT)])
	world.combat = K.combat(K.write("screen", data), [&"raider", &"brute", &"scavenger"])
	world.combat.hit_chance_min = 100
	world.combat.hit_chance_max = 100
	return world


static func _screen(demo: WorldDemo) -> CatalogScreen:
	return demo.get_node("Hud/CatalogScreen") as CatalogScreen


static func _list(demo: WorldDemo) -> ItemList:
	return _screen(demo).get_node("List") as ItemList


static func _value_text(row: Dictionary) -> String:
	if row.has("value"):
		return str(row.value)
	var names := PackedStringArray()
	for key: String in row.value_keys:
		names.append(TranslationServer.translate(key))
	return ", ".join(names)


func test_the_groups_list_every_entry_in_catalog_order_by_name() -> void:
	var demo := _demo()
	assert_bool(_screen(demo).visible).is_false()
	demo.handle_action(&"toggle_catalog")
	assert_bool(_screen(demo).visible).is_true()
	var catalog := demo.world_engine.world.catalog
	var expected := PackedStringArray(["Items"])
	for item in catalog.items:
		expected.append(tr(item.name_key))
	expected.append("Skills")
	for skill in catalog.skills:
		expected.append(tr(skill.name_key))
	expected.append("Monsters")
	for monster in catalog.monsters:
		expected.append(tr(monster.name_key))
	var list := _list(demo)
	var shown := PackedStringArray()
	for index in list.item_count:
		shown.append(list.get_item_text(index))
	assert_array(Array(shown)).is_equal(Array(expected))
	for heading: int in [
		0, catalog.items.size() + 1, catalog.items.size() + catalog.skills.size() + 2
	]:
		assert_bool(list.is_item_selectable(heading)).is_false()
	assert_object(_screen(demo).selected_entry).is_same(catalog.items[0])


func test_every_shipped_entry_shows_its_name_description_and_rows() -> void:
	var demo := _demo()
	demo.handle_action(&"toggle_catalog")
	var screen := _screen(demo)
	var list := _list(demo)
	var visited := 0
	for index in list.item_count:
		if not list.is_item_selectable(index):
			continue
		screen.select_index(index)
		var entry: Variant = screen.selected_entry
		visited += 1
		var name_label := screen.get_node("NameLabel") as Label
		var description := screen.get_node("DescriptionLabel") as Label
		assert_str(name_label.text).is_equal(tr(entry.name_key))
		assert_str(description.text).is_equal(tr(entry.description_key))
		var lines := PackedStringArray()
		for row: Dictionary in CatalogView.rows(entry):
			lines.append("%s: %s" % [tr(row.label_key), _value_text(row)])
		assert_str((screen.get_node("ValuesLabel") as Label).text).is_equal("\n".join(lines))
	var catalog := demo.world_engine.world.catalog
	assert_int(visited).is_equal(
		catalog.items.size() + catalog.skills.size() + catalog.monsters.size()
	)


func test_up_and_down_move_over_the_headings() -> void:
	var demo := _demo()
	demo.handle_action(&"toggle_catalog")
	var screen := _screen(demo)
	var catalog := demo.world_engine.world.catalog
	for _step in catalog.items.size():
		demo.handle_action(&"move_down")
	assert_object(screen.selected_entry).is_same(catalog.skills[0])
	demo.handle_action(&"move_up")
	assert_object(screen.selected_entry).is_same(catalog.items[catalog.items.size() - 1])
	screen.select_index(0)
	assert_object(screen.selected_entry).is_same(catalog.items[catalog.items.size() - 1])


func test_c_and_esc_close_the_screen_and_keep_the_selection() -> void:
	var demo := _demo(_small())
	demo.handle_click(Vector2i(1, 0))
	var selected := demo.targeting.selected
	assert_int(selected).is_not_equal(Targeting.NONE)
	demo.handle_action(&"toggle_catalog")
	assert_bool(demo.catalog_open()).is_true()
	demo.handle_action(&"toggle_catalog")
	assert_bool(demo.catalog_open()).is_false()
	demo.handle_action(&"toggle_catalog")
	demo.handle_action(&"cancel")
	assert_bool(demo.catalog_open()).is_false()
	assert_int(demo.targeting.selected).is_equal(selected)
	assert_int(demo.world_engine.state.turn).is_equal(0)


func test_keys_and_clicks_change_nothing_while_open() -> void:
	var demo := _demo(_small())
	demo.handle_click(Vector2i(1, 0))
	var selected := demo.targeting.selected
	var before := demo.world_engine.state.duplicate_state()
	demo.handle_action(&"toggle_catalog")
	for action: StringName in [
		&"move_left",
		&"move_right",
		&"move_up",
		&"move_down",
		&"wait_turn",
		&"attack_melee",
		&"fire",
		&"skill_1",
		&"skill_3",
		&"target_next",
		&"toggle_auto_target",
		&"restart",
	]:
		assert_bool(demo.handle_action(action)).is_false()
	assert_bool(demo.handle_click(Vector2i(4, 1))).is_false()
	assert_bool(demo.catalog_open()).is_true()
	assert_bool(demo.world_engine.state.equals(before)).is_true()
	assert_int(demo.targeting.selected).is_equal(selected)
	assert_bool(demo.targeting.auto_targeting).is_false()


func test_a_held_move_stops_when_the_screen_opens() -> void:
	var demo := _demo(_small())
	Input.action_press(&"move_down")
	var press := InputEventAction.new()
	press.action = &"move_down"
	press.pressed = true
	demo._unhandled_input(press)
	demo._process(0.0)
	assert_int(demo.world_engine.state.turn).is_equal(1)
	demo.handle_action(&"toggle_catalog")
	demo.handle_action(&"toggle_catalog")
	demo._process(1.0)
	demo._process(1.0)
	assert_int(demo.world_engine.state.turn).is_equal(1)


func test_c_does_nothing_without_a_catalog() -> void:
	var world := F.world([F.map(&"station", Vector2i(0, 0), NEXT)])
	world.combat = C.fixed(100, 1, 1)
	var demo := _demo(world)
	assert_bool(demo.handle_action(&"toggle_catalog")).is_false()
	assert_bool(demo.catalog_open()).is_false()


func test_after_defeat_c_keeps_the_screen_closed_and_restart_works() -> void:
	var demo := _demo(_small())
	demo.world_engine.state.player_health = 1
	demo.handle_action(&"wait_turn")
	assert_bool(demo.world_engine.state.is_defeated()).is_true()
	var combat_label := demo.get_node("Hud/CombatLabel") as Label
	var line := tr("combat.log.player_defeated")
	assert_str(combat_label.text).is_equal(line)
	demo.handle_action(&"toggle_catalog")
	assert_bool(demo.catalog_open()).is_false()
	assert_str(combat_label.text).is_equal(line)
	assert_bool(demo.handle_action(&"restart")).is_true()
	assert_bool(demo.world_engine.state.is_defeated()).is_false()
	demo.handle_action(&"toggle_catalog")
	assert_bool(demo.catalog_open()).is_true()
