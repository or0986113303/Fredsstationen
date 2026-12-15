# Contract: Behavior Engine

Extends [005-field-of-view/contracts/vision-engine.md](../../005-field-of-view/contracts/vision-engine.md).
Data model: [data-model.md](../data-model.md). Decisions: [research.md](../research.md).

## PathStep (static, pure)

- `step_toward(layout, from, goal, blocked) -> Vector2i`: for `from == goal`, `from`. Otherwise a breadth-first search
  from `goal` over floor cells (four directions; the goal is the source even when it is a wall-free occupied cell),
  stopped when `from` is labeled. Candidates: neighbors of `from` labeled `d(from) - 1`, in the order greedy axis,
  other axis toward the goal, then right, left, down, up for the rest; the first one not in `blocked` is returned.
  Unreachable goal or no free candidate: `from`.
- `distances(layout, source)`: the full field; `-1` for walls and cells not reached.
- `step_with(layout, from, goal, field, blocked)`: `step_toward` with `field = distances(layout, goal)`.
- `flee_step(layout, from, field, blocked)`: among the four neighbors that are floor and not in `blocked`, the one
  with the largest `field` value (a `-1` floor cell counts above every reached value) if it is larger than
  `field[from]`; ties in the order right, left, down, up; otherwise `from`.
- `cells_within(layout, home, radius)`: floor cells with `0 <= distance <= radius` from `home`, row-major; `home`
  itself when it is floor and `radius >= 0`.

## WorldEngine turn (changed)

```text
player action
  attack: REACHED -> _strike_enemy -> roll, damage; survivor -> EnemyTurn.provoke (R8)
  crossing -> EnemyTurn.perceive_departure(departure map); _start_pursuit uses EnemyTurn.may_pursue
enemies' part (_finish_turn)
  EnemyTurn.begin()
  for every map in world order, every enemy in turn order: EnemyTurn.act(map, index)
    stop the whole part when an attack defeats the player (Spec 003)
  arrivals (Spec 002), behavior and combat generator states stored, turn += 1, view updated, state_changed
```

- The current map is processed in its world position (unchanged); enemies on other maps never see the player.
- `_begin_turn` loads both generators (`rng_state`, `behavior_rng_state`); `_finish_turn` stores both.
- `reset()` rebuilds the state with `WorldState.initial` (hostility from initiative, generators reseeded).

## EnemyTurn.act (with vision)

As in [data-model.md](../data-model.md) "EnemyTurn"; details:

| Mode | Step | Last known cell | Wander cell / pause |
| --- | --- | --- | --- |
| FLEEING (hostile, flee-minded, sees) | `flee_step` on the player field; cornered: attack if next to the player (combat), else stay | cleared | cleared |
| CHASING (hostile, not flee-minded, sees) | attack if next to the player (combat); else `step_with` toward the player on the player field | set to the player's cell | cleared |
| SEARCHING (not seeing, last known cell set) | `step_toward` the last known cell | cleared on landing or when the step is refused | unchanged (none) |
| WANDERING | `wanders(kind)`: R6; otherwise walk home with the occupied-home exception (R3) | none | R6 |

A peaceful enemy is always WANDERING and never reads sight. `modes[index]` is set to the mode of the action; a skipped
action (player defeated earlier in the turn) leaves it.

## EnemyTurn.provoke(map, index)

Called by `_strike_enemy` for a surviving enemy after a rolled attack: `hostile := true`; wander cell and pause
cleared; when not flee-minded, `last_known := player`; otherwise `last_known := NO_CELL`. `TOO_FAR` and `BLOCKED`
outcomes never call it.

## Departure check and pursuit (changed)

- `perceive_departure(map)`: every hostile, not flee-minded enemy that sees the player records the departure cell;
  flee-minded enemies have their last known cell cleared; peaceful enemies are skipped.
- `may_pursue(map, index)`: with vision: hostile, not flee-minded and a last known cell; without vision: true (Spec
  002). A pursuer carries `hostile` and `mode`; it arrives with no last known cell, no wander cell and no pause.

## Queries (new, read-only)

| Function | Result |
| --- | --- |
| `WorldEngine.enemy_hostile(id) -> bool` | hostility of the enemy with `id` on any map or in transit; false for an unknown id |
| `WorldEngine.enemy_mode(id) -> int` | its `EnemyBehavior.Mode`; `-1` for an unknown id |

Selection, targeting and attacks (Spec 003 / 005) are unchanged: peaceful enemies are selectable and attackable.
