class_name PersonalityResource
extends Resource
## One personality of a world's behavior data: what a hostile enemy does when it sees the player.
## Fields and rules: specs/006-enemy-ai/data-model.md "PersonalityResource" and
## contracts/behavior-format.md. Only BehaviorParser reads it.

## Non-empty, unique in the world.
@export var id: StringName = &""
## never, wounded or on_sight.
@export var flee: StringName = &"never"
## Percent of maximum health, 1..99, used when flee is wounded.
@export var wounded_threshold: int = 0
