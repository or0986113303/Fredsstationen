class_name TurnEngine
extends RefCounted
## Runs turns on one map: the player acts (move or wait), then every enemy acts once in
## order, then the turn count goes up. Behavior: specs/001-grid-turn-movement/data-model.md
## "TurnEngine".

## Emitted after a turn is complete (player, every enemy and the count updated) and after
## reset(); never in between, never for a refused move.
signal state_changed

## Read-only for callers.
var layout: MapLayout
## Read-only for callers.
var state: GameState


func _init(map_layout: MapLayout) -> void:
	layout = map_layout
	state = GameState.initial(layout)


## Moves the player one cell in direction (one of the four unit vectors) and runs the turn.
## Returns false, with nothing changed and no signal, when the target is a wall, outside the
## map or occupied, or the direction is not a unit step.
func try_move(direction: Vector2i) -> bool:
	if absi(direction.x) + absi(direction.y) != 1:
		return false
	var target := state.player + direction
	if layout.is_wall(target) or state.is_occupied(target):
		return false
	state.player = target
	_finish_turn()
	return true


## Spends a turn without moving the player: every enemy acts, the count goes up.
func wait() -> void:
	_finish_turn()


## Puts every actor back on its start cell and the turn count to 0.
func reset() -> void:
	state = GameState.initial(layout)
	state_changed.emit()


func _finish_turn() -> void:
	_run_enemies()
	state.turn += 1
	state_changed.emit()


## Every enemy acts once, in turn order, on the state already changed by the ones before it.
func _run_enemies() -> void:
	for index in state.enemies.size():
		state.enemies[index] = EnemyStep.choose(layout, state, index)
