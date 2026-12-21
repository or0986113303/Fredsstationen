# Data Model: Data Layer

Field limits are in [contracts/catalog-format.md](contracts/catalog-format.md), behavior in
[contracts/skill-engine.md](contracts/skill-engine.md). Numbers are whole.

## Catalog data (read-only after parsing)

### Catalog

`skills: Array[Skill]`, `monsters: Array[Monster]`, `items: Array[Item]` in file order; `player: PlayerEntry`.
Lookups by id: `skill(id)`, `monster(id)`, `item(id)`, null when unknown.

### Skill (extends AttackResource)

Inherited: `id`, `name_key`, `max_range`, `accuracy`, `damage_min`, `damage_max`. New: `description_key`,
`effect` (`DAMAGE`, `HEAL`), `cost`, `cooldown`, `radius`, `heal_min`, `heal_max`.
`is_basic()`: damage, radius 0, cost 0, cooldown 0.

### Monster (extends CombatantResource)

Inherited: every enemy kind value, with `attacks` filled with the named skills. New: `description_key`.

### Item

`id`, `name_key`, `description_key`, `category` (`WEAPON`, `ARMOR`, `CONSUMABLE`, `MATERIAL`, `KEY_ITEM`), `weight`,
`max_stack`, `permanent`; `skills: Array[Skill]` (granted by a weapon), `defense`, `evasion` (armor), `skill`
(performed by a consumable). Fields of other categories keep 0, empty or null.

### PlayerEntry

`combatant: CombatantResource` (id `player`, `attacks` = melee, ranged, then the numbered skills), `max_stamina`,
`stamina_regain`, `slots: Dictionary` (slot name to `Skill`), `numbered: Array[Skill]`.

### CatalogParseResult

`catalog` (best effort, always set) and `errors: PackedStringArray`. Callers use the catalog for play only when
`errors` is empty.

## World data (changed)

| Class | New fields | Note |
| --- | --- | --- |
| `CombatResource` | `catalog_dir: String`, `monsters: Array[StringName]` | either these or inline `player` and `enemy_kinds` |
| `Combat` | `slots: Dictionary`, `numbered: Array[Skill]`, `max_stamina`, `stamina_regain` | inline: one slot per attack id, no numbered skills, 0, 0 |
| `World` | `catalog: Catalog` | null without a catalog |

`CombatSource.resolve(CombatResource)` gives `{resource, catalog, errors}`, where `resource` is the effective
`CombatResource` (the same object for inline data).

With inline data a slot holds a plain `AttackResource`: single-target damage without cost, cooldown or area.

## State

| Class | New fields | Start | Save layer (Spec 014) |
| --- | --- | --- | --- |
| `WorldState` | `stamina: int` | maximum | runtime |
| `WorldState` | `cooldowns: PackedInt32Array`, one per numbered skill | all 0 | runtime |
| `AttackOutcome` | `healed: int` | 0 | not saved |
| `AttackOutcome` | `seen: bool` | true | not saved |

`WorldState.duplicate_state()` and both `equals()` cover the new fields.

Cooldown of one skill with cooldown N:

```mermaid
stateDiagram-v2
  [*] --> Ready
  Ready --> Cooling: used on turn T (N above 0)
  Cooling --> Cooling: end of turn, remaining - 1
  Cooling --> Ready: remaining 0, usable on turn T + N + 1
  Cooling --> Ready: restart
```

## Rules classes (new)

| Class | Responsibility |
| --- | --- |
| `CatalogParser` | folder to `CatalogParseResult`; entries, references; messages of the format contract |
| `CatalogFields` | the field tables and the check of one entry against its table |
| `CombatSource` | effective `CombatResource` from catalog or inline data |
| `SkillTurn` | check, pay, heal, choose area targets, regain and count down on a `WorldState` |
| `CatalogView` | rows to show for an entry |

## Presentation

`CatalogScreen` (scene and node script): the list, the rows, signal `closed`. `WorldDemo`: stamina label, skill list,
refusal line, opening the catalog.
