class_name AttackResource
extends Resource
## One way to attack (melee, ranged; later skills): range, hit and damage values.
## Fields and rules: specs/003-turn-based-combat/data-model.md "AttackResource". Only CombatParser
## validates it.

## Not empty, unique within its combatant; the player needs melee and ranged.
@export var id: StringName = &""
## Translation key of the attack; may be empty for now.
@export var name_key: String = ""
## Largest Manhattan distance to the target, >= 1 (named so it does not shadow range()).
@export var max_range: int = 1
## 0..100; the hit chance is accuracy minus the target's evasion, within the combat's bounds.
@export var accuracy: int = 75
## Damage roll bounds before the target's defense: 0 <= damage_min <= damage_max.
@export var damage_min: int = 1
@export var damage_max: int = 1
