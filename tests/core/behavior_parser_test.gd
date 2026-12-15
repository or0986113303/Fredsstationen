extends GdUnitTestSuite
## Behavior data validation through WorldParser: messages B1-B14, bounds and defaults
## (specs/006-enemy-ai/contracts/behavior-format.md).

const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
const B := preload("res://tests/core/behavior_fixtures.gd")

const ROWS: Array[String] = ["@..E", "...B"]


func _maps() -> Array:
	return [F.map(&"a", Vector2i(0, 0), ROWS)]


func _errors(behavior: BehaviorResource, combat: CombatResource = null) -> PackedStringArray:
	return B.errors(B.world(_maps(), behavior, combat if combat != null else B.combat()))


func _parse(behavior: BehaviorResource, combat: CombatResource = null) -> World:
	var result := WorldParser.parse(
		B.world(_maps(), behavior, combat if combat != null else B.combat())
	)
	assert_array(Array(result.errors)).is_empty()
	return result.world


func test_b1_behavior_without_vision_is_reported_with_every_other_problem() -> void:
	var resource := B.world(_maps(), B.behavior(41), B.combat())
	resource.vision = null
	var errors := B.errors(resource)
	(
		assert_array(Array(errors))
		. contains(
			[
				"behavior: the world has behavior data but no vision data",
				"behavior: wander radius 41 is outside 0..40",
			]
		)
	)


func test_b2_wander_radius_outside_its_bounds() -> void:
	assert_array(Array(_errors(B.behavior(-1)))).contains(
		["behavior: wander radius -1 is outside 0..40"]
	)


func test_b3_to_b5_pause_bounds() -> void:
	assert_array(Array(_errors(B.behavior(2, -1, 3)))).contains(
		["behavior: pause minimum -1 is outside 0..20"]
	)
	assert_array(Array(_errors(B.behavior(2, 0, 21)))).contains(
		["behavior: pause maximum 21 is outside 0..20"]
	)
	assert_array(Array(_errors(B.behavior(2, 3, 2)))).contains(
		["behavior: pause minimum 3 is above the maximum 2"]
	)


func test_b6_a_personality_without_an_id() -> void:
	var behavior := B.behavior()
	behavior.personalities.append(B.personality(&"", &"never"))
	behavior.personalities.append(null)
	assert_array(Array(_errors(behavior))).contains(
		["behavior: personality 3 has no id", "behavior: personality 4 has no id"]
	)


func test_b7_a_personality_id_used_twice() -> void:
	var behavior := B.behavior()
	behavior.personalities.append(B.personality(&"timid", &"never"))
	assert_array(Array(_errors(behavior))).contains(
		["behavior: personality id 'timid' is used by personalities 2 and 3"]
	)


func test_b8_an_unknown_flee_rule() -> void:
	var behavior := B.behavior()
	behavior.personalities[0].flee = &"brave"
	assert_array(Array(_errors(behavior))).contains(
		["behavior: personality 'steadfast': flee rule 'brave' is not never, wounded or on_sight"]
	)


func test_b9_a_wounded_threshold_outside_its_bounds() -> void:
	var behavior := B.behavior()
	behavior.personalities[1].wounded_threshold = 0
	behavior.personalities.append(B.personality(&"rash", &"wounded", 100))
	(
		assert_array(Array(_errors(behavior)))
		. contains(
			[
				"behavior: personality 'cautious': wounded threshold 0 is outside 1..99",
				"behavior: personality 'rash': wounded threshold 100 is outside 1..99",
			]
		)
	)


func test_a_threshold_is_not_checked_for_other_flee_rules() -> void:
	var behavior := B.behavior()
	behavior.personalities[2].wounded_threshold = 500
	assert_array(Array(_errors(behavior))).is_empty()


func test_b10_the_default_personality_must_be_an_id() -> void:
	assert_array(Array(_errors(B.behavior(0, 0, 0, 7, &"")))).contains(
		["behavior: default personality '' is not a personality id"]
	)
	assert_array(Array(_errors(B.behavior(0, 0, 0, 7, &"ghost")))).contains(
		["behavior: default personality 'ghost' is not a personality id"]
	)


