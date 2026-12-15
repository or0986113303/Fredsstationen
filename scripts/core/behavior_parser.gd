class_name BehaviorParser
extends RefCounted
## Turns a world's behavior data and its enemy kinds into an EnemyBehavior and reports every
## problem, in the order of specs/006-enemy-ai/contracts/behavior-format.md (B1-B14).

const INITIATIVES := {&"high": 0, &"medium": 1, &"low": 2}
const FLEES := {&"never": 0, &"wounded": 1, &"on_sight": 2}
const MAX_RADIUS := 40
const MAX_PAUSE := 20


## behavior may be null (the built-in behavior); combat may be null (one kind using the defaults).
static func parse(
	behavior: BehaviorResource, combat: CombatResource, has_vision: bool
) -> BehaviorParseResult:
	var result := BehaviorParseResult.new()
	var kinds := _kinds(combat)
	if behavior == null:
		_check_kinds_without_behavior(kinds, result.errors)
		if result.errors.is_empty():
			result.behavior = EnemyBehavior.builtin(kinds.size())
		return result
	var errors := result.errors
	if not has_vision:
		errors.append("the world has behavior data but no vision data")
	_check_values(behavior, errors)
	var rules := _check_personalities(behavior, errors)
	if not rules.has(behavior.default_personality):
		errors.append(
			"default personality '%s' is not a personality id" % behavior.default_personality
		)
	if not INITIATIVES.has(behavior.default_initiative):
		errors.append(
			"default initiative '%s' is not high, medium or low" % behavior.default_initiative
		)
	for index in kinds.size():
		_check_kind(kinds[index], index, rules, errors)
	if errors.is_empty():
		result.behavior = _build(behavior, kinds, rules)
	return result


## Messages B2-B5.
static func _check_values(behavior: BehaviorResource, errors: PackedStringArray) -> void:
	if behavior.wander_radius < 0 or behavior.wander_radius > MAX_RADIUS:
		errors.append("wander radius %d is outside 0..%d" % [behavior.wander_radius, MAX_RADIUS])
	if behavior.pause_min < 0 or behavior.pause_min > MAX_PAUSE:
		errors.append("pause minimum %d is outside 0..%d" % [behavior.pause_min, MAX_PAUSE])
	if behavior.pause_max < 0 or behavior.pause_max > MAX_PAUSE:
		errors.append("pause maximum %d is outside 0..%d" % [behavior.pause_max, MAX_PAUSE])
	if behavior.pause_min > behavior.pause_max:
		errors.append(
			"pause minimum %d is above the maximum %d" % [behavior.pause_min, behavior.pause_max]
		)


## Messages B6-B9; returns the valid personalities by id as [flee rule, threshold].
static func _check_personalities(
	behavior: BehaviorResource, errors: PackedStringArray
) -> Dictionary:
	var rules := {}
	var first_index := {}
	for index in behavior.personalities.size():
		var personality := behavior.personalities[index]
		if personality == null or personality.id == &"":
			errors.append("personality %d has no id" % index)
			continue
		var id := personality.id
		if first_index.has(id):
			errors.append(
				(
					"personality id '%s' is used by personalities %d and %d"
					% [id, first_index[id], index]
				)
			)
			continue
		first_index[id] = index
		if not FLEES.has(personality.flee):
			errors.append(
				(
					"personality '%s': flee rule '%s' is not never, wounded or on_sight"
					% [id, personality.flee]
				)
			)
			continue
		var rule: int = FLEES[personality.flee]
		var threshold := 0
		if rule == EnemyBehavior.Flee.WOUNDED:
			threshold = personality.wounded_threshold
			if threshold < 1 or threshold > 99:
				errors.append(
					"personality '%s': wounded threshold %d is outside 1..99" % [id, threshold]
				)
		rules[id] = [rule, threshold]
	return rules


## Messages B12 and B13 for the enemy kind at index.
static func _check_kind(
	kind: CombatantResource, index: int, rules: Dictionary, errors: PackedStringArray
) -> void:
	if kind == null:
		return
	var who := _kind_name(kind, index)
	if kind.personality != &"" and not rules.has(kind.personality):
		errors.append("%s: personality '%s' is not a personality id" % [who, kind.personality])
	if kind.initiative != &"" and not INITIATIVES.has(kind.initiative):
		errors.append("%s: initiative '%s' is not high, medium or low" % [who, kind.initiative])


## Message B14.
static func _check_kinds_without_behavior(kinds: Array, errors: PackedStringArray) -> void:
	for index in kinds.size():
		var kind: CombatantResource = kinds[index]
		if kind != null and (kind.personality != &"" or kind.initiative != &""):
			errors.append(
				(
					"%s: names a personality or an initiative, but the world has no behavior data"
					% _kind_name(kind, index)
				)
			)


static func _build(behavior: BehaviorResource, kinds: Array, rules: Dictionary) -> EnemyBehavior:
	var result := EnemyBehavior.new()
	result.wander_radius = behavior.wander_radius
	result.pause_min = behavior.pause_min
	result.pause_max = behavior.pause_max
	result.rng_seed = behavior.rng_seed
	for kind: CombatantResource in kinds:
		var personality := behavior.default_personality
		var initiative := behavior.default_initiative
		if kind != null and kind.personality != &"":
			personality = kind.personality
		if kind != null and kind.initiative != &"":
			initiative = kind.initiative
		result.initiative.append(INITIATIVES[initiative])
		result.flee.append(rules[personality][0])
		result.threshold.append(rules[personality][1])
	return result


## The enemy kinds of combat, or one null entry (a kind with the defaults) without combat.
static func _kinds(combat: CombatResource) -> Array:
	if combat == null or combat.enemy_kinds.is_empty():
		return [null]
	return Array(combat.enemy_kinds)


static func _kind_name(kind: CombatantResource, index: int) -> String:
	if kind.id == &"":
		return "enemy kind %d" % index
	return "enemy kind '%s'" % kind.id
