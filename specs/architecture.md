# Architecture

The current design of `develop`. Every plan's Design Delta compares against this document, and a feature that changes
what it describes updates it before merging (constitution, "Design First"). Created by Spec 001.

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
  subgraph data["data/maps"]
    M["demo_map.tres (MapLayoutResource)"]
  end
  subgraph core["scripts/core"]
    P["MapLayoutParser"] --> L["MapLayout"]
    P --> R["MapLayoutParseResult"]
    T["TurnEngine"] --> S["GameState"]
    T --> L
    T --> E["EnemyStep"]
  end
  subgraph nodes["scenes/demo + scripts/nodes"]
    D["GridDemo (input, HUD)"] --> V["MapView (_draw)"]
  end
  M --> P
  D -- "try_move / wait / reset" --> T
  T -- "signal state_changed" --> D
```

## Turn engine (Spec 001)

- `TurnEngine` holds one `MapLayout` (static: size, walls, start cells) and the current `GameState` (player cell,
  enemy cells, turn count).
- A turn is one synchronous call: `try_move(direction)` or `wait()` applies the player's action, then every enemy acts
  once in turn order (`EnemyStep.choose`, each seeing the cells already taken by earlier enemies), then the count goes
  up and `state_changed` is emitted once. A refused move changes nothing and emits nothing. `reset()` returns to the
  start and emits `state_changed`.
- Enemy rule: one step toward the player along the axis with the larger distance (horizontal on a tie), the other
  axis as fallback, otherwise stay. No pathfinding: enemies stop behind walls (pathfinding is Spec 005).
- Deterministic: no randomness in the rules; the turn order is the reading order of the map.
- No state machine yet: Godot State Charts (installed) comes in when turns get phases (animations, combat).

## Map data format (Spec 001)

`MapLayoutResource.rows`: one string per row, `#` wall, `.` floor, `@` player start (exactly one), `E` enemy start;
at most 40 x 22 cells. `MapLayoutParser.parse` returns a layout or every problem as an English message.
Details: [001-grid-turn-movement/contracts/map-layout-format.md](001-grid-turn-movement/contracts/map-layout-format.md).

## Scenes

| Scene | Purpose |
| --- | --- |
| `scenes/demo/grid_demo.tscn` | Main scene. `GridDemo` loads `data/maps/demo_map.tres`, owns the `TurnEngine`, maps the input actions (`move_*`, `wait_turn`, `restart`) and shows the HUD (`ui.hud.turn`, `ui.demo.keys`, `ui.demo.map_error`); `MapView` draws colored squares |

Input path: `_unhandled_input` stores one pending action per frame; `_process` applies it and repeats a held move
(0.25 s delay, 0.12 s interval). Details:
[001-grid-turn-movement/contracts/input-and-hud.md](001-grid-turn-movement/contracts/input-and-hud.md).

## Saved data

None yet (three save layers arrive with Spec 013).
