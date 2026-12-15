class_name BehaviorResource
extends Resource
## The enemy behavior data of a world, referenced by WorldResource.behavior (Spec 006).
## Fields and rules: specs/006-enemy-ai/data-model.md "BehaviorResource" and
## contracts/behavior-format.md. Only BehaviorParser reads it.

## Seed of the behavior generator (wander picks and pauses); any value.
@export var rng_seed: int = 0
## Largest walking distance from home of a wander cell; 0..40.
@export var wander_radius: int = 0
## Pause bounds in actions after reaching a wander cell; 0..20, pause_min <= pause_max.
@export var pause_min: int = 0
@export var pause_max: int = 0
## The personality of enemy kinds that name none (and of every enemy without combat data).
@export var default_personality: StringName = &""
## high, medium or low: the initiative of enemy kinds that name none.
@export var default_initiative: StringName = &""
@export var personalities: Array[PersonalityResource] = []
