extends RefCounted
## An independent model of the Spec 006 enemy action rules for the state and replay tests (not a
## test suite): from the state before a turn and the player's action it derives every enemy's
## action on every map, in world order and turn order, and the state it leaves: cell, mode, wander
## cell, pause, last known cell, hostility and health (specs/006-enemy-ai/data-model.md
## "EnemyTurn", contracts/behavior-engine.md, research.md R3 to R9). Wander picks and pauses are
## drawn from a copy of the behavior generator loaded with the state before the turn, so they are
## checked exactly, and so is the generator state after the turn. A crossing applies the departure
## check and the start of the pursuit first (specs/005-field-of-view/research.md R7).

const NO_CELL := Vector2i(-1, -1)
const WANDERING := EnemyBehavior.Mode.WANDERING
const CHASING := EnemyBehavior.Mode.CHASING
const SEARCHING := EnemyBehavior.Mode.SEARCHING
const FLEEING := EnemyBehavior.Mode.FLEEING
const DIRECTIONS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]


## The id the player attacks in this turn: the first of enemy_ids() for an attack, -1 otherwise.
static func target_of(engine: WorldEngine, attack: bool) -> int:
	var ids := engine.enemy_ids()
	return ids[0] if attack and not ids.is_empty() else -1


## Checks one turn; returns the problems and adds the mode of every modeled action to modes
## (mode -> count). before: a copy of the state before the action; target: the id the player
## attacked (-1 for none).
static func check_turn(
	world: World, before: WorldState, after: WorldState, target: int, modes: Dictionary
) -> Array[String]:
	var problems: Array[String] = []
	var current := after.current_map
	var model: Array[MapState] = []
	for map_state in before.maps:
		model.append(map_state.duplicate_state())
	if current != before.current_map:
		_depart(world, before, after, model, problems)
	else:
		_apply_attack(world, model[current], after, target)
	var rng := RandomNumberGenerator.new()
	rng.state = before.behavior_rng_state
	var enemy_attacks := 0
	for outcome in after.outcomes:
		if outcome.attacker != AttackOutcome.PLAYER:
			enemy_attacks += 1
	var attacks := 0
	var stopped := false
	for map_index in model.size():
		var pre := model[map_index]
		for index in pre.enemies.size():
			if stopped:
				break
			if map_index == current:
				attacks += _act(world, pre, index, map_index, after.player, rng)
				stopped = after.is_defeated() and enemy_attacks > 0 and attacks == enemy_attacks
			else:
				_act_away(world, pre, index, map_index, rng)
			modes[pre.modes[index]] = modes.get(pre.modes[index], 0) + 1
	if attacks != enemy_attacks:
		problems.append(
			"turn %d: %d enemy attacks, expected %d" % [after.turn, enemy_attacks, attacks]
		)
	if after.behavior_rng_state != rng.state:
		problems.append("turn %d: behavior generator differs" % after.turn)
	for map_index in model.size():
		_compare(model[map_index], after.maps[map_index], after.turn, problems)
	return problems


## Every-turn invariants: no two enemies share a cell or the player's cell, every wander cell lies
## within the radius of its enemy's home, peaceful enemies have no last known cell and every
## pursuer is hostile.
static func invariants(world: World, state: WorldState) -> Array[String]:
	var problems: Array[String] = []
	for map_index in state.maps.size():
		var map_state := state.maps[map_index]
		var layout := world.maps[map_index].layout
		var cells := {}
		for index in map_state.enemies.size():
			var cell := map_state.enemies[index]
			if cells.has(cell) or (map_index == state.current_map and cell == state.player):
				problems.append("turn %d map %d: %s shared" % [state.turn, map_index, cell])
			cells[cell] = true
			var wander := map_state.wander_cells[index]
			if wander != NO_CELL:
				var near := PathStep.cells_within(
					layout, map_state.homes[index], world.behavior.wander_radius
				)
				if not near.has(wander):
					problems.append("turn %d: wander cell %s too far" % [state.turn, wander])
			if not map_state.hostile[index] and map_state.last_known[index] != NO_CELL:
				problems.append("turn %d: a peaceful enemy remembers" % state.turn)
	for pursuer in state.transit:
		if not pursuer.hostile:
			problems.append("turn %d: a peaceful enemy pursues" % state.turn)
	return problems


static func _max_health(world: World, kind: int) -> int:
	return world.combat.enemy_kinds[kind].max_health if world.combat != null else 0


static func _flee_minded(world: World, map_state: MapState, index: int) -> bool:
	if not map_state.hostile[index]:
		return false
	var kind := map_state.kinds[index]
	var health := map_state.health[index]
	return world.behavior.flee_minded(kind, health, _max_health(world, kind))


