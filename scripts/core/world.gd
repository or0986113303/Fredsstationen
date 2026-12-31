class_name World
extends RefCounted
## A world of same-size maps on a world grid. Read-only after WorldParser created it.
## Behavior: specs/002-linked-maps/data-model.md "Static world".

## In resource order; the order maps are processed in a turn.
var maps: Array[WorldMap] = []
## Width and height shared by every map.
var map_size: Vector2i
var pursuit_distance: int
## Index of the map holding the player start.
var start_map: int
## Combat data and rules (Spec 003); null without combat data.
var combat: Combat = null
## The catalog the combat data comes from (Spec 007); null without combat or with inline data.
var catalog: Catalog = null
var starting_inventory: InventoryState
## Per map (same index as maps), the enemy kind index of each enemy start (0 without combat).
var map_kinds: Array = []
## Field of view (Spec 005, specs/005-field-of-view/data-model.md "World"): whether the world
## has vision data, the player's sight range (0 without) and the sight range per enemy kind
## index (one entry, the default, without combat; empty without vision).
var has_vision: bool = false
var player_sight: int = 0
var enemy_sight: Array[int] = []
## Enemy behavior (Spec 006, specs/006-enemy-ai/data-model.md "World"): whether the world has
## behavior data, and the behavior per enemy kind (the built-in behavior without it).
var has_behavior: bool = false
var behavior: EnemyBehavior = EnemyBehavior.builtin(1)

var _index_by_cell: Dictionary = {}


func _init(
	world_maps: Array[WorldMap], size: Vector2i, distance: int, start_map_index: int
) -> void:
	maps = world_maps
	map_size = size
	pursuit_distance = distance
	start_map = start_map_index
	for index in maps.size():
		_index_by_cell[maps[index].grid_cell] = index
		var kinds: Array[int] = []
		kinds.resize(maps[index].layout.enemy_starts.size())
		kinds.fill(0)
		map_kinds.append(kinds)


## The sight range of enemy kind kind (worlds with vision only).
func sight_of_kind(kind: int) -> int:
	return enemy_sight[kind]


## The index of the map across the edge of map_index in direction, or -1 when there is none.
func neighbor(map_index: int, direction: Vector2i) -> int:
	return _index_by_cell.get(maps[map_index].grid_cell + direction, -1)


## The cell of the neighbor map that faces cell across the edge in direction: same row across
## the left and right edges, same column across the top and bottom edges.
func entry_cell(cell: Vector2i, direction: Vector2i) -> Vector2i:
	if direction == Vector2i.RIGHT:
		return Vector2i(0, cell.y)
	if direction == Vector2i.LEFT:
		return Vector2i(map_size.x - 1, cell.y)
	if direction == Vector2i.DOWN:
		return Vector2i(cell.x, 0)
	return Vector2i(cell.x, map_size.y - 1)


## True when cell lies on any edge of a map.
func is_edge(cell: Vector2i) -> bool:
	return cell.x == 0 or cell.y == 0 or cell.x == map_size.x - 1 or cell.y == map_size.y - 1


## The home of a pursuer that arrived on arrival after crossing in direction: the first floor
## cell inward along direction that is not on an edge, or arrival when a wall or the far side
## comes first. Keeps settled enemies off the openings.
func home_inward(map_index: int, arrival: Vector2i, direction: Vector2i) -> Vector2i:
	var layout := maps[map_index].layout
	var cell := arrival + direction
	while layout.in_bounds(cell) and not layout.is_wall(cell):
		if not is_edge(cell):
			return cell
		cell += direction
	return arrival


## Where the player lands when crossing in direction onto facing (a floor cell of the entry
## edge): facing when it is not taken, otherwise the nearest cell of the opening (the run of
## floor cells on the entry edge containing facing) not taken, the smaller index on a tie;
## (-1, -1) when every cell of the opening is taken.
func arrival_cell(
	map_index: int, facing: Vector2i, direction: Vector2i, taken: Array[Vector2i]
) -> Vector2i:
	if not taken.has(facing):
		return facing
	var layout := maps[map_index].layout
	var along := Vector2i(absi(direction.y), absi(direction.x))
	var open_sides: Array[bool] = [true, true]
	var step := 1
	while open_sides[0] or open_sides[1]:
		for side in 2:
			if not open_sides[side]:
				continue
			var cell := facing + along * step * (2 * side - 1)
			if not layout.in_bounds(cell) or layout.is_wall(cell):
				open_sides[side] = false
			elif not taken.has(cell):
				return cell
		step += 1
	return Vector2i(-1, -1)


## Number of single-cell steps from cell to the edge in direction (0 on that edge).
func distance_to_edge(cell: Vector2i, direction: Vector2i) -> int:
	if direction == Vector2i.RIGHT:
		return map_size.x - 1 - cell.x
	if direction == Vector2i.LEFT:
		return cell.x
	if direction == Vector2i.DOWN:
		return map_size.y - 1 - cell.y
	return cell.y
