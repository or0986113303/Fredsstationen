# Format Comparison: Field of View

- Feature: `specs/005-field-of-view/`
- Spec Kit documents: `spec.md`, `plan.md`, `research.md`, `data-model.md`, `tasks.md`
- Legacy document: `legacy-design.md`
- Required by the Constitution "Dual Design Documents" (every feature)

> Written after both formats are complete and before `/speckit-implement`; the
> "Implementation Scope" actual column and the Verdict are filled in after implementation.

## Requirements

| Item | Spec Kit | Legacy | Note |
| --- | --- | --- | --- |
| Three cell states, memory per map, cleared on restart (FR-001, FR-003, FR-004) | found | found | |
| Symmetric rule shared by player and enemies (FR-002) | found (R1, by testing both line directions) | found (Option B) | same approach reached independently |
| Corner gaps block sight | found (R3, exact rule) | missing (only "corner gaps" in tests) | Spec Kit more precise |
| Round range and its formula | found (R2) | missing | Spec Kit more precise |
| Selection and attacks only on visible enemies (FR-005) | found (R9, attack refused) | found (selection only) | legacy does not mention refusing a direct attack call |
| Last known cell, forget on arrival or refused step, every map (FR-007) | found (R6) | found (flow diagram) | |
| Departure check updates every enemy (FR-008, review C07) | found (R7) | found (flow diagram) | |
| Ranges 1..40, kind override (FR-009) | found (R5, messages V1-V3) | found (no message texts) | |
| Worlds without vision keep old rules | found (R4) | found (Option E) | |
| SC-005 timing workload | found (R11) | found (timing test, no workload) | |

## Decisions

| Decision | Spec Kit choice | Legacy choice | Differs? | Note |
| --- | --- | --- | --- | --- |
| Visibility algorithm | both-direction Bresenham with corner rule | both-direction line test | no | |
| How vision is switched on | optional `VisionResource` on the world | optional vision section | no | |
| Kind override | `CombatantResource.sight_range`, 0 = default | per-kind override (place unnamed) | partly | |
| Class names | `Vision`, `VisionResource` | `LineOfSight`, `VisionData` | names only | Spec Kit names are authoritative |
| Where the view lives | `WorldState.visible` + `MapState.seen` | same | no | |

Alternatives considered: Spec Kit: 4 options for the rule (R1), 3 for distance (R2), 2 for corners (R3), 2 for
switching on (R4) vs Legacy: 3 options for the rule, 2 for switching on.

## Implementation Scope

| File / class / scene | Predicted by Spec Kit | Predicted by legacy | Actually changed |
| --- | --- | --- | --- |
| `scripts/core/vision.gd`, `vision_resource.gd` | yes | yes | yes (new) |
| `scripts/core/world_engine.gd` | yes | yes | yes |
| `scripts/core/map_state.gd`, `world_state.gd` | yes | yes | yes |
| `scripts/core/world_parser.gd`, `world.gd` | yes | yes (parser only) | yes (both) |
| `scripts/core/combatant_resource.gd`, `combat_parser.gd` | yes | partly ("combat parsing") | yes (both) |
| `scripts/core/world_resource.gd` | yes | yes (data section) | yes |
| `scripts/nodes/map_view.gd`, `world_demo.gd` | yes | yes | yes |
| `data/world/demo_world.tres` | yes | yes | yes (enemy range 4 after the playtest) |

Diagrams: the legacy flow diagram shows the whole enemy decision in one picture, which the Spec Kit documents only
give as a list (research.md R6) plus a state diagram (data-model.md).

No file outside both predictions was changed. Not predicted by either: the order of two tasks (the `MapState` /
`WorldState` fields were added before the Phase 2 tests that use them) and the demo's enemy range, lowered from 6 to
4 after the owner's playtest (legacy-design.md "Decision Log").

## Effort

- Size: Spec Kit documents (spec, plan, research, data model, three contracts, quickstart, tasks) about 990 lines;
  legacy document about 150 lines.
- Issues found by `/speckit-analyze` and the design review concerned the precision of the Spec Kit documents and
  the tasks (task order, test workloads, exact messages); the legacy document has no counterpart for those, and its
  gaps listed above (corner rule, range formula, refused direct attack) were already covered by the Spec Kit side.

## Verdict

- Which document predicted the implementation better, and why: Spec Kit. Every changed file and every rule detail
  the tests check (range formula, corner rule, refused attack, message texts) is in its documents; the legacy
  document predicted the same files with less precision (combat parsing, `world.gd`).
- What the other format caught that this one missed: the legacy flow diagram made the enemy decision easier to read
  as a whole and served as the reference while writing `_chase` and `_wander`.
- Recommendation: keep Spec Kit as the source of truth; keep the legacy flow diagram for behavior rules with
  several branches.