## The player's attack: a defeated target leaves, a surviving target of a rolled attack is provoked.
static func _apply_attack(world: World, pre: MapState, after: WorldState, target: int) -> void:
	if target < 0 or after.outcomes.is_empty():
		return
	var first := after.outcomes[0]
	if first.attacker != AttackOutcome.PLAYER or first.reach != AttackOutcome.Reach.REACHED:
		return
	var index := pre.ids.find(target)
	if index < 0:
		return
	if first.defeated:
		pre.remove(index)
		return
	pre.health[index] -= first.damage
	pre.hostile[index] = true
	pre.wander_cells[index] = NO_CELL
	pre.pauses[index] = 0
	var remember := world.has_vision and not _flee_minded(world, pre, index)
	pre.last_known[index] = after.player if remember else NO_CELL


## A crossing, before any enemy acts: with vision every flee-minded enemy of the departure map
## forgets and every other hostile one that sees the player's departure cell remembers it; then
## every enemy within the pursuit distance of the crossed edge that may pursue (always without
## vision; with vision hostile, not flee-minded and remembering) leaves when the entry edge has a
## floor cell, and must be in transit or already arrived after the turn.
static func _depart(
	world: World,
	before: WorldState,
	after: WorldState,
	model: Array[MapState],
	problems: Array[String]
) -> void:
	var from := before.current_map
	var to := after.current_map
	var dep := model[from]
	var layout := world.maps[from].layout
	if world.has_vision:
		for index in dep.enemies.size():
			var sight := world.sight_of_kind(dep.kinds[index])
			if _flee_minded(world, dep, index):
				dep.last_known[index] = NO_CELL
			elif (
				dep.hostile[index] and Vision.sees(layout, dep.enemies[index], before.player, sight)
			):
				dep.last_known[index] = before.player
	var direction := Vector2i.ZERO
	for candidate in DIRECTIONS:
		var outside := not layout.in_bounds(before.player + candidate)
		if outside and world.neighbor(from, candidate) == to:
			direction = candidate
	var arrival_layout := world.maps[to].layout
	var index := 0
	while index < dep.enemies.size():
		var enemy := dep.enemies[index]
		var near := world.distance_to_edge(enemy, direction) <= world.pursuit_distance
		var entry := world.entry_cell(enemy, direction)
		var open := _edge_has_floor(world, arrival_layout, entry, direction)
		if not (near and open and _may_pursue(world, dep, index)):
			index += 1
			continue
		var id := dep.ids[index]
		var found := after.maps[to].ids.has(id)
		for pursuer in after.transit:
			found = found or pursuer.id == id
		if not found:
			problems.append("turn %d: id %d did not pursue" % [after.turn, id])
		dep.remove(index)


static func _may_pursue(world: World, map_state: MapState, index: int) -> bool:
	if not world.has_vision:
		return true
	if not map_state.hostile[index] or _flee_minded(world, map_state, index):
		return false
	return map_state.last_known[index] != NO_CELL


## Whether the entry edge of layout through facing (crossed in direction) has a floor cell.
static func _edge_has_floor(
	world: World, layout: MapLayout, facing: Vector2i, direction: Vector2i
) -> bool:
	var along := Vector2i(absi(direction.y), absi(direction.x))
	var start := facing - along * (facing.x * along.x + facing.y * along.y)
	for step in maxi(world.map_size.x, world.map_size.y):
		var cell := start + along * step
		if layout.in_bounds(cell) and not layout.is_wall(cell):
			return true
	return false


## Enemy index of the current map acting on pre, whose earlier enemies stand on their new cells;
## returns the number of attacks it made (0 or 1). A flee-minded enemy forgets first; a peaceful
## one, or with vision one that does not see the player, searches or idles; otherwise it drops its
## wander cell and pause and flees (cornered next to the player: attacks) or chases (next to the
## player with combat: attacks; otherwise a shortest-way step on the player field).
static func _act(
	world: World,
	pre: MapState,
	index: int,
	map_index: int,
	player: Vector2i,
	rng: RandomNumberGenerator
) -> int:
	var layout := world.maps[map_index].layout
	var cell := pre.enemies[index]
	var flee := _flee_minded(world, pre, index)
	if flee:
		pre.last_known[index] = NO_CELL
	var blocked: Array[Vector2i] = pre.enemies.duplicate()
	blocked.append(player)
	var sight := world.sight_of_kind(pre.kinds[index])
	var unseen := world.has_vision and not Vision.sees(layout, cell, player, sight)
	if not pre.hostile[index] or unseen:
		_search_or_idle(world, pre, index, map_index, blocked, rng)
		return 0
	pre.wander_cells[index] = NO_CELL
	pre.pauses[index] = 0
	var adjacent := world.combat != null and Combat.in_range(cell, player, 1)
	var field := PathStep.distances(layout, player)
	if flee:
		pre.modes[index] = FLEEING
		var away := PathStep.flee_step(layout, cell, field, blocked)
		pre.enemies[index] = away
		return 1 if away == cell and adjacent else 0
	if world.has_vision:
		pre.last_known[index] = player
	pre.modes[index] = CHASING
	if adjacent:
		return 1
	pre.enemies[index] = PathStep.step_with(layout, cell, player, field, blocked)
	return 0


