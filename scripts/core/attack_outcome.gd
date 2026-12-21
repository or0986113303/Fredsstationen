class_name AttackOutcome
extends RefCounted
## One attack of a turn: who attacked whom, hit or miss, damage, defeat, or that the target could
## not be reached. What the HUD's combat line describes
## (specs/003-turn-based-combat/data-model.md "AttackOutcome"). Not changed after creation.

## REACHED for every rolled attack; TOO_FAR or BLOCKED for a player attack on an enemy it cannot
## reach (no roll, hit false, damage 0; research.md R14).
enum Reach { REACHED, TOO_FAR, BLOCKED }

const PLAYER := -1

## PLAYER, otherwise the enemy kind index.
var attacker: int
## PLAYER, otherwise the enemy kind index.
var target: int
var attack_id: StringName
var hit: bool
## 0 on a miss.
var damage: int
## The target's health reached zero or less.
var defeated: bool
var reach: Reach
## Spec 007 (specs/007-data-layer/data-model.md "State"): the health a heal actually restored (0
## otherwise), and whether the player saw the target's cell when the skill was used (an area skill
## can strike enemies the player does not see; the combat line leaves those out).
var healed: int = 0
var seen: bool = true


func _init(
	attacker_kind: int = PLAYER,
	target_kind: int = PLAYER,
	id: StringName = &"",
	is_hit: bool = false,
	dealt: int = 0,
	is_defeated: bool = false,
	how_reached: Reach = Reach.REACHED
) -> void:
	attacker = attacker_kind
	target = target_kind
	attack_id = id
	hit = is_hit
	damage = dealt
	defeated = is_defeated
	reach = how_reached


func equals(other: AttackOutcome) -> bool:
	return (
		other != null
		and attacker == other.attacker
		and target == other.target
		and attack_id == other.attack_id
		and hit == other.hit
		and damage == other.damage
		and defeated == other.defeated
		and reach == other.reach
		and healed == other.healed
		and seen == other.seen
	)
