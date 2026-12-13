class_name MapLayoutResource
extends Resource
## The map layout data file (data/maps/*.tres): one string per map row, one character per
## cell. Format: specs/001-grid-turn-movement/contracts/map-layout-format.md. Only
## MapLayoutParser reads it.

@export var rows: PackedStringArray = PackedStringArray()
