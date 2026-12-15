# Contract: Vision Rules and Engine

Extends [003-turn-based-combat/contracts/combat-engine.md](../../003-turn-based-combat/contracts/combat-engine.md).
Entities: [data-model.md](../data-model.md). Decisions: [research.md](../research.md) R1 to R3, R6 to R9.

## Vision (pure, static)

```gdscript
Vision.in_range(a: Vector2i, b: Vector2i, sight_range: int) -> bool
Vision.line_clear(layout: MapLayout, a: Vector2i, b: Vector2i) -> bool
Vision.sees(layout: MapLayout, a: Vector2i, b: Vector2i, sight_range: int) -> bool
Vision.visible_cells(layout: MapLayout, from: Vector2i, sight_range: int) -> PackedByteArray
```

Guarantees:
- `sees(l, a, b, r) == sees(l, b, a, r)` for every pair of in-bounds cells and every `r` in 1..40 (FR-002).
- `sees(l, a, a, r)` is true; the eight neighbors of `a` are within range for `r >= 1`, and the four orthogonal
  neighbors are always seen (the line has no interior cell).
- A wall endpoint can be seen; a wall interior cell blocks; a diagonal step between two walls blocks (R3).
- `visible_cells(l, from, r)[y * width + x] == 1` exactly when `sees(l, from, Vector2i(x, y), r)`.
- No randomness, no state; out-of-bounds cells are never visible.

## WorldEngine with vision

Only worlds with `World.has_vision` change; without it every Spec 002 / 003 behavior and signature result is the
same.

Turn order (changes in bold):
1. The player's action (move, crossing, wait, attack). **Crossing: before the player leaves, every enemy of the
   departure map that sees the player on the departure cell sets `last_known` to it; then only enemies within
   `pursuit_distance` with a last known cell become pursuers.**
2. The current map's enemies in turn order: **seen -> `last_known = player`, attack when adjacent (combat) or step
   toward the player; not seen -> step toward `last_known` (cleared when the step lands on it or is refused; the
   walk home starts on the next action) or toward home.**
3. The other maps' enemies: **step toward `last_known` (same clearing) or home.**
4. Arrivals (**pursuers join with no last known cell**), the generator is stored, the turn count goes up.
5. **The view is updated (`visible`, `seen`) from the player's final cell and map, also in the fatal turn.**
6. `state_changed` is emitted once.

`reset()` and construction update the view before the first `state_changed` / first read.

Queries:

| Call | With vision |
| --- | --- |
| `enemy_ids(attack_id = &"")`, `targets(attack_id)` | as Spec 003, then only enemies on visible cells |
| `enemy_at(cell)` | -1 when the cell is not visible |
| `enemy_cell(id)` | unchanged (not filtered) |
| `attack(attack_id, target)` | false, nothing changed, when `target` is not visible |
| `cell_states()` | `PackedByteArray`, per cell 2 visible / 1 remembered / 0 unknown; empty without vision |
| `is_visible(cell)` | the visible byte; true without vision |

Determinism: no random roll is added; the generator's rolls and their order are those of Spec 003.
