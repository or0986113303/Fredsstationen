extends GdUnitTestSuite
## Tests of the stable enemy ids and the WorldEngine queries on them
## (specs/003-turn-based-combat/data-model.md "MapState (changed)", "Pursuer (changed)",
## "WorldEngine (changed)"; research.md R13).

const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
const NO_CELL := Vector2i(-1, -1)
## Player at (3, 2); ids in reading order: (0,0) 0, (6,0) 1, (0,2) 2, (6,2) 3, (1,3) 4, (5,3) 5,
## (3,4) 6; the wall at (1, 2) covers id 2 from the ranged attack.
const SPREAD: Array[String] = ["E.....E", ".......", "E#.@..E", ".E...E.", "...E..."]


## A WorldEngine on maps with the pursuit distance and combat data (null: no combat).
func _engine(maps: Array, resource: CombatResource, distance: int = 6) -> WorldEngine:
	var world_resource := F.world(maps, distance)
	world_resource.combat = resource
	var result := WorldParser.parse(world_resource)
	assert(result.errors.is_empty(), "test world: %s" % [result.errors])
	return WorldEngine.new(result.world)


func _ints(list: Array) -> Array[int]:
	var values: Array[int] = []
	for value: int in list:
		values.append(value)
	return values


func _two_maps(resource: CombatResource) -> WorldEngine:
	return _engine(
		[
			F.map(&"a", Vector2i(0, 0), ["E...E", ".....", "E.@.."]),
			F.map(&"b", Vector2i(1, 0), [".....", "..E..", "....."]),
		],
		resource
	)


func test_ids_follow_world_order_and_reading_order() -> void:
	for resource: CombatResource in [C.fixed(0, 1, 1), null]:
		var state := _two_maps(resource).state
		assert_that(state.maps[0].ids).is_equal(_ints([0, 1, 2]))
		assert_that(state.maps[1].ids).is_equal(_ints([3]))


func test_an_enemy_keeps_its_id_when_it_chases() -> void:
	var engine := _engine([F.map(&"a", Vector2i(0, 0), SPREAD)], C.fixed(0, 1, 1))
	var before := engine.state.maps[0].ids.duplicate()
	assert_bool(engine.wait()).is_true()
	var map := engine.state.maps[0]
	assert_that(map.ids).is_equal(before)
	for index in map.enemies.size():
		assert_int(engine.enemy_at(map.enemies[index])).is_equal(map.ids[index])
		assert_that(engine.enemy_cell(map.ids[index])).is_equal(map.enemies[index])


func test_an_enemy_keeps_its_id_when_it_walks_home() -> void:
	var engine := _engine(
		[
			F.map(&"a", Vector2i(0, 0), ["E...", "....", "...@"]),
			F.map(&"b", Vector2i(1, 0), ["....", "....", "...."]),
		],
		C.fixed(0, 1, 1),
		0
	)
	assert_bool(engine.wait()).is_true()
	assert_that(engine.state.maps[0].enemies[0]).is_not_equal(Vector2i(0, 0))
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
	for step in 4:
		engine.wait()
	assert_that(engine.state.maps[0].enemies[0]).is_equal(Vector2i(0, 0))
	assert_that(engine.state.maps[0].ids).is_equal(_ints([0]))


func test_a_pursuer_carries_its_id_to_the_new_map() -> void:
	var engine := _engine(
		[
			F.map(&"a", Vector2i(0, 0), ["....E", "....@", "E...."]),
			F.map(&"b", Vector2i(1, 0), [".....", ".....", "....."]),
		],
		C.fixed(0, 1, 1)
	)
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
	var state := engine.state
	assert_int(state.current_map).is_equal(1)
	# The enemy on the crossed edge (distance 0) arrives at the end of the crossing turn.
	assert_that(state.maps[1].ids).is_equal(_ints([0]))
	assert_that(engine.enemy_cell(0)).is_equal(state.maps[1].enemies[0])
	assert_that(engine.enemy_cell(1)).is_equal(NO_CELL)


func test_a_pursuer_in_transit_holds_its_id() -> void:
	var engine := _engine(
		[
			F.map(&"a", Vector2i(0, 0), ["..E..", "....@", "....."]),
			F.map(&"b", Vector2i(1, 0), [".....", ".....", "....."]),
		],
		C.fixed(0, 1, 1)
	)
	assert_bool(engine.try_move(Vector2i.RIGHT)).is_true()
	assert_int(engine.state.transit.size()).is_equal(1)
	assert_int(engine.state.transit[0].id).is_equal(0)
	assert_that(engine.enemy_cell(0)).is_equal(NO_CELL)
	engine.wait()
	engine.wait()
	assert_that(engine.state.maps[1].ids).is_equal(_ints([0]))


