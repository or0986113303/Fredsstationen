extends GdUnitTestSuite
## The demo world plays as it did before Spec 007 moved its data (specs/007-data-layer/spec.md
## SC-001, FR-016, User Story 1 scenario 1): the actions of the recording made before the move,
## replayed now, give the same values on every turn (research.md R12).

const R := preload("res://tests/data/demo_recording.gd")


func test_the_recording_holds_every_kind_of_event() -> void:
	var data := R.load_recording()
	assert_bool(data.is_empty()).is_false()
	var actions: Array = data.actions
	var turns: Array = data.turns
	assert_int(actions.size()).is_equal(R.ACTIONS)
	assert_int(turns.size()).is_equal(R.ACTIONS)
	var seen := _events(data)
	assert_int(seen.turns).is_greater_equal(200)
	for key in ["crossing", "melee", "ranged", "hit", "miss", "defeat", "provoked"]:
		assert_bool(seen.has(key)).override_failure_message("never recorded: %s" % key).is_true()


func test_the_replay_equals_the_recording_on_every_turn() -> void:
	var data := R.load_recording()
	assert_bool(data.is_empty()).is_false()
	var played := R.replay(data.actions)
	assert_str(R.as_text(played.start)).is_equal(R.as_text(data.start))
	var turns: Array = data.turns
	for step in turns.size():
		(
			assert_str(R.as_text(played.turns[step]))
			. override_failure_message("turn %d differs from the recording" % step)
			. is_equal(R.as_text(turns[step]))
		)


## The kinds of event in the recording, plus the number of accepted turns.
static func _events(data: Dictionary) -> Dictionary:
	var seen := {"turns": 0}
	var peaceful := {}
	for enemy: Dictionary in data.start.enemies:
		if not enemy.hostile:
			peaceful[enemy.id] = true
	var map: float = data.start.map
	for step in data.turns.size():
		var turn: Dictionary = data.turns[step]
		var action: Dictionary = data.actions[step]
		if not turn.accepted:
			continue
		seen.turns += 1
		if action.do == "attack":
			seen[action.slot] = true
		if turn.map != map and action.do == "move":
			seen["crossing"] = true
		map = turn.map
		for outcome: Dictionary in turn.outcomes:
			if outcome.attacker == AttackOutcome.PLAYER and outcome.reach == 0:
				seen["hit" if outcome.hit else "miss"] = true
				if outcome.defeated:
					seen["defeat"] = true
		for enemy: Dictionary in turn.enemies:
			if enemy.hostile and peaceful.has(enemy.id):
				seen["provoked"] = true
	return seen
