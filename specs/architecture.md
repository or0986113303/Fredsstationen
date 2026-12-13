# Architecture

The current design of `develop`. Every plan's Design Delta compares against this document, and a feature that changes
what it describes updates it before merging (constitution, "Design First"). Created by Spec 001, updated by Spec 002.

## Layers

| Layer | Folder | Rules |
| --- | --- | --- |
| Rules | `scripts/core/` | Pure GDScript (`RefCounted` or static), no `Node` in any signature, unit-tested headless with GdUnit4 (`tests/core/`) |
| Data definitions | `scripts/core/*_resource.gd` | `Resource` classes that define the data file formats; read only by the rules that parse them |
| Data | `data/` | `.tres` files of those resources (`tests/data/` checks the shipped files) |
| Presentation and input | `scripts/nodes/`, `scenes/` | Thin node scripts: turn input actions into rule calls, draw state, show text by key; covered by headless scene tests (`tests/scenes/`) |
| Text | `translations/` | Key-based CSV (`zh_TW`, `en`, `_source_hash`); code and scenes use keys only |

```mermaid
flowchart TB
  subgraph data["data/"]
    M["maps/demo_map.tres (MapLayoutResource)"]
    W["world/demo_world.tres (WorldResource + WorldMapResource)"]
    WM["maps/world/*.tres (MapLayoutResource)"]
    W --> WM
  end
  subgraph core["scripts/core"]
    P["MapLayoutParser"] --> L["MapLayout"]
    T["TurnEngine"] --> S["GameState"]
    T --> L
    T --> E["EnemyStep"]
    WP["WorldParser"] --> WO["World (WorldMap, MapLayout)"]
    WP --> P
    WE["WorldEngine"] --> WS["WorldState (MapState, Pursuer)"]
    WE --> WO
    WE --> E
  end
  subgraph nodes["scenes/demo + scripts/nodes"]
    D["GridDemo"] --> V["MapView (_draw)"]
    WD["WorldDemo (HUD with map name)"] --> V
    D --> I["TurnInput"]
    WD --> I
  end
  M --> P
  W --> WP
  D -- "try_move / wait / reset" --> T
  T -- "signal state_changed" --> D
  WD -- "try_move / wait / reset" --> WE
  WE -- "signal state_changed" --> WD
```

## Turn engine (Spec 001)

- `TurnEngine` holds one `MapLayout` (static: size, walls, start cells) and the current `GameState` (player cell,
  enemy cells, turn count).
- A turn is one synchronous call: `try_move(direction)` or `wait()` applies the player's action, then every enemy acts
  once in turn order (`EnemyStep.choose`, each seeing the cells already taken by earlier enemies), then the count goes
  up and `state_changed` is emitted once. A refused move changes nothing and emits nothing. `reset()` returns to the
  start and emits `state_changed`.
- Enemy rule: one step toward a target along the axis with the larger distance (horizontal on a tie), the other
  axis as fallback, otherwise stay (`EnemyStep.step_toward`; `choose` is the step toward the player). No pathfinding:
  enemies stop behind walls (pathfinding is Spec 005).
- Deterministic: no randomness in the rules. The turn order of a map is the reading order of its start cells, then
  the order in which pursuers joined it.
- No state machine yet: Godot State Charts (installed) comes in when turns get phases (animations, combat).

## World engine (Spec 002)

- A world is a set of maps of one size on a world grid (`World`, built by `WorldParser`); maps are neighbors when
  their grid cells touch. Moving off an edge enters the neighbor on the facing cell (same row or column) and spends a
  turn; no neighbor or a wall on the facing cell refuses the move. An enemy on the facing cell moves the arrival to
  the nearest free cell of the same opening (`World.arrival_cell`); a full opening refuses the move.
- `WorldEngine` (beside `TurnEngine`) holds the `World` and a `WorldState`: current map, player cell, turn count, one
  `MapState` (enemies and their home cells) per map and the pursuers in transit. Every turn simulates every map:
  the current map's enemies chase the player (the Spec 001 rule), the others walk one cell toward home.
- Pursuit: on a crossing, enemies within `pursuit_distance` (world data, 6 in the demo) of the crossed edge leave
  their map and become `Pursuer`s; one n cells from the edge appears on the new map at the end of the turn n turns
  after the crossing, on the cell facing it (the nearest floor cell of that edge when it is a wall), one turn later
  while that cell is taken. It then belongs to that map, with its home inward from the arrival cell
  (`World.home_inward`), so settled enemies leave the openings free.
- `reset()` rebuilds the whole world from its data; with no randomness, the same inputs give the same world.
  `WorldState.current_view()` gives a `GameState` for drawing, so `MapView` serves both demos.

## Map data format (Spec 001)

`MapLayoutResource.rows`: one string per row, `#` wall, `.` floor, `@` player start (exactly one), `E` enemy start;
at most 40 x 22 cells. `MapLayoutParser.parse` returns a layout or every problem as an English message; with
`require_player = false` (world maps) a map without `@` is valid.
Details: [001-grid-turn-movement/contracts/map-layout-format.md](001-grid-turn-movement/contracts/map-layout-format.md).

## World data format (Spec 002)

`WorldResource`: `pursuit_distance` and `maps`, each a `WorldMapResource` (`id`, `name_key`, `grid_cell`, `layout`).
Every map has the same size, one grid cell, a unique id and a name key; exactly one map holds the `@`. Neighbors are
implicit from the grid cells. `WorldParser.parse` returns a `World` or every problem as an English message, plus
warnings (maps that cannot be reached). Details:
[002-linked-maps/contracts/world-format.md](002-linked-maps/contracts/world-format.md).

## Scenes

| Scene | Purpose |
| --- | --- |
| `scenes/demo/world_demo.tscn` | Main scene. `WorldDemo` loads `data/world/demo_world.tres`, owns the `WorldEngine`, maps the input actions and shows the HUD (`ui.hud.turn`, the map name by its `map.*.name` key, `ui.demo.keys`, `ui.demo.map_error` for an invalid world) |
| `scenes/demo/grid_demo.tscn` | The Spec 001 one-map demo: `GridDemo` with `data/maps/demo_map.tres` and the `TurnEngine` |

Both use `MapView` (colored squares) and `TurnInput`.

Input path: `TurnInput` (a plain helper owned by each demo) stores one pending action per frame from
`_unhandled_input`; the demo's `_process` asks it for the action to apply, including the repeat of a held move
(0.25 s delay, 0.12 s interval). Details:
[001-grid-turn-movement/contracts/input-and-hud.md](001-grid-turn-movement/contracts/input-and-hud.md),
[002-linked-maps/contracts/input-and-hud.md](002-linked-maps/contracts/input-and-hud.md).

## Saved data

None yet (three save layers arrive with Spec 013). Noted for it: `MapState` and the pursuers are the "map state"
layer; the player's map, cell and turn are runtime state.
