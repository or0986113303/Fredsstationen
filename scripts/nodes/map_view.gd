class_name MapView
extends Node2D
## Draws the map and the actors as plain colored squares (placeholder art, FR-015).

@export var cell_size: int = 16
@export var floor_color: Color = Color(0.16, 0.17, 0.2)
@export var wall_color: Color = Color(0.46, 0.43, 0.38)
@export var player_color: Color = Color(0.32, 0.76, 0.95)
@export var enemy_color: Color = Color(0.9, 0.32, 0.26)
## Enemy color per enemy kind (index = kind, Spec 003); enemy_color for a kind without one.
@export var kind_colors: Array[Color] = [Color(0.9, 0.32, 0.26), Color(0.86, 0.6, 0.18)]
## Outline of the marked target (auto-targeting, Spec 003).
@export var marker_color: Color = Color(1.0, 0.95, 0.4)
## Gap in pixels between an actor's square and its cell's edge.
@export var actor_inset: int = 2

## The cell drawn with the marker outline, (-1, -1) for none. Read-only for callers.
var marked := Vector2i(-1, -1)

var _layout: MapLayout
var _state: GameState
var _kinds: Array[int] = []


## Remembers what to draw and schedules a redraw. kinds: the enemy kind of each enemy of state
## (same index); marked: the cell to outline, (-1, -1) for none.
func show_state(
	layout: MapLayout,
	state: GameState,
	kinds: Array[int] = [],
	marked_cell: Vector2i = Vector2i(-1, -1),
) -> void:
	_layout = layout
	_state = state
	_kinds = kinds
	marked = marked_cell
	queue_redraw()


## The map cell under position (local to this node), or (-1, -1) outside the map.
func cell_at(position_in_view: Vector2) -> Vector2i:
	if _layout == null:
		return Vector2i(-1, -1)
	var cell := Vector2i((position_in_view / float(cell_size)).floor())
	return cell if _layout.in_bounds(cell) else Vector2i(-1, -1)


## The size of the drawn map in pixels.
func map_size() -> Vector2:
	if _layout == null:
		return Vector2.ZERO
	return Vector2(_layout.width, _layout.height) * cell_size


func _draw() -> void:
	if _layout == null or _state == null:
		return
	for y in _layout.height:
		for x in _layout.width:
			var cell := Vector2i(x, y)
			var color := wall_color if _layout.is_wall(cell) else floor_color
			draw_rect(_cell_rect(cell, 0), color)
	for index in _state.enemies.size():
		draw_rect(_cell_rect(_state.enemies[index], actor_inset), _enemy_color(index))
	draw_rect(_cell_rect(_state.player, actor_inset), player_color)
	if _layout.in_bounds(marked):
		draw_rect(_cell_rect(marked, 0), marker_color, false, 1.0)


func _enemy_color(index: int) -> Color:
	if index < _kinds.size() and _kinds[index] >= 0 and _kinds[index] < kind_colors.size():
		return kind_colors[_kinds[index]]
	return enemy_color


func _cell_rect(cell: Vector2i, inset: int) -> Rect2:
	var origin := Vector2(cell * cell_size) + Vector2(inset, inset)
	var side := float(cell_size - 2 * inset)
	return Rect2(origin, Vector2(side, side))
