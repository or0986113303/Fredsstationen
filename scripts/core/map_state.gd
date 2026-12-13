class_name MapState
extends RefCounted
## The enemies of one map of a world (specs/002-linked-maps/data-model.md "MapState").

## Enemy cells; the index is the enemy's place in this map's turn order.
var enemies: Array[Vector2i] = []
## Home cell of the enemy with the same index: its start cell, or its arrival cell after a
## pursuit. Always the same size as enemies.
var homes: Array[Vector2i] = []


func add(cell: Vector2i, home: Vector2i) -> void:
	enemies.append(cell)
	homes.append(home)


func remove(index: int) -> void:
	enemies.remove_at(index)
	homes.remove_at(index)


func duplicate_state() -> MapState:
	var copy := MapState.new()
	copy.enemies = enemies.duplicate()
	copy.homes = homes.duplicate()
	return copy


func equals(other: MapState) -> bool:
	return other != null and enemies == other.enemies and homes == other.homes
