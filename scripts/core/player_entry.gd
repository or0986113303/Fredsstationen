class_name PlayerEntry
extends RefCounted
## The player of a catalog (specs/007-data-layer/data-model.md "PlayerEntry"), from
## data/catalog/player.json. Read-only after parsing.

## Id player; attacks = the melee skill, the ranged skill, then the numbered skills.
var combatant: CombatantResource = null
var max_stamina: int = 0
var stamina_regain: int = 0
var carry_limit: int = 0
## Slot name (melee, ranged, skill_1 ...) to Skill (research.md R5).
var slots: Dictionary = {}
## The skills of keys 1 to 9, in order (0 to 9 entries).
var numbered: Array[Skill] = []
