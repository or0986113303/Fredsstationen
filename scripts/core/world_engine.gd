class_name WorldEngine
extends RefCounted
## Runs turns on a world of joined maps: the player acts (move, crossing, wait or attack), then
## every map's enemies act, then the turn count goes up. Behavior:
## specs/002-linked-maps/data-model.md "WorldEngine turn", with combat from
## specs/003-turn-based-combat/data-model.md "WorldEngine (changed)".

## Emitted after a turn is complete (the whole world updated) and after reset(); never in
## between, never for a refused move.
signal state_changed

## Returned when there is no cell to use.
const NO_CELL := Vector2i(-1, -1)

## Read-only for callers.
var world: World
## Read-only for callers.
var state: WorldState
## The player's skill limits and effects (Spec 007, specs/007-data-layer/contracts/
## skill-engine.md "SkillTurn"). Read-only for callers.
var skills: SkillTurn

## The world's random generator; its state is loaded from and stored to state.rng_state around
## the rolls of a turn, so a copy of the state replays the same rolls.
var _rng := RandomNumberGenerator.new()
## The behavior generator (wander cells and pauses, Spec 006); loaded from and stored to
## state.behavior_rng_state like _rng.
var _behavior_rng := RandomNumberGenerator.new()
## The enemies' actions (Spec 006, specs/006-enemy-ai/data-model.md "EnemyTurn").
var _enemy_turn: EnemyTurn


func _init(the_world: World) -> void:
	world = the_world
	_enemy_turn = EnemyTurn.new(world)
	# A callable on a method keeps no reference to the engine, so there is no cycle.
	skills = SkillTurn.new(world, _current_state)
	state = WorldState.initial(world)
	_update_view()


## Moves the player one cell in direction (one of the four unit vectors), crossing into the
## neighbor map when the move leaves the current map, and runs the turn. Returns false, with
## nothing changed and no signal, when the move is refused or the player is defeated.
func try_move(direction: Vector2i) -> bool:
	if state.is_defeated() or absi(direction.x) + absi(direction.y) != 1:
		return false
	var layout := world.maps[state.current_map].layout
	var target := state.player + direction
	if layout.in_bounds(target):
		if layout.is_wall(target) or state.maps[state.current_map].enemies.has(target):
			return false
		_begin_turn()
		state.player = target
	else:
		var next := world.neighbor(state.current_map, direction)
		if next < 0:
			return false
		var facing := world.entry_cell(state.player, direction)
		if world.maps[next].layout.is_wall(facing):
			return false
		var arrival := world.arrival_cell(next, facing, direction, state.maps[next].enemies)
		if arrival == NO_CELL:
			return false
		_begin_turn()
		_enemy_turn.perceive_departure(state.current_map)
		_start_pursuit(state.current_map, next, direction)
		state.current_map = next
		state.player = arrival
	_finish_turn()
	return true


## A refused transfer never starts a turn or advances either generator.
func transfer(id: StringName, quantity: int, pickup: bool) -> String:
	var kind := InventoryRequest.Kind.PICKUP if pickup else InventoryRequest.Kind.DROP
	return _commit_inventory(InventoryRequest.new(kind, id, quantity))


func preview_gear(slot: StringName, id: StringName = &"") -> InventoryPlan:
	return InventoryRules.plan(state, InventoryRequest.new(InventoryRequest.Kind.GEAR, id, 1, slot))


func gear(slot: StringName, id: StringName = &"") -> String:
	return _commit_inventory(InventoryRequest.new(InventoryRequest.Kind.GEAR, id, 1, slot))


func _commit_inventory(request: InventoryRequest) -> String:
	var plan := InventoryRules.plan(state, request)
	if not plan.reason.is_empty():
		return plan.reason
	_begin_turn()
	state.inventory = plan.candidate
	_finish_turn()
	return ""


## Spends a turn without moving the player; false, with nothing changed, while defeated.
func wait() -> bool:
	if state.is_defeated():
		return false
	_begin_turn()
	_finish_turn()
	return true


