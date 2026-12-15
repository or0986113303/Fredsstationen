# Data Model: Enemy AI

Spec: [spec.md](spec.md). Decisions: [research.md](research.md). Existing entities: Spec 002, 003 and 005
`data-model.md`; only additions and changes are listed here.

## BehaviorResource (new, `scripts/core/behavior_resource.gd`)

The behavior data of a world, referenced by `WorldResource.behavior` (R10, R11). Rules and messages:
[contracts/behavior-format.md](contracts/behavior-format.md).

| Field | Type | Default | Rule |
| --- | --- | --- | --- |
| `rng_seed` | int | 0 | any value (signed 64-bit) |
| `wander_radius` | int | 0 | 0..40 |
| `pause_min` | int | 0 | 0..20, not above `pause_max` |
| `pause_max` | int | 0 | 0..20 |
| `default_personality` | StringName | `&""` | the id of a personality of this resource |
| `default_initiative` | StringName | `&""` | `high`, `medium` or `low` |
| `personalities` | Array[PersonalityResource] | `[]` | ids non-empty and unique |

## PersonalityResource (new, `scripts/core/personality_resource.gd`)

| Field | Type | Default | Rule |
| --- | --- | --- | --- |
| `id` | StringName | `&""` | non-empty, unique in the world |
| `flee` | StringName | `&"never"` | `never`, `wounded` or `on_sight` |
| `wounded_threshold` | int | 0 | 1..99 when `flee` is `wounded`; ignored otherwise |

## WorldResource (changed)

| Field | Type | Default | Rule |
| --- | --- | --- | --- |
| `behavior` | BehaviorResource | null | optional; requires `vision`; null = built-in defaults (R11) |

## CombatantResource (changed)

| Field | Type | Default | Rule |
| --- | --- | --- | --- |
| `personality` | StringName | `&""` | enemy kinds: empty = the world's default, otherwise a personality id; requires behavior data |
| `initiative` | StringName | `&""` | enemy kinds: empty = the world's default, otherwise `high`, `medium` or `low`; requires behavior data |

## EnemyBehavior (new, `scripts/core/enemy_behavior.gd`)

The parsed behavior rules of a world; read-only after `BehaviorParser` built it. Always present on `World` (R11).

| Member | Type | Meaning |
| --- | --- | --- |
| `enum Initiative { HIGH, MEDIUM, LOW }` | | |
| `enum Flee { NEVER, WOUNDED, ON_SIGHT }` | | |
| `enum Mode { WANDERING, CHASING, SEARCHING, FLEEING }` | | the behavior state of FR-011 |
| `initiative` | Array[int] | per enemy kind index (one entry without combat) |
| `flee` | Array[int] | per enemy kind index |
| `threshold` | Array[int] | per enemy kind index (0 unless `WOUNDED`) |
| `wander_radius`, `pause_min`, `pause_max`, `rng_seed` | int | world values |

| Function | Result |
| --- | --- |
| `static builtin(kind_count) -> EnemyBehavior` | every kind `HIGH` and `NEVER`, radius 0, pauses 0..0, seed 0 |
| `starts_hostile(kind) -> bool` | `initiative[kind] == HIGH` |
| `wanders(kind) -> bool` | initiative not `LOW` and `wander_radius > 0` |
| `flee_minded(kind, health, max_health) -> bool` | `ON_SIGHT`; or `WOUNDED` and `max_health > 0` and `health * 100 <= max_health * threshold[kind]` (R9) |

## BehaviorParser (new, `scripts/core/behavior_parser.gd`)

`static parse(behavior: BehaviorResource, combat: CombatResource, has_vision: bool) -> BehaviorParseResult`
(`errors: PackedStringArray`, `behavior: EnemyBehavior` or null). Called by `WorldParser`; messages B1 to B14 are
reported as `behavior: ...`. With `behavior == null` it returns `EnemyBehavior.builtin(...)` unless a kind names a
personality or an initiative (B14).

## PathStep (new, `scripts/core/path_step.gd`, static functions)

| Function | Result |
| --- | --- |
| `distances(layout, source) -> PackedInt32Array` | breadth-first steps from `source` to every cell (row-major), `-1` for walls and unreachable cells; the full field (R4) |
| `step_toward(layout, from, goal, blocked) -> Vector2i` | the first step of a shortest way by the tie-break of R2 that is floor and not in `blocked`; `from` when none or unreachable; early-exit search |
| `step_with(layout, from, goal, field, blocked) -> Vector2i` | the same with a precomputed field from `goal` |
| `flee_step(layout, from, field, blocked) -> Vector2i` | the free neighbor with the largest field value above `from`'s (unreached counts as largest), order right, left, down, up; `from` when cornered (R5) |
| `cells_within(layout, home, radius) -> Array[Vector2i]` | floor cells with a breadth-first distance from `home` of at most `radius`, row-major (R6) |

