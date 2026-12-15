class_name CombatantResource
extends Resource
## The combat values of the player or of one enemy kind.
## Fields and rules: specs/003-turn-based-combat/data-model.md "CombatantResource".

## Not empty; unique among enemy kinds.
@export var id: StringName = &""
## Translation key of the name shown in the combat line.
@export var name_key: String = ""
## Enemy kinds only: the map character of this kind (one character, not # . @, unique).
@export var glyph: String = ""
@export var max_health: int = 1
@export var defense: int = 0
## 0..100, subtracted from the attacker's accuracy.
@export var evasion: int = 0
## At least one; enemies use the first.
@export var attacks: Array[AttackResource] = []
## Enemy kinds only (Spec 005): the kind's sight range, 0 = the world's enemy_sight_range,
## otherwise 1..40; ignored in worlds without vision data.
@export var sight_range: int = 0
## Enemy kinds only (Spec 006): the id of the kind's personality, empty = the world's default;
## requires behavior data.
@export var personality: StringName = &""
## Enemy kinds only (Spec 006): high, medium or low, empty = the world's default; requires
## behavior data.
@export var initiative: StringName = &""
