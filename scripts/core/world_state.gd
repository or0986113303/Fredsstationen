class_name WorldState
extends RefCounted
## Everything that changes while playing a world (specs/002-linked-maps/data-model.md
## "WorldState"): the player's map and cell, every map's enemies, the pursuers in transit and the
## turn count.

## Index of the map the player is on.
var current_map: int = 0
## Player cell on the current map.
var player: Vector2i
## Spent turns, one counter for the whole world.
var turn: int = 0
## One per world map, same index.
var maps: Array[MapState] = []
## Pursuers in transit, kept sorted by (due_turn, order).
var transit: Array[Pursuer] = []
## Creation number of the next pursuer.
var next_order: int = 0


static func initial(world: World) -> WorldState:
	var state := WorldState.new()
	state.current_map = world.start_map
	state.player = world.maps[world.start_map].layout.player_start
	for map in world.maps:
		var map_state := MapState.new()
		for start in map.layout.enemy_starts:
			map_state.add(start, start)
		state.maps.append(map_state)
	return state


## A new GameState with the player, the current map's enemies and the turn, for drawing.
func current_view() -> GameState:
	var view := GameState.new()
	view.player = player
	view.enemies = maps[current_map].enemies.duplicate()
	view.turn = turn
	return view


## Enemies on every map plus the pursuers in transit; constant during play.
func enemy_count() -> int:
	var count := transit.size()
	for map in maps:
		count += map.enemies.size()
	return count


func duplicate_state() -> WorldState:
	var copy := WorldState.new()
	copy.current_map = current_map
	copy.player = player
	copy.turn = turn
	copy.next_order = next_order
	for map in maps:
		copy.maps.append(map.duplicate_state())
	for pursuer in transit:
		copy.transit.append(pursuer.duplicate_pursuer())
	return copy


func equals(other: WorldState) -> bool:
	if other == null:
		return false
	var same := (
		current_map == other.current_map
		and player == other.player
		and turn == other.turn
		and next_order == other.next_order
		and maps.size() == other.maps.size()
		and transit.size() == other.transit.size()
	)
	for index in maps.size() if same else 0:
		same = same and maps[index].equals(other.maps[index])
	for index in transit.size() if same else 0:
		same = same and transit[index].equals(other.transit[index])
	return same
