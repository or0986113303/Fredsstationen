class_name CombatParseResult
extends RefCounted
## The result of CombatParser.parse(): the combat, or the list of every problem found.

## Set only when errors is empty.
var combat: Combat = null
## English messages, one per problem (specs/003-turn-based-combat/contracts/combat-format.md).
var errors: PackedStringArray = PackedStringArray()
