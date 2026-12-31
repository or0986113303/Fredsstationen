class_name MapView
extends Node2D
## Draws the map and the actors as plain colored squares (placeholder art, FR-015).

@export var cell_size: int = 16
@export var floor_color: Color = Color(0.16, 0.17, 0.2)
@export var wall_color: Color = Color(0.46, 0.43, 0.38)
@export var player_color: Color = Color(0.32, 0.76, 0.95)
@export var enemy_color: Color = Color(0.9, 0.32, 0.26)
## Enemy color per enemy kind (index = kind, Spec 003); enemy_color for a kind without one.
@export var kind_colors: Array[Color] = [
	Color(0.9, 0.32, 0.26), Color(0.86, 0.6, 0.18), Color(0.62, 0.78, 0.36)
]
## Outline of the marked target (auto-targeting, Spec 003).
@export var marker_color: Color = Color(1.0, 0.95, 0.4)
## Gap in pixels between an actor's square and its cell's edge.
@export var actor_inset: int = 2
## Gap in pixels for peaceful enemies (Spec 006), drawn smaller than hostile ones.
@export var peaceful_inset: int = 5
## Fog (Spec 005): the color of cells never seen, and how much black is mixed into the floor and
## wall colors of remembered cells (0 = unchanged, 1 = black).
@export var unknown_color: Color = Color(0.04, 0.04, 0.05)
@export_range(0.0, 1.0) var remembered_dim: float = 0.55

## The cell drawn with the marker outline, (-1, -1) for none. Read-only for callers.
var piles: Array[Vector2i] = []
var marked := Vector2i(-1, -1)

var _layout: MapLayout
var _state: GameState
var _kinds: Array[int] = []
var _hostile: Array[bool] = []
var _cell_states := PackedByteArray()


## Remembers what to draw and schedules a redraw. kinds: the enemy kind of each enemy of state
## (same index); marked: the cell to outline, (-1, -1) for none; cell_states: per cell 2 visible,
## 1 remembered, 0 unknown, empty to draw every cell as visible
## (specs/005-field-of-view/contracts/view-and-input.md); hostile: per enemy whether it is hostile,
## empty to draw every enemy as hostile (specs/006-enemy-ai/contracts/view.md).
func show_state(
	layout: MapLayout,
	state: GameState,
	kinds: Array[int] = [],
	marked_cell: Vector2i = Vector2i(-1, -1),
	cell_states: PackedByteArray = PackedByteArray(),
	hostile: Array[bool] = [],
) -> void:
	_layout = layout
	_state = state
	_kinds = kinds
	marked = marked_cell
	_cell_states = cell_states
	_hostile = hostile
	queue_redraw()


## The drawn state of cell: 2 visible, 1 remembered, 0 unknown; 2 without cell states.
func cell_state(cell: Vector2i) -> int:
	if _cell_states.is_empty():
		return 2
	if _layout == null or not _layout.in_bounds(cell):
		return 0
	return _cell_states[cell.y * _layout.width + cell.x]


## Whether enemy index of the shown state is drawn (only on visible cells).
func enemy_drawn(index: int) -> bool:
	if _state == null or index < 0 or index >= _state.enemies.size():
		return false
	return cell_state(_state.enemies[index]) == 2


## Whether enemy index of the shown state is drawn as peaceful (smaller): only when hostility was
## given and the enemy is not hostile.
func enemy_peaceful(index: int) -> bool:
	return index >= 0 and index < _hostile.size() and not _hostile[index]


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


func pile_visible(cell: Vector2i) -> bool:
	return piles.has(cell) and cell_state(cell) == 2


func _draw() -> void:
	if _layout == null or _state == null:
		return
	for y in _layout.height:
		for x in _layout.width:
			var cell := Vector2i(x, y)
			draw_rect(_cell_rect(cell, 0), _terrain_color(cell))
	for index in _state.enemies.size():
		if enemy_drawn(index):
			var inset := peaceful_inset if enemy_peaceful(index) else actor_inset
			draw_rect(_cell_rect(_state.enemies[index], inset), _enemy_color(index))
	draw_rect(_cell_rect(_state.player, actor_inset), player_color)
	for cell in piles:
		if pile_visible(cell):
			var corner := _cell_rect(cell, 0).end
			draw_rect(Rect2(corner - Vector2(8, 7), Vector2(8, 7)), Color("171e29"))
			draw_rect(Rect2(corner - Vector2(7, 6), Vector2(6, 5)), Color("ffc563"))
			draw_rect(Rect2(corner - Vector2(5, 6), Vector2(2, 3)), Color("946340"))
	if _layout.in_bounds(marked) and cell_state(marked) == 2:
		draw_rect(_cell_rect(marked, 0), marker_color, false, 1.0)


func _terrain_color(cell: Vector2i) -> Color:
	var color := wall_color if _layout.is_wall(cell) else floor_color
	match cell_state(cell):
		0:
			return unknown_color
		1:
			return color.lerp(Color.BLACK, remembered_dim)
	return color


func _enemy_color(index: int) -> Color:
	if index < _kinds.size() and _kinds[index] >= 0 and _kinds[index] < kind_colors.size():
		return kind_colors[_kinds[index]]
	return enemy_color


func _cell_rect(cell: Vector2i, inset: int) -> Rect2:
	var origin := Vector2(cell * cell_size) + Vector2(inset, inset)
	var side := float(cell_size - 2 * inset)
	return Rect2(origin, Vector2(side, side))
