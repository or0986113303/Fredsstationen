# Format Comparison: Turn-Based Combat

- Feature: `specs/003-turn-based-combat/`
- Spec Kit documents: `spec.md`, `plan.md`, `research.md`, `data-model.md`, `tasks.md`
- Legacy document: `legacy-design.md`
- Required by the Constitution "Dual Design Documents" (every feature)

> Written after both formats are complete and before `/speckit-implement`; the "Implementation Scope" actual column,
> the Effort and the Verdict were filled in after implementation (2026-12-14).

## Requirements

| Item | Spec Kit | Legacy | Note |
| --- | --- | --- | --- |
| Separate attack key, one attack path (FR-002, FR-002a) | found (R1, data-model `attack`) | found (Option A) | same |
| Hit and damage formulas (FR-003) | found, exact (R2: clamp of accuracy - evasion, roll order, damage min 1) | found, in words | Spec Kit exact |
| Seeded, repeatable rolls (FR-009) | found (R3: generator state in the world state, roll order) | found (randomness Option A) | same |
| Range and line of fire (FR-007) | found (R4: Manhattan, Bresenham, enemies do not block) | "within range, no wall between"; enemy blocking as open item | Spec Kit decides, legacy leaves open |
| Targeting modes (FR-007a, first input; superseded 2026-12-14) | found, full transition table (data-model "Targeting") | flow diagram only | Spec Kit exact |
| Shared selection, unreachable attack uses the turn (FR-007a-c, 2026-12-14) | found (R13, R14; data-model `Targeting` table, enemy ids, `AttackOutcome.reach`) | found (option table "Choosing the target", flow diagram) | legacy names the identity need ("a fixed number"), Spec Kit fixes how ids are assigned and kept |
| Enemy attack, removal, defeat (FR-004..006) | found (data-model turn steps, R5) | found (flow diagram) | same |
| Combat data validation (FR-010) | found, message table (contracts/combat-format.md) | "every problem named" | Spec Kit exact |
| HUD lines and keys (FR-008) | found (contracts/input-and-hud.md, keys F/E/Tab/Esc/T and the click; Enter removed 2026-12-14) | "health and what happened" | legacy leaves keys open |
| Demo rebalance (FR-012) | found with starting values (R11) | open item (numbers after the playtest) | both defer the final numbers to the playtest |
| Spec 001 / 002 tests unchanged | found (R8, Constitution Check) | found (Constraints, Impact) | same |

## Decisions

| Decision | Spec Kit choice | Legacy choice | Differs? | Note |
| --- | --- | --- | --- | --- |
| Attack model | one data-driven rule (R1) | Option A, same | no | legacy also lists bump attack (rejected by the owner) |
| Randomness | generator state in the world state (R3) | Option A, same | no | |
| Combat data location | one combat file, kind glyphs in rows (R7) | Option A, same | no | |
| World without combat data | old rules (R8) | same | no | |
| Distance metric | Manhattan (R4) | not stated | partly | |
| Targeting logic placement | pure `Targeting` class in `scripts/core/` (R10, superseded by R13) | "Targeting modes" component in core | no | |
| Health storage | parallel arrays in `MapState`, `Pursuer` carries it (R6) | "kind and health per enemy" | partly | legacy does not choose the representation |
| Following the selected enemy | stable id list in `MapState`, ids from `initial` (R13) | "a fixed number per enemy" (Option A) | no | both found that a cell cannot name a moving enemy |
| Unreachable attack | turn used, no roll, `reach` outcome (R14) | "still costs the turn and the HUD says why" | partly | legacy does not state the roll order |

Alternatives considered: Spec Kit: 2 to 4 per decision in research.md R1-R14 (30 in total) vs Legacy: 4 option
tables (10 options).

## Implementation Scope

| File / class / scene | Predicted by Spec Kit | Predicted by legacy | Actually changed |
| --- | --- | --- | --- |
| `scripts/core/attack_resource.gd`, `combatant_resource.gd`, `combat_resource.gd` | yes | yes (class diagram) || yes, as predicted |
| `scripts/core/combat.gd`, `combat_parser.gd`, `attack_outcome.gd`, `targeting.gd` | yes | yes || yes, plus `combat_parse_result.gd` (`CombatParseResult`, in the plan's class count, not in this row); `targeting.gd` rewritten for the shared selection |
| `scripts/core/map_layout.gd`, `map_layout_parser.gd` | yes | yes (kind letters) || yes |
| `scripts/core/world_resource.gd`, `world_parser.gd`, `world.gd` | yes | yes || yes |
| `scripts/core/map_state.gd`, `pursuer.gd`, `world_state.gd`, `world_engine.gd` | yes | yes || yes; the enemy ids (R13) added a fifth `MapState` list and `Pursuer.id` |
| `scripts/core/enemy_step.gd`, `turn_engine.gd` | no (unchanged) | no || unchanged, as predicted |
| `scripts/nodes/turn_input.gd`, `world_demo.gd`, `map_view.gd`, `scenes/demo/world_demo.tscn` | yes | partly (`TurnInput` not named) || yes; `world_demo.gd` changed twice (first input, then the shared selection with mouse clicks) |
| `project.godot` (actions) | yes | no || yes (`confirm` added in US1, removed again) |
| `data/combat/`, `data/world/`, `data/maps/world/` | yes | yes || yes; values of R11 kept after the playtest |
| `translations/strings.csv`, `assets/AI_CONTENT.md` | yes | yes (zh_TW confirmed 2026-12-13, `translations/drafts/spec-003-combat.md`) || yes, plus `translations/glossary.md` (combat terms) |
| `specs/architecture.md` | yes | no || yes |

Diagrams: the legacy flow diagram shows input modes, the attack checks and the turn with defeat in one picture; the
Spec Kit documents give the same as a transition table and numbered steps, with exact messages and formulas.

## Effort

- Time or size of each format: Spec Kit about 1,900 lines (spec, plan, research, data-model, contracts, quickstart,
  tasks), including the 2026-12-14 revision; legacy 245 lines, of which the Decision Log is about a third. Both
  were updated in the same sessions; the legacy document took a fraction of the time.
- Issues found by `/speckit-analyze` that the legacy document also / did not catch: the first set and the
  2026-12-14 revision were each analyzed until clean (three rounds for the revision, every finding fixed). The one
  finding with a rule behind it (F1: a selected pursuer on the crossed edge arrives in the same turn and keeps its
  id, so the selection must be cleared on a map change, not only filtered by ids) was caught by neither format
  before the analysis; the others were consistency issues inside the Spec Kit set (citations, stale "pending"
  text), which the legacy document has no counterpart for.

## Verdict

- Which document predicted the implementation better, and why: Spec Kit. Its file list, formulas (hit chance
  clamp, roll order, damage at least 1), message table and test map matched the code, and the replay and data tests
  of User Story 3 passed when written. The legacy document predicted the same classes but left the distance metric,
  enemy blocking and the keys open.
- What the other format caught that this one missed: the legacy option table "Choosing the target" stated the need
  for "a fixed number per enemy" in plain words, which made the owner's 2026-12-14 change easy to review. Neither
  format foresaw the input change itself: the owner's playtest of User Story 2, not a document, showed that two
  input styles (F + direction, marking with auto-targeting) were one too many.
- Recommendation: keep both, the legacy document short as the owner's review copy and the Spec Kit set
  authoritative. Put a playtest of the input of every user story before the next story starts, since input changes
  are the costliest to make late (Phases 5-7 reworked Phases 3-4).
