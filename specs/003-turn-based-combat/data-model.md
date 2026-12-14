# Data Model: Turn-Based Combat

Builds on [Spec 002 data-model.md](../002-linked-maps/data-model.md). Only additions and changes are listed.
Revised on 2026-12-14 for the shared selection (spec "Session 2026-12-14", research.md R13 and R14): enemy ids,
`AttackOutcome.reach`, the unreachable attack and `Targeting` without modes.

## Data definitions (`Resource`, files in `data/`)

### AttackResource (`scripts/core/attack_resource.gd`)

| Field | Type | Rule |
| --- | --- | --- |
| `id` | `StringName` | not empty, unique within its combatant; the player needs `melee` and `ranged` |
| `name_key` | `String` | translation key of the attack (may be empty for now; used by skills later) |
| `max_range` | `int` | >= 1; Manhattan distance; `melee` of the player has range 1 (`range` would shadow the global function) |
| `accuracy` | `int` | 0 to 100 |
| `damage_min` | `int` | >= 0 |
| `damage_max` | `int` | >= `damage_min` |

### CombatantResource (`scripts/core/combatant_resource.gd`)

| Field | Type | Rule |
| --- | --- | --- |
| `id` | `StringName` | not empty; unique among enemy kinds |
| `name_key` | `String` | translation key of the name (`combat.name.player`, `enemy.demo.raider.name`, ...) |
| `glyph` | `String` | enemy kinds only: one character, not `#`, `.`, `@`, unique among kinds |
| `max_health` | `int` | >= 1 |
| `defense` | `int` | >= 0 |
| `evasion` | `int` | 0 to 100 |
| `attacks` | `Array[AttackResource]` | at least one; enemies use the first |

### CombatResource (`scripts/core/combat_resource.gd`)

| Field | Type | Rule |
| --- | --- | --- |
| `rng_seed` | `int` | any value; seeds the world's generator (`seed` would shadow the global function) |
| `hit_chance_min` | `int` | 0 to 100, <= `hit_chance_max` |
| `hit_chance_max` | `int` | 0 to 100 |
| `player` | `CombatantResource` | required; attacks `melee` (range 1) and `ranged` |
| `enemy_kinds` | `Array[CombatantResource]` | at least one; the first is the default kind (glyph `E` in the demo) |

### WorldResource (changed)

| Field | Type | Rule |
| --- | --- | --- |
| `combat` | `CombatResource` | optional; null keeps the Spec 002 rules (no combat) |

## Static data (built by the parsers)

### MapLayout (changed)

| Field | Type | Meaning |
| --- | --- | --- |
| `enemy_glyphs` | `PackedStringArray` | glyph of each enemy start, same index as `enemy_starts` (`"E"` for Spec 001 / 002 maps) |

`MapLayoutParser.parse(rows, require_player = true, enemy_glyphs = "E")`: every character of `enemy_glyphs` is an
enemy start; others outside `#`, `.`, `@` stay "unknown character".

### Combat (`scripts/core/combat.gd`, `RefCounted`)

Validated combat data plus the rules that use it.

| Member | Meaning |
| --- | --- |
| `rng_seed`, `hit_chance_min`, `hit_chance_max` | from the resource |
| `player: CombatantResource`, `enemy_kinds: Array[CombatantResource]` | from the resource |
| `kind_of_glyph(glyph) -> int` | index of the kind with that glyph, -1 when none |
| `attack_of(combatant, id) -> AttackResource` | the combatant's attack with that id, or null |
| `hit_chance(attack, target) -> int` | clamp(`attack.accuracy - target.evasion`, min, max) |
| `resolve(attack, target, rng) -> Dictionary` | `{hit: bool, damage: int}`: one hit roll `rng.randi_range(1, 100) <= hit_chance`; on a hit one damage roll, damage = max(1, roll - `target.defense`); on a miss damage 0 and no second roll |
| static `in_range(from, to, attack_range) -> bool` | Manhattan distance between 1 and `attack_range` |
| static `line_clear(layout, from, to) -> bool` | no wall on the Bresenham line between the cells, endpoints excluded |

