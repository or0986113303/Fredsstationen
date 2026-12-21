class_name Monster
extends CombatantResource
## A catalog monster (specs/007-data-layer/data-model.md "Monster"): an enemy kind whose attacks
## are the skills it names, in order. Built by CatalogParser from data/catalog/monsters.json;
## read-only after parsing.

var description_key: String = ""