## Uses the player's attack in slot (melee, ranged, skill_1 to skill_9; an attack id in inline
## worlds) and runs the turn (specs/007-data-layer/contracts/skill-engine.md). Returns false, with
## nothing changed and no signal, without combat, while defeated, for an empty slot, for a refusal
## of skills.check(slot), and when a skill that needs a target has no visible enemy of the current
## map on target. A heal needs no target. An enemy out of range or (range above 1) behind a wall is
## attacked in vain: the turn runs with one TOO_FAR or BLOCKED outcome and no cost, cooldown or roll
## (specs/003-turn-based-combat/research.md R14). A reached target is struck with every enemy of
## the skill's area, each with its own rolls.
func attack(slot: StringName, target: Vector2i = NO_CELL) -> bool:
	if world.combat == null or state.is_defeated():
		return false
	var check := skills.check(slot)
	if not check.known or check.refusal != SkillTurn.Refusal.NONE:
		return false
	var used := skills.attack_in(slot)
	if not check.needs_target:
		_begin_turn()
		skills.pay(used)
		skills.heal(used as Skill, _rng)
		_finish_turn()
		return true
	var index := state.maps[state.current_map].enemies.find(target)
	if index < 0 or not is_visible(target):
		return false
	_begin_turn()
	var reach := _reach(used, target)
	if reach == AttackOutcome.Reach.REACHED:
		skills.pay(used)
		_strike_area(used, target, index)
	else:
		var kind := state.maps[state.current_map].kinds[index]
		state.outcomes.append(
			AttackOutcome.new(AttackOutcome.PLAYER, kind, used.id, false, 0, false, reach)
		)
	_finish_turn()
	return true


## The cells of the current map's enemies that attack_id can reach (within range and, for a range
## above 1, no wall on the line), nearest first (Manhattan distance), then by row, then by column.
## Empty without combat or while defeated.
func targets(attack_id: StringName) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for id in enemy_ids(attack_id):
		cells.append(enemy_cell(id))
	return cells


## The ids of the current map's enemies in the order of targets(); with a slot only those its
## attack can reach (none for an empty slot or a heal); with vision only those on visible cells.
## Empty without combat or while defeated.
func enemy_ids(attack_id: StringName = &"") -> Array[int]:
	var ids: Array[int] = []
	if world.combat == null or state.is_defeated():
		return ids
	var used: AttackResource = null
	if attack_id != &"":
		used = skills.attack_in(attack_id)
		var skill := used as Skill
		if used == null or (skill != null and skill.effect == Skill.Effect.HEAL):
			return ids
	var map_state := state.maps[state.current_map]
	var order: Array[int] = []
	for index in map_state.enemies.size():
		var cell := map_state.enemies[index]
		if not is_visible(cell):
			continue
		if used == null or _reach(used, cell) == AttackOutcome.Reach.REACHED:
			order.append(index)
	var player := state.player
	var cells := map_state.enemies
	order.sort_custom(
		func(i: int, j: int) -> bool:
			var a := cells[i]
			var b := cells[j]
			var da := absi(a.x - player.x) + absi(a.y - player.y)
			var db := absi(b.x - player.x) + absi(b.y - player.y)
			if da != db:
				return da < db
			return a.y < b.y or (a.y == b.y and a.x < b.x)
	)
	for index in order:
		ids.append(map_state.ids[index])
	return ids


## The id of the current map's enemy on cell, or -1 (also when the cell is not visible).
func enemy_at(cell: Vector2i) -> int:
	var map_state := state.maps[state.current_map]
	var index := map_state.enemies.find(cell)
	return map_state.ids[index] if index >= 0 and is_visible(cell) else -1


## Per cell of the current map (row-major): 2 visible, 1 remembered, 0 unknown; empty without
## vision (specs/005-field-of-view/contracts/vision-engine.md).
func cell_states() -> PackedByteArray:
	var states := PackedByteArray()
	if not world.has_vision:
		return states
	var seen := state.maps[state.current_map].seen
	states.resize(seen.size())
	for index in seen.size():
		states[index] = 2 if state.visible[index] == 1 else seen[index]
	return states


## Whether the player sees cell on the current map now; always true without vision.
func is_visible(cell: Vector2i) -> bool:
	if not world.has_vision:
		return true
	var layout := world.maps[state.current_map].layout
	if not layout.in_bounds(cell):
		return false
	return state.visible[cell.y * layout.width + cell.x] == 1


