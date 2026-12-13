# Grid Map and Turn-Based Movement (legacy design format)

- Date: 2026-12-13
- Branch: `001-grid-turn-movement`
- Status: Implemented

> Required for every feature (Constitution "Dual Design Documents"). Written from `spec.md` on its own, without
> copying from `plan.md`, so `format-comparison.md` can compare the two. Spec Kit artifacts remain authoritative for
> implementation.

## Background and Goals

The first playable piece of the game: a small square-grid map, a player who moves one cell per key press, and a few
enemies that close in on the player one step per turn. It serves Pillar 1 (every action is a turn; the world waits
for the player) and Pillar 2 (rules are data-driven and testable outside the scene tree). The player sees a map of
colored squares, a turn counter and a key help line; nothing happens until a key is pressed.

The turn model follows classic roguelikes: the player acts, then every other actor acts once in a fixed order.

## Requirements and Constraints

- Functional:
  - one map of floor and wall cells, loaded from data;
  - move one cell in four directions with arrow keys or WASD;
  - walls, the map edge and other actors block movement; a blocked move costs no turn;
  - wait a turn on purpose;
  - after every spent turn, each enemy in a fixed order steps one cell toward the player when it can, otherwise
    stays;
  - a visible turn counter;
  - restart the map;
  - an invalid map shows an error instead of crashing.
- Non-functional:
  - a turn resolves within one frame for the demo map (a handful of enemies);
  - held keys repeat at a pace a person can follow;
  - the same map and the same inputs always give the same result.
- Constraints:
  - rules in `scripts/core/` without nodes, tested first with GdUnit4;
  - map data in `data/`;
  - no randomness in this feature;
  - player-facing text through translation keys;
  - placeholder art only;
  - no saves, no combat, no field of view.

## Options

| Option | Approach | Pros | Cons |
| --- | --- | --- | --- |
| A | Nodes as actors: a `TileMapLayer` for the map, one `Node2D` per actor with its own movement script; a manager node calls each actor in order | Godot-native, easy to see in the editor | Rules live in the scene tree, hard to unit test without a scene; ordering depends on the tree; determinism harder to prove |
| B | Pure model plus view: a `World` object (map grid and actor list) and a `TurnSystem` in `scripts/core/`; actors are plain records with a kind (player / enemy); a view node draws the model after each turn | Fully testable without nodes; deterministic by construction; later specs (combat, FOV, saves) extend the model | Two representations (model and view) to keep in sync; drawing code written by hand |
| C | Option B with commands: every player input becomes a `Command` object (`Move`, `Wait`) applied by the `TurnSystem`; the command list is the replay log | Replays and later undo/saves come almost for free | More classes than this feature needs |

**Choice**: Option B, because the constitution puts rules in `scripts/core/` and requires tests first; actors as
records with a kind keep one list for "who blocks a cell" and "who acts in which order". Commands (C) are postponed
until saves or replays need them; the input is a small enum for now.

## Design

### Component diagram

```mermaid
flowchart TB
  subgraph data["data/maps"]
    M["demo_map.tres (rows of characters)"]:::new
  end
  subgraph core["scripts/core"]
    L["MapLoader"]:::new
    W["World (grid + actors)"]:::new
    T["TurnSystem"]:::new
    C["ChaseRule"]:::new
  end
  subgraph nodes["scenes / scripts/nodes"]
    D["DemoScene (input, HUD)"]:::new
    V["WorldView (_draw)"]:::new
  end
  M --> L --> W
  D -- "player input" --> T
  T --> W
  T --> C
  T -- "signal turn_finished" --> D
  D --> V
  V -- "reads" --> W
  classDef new fill:#1b5e20,stroke:#66bb6a,color:#fff
  classDef changed fill:#0d47a1,stroke:#42a5f5,color:#fff
```

### Flow diagram

