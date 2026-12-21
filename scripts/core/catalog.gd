class_name Catalog
extends RefCounted
## The ordered items, skills and monsters of a catalog folder and its player
## (specs/007-data-layer/data-model.md "Catalog"). Read-only after CatalogParser built it.

## In file order (spec.md FR-003).
var skills: Array[Skill] = []
var monsters: Array[Monster] = []
var items: Array[Item] = []
var player: PlayerEntry = null


## The skill with id, or null (also when only an item or monster has that id).
func skill(id: StringName) -> Skill:
	for entry in skills:
		if entry.id == id:
			return entry
	return null


## The monster with id, or null.
func monster(id: StringName) -> Monster:
	for entry in monsters:
		if entry.id == id:
			return entry
	return null


## The item with id, or null.
func item(id: StringName) -> Item:
	for entry in items:
		if entry.id == id:
			return entry
	return null
