class_name MapLayout
extends RefCounted
## A rectangle of floor and wall cells with the actors' start cells. Read-only after
## MapLayoutParser created it. Coordinates are Vector2i(column, row), (0, 0) at the top left.

const ENEMY_GLYPH := "E"

var width: int
var height: int
var player_start: Vector2i
## Enemy start cells in reading order; this order is the enemy turn order.
var enemy_starts: Array[Vector2i] = []
## The map character of each enemy start, same index as enemy_starts ("E" for Spec 001 and
## Spec 002 maps); WorldParser turns it into an enemy kind (Spec 003).
var enemy_glyphs: PackedStringArray = PackedStringArray()
## Row-major, 1 = wall. Private by convention: query it through is_wall().
var walls: PackedByteArray = PackedByteArray()
## False only for maps parsed with require_player = false whose rows hold no '@'
## (maps of a world: specs/002-linked-maps/research.md R2); player_start is then meaningless.
var has_player_start: bool = true


func _init(
	map_width: int,
	map_height: int,
	wall_cells: PackedByteArray,
	player: Vector2i,
	enemies: Array[Vector2i],
	has_player: bool = true,
	glyphs: PackedStringArray = PackedStringArray(),
) -> void:
	width = map_width
	height = map_height
	walls = wall_cells
	player_start = player
	enemy_starts = enemies
	has_player_start = has_player
	enemy_glyphs = glyphs
	if enemy_glyphs.is_empty():
		for i in enemy_starts.size():
			enemy_glyphs.append(ENEMY_GLYPH)


func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


## True for wall cells and for every cell outside the map.
func is_wall(cell: Vector2i) -> bool:
	if not in_bounds(cell):
		return true
	return walls[cell.y * width + cell.x] == 1


func is_floor(cell: Vector2i) -> bool:
	return not is_wall(cell)
