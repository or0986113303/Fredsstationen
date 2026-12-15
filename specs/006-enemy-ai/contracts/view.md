# Contract: View

Extends [005-field-of-view/contracts/view-and-input.md](../../005-field-of-view/contracts/view-and-input.md).
Decision: [research.md](../research.md) R14.

## MapView (changed)

- `show_state(layout, state, kinds = [], marked_cell = (-1, -1), cell_states = [], hostile = [])`: new optional
  `hostile: Array[bool]`, one per enemy of `state` (same index); empty draws every enemy as hostile (the Spec 001 demo
  and worlds without behavior data look as before).
- A peaceful enemy is drawn as its kind's color with the inset `peaceful_inset` (export, default 5 pixels) instead of
  `actor_inset`, so it looks smaller; hostile enemies are drawn as before. Only visible enemies are drawn (Spec 005).
- `kind_colors` gains a third default color for the third demo kind.
- `enemy_peaceful(index) -> bool`: true when `hostile` is given and `hostile[index]` is false (for scene tests).

## WorldDemo (changed)

`_show_map` passes `state.maps[state.current_map].hostile` as the new argument. No new input action, no new HUD text.

## Translation keys

| Key | zh_TW | en |
| --- | --- | --- |
| `enemy.demo.scavenger.name` | the writer's proposal, approved by the owner on 2026-12-15 (text only in `translations/`) | Scavenger |

The combat line (Spec 003) shows it when the scavenger attacks or is attacked.
