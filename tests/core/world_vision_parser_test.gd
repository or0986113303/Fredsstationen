extends GdUnitTestSuite
## Validation of the vision data and the vision fields of World
## (specs/005-field-of-view/contracts/vision-format.md, messages V1 to V3; data-model.md "World").

const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")


static func _maps() -> Array:
	return [F.map(&"a", Vector2i(0, 0), F.START)]


static func _full_size_maps() -> Array:
	var rows: Array[String] = []
	for y in 22:
		rows.append(".".repeat(40))
	rows[0] = "@" + ".".repeat(39)
	return [F.map(&"big", Vector2i(0, 0), rows)]


static func _errors(resource: WorldResource) -> PackedStringArray:
	return WorldParser.parse(resource).errors


func test_v1_player_sight_range_below_one() -> void:
	var errors := _errors(V.world(_maps(), V.vision(0, 6)))
	assert_array(Array(errors)).contains(["vision: player sight range 0 is outside 1..40"])


func test_v1_player_sight_range_above_forty() -> void:
	var errors := _errors(V.world(_maps(), V.vision(41, 6)))
	assert_array(Array(errors)).contains(["vision: player sight range 41 is outside 1..40"])


func test_v2_enemy_sight_range_outside_the_bounds() -> void:
	var low := _errors(V.world(_maps(), V.vision(8, 0)))
	assert_array(Array(low)).contains(["vision: enemy sight range 0 is outside 1..40"])
	var high := _errors(V.world(_maps(), V.vision(8, 41)))
	assert_array(Array(high)).contains(["vision: enemy sight range 41 is outside 1..40"])


func test_v3_enemy_kind_sight_range_outside_the_bounds() -> void:
	var combat := C.combat()
	combat.enemy_kinds[0].sight_range = -1
	combat.enemy_kinds[1].sight_range = 41
	var errors := Array(_errors(V.world(_maps(), V.vision(), combat)))
	(
		assert_array(errors)
		. contains(
			[
				(
					"combat: enemy kind 'raider': sight range -1 is outside 0..40 "
					+ "(0 uses the world's enemy sight range)"
				),
				(
					"combat: enemy kind 'brute': sight range 41 is outside 0..40 "
					+ "(0 uses the world's enemy sight range)"
				),
			]
		)
	)


func test_v3_is_checked_without_vision_data() -> void:
	var combat := C.combat()
	combat.enemy_kinds[0].sight_range = 50
	var resource := F.world(_maps())
	resource.combat = combat
	assert_int(_errors(resource).size()).is_equal(1)


func test_the_bounds_one_and_forty_are_accepted_on_small_and_full_size_maps() -> void:
	for maps: Array in [_maps(), _full_size_maps()]:
		var combat := C.combat()
		combat.enemy_kinds[0].sight_range = 1
		combat.enemy_kinds[1].sight_range = 40
		assert_array(Array(_errors(V.world(maps, V.vision(1, 40), combat)))).is_empty()
		assert_array(Array(_errors(V.world(maps, V.vision(40, 1), combat)))).is_empty()


func test_a_world_without_vision_has_no_vision_fields() -> void:
	var world := WorldParser.parse(F.world(_maps())).world
	assert_bool(world.has_vision).is_false()
	assert_int(world.player_sight).is_equal(0)
	assert_array(world.enemy_sight).is_empty()


func test_a_world_with_vision_and_without_combat_uses_the_default_for_its_enemies() -> void:
	var world := WorldParser.parse(V.world(_maps(), V.vision(7, 5))).world
	assert_bool(world.has_vision).is_true()
	assert_int(world.player_sight).is_equal(7)
	assert_array(world.enemy_sight).is_equal([5])
	assert_int(world.sight_of_kind(0)).is_equal(5)


func test_a_kind_override_replaces_the_default() -> void:
	var combat := C.combat()
	combat.enemy_kinds[1].sight_range = 3
	var world := WorldParser.parse(V.world(_maps(), V.vision(8, 6), combat)).world
	assert_int(world.sight_of_kind(0)).is_equal(6)
	assert_int(world.sight_of_kind(1)).is_equal(3)
