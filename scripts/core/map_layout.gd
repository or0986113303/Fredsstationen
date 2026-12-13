class_name MapLayout
extends RefCounted
## A rectangle of floor and wall cells with the actors' start cells. Read-only after
## MapLayoutParser created it. Coordinates are Vector2i(column, row), (0, 0) at the top left.

var width: int
var height: int
var player_start: Vector2i
## Enemy start cells in reading order; this order is the enemy turn order.
var enemy_starts: Array[Vector2i] = []
## Row-major, 1 = wall. Private by convention: query it through is_wall().
var walls: PackedByteArray = PackedByteArray()


func _init(
	map_width: int,
	map_height: int,
	wall_cells: PackedByteArray,
	player: Vector2i,
	enemies: Array[Vector2i],
) -> void:
	width = map_width
	height = map_height
	walls = wall_cells
	player_start = player
	enemy_starts = enemies


func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


## True for wall cells and for every cell outside the map.
func is_wall(cell: Vector2i) -> bool:
	if not in_bounds(cell):
		return true
	return walls[cell.y * width + cell.x] == 1


func is_floor(cell: Vector2i) -> bool:
	return not is_wall(cell)
