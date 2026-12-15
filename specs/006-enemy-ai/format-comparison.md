# Format Comparison: Enemy AI

- Feature: `specs/006-enemy-ai/`
- Spec Kit documents: `spec.md`, `plan.md`, `research.md`, `data-model.md`, `tasks.md`
- Legacy document: `legacy-design.md`
- Required by the Constitution "Dual Design Documents" (every feature)

> Written after both formats are complete and before `/speckit-implement`; the "Implementation Scope" actual column
> and the Verdict are filled in after implementation.

## Requirements

| Item | Spec Kit | Legacy | Note |
| --- | --- | --- | --- |
| Shortest way with a fixed tie-break (FR-001) | found (R2: greedy step first) | found (no tie-break order) | Spec Kit fixes the order that keeps old tests |
| Refused step and occupied home (FR-002) | found (R3) | partial ("forget when stuck") | |
| Wandering, pause, current cell excluded (FR-004) | found (R6) | found (no exact timing) | |
| Initiative and provocation by rolled attacks (FR-006) | found (R8) | found | |
| Flee-minded independent of sight; cornered rule (FR-007) | found (R5, R9) | found (flow diagram) | |
| Data validation B1-B14 (FR-008) | found (contract) | partial ("messages per value") | |
| Separate seeded generator (FR-009) | found (R7) | found | |
| Behavior state reporting (FR-011) | found (data model, queries) | partial (runtime state only) | |
| Existing assertions that change (Constitution III) | found (R13, exact list) | found (general statement) | |
| Performance (SC-004) | found (R4, R15) | found | |

## Decisions

| Decision | Spec Kit choice | Legacy choice | Differs? | Note |
| --- | --- | --- | --- | --- |
| LimboAI or own code | own code (R1) | own code (Option B) | no | |
| Pathfinding algorithm | BFS from the goal, early exit | BFS / Dijkstra map | slightly | legacy borrows one player map, as R4 does |
| Flee step | farthest neighbor on the player field | step away (same) | no | |
| Where enemy actions live | new `EnemyTurn` | new enemy-action class | no | |
| Behavior data location | `BehaviorResource` on the world, fields on kinds | same | no | |
| Peaceful marker in the demo | smaller square | smaller square | no | |

Alternatives considered: Spec Kit: 16 decisions with alternatives in research.md vs Legacy: 3 options.

## Implementation Scope

| File / class / scene | Predicted by Spec Kit | Predicted by legacy | Actually changed |
| --- | --- | --- | --- |
| `scripts/core/path_step.gd` | yes | yes | yes |
| `scripts/core/enemy_turn.gd` | yes | yes | yes |
| `scripts/core/enemy_behavior.gd` | yes | yes | yes |
| `scripts/core/behavior_parser.gd`, `behavior_parse_result.gd` | yes | yes (parser only) | yes |
| `scripts/core/behavior_resource.gd`, `personality_resource.gd` | yes | yes | yes |
| `scripts/core/world_engine.gd`, `world_state.gd`, `map_state.gd`, `pursuer.gd` | yes | yes | yes |
| `scripts/core/world_parser.gd`, `world.gd`, `world_resource.gd`, `combatant_resource.gd` | yes | yes | yes |
| `scripts/nodes/map_view.gd`, `world_demo.gd` | yes | yes | yes |
| `data/world/demo_world.tres`, `data/combat/demo_combat.tres`, `woods.tres`, `marsh.tres` | yes | yes | yes |
| `translations/` (one key) | yes | yes (open item) | yes |
| `specs/architecture.md`, `docs/TOOLS.md` | yes | no | yes |

Diagrams: the legacy flow diagram shows the order of checks of one enemy action in one picture; the Spec Kit
documents give it as pseudocode in data-model.md and a table in the engine contract.

## Effort

- Before the decision log, the five Spec Kit files had about 1,250 nonblank lines versus 149 in the legacy file.
- No separate analyze finding is recorded here. Design review tightened the timing workload and fatal-turn
  mode coverage. The legacy test outline mentions timing and replay without specifying those checks.

## Verdict

Spec Kit predicted the parser result, documentation changes and assertion updates more precisely.
Neither outline predicted the cost of searching a whole map for a small wander radius. SC-004 exposed it.
The legacy diagram puts the order of perception, flight and idle decisions in one place. Keep that diagram
for review and use the contracts for reproducible tests and exact data limits.

The late Spec 001 test cleanup affects only turn_engine_test.gd. The addendum specifies the shutdown
checks and the decision log explains why the callback must observe multiple emissions.