## The cell of the current map's enemy with id, or NO_CELL (defeated, on another map or in
## transit).
func enemy_cell(id: int) -> Vector2i:
	if id < 0:
		return NO_CELL
	var map_state := state.maps[state.current_map]
	var index := map_state.ids.find(id)
	return map_state.enemies[index] if index >= 0 else NO_CELL


## Whether the enemy with id, on any map or in transit, is hostile; false for an unknown id
## (specs/006-enemy-ai/contracts/behavior-engine.md "Queries").
func enemy_hostile(id: int) -> bool:
	if id < 0:
		return false
	for map_state in state.maps:
		var index := map_state.ids.find(id)
		if index >= 0:
			return map_state.hostile[index]
	for pursuer in state.transit:
		if pursuer.id == id:
			return pursuer.hostile
	return false


## The EnemyBehavior.Mode of the most recent action of the enemy with id, on any map or in
## transit; -1 for an unknown id (specs/006-enemy-ai/contracts/behavior-engine.md "Queries").
func enemy_mode(id: int) -> int:
	if id < 0:
		return -1
	for map_state in state.maps:
		var index := map_state.ids.find(id)
		if index >= 0:
			return map_state.modes[index]
	for pursuer in state.transit:
		if pursuer.id == id:
			return pursuer.mode
	return -1


## Puts the whole world back to its starting state (health, defeated enemies and the generator
## included).
func reset() -> void:
	state = WorldState.initial(world)
	_update_view()
	state_changed.emit()


## Enemies of map from within world.pursuit_distance of the edge crossed in direction leave it
## and travel to map to; one at n cells from the edge tries to appear at the end of turn
## turn + 1 + n. With vision only enemies with a last known cell pursue.
func _start_pursuit(from: int, to: int, direction: Vector2i) -> void:
	var map_state := state.maps[from]
	var index := 0
	while index < map_state.enemies.size():
		var enemy := map_state.enemies[index]
		var distance := world.distance_to_edge(enemy, direction)
		var cell := NO_CELL
		if distance <= world.pursuit_distance and _enemy_turn.may_pursue(from, index):
			cell = _pursuit_cell(to, world.entry_cell(enemy, direction), direction)
		if cell == NO_CELL:
			index += 1
			continue
		var kind := map_state.kinds[index]
		var health := map_state.health[index]
		var id := map_state.ids[index]
		var hostile := map_state.hostile[index]
		var mode := map_state.modes[index]
		map_state.remove(index)
		var due := state.turn + 1 + distance
		state.transit.append(
			Pursuer.new(to, cell, due, state.next_order, direction, kind, health, id, hostile, mode)
		)
		state.next_order += 1
	_sort_transit()


## The facing cell when it is floor, otherwise the nearest floor cell on the same entry edge
## (smaller index on a tie), or NO_CELL when the edge has none.
func _pursuit_cell(map_index: int, facing: Vector2i, direction: Vector2i) -> Vector2i:
	var layout := world.maps[map_index].layout
	if not layout.is_wall(facing):
		return facing
	var along := Vector2i(absi(direction.y), absi(direction.x))
	for step in range(1, maxi(world.map_size.x, world.map_size.y)):
		for side: int in [-1, 1]:
			var cell: Vector2i = facing + along * step * side
			if layout.in_bounds(cell) and not layout.is_wall(cell):
				return cell
	return NO_CELL


## Clears the outcomes of the previous turn and loads the generator; called once an action is
## accepted, before it changes anything.
func _begin_turn() -> void:
	state.outcomes.clear()
	_rng.state = state.rng_state
	_behavior_rng.state = state.behavior_rng_state
	_enemy_turn.begin(state, _rng, _behavior_rng)


## The enemies act, the pursuers arrive, stamina returns and cooldowns count down (Spec 007, also on
## the fatal turn), the generator is stored and the turn count goes up. The
## attack that defeats the player ends the enemies' part at once: the remaining enemies, the other
## maps and the arrivals are skipped.
func _finish_turn() -> void:
	_enemies_act()
	if not state.is_defeated():
		_arrive(state.turn + 1)
	skills.end_turn()
	state.rng_state = _rng.state
	state.behavior_rng_state = _behavior_rng.state
	state.turn += 1
	_update_view()
	state_changed.emit()


