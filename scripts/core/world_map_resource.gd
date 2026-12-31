class_name WorldMapResource
extends Resource
## One map of a WorldResource: its id, the translation key of its name, its cell on the world
## grid and its rows. Format: specs/002-linked-maps/contracts/world-format.md.

## Unique in the world; used in messages and tests, never shown to the player.
@export var id: StringName
## Translation key of the name shown on the HUD.
@export var name_key: String
## Place on the world grid; the neighbors are the maps on the adjacent grid cells.
@export var grid_cell: Vector2i
@export var layout: MapLayoutResource
@export var pickups: Array = []
