# Implementation Plan: Grid Map and Turn-Based Movement

**Branch**: `001-grid-turn-movement` | **Date**: 2026-12-13 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/001-grid-turn-movement/spec.md`

**Note**: This template is filled in by the `/speckit-plan` command; its definition describes the execution workflow.
It is the Fredsstationen override of the Spec Kit 1.5.0 built-in plan template (ported from fin_chart's override:
Design Delta and the project defaults). Merge upstream changes by hand after a Spec Kit upgrade.

## Summary

One hand-made map of floor and wall cells, a player moving one cell per key press, enemies that each step once
toward the player after every spent turn, a visible turn counter, wait and restart, all deterministic. The rules are
five pure GDScript classes under `scripts/core/` (map layout, its parser, game state, the enemy step rule and the
turn engine), tested first with GdUnit4; the map is a data resource under `data/maps/`; a thin demo scene draws
colored squares, maps input actions to engine calls and shows the turn counter through translation keys.

**Game Design Pillar(s)**: 1. Every step is a decision (the world advances only when the player acts); 2. The world
is made of small maps (one complete small map as the first exploration space).

## Technical Context

**Language/Version**: GDScript, Godot 4.7.2

**Primary Dependencies**: Godot engine only; GdUnit4 (already in `addons/`) for tests. No new plugin.

**Storage**: map layout in `data/maps/demo_map.tres` (custom Resource with text rows); no saves (spec 013)

**Testing**: GdUnit4 headless (`tests/core/`, `tests/data/`, `tests/scenes/`); the checks listed in `CLAUDE.md`
(`py -3.15 tools/check.py`)

**Target Platform**: Windows desktop

**Project Type**: game (Godot, single project)

**Performance Goals**: a turn (player action and every enemy step) resolves in well under 1 ms on the demo map
(about 24 x 14 cells, 4 enemies); the screen is redrawn in the same frame as the key press (SC-002: under 0.1 s)

**Constraints**: deterministic: no randomness in the rules, a fixed enemy order and a fixed tie rule; turn-based
only (no real-time movement); placeholder visuals; the map fits the 640 x 360 viewport

**Scale/Scope**: 5 core classes + 1 data resource class, 1 data file, 1 demo scene with 2 node scripts, 6 input
actions, 3 translation keys, 6 test suites; the placeholder `scenes/main.tscn` is replaced as the main scene

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Status |
| --- | --- | --- |
| I. Design First | Spec exists on branch `NNN-slug` (created from an up-to-date `develop`) and names its pillar(s); Design Delta below is complete; design confirmed by the owner before implementation | pass: branch `001-grid-turn-movement` created by the git extension from `develop` at `b75eed1`; pillars 1 and 2; Design Delta below; owner confirmation pending before `/speckit-implement` |
| II. Testability First | Rules live in pure GDScript under `scripts/core/`; every requirement, scenario and success criterion has a planned automated test (GdUnit4 unit or headless scene test); node scripts stay thin; what cannot be automated is listed with the reason; tooling changes in `tools/` have `unittest` tests with fakes; playtests only supplement | pass: see the test map in [research.md](research.md) R7; not automatable: real key delivery to the window (GdUnit4 headless does not transport `InputEvent`s; covered by tests of the input map, the action handler and the input path with `InputEventAction` events and
chosen `delta` steps), the look of the colors and SC-001 "first try without instructions" (playtest), SC-002 felt latency (the redraw happens in the same frame, checked by a scene test; the feel is a playtest) |
| III. Never Weaken Checks | No planned test removal, assertion loosening, lint relaxation, language-check widening or hook bypass | pass: no check changes; the main scene change keeps the translation smoke test |
| IV. Minimal Plugins | Core systems are our own; each new plugin is peripheral, supports Godot 4.7.x, has a redistributable licence and a stated reason | N/A: no new plugin; Godot State Charts is not needed for a single synchronous turn loop (research R5) |
| V. Data-Driven, Reproducible | No hard-coded game values (data in `data/`); systems talk through signals; randomness uses a seeded RNG; save data assigned to its layer | pass: map, starts and enemy order come from `data/maps/demo_map.tres`; the engine emits `state_changed`; no randomness in the rules (the determinism test drives inputs with a seeded `RandomNumberGenerator`); nothing saved; presentation tuning (colors, cell size, key repeat timing) is exported on the scene, not in rules |
| VI. English Files, Keyed Text | All new files English; player-facing text by key with CSV rows in `translations/`; no CJK outside `translations/` | pass: keys `ui.hud.turn`, `ui.demo.keys`, `ui.demo.map_error` with `zh_TW` and `en` rows; map errors for developers are English log messages |

## Design Delta

*GATE: Required. Compare this plan with the current design before Phase 0 and update after Phase 1.*

**Compared documents**: none yet: this is the first spec, so it creates `specs/architecture.md`; the project skeleton
of stage 4 (`project.godot`, `scenes/main.tscn`, `translations/strings.csv`)

| Area | Current design | This plan | Implementation impact |
| --- | --- | --- | --- |
| Systems (`scripts/core/`) | empty | grid map, map parsing, game state, enemy step rule, turn engine | add `map_layout.gd` (`MapLayout`), `map_layout_parser.gd` (`MapLayoutParser`, `MapLayoutParseResult`), `game_state.gd` (`GameState`), `enemy_step.gd` (`EnemyStep`), `turn_engine.gd` (`TurnEngine`), `map_layout_resource.gd` (`MapLayoutResource`, data definition) |
| Scenes and nodes | `scenes/main.tscn`: a centred placeholder label | a playable demo scene becomes the main scene | add `scenes/demo/grid_demo.tscn`, `scripts/nodes/grid_demo.gd` (`GridDemo`: input, HUD, engine owner), `scripts/nodes/map_view.gd` (`MapView`: draws cells and actors); remove `scenes/main.tscn`; `project.godot` `run/main_scene` points to the demo |
| Flows and signals | none | the engine announces every accepted turn and every reset | `TurnEngine.state_changed()`; `GridDemo` redraws `MapView` and the HUD on it |
| Data files (`data/`) | empty | the demo map as data | add `data/maps/demo_map.tres` (`MapLayoutResource`: `rows`); format in [contracts/map-layout-format.md](contracts/map-layout-format.md) |
| Saved data | none | none (runtime state only, lost on exit) | none |
| Translation keys | `ui.common.ok`, `ui.common.cancel`, `ui.common.loading` | turn counter, key help, map error | add `ui.hud.turn` (with `{turn}`), `ui.demo.keys`, `ui.demo.map_error` to `translations/strings.csv`; rows recorded in `assets/AI_CONTENT.md` |
| Input (`project.godot`) | no custom actions | six actions | add `move_up`, `move_down`, `move_left`, `move_right`, `wait_turn`, `restart`; keys in [contracts/input-and-hud.md](contracts/input-and-hud.md) |

**Conflicts with the current design**: none. Removing `scenes/main.tscn` drops only a placeholder; the key
`ui.common.loading` stays in the CSV (the translation smoke test uses `ui.common.ok`).

**`specs/architecture.md` update required**: yes: create it (layers `scripts/core/` and `scripts/nodes/`, the turn
engine and its signal, the map data format, the demo scene).

## Project Structure

### Documentation (this feature)

```text
specs/001-grid-turn-movement/
├── plan.md              # This file
├── research.md          # Phase 0: decisions R1-R7
├── data-model.md        # Phase 1: entities, validation, state transitions
├── quickstart.md        # Phase 1: how to run the tests and the demo
├── contracts/
│   ├── map-layout-format.md   # the map data format and its validation errors
│   ├── turn-engine.md         # the public interface of the core classes
│   └── input-and-hud.md       # input actions, keys, HUD keys
├── checklists/requirements.md
├── tasks.md             # Phase 2 (/speckit-tasks)
├── legacy-design.md     # Constitution "Dual Design Documents"
└── format-comparison.md # Constitution "Dual Design Documents"
```

### Source Code (repository root)

```text
scripts/
├── core/
│   ├── map_layout.gd            # MapLayout: size, walls, starts (read-only after parsing)
│   ├── map_layout_parser.gd     # MapLayoutParser.parse(rows) -> MapLayoutParseResult
│   ├── map_layout_parse_result.gd  # MapLayoutParseResult: layout or errors (one class_name per file)
│   ├── map_layout_resource.gd   # MapLayoutResource (Resource): rows, the data file format
│   ├── game_state.gd            # GameState: player, enemies, turn
│   ├── enemy_step.gd            # EnemyStep.choose(layout, state, index) -> target cell
│   └── turn_engine.gd           # TurnEngine: try_move, wait, reset; signal state_changed
└── nodes/
    ├── grid_demo.gd             # GridDemo: loads the map, owns the engine, input and HUD
    └── map_view.gd              # MapView: draws cells and actors as colored squares
scenes/demo/grid_demo.tscn       # the demo (main scene)
data/maps/demo_map.tres          # the demo map
translations/strings.csv         # + 3 keys
project.godot                    # input actions, main scene
tests/
├── core/
│   ├── map_layout_parser_test.gd
│   ├── game_state_test.gd
│   ├── enemy_step_test.gd
│   └── turn_engine_test.gd
├── data/demo_map_test.gd        # the shipped map parses and is playable
└── scenes/grid_demo_test.gd     # headless scene test: input map, action handler, HUD text
specs/architecture.md            # created by this spec
```

**Structure Decision**: rules in `scripts/core/` (no `Node` in any signature), presentation in `scripts/nodes/` and
`scenes/demo/`, the map in `data/maps/`, tests mirroring the source folders. `scenes/main.tscn` is removed and the
demo becomes the main scene.

## Complexity Tracking

No violations.
