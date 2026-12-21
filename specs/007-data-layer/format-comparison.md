# Format Comparison: Data Layer

- Feature: `specs/007-data-layer/`
- Spec Kit documents: `spec.md`, `plan.md`, `research.md`, `data-model.md`, `tasks.md`
- Legacy document: `legacy-design.md`
- Required by the Constitution "Dual Design Documents" (every feature)

## Requirements

| Item | Spec Kit | Legacy | Note |
| --- | --- | --- | --- |
| Entries defined once, by id (FR-001 to FR-003) | found | found | |
| Skill limits and refusal order (FR-007 to FR-009) | found | found (flow diagram) | exact cooldown count only in Spec Kit |
| Area rule and roll order (FR-005, FR-006, FR-011) | found | partial | roll order missing in legacy |
| Validation (FR-017, FR-023) | found (D1 to D34) | partial ("every mistake") | |
| Same play after the move (SC-001) | found (R12) | found (recording) | |
| Existing tests that change | found (R11) | missing | |
| Unseen enemies in an area | found (R8) | missing | |

## Decisions

| Decision | Spec Kit choice | Legacy choice | Differs? | Note |
| --- | --- | --- | --- | --- |
| Data format | JSON, own parser (R1) | JSON, own reader (B) | no | same reason |
| Skill and attack classes | `Skill` extends `AttackResource` | same | no | |
| Old inline combat data | stays valid (R3) | not discussed | yes | |
| Player data | in the catalog folder | JSON next to the entries | no | |
| Catalog access | from the world demo | from the world demo | no | |

Alternatives considered: Spec Kit: 14 decisions in research.md vs Legacy: 3 options.

## Implementation Scope

| File / class / scene | Predicted by Spec Kit | Predicted by legacy | Actually changed |
| --- | --- | --- | --- |
| catalog classes (`catalog*.gd`, `skill.gd`, `monster.gd`, `item.gd`) | yes | yes | yes, plus `catalog_rules.gd` (split from the parser in T048, allowed by the task) |
| `player_entry.gd`, `combat_source.gd` | yes | no | yes; `combat_source.gd` also holds D30 to D34 |
| `skill_turn.gd` | yes | yes (skill rules) | yes |
| `world_parser.gd`, `world_engine.gd`, `world_state.gd`, `targeting.gd` | yes | yes | yes |
| `combat.gd`, `combat_parser.gd`, `combat_resource.gd`, `attack_outcome.gd`, `world.gd` | yes | no | yes; `catalog_parse_result.gd` gained `unusable` |
| `world_demo.gd`, `world_demo.tscn`, catalog screen | yes | yes | yes (`scenes/ui/catalog_screen.tscn`, `catalog_screen.gd`) |
| `turn_input.gd`, `project.godot` | yes | partial ("new keys") | yes |
| `data/catalog/`, `demo_combat.tres` | yes | yes | yes |
| `demo_world_test.gd` | yes | no | yes, the two R11 tests only |
| `translations/strings.csv`, `glossary.md` | yes | partial ("texts") | yes, 83 rows and 11 glossary rows |
| `tests/data/demo_recording.gd` and its recording | yes (R12) | yes (recording) | yes, 240 actions recorded before the move |
| `world_demo.gd` error view (T050) | yes | no | no change needed: the existing error path already hid the new labels |

Diagrams: the legacy flow diagram shows all refusals of a key press in one picture; Spec Kit splits them between the
`Targeting` table and the engine steps.

## Effort

- Spec Kit documents (spec, plan, research, data model, three contracts, quickstart, tasks): about 965 nonblank lines;
  legacy document: about 100 lines before the decision log.
- The expectations review needed three rounds (C01 to C07, all accepted) and the design review two (C01 to C03, all
  accepted). Every finding concerned an exact rule (reach of an area, slot limits, whole numbers, refusal order,
  number keys, the catalog after defeat); the legacy document states none of them at that precision.
- Process note: in Phase 6 the tests were written first but not run before the rules were implemented. The red run
  was made afterwards in a throwaway copy with the rules removed: 18 of the 19 new tests failed for the expected
  reason; the one that passed checks the Phase 3 wiring and is marked as expected green in its suite. The owner
  decided on a red-first gate as the next spec (`TODO.md`).

## Verdict

- Which document predicted the implementation better, and why: Spec Kit. Every changed file is in its plan, and the
  exact messages D1 to D34, the refusal order and the cooldown count that the tests check are in its contracts. The
  legacy document missed `combat_source.gd`, the combat class changes, the R11 test changes and unseen enemies in an
  area.
- What the other format caught that this one missed: the legacy flow diagram shows every refusal of a key press in one
  picture, which was the quickest reference while writing `Targeting._use_skill` and the demo's refusal text.
- Neither predicted that the rules between fields would be large enough to move into their own class, nor the need to
  record unusable files so the world-level check adds no follow-up messages.
- Recommendation: keep Spec Kit as the source of truth; keep the legacy flow diagram for input paths with several
  refusals.
