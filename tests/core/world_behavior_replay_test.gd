extends GdUnitTestSuite
## A seeded run on two joined maps with every initiative and personality, replayed after reset
## (specs/006-enemy-ai/spec.md FR-009, SC-002, SC-003): every turn equal on replay, every action
## following its rule (tests/core/behavior_model.gd) and the per-turn invariants; the run shows
## provocation, wandering, both flee rules and a wounded never-flee enemy chasing.

const F := preload("res://tests/core/world_fixtures.gd")
const B := preload("res://tests/core/behavior_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")
const M := preload("res://tests/core/behavior_model.gd")

const RUN_SEED := 7007
const ACTIONS := 240
const WEST: Array[String] = [
	"..............",
	".E....#....S..",
	"......#.......",
	"..##..#..##...",
	"......@.......",
	"..##.....##...",
	".S..B.#.......",
	"......#....E..",
	"......#.......",
]
const EAST: Array[String] = [
	"..............",
	"...#....E.....",
	"...#..........",
	"...#...###....",
	"..........S...",
	"...#...###....",
	"...#.....B....",
	"...#..........",
	"..............",
]
const MOVES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const RAIDER := 0
const BRUTE := 1
const SCAVENGER := 2


static func _engine() -> WorldEngine:
	var combat := B.demo_kinds()
	combat.player.max_health = 2000
	var maps := [
		F.map(&"west", Vector2i(0, 0), WEST),
		F.map(&"east", Vector2i(1, 0), EAST),
	]
	return B.engine(maps, B.behavior(3, 1, 2, 20261215), combat, V.vision(8, 5), 4)


## One seeded action: an attack on a random visible enemy, a move (half of them toward the other
## map) or a wait. Returns the attacked id or -1.
static func _act(engine: WorldEngine, rng: RandomNumberGenerator) -> int:
	var choice := rng.randi_range(0, 9)
	var direction := MOVES[rng.randi_range(0, MOVES.size() - 1)]
	# Half of the moves head for the other map, so the run crosses back and forth.
	if rng.randi_range(0, 1) == 0:
		direction = Vector2i.RIGHT if engine.state.current_map == 0 else Vector2i.LEFT
	var ids := engine.enemy_ids()
	var pick := rng.randi_range(0, maxi(ids.size() - 1, 0))
	if choice < 4 and not ids.is_empty():
		engine.attack(&"ranged" if choice < 3 else &"melee", engine.enemy_cell(ids[pick]))
		return ids[pick]
	if choice < 8 and engine.try_move(direction):
		return -1
	engine.wait()
	return -1


## Records which behaviors the run showed, from the state after a turn.
static func _observe(world: World, state: WorldState, seen: Dictionary) -> void:
	for map_state in state.maps:
		for index in map_state.enemies.size():
			var kind := map_state.kinds[index]
			var mode := map_state.modes[index]
			var wounded := map_state.health[index] < world.combat.enemy_kinds[kind].max_health
			if map_state.hostile[index] and kind in [BRUTE, SCAVENGER]:
				seen["provoked %d" % kind] = true
			if map_state.wander_cells[index] != M.NO_CELL or map_state.pauses[index] > 0:
				seen["wandered %d" % kind] = true
			if mode == M.FLEEING:
				seen["fled %d" % kind] = true
			if mode == M.CHASING and kind == BRUTE and wounded:
				seen["wounded brute chased"] = true


func _play(engine: WorldEngine) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = RUN_SEED
	var states: Array[WorldState] = []
	var problems: Array[String] = []
	var seen := {}
	var modes := {}
	var crossings := 0
	for step in ACTIONS:
		var before := engine.state.duplicate_state()
		var target := _act(engine, rng)
		var after := engine.state
		if after.turn != before.turn + 1:
			problems.append("step %d: turn %d, expected %d" % [step, after.turn, before.turn + 1])
		else:
			if after.current_map != before.current_map:
				crossings += 1
			problems.append_array(M.check_turn(engine.world, before, after, target, modes))
		problems.append_array(M.invariants(engine.world, after))
		_observe(engine.world, after, seen)
		states.append(after.duplicate_state())
	return {"states": states, "problems": problems, "seen": seen, "crossings": crossings}


func test_the_run_follows_the_rules_and_shows_every_behavior() -> void:
	var played := _play(_engine())
	assert_array(played.problems).is_empty()
	assert_int(played.crossings).is_greater(0)
	var seen: Dictionary = played.seen
	for key in [
		"provoked %d" % BRUTE,
		"provoked %d" % SCAVENGER,
		"wandered %d" % RAIDER,
		"wandered %d" % SCAVENGER,
		"fled %d" % RAIDER,
		"fled %d" % SCAVENGER,
		"wounded brute chased",
	]:
		assert_bool(seen.has(key)).override_failure_message("never seen: %s" % key).is_true()


func test_a_replay_after_reset_is_identical_every_turn() -> void:
	var engine := _engine()
	var first := _play(engine)
	engine.reset()
	var states: Array[WorldState] = first.states
	var rng := RandomNumberGenerator.new()
	rng.seed = RUN_SEED
	for step in ACTIONS:
		_act(engine, rng)
		(
			assert_bool(engine.state.equals(states[step]))
			. override_failure_message("step %d differs" % step)
			. is_true()
		)
