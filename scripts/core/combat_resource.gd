class_name CombatResource
extends Resource
## The combat data file (data/combat/*.tres) referenced by WorldResource.combat.
## Format: specs/003-turn-based-combat/contracts/combat-format.md and
## specs/007-data-layer/contracts/catalog-format.md. Read by CombatSource and CombatParser.

## Seeds the world's random generator (named so it does not shadow seed()).
@export var rng_seed: int = 0
## Bounds of every hit chance: 0 <= hit_chance_min <= hit_chance_max <= 100.
@export var hit_chance_min: int = 5
@export var hit_chance_max: int = 95
## Inline data: required; has the attacks melee (range 1) and ranged. Left empty with a catalog.
@export var player: CombatantResource
## Inline data: at least one; the first is the default kind. Left empty with a catalog.
@export var enemy_kinds: Array[CombatantResource] = []
## Spec 007 (specs/007-data-layer/data-model.md "CombatResource"): the catalog folder, for example
## res://data/catalog; empty for inline data. With a catalog the player and the enemy kinds come
## from it (CombatSource).
@export var catalog_dir: String = ""
## Spec 007: the ids of the catalog monsters the world uses; list order is kind order, the first is
## the default kind.
@export var monsters: Array[StringName] = []
