# Research: Data Layer

Measured on Godot 4.7.2 in a throwaway project on 2026-12-20 unless noted.

## R1. Where the data lives: JSON files read by our own parser

**Decision**: items, skills, monsters and the player are JSON files in one catalog folder (`data/catalog/`), read by a
parser in `scripts/core/`. No plugin.

**Rationale**:

| Question | `.tres` with native Resources | JSON with our parser | Pandora |
| --- | --- | --- | --- |
| `1.5` in a whole-number field (FR-023) | loaded as `1`, no message (measured) | kept as `1.5`, reportable (measured) | not stated in its documentation |
| Misspelled field | ignored, the default stays (measured) | seen by the parser | not checked |
| Field left out or set on the wrong type (FR-017) | not distinguishable from the default | visible as a missing or present key | not checked |
| Syntax error | the resource fails to load | line and message (measured) | not checked |
| Readable diffs, editing by hand | script and sub-resource boilerplate | yes | edited in its own editor panel |
| State for 4.7 | engine | engine | 1.0-alpha10 supports 4.7+, MIT; its README says alpha and not production-ready |

FR-023 and the "values set on a type they do not apply to" part of FR-017 cannot be met by loading `.tres` files.
The constitution allows "Resource or JSON" (V) and asks for few plugins (IV).

**Alternatives considered**: native Resources (silent rounding, no detection of unset fields); Resources plus a second
text check of the `.tres` file (two readers of one format); Pandora (alpha, its own data file and API between our rules
and our data). Sources: <https://github.com/bitbrain/pandora>, <https://github.com/bitbrain/pandora/releases>.

**Known limits**: the JSON reader keeps the last of two equal keys in one object, so a field written twice in one entry
is not reported. Every JSON number is read as a float; numbers are limited to 1,000,000 (R4), far below the range where
floats lose whole numbers. A fraction too small for a float to hold (1.00000000000000001) reads as the
whole number; the spec accepts this (FR-023). The generator seed stays in the `.tres` file, which keeps 64 bits.

## R2. Reading files

**Decision**: the world data names the catalog folder as text; the parser reads the files with `FileAccess` and parses
with a `JSON` object.

**Rationale**: a broken JSON file loaded as an engine resource gives null (measured), so the demo could not name the
problem. Reading the text gives the file, line and message.

**Alternatives considered**: references to `JSON` resources (above); one large file (harder to review than four).

**To confirm at the first export**: that the exported game contains the `.json` files of `data/catalog/`. There are no
export presets yet, so this cannot be checked in this feature; T054 records it in `TODO.md`.

## R3. How the catalog meets the existing combat code

**Decision**: `CombatResource` gets `catalog_dir` and `monsters` (ids). `CatalogParser` builds a `Catalog` of typed
objects; `Skill` extends `AttackResource` and `Monster` extends `CombatantResource`. `CombatSource` turns a
`CombatResource` into an effective one whose `player` and `enemy_kinds` are filled from the catalog, and every later
step (map characters, behavior, sight, `Combat`) reads the effective one. A `CombatResource` without `catalog_dir` keeps
the Spec 003 inline format.

**Rationale**: the engine, `EnemyTurn` and `BehaviorParser` keep working on the types they know, and worlds built by
the existing tests stay valid (FR-021). The shipped data uses only the catalog, so nothing shipped is defined twice
(FR-002).

**Alternatives considered**: removing the inline format (rewrites many existing tests for no gain in play); separate
skill and attack classes with conversion (two shapes of the same values).

## R4. Validation

**Decision**: one field table per entry type in code (name, kind of value, required, lowest, highest, the effects or
categories it applies to), checked by one routine, then rules between fields, then references. Parsing always builds a
best-effort object per entry, so one broken entry does not cause false follow-up errors (unknown map characters,
unknown references). Exception found during implementation: an unusable `monsters.json` (D1 to D3) still makes the
maps report monster glyphs as unknown characters; the owner kept it as known defect KI-002 (`docs/KNOWN_ISSUES.md`).
The world is created only when there is no error at all. Open-ended numbers have the upper limit
1,000,000, a format limit that keeps sums and percent products inside whole numbers.

**Rationale**: a table keeps all fields consistent and makes SC-003 testable row by row.

**Alternatives considered**: hand-written checks per field as in `CombatParser` (long, easy to miss one); JSON Schema
(no reader in the engine).

## R5. Addressing the player's skills