```mermaid
flowchart TD
  A["Key press (move / wait / restart)"] --> R{"Restart?"}
  R -- yes --> S["Rebuild World from the map, counter 0"] --> Z["Redraw"]
  R -- no --> B{"Wait?"}
  B -- yes --> E["Enemies act in order"]
  B -- no --> C{"Target cell floor and free?"}
  C -- no --> N["Reject: nothing changes, no turn"]
  C -- yes --> P["Move player"] --> E
  E --> K["Counter + 1"] --> Z
```

Each enemy: compute the step that shortens the distance to the player the most (try the axis with the larger
distance first, then the other); take it if the cell is floor and free (the player's cell counts as occupied);
otherwise stay.

### Class diagram (inheritance and dependencies)

```mermaid
classDiagram
  class World {
    +width: int
    +height: int
    +walls: PackedByteArray
    +actors: Array~Actor~
    +turn: int
    +is_blocked(cell) bool
    +player() Actor
  }
  class Actor {
    +kind: Kind
    +cell: Vector2i
  }
  class MapLoader {
    +load(rows) LoadResult
  }
  class LoadResult {
    +world: World
    +errors: PackedStringArray
  }
  class TurnSystem {
    +world: World
    +act(action, direction) bool
    +restart()
    signal turn_finished
  }
  class ChaseRule {
    +next_cell(world, actor) Vector2i
  }
  World *-- Actor
  MapLoader ..> World : creates
  MapLoader ..> LoadResult : returns
  TurnSystem --> World
  TurnSystem ..> ChaseRule : uses
  TurnSystem ..> MapLoader : restart
```

### Data and saves

- New resource: `data/maps/demo_map.tres` with a `PackedStringArray` of rows (`#` wall, `.` floor, `@` player,
  `E` enemy).
- Missing or broken map: `MapLoader` returns the list of problems; the demo shows a translated error and logs the
  problems.
- No saves in this feature; the `World` is runtime state only.

## Impact on Existing Code

- `project.godot`: input actions for the four moves, wait and restart; the main scene becomes the demo scene.
- `scenes/main.tscn` (the placeholder) is replaced by the demo.
- `translations/strings.csv`: keys for the counter, the key help and the map error.
- No existing rules or saves to stay compatible with.

## Test Plan

- GdUnit4 unit tests (`scripts/core/`):
  - `MapLoader`: valid map, each error;
  - `ChaseRule`: each direction, blocked by wall, blocked by enemy, next to the player, tie between axes;
  - `TurnSystem`: move, blocked move costs no turn, wait, enemy order, restart, a long input sequence played twice
    gives equal worlds.
- Headless scene tests: the demo scene loads the map, applies an action and updates the counter label.
- Playtest (supplement only): run from VS Code, walk around, hold keys, restart.

## Open Items

- Map size limit (how many cells fit the 640x360 screen at the chosen cell size).
- Whether enemies should prefer the other axis when the main one is blocked (chosen: yes).

## Decision Log

Where the implementation differs from this design, and why.

- The implementation follows the Spec Kit design (constitution: Spec Kit artifacts are authoritative), so the names
  differ from this document: `World` became `MapLayout` (static map) plus `GameState` (positions and turn),
  `MapLoader` became `MapLayoutParser`, `ChaseRule` became `EnemyStep`, `TurnSystem` became `TurnEngine` with
  `try_move` / `wait` / `reset` instead of `act(action, direction)`, `WorldView` became `MapView`.
- Actors are not one `Actor` list with a kind: the player and the enemies are separate fields of `GameState`. To
  revisit when more actor kinds arrive (combat, Spec 003).
- `LoadResult` (`MapLayoutParseResult`) lives in its own file: GDScript allows one `class_name` per file.
- Open item "map size limit": 40 x 22 cells (16 px cells in the 640 x 360 viewport).
- Open item "fallback axis": yes, as chosen here. Playtest (2026-12-13): enemies stop behind walls when both steps
  toward the player are blocked; expected by the rule, pathfinding is recorded for Spec 005.
