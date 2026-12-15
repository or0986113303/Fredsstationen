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
## Enemy kind index and current health, carried to the target map (Spec 003; 0 without combat).
var kind: int
var health: int
## The enemy's stable id, carried to the target map (Spec 003, research.md R13).
var id: int
## Whether the enemy is hostile and the mode of its last action, carried to the target map
## (Spec 006, specs/006-enemy-ai/data-model.md "Pursuer").
var hostile: bool
var mode: int


func _init(
	map_index: int = 0,
	arrival: Vector2i = Vector2i.ZERO,
	due: int = 0,
	number: int = 0,
	crossing: Vector2i = Vector2i.ZERO,
	kind_index: int = 0,
	current_health: int = 0,
	enemy_id: int = -1,
	is_hostile: bool = true,
	last_mode: int = EnemyBehavior.Mode.WANDERING
) -> void:
	target_map = map_index
	cell = arrival
	due_turn = due
	order = number
	direction = crossing
	kind = kind_index
	health = current_health
	id = enemy_id
	hostile = is_hostile
	mode = last_mode


func duplicate_pursuer() -> Pursuer:
	return Pursuer.new(
		target_map, cell, due_turn, order, direction, kind, health, id, hostile, mode
	)


func equals(other: Pursuer) -> bool:
	return (
		other != null
		and target_map == other.target_map
		and cell == other.cell
		and due_turn == other.due_turn
		and order == other.order
		and direction == other.direction
		and kind == other.kind
		and health == other.health
		and id == other.id
		and hostile == other.hostile
		and mode == other.mode
	)
