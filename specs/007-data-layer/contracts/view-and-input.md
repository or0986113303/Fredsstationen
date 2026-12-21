# Contract: View and Input

Extends [003 input-and-hud](../../003-turn-based-combat/contracts/input-and-hud.md).

## Input actions (project.godot)

| Action | Key | Repeats when held |
| --- | --- | --- |
| `skill_1` to `skill_9` | 1 to 9 (main row) | no |
| `toggle_catalog` | C | no |

`TurnInput.ACTIONS` gains all ten. The one-map demo ignores them.

## HUD of the world demo

| Node | Place (640 x 360) | Content |
| --- | --- | --- |
| `Hud/StaminaLabel` | second row, between the melee key and auto-target | `ui.hud.stamina` |
| `Hud/SkillList` | left of the map, 10 px font | one `ui.hud.skill` or `ui.hud.skill_wait` line per numbered skill |
| `Hud/CombatLabel` | unchanged | refusal text after a refused use, until the next turn or input |

Stamina and skills are hidden in a world without a catalog. The combat line adds `combat.log.heal` and leaves out
outcomes with `seen` false. Attack texts of Spec 003 are used for every damage skill.

## Catalog screen (`scenes/ui/catalog_screen.tscn`)

- Opened by `toggle_catalog` in a world with a catalog while the player is not defeated, otherwise the key does
  nothing and the defeat line stays. Closed by `toggle_catalog` or
  `cancel`; `cancel` then does not clear the selection.
- Left: one list with the headings items, skills, monsters (not selectable) and the entries by translated name. Right:
  name, description, then one line per value. Up and down or a click select; the first entry is selected at opening.
- While open, no action or click reaches `Targeting` or the engine, and a move held at opening stops.
- `CatalogView.rows(entry) -> Array[Dictionary]`: `{label_key, value}` for numbers, `{label_key, value_keys}` for
  translated values and referenced names. Exactly the fields that apply to the entry's effect or category. Monster
  `sight_range` 0 and empty personality or initiative show `catalog.value.world_default`. The glyph is shown as it is.

## Translation keys

The owner confirmed the `zh_TW` texts on 2026-12-20; they are in `translations/drafts/007-data-layer.md`.

| Key | en |
| --- | --- |
| `ui.hud.stamina` | Stamina: {stamina}/{max} |
| `ui.hud.skill` | [{key}] {name} ({cost}) |
| `ui.hud.skill_wait` | [{key}] {name} ({cost}) wait {turns} |
| `ui.demo.skill_keys` | 1-9: skills   C: catalog |
| `combat.log.heal` | {target} recovered {healed} HP. |
| `skill.refused.cooldown` | {name} is not ready yet. Turns left: {turns} |
| `skill.refused.stamina` | Not enough stamina for {name}. |
| `skill.refused.full_health` | You are already at full health. |
| `skill.refused.no_target` | Select a target first. |
| `catalog.title` | Catalog |
| `catalog.group.items`, `.skills`, `.monsters` | Items, Skills, Monsters |
| `catalog.field.*` | one label per field shown |
| `catalog.value.*` | effects, categories, initiatives, yes, no, world default |
| `personality.demo.steadfast`, `.cautious`, `.timid` | Steadfast, Cautious, Timid |
| `skill.<id>.name`, `.description` | eight demo skills |
| `item.<id>.name`, `.description` | five demo items |
| `enemy.demo.<id>.description` | three demo monsters |

Personality names use the key `personality.demo.<id>`; without such a row the id is shown.
