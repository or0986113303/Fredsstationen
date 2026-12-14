class_name MapState
extends RefCounted
## The enemies of one map of a world (specs/002-linked-maps/data-model.md "MapState", with the
## combat lists of specs/003-turn-based-combat/data-model.md).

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


func add(
	cell: Vector2i, home: Vector2i, kind: int = 0, current_health: int = 0, id: int = -1
) -> void:
	enemies.append(cell)
	homes.append(home)
	kinds.append(kind)
	health.append(current_health)
	ids.append(id)


func remove(index: int) -> void:
	enemies.remove_at(index)
	homes.remove_at(index)
	kinds.remove_at(index)
	health.remove_at(index)
	ids.remove_at(index)


func duplicate_state() -> MapState:
	var copy := MapState.new()
	copy.enemies = enemies.duplicate()
	copy.homes = homes.duplicate()
	copy.kinds = kinds.duplicate()
	copy.health = health.duplicate()
	copy.ids = ids.duplicate()
	return copy


func equals(other: MapState) -> bool:
	return (
		other != null
		and enemies == other.enemies
		and homes == other.homes
		and kinds == other.kinds
		and health == other.health
		and ids == other.ids
	)