**Decision**: the player's skills are addressed by slot: `melee`, `ranged`, `skill_1` to `skill_9`. `Combat` maps slots
to skills. For inline worlds each attack id is its own slot.

**Rationale**: `Targeting` and existing callers already use `melee` and `ranged`; the catalog can name the skills
freely, and slots never clash with skill ids.

The number keys look only at `Combat.numbered`, so an inline attack that is called `skill_1` is never used by
key 1; calling `attack` with its id still works.

**Alternatives considered**: addressing by skill id (the F and E keys would then depend on ids in the data).

## R6. Attack ids in the demo change

**Decision**: skill ids are unique, so the three enemy attacks called `melee` become `raider_strike`, `brute_strike` and
`scavenger_strike`. The player's two keep the ids `melee` and `ranged`.

**Rationale**: nothing shown or decided depends on an enemy's attack id. The SC-001 recording therefore holds attacker,
target, reach, hit, damage and defeat, and leaves the id out on purpose.

## R7. Order of a skill use

**Decision**: check, pay, roll, enemies act, regain, count down. Cooldown N is stored as N + 1 when the skill is used
and goes down by 1 at the end of every turn, the turn of use included. This gives N refused turns and shows N in the
HUD right after the use. Regain also happens at the end of the turn of use.

**Alternatives considered**: storing the turn when the skill is ready (equal, but the HUD needs a subtraction and a
save needs the turn count to match).

## R8. Area skills

**Decision**: the list of hit enemies is fixed before the first roll: ids of enemies within the radius (Manhattan) with
`Combat.line_clear` from the target cell, the target first, then by row and column. Each is then struck through the
present single-enemy routine, looked up by id because defeated enemies leave the lists. Each outcome stores whether the
player saw the enemy's cell when the skill was used; the combat line leaves out unseen ones.

**Alternatives considered**: walking distance (an explosion would turn corners); the Spec 005 sight rule for the line
(the spec names the Spec 003 rule).

## R9. Refusals and selection

**Decision**: `SkillTurn.check(slot)` returns the first reason in the order of the spec and whether the skill needs a
target. `Targeting.handle` gets it as an optional argument and asks before auto-targeting, so a refused use never
changes the selection (review finding C06). Melee and ranged keep the Spec 003 behavior without a message when nothing
is selected.

## R10. Catalog screen

**Decision**: a pure `CatalogView` turns an entry into rows (label key, value, or keys of referenced names); a thin
`CatalogScreen` scene shows a grouped list and the rows. It opens with C from the world demo and closes with C or Esc.
While it is open the demo gives no input to the engine or the selection.

**Rationale**: the rows are testable without the screen (FR-022), and later specs can reuse the scene.

**Alternatives considered**: a separate demo scene (SC-006 would need two scenes to start).

## R11. Existing tests that have to change

Moving the demo's enemy kinds out of the `.tres` file leaves `resource.combat.enemy_kinds` empty there. Two tests in
`tests/data/demo_world_test.gd` loop over it and would pass without checking anything:

- `test_every_kind_sight_range_is_zero_or_within_the_bounds`
- `test_every_kind_names_a_valid_initiative_and_personality`

**Decision**: both loop over the parsed world's enemy kinds instead, with the same assertions plus one that the list is
not empty. This changes existing tests; the owner approved it on 2026-12-20 (Constitution III). If the full run shows
another affected assertion, it goes to the owner first.

## R12. Proof that the game plays as before (SC-001)

**Decision**: before any data or rule changes, a test helper records 240 fixed actions in the shipped demo world
(crossings, melee, ranged, waits) into `tests/data/recordings/demo_before_catalog.json`: per turn the map, player cell
and health, and per enemy id its map, cell, health, mode and hostility, plus the outcomes of R6. A test replays the
actions and compares. The file is never recorded again after the data move. The recording must contain at least one
crossing, hit, miss, defeat and provoked enemy.

The new skills do not disturb it: they take rolls only when used.

## R13. Performance (SC-004)

Parsing the JSON text of 500 entries took 1.7 ms, without validation. The test builds 500 entries (skills, monsters,
items), loads them from files and checks the median of 5 runs against 1 second.

## R14. Where text keys are checked

The language check reads keys in `.gd`, `.tscn` and `.tres` files, not in JSON. A data test checks every name and
description key of the shipped catalog against `translations/strings.csv`, both languages not empty (SC-005).
