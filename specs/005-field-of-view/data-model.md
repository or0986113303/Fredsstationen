# Data Model: Field of View

Spec: [spec.md](spec.md). Decisions: [research.md](research.md). Existing entities: Spec 002 and Spec 003
`data-model.md`; only additions and changes are listed here.

## VisionResource (new, `scripts/core/vision_resource.gd`)

The field-of-view data of a world, referenced by `WorldResource.vision` (R4, R5).

| Field | Type | Default | Rule |
| --- | --- | --- | --- |
| `player_sight_range` | int | 8 | 1..40 (`MapLayoutParser.MAX_WIDTH`) |
| `enemy_sight_range` | int | 6 | 1..40; the range of every enemy kind whose `sight_range` is 0, and of every enemy in a world without combat |

## WorldResource (changed)

| Field | Type | Default | Rule |
| --- | --- | --- | --- |
| `vision` | VisionResource | null | optional; null = no field of view (Spec 003 rules) |

## CombatantResource (changed)

| Field | Type | Default | Rule |
| --- | --- | --- | --- |
| `sight_range` | int | 0 | enemy kinds: 0 (use `VisionResource.enemy_sight_range`) or 1..40; ignored for the player and in worlds without vision |

## World (changed, `scripts/core/world.gd`)

| Field | Type | Meaning |
| --- | --- | --- |
| `has_vision` | bool | `WorldResource.vision` was given |
| `player_sight` | int | the player's sight range (0 without vision) |
| `enemy_sight` | Array[int] | sight range per enemy kind index (one entry, the default, without combat); empty without vision |

`World.sight_of_kind(kind) -> int`: `enemy_sight[kind]`.

## Vision (new, `scripts/core/vision.gd`, static functions)

| Function | Result |
| --- | --- |
| `in_range(a, b, sight_range) -> bool` | `dx² + dy² <= r * (r + 1)` (R2) |
| `line_clear(layout, a, b) -> bool` | the Bresenham line from `a` to `b` has no wall among its interior cells and no blocked diagonal step (R3) |
| `sees(layout, a, b, sight_range) -> bool` | `in_range` and (`line_clear(a, b)` or `line_clear(b, a)`) (R1); true for `a == b` |
| `visible_cells(layout, from, sight_range) -> PackedByteArray` | `width * height` bytes, 1 where `sees(layout, from, cell, sight_range)`; only the clipped bounding square is tested (R11) |

## MapState (changed)

| Field | Type | Meaning |
| --- | --- | --- |
| `last_known` | Array[Vector2i] | per enemy (same index as `enemies`), the cell where it last saw the player, `WorldEngine.NO_CELL` for none; a sixth aligned list, kept by `add`, `remove`, `duplicate_state`, `equals` |
| `seen` | PackedByteArray | `width * height`, 1 for every cell the player saw on this map since the restart; empty without vision |

`add(cell, home, kind, health, id, last_known = NO_CELL)`: new optional argument.

## WorldState (changed)

| Field | Type | Meaning |
| --- | --- | --- |
| `has_vision` | bool | the world has vision data |
| `visible` | PackedByteArray | the current map's visible cells (1) after the last view update; empty without vision |

`initial(world)` fills `last_known` with `NO_CELL`, `seen` with zeros (vision only); the first view update is made by
`WorldEngine._init`. `duplicate_state` and `equals` include `has_vision`, `visible` and (through `MapState`)
`last_known` and `seen`.

## WorldEngine (changed)

| Member | Change |
| --- | --- |
| `_update_view()` (new, private) | with vision: `state.visible = Vision.visible_cells(layout, player, world.player_sight)` on the current map, then every visible cell is set in that map's `seen`; runs at the end of every turn, the fatal one included |
| `_init`, `reset` | call `_update_view()` after building the state |
| `try_move` (crossing) | with vision: `_perceive_departure(current_map)` before `_start_pursuit` (R7) |
| `_start_pursuit` | with vision: only enemies with a last known cell (after the departure check) are eligible |
| `_finish_turn` | `_update_view()` after the arrivals, before `state_changed` |
| `_chase` / `_walk_home` | with vision: the R6 rule (`_act_with_vision`, `_wander`); without vision unchanged |
| `_arrive` | a pursuer joins with `last_known = NO_CELL` |
| `enemy_ids`, `targets`, `enemy_at` | with vision: only enemies on visible cells (R9) |
| `attack` | with vision: false (nothing changed) when the target cell is not visible |
| `cell_states() -> PackedByteArray` (new) | per cell of the current map: 2 visible, 1 remembered, 0 unknown; empty without vision |
| `is_visible(cell) -> bool` (new) | true without vision; otherwise the `visible` byte of the cell |

## State transitions of one enemy (with vision)

```mermaid
stateDiagram-v2
  [*] --> Home: start / arrival as pursuer
  Home --> Chasing: sees the player
  Chasing --> Chasing: sees the player (last known = player cell)
  Chasing --> Searching: does not see the player (keeps last known cell)
  Searching --> Chasing: sees the player
  Searching --> Home: step lands on the last known cell, or step refused (cleared)
  Home --> Home: does not see the player (steps toward home)
```

"Home" includes walking toward home; "Chasing" and "Searching" both have a last known cell and both are eligible
for pursuit.

## Saved data

None in this feature (saves are Spec 014). Noted for it: `MapState.seen` and `MapState.last_known` are "map state";
`WorldState.visible` is derived runtime state (recomputed on load).
