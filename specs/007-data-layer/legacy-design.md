# Data Layer (legacy design format)

- Date: 2026-12-20
- Branch: `007-data-layer`
- Status: Draft

## Background and Goals

Enemy kinds and attacks live inside one world's combat file. Items do not exist, and an attack can only damage one
enemy. Inventory, loot, recipes and quests all need things they can name. This feature gives items, skills and monsters
one home and one id each, and shows its worth with skills the player can use (pillar 1) and items marked permanent or
not (pillar 3).

The player sees a stamina value, up to nine skills on the number keys, and a catalog to leaf through.

## Requirements and Constraints

- Functional: define entries once; use damage, heal and area skills; be told why a skill is refused; browse entries;
  get every data mistake reported at once.
- Non-functional: 500 entries in under a second; same data and actions give the same result.
- Constraints: rules without nodes in `scripts/core/`; values in `data/`; seeded rolls; present worlds keep working;
  fractions must be reported, not rounded.

## Options

| Option | Approach | Pros | Cons |
| --- | --- | --- | --- |
| A | Engine resources, one file per entry | inspector, typed | fractions lost on loading; unset and default look alike |
| B | Text files (JSON) and a strict reader | exact errors, short diffs | no inspector; the reader is ours to maintain |
| C | Pandora | ready-made editor | alpha; its own data file and API |

**Choice**: Option B, because only it can report every mistake the spec lists.

## Design

### Component diagram

```mermaid
flowchart TB
  subgraph data["data"]
    J["catalog/*.json"]:::new
    C["demo_combat.tres"]:::changed
  end
  subgraph core["scripts/core"]
    P["Catalog reader"]:::new --> K["Catalog"]:::new
    W["WorldParser"]:::changed --> P
    E["WorldEngine"]:::changed --> S["Skill rules"]:::new
    T["Targeting"]:::changed
  end
  subgraph nodes["scenes / scripts/nodes"]
    D["WorldDemo"]:::changed
    B["Catalog screen"]:::new
  end
  J --> P
  C --> W
  D --> T
  D --> E
  D --> B
  B --> K
  classDef new fill:#1b5e20,stroke:#66bb6a,color:#fff
  classDef changed fill:#0d47a1,stroke:#42a5f5,color:#fff
```

### Flow diagram

```mermaid
flowchart TD
  A["Number key"] --> B{"Skill on this key?"}
  B -- no --> Z["Nothing happens"]
  B -- yes --> C{"Cooling down, too little stamina or already healthy?"}
  C -- yes --> R["Say why, no turn"]
  C -- no --> H{"Heal?"}
  H -- yes --> P["Pay, then heal"]
  H -- no --> G{"Enemy selected?"}
  G -- no --> N["Auto-target or say why, no turn"]
  G -- yes --> Q{"In reach?"}
  Q -- no --> U["Turn passes, nothing paid"]
  Q -- yes --> V["Pay, roll for each enemy in the area"]
  P --> X["Enemies act, stamina returns, cooldowns fall"]
  U --> X
  V --> X
```

### Class diagram (inheritance and dependencies)

```mermaid
classDiagram
  AttackResource <|-- Skill
  CombatantResource <|-- Monster
  Catalog *-- Skill
  Catalog *-- Monster
  Catalog *-- Item
  Monster --> Skill
  Item --> Skill
  CatalogReader ..> Catalog : creates
  WorldEngine --> SkillRules
  SkillRules ..> WorldState : changes
  CatalogScreen ..> Catalog : shows
```

### Data and saves

One JSON file per entry type plus the player. Broken or missing files are data errors. Stamina and cooldowns are
runtime state for the later save system.

## Impact on Existing Code

The world parser takes enemies from the catalog, the engine gets skill rules and several targets per attack, the
selection learns about refusals, the demo gets new labels and keys. There are no saves to convert.

## Test Plan

- GdUnit4 unit tests: every data mistake; every effect and limit; area with walls; refusals keep the selection; replay.
- Headless scene tests: HUD values, refusal texts, catalog opens and closes without a turn.
- Recording of the demo before the data move, compared afterwards.
- Playtest (supplement only): the three skills, both limits, the catalog.

## Open Items

- Chinese texts, to be confirmed by the owner.

## Decision Log

| Date | Decision | Reason |
| --- | --- | --- |
| 2026-12-21 | The demo was recorded (240 actions) before any data moved, and replayed after | proves the same play without the catalog |
| 2026-12-21 | A list with a non-text element reports `is not a list of text`; a list below its minimum reports `is empty` (D17) in the field check | one message per field, in table order |
| 2026-12-21 | When `skills.json` cannot be used, skill references are not reported; when `monsters.json` cannot be used, unknown monsters are not (`CatalogParseResult.unusable`) | every reference would be a follow-up of one file error |
| 2026-12-21 | A skill with any problem is "broken": rules that inspect it (D20, D21, D25, D26, D29) are skipped | a broken entry gives no follow-up messages |
| 2026-12-21 | D26 (melee range) only for a basic skill; a skill that is not basic gets D25 only | one message per cause |
| 2026-12-21 | D29 checks each distinct player skill once, slots first, and only with a valid `max_stamina` | no duplicate messages |
| 2026-12-21 | The rules between fields and the references live in `CatalogRules`; `CatalogParser` reads and assembles | keeps each class readable within the lint limits |
| 2026-12-21 | Final review C01: the hit chance bounds are checked even while the catalog has errors (`CombatParser.check_bounds`) | they do not depend on the catalog; FR-017 asks for every problem in one load |
| 2026-12-21 | Final review C02 and C05: an entry without an id or whose id is taken stays out of the catalog, but its references are still checked | its unknown references are independent problems |
| 2026-12-21 | Final review C03: pressing C clears a shown refusal | every input ends a refusal |
| 2026-12-21 | An unusable `monsters.json` still makes the maps report their monster glyphs as unknown characters; kept as known defect KI-002 (`docs/KNOWN_ISSUES.md`) | owner decision; a fix would hide map typos while the catalog is broken |
| 2026-12-21 | Final review C06 (third round): a world without maps still stops before checking the catalog; kept as known defect KI-003 | owner decision; the behavior dates from Spec 002 |
| 2026-12-21 | A text key without a translation shows its last segment (personality ids in the catalog screen) | the screen never shows a raw dotted key |
