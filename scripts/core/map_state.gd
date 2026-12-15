class_name MapState
extends RefCounted
## The enemies of one map of a world (specs/002-linked-maps/data-model.md "MapState", with the
## combat lists of specs/003-turn-based-combat/data-model.md and the vision fields of
## specs/005-field-of-view/data-model.md).

## No last known cell.
const NO_CELL := Vector2i(-1, -1)

## Enemy cells; the index is the enemy's place in this map's turn order.
var enemies: Array[Vector2i] = []
## Home cell of the enemy with the same index: its start cell, or its arrival cell after a
## pursuit. Always the same size as enemies.
var homes: Array[Vector2i] = []
## Enemy kind index of the enemy with the same index (0 without combat).
var kinds: Array[int] = []
## Current health of the enemy with the same index (0 without combat).
var health: Array[int] = []
## Stable id of the enemy with the same index: kept while it moves and pursues, never reused
## before a restart (specs/003-turn-based-combat/research.md R13).
var ids: Array[int] = []
## The cell where the enemy with the same index last saw the player, NO_CELL for none (Spec 005;
## always NO_CELL without vision).
var last_known: Array[Vector2i] = []
## One byte per cell of the map (row-major), 1 for every cell the player saw on this map since the
## restart (Spec 005); empty without vision.
var seen: PackedByteArray = PackedByteArray()


func add(
	cell: Vector2i,
	home: Vector2i,
	kind: int = 0,
	current_health: int = 0,
	id: int = -1,
	known: Vector2i = NO_CELL,
) -> void:
	enemies.append(cell)
	homes.append(home)
	kinds.append(kind)
	health.append(current_health)
	ids.append(id)
	last_known.append(known)


func remove(index: int) -> void:
	enemies.remove_at(index)
	homes.remove_at(index)
	kinds.remove_at(index)
	health.remove_at(index)
	ids.remove_at(index)
	last_known.remove_at(index)


func duplicate_state() -> MapState:
	var copy := MapState.new()
	copy.enemies = enemies.duplicate()
	copy.homes = homes.duplicate()
	copy.kinds = kinds.duplicate()
	copy.health = health.duplicate()
	copy.ids = ids.duplicate()
	copy.last_known = last_known.duplicate()
	copy.seen = seen.duplicate()
	return copy


func equals(other: MapState) -> bool:
	return (
		other != null
		and enemies == other.enemies
		and homes == other.homes
		and kinds == other.kinds
		and health == other.health
		and ids == other.ids
		and last_known == other.last_known
		and seen == other.seen
	)
