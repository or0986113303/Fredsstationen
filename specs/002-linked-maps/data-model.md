# Data Model: Joined Maps and Switching

Phase 1 of [plan.md](plan.md). Coordinates are `Vector2i(column, row)` as in Spec 001
([001 data-model](../001-grid-turn-movement/data-model.md)). Every class lives in `scripts/core/` and has no `Node`
in any signature.

## Data definitions (files in `data/`)

### WorldResource (`Resource`, `data/world/*.tres`)

| Field | Type | Rule |
| --- | --- | --- |
| `pursuit_distance` | `int` | `>= 0`; default 6 (FR-008) |
| `maps` | `Array[WorldMapResource]` | at least one |

### WorldMapResource (`Resource`, sub-resource of a world)

| Field | Type | Rule |
| --- | --- | --- |
| `id` | `StringName` | not empty; unique in the world |
| `name_key` | `String` | not empty; a translation key (`map.<world>.<id>.name`) |
| `grid_cell` | `Vector2i` | unique in the world |
| `layout` | `MapLayoutResource` | not null; rows valid under Spec 001 with `require_player = false`; same size as every other map |

Exactly one map's rows hold `@` (the starting map). Format and messages:
[contracts/world-format.md](contracts/world-format.md).

## Static world (built by `WorldParser`, read-only)

### MapLayout (changed)

Adds `has_player_start: bool` (true when the rows hold `@`); everything else as in Spec 001.

### WorldMap (`RefCounted`)

| Field | Type | Meaning |
| --- | --- | --- |
| `id` | `StringName` | from the resource |
| `name_key` | `String` | from the resource |
| `grid_cell` | `Vector2i` | from the resource |
| `layout` | `MapLayout` | parsed rows |

### World (`RefCounted`)

| Field / method | Type | Meaning |
| --- | --- | --- |
| `maps` | `Array[WorldMap]` | in resource order; this is the order maps are processed in a turn |
| `map_size` | `Vector2i` | common width and height |
| `pursuit_distance` | `int` | FR-008 |
| `start_map` | `int` | index of the map holding `@` |
| `neighbor(map_index, direction) -> int` | | index of the map on `grid_cell + direction`, or `-1` |
| `entry_cell(cell, direction) -> Vector2i` | | the cell facing `cell` across the edge: `RIGHT` gives `(0, y)`, `LEFT` `(width - 1, y)`, `DOWN` `(x, 0)`, `UP` `(x, height - 1)` |
| `distance_to_edge(cell, direction) -> int` | | `width - 1 - x`, `x`, `height - 1 - y` or `y` |
| `is_edge(cell) -> bool` | | the cell is on any edge of a map |
| `home_inward(map_index, arrival, direction) -> Vector2i` | | from `arrival`, step along `direction` to the first floor cell not on an edge; `arrival` when a wall (or the far side) comes first |
| `arrival_cell(map_index, facing, direction, taken) -> Vector2i` | | `facing` when it is not in `taken`; otherwise the nearest cell of the opening (consecutive floor cells on the entry edge containing `facing`) not in `taken`, smaller index on a tie; `(-1, -1)` when there is none |

### WorldParseResult (`RefCounted`)

`world: World` (null when `errors` is not empty), `errors: PackedStringArray`, `warnings: PackedStringArray`.

## Runtime state

### MapState (`RefCounted`)

| Field | Type | Meaning |
| --- | --- | --- |
| `enemies` | `Array[Vector2i]` | enemy cells; the index is the turn order on this map |
| `homes` | `Array[Vector2i]` | home cell of each enemy (same index): its start cell, or `World.home_inward(arrival, direction)` after a pursuit |

Invariant: `enemies.size() == homes.size()`.

### Pursuer (`RefCounted`)

| Field | Type | Meaning |
| --- | --- | --- |
| `target_map` | `int` | map it will join |
| `cell` | `Vector2i` | arrival cell on that map (always floor, fixed at the crossing) |
| `due_turn` | `int` | the counter value at the end of the turn in which it tries to appear |
| `direction` | `Vector2i` | the crossing direction (for its home cell after arrival) |
| `order` | `int` | creation number, for a stable order among pursuers due in the same turn |

### WorldState (`RefCounted`)

| Field / method | Type | Meaning |
| --- | --- | --- |
| `current_map` | `int` | index of the map the player is on |
| `player` | `Vector2i` | player cell on the current map |
| `turn` | `int` | one counter for the world (FR-006) |
| `maps` | `Array[MapState]` | one per world map, same index |
| `transit` | `Array[Pursuer]` | pursuers in transit, sorted by (`due_turn`, `order`) |
| `next_order` | `int` | next pursuer creation number |
| `static initial(world) -> WorldState` | | player on the start map's `@`, every map's enemies on their starts (homes = starts), turn 0, no transit |
| `current_view() -> GameState` | | a new `GameState` with `player`, the current map's enemies and `turn` (what `MapView` draws) |
| `enemy_count() -> int` | | enemies on every map plus pursuers in transit (constant during play; SC-005) |
| `duplicate_state()`, `equals(other)` | | deep copy and deep comparison (FR-013) |

## WorldEngine turn (state transitions)

`WorldEngine` holds `world` and `state`; `signal state_changed` as in Spec 001.

`try_move(direction)`:

1. Refuse (return false, nothing changed, no signal) when `direction` is not a unit step.
2. `target = player + direction`. If `target` is inside the current map:
   refuse when it is a wall or holds an enemy of the current map; otherwise `player = target`.
3. If `target` is outside: `next = world.neighbor(current_map, direction)`; refuse when `next == -1`;
   `facing = world.entry_cell(player, direction)`; refuse when `facing` is a wall on `next`;
   `arrival = world.arrival_cell(next, facing, direction, enemies of next)`; refuse when it is `(-1, -1)`. Otherwise start pursuit (below), then `current_map = next`, `player = arrival`.
4. Finish the turn (below); return true.

`wait()`: finish the turn.

Start pursuit (crossing `direction` from map `a` to map `b`, before the counter moves, `t = turn`): for each enemy of
`a` in turn order with `n = distance_to_edge(enemy, direction) <= pursuit_distance`: `cell = entry_cell(enemy,
direction)`; if `cell` is a wall on `b`, the nearest floor cell on `b`'s entry edge (smaller index on a tie); if none,
skip this enemy. Otherwise remove it (and its home) from `a` and append `Pursuer(b, cell, t + 1 + n, next_order++, direction)`.

Finish the turn (`t = turn`):

1. For each map `m` in world order, for each enemy `i` in turn order:
   - `m == current_map`: `EnemyStep.step_toward(layout, enemy, player, player + every enemy of m)` (the Spec 001
     chase, identical to `EnemyStep.choose`);
   - otherwise, unless the enemy is on its home cell: `EnemyStep.step_toward(layout, enemy, home, every enemy of m)`.
2. For each pursuer in `transit` order with `due_turn <= t + 1`: if `cell` holds the player (on its map) or an enemy
   of `target_map`, set `due_turn = t + 2`; otherwise append `cell` to that map's `enemies`, append
   `world.home_inward(target_map, cell, direction)` to its `homes` and remove the pursuer. Keep `transit` sorted.
3. `turn = t + 1`; emit `state_changed` once.

`reset()`: `state = WorldState.initial(world)`; emit `state_changed`.

Invariants after every turn (SC-005, checked by the replay test): every enemy and the player on a floor cell inside
their map; no two actors of one map on one cell; `enemy_count()` unchanged since the start; every pursuer's
`target_map` is a valid index and its `cell` is floor.
