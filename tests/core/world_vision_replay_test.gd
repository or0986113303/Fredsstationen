extends GdUnitTestSuite
## Replays and per-turn invariants of a vision world with combat (FR-010, SC-003, SC-004;
## specs/005-field-of-view/research.md R6, R12).

const F := preload("res://tests/core/world_fixtures.gd")
const C := preload("res://tests/core/combat_fixtures.gd")
const V := preload("res://tests/core/vision_fixtures.gd")
const ACTIONS := 240
const MOVES: Array[Vector2i] = [
	Vector2i.RIGHT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT
]


static func _maps() -> Array:
	return [
		F.map(&"a", Vector2i(0, 0), ["@....#..", "..#....E", "......#.", "E.......", "...#...."]),
		F.map(&"b", Vector2i(1, 0), ["........", "..E.#...", "........", ".#....E.", "........"]),
		F.map(&"c", Vector2i(0, 1), ["....E...", ".#......", "......#.", "...E....", "........"]),
		F.map(&"d", Vector2i(1, 1), ["........", "...#..E.", "........", "E.....#.", "........"]),
	]


static func _engine() -> WorldEngine:
	return V.engine(_maps(), V.vision(4, 3), C.fixed(50, 2, 1))


## Runs action number step; returns whether it was an attack.
static func _act(engine: WorldEngine, step: int) -> bool:
	if engine.state.is_defeated():
		engine.reset()
		return false
	var ids := engine.enemy_ids()
	if step % 3 == 0 and not ids.is_empty():
		engine.attack(&"ranged", engine.enemy_cell(ids[0]))
		return true
	if not engine.try_move(MOVES[step % MOVES.size()]):
		engine.wait()
	return false


static func _sees(
	world: World, map_state: MapState, map_index: int, index: int, player: Vector2i
) -> bool:
	var sight := world.sight_of_kind(map_state.kinds[index])
	return Vision.sees(world.maps[map_index].layout, map_state.enemies[index], player, sight)


## R6 for an enemy that does not see the player: the greedy step toward its last known cell
## (forgotten on arrival or when the step is refused), otherwise toward home.
static func _search(layout: MapLayout, map_state: MapState, index: int, player: Vector2i) -> void:
	var cell := map_state.enemies[index]
	var blocked: Array[Vector2i] = map_state.enemies.duplicate()
	if player != MapState.NO_CELL:
		blocked.append(player)
	var known := map_state.last_known[index]
	if known != MapState.NO_CELL and known != cell:
		var next := PathStep.step_toward(layout, cell, known, blocked)
		map_state.enemies[index] = next
		if next == known or next == cell:
			map_state.last_known[index] = MapState.NO_CELL
		return
	map_state.last_known[index] = MapState.NO_CELL
	if cell != map_state.homes[index]:
		map_state.enemies[index] = PathStep.step_toward(
			layout, cell, map_state.homes[index], blocked
		)


## The maps as research.md R6 and R7 expect them after the enemies' part of the turn, computed
## from before (a private copy, changed here) and the action's visible results: the departure
## check of a crossing, the enemies that left (pursuers or defeated), every enemy in turn order
## on every map, and the stop after the fatal attack. Arrivals are not included. target: the id the
## player attacked (-1 for none); a rolled attack on a survivor records the player's cell
## (Spec 006, owner confirmation 2: provocation, specs/006-enemy-ai/research.md R8).
static func _expected(
	engine: WorldEngine, before: WorldState, step: int, violations: Array[String], target: int
) -> Array[MapState]:
	var world := engine.world
	var after := engine.state
	var crossed := after.current_map != before.current_map
	if crossed:
		var departure := before.maps[before.current_map]
		for index in departure.enemies.size():
			if _sees(world, departure, before.current_map, index, before.player):
				departure.last_known[index] = before.player
	for map_index in before.maps.size():
		var map_state := before.maps[map_index]
		for index in range(map_state.ids.size() - 1, -1, -1):
			if after.maps[map_index].ids.has(map_state.ids[index]):
				continue
			if crossed and map_state.last_known[index] == MapState.NO_CELL:
				violations.append(
					(
						"step %d: id %d pursued without a last known cell"
						% [step, map_state.ids[index]]
					)
				)
			map_state.remove(index)
	var rolled := (
		not after.outcomes.is_empty()
		and after.outcomes[0].attacker == AttackOutcome.PLAYER
		and after.outcomes[0].reach == AttackOutcome.Reach.REACHED
	)
	var attacked := before.maps[before.current_map]
	if rolled and attacked.ids.has(target):
		attacked.last_known[attacked.ids.find(target)] = before.player
	var enemy_attacks := 0
	for outcome in after.outcomes:
		if outcome.attacker != AttackOutcome.PLAYER:
			enemy_attacks += 1
	var attacks := 0
	for map_index in before.maps.size():
		var map_state := before.maps[map_index]
		var layout := world.maps[map_index].layout
		var current := map_index == after.current_map
		for index in map_state.enemies.size():
			if not current or not _sees(world, map_state, map_index, index, after.player):
				_search(layout, map_state, index, after.player if current else MapState.NO_CELL)
				continue
			map_state.last_known[index] = after.player
			if Combat.in_range(map_state.enemies[index], after.player, 1):
				attacks += 1
				if after.is_defeated() and attacks == enemy_attacks:
					return before.maps
				continue
			var blocked: Array[Vector2i] = map_state.enemies.duplicate()
			blocked.append(after.player)
			map_state.enemies[index] = PathStep.step_toward(
				layout, map_state.enemies[index], after.player, blocked
			)
	if attacks != enemy_attacks:
		violations.append("step %d: %d enemy attacks, expected %d" % [step, enemy_attacks, attacks])
	return before.maps


