# Contract: Drawing the View and Selection

Extends [003-turn-based-combat/contracts/input-and-hud.md](../../003-turn-based-combat/contracts/input-and-hud.md).
Decisions: [research.md](../research.md) R9, R10.

## MapView

```gdscript
func show_state(
    layout: MapLayout,
    state: GameState,
    kinds: Array[int] = [],
    marked_cell: Vector2i = Vector2i(-1, -1),
    cell_states: PackedByteArray = PackedByteArray(),   # new
) -> void
func cell_state(cell: Vector2i) -> int   # new: 2 when cell_states is empty
func enemy_drawn(index: int) -> bool     # new: whether enemy index of state is drawn
```

New exports: `unknown_color` (default `Color(0.04, 0.04, 0.05)`), `remembered_dim` (default 0.55, the weight of
black mixed into floor and wall colors on remembered cells).

Drawing with non-empty `cell_states`:

| Cell state | Terrain | Enemies | Player, outline |
| --- | --- | --- | --- |
| 2 visible | as Spec 003 | drawn | drawn |
| 1 remembered | floor or wall color darkened by `remembered_dim` | not drawn | n/a (the player's cell is always visible) |
| 0 unknown | `unknown_color` | not drawn | n/a |

The selection outline is drawn only on a visible cell (a selected enemy is always visible after `keep_only`).
With empty `cell_states` (grid demo, worlds without vision) drawing is exactly Spec 003.

## WorldDemo

- `_show_map()` passes `world_engine.cell_states()` as the fifth argument.
- No new input action, no new HUD label, no new translation key: selection by click, Tab and auto-targeting already
  goes through `enemy_at` and `enemy_ids`, which filter by visibility in the rules (R9); `_on_state_changed` already
  calls `targeting.keep_only(world_engine.enemy_ids())`, which deselects an enemy that left the view (FR-005).
- A click on a remembered or unknown cell finds no enemy (`enemy_at` is -1) and clears the selection, as a click on an
  empty cell does in Spec 003.
