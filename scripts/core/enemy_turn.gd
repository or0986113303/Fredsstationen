class_name EnemyTurn
extends RefCounted
## One enemy action and the departure check, used by WorldEngine
## (specs/006-enemy-ai/data-model.md "EnemyTurn", contracts/behavior-engine.md). Holds the world,
## the state of the running turn and the two random generators loaded for it.

var _world: World
var _state: WorldState
## The combat generator (attacks) and the behavior generator (wander cells and pauses).
var _rng: RandomNumberGenerator
var _behavior_rng: RandomNumberGenerator
## The distance field from the player on the current map, computed on the first enemy that needs
## it in a turn (research.md R4); empty until then.
var _player_field := PackedInt32Array()


func _init(the_world: World) -> void:
	_world = the_world


## Starts a turn on state with the loaded generators; called once an action is accepted, before
## anything changes.
func begin(
	state: WorldState, rng: RandomNumberGenerator, behavior_rng: RandomNumberGenerator
) -> void:
	_state = state
	_rng = rng
	_behavior_rng = behavior_rng
	_player_field = PackedInt32Array()


## One action of enemy index of map_index; true when it attacked and defeated the player
## (specs/006-enemy-ai/data-model.md "EnemyTurn"). A flee-minded enemy forgets its last known
## cell first. On the current map a hostile enemy that sees the player (always, without vision)
## flees when flee-minded (mode FLEEING) or chases: with combat it attacks when next to the
## player, otherwise it takes a shortest-way step toward them (mode CHASING). Peaceful enemies and
## enemies that do not see the player follow _wander; on other maps without vision the enemy
## steps home.
func act(map_index: int, index: int) -> bool:
	if _flee_minded(map_index, index):
		_state.maps[map_index].last_known[index] = MapState.NO_CELL
	if map_index != _state.current_map:
		if _world.has_vision:
			_wander(map_index, index)
		else:
			_step_home(map_index, index)
		return false
	var map_state := _state.maps[map_index]
	var enemies := map_state.enemies
	if not map_state.hostile[index]:
		_wander(map_index, index)
		return false
	if _world.has_vision:
		if not _sees_player(map_index, index):
			_wander(map_index, index)
			return false
	map_state.wander_cells[index] = MapState.NO_CELL
	map_state.pauses[index] = 0
	if _flee_minded(map_index, index):
		return _flee(map_index, index)
	if _world.has_vision:
		map_state.last_known[index] = _state.player
	map_state.modes[index] = EnemyBehavior.Mode.CHASING
	if _world.combat != null and Combat.in_range(enemies[index], _state.player, 1):
		_strike_player(map_state.kinds[index])
		return _state.is_defeated()
	var blocked: Array[Vector2i] = enemies.duplicate()
	blocked.append(_state.player)
	var layout := _world.maps[map_index].layout
	enemies[index] = PathStep.step_with(layout, enemies[index], _state.player, _field(), blocked)
	return false


## With vision, before the player leaves the departure cell: every hostile enemy of map_index that
## is not flee-minded and sees the player there remembers that cell (specs/005-field-of-view/
## research.md R7); flee-minded enemies forget theirs; peaceful enemies are skipped.
func perceive_departure(map_index: int) -> void:
	if not _world.has_vision:
		return
	var map_state := _state.maps[map_index]
	for index in map_state.enemies.size():
		if _flee_minded(map_index, index):
			map_state.last_known[index] = MapState.NO_CELL
		elif map_state.hostile[index] and _sees_player(map_index, index):
			map_state.last_known[index] = _state.player


## Whether enemy index of map_index may pursue the player across an edge: always without vision,
## with vision only a hostile enemy that is not flee-minded and has a last known cell.
func may_pursue(map_index: int, index: int) -> bool:
	if not _world.has_vision:
		return true
	var map_state := _state.maps[map_index]
	if not map_state.hostile[index] or _flee_minded(map_index, index):
		return false
	return map_state.last_known[index] != MapState.NO_CELL


## After a rolled player attack on surviving enemy index of map_index (research.md R8): it becomes
## hostile, drops its wander cell and pause and, with vision, remembers the player's cell unless it
## is now flee-minded (research.md R9). Its mode changes on its next action.
func provoke(map_index: int, index: int) -> void:
	var map_state := _state.maps[map_index]
	map_state.hostile[index] = true
	map_state.wander_cells[index] = MapState.NO_CELL
	map_state.pauses[index] = 0
	var remember := _world.has_vision and not _flee_minded(map_index, index)
	map_state.last_known[index] = _state.player if remember else MapState.NO_CELL


## Whether enemy index of map_index is hostile and flee-minded now (research.md R9).
func _flee_minded(map_index: int, index: int) -> bool:
	var map_state := _state.maps[map_index]
	if not map_state.hostile[index]:
		return false
	var kind := map_state.kinds[index]
	var max_health := 0
	if _world.combat != null:
		max_health = _world.combat.enemy_kinds[kind].max_health
	return _world.behavior.flee_minded(kind, map_state.health[index], max_health)


