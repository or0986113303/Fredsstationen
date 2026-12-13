extends GdUnitTestSuite
## Tests of World and WorldMap built by WorldParser
## (specs/002-linked-maps/data-model.md "Static world").

const F := preload("res://tests/core/world_fixtures.gd")


func test_valid_world() -> void:
	var result := WorldParser.parse(F.square())
	assert_array(result.errors).is_empty()
	assert_array(result.warnings).is_empty()
	var world := result.world
	assert_int(world.maps.size()).is_equal(4)
	assert_that(world.maps[1].id).is_equal(&"b")
	assert_str(world.maps[1].name_key).is_equal("map.test.b.name")
	assert_that(world.maps[1].grid_cell).is_equal(Vector2i(1, 0))
	assert_that(world.maps[1].layout.enemy_starts[0]).is_equal(Vector2i(2, 1))
	assert_that(world.map_size).is_equal(Vector2i(3, 3))
	assert_int(world.pursuit_distance).is_equal(6)
	assert_int(world.start_map).is_equal(0)


func test_start_map_is_the_one_holding_the_player() -> void:
	var resource := F.world(
		[F.map(&"a", Vector2i(0, 0), F.OPEN), F.map(&"b", Vector2i(1, 0), F.START)]
	)
	assert_int(WorldParser.parse(resource).world.start_map).is_equal(1)


func test_neighbors() -> void:
	var world := WorldParser.parse(F.square()).world
	assert_int(world.neighbor(0, Vector2i.RIGHT)).is_equal(1)
	assert_int(world.neighbor(0, Vector2i.DOWN)).is_equal(2)
	assert_int(world.neighbor(0, Vector2i.LEFT)).is_equal(-1)
	assert_int(world.neighbor(0, Vector2i.UP)).is_equal(-1)
	assert_int(world.neighbor(3, Vector2i.LEFT)).is_equal(2)
	assert_int(world.neighbor(3, Vector2i.UP)).is_equal(1)
	assert_int(world.neighbor(3, Vector2i.RIGHT)).is_equal(-1)


func test_neighbors_with_negative_grid_cells_and_gaps() -> void:
	var resource := (
		F
		. world(
			[
				F.map(&"a", Vector2i(0, 0), F.START),
				F.map(&"w", Vector2i(-1, 0), F.OPEN),
				F.map(&"far", Vector2i(3, 0), F.OPEN),
			]
		)
	)
	var world := WorldParser.parse(resource).world
	assert_int(world.neighbor(0, Vector2i.LEFT)).is_equal(1)
	assert_int(world.neighbor(1, Vector2i.RIGHT)).is_equal(0)
	assert_int(world.neighbor(0, Vector2i.RIGHT)).is_equal(-1)


func test_entry_cell() -> void:
	var world := WorldParser.parse(F.square()).world
	assert_that(world.entry_cell(Vector2i(2, 1), Vector2i.RIGHT)).is_equal(Vector2i(0, 1))
	assert_that(world.entry_cell(Vector2i(0, 1), Vector2i.LEFT)).is_equal(Vector2i(2, 1))
	assert_that(world.entry_cell(Vector2i(1, 2), Vector2i.DOWN)).is_equal(Vector2i(1, 0))
	assert_that(world.entry_cell(Vector2i(1, 0), Vector2i.UP)).is_equal(Vector2i(1, 2))


## Three 5x5 maps: open (with the player), a wall at (1, 2), and a left column ". # . . .".
func _five() -> World:
	var resource := (
		F
		. world(
			[
				F.map(&"open", Vector2i(0, 0), [".....", ".....", "..@..", ".....", "....."]),
				F.map(&"wall", Vector2i(1, 0), [".....", ".....", ".#...", ".....", "....."]),
				F.map(&"door", Vector2i(2, 0), [".....", "#....", ".....", ".....", "....."]),
			]
		)
	)
	var result := WorldParser.parse(resource)
	assert_array(result.errors).is_empty()
	return result.world


func test_is_edge() -> void:
	var world := _five()
	for cell: Vector2i in [Vector2i(0, 2), Vector2i(4, 4), Vector2i(2, 0), Vector2i(3, 4)]:
		assert_bool(world.is_edge(cell)).is_true()
	for cell: Vector2i in [Vector2i(2, 2), Vector2i(1, 3), Vector2i(3, 1)]:
		assert_bool(world.is_edge(cell)).is_false()


func test_home_inward() -> void:
	var world := _five()
	assert_that(world.home_inward(0, Vector2i(0, 2), Vector2i.RIGHT)).is_equal(Vector2i(1, 2))
	assert_that(world.home_inward(0, Vector2i(4, 2), Vector2i.LEFT)).is_equal(Vector2i(3, 2))
	assert_that(world.home_inward(0, Vector2i(2, 0), Vector2i.DOWN)).is_equal(Vector2i(2, 1))
	assert_that(world.home_inward(0, Vector2i(2, 4), Vector2i.UP)).is_equal(Vector2i(2, 3))
	# A wall right behind the arrival cell: the arrival cell itself.
	assert_that(world.home_inward(1, Vector2i(0, 2), Vector2i.RIGHT)).is_equal(Vector2i(0, 2))
	# Along an edge row every inward cell is on an edge up to the far side.
	assert_that(world.home_inward(0, Vector2i(0, 0), Vector2i.RIGHT)).is_equal(Vector2i(0, 0))


func test_arrival_cell() -> void:
	var world := _five()
	var none := Vector2i(-1, -1)
	var right := Vector2i.RIGHT
	var taken: Array[Vector2i] = []
	assert_that(world.arrival_cell(2, Vector2i(0, 3), right, taken)).is_equal(Vector2i(0, 3))
	taken.append(Vector2i(0, 3))
	# (0, 2) and (0, 4) are both one cell away: the smaller index wins.
	assert_that(world.arrival_cell(2, Vector2i(0, 3), right, taken)).is_equal(Vector2i(0, 2))
	taken.append(Vector2i(0, 2))
	assert_that(world.arrival_cell(2, Vector2i(0, 3), right, taken)).is_equal(Vector2i(0, 4))
	taken.append(Vector2i(0, 4))
	# The wall at (0, 1) ends the opening: (0, 0) is free but not part of it.
	assert_that(world.arrival_cell(2, Vector2i(0, 3), right, taken)).is_equal(none)


func test_arrival_cell_on_a_horizontal_edge() -> void:
	var world := _five()
	var taken: Array[Vector2i] = [Vector2i(2, 4)]
	var arrival := world.arrival_cell(0, Vector2i(2, 4), Vector2i.UP, taken)
	assert_that(arrival).is_equal(Vector2i(1, 4))


func test_distance_to_edge() -> void:
	var world := WorldParser.parse(F.square()).world
	assert_int(world.distance_to_edge(Vector2i(0, 1), Vector2i.RIGHT)).is_equal(2)
	assert_int(world.distance_to_edge(Vector2i(0, 1), Vector2i.LEFT)).is_equal(0)
	assert_int(world.distance_to_edge(Vector2i(1, 0), Vector2i.DOWN)).is_equal(2)
	assert_int(world.distance_to_edge(Vector2i(1, 0), Vector2i.UP)).is_equal(0)
