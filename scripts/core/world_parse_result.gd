class_name WorldParseResult
extends RefCounted
## The result of WorldParser.parse(): a world, or the list of every problem found.

## Set only when errors is empty.
var world: World = null
## English messages, one per problem (specs/002-linked-maps/contracts/world-format.md).
var errors: PackedStringArray = PackedStringArray()
## Problems that do not refuse the world (unreachable maps).
var warnings: PackedStringArray = PackedStringArray()
