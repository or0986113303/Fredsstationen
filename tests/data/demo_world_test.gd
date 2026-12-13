extends GdUnitTestSuite
## The shipped demo world (data/world/demo_world.tres) is valid and playable (FR-001, FR-017,
## specs/002-linked-maps/contracts/input-and-hud.md "Demo world").

const DEMO_WORLD := "res://data/world/demo_world.tres"
const MAIN_SCENE := "res://scenes/demo/world_demo.tscn"
const GRID := {
	&"station": Vector2i(0, 0),
	&"woods": Vector2i(1, 0),
	&"marsh": Vector2i(0, 1),
	&"ruins": Vector2i(1, 1),
}


func _world() -> World:
	var resource := load(DEMO_WORLD) as WorldResource
	assert_object(resource).is_not_null()
	var result := WorldParser.parse(resource)
	assert_array(result.errors).is_empty()
	assert_array(result.warnings).is_empty()
	return result.world


func test_four_maps_on_the_grid() -> void:
	var world := _world()
	assert_int(world.maps.size()).is_equal(4)
	assert_that(world.map_size).is_equal(Vector2i(24, 14))
	for map in world.maps:
		assert_bool(GRID.has(map.id)).is_true()
		assert_that(map.grid_cell).is_equal(GRID[map.id])
		assert_int(map.layout.enemy_starts.size()).is_between(3, 4)
	assert_that(world.maps[world.start_map].id).is_equal(&"station")
	assert_int(world.pursuit_distance).is_equal(6)


func test_every_shared_edge_has_two_openings() -> void:
	var world := _world()
	for index in world.maps.size():
		for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var next := world.neighbor(index, direction)
			if next < 0:
				continue
			var openings := 0
			var count := world.map_size.y if direction.x != 0 else world.map_size.x
			for i in count:
				var cell := Vector2i(world.map_size.x - 1, i)
				if direction == Vector2i.DOWN:
					cell = Vector2i(i, world.map_size.y - 1)
				var facing := world.entry_cell(cell, direction)
				if (
					world.maps[index].layout.is_floor(cell)
					and world.maps[next].layout.is_floor(facing)
				):
					openings += 1
			assert_int(openings).is_greater_equal(2)


func test_every_map_name_has_a_translation_row() -> void:
	var csv := FileAccess.get_file_as_string("res://translations/strings.csv")
	for map in _world().maps:
		assert_str(csv).contains("\n%s," % map.name_key)


func test_the_world_demo_is_the_main_scene() -> void:
	assert_str(ProjectSettings.get_setting("application/run/main_scene")).is_equal(MAIN_SCENE)