func test_a_defeated_enemy_leaves_with_its_id() -> void:
	var engine := _engine([F.map(&"a", Vector2i(0, 0), ["@E.", "...", "..B"])], C.fixed(100, 6, 1))
	assert_bool(engine.attack(&"melee", Vector2i(1, 0))).is_true()
	assert_that(engine.state.maps[0].ids).is_equal(_ints([1]))
	assert_that(engine.enemy_cell(0)).is_equal(NO_CELL)


func test_reset_rebuilds_equal_ids_and_ids_stay_unique() -> void:
	var engine := _two_maps(C.fixed(0, 1, 1))
	var start := engine.state.duplicate_state()
	engine.wait()
	engine.wait()
	var seen: Array[int] = []
	for map in engine.state.maps:
		for id in map.ids:
			assert_bool(seen.has(id)).is_false()
			seen.append(id)
	engine.reset()
	for index in start.maps.size():
		assert_that(engine.state.maps[index].ids).is_equal(start.maps[index].ids)


func test_copies_and_comparisons_see_the_ids() -> void:
	var state := _two_maps(C.fixed(0, 1, 1)).state
	var copy := state.duplicate_state()
	assert_bool(copy.equals(state)).is_true()
	copy.maps[0].ids[0] = 99
	assert_bool(copy.equals(state)).is_false()
	assert_int(state.maps[0].ids[0]).is_equal(0)
	var pursuer := Pursuer.new(1, Vector2i(0, 0), 2, 0, Vector2i.RIGHT, 0, 6, 4)
	assert_bool(pursuer.duplicate_pursuer().equals(pursuer)).is_true()
	assert_int(pursuer.duplicate_pursuer().id).is_equal(4)
	var other := Pursuer.new(1, Vector2i(0, 0), 2, 0, Vector2i.RIGHT, 0, 6, 5)
	assert_bool(other.equals(pursuer)).is_false()


func test_add_and_remove_keep_the_five_lists_aligned() -> void:
	var map := MapState.new()
	map.add(Vector2i(1, 1), Vector2i(1, 1), 0, 6, 7)
	map.add(Vector2i(2, 2), Vector2i(3, 3), 1, 12, 8)
	map.add(Vector2i(4, 4), Vector2i(4, 4))
	assert_that(map.ids).is_equal(_ints([7, 8, -1]))
	map.remove(0)
	for list: Array in [map.enemies, map.homes, map.kinds, map.health, map.ids]:
		assert_int(list.size()).is_equal(2)
	assert_that(map.ids).is_equal(_ints([8, -1]))
	assert_that(map.homes[0]).is_equal(Vector2i(3, 3))


func test_enemy_at_and_enemy_cell() -> void:
	var engine := _two_maps(C.fixed(0, 1, 1))
	assert_int(engine.enemy_at(Vector2i(4, 0))).is_equal(1)
	assert_int(engine.enemy_at(Vector2i(1, 1))).is_equal(-1)
	assert_int(engine.enemy_at(Vector2i(9, 9))).is_equal(-1)
	assert_that(engine.enemy_cell(2)).is_equal(Vector2i(0, 2))
	assert_that(engine.enemy_cell(3)).is_equal(NO_CELL)
	assert_that(engine.enemy_cell(-1)).is_equal(NO_CELL)


func test_enemy_ids_nearest_first_then_row_then_column() -> void:
	var engine := _engine([F.map(&"a", Vector2i(0, 0), SPREAD)], C.fixed(0, 1, 1))
	assert_that(engine.enemy_ids()).is_equal(_ints([6, 2, 3, 4, 5, 0, 1]))


func test_enemy_ids_of_an_attack_lists_only_reachable_enemies() -> void:
	var engine := _engine([F.map(&"a", Vector2i(0, 0), SPREAD)], C.fixed(0, 1, 1))
	assert_that(engine.enemy_ids(&"ranged")).is_equal(_ints([6, 3, 4, 5, 0, 1]))
	assert_array(engine.enemy_ids(&"melee")).is_empty()
	assert_array(engine.enemy_ids(&"kick")).is_empty()
	var near := _engine([F.map(&"a", Vector2i(0, 0), ["E@.", "...", "..E"])], C.fixed(0, 1, 1))
	assert_that(near.enemy_ids(&"melee")).is_equal(_ints([0]))


func test_enemy_ids_are_empty_without_combat_or_while_defeated() -> void:
	assert_array(_two_maps(null).enemy_ids()).is_empty()
	var engine := _two_maps(C.fixed(0, 1, 1))
	assert_array(engine.enemy_ids()).is_not_empty()
	engine.state.player_health = 0
	assert_array(engine.enemy_ids()).is_empty()
	assert_array(engine.enemy_ids(&"ranged")).is_empty()
