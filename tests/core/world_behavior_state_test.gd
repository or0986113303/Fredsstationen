extends GdUnitTestSuite
## The reported mode of every enemy (specs/006-enemy-ai/spec.md FR-011): WANDERING at the start and
## after reset, and over one integrated run the mode the rule selects from the state before each
## action (tests/core/behavior_model.gd).

const F := preload("res://tests/core/world_fixtures.gd")
const B := preload("res://tests/core/behavior_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")
const M := preload("res://tests/core/behavior_model.gd")

const RUN_SEED := 6006
const ACTIONS := 160
## Raiders (high, cautious), a brute (low, steadfast) and scavengers (medium, timid) around walls.
const ARENA: Array[String] = [
	"..............",
	".E....#....S..",
	"......#.......",
	"..##..#..##...",
	"......@.......",
	"..##.....##...",
	".S....#.......",
	"......#....E..",
	"..B...#.......",
]
const MOVES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]


static func arena_engine() -> WorldEngine:
	var combat := B.demo_kinds()
	combat.player.max_health = 2000
	var maps := [F.map(&"arena", Vector2i(0, 0), ARENA)]
	return B.engine(maps, B.behavior(3, 1, 2, 20261215), combat, V.vision(8, 5))


## One seeded action: an attack on the nearest visible enemy, a move or a wait. Returns whether it
## was an attack.
static func act(engine: WorldEngine, rng: RandomNumberGenerator) -> bool:
	var choice := rng.randi_range(0, 9)
	if choice < 3 and not engine.enemy_ids().is_empty():
		var id := engine.enemy_ids()[0]
		engine.attack(&"ranged" if choice < 2 else &"melee", engine.enemy_cell(id))
		return true
	if choice < 8:
		if engine.try_move(MOVES[rng.randi_range(0, MOVES.size() - 1)]):
			return false
	engine.wait()
	return false


func test_every_enemy_starts_wandering_and_does_again_after_reset() -> void:
	var engine := arena_engine()
	for id in engine.state.enemy_count():
		assert_int(engine.enemy_mode(id)).is_equal(M.WANDERING)
	for step in 10:
		engine.wait()
	engine.reset()
	for id in engine.state.enemy_count():
		assert_int(engine.enemy_mode(id)).is_equal(M.WANDERING)


func test_every_reported_mode_is_the_one_its_rule_selects() -> void:
	var engine := arena_engine()
	var rng := RandomNumberGenerator.new()
	rng.seed = RUN_SEED
	var modes := {}
	var problems: Array[String] = []
	for step in ACTIONS:
		var before := engine.state.duplicate_state()
		var choice_state := rng.state
		var attack := rng.randi_range(0, 9) < 3
		rng.state = choice_state
		var target := M.target_of(engine, attack)
		act(engine, rng)
		if engine.state.turn == before.turn + 1:
			problems.append_array(M.check_turn(engine.world, before, engine.state, target, modes))
		problems.append_array(M.invariants(engine.world, engine.state))
	assert_array(problems).is_empty()
	for mode in [M.WANDERING, M.CHASING, M.SEARCHING, M.FLEEING]:
		(
			assert_int(modes.get(mode, 0))
			. override_failure_message("mode %d never occurred" % mode)
			. is_greater(0)
		)