## Mode FLEEING (research.md R5): the flee step on the player field; cornered, an enemy next to
## the player attacks (with combat), otherwise it stays. True when the attack defeated the player.
func _flee(map_index: int, index: int) -> bool:
	var map_state := _state.maps[map_index]
	var enemies := map_state.enemies
	var cell := enemies[index]
	map_state.modes[index] = EnemyBehavior.Mode.FLEEING
	var blocked: Array[Vector2i] = enemies.duplicate()
	blocked.append(_state.player)
	var layout := _world.maps[map_index].layout
	var next := PathStep.flee_step(layout, cell, _field(), blocked)
	if next != cell:
		enemies[index] = next
		return false
	if _world.combat != null and Combat.in_range(cell, _state.player, 1):
		_strike_player(map_state.kinds[index])
		return _state.is_defeated()
	return false


## The first attack of enemy kind kind on the player.
func _strike_player(kind: int) -> void:
	var used := _world.combat.enemy_kinds[kind].attacks[0]
	var target := _world.combat.player
	if _state.inventory != null:
		target = _state.inventory.effective_player()
	var roll := _world.combat.resolve(used, target, _rng)
	_state.player_health -= roll.damage
	_state.outcomes.append(
		AttackOutcome.new(
			kind, AttackOutcome.PLAYER, used.id, roll.hit, roll.damage, _state.player_health <= 0
		)
	)


## Whether enemy index of map_index sees the player now (the current map only).
func _sees_player(map_index: int, index: int) -> bool:
	if map_index != _state.current_map:
		return false
	var map_state := _state.maps[map_index]
	var sight := _world.sight_of_kind(map_state.kinds[index])
	var layout := _world.maps[map_index].layout
	return Vision.sees(layout, map_state.enemies[index], _state.player, sight)


## With vision, enemy index of map_index that does not see the player: one step toward its last
## known cell, which is cleared when the step lands on it or is refused; without one, one step
## toward home (none at home). Never steered by the player's cell (research.md R6).
func _wander(map_index: int, index: int) -> void:
	var layout := _world.maps[map_index].layout
	var map_state := _state.maps[map_index]
	var enemies := map_state.enemies
	var cell := enemies[index]
	var blocked: Array[Vector2i] = enemies.duplicate()
	if map_index == _state.current_map:
		blocked.append(_state.player)
	var known := map_state.last_known[index]
	if known != MapState.NO_CELL and known != cell:
		map_state.modes[index] = EnemyBehavior.Mode.SEARCHING
		var next := PathStep.step_toward(layout, cell, known, blocked)
		enemies[index] = next
		if next == known or next == cell:
			map_state.last_known[index] = MapState.NO_CELL
		return
	map_state.last_known[index] = MapState.NO_CELL
	_idle(map_index, index, blocked)


## Mode WANDERING (research.md R6): an enemy that wanders (initiative not low, radius above 0)
## counts a pause down, or picks a wander cell near home with the behavior generator when it has
## none (no candidate: it stays) and steps toward it on the same action; landing draws a pause, a
## refused step or a taken wander cell drops it. Any other enemy walks home.
func _idle(map_index: int, index: int, blocked: Array[Vector2i]) -> void:
	var layout := _world.maps[map_index].layout
	var map_state := _state.maps[map_index]
	var enemies := map_state.enemies
	var cell := enemies[index]
	var home := map_state.homes[index]
	map_state.modes[index] = EnemyBehavior.Mode.WANDERING
	var behavior := _world.behavior
	if not behavior.wanders(map_state.kinds[index]):
		if cell != home:
			enemies[index] = PathStep.step_toward(layout, cell, home, blocked)
		return
	if map_state.pauses[index] > 0:
		map_state.pauses[index] -= 1
		return
	var target := map_state.wander_cells[index]
	if target == MapState.NO_CELL:
		var candidates := PathStep.cells_within(layout, home, behavior.wander_radius)
		candidates.erase(cell)
		if candidates.is_empty():
			return
		target = candidates[_behavior_rng.randi_range(0, candidates.size() - 1)]
	map_state.wander_cells[index] = MapState.NO_CELL
	if blocked.has(target):
		return
	var next := PathStep.step_toward(layout, cell, target, blocked)
	if next == cell:
		return
	enemies[index] = next
	if next == target:
		map_state.pauses[index] = _behavior_rng.randi_range(behavior.pause_min, behavior.pause_max)
	else:
		map_state.wander_cells[index] = target


## Without vision, enemy index of a map the player is not on steps once toward its home, unless
## it is there.
func _step_home(map_index: int, index: int) -> void:
	var map_state := _state.maps[map_index]
	var enemies := map_state.enemies
	map_state.modes[index] = EnemyBehavior.Mode.WANDERING
	var home := map_state.homes[index]
	if enemies[index] != home:
		var blocked: Array[Vector2i] = enemies.duplicate()
		var layout := _world.maps[map_index].layout
		enemies[index] = PathStep.step_toward(layout, enemies[index], home, blocked)


## The distance field from the player on the current map, computed once per turn (research.md R4).
func _field() -> PackedInt32Array:
	if _player_field.is_empty():
		var layout := _world.maps[_state.current_map].layout
		_player_field = PathStep.distances(layout, _state.player)
	return _player_field
