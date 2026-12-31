class_name SkillTurn
extends RefCounted
## The limits and effects of the player's skills, used by WorldEngine as WorldEngine.skills
## (specs/007-data-layer/contracts/skill-engine.md "SkillTurn"; research.md R7, R8): whether a slot
## can be used, paying, healing, the enemies an area strikes, and the regain and countdown at the
## end of every turn. Reads the engine's current state through a callable, so a restart or a
## replaced state needs no update here.

## Why a use is refused, in the order they are checked (spec.md Edge Cases). check() never gives
## NO_TARGET; Targeting does.
enum Refusal { NONE, COOLDOWN, STAMINA, FULL_HEALTH, NO_TARGET }

var _world: World
var _state_of: Callable


## state_of returns the engine's current WorldState.
func _init(the_world: World, state_of: Callable) -> void:
	_world = the_world
	_state_of = state_of


func numbered() -> Array[Skill]:
	var bag := _state().inventory
	if bag != null:
		return bag.numbered(bag.weapon_id)
	return _world.combat.numbered if _world.combat != null else []


func attack_in(slot: StringName) -> AttackResource:
	var combat := _world.combat
	if combat == null:
		return null
	if _state().inventory != null and slot.begins_with("skill_"):
		var list := numbered()
		for index in list.size():
			if slot == StringName("skill_%d" % (index + 1)):
				return list[index]
		return null
	return combat.attack_in(slot)


## {known, needs_target, refusal} for slot (melee, ranged, skill_1 to skill_9, or an inline attack
## id). Not known without combat, while defeated or for an empty slot. An inline attack (not a
## Skill) is known, needs a target and is never refused.
func check(slot: StringName) -> Dictionary:
	var answer := {"known": false, "needs_target": false, "refusal": Refusal.NONE}
	var state := _state()
	var combat := _world.combat
	if combat == null or state.is_defeated():
		return answer
	var used := attack_in(slot)
	if used == null:
		return answer
	answer.known = true
	var skill := used as Skill
	if skill == null:
		answer.needs_target = true
		return answer
	answer.needs_target = skill.effect == Skill.Effect.DAMAGE
	if remaining(slot) > 0:
		answer.refusal = Refusal.COOLDOWN
	elif skill.cost > state.stamina:
		answer.refusal = Refusal.STAMINA
	elif skill.effect == Skill.Effect.HEAL and state.player_health >= combat.player.max_health:
		answer.refusal = Refusal.FULL_HEALTH
	return answer


## check() for key number (1 to 9), looked up only in the numbered skills: not known when there is
## no such entry, whatever the ids of inline attacks are.
func check_numbered(number: int) -> Dictionary:
	var combat := _world.combat
	if combat == null or number < 1 or number > numbered().size():
		return {"known": false, "needs_target": false, "refusal": Refusal.NONE}
	return check(StringName("skill_%d" % number))


## The turns slot is still refused for its cooldown; 0 when ready or without a cooldown.
func remaining(slot: StringName) -> int:
	var index := _numbered_index(slot)
	return _state().cooldowns[index] if index >= 0 else 0


## The ids of the current map's enemies an area skill aimed at target strikes: Manhattan distance
## at most the radius from target and a clear line from target (Combat.line_clear), visible or not;
## the enemy on target first, then by row, then by column (research.md R8).
func area_targets(skill: Skill, target: Vector2i) -> Array[int]:
	var state := _state()
	var map_state := state.maps[state.current_map]
	var layout := _world.maps[state.current_map].layout
	var order: Array[int] = []
	for index in map_state.enemies.size():
		var cell := map_state.enemies[index]
		var distance := absi(cell.x - target.x) + absi(cell.y - target.y)
		if distance <= skill.radius and Combat.line_clear(layout, target, cell):
			order.append(index)
	var cells := map_state.enemies
	order.sort_custom(
		func(i: int, j: int) -> bool:
			var a := cells[i]
			var b := cells[j]
			if (a == target) != (b == target):
				return a == target
			return a.y < b.y or (a.y == b.y and a.x < b.x)
	)
	var ids: Array[int] = []
	for index in order:
		ids.append(map_state.ids[index])
	return ids


## Pays a performed skill: its cost, and its cooldown stored as cooldown + 1 (research.md R7).
## Inline attacks cost nothing.
func pay(used: AttackResource) -> void:
	var skill := used as Skill
	if skill == null:
		return
	var state := _state()
	state.stamina -= skill.cost
	if skill.cooldown > 0:
		if not state.cooldown_index.has(skill.id):
			state.cooldown_index[skill.id] = state.cooldowns.size()
			state.cooldowns.append(0)
		state.cooldowns[state.cooldown_index[skill.id]] = skill.cooldown + 1


## One heal roll with rng; health rises up to the maximum, and one outcome (the player on the
## player, hit, healed = the health actually gained) is added.
func heal(skill: Skill, rng: RandomNumberGenerator) -> void:
	var state := _state()
	var roll := rng.randi_range(skill.heal_min, skill.heal_max)
	var gained := mini(roll, _world.combat.player.max_health - state.player_health)
	state.player_health += gained
	var outcome := AttackOutcome.new(AttackOutcome.PLAYER, AttackOutcome.PLAYER, skill.id, true)
	outcome.healed = gained
	state.outcomes.append(outcome)


## The end of every turn: stamina regained up to the maximum, every cooldown above 0 one less.
func end_turn() -> void:
	var combat := _world.combat
	if combat == null:
		return
	var state := _state()
	state.stamina = mini(combat.max_stamina, state.stamina + combat.stamina_regain)
	for index in state.cooldowns.size():
		if state.cooldowns[index] > 0:
			state.cooldowns[index] -= 1


func _state() -> WorldState:
	return _state_of.call()


func _numbered_index(slot: StringName) -> int:
	var combat := _world.combat
	if combat == null:
		return -1
	var skill := attack_in(slot) as Skill
	if skill == null:
		return -1
	return _state().cooldown_index.get(skill.id, -1)
