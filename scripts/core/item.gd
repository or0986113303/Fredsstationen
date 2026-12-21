class_name Item
extends RefCounted
## A catalog item (specs/007-data-layer/data-model.md "Item"), from data/catalog/items.json.
## Read-only after parsing; items do not affect play yet (spec.md FR-016). Fields of other
## categories keep 0, empty or null.

enum Category { WEAPON, ARMOR, CONSUMABLE, MATERIAL, KEY_ITEM }

var id: StringName = &""
var name_key: String = ""
var description_key: String = ""
var category: Category = Category.MATERIAL
## Whole grams, 0 or more.
var weight: int = 0
## 1 or more; 1 for weapons, armor and key items.
var max_stack: int = 1
## Kept on respawn (Spec 009); true for key items.
var permanent: bool = false
## Weapon: the skills it grants, at least one a damage skill.
var skills: Array[Skill] = []
## Armor: bonuses, at least one above 0.
var defense: int = 0
var evasion: int = 0
## Consumable: the skill it performs.
var skill: Skill = null
