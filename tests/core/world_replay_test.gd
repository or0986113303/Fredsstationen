extends GdUnitTestSuite
## Tests of reset and the seeded replay (User Story 3 scenarios 1 and 2, SC-004, SC-005;
## specs/002-linked-maps/data-model.md "WorldEngine turn").
##
## The replay runs on a tour world built here, not on the demo world: without combat, the
## demo's enemies corner any scripted walker before it reaches an opening (legacy-design.md
## "Decision Log"). Wide openings and pillars let the walker keep crossing while enemies still
## chase, pursue and walk home.

const F := preload("res://tests/core/world_fixtures.gd")
const REPLAY_SEED := 20261214
const REPLAY_ACTIONS := 200
const REPLAY_MIN_CROSSINGS := 10
## One action in RANDOM_IN_TEN is a seeded random move or wait; the rest follow the tour.
const RANDOM_IN_TEN := 3
## Exit of each map on the tour: a -> b -> d -> c -> a (maps in world order a, b, c, d).
const TOUR_EXITS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT]
const MOVES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]


## 2 x 2 maps of 11 x 9 cells with pillars, one enemy each, openings five cells wide.
func _tour_engine() -> WorldEngine:
	var resource := (
		F
		. world(
			[
				(
					F
					. map(
						&"a",
						Vector2i(0, 0),
						[
							"###########",
							"#.......E.#",
							"#.@........",
							"#..#..#..#.",
							"#..........",
							"#..........",
							"#..#..#..#.",
							"#.........#",
							"##.......##",
						]
					)
				),
				(
					F
					. map(
						&"b",
						Vector2i(1, 0),
						[
							"###########",
							"#.........#",
							"..........#",
							"...#..#..##",
							"..........#",
							"..........#",
							"...#..#..##",
							"#.......E.#",
							"##.......##",
						]
					)
				),
				(
					F
					. map(
						&"c",
						Vector2i(0, 1),
						[
							"##.......##",
							"#.........#",
							"#..........",
							"#..#..#..#.",
							"#..........",
							"#..........",
							"#..#..#..#.",
							"#.E.......#",
							"###########",
						]
					)
				),
				(
					F
					. map(
						&"d",
						Vector2i(1, 1),
						[
							"##.......##",
							"#.......E.#",
							"..........#",
							"...#..#..##",
							"..........#",
							"..........#",
							"...#..#..##",
							"#.........#",
							"###########",
						]
					)
				),
			]
		)
	)
	var result := WorldParser.parse(resource)
	assert_array(result.errors).is_empty()
	return WorldEngine.new(result.world)


## The first step of a shortest path (walls and enemies block) to a cell from which a move in
## exit crosses into a neighbor; exit itself when the player stands on one; ZERO when none.
func _tour_step(engine: WorldEngine, exit: Vector2i) -> Vector2i:
	var world := engine.world
	var state := engine.state
	var layout := world.maps[state.current_map].layout
	var enemies := state.maps[state.current_map].enemies
	var next := world.neighbor(state.current_map, exit)
	var first := {state.player: Vector2i.ZERO}
	var queue: Array[Vector2i] = [state.player]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		var is_exit := (
			next >= 0
			and world.distance_to_edge(cell, exit) == 0
			and not world.maps[next].layout.is_wall(world.entry_cell(cell, exit))
		)
		if is_exit:
			return exit if cell == state.player else first[cell]
		for move in MOVES:
			var step := cell + move
			var free := layout.in_bounds(step) and not layout.is_wall(step)
			if free and not enemies.has(step) and not first.has(step):
				first[step] = move if cell == state.player else first[cell]
				queue.append(step)
	return Vector2i.ZERO


## Checks the invariants of data-model.md "WorldEngine turn" (SC-005).
func _assert_invariants(engine: WorldEngine, enemy_total: int) -> void:
	var world := engine.world
	var state := engine.state
	var current := world.maps[state.current_map].layout
	assert_bool(current.in_bounds(state.player) and not current.is_wall(state.player)).is_true()
	assert_bool(state.maps[state.current_map].enemies.has(state.player)).is_false()
	for index in world.maps.size():
		var layout := world.maps[index].layout
		var map_state := state.maps[index]
		assert_int(map_state.homes.size()).is_equal(map_state.enemies.size())
		var seen := {}
		for enemy in map_state.enemies:
			assert_bool(layout.in_bounds(enemy) and not layout.is_wall(enemy)).is_true()
			assert_bool(seen.has(enemy)).is_false()
			seen[enemy] = true
	for pursuer in state.transit:
		assert_bool(pursuer.target_map >= 0 and pursuer.target_map < world.maps.size()).is_true()
		assert_bool(world.maps[pursuer.target_map].layout.is_wall(pursuer.cell)).is_false()
	assert_int(state.enemy_count()).is_equal(enemy_total)


## Plays count actions on a new tour world: RANDOM_IN_TEN in ten a seeded random move or wait,
## otherwise a tour step (after every odd crossing, straight back the way it came). A move that
## is refused is followed by a wait, so every action spends a turn.
func _play(count: int) -> Dictionary:
	var engine := _tour_engine()
	var enemy_total := engine.state.enemy_count()
	var rng := RandomNumberGenerator.new()
	rng.seed = REPLAY_SEED
	var actions: Array[Vector2i] = []
	var crossings := 0
	var last_crossing := Vector2i.ZERO
	for step in count:
		var action := Vector2i.ZERO
		if rng.randi_range(0, 9) < RANDOM_IN_TEN:
			var choice := rng.randi_range(0, 4)
			action = MOVES[choice] if choice < 4 else Vector2i.ZERO
		elif crossings % 2 == 1:
			action = _tour_step(engine, -last_crossing)
		else:
			action = _tour_step(engine, TOUR_EXITS[engine.state.current_map])
		var map_before := engine.state.current_map
		if action == Vector2i.ZERO or not engine.try_move(action):
			engine.wait()
		if engine.state.current_map != map_before:
			crossings += 1
			last_crossing = action
		actions.append(action)
		_assert_invariants(engine, enemy_total)
	return {"engine": engine, "actions": actions, "crossings": crossings}


func test_reset_after_crossings_and_pursuits_restores_the_initial_world() -> void:
	var played := _play(60)
	var engine: WorldEngine = played["engine"]
	var initial := WorldState.initial(engine.world)
	assert_int(played["crossings"]).is_greater(0)
	assert_bool(engine.state.equals(initial)).is_false()
	var count: Array[int] = [0]
	engine.state_changed.connect(func() -> void: count[0] += 1)
	engine.reset()
	assert_bool(engine.state.equals(initial)).is_true()
	assert_int(count[0]).is_equal(1)


func test_seeded_replay_is_deterministic_across_crossings() -> void:
	var first := _play(REPLAY_ACTIONS)
	var second := _play(REPLAY_ACTIONS)
	assert_int(first["crossings"]).is_greater_equal(REPLAY_MIN_CROSSINGS)
	# next_order counts the pursuits started: the replay must exercise them.
	assert_int((first["engine"] as WorldEngine).state.next_order).is_greater(0)
	assert_that(second["actions"]).is_equal(first["actions"])
	var first_state := (first["engine"] as WorldEngine).state
	assert_bool((second["engine"] as WorldEngine).state.equals(first_state)).is_true()
