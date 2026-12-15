# Quickstart: Enemy AI

Spec: [spec.md](spec.md). Contracts: [behavior-format](contracts/behavior-format.md),
[behavior-engine](contracts/behavior-engine.md), [view](contracts/view.md).

## Prerequisites

- Branch `006-enemy-ai`, project imported (`& $env:GODOT_BIN --headless --import`).
- Pinned tools installed (`py -3.15 tools/check.py --only versions` passes).

## Automated validation

```powershell
py -3.15 tools/run_gdunit.py          # every GdUnit4 suite, including the new behavior suites
py -3.15 tools/check.py               # the full check (every item)
py -3.15 tools/assertion_report.py    # lists the approved assertion changes of research.md R13
```

Expected: every item passes; the assertion report shows only the changes listed in research.md R13 (approved by the
owner) plus additions.

| Check | Suite | Covers |
| --- | --- | --- |
| Shortest ways, tie-break, unreachable goals | `tests/core/path_step_test.gd`, `path_step_exhaustive_test.gd` | US1, FR-001, FR-002, SC-001 |
| Behavior data and messages B1-B14 | `tests/core/behavior_parser_test.gd`, `world_behavior_data_test.gd` | US5, FR-005, FR-008, SC-006 |
| Wandering, pauses, seeds | `tests/core/world_wander_test.gd` | US2, FR-004, FR-009 |
| Initiative and provocation | `tests/core/world_initiative_test.gd` | US3, FR-006 |
| Fleeing and the cornered rule | `tests/core/world_flee_test.gd` | US4, FR-007 |
| Chasing and searching by the shortest way | `tests/core/world_path_chase_test.gd` | US1, FR-003 |
| Pursuit and the departure check | `tests/core/world_behavior_pursuit_test.gd` | US3.7, US4.4 |
| Behavior state reporting | `tests/core/world_behavior_state_test.gd` | FR-011 |
| Replay and invariants | `tests/core/world_behavior_replay_test.gd` | SC-002, SC-003 |
| Timing | `tests/core/world_behavior_performance_test.gd` | SC-004 |
| Demo data | `tests/data/demo_world_test.gd` | R14 |
| Peaceful drawing | `tests/scenes/world_demo_behavior_test.gd` | FR-011 (view) |

## Playtest (SC-005, owner)

Run the main scene (`scenes/demo/world_demo.tscn`, F5 in VS Code). Peaceful enemies are drawn smaller.

1. **Around a wall**: on the station map, let a raider (red, `E`) see you, then step behind the wall block in row 4;
   it walks around the wall to where it last saw you instead of stopping at the wall.
2. **Wandering**: stand still for a few turns where a raider is visible but beyond its sight; it moves between cells
   near its start and pauses.
3. **Medium initiative**: on the woods map, walk next to the scavenger (`S`, small square); it keeps wandering.
   Attack it once (hit or miss): it becomes hostile (full size) and, being timid, flees while it sees you.
4. **Cornered**: chase the scavenger into a dead end; when it cannot get farther away and you stand next to it, it
   attacks.
5. **Low initiative**: on the ruins map, the brute (`B`, small square) stays in its room. Attack it: it becomes hostile
   and fights; it never flees.
6. **Wounded flight**: wound a raider to 40 % of its health or below (2 of 6); while it sees you it runs away, and it
   does not follow you across a map edge.
7. **Restart** (R): every peaceful enemy is small again and every enemy is back at its start.

## Demo map edits (R14)

- `data/maps/world/woods.tres`: one `S` at (8, 7), in the open area left of the wall column.
- `data/maps/world/marsh.tres`: the raider at (10, 3) became an `S` (owner decision 2026-12-15: marsh keeps three enemy starts, the limit of `tests/data/demo_world_test.gd`); to try the cornered rule, chase it into a corner of the map.

Cells chosen in T038.
