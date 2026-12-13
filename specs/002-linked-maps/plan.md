# Implementation Plan: Joined Maps and Switching

**Branch**: `002-linked-maps` | **Date**: 2026-12-13 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/002-linked-maps/spec.md`

**Note**: This template is filled in by the `/speckit-plan` command; its definition describes the execution workflow.
It is the Fredsstationen override of the Spec Kit 1.5.0 built-in plan template (ported from fin_chart's override:
Design Delta and the project defaults). Merge upstream changes by hand after a Spec Kit upgrade.

## Summary

A world of same-size maps on a world grid. Moving off an edge enters the neighboring map on the facing cell and
spends one turn. Enemies within 6 cells of the crossed edge pursue, one cell per turn with the crossing as a step,
and join the new map. Enemies left behind walk home one cell per turn while the player is away. Restart and
determinism cover the whole world, and the world data is validated.

The rules are new pure classes in `scripts/core/`, tested first:
- world data definitions and their parser;
- the static world;
- map states, pursuers and the world state;
- `WorldEngine`, next to the unchanged `TurnEngine`.

`EnemyStep` gains `step_toward`, shared by chasing and walking home. The demo world is four map files plus one world
file under `data/`, and a new main scene `world_demo.tscn` reuses `MapView`. The input path moves into a shared
`TurnInput` helper. Map editing tools (LDtk, Tiled + YATI, TileMapLayer) are only evaluated (research R8).

**Game Design Pillar(s)**:
- 2. The world is made of small maps: the open world of joined small maps.
- 1. Every step is a decision: crossing costs a turn, and pursuit makes the moment of crossing a choice.
- 3. Repeatable adventures, irreversible progress: per-map state is the base of Spec 008 respawn and the "map state"
  save layer of Spec 013.

## Technical Context

**Language/Version**: GDScript, Godot 4.7.2

**Primary Dependencies**: Godot engine only; GdUnit4 (already in `addons/`) for tests. No new plugin (map tools only
evaluated, R8).

**Storage**: `data/world/demo_world.tres` (`WorldResource`) and `data/maps/world/{station,woods,marsh,ruins}.tres`
(`MapLayoutResource`); no saves (Spec 013); world state is runtime only.

**Testing**: GdUnit4 headless (`tests/core/`, `tests/data/`, `tests/scenes/`); the checks listed in `CLAUDE.md`
(`py -3.15 tools/check.py`)

**Target Platform**: Windows desktop

**Project Type**: game (Godot, single project)

**Performance Goals**: a turn (player action, every map's enemies, arrivals) resolves in well under 1 ms in the demo
world (4 maps of 24 x 14, about 16 enemies). A crossing is drawn in the same frame as the key press (SC-002: under
0.1 s).

**Constraints**:
- Deterministic: no randomness in the rules; fixed processing order (maps in world order, enemies in turn order,
  pursuers by due turn then creation order).
- Turn-based only.
- Placeholder visuals.
- Every map is 24 x 14, fits the 640 x 360 viewport and is centered once.

**Scale/Scope**:
- 10 new core classes, 2 changed (`MapLayoutParser`, `MapLayout`) and 1 extended (`EnemyStep`).
- 1 new node helper (`TurnInput`), 1 new node script (`WorldDemo`), 1 changed (`GridDemo`).
- 1 new scene; 5 data files; 4 translation keys.
- 4 new test suites, 3 extended; the main scene changes.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Status |
| --- | --- | --- |
| I. Design First | Spec exists on branch `NNN-slug` (created from an up-to-date `develop`) and names its pillar(s); Design Delta below is complete; design confirmed by the owner before implementation | pass: branch `002-linked-maps` created by the git extension from `develop` at `2b25dad`; pillars 2, 1 and 3; Design Delta below; owner confirmation pending before `/speckit-implement` |
| II. Testability First | Rules live in pure GDScript under `scripts/core/`; every requirement, scenario and success criterion has a planned automated test (GdUnit4 unit or headless scene test); node scripts stay thin; what cannot be automated is listed with the reason; tooling changes in `tools/` have `unittest` tests with fakes; playtests only supplement | pass: test map in [research.md](research.md) R9. Not automatable: SC-001 "first try without instructions" (playtest); SC-002 felt latency (the same-frame redraw is checked by a scene test, the feel is a playtest); the look of the colors |
| III. Never Weaken Checks | No planned test removal, assertion loosening, lint relaxation, language-check widening or hook bypass | pass: no Spec 001 test is removed or edited. Changed signatures use default arguments, and the `GridDemo` refactor must pass its existing scene tests unchanged. The main scene change keeps the headless smoke run |
| IV. Minimal Plugins | Core systems are our own; each new plugin is peripheral, supports Godot 4.7.x, has a redistributable licence and a stated reason | N/A: no new plugin. Map switching is a core system and is written here; the map tool importers are only evaluated (R8), and adopting one is a later spec that must pass this gate |
| V. Data-Driven, Reproducible | No hard-coded game values (data in `data/`); systems talk through signals; randomness uses a seeded RNG; save data assigned to its layer | pass: maps, placement, starts and `pursuit_distance` are data. `WorldEngine` emits `state_changed`. No randomness in the rules (the replay test uses a seeded RNG for its inputs). Nothing saved; `MapState` is the future "map state" layer and `WorldState.current_map` / `player` / `turn` the runtime layer (noted for Spec 013) |
| VI. English Files, Keyed Text | All new files English; player-facing text by key with CSV rows in `translations/`; no CJK outside `translations/` | pass: map names by key (`map.demo.*.name`) with `zh_TW` and `en` rows; world errors are English log messages; the existing HUD keys are reused |

Re-check after Phase 1: unchanged. The design adds no plugin, no hard-coded value and no node dependency in
`scripts/core/`.

## Design Delta

*GATE: Required. Compare this plan with the current design before Phase 0 and update after Phase 1.*

**Compared documents**: `specs/architecture.md`; `specs/001-grid-turn-movement/` (`data-model.md`,
`contracts/turn-engine.md`, `contracts/map-layout-format.md`, `contracts/input-and-hud.md`)

| Area | Current design | This plan | Implementation impact |
| --- | --- | --- | --- |
| Systems (`scripts/core/`) | One map: `MapLayout`, `MapLayoutParser`, `GameState`, `EnemyStep.choose`, `TurnEngine` | A world of maps with pursuit and walk home, beside the single-map engine | **Add**: `world_resource.gd` (`WorldResource`), `world_map_resource.gd` (`WorldMapResource`), `world_parser.gd` (`WorldParser`), `world_parse_result.gd` (`WorldParseResult`), `world_map.gd` (`WorldMap`), `world.gd` (`World`), `map_state.gd` (`MapState`), `pursuer.gd` (`Pursuer`), `world_state.gd` (`WorldState`), `world_engine.gd` (`WorldEngine`). **Change**: `MapLayoutParser.parse` (+ `require_player = true`), `MapLayout` (+ `has_player_start`), `EnemyStep` (+ `step_toward`; `choose` delegates to it). **Unchanged**: `TurnEngine`, `GameState` |
| Scenes and nodes | `grid_demo.tscn` is the main scene; `GridDemo` holds the input path | `world_demo.tscn` is the main scene; the input path is shared | **Add**: `scenes/demo/world_demo.tscn`, `scripts/nodes/world_demo.gd` (`WorldDemo`), `scripts/nodes/turn_input.gd` (`TurnInput`). **Change**: `GridDemo` delegates input to `TurnInput`; `project.godot` `run/main_scene`. **Unchanged**: `MapView` (draws `WorldState.current_view()`), `grid_demo.tscn` |
| Flows and signals | `TurnEngine.state_changed` → `GridDemo` redraws | Same pattern for the world | `WorldEngine.state_changed` → `WorldDemo` redraws the map view and updates the turn and map name labels; crossing is a turn like any other (no extra signal) |
| Data files (`data/`) | `data/maps/demo_map.tres` | A world file and four map files | **Add**: `data/world/demo_world.tres`, `data/maps/world/station.tres`, `woods.tres`, `marsh.tres`, `ruins.tres`; format in [contracts/world-format.md](contracts/world-format.md). `demo_map.tres` stays for the Spec 001 demo |
| Saved data | none | none (runtime only) | none now. For Spec 013: `MapState` (+ pursuers) is the "map state" layer, the player's map, cell and turn are runtime state |
| Translation keys | `ui.hud.turn`, `ui.demo.keys`, `ui.demo.map_error`, `ui.common.*` | Map names | **Add**: `map.demo.station.name`, `map.demo.woods.name`, `map.demo.marsh.name`, `map.demo.ruins.name`; rows in `assets/AI_CONTENT.md`. Existing keys reused (the world error reuses `ui.demo.map_error`) |
| Input (`project.godot`) | six actions | unchanged | none |

**Conflicts with the current design**: none. `architecture.md` says "the turn order is the reading order of the map".
This stays true per map; pursuers that join a map are appended after its existing enemies, so the order is
"reading order, then arrival order".

**`specs/architecture.md` update required**: yes:
- Layers diagram (world classes).
- A new section "World engine (Spec 002)": world grid, a turn over every map, pursuit, walk home.
- "Map data format": the world file.
- "Scenes": `world_demo.tscn` as the main scene; `grid_demo.tscn` kept.
- Input path: `TurnInput`.
- Turn order wording.

## Project Structure

### Documentation (this feature)

```text
specs/002-linked-maps/
├── plan.md              # This file
├── research.md          # Phase 0: decisions R1-R7, map tool evaluation R8, test map R9
├── data-model.md        # Phase 1: entities, validation, the world turn
├── quickstart.md        # Phase 1: how to run the tests, the smoke run and the playtest
├── contracts/
│   ├── world-format.md        # world data format and its messages
│   ├── world-engine.md        # the public interface of the new and changed core classes
│   └── input-and-hud.md       # TurnInput, HUD, new keys, demo world
├── checklists/requirements.md
├── tasks.md             # Phase 2 (/speckit-tasks)
├── legacy-design.md     # Constitution "Dual Design Documents"
└── format-comparison.md # Constitution "Dual Design Documents"
```

### Source Code (repository root)

```text
scripts/
├── core/
│   ├── map_layout.gd              # + has_player_start
│   ├── map_layout_parser.gd       # + require_player
│   ├── enemy_step.gd              # + step_toward
│   ├── world_resource.gd          # WorldResource (data definition)
│   ├── world_map_resource.gd      # WorldMapResource (data definition)
│   ├── world_parser.gd            # WorldParser.parse(resource) -> WorldParseResult
│   ├── world_parse_result.gd      # WorldParseResult: world or errors, warnings
│   ├── world_map.gd               # WorldMap: id, name key, grid cell, layout
│   ├── world.gd                   # World: maps, size, pursuit distance, neighbors, entry cells
│   ├── map_state.gd               # MapState: enemies and homes of one map
│   ├── pursuer.gd                 # Pursuer: target map, cell, due turn, order
│   ├── world_state.gd             # WorldState: current map, player, turn, map states, transit
│   └── world_engine.gd            # WorldEngine: try_move, wait, reset; signal state_changed
└── nodes/
    ├── turn_input.gd              # TurnInput: shared input path (pending action, repeat)
    ├── grid_demo.gd               # uses TurnInput
    └── world_demo.gd              # WorldDemo: loads the world, owns the engine, HUD
