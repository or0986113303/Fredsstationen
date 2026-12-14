class_name CombatResource
extends Resource
## The combat data file (data/combat/*.tres) referenced by WorldResource.combat.
## Format: specs/003-turn-based-combat/contracts/combat-format.md. Only CombatParser reads it.

## Seeds the world's random generator (named so it does not shadow seed()).
@export var rng_seed: int = 0
## Bounds of every hit chance: 0 <= hit_chance_min <= hit_chance_max <= 100.
@export var hit_chance_min: int = 5
@export var hit_chance_max: int = 95
## Required; has the attacks melee (range 1) and ranged.
@export var player: CombatantResource
## At least one; the first is the default kind.
@export var enemy_kinds: Array[CombatantResource] = []
