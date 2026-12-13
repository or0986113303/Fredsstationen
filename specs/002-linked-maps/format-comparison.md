# Format Comparison: Joined Maps and Switching

- Feature: `specs/002-linked-maps/`
- Spec Kit documents: `spec.md`, `plan.md`, `research.md`, `data-model.md`, `tasks.md`
- Legacy document: `legacy-design.md`
- Required by the Constitution "Dual Design Documents" (every feature)

> Written after both formats are complete and before `/speckit-implement`; the "Implementation Scope" actual column
> and the Verdict are filled in after implementation.

## Requirements

| Item | Spec Kit | Legacy | Note |
| --- | --- | --- | --- |
| Crossing an edge, one turn, refusals (FR-004..006) | found (data-model "WorldEngine turn") | found (flow diagram) | same |
| Pursuit timing and arrival rules (FR-008) | found, exact formula (`due = t + 1 + n`, nearest floor, wait on taken cell) | found (flow diagram), fewer details | Spec Kit more precise |
| Walk home (FR-009) | found | found | same |
| World validation messages (FR-003) | found, full message table (contracts/world-format.md) | found, summary only | Spec Kit more precise |
| Unreachable-map rule | found (facing floor pairs, walls inside ignored) | "warning" only | Spec Kit defines what reachable means |
| Map tool evaluation (owner Q3) | found (research R8) | not covered | legacy format has no place for a side evaluation |
| Save layer assignment (Spec 013) | found (Design Delta) | found (Data and saves) | same |
| Spec 001 tests kept (Constitution III) | found (R2, R5, R6, Constitution Check) | found (Constraints, Test Plan) | same |

## Decisions

| Decision | Spec Kit choice | Legacy choice | Differs? | Note |
| --- | --- | --- | --- | --- |
| Off-screen maps | eager simulation every turn (R3) | eager world (Option B) | no | both keep lazy catch-up as a later option |
| Engine placement | new `WorldEngine` beside `TurnEngine` (R6) | separate world engine | no | |
| Neighbors | implicit from world grid cells (R1) | not stated explicitly | partly | legacy leaves the link representation open |
| Shared step rule | `EnemyStep.step_toward` (R5) | general step function | no | |
| Input path | shared `TurnInput` helper (R7) | shared helper | no | |
| One big map | not considered | Option C, rejected | yes | legacy listed an extra alternative |

Alternatives considered: Spec Kit: 2 to 3 per decision in research.md R1-R7 (17 in total) vs Legacy: 3 world options
plus 2 engine placements.

## Implementation Scope

| File / class / scene | Predicted by Spec Kit | Predicted by legacy | Actually changed |
| --- | --- | --- | --- |
| `scripts/core/world_*.gd`, `world.gd`, `map_state.gd`, `pursuer.gd` | yes | yes (class diagram) | yes, all ten classes; `World.is_edge`, `home_inward`, `arrival_cell` and `Pursuer.direction` added after the US1 playtest (both formats updated first) |
| `scripts/core/map_layout_parser.gd`, `map_layout.gd` | yes | yes | yes (`require_player`, `has_player_start`) |
| `scripts/core/enemy_step.gd` | yes | yes | yes (`step_toward`) |
| `scripts/core/turn_engine.gd` | no (unchanged) | no | no |
| `scripts/nodes/turn_input.gd`, `world_demo.gd`, `grid_demo.gd` | yes | yes | yes |
| `scenes/demo/world_demo.tscn`, `project.godot` | yes | yes (main scene) | yes |
| `data/world/`, `data/maps/world/` | yes | yes | yes (one world file, four maps) |
| `translations/strings.csv`, `assets/AI_CONTENT.md` | yes | partly (names as open item) | yes (four map names) |
| `specs/architecture.md` | yes | no | yes |
| `tests/core/world_*_test.gd` split by topic, `world_fixtures.gd` | no (planned in two files) | no | yes: gdlint's 20 public methods per file split the suites; the replay runs on a tour world built in the test (legacy-design.md "Decision Log") |

Diagrams: the legacy flow diagram shows the turn as one picture (move, crossing, pursuit, every map, arrivals), which
the Spec Kit documents give as numbered steps in data-model.md; the Spec Kit documents give exact formulas and
messages that the diagrams leave out.

## Effort

- Time or size of each format: Spec Kit about 1,340 lines (spec, plan, research, data-model, contracts, quickstart,
  tasks); legacy 177 lines. Both written in the same session; the legacy document took a fraction of the time.
- Issues found by `/speckit-analyze` that the legacy document also / did not catch: three rounds, every finding
  fixed. The findings were cross-document consistency issues of the Spec Kit set (the pursuit timing wording of
  distance 0 vs 3, task wording against data-model fields); the legacy document stated the timing only loosely and
  caught none of them.

## Verdict

- Which document predicted the implementation better, and why: Spec Kit. Its file list, formulas (`due = t + 1 + n`,
  the arrival rules) and message table matched the code; the legacy document predicted the same classes but not the
  `architecture.md` update or the exact timing.
- What the other format caught that this one missed: the legacy document listed one more world option (one big map)
  and its flow diagram gives the whole turn at a glance. Neither format foresaw the gdlint-driven test split, the
  unreachable "no floor on the entry edge" case, or that the demo's enemies corner a scripted walker (no combat yet);
  the US1 playtest, not either document, found the blocked-opening problem.
- Recommendation: keep both, the legacy document short (one page and a diagram) as the owner's review copy; keep
  the Spec Kit set authoritative. Add to the next plan a check of test-file size against gdlint limits and a playtest
  question on enemy density.