scenes/demo/world_demo.tscn        # main scene
data/world/demo_world.tres
data/maps/world/{station,woods,marsh,ruins}.tres
translations/strings.csv           # + 4 keys
assets/AI_CONTENT.md               # + 1 row
project.godot                      # main scene
tests/
├── core/
│   ├── map_layout_parser_test.gd  # + require_player cases
│   ├── enemy_step_test.gd         # + step_toward cases
│   ├── world_fixtures.gd          # new (world builders shared by the world tests; not a suite)
│   ├── world_test.gd              # new (World queries)
│   ├── world_parser_test.gd       # new (one test per message)
│   ├── world_state_test.gd        # new
│   ├── world_engine_test.gd       # new (crossing, one-map parity)
│   ├── world_pursuit_test.gd      # new (pursuit)
│   ├── world_walk_home_test.gd    # new (walk home)
│   └── world_replay_test.gd       # new (reset, seeded replay with the invariants)
├── data/demo_world_test.gd        # new
└── scenes/
    ├── grid_demo_test.gd          # unchanged, must pass after the TurnInput refactor
    ├── turn_input_test.gd         # new
    └── world_demo_test.gd         # new
specs/architecture.md              # updated
```

**Structure Decision**: rules in `scripts/core/`, presentation in `scripts/nodes/` and `scenes/demo/`, data in
`data/world/` and `data/maps/world/`, tests mirroring the source folders (the world engine tests split by topic, gdlint allowing at most 20
public methods per file). The Spec 001 demo stays as a second scene.

## Complexity Tracking

No violations.
