# Contract: World Data Format

How a world of joined maps is written as data, and the messages `WorldParser.parse` returns. Map rows keep the format
of Spec 001 ([map-layout-format.md](../../001-grid-turn-movement/contracts/map-layout-format.md)).

## Files

```text
data/world/demo_world.tres        # WorldResource: pursuit_distance, maps (WorldMapResource sub-resources)
data/maps/world/<id>.tres         # MapLayoutResource: rows of one map
```

`WorldMapResource` sub-resources are inline in the world file; each points to its map rows file.

## Rules

- Every map has the same width and height (the size of the first map is the expected size).
- `grid_cell` places a map on the world grid; the map on `grid_cell + (1, 0)` is the neighbor across the right edge,
  `(-1, 0)` the left, `(0, 1)` below, `(0, -1)` above. Grid cells may be negative; gaps are allowed.
- A cell on an edge faces exactly one cell of the neighbor: same row across left and right edges, same column across
  top and bottom edges. A crossing needs that cell to be floor.
- Exactly one map holds `@`; maps may hold any number of `E`.
- `pursuit_distance` is the largest distance (cells to the crossed edge) at which an enemy still pursues; 0 means
  only enemies standing on the edge.

## Messages

Errors refuse the world (the game shows `ui.demo.map_error` and logs each message); warnings are logged only. Messages
are English, for developers. `<id>` is the map id; `<i>` the map's index in `maps`.

| Problem | Kind | Message |
| --- | --- | --- |
| `maps` empty | error | `the world has no maps` |
| `pursuit_distance < 0` | error | `pursuit distance <d> is negative` |
| empty id | error | `map <i> has no id` |
| duplicate id | error | `map id '<id>' is used by maps <i> and <j>` |
| empty name key | error | `map '<id>' has no name key` |
| missing layout | error | `map '<id>' has no layout` |
| row errors | error | `map '<id>': <message from MapLayoutParser>` (one per row error) |
| size mismatch | error | `map '<id>' is <w> x <h> cells, expected <W> x <H> (the size of map '<first id>')` |
| two maps on one grid cell | error | `maps '<id>' and '<other id>' are both on world cell (<x>, <y>)` |
| no `@` in the world | error | `the world has no player start '@'` |
| second `@` | error | `map '<id>' has a second player start (the first is on map '<id>')` |
| unreachable map | warning | `map '<id>' cannot be reached from the starting map '<id>'` |

Reachability: from the starting map, a neighbor is reachable when at least one pair of facing edge cells is floor on
both sides. Walls inside a map are not considered (a map is treated as connected inside).

A layout with row errors is not checked for size or `@` (its size and start are unknown).
