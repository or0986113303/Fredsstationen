extends GdUnitTestSuite
## The shipped demo world (data/world/demo_world.tres) is valid and playable (FR-001, FR-017,
## specs/002-linked-maps/contracts/input-and-hud.md "Demo world"; combat data and the enemy
## counts of the rebalance: specs/003-turn-based-combat/contracts/input-and-hud.md "Demo data").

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
		assert_int(map.layout.enemy_starts.size()).is_between(2, 3)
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


## Spec 006 (research.md R14, owner approval 2026-12-15): a third kind, the scavenger.
func test_the_combat_data_parses_with_three_kinds() -> void:
	var combat := _world().combat
	assert_object(combat).is_not_null()
	assert_int(combat.enemy_kinds.size()).is_equal(3)
	assert_that(combat.enemy_kinds[0].id).is_equal(&"raider")
	assert_str(combat.enemy_kinds[0].glyph).is_equal("E")
	assert_that(combat.enemy_kinds[1].id).is_equal(&"brute")
	assert_str(combat.enemy_kinds[1].glyph).is_equal("B")
	assert_that(combat.enemy_kinds[2].id).is_equal(&"scavenger")
	assert_str(combat.enemy_kinds[2].glyph).is_equal("S")
	assert_int(combat.player.max_health).is_equal(20)
	assert_int(combat.rng_seed).is_equal(20261213)


func test_both_kinds_are_used_and_brutes_on_two_maps() -> void:
	var world := _world()
	var maps_with_brutes := 0
	var raiders := 0
	for index in world.maps.size():
		var kinds: Array = world.map_kinds[index]
		raiders += kinds.count(0)
		if kinds.has(1):
			maps_with_brutes += 1
	assert_int(raiders).is_greater(0)
	assert_int(maps_with_brutes).is_equal(2)


func test_no_enemy_starts_within_six_cells_of_the_player() -> void:
	var world := _world()
	var layout := world.maps[world.start_map].layout
	for enemy in layout.enemy_starts:
		var distance := (
			absi(enemy.x - layout.player_start.x) + absi(enemy.y - layout.player_start.y)
		)
		assert_int(distance).is_greater(6)


func test_the_vision_data_is_within_the_bounds() -> void:
	var resource := load(DEMO_WORLD) as WorldResource
	assert_object(resource.vision).is_not_null()
	assert_int(resource.vision.player_sight_range).is_between(1, MapLayoutParser.MAX_WIDTH)
	assert_int(resource.vision.enemy_sight_range).is_between(1, MapLayoutParser.MAX_WIDTH)
	assert_bool(_world().has_vision).is_true()


## Spec 007 (research.md R11, owner approval 2026-12-20): the kinds come from the catalog, so the
## parsed world's kinds are checked, and the list must not be empty.
func test_every_kind_sight_range_is_zero_or_within_the_bounds() -> void:
	var kinds := _world().combat.enemy_kinds
	assert_array(kinds).is_not_empty()
	for kind in kinds:
		assert_int(kind.sight_range).is_between(0, MapLayoutParser.MAX_WIDTH)


func test_the_start_view_is_not_the_whole_map() -> void:
	var world := _world()
	var engine := WorldEngine.new(world)
	var visible := engine.state.visible.count(1)
	assert_int(visible).is_greater(0)
	assert_int(visible).is_less(world.map_size.x * world.map_size.y)


func test_every_combat_name_has_a_translation_row() -> void:
	var csv := FileAccess.get_file_as_string("res://translations/strings.csv")
	var combat := _world().combat
	assert_str(csv).contains("\n%s," % combat.player.name_key)
	for kind in combat.enemy_kinds:
		assert_str(csv).contains("\n%s," % kind.name_key)


func test_the_behavior_data_is_within_the_bounds() -> void:
	var resource := load(DEMO_WORLD) as WorldResource
	var behavior := resource.behavior
	assert_object(behavior).is_not_null()
	assert_int(behavior.wander_radius).is_between(0, BehaviorParser.MAX_RADIUS)
	assert_int(behavior.pause_min).is_between(0, BehaviorParser.MAX_PAUSE)
	assert_int(behavior.pause_max).is_between(behavior.pause_min, BehaviorParser.MAX_PAUSE)
	assert_int(behavior.personalities.size()).is_equal(3)
	assert_bool(_world().has_behavior).is_true()


## Spec 007 (research.md R11, owner approval 2026-12-20): as above, the parsed world's kinds.
func test_every_kind_names_a_valid_initiative_and_personality() -> void:
	var resource := load(DEMO_WORLD) as WorldResource
	var ids: Array[StringName] = []
	for personality in resource.behavior.personalities:
		ids.append(personality.id)
	var kinds := _world().combat.enemy_kinds
	assert_array(kinds).is_not_empty()
	for kind in kinds:
		assert_bool(BehaviorParser.INITIATIVES.has(kind.initiative)).is_true()
		assert_bool(ids.has(kind.personality)).is_true()


func test_a_scavenger_starts_on_the_maps() -> void:
	var world := _world()
	var scavengers := 0
	for index in world.maps.size():
		var kinds: Array = world.map_kinds[index]
		scavengers += kinds.count(2)
	assert_int(scavengers).is_greater_equal(1)
