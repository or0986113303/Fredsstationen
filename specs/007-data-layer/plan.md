# Implementation Plan: Data Layer (Items, Skills, Monsters)

**Branch**: `007-data-layer` | **Date**: 2026-12-20 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/007-data-layer/spec.md`

## Summary

- **Catalog**: skills, monsters, items and the player become JSON files in `data/catalog/`, read and fully validated by
  our own parser. Pandora and `.tres` files were evaluated and not chosen: `.tres` loading turns 1.5 into 1 without a
  message, and Pandora is an alpha (research.md R1).
- **Same game**: the demo's enemies and attacks move to the catalog; a recording made before the move proves that they
  play the same (R12).
- **Skills**: the player uses up to nine skills with keys 1 to 9, limited by stamina and cooldowns: damage, self-heal
  and area damage (R5 to R9).
- **Catalog screen**: C shows every item, skill and monster with its values (R10).

**Game Design Pillar(s)**: 1 (skills with limits are decisions) and 3 (items carry the permanent mark Spec 009 needs).

## Technical Context

**Language/Version**: GDScript, Godot 4.7.2

**Primary Dependencies**: Godot engine only; GdUnit4 for tests. No new plugin.

**Storage**: new `data/catalog/skills.json`, `monsters.json`, `items.json`, `player.json`;
`data/combat/demo_combat.tres` names the folder and its monsters. No saves.

**Testing**: GdUnit4 headless (`tests/core/`, `tests/data/`, `tests/scenes/`); `py -3.15 tools/check.py`

**Target Platform**: Windows desktop

**Project Type**: game (Godot, single project)

**Performance Goals**: SC-004: 500 entries load and validate in under 1 second, headless, locally and on GitHub.

**Constraints**: deterministic with the seeds in the data; worlds with inline combat data, or without combat, vision or
behavior data, keep their rules; placeholder visuals at 640 x 360.

**Scale/Scope**: 11 new core classes, one new scene, 34 validation messages.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Status |
| --- | --- | --- |
| I. Design First | Spec on its branch with pillars; Design Delta complete; design confirmed by the owner before implementation | pass so far: branch from `develop` at `584bf1d`; expectations review closed in round 3 with no open id; the owner confirmed the design and the `zh_TW` texts on 2026-12-20 |
| II. Testability First | Pure rules with tests; every requirement has an automated test; thin nodes | pass: suites per requirement in quickstart.md; `CatalogView` and `SkillTurn` keep rules out of nodes. Not automatable: SC-006 (the owner's playtest) and the look of the HUD and the catalog screen |
| III. Never Weaken Checks | No test removed or loosened, no lint or language exception | pass: two existing tests read their enemy kinds from another place, with the same assertions and one more (R11), approved by the owner on 2026-12-20 |
| IV. Minimal Plugins | New plugins only with a reason | N/A: none; Pandora evaluated and not adopted, recorded in `docs/TOOLS.md` |
| V. Data-Driven, Reproducible | Values in `data/`, seeded rolls, save layers | pass: costs, cooldowns, amounts and stamina are data; limits in code are format limits; all rolls use the combat generator; stamina and cooldowns are runtime state |
| VI. English Files, Keyed Text | English files, text by key | pass: new keys with both languages; `zh_TW` confirmed by the owner on 2026-12-20; a data test checks the keys in JSON files (R14) |

Re-check after Phase 1: unchanged.

## Design Delta

*GATE: Required. Compare this plan with the current design before Phase 0 and update after Phase 1.*

**Compared documents**: `specs/architecture.md`; `specs/003-turn-based-combat/` (combat-format, combat-engine,
input-and-hud); `specs/005-field-of-view/contracts/view-and-input.md`; `specs/006-enemy-ai/contracts/`

| Area | Current design | This plan | Implementation impact |
| --- | --- | --- | --- |
| Systems (`scripts/core/`) | Attacks and enemy kinds are sub-resources of one combat file; an attack is single-target damage without limits | A shared catalog; skills with effect, area, cost and cooldown; slots; stamina | **Add**: `catalog.gd`, `catalog_parser.gd`, `catalog_parse_result.gd`, `catalog_fields.gd`, `catalog_rules.gd` (rules between fields and references, D14 and D18 to D29; split from the parser during T048 so the parser only reads and assembles), `catalog_view.gd`, `skill.gd`, `monster.gd`, `item.gd`, `player_entry.gd`, `combat_source.gd`, `skill_turn.gd`. **Change**: `combat_resource.gd`, `combat.gd`, `combat_parser.gd` (world-level checks only for catalog data), `world_parser.gd` (uses the effective combat data), `world.gd`, `world_state.gd`, `world_engine.gd`, `attack_outcome.gd`, `targeting.gd`. **Unchanged**: `TurnEngine`, `EnemyTurn`, `BehaviorParser`, `Vision`, `PathStep`, map classes |
| Scenes and nodes | World demo with health, attack keys and combat line | + stamina, skill list, refusals, catalog screen | **Add**: `scenes/ui/catalog_screen.tscn`, `scripts/nodes/catalog_screen.gd`. **Change**: `world_demo.tscn`, `world_demo.gd`, `turn_input.gd` |
| Flows and signals | Attack: check target, roll, enemies act | + refusals before the turn, payment before the rolls, several targets, regain and countdown at the end of every turn | `state_changed` unchanged; new `CatalogScreen.closed` |
| Data files (`data/`) | `demo_combat.tres` holds everything | Catalog folder; `demo_combat.tres` keeps seed, hit bounds, folder and monster ids | **Add**: four JSON files. **Change**: `demo_combat.tres` |
| Saved data | none | none | for Spec 014: `stamina` and `cooldowns` are runtime state |
| Translation keys | Spec 001 to 006 keys | + the keys of contracts/view-and-input.md | `strings.csv`, `glossary.md`, `assets/AI_CONTENT.md` |
| Input (`project.godot`) | eleven actions | + `skill_1` to `skill_9`, `toggle_catalog` | `project.godot` |

**Conflicts with the current design**:

- "Combat data format": the player and enemy kinds sit inside `CombatResource`. Shipped data moves to the catalog; the
  inline form stays valid for existing worlds and tests, never together with a catalog (D30).
- Enemy attacks in the demo are all called `melee`. Ids are now unique, so these three get new ids; nothing in play
  uses them (R6).
- `attack` on a valid, visible enemy was never refused. It now is for cooldown or stamina, which melee and ranged do
  not have.

**`specs/architecture.md` update required**: yes: layers diagram, "Combat", "Combat data format", new sections "Catalog"
and "Skills", "Scenes" (HUD, keys, catalog screen), "Saved data". Also `docs/TOOLS.md` (Pandora) and `TODO.md`.

## Project Structure

### Documentation (this feature)

```text
specs/007-data-layer/
├── plan.md
├── research.md                 # R1-R14
├── data-model.md
├── quickstart.md
├── contracts/
│   ├── catalog-format.md       # files, fields, messages D1-D34, demo data
│   ├── skill-engine.md         # attack, SkillTurn, Targeting
│   └── view-and-input.md       # keys, HUD, catalog screen, translation keys
├── checklists/requirements.md
├── tasks.md                    # /speckit-tasks
├── legacy-design.md
└── format-comparison.md
```

### Source Code (repository root)

```text
scripts/core/                   # files of the Design Delta
scripts/nodes/                  # catalog_screen.gd (new), world_demo.gd, turn_input.gd
scenes/ui/catalog_screen.tscn   # new
scenes/demo/world_demo.tscn
data/catalog/                   # skills.json, monsters.json, items.json, player.json (new)
data/combat/demo_combat.tres
translations/                   # strings.csv, glossary.md
tests/core/                     # catalog_fixtures.gd and the suites of quickstart.md
tests/data/                     # demo_recording_test.gd, demo_catalog_test.gd, recordings/; demo_world_test.gd (R11)
tests/scenes/                   # world_demo_skill_test.gd, catalog_screen_test.gd
```

**Structure Decision**: rules stay in `scripts/core/`; `SkillTurn` sits beside `EnemyTurn` so that `WorldEngine` only
orders the turn. Work order: record the old behavior (R12), catalog and data move, skills, catalog screen.

## Complexity Tracking

No violation to justify. The owner approved the test change of R11 on 2026-12-20.
