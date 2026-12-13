class_name GameState
extends RefCounted
## Everything that changes during play: the actors' cells and the turn count.

var player: Vector2i
## Enemy cells; the index is the enemy's place in the turn order.
var enemies: Array[Vector2i] = []
## Spent turns, 0 at the start.
var turn: int = 0


static func initial(layout: MapLayout) -> GameState:
	var state := GameState.new()
	state.player = layout.player_start
	state.enemies = layout.enemy_starts.duplicate()
	state.turn = 0
	return state


## True when the player or any enemy stands on the cell.
func is_occupied(cell: Vector2i) -> bool:
	return cell == player or enemies.has(cell)


func duplicate_state() -> GameState:
	var copy := GameState.new()
	copy.player = player
	copy.enemies = enemies.duplicate()
	copy.turn = turn
	return copy


func equals(other: GameState) -> bool:
	if other == null:
		return false
	return player == other.player and turn == other.turn and enemies == other.enemies
