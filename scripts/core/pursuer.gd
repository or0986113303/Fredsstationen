class_name Pursuer
extends RefCounted
## An enemy in transit between two maps (specs/002-linked-maps/data-model.md "Pursuer").

## Index of the map it will join.
var target_map: int
## Arrival cell on that map: always floor, fixed when the pursuit starts.
var cell: Vector2i
## The turn count at the end of the turn in which it tries to appear.
var due_turn: int
## Creation number: a stable order among pursuers due in the same turn.
var order: int
## The direction of the crossing it follows; its home on the target map lies inward from cell.
var direction: Vector2i


func _init(
	map_index: int = 0,
	arrival: Vector2i = Vector2i.ZERO,
	due: int = 0,
	number: int = 0,
	crossing: Vector2i = Vector2i.ZERO
) -> void:
	target_map = map_index
	cell = arrival
	due_turn = due
	order = number
	direction = crossing


func duplicate_pursuer() -> Pursuer:
	return Pursuer.new(target_map, cell, due_turn, order, direction)


func equals(other: Pursuer) -> bool:
	return (
		other != null
		and target_map == other.target_map
		and cell == other.cell
		and due_turn == other.due_turn
		and order == other.order
		and direction == other.direction
	)
