extends GdUnitTestSuite
## Every documented sight value reaches the rules (SC-006; User Story 3 scenario 1;
## specs/005-field-of-view/contracts/vision-format.md, data-model.md "VisionResource",
## "CombatantResource").

const C := preload("res://tests/core/combat_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")


func test_the_player_sight_range_sets_the_size_of_the_view() -> void:
	var rows: Array[String] = ["@........."]
	var small := V.single(rows, V.vision(2, 6))
	var large := V.single(rows, V.vision(5, 6))
	assert_int(small.state.visible.count(1)).is_equal(3)
	assert_int(large.state.visible.count(1)).is_equal(6)


func test_the_enemy_sight_range_decides_whether_an_enemy_chases() -> void:
	var rows: Array[String] = ["@....E"]
	var blind := V.single(rows, V.vision(8, 4))
	blind.wait()
	assert_vector(blind.state.maps[0].enemies[0]).is_equal(Vector2i(5, 0))
	var seeing := V.single(rows, V.vision(8, 5))
	seeing.wait()
	assert_vector(seeing.state.maps[0].enemies[0]).is_equal(Vector2i(4, 0))


func test_a_kind_sight_range_overrides_the_default() -> void:
	var rows: Array[String] = ["@....E"]
	var combat := C.fixed(0, 2, 2)
	combat.enemy_kinds[0].sight_range = 5
	var engine := V.single(rows, V.vision(8, 4), combat)
	engine.wait()
	assert_vector(engine.state.maps[0].enemies[0]).is_equal(Vector2i(4, 0))


func test_a_kind_without_its_own_range_uses_the_default() -> void:
	var rows: Array[String] = ["@....E"]
	var engine := V.single(rows, V.vision(8, 4), C.fixed(0, 2, 2))
	engine.wait()
	assert_vector(engine.state.maps[0].enemies[0]).is_equal(Vector2i(5, 0))


func test_a_world_without_combat_uses_the_default_for_every_enemy() -> void:
	var rows: Array[String] = ["E....@....E"]
	var engine := V.single(rows, V.vision(8, 5))
	engine.wait()
	assert_array(engine.state.maps[0].enemies).is_equal([Vector2i(1, 0), Vector2i(9, 0)])
	var short := V.single(rows, V.vision(8, 4))
	short.wait()
	assert_array(short.state.maps[0].enemies).is_equal([Vector2i(0, 0), Vector2i(10, 0)])