func test_b11_the_default_initiative_must_be_known() -> void:
	assert_array(Array(_errors(B.behavior(0, 0, 0, 7, &"steadfast", &"")))).contains(
		["behavior: default initiative '' is not high, medium or low"]
	)
	assert_array(Array(_errors(B.behavior(0, 0, 0, 7, &"steadfast", &"eager")))).contains(
		["behavior: default initiative 'eager' is not high, medium or low"]
	)


func test_b12_and_b13_a_kind_naming_unknown_values() -> void:
	var combat := B.combat([&"eager", &"ghost"])
	(
		assert_array(Array(_errors(B.behavior(), combat)))
		. contains(
			[
				"behavior: enemy kind 'raider': personality 'ghost' is not a personality id",
				"behavior: enemy kind 'raider': initiative 'eager' is not high, medium or low",
			]
		)
	)


func test_b14_a_kind_naming_values_without_behavior_data() -> void:
	var resource := B.world(_maps(), null, B.combat([&"low", &""], [&"", &"timid"]))
	var tail := "names a personality or an initiative, but the world has no behavior data"
	(
		assert_array(Array(B.errors(resource)))
		. contains(
			[
				"behavior: enemy kind 'raider': %s" % tail,
				"behavior: enemy kind 'brute': %s" % tail,
			]
		)
	)


func test_the_bounds_are_accepted() -> void:
	_parse(B.behavior(0, 0, 20))
	_parse(B.behavior(40, 20, 20))
	var behavior := B.behavior()
	behavior.personalities[1].wounded_threshold = 1
	_parse(behavior)
	behavior.personalities[1].wounded_threshold = 99
	_parse(behavior)


func test_every_seed_is_valid() -> void:
	for value: int in [-5, 0, 9223372036854775807, -9223372036854775807]:
		var world := _parse(B.behavior(2, 0, 1, value))
		assert_int(world.behavior.rng_seed).is_equal(value)


func test_a_world_without_behavior_data_gets_the_builtin_behavior() -> void:
	var resource := B.world(_maps(), null, C.combat())
	var result := WorldParser.parse(resource)
	assert_array(Array(result.errors)).is_empty()
	var world := result.world
	assert_bool(world.has_behavior).is_false()
	assert_array(world.behavior.initiative).is_equal(
		[EnemyBehavior.Initiative.HIGH, EnemyBehavior.Initiative.HIGH]
	)
	assert_array(world.behavior.flee).is_equal([EnemyBehavior.Flee.NEVER, EnemyBehavior.Flee.NEVER])
	assert_int(world.behavior.wander_radius).is_equal(0)


func test_kinds_take_their_own_values_or_the_defaults() -> void:
	var combat := B.combat([&"", &""], [&"low", &"cautious"])
	var world := _parse(B.behavior(3, 1, 2, 7, &"timid", &"medium"), combat)
	assert_bool(world.has_behavior).is_true()
	assert_array(world.behavior.initiative).is_equal(
		[EnemyBehavior.Initiative.MEDIUM, EnemyBehavior.Initiative.LOW]
	)
	assert_array(world.behavior.flee).is_equal(
		[EnemyBehavior.Flee.ON_SIGHT, EnemyBehavior.Flee.WOUNDED]
	)
	assert_array(world.behavior.threshold).is_equal([0, 40])
	assert_int(world.behavior.wander_radius).is_equal(3)
	assert_int(world.behavior.pause_min).is_equal(1)
	assert_int(world.behavior.pause_max).is_equal(2)


func test_a_world_without_combat_uses_the_defaults_for_its_one_kind() -> void:
	var maps := [F.map(&"a", Vector2i(0, 0), ["@..E"])]
	var result := WorldParser.parse(B.world(maps, B.behavior(0, 0, 0, 7, &"timid", &"low")))
	assert_array(Array(result.errors)).is_empty()
	assert_array(result.world.behavior.initiative).is_equal([EnemyBehavior.Initiative.LOW])
	assert_array(result.world.behavior.flee).is_equal([EnemyBehavior.Flee.ON_SIGHT])
