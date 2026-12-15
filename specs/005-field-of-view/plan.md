# Implementation Plan: Field of View

**Branch**: `005-field-of-view` | **Date**: 2026-12-15 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/005-field-of-view/spec.md`

**Note**: This template is filled in by the `/speckit-plan` command; its definition describes the execution workflow.
It is the Fredsstationen override of the Spec Kit 1.5.0 built-in plan template (ported from fin_chart's override:
Design Delta and the project defaults). Merge upstream changes by hand after a Spec Kit upgrade.

## Summary

Field of view for the player and perception for enemies in the world of Spec 003, switched on per world by a new
optional `VisionResource` (null keeps every Spec 002 / 003 rule, research.md R4). One pure, symmetric visibility rule
(`Vision.sees`: a round range, and either of the two Bresenham lines between the cells free of walls and of corner
gaps, R1 to R3) serves both sides:
- the player sees the cells within the player's sight range; the view is recomputed after every turn, crossing and
  restart, and every seen cell is remembered per map until restart. The demo draws visible, remembered (dimmed
  terrain, no enemies) and unknown (dark) cells; selection, cycling, auto-targeting and attacks only find visible
  enemies, so a selected enemy that leaves the view is deselected by the existing `keep_only` call (R8 to R10);
- an enemy chases only when it sees the player at the moment it acts, records the player's cell as its last known
  cell, walks there after losing sight, and forgets the player on arrival or when a step is refused, then walks
  home; this movement rule applies on every map (R6). Before a crossing, every enemy of the departure map checks
  sight of the departure cell; only enemies within the pursuit distance that have a last known cell pursue (R7).

Sight ranges are data: the player's and a default for enemies in `VisionResource`, an optional override per enemy
kind in `CombatantResource.sight_range`, all 1..40 (R5).

**Game Design Pillar(s)**:
- 1. Every step is a decision: unknown cells are a risk to weigh; walls and distance become cover for both sides.
- 2. The world is made of small maps: each map is explored cell by cell and remembered between visits.

## Technical Context

**Language/Version**: GDScript, Godot 4.7.2

**Primary Dependencies**: Godot engine only; GdUnit4 (already in `addons/`) for tests. No new plugin.

**Storage**: new `VisionResource` sub-resource in `data/world/demo_world.tres`; new field `sight_range` on
`CombatantResource` (default 0, no change needed in `data/combat/demo_combat.tres`). No saves (Spec 014); remembered
cells and last known cells are runtime state now, "map state" later.

**Testing**: GdUnit4 headless (`tests/core/`, `tests/data/`, `tests/scenes/`); the checks listed in `CLAUDE.md`
(`py -3.15 tools/check.py`)

**Target Platform**: Windows desktop

**Project Type**: game (Godot, single project)

**Performance Goals**: SC-005: on a 40 x 22 map with walls, 12 enemies, player range 8 and enemy range 6, the median
of 100 turns (after 10 warm-up turns) of view update plus enemy perception is under 5 ms headless (R11). The player
view tests only the bounding square of the range.

**Constraints**:
- Deterministic: no randomness added; the order of combat rolls is unchanged.
- Symmetric visibility for every pair of cells and every range 1..40 (FR-002).
- Worlds without vision data keep every Spec 002 / 003 rule; the Spec 001 demo is untouched.
- Placeholder visuals (colored squares, dimmed and dark colors).

**Scale/Scope**:
- 2 new core classes (`VisionResource`, `Vision`); changed: `WorldResource`, `CombatantResource`, `CombatParser`,
  `WorldParser`, `World`, `MapState`, `WorldState`, `WorldEngine`.
- Changed node scripts: `MapView`, `WorldDemo`; no scene change (no new node).
- 1 changed data file (`demo_world.tres`); no new input action; no new translation key.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Status |
| --- | --- | --- |
| I. Design First | Spec exists on branch `NNN-slug` (created from an up-to-date `develop`) and names its pillar(s); Design Delta below is complete; design confirmed by the owner before implementation | pass: branch `005-field-of-view` created by the git extension from `develop` at `03b2d43`; pillars 1 and 2; expectations review closed after three rounds (C09 closed by the owner); design review closed after three rounds (C06 closed by the owner); Design Delta below; design confirmed by the owner on 2026-12-15 |
| II. Testability First | Rules live in pure GDScript under `scripts/core/`; every requirement, scenario and success criterion has a planned automated test (GdUnit4 unit or headless scene test); node scripts stay thin; what cannot be automated is listed with the reason; tooling changes in `tools/` have `unittest` tests with fakes; playtests only supplement | pass: test map in [research.md](research.md) R12; `Vision` is static and pure; the engine filters selection, so the demo gains one argument; `MapView` exposes `cell_state` and `enemy_drawn` for scene tests. Not automatable: SC-002 ("can pass an enemy by keeping a wall between", a judgment of play, owner playtest) and the look of the dimmed colors |
| III. Never Weaken Checks | No planned test removal, assertion loosening, lint relaxation, language-check widening or hook bypass | pass: no existing suite is edited except additions: `tests/data/demo_world_test.gd` gains vision checks; Spec 002 / 003 fixtures have no vision data and keep their rules (R4); new optional arguments have defaults, so existing calls are unchanged |
| IV. Minimal Plugins | Core systems are our own; each new plugin is peripheral, supports Godot 4.7.x, has a redistributable licence and a stated reason | N/A: no new plugin; field of view is a core rule |
| V. Data-Driven, Reproducible | No hard-coded game values (data in `data/`); systems talk through signals; randomness uses a seeded RNG; save data assigned to its layer | pass: sight ranges are data; the range bound 40 is the existing map size limit, not a game value; the fog colors are `MapView` exports (presentation). `state_changed` stays the only signal. No randomness. Saves: `seen` and `last_known` are "map state", `visible` derived runtime state (noted for Spec 014) |
| VI. English Files, Keyed Text | All new files English; player-facing text by key with CSV rows in `translations/`; no CJK outside `translations/` | pass: no new player-facing text; data errors are English log messages |

Re-check after Phase 1: unchanged. The design adds no plugin, no hard-coded game value and no node dependency in
`scripts/core/`.

## Design Delta

*GATE: Required. Compare this plan with the current design before Phase 0 and update after Phase 1.*

**Compared documents**: `specs/architecture.md`; `specs/003-turn-based-combat/` (`data-model.md`,
`contracts/combat-engine.md`, `contracts/combat-format.md`, `contracts/input-and-hud.md`); `specs/002-linked-maps/`
(`data-model.md`, `contracts/world-engine.md`, `contracts/world-format.md`)

| Area | Current design | This plan | Implementation impact |
| --- | --- | --- | --- |
| Systems (`scripts/core/`) | The whole map is known; current-map enemies always chase, other maps' enemies walk home; pursuit by distance to the edge; selection over every enemy of the current map | With vision data: symmetric visibility, player view and per-map memory, enemy perception with a last known cell on every map, departure sight check before pursuit, selection and attacks only on visible enemies | **Add**: `vision_resource.gd` (`VisionResource`), `vision.gd` (`Vision`). **Change**: `WorldResource` (+ `vision`), `CombatantResource` (+ `sight_range`), `CombatParser` (message V3), `WorldParser` (V1, V2; fills `World` vision fields), `World` (+ `has_vision`, `player_sight`, `enemy_sight`, `sight_of_kind`), `MapState` (+ `last_known`, `seen`; `add` gains an optional argument), `WorldState` (+ `has_vision`, `visible`), `WorldEngine` (view update, perception, departure check, filtered queries, `cell_states`, `is_visible`). **Unchanged**: `EnemyStep`, `Combat`, `Targeting`, `Pursuer`, `TurnEngine`, `GameState` |
| Scenes and nodes | `MapView` draws every cell and enemy; `WorldDemo` passes the state, kinds and selection | Fog drawing; the demo passes the cell states | **Change**: `map_view.gd` (+ `cell_states` argument, `unknown_color`, `remembered_dim`, `cell_state`, `enemy_drawn`), `world_demo.gd` (passes `cell_states()`). **Unchanged**: every `.tscn`, `TurnInput`, `GridDemo` |
| Flows and signals | `state_changed` once per turn after arrivals | Same; the view is updated just before it | no new signal |
| Data files (`data/`) | world with combat data | + vision data | **Change**: `data/world/demo_world.tres` (+ `VisionResource` sub-resource: 8 / 6, enemy range lowered to 4 after the playtest). `demo_combat.tres` unchanged (kinds use the default 0) |
| Saved data | none | none (runtime only) | none now. For Spec 014: `MapState.seen` and `MapState.last_known` are "map state"; `WorldState.visible` is recomputed |
| Translation keys | Spec 003 keys | none added | none |
| Input (`project.godot`) | eleven actions | unchanged | none |

**Conflicts with the current design**: two, justified.
- `architecture.md` "World engine": "the current map's enemies chase the player, the others walk one cell toward
  home". In a world with vision, current-map enemies chase only when they see the player, and every enemy with a
  last known cell walks there before home. Worlds without vision keep the old rule (R4), so Spec 002 / 003 behavior
  and tests are unchanged.
- "Pursuit: enemies within `pursuit_distance` ... become pursuers". With vision, only those with a last known cell
  after the departure check pursue (owner decision Q2).

**`specs/architecture.md` update required**: yes:
- Layers diagram (`Vision`, `VisionResource`).
- A new section "Field of view (Spec 005)": the visibility rule, view and memory, perception and the last known
  cell, the departure check, filtered selection.
- "World engine (Spec 002)": the two conflicts above, marked as vision-only.
- "Combat data format": `sight_range`; a new "Vision data format" paragraph.
- "Scenes": fog drawing in `MapView`. "Saved data": `seen` and `last_known`.

## Project Structure

### Documentation (this feature)

```text
specs/005-field-of-view/
├── plan.md                    # this file
├── research.md                # R1-R12
├── data-model.md              # VisionResource, Vision, state additions, enemy state diagram
├── quickstart.md
├── contracts/
│   ├── vision-format.md       # data fields and messages V1-V3
│   ├── vision-engine.md       # Vision, WorldEngine turn order and queries with vision
│   └── view-and-input.md      # MapView fog drawing, WorldDemo, selection
├── checklists/requirements.md
├── tasks.md                   # /speckit-tasks
├── legacy-design.md
└── format-comparison.md
```

### Source Code (repository root)

```text
scripts/core/
├── vision_resource.gd         # new
├── vision.gd                  # new (symmetric visibility, visible cells)
├── world_resource.gd          # + vision
├── combatant_resource.gd      # + sight_range
├── combat_parser.gd           # V3
├── world_parser.gd, world.gd  # V1, V2; vision fields
├── map_state.gd, world_state.gd  # last_known, seen, visible
└── world_engine.gd            # view update, perception, departure check, filtered queries
scripts/nodes/
├── map_view.gd                # fog drawing, accessors
└── world_demo.gd              # passes cell_states()
data/world/demo_world.tres     # + VisionResource
tests/
├── core/
│   ├── vision_fixtures.gd     # new (builders; not a suite)
│   ├── vision_test.gd         # new (range, walls, corners, edges)
│   ├── vision_symmetry_test.gd       # new (SC-001)
│   ├── vision_performance_test.gd    # new (SC-005)
│   ├── world_vision_parser_test.gd   # new (V1-V3)
│   ├── world_vision_test.gd          # new (view, memory, restart)
│   ├── world_vision_select_test.gd   # new (filtered queries, attack refusal)
│   ├── world_perception_test.gd      # new (chase, last known cell, forgetting)
│   ├── world_vision_pursuit_test.gd  # new (departure check, eligibility)
│   ├── world_vision_data_test.gd     # new (SC-006)
│   └── world_vision_replay_test.gd   # new (SC-003, SC-004)
├── data/demo_world_test.gd    # + vision data checks
└── scenes/world_demo_vision_test.gd  # new (fog states, drawn enemies, deselect)
specs/architecture.md          # updated
```

**Structure Decision**: rules in `scripts/core/` (pure, tested first); `MapView` only maps cell states to colors.
Suites split by topic from the start (gdlint allows at most 20 public methods per file).

## Complexity Tracking

No constitution violation.
