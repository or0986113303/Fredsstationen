class_name MapLayoutParseResult
extends RefCounted
## The result of MapLayoutParser.parse(): a layout, or the list of every problem found.

## Set only when errors is empty.
var layout: MapLayout = null
## English messages, one per problem, naming the row and column where there is one.
var errors: PackedStringArray = PackedStringArray()