## Enemy index of a map the player is not on: a flee-minded enemy forgets first; with vision it
## searches or idles, without vision it steps home (mode WANDERING).
static func _act_away(
	world: World, pre: MapState, index: int, map_index: int, rng: RandomNumberGenerator
) -> void:
	if _flee_minded(world, pre, index):
		pre.last_known[index] = NO_CELL
	var blocked: Array[Vector2i] = pre.enemies.duplicate()
	if world.has_vision:
		_search_or_idle(world, pre, index, map_index, blocked, rng)
		return
	pre.modes[index] = WANDERING
	var home := pre.homes[index]
	if pre.enemies[index] != home:
		var layout := world.maps[map_index].layout
		pre.enemies[index] = PathStep.step_toward(layout, pre.enemies[index], home, blocked)


## With a last known cell elsewhere: mode SEARCHING, one step toward it, forgotten when the step
## lands on it or is refused. Otherwise (research.md R6) mode WANDERING: an enemy that does not
## wander walks home; one that does counts its pause down, or steps toward its wander cell (drawn
## from the cells within the radius of home, the current cell excluded, when it has none); landing
## draws a pause, a refused step or a taken wander cell drops the wander cell.
static func _search_or_idle(
	world: World,
	pre: MapState,
	index: int,
	map_index: int,
	blocked: Array[Vector2i],
	rng: RandomNumberGenerator
) -> void:
	var layout := world.maps[map_index].layout
	var cell := pre.enemies[index]
	var known := pre.last_known[index]
	if known != NO_CELL and known != cell:
		pre.modes[index] = SEARCHING
		var step := PathStep.step_toward(layout, cell, known, blocked)
		pre.enemies[index] = step
		if step == known or step == cell:
			pre.last_known[index] = NO_CELL
		return
	pre.last_known[index] = NO_CELL
	pre.modes[index] = WANDERING
	var home := pre.homes[index]
	var behavior := world.behavior
	if not behavior.wanders(pre.kinds[index]):
		if cell != home:
			pre.enemies[index] = PathStep.step_toward(layout, cell, home, blocked)
		return
	if pre.pauses[index] > 0:
		pre.pauses[index] -= 1
		return
	var goal := pre.wander_cells[index]
	if goal == NO_CELL:
		var candidates := PathStep.cells_within(layout, home, behavior.wander_radius)
		candidates.erase(cell)
		if candidates.is_empty():
			return
		goal = candidates[rng.randi_range(0, candidates.size() - 1)]
	pre.wander_cells[index] = NO_CELL
	if blocked.has(goal):
		return
	var next := PathStep.step_toward(layout, cell, goal, blocked)
	if next == cell:
		return
	pre.enemies[index] = next
	if next == goal:
		pre.pauses[index] = rng.randi_range(behavior.pause_min, behavior.pause_max)
	else:
		pre.wander_cells[index] = goal


## Compares the modeled map with the map after the turn; enemies that arrived at the end of the
## turn (appended after the modeled ones) are not compared.
static func _compare(model: MapState, got: MapState, turn: int, problems: Array[String]) -> void:
	if got.ids.size() < model.ids.size():
		problems.append(
			"turn %d: %d enemies, expected %d" % [turn, got.ids.size(), model.ids.size()]
		)
		return
	for index in model.ids.size():
		var label := "turn %d id %d" % [turn, model.ids[index]]
		if got.ids[index] != model.ids[index]:
			problems.append("%s: turn order changed" % label)
			return
		var fields := {
			"cell": [got.enemies[index], model.enemies[index]],
			"mode": [got.modes[index], model.modes[index]],
			"wander cell": [got.wander_cells[index], model.wander_cells[index]],
			"pause": [got.pauses[index], model.pauses[index]],
			"last known": [got.last_known[index], model.last_known[index]],
			"hostile": [got.hostile[index], model.hostile[index]],
			"health": [got.health[index], model.health[index]],
		}
		for field: String in fields:
			var pair: Array = fields[field]
			if pair[0] != pair[1]:
				problems.append("%s: %s %s, expected %s" % [label, field, pair[0], pair[1]])
