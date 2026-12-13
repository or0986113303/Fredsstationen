extends GdUnitTestSuite
## Tests of WorldParser messages (specs/002-linked-maps/contracts/world-format.md).

const F := preload("res://tests/core/world_fixtures.gd")


func _errors(resource: WorldResource) -> PackedStringArray:
	return WorldParser.parse(resource).errors


func test_no_maps() -> void:
	var result := WorldParser.parse(F.world([]))
	assert_array(result.errors).contains_exactly(["the world has no maps"])
	assert_object(result.world).is_null()


func test_negative_pursuit_distance() -> void:
	var errors := _errors(F.world([F.map(&"a", Vector2i.ZERO, F.START)], -1))
	assert_array(errors).contains_exactly(["pursuit distance -1 is negative"])


func test_map_without_id() -> void:
	var errors := _errors(
		F.world([F.map(&"a", Vector2i.ZERO, F.START), F.map(&"", Vector2i.ONE, F.OPEN)])
	)
	assert_array(errors).contains_exactly(["map 1 has no id"])


func test_duplicate_id() -> void:
	var resource := F.world(
		[F.map(&"a", Vector2i.ZERO, F.START), F.map(&"a", Vector2i.RIGHT, F.OPEN)]
	)
	assert_array(_errors(resource)).contains_exactly(["map id 'a' is used by maps 0 and 1"])


func test_map_without_name_key() -> void:
	var map := F.map(&"a", Vector2i.ZERO, F.START)
	map.name_key = ""
	assert_array(_errors(F.world([map]))).contains_exactly(["map 'a' has no name key"])


func test_map_without_layout() -> void:
	var map := F.map(&"b", Vector2i.RIGHT, F.OPEN)
	map.layout = null
	var errors := _errors(F.world([F.map(&"a", Vector2i.ZERO, F.START), map]))
	assert_array(errors).contains_exactly(["map 'b' has no layout"])


func test_row_errors_are_prefixed_with_the_map_id() -> void:
	var resource := F.world(
		[F.map(&"a", Vector2i.ZERO, F.START), F.map(&"b", Vector2i.RIGHT, ["...", ".."])]
	)
	assert_array(_errors(resource)).contains_exactly(
		["map 'b': row 1 has 2 cells, expected 3 (the length of row 0)"]
	)


func test_size_mismatch() -> void:
	var resource := F.world(
		[F.map(&"a", Vector2i.ZERO, F.START), F.map(&"b", Vector2i.RIGHT, ["..", ".."])]
	)
	assert_array(_errors(resource)).contains_exactly(
		["map 'b' is 2 x 2 cells, expected 3 x 3 (the size of map 'a')"]
	)


func test_two_maps_on_one_grid_cell() -> void:
	var resource := F.world(
		[F.map(&"a", Vector2i(2, -1), F.START), F.map(&"b", Vector2i(2, -1), F.OPEN)]
	)
	assert_array(_errors(resource)).contains_exactly(
		["maps 'a' and 'b' are both on world cell (2, -1)"]
	)


func test_no_player_start() -> void:
	var resource := F.world(
		[F.map(&"a", Vector2i.ZERO, F.OPEN), F.map(&"b", Vector2i.RIGHT, F.OPEN)]
	)
	assert_array(_errors(resource)).contains_exactly(["the world has no player start '@'"])


func test_second_player_start() -> void:
	var resource := F.world(
		[F.map(&"a", Vector2i.ZERO, F.START), F.map(&"b", Vector2i.RIGHT, F.START)]
	)
	assert_array(_errors(resource)).contains_exactly(
		["map 'b' has a second player start (the first is on map 'a')"]
	)


func test_every_error_is_collected() -> void:
	var no_layout := F.map(&"c", Vector2i(2, 0), F.OPEN)
	no_layout.layout = null
	var resource := (
		F
		. world(
			[
				F.map(&"a", Vector2i.ZERO, F.OPEN),
				F.map(&"a", Vector2i.ZERO, ["..", ".."]),
				no_layout,
			],
			-2
		)
	)
	(
		assert_array(_errors(resource))
		. contains_exactly_in_any_order(
			[
				"pursuit distance -2 is negative",
				"map id 'a' is used by maps 0 and 1",
				"map 'c' has no layout",
				"map 'a' is 2 x 2 cells, expected 3 x 3 (the size of map 'a')",
				"maps 'a' and 'a' are both on world cell (0, 0)",
				"the world has no player start '@'",
			]
		)
	)


func test_a_layout_with_row_errors_is_not_checked_for_size_or_player() -> void:
	var resource := F.world(
		[F.map(&"a", Vector2i.ZERO, F.START), F.map(&"b", Vector2i.RIGHT, ["@.", "."])]
	)
	assert_array(_errors(resource)).contains_exactly(
		["map 'b': row 1 has 1 cells, expected 2 (the length of row 0)"]
	)


func test_unreachable_map_is_a_warning() -> void:
	var walled := F.map(&"a", Vector2i.ZERO, ["..#", ".@#", "..#"])
	var resource := F.world(
		[walled, F.map(&"b", Vector2i.RIGHT, F.OPEN), F.map(&"far", Vector2i(5, 5), F.OPEN)]
	)
	var result := WorldParser.parse(resource)
	assert_array(result.errors).is_empty()
	assert_object(result.world).is_not_null()
	(
		assert_array(result.warnings)
		. contains_exactly(
			[
				"map 'b' cannot be reached from the starting map 'a'",
				"map 'far' cannot be reached from the starting map 'a'",
			]
		)
	)


func test_reachability_follows_neighbors_of_neighbors() -> void:
	var resource := (
		F
		. world(
			[
				F.map(&"a", Vector2i.ZERO, F.START),
				F.map(&"b", Vector2i.RIGHT, F.OPEN),
				F.map(&"c", Vector2i(2, 0), F.OPEN),
			]
		)
	)
	assert_array(WorldParser.parse(resource).warnings).is_empty()
