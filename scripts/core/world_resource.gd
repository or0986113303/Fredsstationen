class_name WorldResource
extends Resource
## The world data file (data/world/*.tres): the maps of a world and how far enemies pursue.
## Format: specs/002-linked-maps/contracts/world-format.md. Only WorldParser reads it.

## Largest distance (cells to the crossed edge) at which an enemy still pursues; >= 0.
@export var pursuit_distance: int = 6
@export var maps: Array[WorldMapResource] = []
## Optional combat data (Spec 003); null keeps the Spec 002 rules (no combat).
@export var combat: CombatResource
## Optional field-of-view data (Spec 005); null keeps the Spec 003 rules (the whole map is
## visible, enemies always chase).
@export var vision: VisionResource
## Optional enemy behavior data (Spec 006); requires vision. null keeps every enemy high
## initiative, never fleeing and not wandering.
@export var behavior: BehaviorResource

## Catalog worlds only. Each row has item, count and an optional weapon or armor slot.
@export var starting_loadout: Array = []