## EnemyTurn (new, `scripts/core/enemy_turn.gd`)

One enemy action and the departure and provocation hooks, used by `WorldEngine`; holds references to the world, the
state, the two random generators and the per-turn player field (R4).

| Function | Effect |
| --- | --- |
| `begin(...)` | clears the cached player field at the start of the enemies' part of a turn |
| `act(map_index, index) -> bool` | one action of enemy `index` of `map_index` (flow below); true when it attacked and defeated the player |
| `perceive_departure(map_index)` | Spec 005 departure check for hostile enemies that are not flee-minded |
| `may_pursue(map_index, index) -> bool` | hostile, not flee-minded, with a last known cell (with vision); always true without vision |
| `provoke(map_index, index)` | after a rolled player attack on a surviving enemy (R8) |

Action flow with vision (every map, in turn order):

```text
flee_minded := hostile and behavior.flee_minded(kind, health, max)
if flee_minded: last_known := NO_CELL
if hostile and sees_player:
    clear wander cell and pause
    if flee_minded: mode FLEEING; flee_step, or attack when cornered next to the player (combat), or stay
    else: mode CHASING; last_known := player; attack when next to the player (combat), else step toward the player
elif last_known != NO_CELL: mode SEARCHING; step toward it; forget on landing or refusal (Spec 005)
else: mode WANDERING; wander (R6) or walk home (R3)
```

Without vision: current map: mode `CHASING`, attack or path step toward the player; other maps: mode `WANDERING`, path
step home (R12).

## MapState (changed)

Four new lists aligned with `enemies` (kept by `add`, `remove`, `duplicate_state`, `equals`):

| Field | Type | Meaning |
| --- | --- | --- |
| `hostile` | Array[bool] | the enemy is hostile (R8) |
| `modes` | Array[int] | `EnemyBehavior.Mode` of its most recent action; `WANDERING` at the start (FR-011) |
| `wander_cells` | Array[Vector2i] | its wander cell, `NO_CELL` for none |
| `pauses` | Array[int] | remaining pause actions, 0 for none |

`add(cell, home, kind, health, id, known, hostile = true, mode = WANDERING)`: new optional arguments; the wander cell
and pause start empty.

## Pursuer (changed)

| Field | Type | Meaning |
| --- | --- | --- |
| `hostile` | bool | carried to the target map (always true: only hostile enemies pursue) |
| `mode` | int | the mode of its last action before it left, reported after arrival until it acts (FR-011) |

The wander cell and pause are not carried: a pursuer arrives without them and with no last known cell.

## World (changed)

| Field | Type | Meaning |
| --- | --- | --- |
| `has_behavior` | bool | `WorldResource.behavior` was given |
| `behavior` | EnemyBehavior | the parsed behavior, or the built-in one (R11) |

## WorldState (changed)

| Field | Type | Meaning |
| --- | --- | --- |
| `behavior_rng_state` | int | state of the behavior generator after the last draw (R7); compared by `equals`, copied by `duplicate_state` |

`initial(world)` sets `hostile` per enemy from `behavior.starts_hostile(kind)` and seeds the behavior generator.

## Enemy state diagram

```mermaid
stateDiagram-v2
  [*] --> Peaceful: initiative medium / low
  [*] --> Hostile: initiative high
  Peaceful --> Hostile: rolled player attack, survives
  state Peaceful {
    [*] --> Wandering
  }
  state Hostile {
    [*] --> WanderingH
    WanderingH: Wandering
    WanderingH --> Chasing: sees player, not flee-minded
    WanderingH --> Fleeing: sees player, flee-minded
    Chasing --> Searching: loses sight
    Searching --> WanderingH: lands on last known cell / refused
    Searching --> Chasing: sees player again
    Chasing --> Fleeing: becomes flee-minded
    Fleeing --> WanderingH: loses sight
    Fleeing --> Fleeing: sees player
  }
```

## Saved data

None yet (Spec 014). For it: `hostile`, `modes`, `wander_cells`, `pauses` and the pursuers' new fields are "map
state" with the other `MapState` lists; `behavior_rng_state` is runtime state with `rng_state`.
