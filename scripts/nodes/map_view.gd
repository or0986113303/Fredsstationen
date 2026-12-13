class_name MapView
extends Node2D
## Draws the map and the actors as plain colored squares (placeholder art, FR-015).

@export var cell_size: int = 16
@export var floor_color: Color = Color(0.16, 0.17, 0.2)
@export var wall_color: Color = Color(0.46, 0.43, 0.38)
@export var player_color: Color = Color(0.32, 0.76, 0.95)
@export var enemy_color: Color = Color(0.9, 0.32, 0.26)
## Gap in pixels between an actor's square and its cell's edge.
@export var actor_inset: int = 2

var _layout: MapLayout
var _state: GameState


## Remembers what to draw and schedules a redraw.
func show_state(layout: MapLayout, state: GameState) -> void:
	_layout = layout
	_state = state
	queue_redraw()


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
	for enemy: Vector2i in _state.enemies:
		draw_rect(_cell_rect(enemy, actor_inset), enemy_color)
	draw_rect(_cell_rect(_state.player, actor_inset), player_color)


func _cell_rect(cell: Vector2i, inset: int) -> Rect2:
	var origin := Vector2(cell * cell_size) + Vector2(inset, inset)
	var side := float(cell_size - 2 * inset)
	return Rect2(origin, Vector2(side, side))
