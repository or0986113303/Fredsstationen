class_name VisionResource
extends Resource
## The field-of-view data of a world, referenced by WorldResource.vision (Spec 005).
## Fields and rules: specs/005-field-of-view/data-model.md "VisionResource" and
## contracts/vision-format.md. Only WorldParser reads it.

## The player's sight range in cells; 1..40 (MapLayoutParser.MAX_WIDTH).
@export var player_sight_range: int = 8
## The sight range of every enemy kind whose sight_range is 0, and of every enemy in a world
## without combat; 1..40.
@export var enemy_sight_range: int = 6
