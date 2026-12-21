class_name Skill
extends AttackResource
## A catalog skill (specs/007-data-layer/data-model.md "Skill"): an attack with an effect, a stamina
## cost, a cooldown and an area. Built by CatalogParser from data/catalog/skills.json; read-only
## after parsing. A heal keeps the inherited attack values at their defaults.

enum Effect { DAMAGE, HEAL }

var description_key: String = ""
var effect: Effect = Effect.DAMAGE
## Stamina paid when the skill is performed, 0 or more.
var cost: int = 0
## Refused turns after a use, 0 or more (research.md R7).
var cooldown: int = 0
## Damage only: Manhattan radius around the target cell, 0 = the target alone (research.md R8).
var radius: int = 0
## Heal only: bounds of the healing roll, 1 <= heal_min <= heal_max.
var heal_min: int = 0
var heal_max: int = 0


## A damage skill with radius, cost and cooldown 0: what enemies and the melee and ranged slots
## need (spec.md FR-010, FR-013).
func is_basic() -> bool:
	return effect == Effect.DAMAGE and radius == 0 and cost == 0 and cooldown == 0
