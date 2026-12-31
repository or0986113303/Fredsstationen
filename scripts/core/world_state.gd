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
## Spec 003 (specs/003-turn-based-combat/data-model.md "WorldState"): whether the world has combat
## data, the player's current health (0 without combat), the state of the world's random
## generator after the last roll, and the attacks of the last turn in order.
var has_combat: bool = false
var player_health: int = 0
var rng_state: int = 0
var outcomes: Array[AttackOutcome] = []
## Spec 005 (specs/005-field-of-view/data-model.md "WorldState"): whether the world has vision
## data, and the current map's visible cells (one byte per cell, 1 = visible) after the last view
## update; empty without vision.
var has_vision: bool = false
var visible: PackedByteArray = PackedByteArray()
## Spec 006 (specs/006-enemy-ai/data-model.md "WorldState"): the state of the behavior generator
## (wander cells and pauses) after its last draw.
var behavior_rng_state: int = 0
## Spec 007 (specs/007-data-layer/data-model.md "State"): the player's stamina (0 to the maximum)
## and, per numbered skill, the stored cooldown (research.md R7: cooldown + 1 on use, minus 1 at
## the end of every turn; above 0 refuses the skill). Both runtime state; 0 and empty without a
## catalog.
var stamina: int = 0
var inventory: InventoryState
var cooldowns: PackedInt32Array = PackedInt32Array()
## Stable indices by skill ID, independent of the currently visible hotkeys.
var cooldown_index: Dictionary[StringName, int] = {}


static func initial(world: World) -> WorldState:
	var state := WorldState.new()
	state.current_map = world.start_map
	if world.starting_inventory != null:
		state.inventory = world.starting_inventory.copy()
	state.player = world.maps[world.start_map].layout.player_start
	var combat := world.combat
	var behavior := world.behavior
	var next_id := 0
	for map_index in world.maps.size():
		var map_state := MapState.new()
		var starts := world.maps[map_index].layout.enemy_starts
		for index in starts.size():
			var kind: int = world.map_kinds[map_index][index]
			var health := combat.enemy_kinds[kind].max_health if combat != null else 0
			var hostile := behavior.starts_hostile(kind)
			map_state.add(
				starts[index], starts[index], kind, health, next_id, MapState.NO_CELL, hostile
			)
			next_id += 1
		if world.has_vision:
			map_state.seen.resize(world.map_size.x * world.map_size.y)
			map_state.seen.fill(0)
		state.maps.append(map_state)
	state.has_vision = world.has_vision
	var behavior_rng := RandomNumberGenerator.new()
	behavior_rng.seed = behavior.rng_seed
	state.behavior_rng_state = behavior_rng.state
	if combat != null:
		state.has_combat = true
		state.player_health = combat.player.max_health
		state.stamina = combat.max_stamina
		state.cooldowns.resize(combat.numbered.size())
		state.cooldowns.fill(0)
		for index in combat.numbered.size():
			state.cooldown_index[combat.numbered[index].id] = index
		var rng := RandomNumberGenerator.new()
		rng.seed = combat.rng_seed
		state.rng_state = rng.state
	return state


## True when the world has combat and the player's health reached zero or less.
func is_defeated() -> bool:
	return has_combat and player_health <= 0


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
	copy.has_combat = has_combat
	copy.player_health = player_health
	copy.rng_state = rng_state
	copy.outcomes = outcomes.duplicate()
	copy.has_vision = has_vision
	copy.visible = visible.duplicate()
	copy.behavior_rng_state = behavior_rng_state
	copy.stamina = stamina
	if inventory != null:
		copy.inventory = inventory.copy()
	copy.cooldowns = cooldowns.duplicate()
	copy.cooldown_index = cooldown_index.duplicate()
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
		and has_combat == other.has_combat
		and player_health == other.player_health
		and rng_state == other.rng_state
		and outcomes.size() == other.outcomes.size()
		and has_vision == other.has_vision
		and visible == other.visible
		and behavior_rng_state == other.behavior_rng_state
		and stamina == other.stamina
		and (
			inventory == other.inventory
			or (inventory != null and inventory.equals(other.inventory))
		)
		and cooldowns == other.cooldowns
		and cooldown_index == other.cooldown_index
	)
	for index in maps.size() if same else 0:
		same = same and maps[index].equals(other.maps[index])
	for index in transit.size() if same else 0:
		same = same and transit[index].equals(other.transit[index])
	for index in outcomes.size() if same else 0:
		same = same and outcomes[index].equals(other.outcomes[index])
	return same