## Every enemy of every map acts once, maps in world order, enemies in turn order; the attack that
## defeats the player ends the enemies' part at once.
func _enemies_act() -> void:
	for map_index in state.maps.size():
		for index in state.maps[map_index].enemies.size():
			if _enemy_turn.act(map_index, index):
				return


## With vision: the player's visible cells on the current map from the player's cell, added to
## that map's remembered cells. Runs after every turn (the fatal one included), after reset and on
## construction (specs/005-field-of-view/research.md R8).
func _update_view() -> void:
	if not world.has_vision:
		return
	var layout := world.maps[state.current_map].layout
	state.visible = Vision.visible_cells(layout, state.player, world.player_sight)
	var seen := state.maps[state.current_map].seen
	for index in state.visible.size():
		if state.visible[index] == 1:
			seen[index] = 1
	state.maps[state.current_map].seen = seen


## Whether the player's attack reaches cell on the current map: TOO_FAR out of range, BLOCKED for
## a range above 1 with a wall on the line of fire (checked in that order), otherwise REACHED.
func _reach(used: AttackResource, cell: Vector2i) -> AttackOutcome.Reach:
	if not Combat.in_range(state.player, cell, used.max_range):
		return AttackOutcome.Reach.TOO_FAR
	var layout := world.maps[state.current_map].layout
	if used.max_range > 1 and not Combat.line_clear(layout, state.player, cell):
		return AttackOutcome.Reach.BLOCKED
	return AttackOutcome.Reach.REACHED


## The player's reached attack on the enemy at index of the current map and, for a skill, on every
## other enemy of its area (SkillTurn.area_targets, fixed before the first roll). Enemies are looked
## up by id, because defeated ones leave the lists; seen is decided before any strike.
func _strike_area(used: AttackResource, target: Vector2i, index: int) -> void:
	var map_state := state.maps[state.current_map]
	var ids: Array[int] = [map_state.ids[index]]
	if used is Skill:
		ids = skills.area_targets(used as Skill, target)
	var seen: Array[bool] = []
	for id in ids:
		seen.append(is_visible(enemy_cell(id)))
	for order in ids.size():
		var at := map_state.ids.find(ids[order])
		if at >= 0:
			_strike_enemy(used, at, seen[order])


## The player's attack on the enemy at index of the current map; a defeated enemy is removed with
## its home, kind and health.
func _strike_enemy(used: AttackResource, index: int, seen: bool = true) -> void:
	var map_state := state.maps[state.current_map]
	var kind := map_state.kinds[index]
	var roll := world.combat.resolve(used, world.combat.enemy_kinds[kind], _rng)
	map_state.health[index] -= roll.damage
	var defeated := map_state.health[index] <= 0
	var outcome := AttackOutcome.new(
		AttackOutcome.PLAYER, kind, used.id, roll.hit, roll.damage, defeated
	)
	outcome.seen = seen
	state.outcomes.append(outcome)
	if defeated:
		map_state.remove(index)
	else:
		_enemy_turn.provoke(state.current_map, index)


## Pursuers due by turn due join their map, in transit order; one whose cell holds the player
## or an enemy tries again at the end of the next turn.
func _arrive(due: int) -> void:
	var waiting: Array[Pursuer] = []
	for pursuer in state.transit:
		var map_state := state.maps[pursuer.target_map]
		var player_there := pursuer.target_map == state.current_map and state.player == pursuer.cell
		if pursuer.due_turn > due:
			waiting.append(pursuer)
		elif player_there or map_state.enemies.has(pursuer.cell):
			pursuer.due_turn = due + 1
			waiting.append(pursuer)
		else:
			var home := world.home_inward(pursuer.target_map, pursuer.cell, pursuer.direction)
			map_state.add(
				pursuer.cell,
				home,
				pursuer.kind,
				pursuer.health,
				pursuer.id,
				MapState.NO_CELL,
				pursuer.hostile,
				pursuer.mode
			)
	state.transit = waiting
	_sort_transit()


func _sort_transit() -> void:
	state.transit.sort_custom(
		func(a: Pursuer, b: Pursuer) -> bool:
			return a.due_turn < b.due_turn or (a.due_turn == b.due_turn and a.order < b.order)
	)


func _current_state() -> WorldState:
	return state
