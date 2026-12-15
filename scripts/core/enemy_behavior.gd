class_name EnemyBehavior
extends RefCounted
## The parsed enemy behavior rules of a world: initiative and personality per enemy kind, the
## wander values and the seed. Read-only after BehaviorParser built it; always present on World.
## Rules: specs/006-enemy-ai/data-model.md "EnemyBehavior", research.md R8, R9, R11.

enum Initiative { HIGH, MEDIUM, LOW }
enum Flee { NEVER, WOUNDED, ON_SIGHT }
## The behavior state of an enemy's most recent action (FR-011).
enum Mode { WANDERING, CHASING, SEARCHING, FLEEING }

## Per enemy kind index (one entry without combat data).
var initiative: Array[int] = []
var flee: Array[int] = []
## Percent of maximum health for the WOUNDED rule, 0 for the other rules.
var threshold: Array[int] = []
var wander_radius: int = 0
var pause_min: int = 0
var pause_max: int = 0
var rng_seed: int = 0


## Every kind high initiative and never fleeing; no wandering; seed 0 (research.md R11).
static func builtin(kind_count: int) -> EnemyBehavior:
	var behavior := EnemyBehavior.new()
	for kind in maxi(kind_count, 1):
		behavior.initiative.append(Initiative.HIGH)
		behavior.flee.append(Flee.NEVER)
		behavior.threshold.append(0)
	return behavior


## True when enemies of kind are hostile from the start (high initiative).
func starts_hostile(kind: int) -> bool:
	return _initiative(kind) == Initiative.HIGH


## True when enemies of kind wander near home instead of standing there.
func wanders(kind: int) -> bool:
	return wander_radius > 0 and _initiative(kind) != Initiative.LOW


## True when a hostile enemy of kind with health of max_health flees from the player it sees:
## always for ON_SIGHT, for WOUNDED when health * 100 <= max_health * threshold (never with
## max_health 0, a world without combat).
func flee_minded(kind: int, health: int, max_health: int) -> bool:
	if kind < 0 or kind >= flee.size():
		return false
	match flee[kind]:
		Flee.ON_SIGHT:
			return true
		Flee.WOUNDED:
			return max_health > 0 and health * 100 <= max_health * threshold[kind]
	return false


func _initiative(kind: int) -> int:
	if kind < 0 or kind >= initiative.size():
		return Initiative.HIGH
	return initiative[kind]