### CombatParseResult

`combat: Combat` (null when there are errors), `errors: Array[String]`.

### World (changed)

| Field | Type | Meaning |
| --- | --- | --- |
| `combat` | `Combat` | null without combat data |
| `map_kinds` | per map `Array[int]` | kind index of each enemy start (0 without combat) |

## Runtime state

### MapState (changed)

| Field | Type | Meaning |
| --- | --- | --- |
| `kinds` | `Array[int]` | kind index of each enemy, same index as `enemies` |
| `health` | `Array[int]` | current health of each enemy, same index (0 without combat) |
| `ids` | `Array[int]` | stable id of each enemy, same index (research.md R13) |

`add(cell, home, kind = 0, health = 0, id = -1)`, `remove(index)` keep `enemies`, `homes`, `kinds`, `health`, `ids`
aligned; `duplicate_state` and `equals` include the new lists.

### Pursuer (changed)

`kind: int`, `health: int`, `id: int`, carried to the target map on arrival; included in `duplicate_pursuer` and
`equals`.

### AttackOutcome (`scripts/core/attack_outcome.gd`)

| Field | Type | Meaning |
| --- | --- | --- |
| `attacker` | `int` | -1 for the player, otherwise the enemy kind index |
| `target` | `int` | -1 for the player, otherwise the enemy kind index |
| `attack_id` | `StringName` | the attack used |
| `hit` | `bool` | |
| `damage` | `int` | 0 on a miss |
| `defeated` | `bool` | the target's health reached zero or less |
| `reach` | `Reach` | `enum Reach { REACHED, TOO_FAR, BLOCKED }`: `REACHED` for every rolled attack; `TOO_FAR` or `BLOCKED` for a player attack on an enemy it cannot reach (no roll, `hit` false, damage 0) |

### WorldState (changed)

| Field | Type | Meaning |
| --- | --- | --- |
| `player_health` | `int` | current health (0 without combat) |
| `rng_state` | `int` | state of the world's generator after the last roll; initial: a generator seeded with `combat.rng_seed` |
| `outcomes` | `Array[AttackOutcome]` | attacks of the last turn, in order; cleared at the start of each turn |
| `is_defeated() -> bool` | | combat exists and `player_health <= 0` |

`initial(world)` sets enemy kinds and health from the map kinds and kind maximums, enemy ids 0, 1, 2, ... over the
maps in world order and the starts in reading order (also without combat), the player's health to its maximum and
`rng_state` from the seed. `duplicate_state` / `equals` include the new fields (outcomes compared field
by field).

## WorldEngine (changed, state transitions)

Refusal rules: every action is refused (false, nothing changed, no signal) while `state.is_defeated()`.

`attack(attack_id, target) -> bool`:

1. Refuse without combat, while defeated, when the player has no attack `attack_id`, or when `target` holds no
   enemy of the current map.
2. Start the turn (clear `outcomes`, load `rng_state`).
   - When `Combat.in_range(player, target, attack.max_range)` is false: record an outcome with `reach` `TOO_FAR`
     (no roll).
   - Otherwise, when `max_range > 1` and `Combat.line_clear(layout, player, target)` is false: record an outcome with
     `reach` `BLOCKED` (no roll).
   - Otherwise resolve the attack against the target's kind; record the outcome (`REACHED`); subtract the damage; at
     zero or less remove the enemy (with home, kind, health, id).
3. Finish the turn (below); return true.

"Reachable" (used below): within range and, for `max_range > 1`, a clear line of fire.

`targets(attack_id) -> Array[Vector2i]`: the cells of the reachable enemies of the current map, nearest first
(Manhattan distance, then row, then column). Empty without combat or while defeated.

`enemy_ids(attack_id = &"") -> Array[int]`: the ids of the current map's enemies in the same order; with an attack
id only the reachable ones (empty for an unknown attack). Empty without combat or while defeated.

