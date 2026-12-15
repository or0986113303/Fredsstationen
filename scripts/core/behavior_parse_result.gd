class_name BehaviorParseResult
extends RefCounted
## The outcome of BehaviorParser.parse: the behavior, or null and every problem as an English
## message (without the "behavior: " prefix WorldParser adds).

var behavior: EnemyBehavior = null
var errors: PackedStringArray = PackedStringArray()
