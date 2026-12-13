class_name WorldEngine
extends RefCounted
## Runs turns on a world of joined maps: the player acts (move, crossing or wait), then every
## map's enemies act, then the turn count goes up. Behavior:
## specs/002-linked-maps/data-model.md "WorldEngine turn".

## Emitted after a turn is complete (the whole world updated) and after reset(); never in
## between, never for a refused move.
signal state_changed

## Returned when there is no cell to use.
const NO_CELL := Vector2i(-1, -1)

## Read-only for callers.
var world: World
## Read-only for callers.
var state: WorldState


func _init(the_world: World) -> void:
	world = the_world
	state = WorldState.initial(world)


## Moves the player one cell in direction (one of the four unit vectors), crossing into the
## neighbor map when the move leaves the current map, and runs the turn. Returns false, with
## nothing changed and no signal, when the move is refused.
func try_move(direction: Vector2i) -> bool:
	if absi(direction.x) + absi(direction.y) != 1:
		return false
	var layout := world.maps[state.current_map].layout
	var target := state.player + direction
	if layout.in_bounds(target):
		if layout.is_wall(target) or state.maps[state.current_map].enemies.has(target):
			return false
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
		_start_pursuit(state.current_map, next, direction)
		state.current_map = next
		state.player = arrival
	_finish_turn()
	return true


## Spends a turn without moving the player.
func wait() -> void:
	_finish_turn()


## Puts the whole world back to its starting state.
func reset() -> void:
	state = WorldState.initial(world)
	state_changed.emit()


## Enemies of map from within world.pursuit_distance of the edge crossed in direction leave it
## and travel to map to; one at n cells from the edge tries to appear at the end of turn
## turn + 1 + n.
func _start_pursuit(from: int, to: int, direction: Vector2i) -> void:
	var map_state := state.maps[from]
	var index := 0
	while index < map_state.enemies.size():
		var enemy := map_state.enemies[index]
		var distance := world.distance_to_edge(enemy, direction)
		var cell := NO_CELL
		if distance <= world.pursuit_distance:
			cell = _pursuit_cell(to, world.entry_cell(enemy, direction), direction)
		if cell == NO_CELL:
			index += 1
			continue
		map_state.remove(index)
		var due := state.turn + 1 + distance
		state.transit.append(Pursuer.new(to, cell, due, state.next_order, direction))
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


func _finish_turn() -> void:
	for map_index in state.maps.size():
		if map_index == state.current_map:
			_chase(map_index)
		else:
			_walk_home(map_index)
	_arrive(state.turn + 1)
	state.turn += 1
	state_changed.emit()


## Every enemy of the map acts once in turn order, stepping toward the player (Spec 001 rule).
func _chase(map_index: int) -> void:
	var layout := world.maps[map_index].layout
	var enemies := state.maps[map_index].enemies
	for index in enemies.size():
		var blocked: Array[Vector2i] = enemies.duplicate()
		blocked.append(state.player)
		enemies[index] = EnemyStep.step_toward(layout, enemies[index], state.player, blocked)


## Every enemy of a map the player is not on steps once toward its home, unless it is there.
func _walk_home(map_index: int) -> void:
	var layout := world.maps[map_index].layout
	var map_state := state.maps[map_index]
	var enemies := map_state.enemies
	for index in enemies.size():
		var home := map_state.homes[index]
		if enemies[index] != home:
			var blocked: Array[Vector2i] = enemies.duplicate()
			enemies[index] = EnemyStep.step_toward(layout, enemies[index], home, blocked)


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
			map_state.add(pursuer.cell, home)
	state.transit = waiting
	_sort_transit()


func _sort_transit() -> void:
	state.transit.sort_custom(
		func(a: Pursuer, b: Pursuer) -> bool:
			return a.due_turn < b.due_turn or (a.due_turn == b.due_turn and a.order < b.order)
	)