`enemy_at(cell) -> int`: the id of the current map's enemy on `cell`, or -1. `enemy_cell(id) -> Vector2i`: the cell
of the current map's enemy with that id, or `NO_CELL` (defeated, on another map or in transit).

`try_move` and `wait`: as in Spec 002, plus the defeat refusal and "start the turn" (clear outcomes) before acting.

Finish the turn (`t = turn`), changes to Spec 002 step 1:

1. For each map in world order, for each enemy in turn order:
   - current map, combat exists, enemy on one of the player's four neighbor cells: attack the player with the kind's
     first attack (resolve, record, subtract). If `player_health <= 0`: stop the turn here (skip the remaining
     enemies, the other maps and the arrivals), go to step 3;
   - otherwise as in Spec 002 (chase or walk home).
2. Arrivals as in Spec 002; the pursuer's `kind`, `health` and `id` go to the map with it.
3. Store `rng_state`; `turn = t + 1`; emit `state_changed` once.

Start of pursuit (Spec 002) moves the enemy's `kind`, `health` and `id` into the `Pursuer`.

`reset()`: `state = WorldState.initial(world)` (health, defeated enemies, ids and generator restored); emit.

Invariants after every turn (SC-005, replay test): the Spec 002 invariants, except that `enemy_count()` only goes
down, by the number of `defeated` enemy outcomes; every enemy's health between 1 and its kind's maximum; the
player's health at most its maximum; the five `MapState` lists of equal length; every id unique over the maps and
pursuers; no outcome for a turn that was refused.

## Targeting (`scripts/core/targeting.gd`, `RefCounted`, the player's selection)

Revised 2026-12-14 (research.md R13): no input modes; one selection shared by every attack.

| Member | Meaning |
| --- | --- |
| `NONE := -1` | no selection |
| `selected: int` | the selected enemy id, `NONE` at start |
| `auto_targeting: bool` | false at start; a player setting, kept by restart |
| `handle(action, ranked: Callable) -> Dictionary` | turns an action into a command `{kind: &"none" / &"move" / &"wait" / &"attack" / &"restart", direction: Vector2i, attack_id: StringName, enemy: int}`; `ranked.call(attack_id)` gives `WorldEngine.enemy_ids(attack_id)` and is called only when needed |
| `click(enemy_id)` | mouse selection: `enemy_id` -1 clears, the selected id changes nothing, another id becomes selected; never a command |
| `keep_only(ids: Array[int])` | clears the selection when `selected` is not in `ids` |
| `clear()` | `selected = NONE` |

`handle` transitions (`selected` before the action):

| Action | Condition | Result |
| --- | --- | --- |
| `move_*` | | command `move` with the direction (selection kept) |
| `wait_turn` | | command `wait` (selection kept) |
| `restart` | | `clear()`, command `restart` (`auto_targeting` kept) |
| `toggle_auto_target` | | `auto_targeting` flips, selection kept, command `none` |
| `cancel` | | `clear()`, command `none` |
| `attack_melee` / `fire` | `selected != NONE` | command `attack` with `attack_id` `&"melee"` / `&"ranged"` and `enemy` = `selected` (selection kept) |
| `attack_melee` / `fire` | `selected == NONE`, auto-targeting on | `selected = ranked(attack_id)[0]` when not empty; command `none` |
| `attack_melee` / `fire` | `selected == NONE`, auto-targeting off | command `none` |
| `target_next` | `ranked(&"")` empty | `clear()`, command `none` |
| `target_next` | `selected` in `ranked(&"")` | `selected` = the next id in the list (wraps), command `none` |
| `target_next` | otherwise | `selected = ranked(&"")[0]`, command `none` |
| other | | command `none` |

`WorldDemo` applies an `attack` command as `WorldEngine.attack(attack_id, enemy_cell(enemy))`. After every
`state_changed` it calls `clear()` when `current_map` changed (a pursuer standing on the crossed edge has distance 0,
arrives on the new map in the same turn and keeps its id, so `keep_only` alone would keep it selected), otherwise
`keep_only(enemy_ids())` (a defeated enemy); it draws the outline on `enemy_cell(selected)`.
