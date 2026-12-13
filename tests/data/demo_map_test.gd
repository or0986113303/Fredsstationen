extends GdUnitTestSuite
## The shipped demo map (data/maps/demo_map.tres) is valid and playable (FR-001, FR-002).

const DEMO_MAP := "res://data/maps/demo_map.tres"


func test_demo_map_parses_and_fits_the_screen() -> void:
	var resource := load(DEMO_MAP) as MapLayoutResource
	assert_object(resource).is_not_null()
	var result := MapLayoutParser.parse(resource.rows)
	assert_array(result.errors).is_empty()
	assert_int(result.layout.width).is_less_equal(MapLayoutParser.MAX_WIDTH)
	assert_int(result.layout.height).is_less_equal(MapLayoutParser.MAX_HEIGHT)
	assert_int(result.layout.enemy_starts.size()).is_greater_equal(2)
