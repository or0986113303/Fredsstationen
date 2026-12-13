extends GdUnitTestSuite
## Tests of GameState (specs/001-grid-turn-movement/data-model.md "GameState").

var _layout: MapLayout


func before_test() -> void:
	_layout = MapLayoutParser.parse(PackedStringArray(["#####", "#@.E#", "#E..#", "#####"])).layout


func test_initial_state_uses_the_starts() -> void:
	var state := GameState.initial(_layout)
	assert_that(state.player).is_equal(Vector2i(1, 1))
	assert_array(state.enemies).is_equal(_layout.enemy_starts)
	assert_int(state.turn).is_equal(0)


func test_initial_state_does_not_share_the_enemy_list() -> void:
	var state := GameState.initial(_layout)
	state.enemies[0] = Vector2i(2, 2)
	assert_that(_layout.enemy_starts[0]).is_equal(Vector2i(3, 1))


func test_is_occupied() -> void:
	var state := GameState.initial(_layout)
	assert_bool(state.is_occupied(Vector2i(1, 1))).is_true()
	assert_bool(state.is_occupied(Vector2i(3, 1))).is_true()
	assert_bool(state.is_occupied(Vector2i(1, 2))).is_true()
	assert_bool(state.is_occupied(Vector2i(2, 1))).is_false()


func test_duplicate_state_is_independent() -> void:
	var state := GameState.initial(_layout)
	var copy := state.duplicate_state()
	assert_bool(copy.equals(state)).is_true()
	copy.player = Vector2i(2, 1)
	copy.enemies[1] = Vector2i(2, 2)
	copy.turn = 3
	assert_that(state.player).is_equal(Vector2i(1, 1))
	assert_that(state.enemies[1]).is_equal(Vector2i(1, 2))
	assert_int(state.turn).is_equal(0)


func test_equals_compares_every_field() -> void:
	var state := GameState.initial(_layout)
	var other := state.duplicate_state()
	assert_bool(state.equals(other)).is_true()
	other.turn = 1
	assert_bool(state.equals(other)).is_false()
	other = state.duplicate_state()
	other.player = Vector2i(2, 1)
	assert_bool(state.equals(other)).is_false()
	other = state.duplicate_state()
	other.enemies[0] = Vector2i(2, 2)
	assert_bool(state.equals(other)).is_false()
	assert_bool(state.equals(null)).is_false()
