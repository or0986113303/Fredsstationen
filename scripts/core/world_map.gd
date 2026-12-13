class_name WorldMap
extends RefCounted
## One parsed map of a World. Read-only after WorldParser created it.

var id: StringName
var name_key: String
var grid_cell: Vector2i
var layout: MapLayout


func _init(map_id: StringName, key: String, cell: Vector2i, map_layout: MapLayout) -> void:
	id = map_id
	name_key = key
	grid_cell = cell
	layout = map_layout
