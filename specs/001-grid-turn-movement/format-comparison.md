# Format Comparison: Grid Map and Turn-Based Movement

- Feature: `specs/001-grid-turn-movement/`
- Spec Kit documents: `spec.md`, `plan.md`, `research.md`, `data-model.md`, `contracts/`, `tasks.md`
- Legacy document: `legacy-design.md`
- Required by the Constitution "Dual Design Documents" (every feature)

> Written after both formats are complete and before `/speckit-implement`; the "Implementation Scope" actual column
> and the Verdict are filled in after implementation.

## Requirements

| Item | Spec Kit | Legacy | Note |
| --- | --- | --- | --- |
| Map of floor and wall cells from data | found | found | |
| Four-direction movement, arrows and WASD | found | found | |
| Walls, edge and actors block; blocked move costs no turn | found | found | |
| Wait a turn | found (Space or period) | found (keys not named) | Spec Kit names the keys |
| Enemies step toward the player in fixed order | found (reading order, exact tie rule) | found (tie rule loose) | Spec Kit exact enough to test |
| Turn counter | found | found | |
| Restart | found (R) | found | |
| Invalid map shows an error | found (error table, 7 cases) | found (no cases listed) | Spec Kit more complete |
| Map size limit | found (40 x 22) | open item | Legacy left it open |
| Held-key repeat timing | found (0.25 s / 0.12 s) | found (no numbers) | |
| Determinism | found (200-action replay) | found (long sequence twice) | |
| Invariant check after each turn | found | missing | Spec Kit only |

## Decisions

| Decision | Spec Kit choice | Legacy choice | Differs? | Note |
| --- | --- | --- | --- | --- |
| Where rules live | `scripts/core/`, no nodes | same | no | |
| Map model | `MapLayout` (static) separate from `GameState` (positions, turn) | one `World` holding grid, actors and turn | yes | Spec Kit separation makes restart and state comparison simpler |
| Actors | player and enemies as separate fields | `Actor` records with a kind in one list | yes | Legacy list scales better to more actor kinds |
| Enemy step rule | `EnemyStep` static function | `ChaseRule` class | names only | same rule |
| Turn driver | `TurnEngine` with `try_move` / `wait` / `reset` | `TurnSystem` with `act(action, direction)` / `restart` | shape | |
| Map data format | `.tres` with rows of characters | same | no | |
| Drawing | `_draw` with colored rects | same | no | |
| Commands / replay log | not used | considered (Option C), postponed | no | both postpone |

Alternatives considered: Spec Kit: 7 research decisions in `research.md`, each with alternatives; Legacy: 3 options
(nodes as actors, model plus view, commands).

## Implementation Scope

| File / class / scene | Predicted by Spec Kit | Predicted by legacy | Actually changed |
| --- | --- | --- | --- |
| `scripts/core/map_layout.gd` / `World` | yes | yes | yes |
| `scripts/core/map_layout_parser.gd` / `MapLoader` | yes | yes | yes |
| `scripts/core/map_layout_parse_result.gd` | no (planned inside the parser file) | no (`LoadResult` not placed) | yes: GDScript allows one `class_name` per file |
| `scripts/core/game_state.gd` | yes | no (in `World`) | yes |
| `scripts/core/enemy_step.gd` / `ChaseRule` | yes | yes | yes |
| `scripts/core/turn_engine.gd` / `TurnSystem` | yes | yes | yes |
| `scripts/core/map_layout_resource.gd` | yes | not named | yes |
| `scenes/demo/grid_demo.tscn`, `scripts/nodes/grid_demo.gd` | yes | yes | yes |
| `scripts/nodes/map_view.gd` / `WorldView` | yes | yes | yes |
| `data/maps/demo_map.tres` | yes | yes | yes |
| `project.godot` (input, main scene) | yes | yes | yes |
| `scenes/main.tscn` removed | yes | yes | yes |
| `translations/strings.csv`, `assets/AI_CONTENT.md` | yes | CSV only | yes |
| `specs/architecture.md` | yes | no | yes |
| `tests/core/*` (4 suites), `tests/data/demo_map_test.gd`, `tests/scenes/grid_demo_test.gd` | yes (names and cases) | yes (cases, no file names) | yes |
| `tools/tests/test_check.py` (find git's `sh` when PATH has none) | no | no | yes: a pre-existing tool-test problem found while running the checks in PowerShell, fixed on the owner's request |

Diagrams: the legacy flow diagram shows the whole key-press path (restart, wait, reject) on one page; the Spec Kit
documents describe it in prose across `data-model.md` and `contracts/`. Neither format drew the input path (pending
action per frame, key repeat), which `/speckit-analyze` found untested and the contract then defined.

## Effort

- Time or size of each format: Spec Kit design documents (plan, research, data model, contracts, quickstart) about
  470 lines plus 290 lines of tasks; legacy document about 180 lines. Both written in the same session; the legacy
  document took roughly a third of the time.
- Issues found by `/speckit-analyze` that the legacy document also / did not catch: the analysis found two untested
  edge cases of the input path (two keys in one frame, held-key repeat), a public `reset()` tested only in a later
  story, the enemy count disagreeing between plan and tasks, the test-suite count and an unnamed `walls` field. The
  legacy document caught none of them: it names no keys, timing or counts, so it had nothing to disagree with.

## Verdict

- Which document predicted the implementation better, and why: Spec Kit. Its file list matched the implementation
  except for one file split forced by GDScript, its contracts fixed the error messages, keys and timings the tests
  assert, and its test map (research R7) made every requirement traceable to a test.
- What the other format caught that this one missed: the legacy document's single flow diagram was the clearest
  picture of a turn, and its `Actor` list with a kind is the shape later specs (more actor kinds, combat) will likely
  need; the Spec Kit design keeps the player and the enemies in separate fields. Neither format predicted that the
  greedy enemy step looks "stuck" behind walls in play (both deferred pathfinding on purpose); the playtest found it.
- Recommendation: keep both. Add to the plan template a line asking which flows get a diagram, since the prose-only
  flow was the one weak spot of the Spec Kit documents here.
