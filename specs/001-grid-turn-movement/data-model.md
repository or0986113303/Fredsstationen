# Data Model: Grid Map and Turn-Based Movement

Phase 1 of [plan.md](plan.md). Coordinates are `Vector2i(column, row)`, with (0, 0) at the top left; `Vector2i.UP`
is (0, -1).

## MapLayoutResource (data file definition, `scripts/core/map_layout_resource.gd`)

| Field | Type | Meaning |
| --- | --- | --- |
| `rows` | `PackedStringArray` | one string per map row, one character per cell (format: [contracts/map-layout-format.md](contracts/map-layout-format.md)) |

Stored as `data/maps/demo_map.tres`. Only `MapLayoutParser` reads `rows`.

## MapLayout (`scripts/core/map_layout.gd`)

Read-only after parsing.

| Field | Type | Meaning |
| --- | --- | --- |
| `width`, `height` | `int` | cells per row, number of rows (both >= 1) |
| `walls` | `PackedByteArray` (row-major, 1 = wall; private by convention) | queried through `is_wall(cell)` |
| `player_start` | `Vector2i` | the `@` cell |
| `enemy_starts` | `Array[Vector2i]` | the `E` cells in reading order (top to bottom, left to right); this order is the enemy turn order |

Queries: `in_bounds(cell) -> bool`, `is_wall(cell) -> bool` (true outside the map), `is_floor(cell) -> bool`.

## MapLayoutParseResult

| Field | Type | Meaning |
| --- | --- | --- |
| `layout` | `MapLayout` or `null` | set only when `errors` is empty |
| `errors` | `PackedStringArray` | English messages naming the row and column, one per problem |

Validation rules (all reported, not only the first): see the error table of the contract.

## GameState (`scripts/core/game_state.gd`)

| Field | Type | Meaning |
| --- | --- | --- |
| `player` | `Vector2i` | the player's cell |
| `enemies` | `Array[Vector2i]` | enemy cells, index = turn order |
| `turn` | `int` | spent turns, 0 at the start |

Helpers: `is_occupied(cell) -> bool` (player or any enemy), `duplicate_state() -> GameState`,
`equals(other) -> bool` (used by the determinism test).

Invariant after every turn (SC-005): every actor is on a floor cell inside the map, and no two actors share a cell.

## TurnEngine (`scripts/core/turn_engine.gd`)

Holds one `MapLayout` and the current `GameState`.

State transitions:

```text
start / reset:   state := initial(layout)            turn = 0           emit state_changed
try_move(dir):   target := player + dir
                 target free floor?  no  -> return false (no change, no signal)
                                     yes -> player := target; run enemies; turn += 1; emit; return true
wait():          run enemies; turn += 1; emit
run enemies:     for i in 0..enemies.size()-1: enemies[i] := EnemyStep.choose(layout, state, i)
```

`dir` must be one of the four unit vectors; anything else is refused like a blocked move.

## EnemyStep (`scripts/core/enemy_step.gd`)

`choose(layout, state, index) -> Vector2i`: the cell enemy `index` ends on this turn (its own cell when it waits).
Rule (research R3): larger axis first, horizontal on a tie, the other axis as fallback when its distance is not
zero, otherwise stay; a target is valid only when it is floor, inside the map and not occupied.

## Translation keys

| Key | zh_TW / en meaning | Placeholder |
| --- | --- | --- |
| `ui.hud.turn` | "Turn: {turn}" | `{turn}`: the turn number |
| `ui.demo.keys` | the key help line (move, wait, restart) | none |
| `ui.demo.map_error` | "The map data is invalid; see the output log." | none |
