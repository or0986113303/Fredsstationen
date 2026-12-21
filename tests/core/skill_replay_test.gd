extends GdUnitTestSuite
## A seeded run with every skill effect and every refusal, replayed (specs/007-data-layer/spec.md
## SC-002, FR-011): equal states on every action after a restart and when continued from a copied
## state; equals() notices each new state field.

const F := preload("res://tests/core/world_fixtures.gd")
const K := preload("res://tests/core/catalog_fixtures.gd")

const RUN_SEED := 70070
const ACTIONS := 240
const ROWS: Array[String] = [
	"E..........E",
	"............",
	"....#..#....",
	"E....@......",
	"....#..#....",
	"............",
	"E....E.....E",
]
const CHOICES: Array[StringName] = [
	&"skill_1",
	&"skill_2",
	&"skill_3",
	&"skill_3",
	&"attack_melee",
	&"fire",
	&"wait_turn",
	&"move_up",
	&"move_down",
	&"move_left",
	&"move_right",
	&"target_next",
	&"cancel",
	&"cancel",
	&"toggle_auto_target",
]
const HALF := 120
## The run starts with a heal at full health, so that refusal is always part of it.
const PREFIX: Array[StringName] = [&"skill_2"]


static func _engine() -> WorldEngine:
	var data := K.sturdy()
	data.player["max_health"] = 2000
	for entry: Dictionary in data.monsters:
		entry["max_health"] = 30
	return K.engine("replay", data, [F.map(&"field", Vector2i(0, 0), ROWS)], 60)


## Runs one action through Targeting the way the world demo does; returns the command.
static func _apply(engine: WorldEngine, targeting: Targeting, action: StringName) -> Dictionary:
	var command := targeting.handle(action, engine.enemy_ids, engine.skills.check_numbered)
	match command.kind:
		&"move":
			engine.try_move(command.direction)
		&"wait":
			engine.wait()
		&"attack":
			engine.attack(command.attack_id, engine.enemy_cell(command.enemy))
	targeting.keep_only(engine.enemy_ids())
	return command


## Plays the seeded run; returns the actions, the states and targeting after each, and what the
## run showed.
static func _play(engine: WorldEngine) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = RUN_SEED
	var targeting := Targeting.new()
	var actions: Array[StringName] = []
	var states: Array[WorldState] = []
	var selections: Array[Array] = []
	var seen := {}
	for step in ACTIONS:
		var action := CHOICES[rng.randi_range(0, CHOICES.size() - 1)]
		if step < PREFIX.size():
			action = PREFIX[step]
		var turn := engine.state.turn
		var command := _apply(engine, targeting, action)
		if command.kind == &"refused":
			seen["refused %d" % command.refusal] = true
		_observe(engine, action, engine.state.turn > turn, seen)
		actions.append(action)
		states.append(engine.state.duplicate_state())
		selections.append([targeting.selected, targeting.auto_targeting])
	return {"actions": actions, "states": states, "selections": selections, "seen": seen}


static func _observe(
	engine: WorldEngine, action: StringName, passed: bool, seen: Dictionary
) -> void:
	if not passed:
		return
	var struck := 0
	for outcome in engine.state.outcomes:
		if outcome.attacker != AttackOutcome.PLAYER:
			continue
		if outcome.healed > 0:
			seen["heal"] = true
		elif outcome.reach == AttackOutcome.Reach.REACHED:
			struck += 1
	if struck > 0:
		seen["damage " + action] = true
	if action == &"skill_3" and struck >= 2:
		seen["area on two"] = true


func test_the_run_uses_every_effect_and_every_refusal() -> void:
	var seen: Dictionary = _play(_engine()).seen
	for key in [
		"damage skill_1",
		"damage skill_3",
		"heal",
		"area on two",
		"refused %d" % SkillTurn.Refusal.COOLDOWN,
		"refused %d" % SkillTurn.Refusal.STAMINA,
		"refused %d" % SkillTurn.Refusal.FULL_HEALTH,
		"refused %d" % SkillTurn.Refusal.NO_TARGET,
	]:
		assert_bool(seen.has(key)).override_failure_message("never seen: %s" % key).is_true()


func test_a_replay_after_restart_is_equal_on_every_action() -> void:
	var engine := _engine()
	var first := _play(engine)
	engine.reset()
	var targeting := Targeting.new()
	var actions: Array[StringName] = first.actions
	var states: Array[WorldState] = first.states
	for step in actions.size():
		_apply(engine, targeting, actions[step])
		(
			assert_bool(engine.state.equals(states[step]))
			. override_failure_message("action %d differs" % step)
			. is_true()
		)


func test_a_run_continued_from_a_copied_state_is_equal() -> void:
	var first := _play(_engine())
	var states: Array[WorldState] = first.states
	var engine := _engine()
	engine.state = states[HALF - 1].duplicate_state()
	var targeting := Targeting.new()
	targeting.selected = first.selections[HALF - 1][0]
	targeting.auto_targeting = first.selections[HALF - 1][1]
	var actions: Array[StringName] = first.actions
	for step in range(HALF, actions.size()):
		_apply(engine, targeting, actions[step])
		(
			assert_bool(engine.state.equals(states[step]))
			. override_failure_message("action %d differs" % step)
			. is_true()
		)


func test_equals_notices_each_new_field() -> void:
	var engine := _engine()
	var state := engine.state
	var copy := state.duplicate_state()
	assert_bool(copy.equals(state)).is_true()
	copy.stamina += 1
	assert_bool(copy.equals(state)).is_false()
	copy = state.duplicate_state()
	copy.cooldowns[1] = 3
	assert_bool(copy.equals(state)).is_false()
	assert_int(state.cooldowns[1]).is_equal(0)
	var outcome := AttackOutcome.new()
	var healed := AttackOutcome.new()
	healed.healed = 2
	assert_bool(outcome.equals(healed)).is_false()
	var unseen := AttackOutcome.new()
	unseen.seen = false
	assert_bool(outcome.equals(unseen)).is_false()
	assert_bool(outcome.equals(AttackOutcome.new())).is_true()