## Every map's enemies equal the expected ones in order; the ones after them are arrivals, which
## have no last known cell.
static func _compare(
	expected: Array[MapState], after: WorldState, step: int, violations: Array[String]
) -> void:
	for map_index in expected.size():
		var wanted := expected[map_index]
		var got := after.maps[map_index]
		var count := wanted.ids.size()
		var same := (
			got.ids.size() >= count
			and got.ids.slice(0, count) == wanted.ids
			and got.enemies.slice(0, count) == wanted.enemies
			and got.last_known.slice(0, count) == wanted.last_known
		)
		if not same:
			(
				violations
				. append(
					(
						"step %d map %d: expected %s %s %s, got %s %s %s"
						% [
							step,
							map_index,
							wanted.ids,
							wanted.enemies,
							wanted.last_known,
							got.ids,
							got.enemies,
							got.last_known,
						]
					)
				)
			)
			continue
		for index in range(count, got.ids.size()):
			if got.last_known[index] != MapState.NO_CELL:
				violations.append("step %d: id %d arrived with a memory" % [step, got.ids[index]])


func test_a_replay_after_reset_is_identical_every_turn() -> void:
	var first := _engine()
	var states: Array[WorldState] = []
	var attacks := 0
	var crossings := 0
	for step in ACTIONS:
		var map_before := first.state.current_map
		if _act(first, step):
			attacks += 1
		if first.state.current_map != map_before:
			crossings += 1
		states.append(first.state.duplicate_state())
	assert_int(attacks).is_greater_equal(20)
	assert_int(crossings).is_greater(0)
	first.reset()
	for step in ACTIONS:
		_act(first, step)
		assert_bool(first.state.equals(states[step])).is_true()


## Plays ACTIONS actions and checks every turn (SC-004): no enemy on a cell that is not visible is
## selectable, and every map equals _expected. Returns the violations and the counts of checked
## turns, crossings and fatal turns.
static func _play_and_check(engine: WorldEngine) -> Dictionary:
	var violations: Array[String] = []
	var counts := {"checked": 0, "crossings": 0, "fatal": 0}
	for step in ACTIONS:
		var before := engine.state.duplicate_state()
		var ids := engine.enemy_ids()
		var target := ids[0] if step % 3 == 0 and not ids.is_empty() else -1
		_act(engine, step)
		var after := engine.state
		for id in engine.enemy_ids():
			if not engine.is_visible(engine.enemy_cell(id)):
				violations.append("step %d: id %d selectable but not visible" % [step, id])
		if after.turn != before.turn + 1:
			continue
		counts.checked += 1
		if after.current_map != before.current_map:
			counts.crossings += 1
		if after.is_defeated():
			counts.fatal += 1
		_compare(_expected(engine, before, step, violations, target), after, step, violations)
	counts.violations = violations
	return counts


func test_every_turn_only_visible_enemies_are_selectable_and_every_step_follows_r6() -> void:
	var result := _play_and_check(_engine())
	assert_array(result.violations).is_empty()
	assert_int(result.checked).is_greater(200)
	assert_int(result.crossings).is_greater(0)


func test_the_fatal_attack_ends_the_enemies_part_of_the_turn() -> void:
	var result := _play_and_check(V.engine(_maps(), V.vision(4, 3), C.fixed(100, 2, 5)))
	assert_array(result.violations).is_empty()
	assert_int(result.fatal).is_greater(1)
