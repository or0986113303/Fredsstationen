class_name InventoryRequest
extends RefCounted
## Values submitted by the engine. An empty gear item removes the selected slot.

enum Kind { PICKUP, DROP, GEAR }

var kind: Kind
var item_id: StringName
var quantity: int
var slot: StringName


func _init(action: Kind, item: StringName, count := 1, target := &"") -> void:
	kind = action
	item_id = item
	quantity = count
	slot = target
