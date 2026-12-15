extends GdUnitTestSuite
## Selection queries and attacks limited to visible enemies (FR-005; research.md R9;
## specs/005-field-of-view/contracts/vision-engine.md "Queries").

const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")
## Player range 3: the enemy at (2, 0) (id 0) is visible, the one at (5, 0) (id 1) is not, though
## the ranged attack (range 6) could reach it.
const ROWS: Array[String] = ["@.E..E...."]


static func _engine() -> WorldEngine:
	return V.single(ROWS, V.vision(3, 6), C.fixed(0, 2, 2))


func test_enemy_ids_and_targets_skip_enemies_that_are_not_visible() -> void:
	var engine := _engine()
	assert_array(engine.enemy_ids()).is_equal([0])
	assert_array(engine.enemy_ids(&"ranged")).is_equal([0])
	assert_array(engine.targets(&"ranged")).is_equal([Vector2i(2, 0)])


func test_enemy_at_finds_no_enemy_on_a_cell_that_is_not_visible() -> void:
	var engine := _engine()
	assert_int(engine.enemy_at(Vector2i(2, 0))).is_equal(0)
	assert_int(engine.enemy_at(Vector2i(5, 0))).is_equal(-1)


func test_enemy_cell_is_not_filtered() -> void:
	var engine := _engine()
	assert_vector(engine.enemy_cell(1)).is_equal(Vector2i(5, 0))


func test_an_attack_on_a_cell_that_is_not_visible_is_refused() -> void:
	var engine := _engine()
	var before := engine.state.duplicate_state()
	var signals := [0]
	engine.state_changed.connect(func() -> void: signals[0] += 1)
	assert_bool(engine.attack(&"ranged", Vector2i(5, 0))).is_false()
	assert_bool(engine.state.equals(before)).is_true()
	assert_int(signals[0]).is_equal(0)


func test_an_attack_on_a_visible_enemy_still_runs_the_turn() -> void:
	var engine := _engine()
	assert_bool(engine.attack(&"ranged", Vector2i(2, 0))).is_true()
	assert_int(engine.state.turn).is_equal(1)


func test_keep_only_drops_a_selected_enemy_that_left_the_view() -> void:
	var engine := _engine()
	var targeting := Targeting.new()
	targeting.click(0)
	engine.state.maps[0].enemies[0] = Vector2i(9, 0)
	engine.wait()
	targeting.keep_only(engine.enemy_ids())
	assert_int(targeting.selected).is_equal(Targeting.NONE)


func test_a_world_without_vision_keeps_every_enemy_selectable() -> void:
	var engine := C.engine([F.map(&"a", Vector2i(0, 0), ROWS)], C.fixed(0, 2, 2))
	assert_array(engine.enemy_ids()).is_equal([0, 1])
	assert_int(engine.enemy_at(Vector2i(5, 0))).is_equal(1)
