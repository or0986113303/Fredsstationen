# Research: Turn-Based Combat

Decisions for [plan.md](plan.md). Each entry: decision, rationale, alternatives considered.

## R1. One attack rule for every attack

**Decision**: An attack is data (`AttackResource`: `id`, `max_range`, `accuracy`, `damage_min`, `damage_max`). Every
player attack goes through `WorldEngine.attack(attack_id, target) -> bool`; enemies use the same resolution
(`Combat.resolve`) with their own first attack. Input chooses only the attack id (`&"melee"` for the attack key,
`&"ranged"` for the mouse and auto-targeting) and the target cell.

**Rationale**: Owner correction to the spec: a separate attack key so normal attacks and later skills plug in
without reworking input or rules. A skill becomes one more `AttackResource` (later with effects) and one more input
binding; the rule, the outcome record and the HUD line stay.

**Alternatives considered**: bump-to-attack in `try_move` (rejected by the owner: it ties attacking to movement);
one method per attack kind (`melee(direction)`, `shoot(target)`): every skill would add a method and a code path.

## R2. Hit and damage formulas

**Decision**:
- hit chance (percent) = clamp(attack.accuracy - target.evasion, rules.hit_chance_min, rules.hit_chance_max);
- hit when `rng.randi_range(1, 100) <= hit chance`;
- on a hit, damage = max(1, `rng.randi_range(damage_min, damage_max)` - target.defense); no damage roll on a miss.

**Rationale**: Owner answer (hit chance plus damage range). Accuracy against evasion is the simplest pair the owner
can tune per kind; the bounds (demo 5 and 95) keep every attack uncertain but never hopeless. "At least 1" (spec edge
case) keeps a hit meaningful against high defense. Skipping the damage roll on a miss keeps the roll sequence short
and easy to reason about in tests.

**Alternatives considered**: hit chance as a ratio accuracy / (accuracy + evasion) (smooth, but harder to read in
data); armor as a percentage reduction (harder to tune with small numbers); critical hits (later, with skills).

## R3. Seeded generator in the world state

**Decision**: `CombatResource.rng_seed` seeds one `RandomNumberGenerator`. `WorldState.rng_state` holds its `state`
(an int); `WorldEngine` sets `rng.state` from the world state before each turn's rolls and stores it back after, so
`duplicate_state`, `equals` and `reset` include the generator. Roll order: the player's attack, then the current
map's enemies in turn order; hit roll before damage roll.

**Rationale**: Constitution V and FR-009: a restart repeats every roll, a replay gives equal states (SC-004). Keeping
the state as an int makes the world state copyable and comparable as before and is ready for the runtime save layer
(Spec 013).

**Alternatives considered**: a generator object owned by the engine (not part of `equals`, so a replay test could not
catch drift); a fixed pseudo-random table (no reason to differ from Godot's PCG generator); a random seed per run
(roguelike runs should vary eventually, but that is Spec 008's seeded RNG decision; the demo keeps the data seed).

## R4. Range, adjacency and line of fire

**Decision**: Range is the Manhattan distance (melee range 1 = the four neighbor cells, matching four-direction
movement). Line of fire: the cells of a Bresenham line between the two cell centers, endpoints excluded, must not be
walls; enemies do not block the line. A target must be an enemy on the current map within range with a line of fire.
`WorldEngine.targets(attack_id)` lists the valid target cells, nearest first (Manhattan distance, then row, then
column).

**Rationale**: Manhattan matches the movement and makes "melee range 1" exactly the spec's "next to". Bresenham is
symmetric enough for a placeholder and cheap; field of view (Spec 004) will define one visibility rule and may
replace it. Not letting enemies block keeps the first version simple; the spec only requires walls to block.

**Alternatives considered**: Chebyshev distance (diagonal melee, contradicts four-direction adjacency); Euclidean
range (round areas, harder to read on a grid); symmetric shadowcasting now (belongs to Spec 004).

## R5. Enemy attack and defeat in the turn

**Decision**: In the chase of the current map, an enemy whose cell is one of the player's four neighbor cells attacks
the player with its first attack instead of stepping. When the player's health reaches zero, the rest of the turn is
skipped (remaining enemies, other maps' walk home, arrivals), the turn count still goes up and `state_changed` is
emitted. While defeated, `try_move`, `wait` and `attack` are refused (return false, no signal); `reset` works.

**Rationale**: FR-005 and FR-006; "the world stops" is simplest when nothing else moves after the defeat. Using the
first attack keeps enemy choice trivial until Spec 005 (behavior trees) picks attacks.

**Alternatives considered**: finish the turn after the defeat (moves pieces the player can no longer act on); enemies
choosing among attacks (needs AI, Spec 005).

## R6. Health and kinds in the world state

**Decision**: `MapState` gains `kinds: Array[int]` (index into the combat's enemy kinds) and `health: Array[int]`,
same index as `enemies` and `homes`; `add(cell, home, kind, health)` and `remove(index)` keep the four lists aligned.
`Pursuer` gains `kind` and `health`, so an enemy keeps its health across a pursuit. `WorldState` gains
`player_health`. A defeated enemy is removed with `remove(index)`, so `enemy_count()` goes down only by defeats.

**Rationale**: Health belongs to the actor, which moves between maps (pursuit). Parallel arrays follow the existing
`enemies` / `homes` pattern and keep `duplicate_state` / `equals` straightforward.

**Alternatives considered**: an `Enemy` object per enemy (cleaner, but a larger refactor of Spec 002 code and tests
now; worth it when enemies gain more state in Spec 005); health in a dictionary keyed by cell (breaks when enemies
move).

## R7. Enemy kinds in the map rows

**Decision**: Each `CombatantResource` of an enemy kind has a one-character `glyph`. `MapLayoutParser.parse(rows,
require_player, enemy_glyphs = "E")` accepts any of those glyphs as an enemy start and records the glyph per start
(`MapLayout.enemy_glyphs`, same index as `enemy_starts`). `WorldParser` passes the glyphs of the world's combat data
(or `"E"` without combat) and maps glyphs to kind indexes. The demo uses `E` (raider, the default kind) and `B`
(brute).

**Rationale**: The map stays readable in one place (the rows), like the walls and starts; adding a kind is a data
entry plus a letter. Default arguments keep every Spec 001 / 002 call and test unchanged.

**Alternatives considered**: a list of kinds per map in reading order (fragile when a row is edited); a separate
enemy placement list with cells (duplicates the position data of the rows).

## R8. No combat without combat data

**Decision**: `WorldResource.combat` is optional. Without it, `World.combat` is null and `WorldEngine` keeps the
Spec 002 rules: no attacks (`attack` refused), enemies next to the player stay, no health on the HUD. The demo world
has combat data.

**Rationale**: Constitution III: the Spec 002 tests (built with `world_fixtures.gd`, which has no combat data) stay
unchanged and keep checking the movement rules; the Spec 002 replay on its tour world stays valid (no defeat ends
it). Tests of combat build worlds with explicit combat data.

**Alternatives considered**: combat required in every world (forces edits to every Spec 002 fixture and test, and a
very high player health in the tour world to keep its replay crossing).

## R9. Combat data validation

**Decision**: `CombatParser.parse(resource) -> CombatParseResult` (`combat`, `errors`) collects every problem in a
fixed order (contracts/combat-format.md); `WorldParser` adds them as world errors with the prefix `combat: `, so the
demo shows the existing data error (`ui.demo.map_error`) and logs each message. Checks include: hit bounds within 0 to
100 and min <= max; every combatant's health >= 1, defense >= 0, evasion 0 to 100; every attack's id set and unique
within its combatant, range >= 1, accuracy 0 to 100, 0 <= damage_min <= damage_max; enemy kinds non-empty, unique
ids and glyphs, glyphs one character other than `#`, `.`, `@`; the player has attacks `melee` (range 1) and `ranged`;
every enemy kind has at least one attack; a map glyph that is no kind is reported by the map parser as an unknown
character.

**Rationale**: FR-010 and SC-005 (every invalid value named). The same pattern as `WorldParser` (all problems, English
messages), so the owner fixes data in one pass.

**Alternatives considered**: fail on the first error (slower to fix data); silently clamp values (hides data
mistakes).

## R10. Input: attack key, mouse, auto-targeting

**Superseded on 2026-12-14 by R13** (owner change after the User Story 2 playtest): the modes `MELEE_DIRECTION`
and `AUTO_MARKED`, the `confirm` action and "a click shoots" are gone. Kept from this entry: the actions
`attack_melee` (F), `fire` (E), `target_next` (Tab), `cancel` (Escape), `toggle_auto_target` (T), one action per
frame without repeat, and the input logic as a pure class `Targeting`. The original decision, for the record:

**Decision (2026-12-13)**: New actions `attack_melee` (F), `fire` (E), `target_next` (Tab), `confirm` (Enter), `cancel`
(Escape), `toggle_auto_target` (T). `TurnInput` handles them like the existing actions (one per frame, no repeat).
The mode logic is a pure class `Targeting` (`scripts/core/targeting.gd`): modes `NONE`, `MELEE_DIRECTION`,
`AUTO_MARKED`; it turns an action into a command for the demo (`move`, `wait`, `attack(id, cell)`, `restart`, or
nothing) and holds the marked cell. The mouse: `WorldDemo` converts a left click with `MapView.cell_at` and, only
while auto-targeting is off, asks `Targeting` for `attack(&"ranged", cell)` when the cell is a valid ranged target.

**Rationale**: Owner answers (separate attack key; mouse by default; a hotkey for auto-targeting that turns the mouse
off). Keeping the modes in a pure class makes every key sequence unit-testable (Constitution II) and keeps the node
script thin. E and F sit next to WASD; Tab, Enter and Escape are the common target, confirm and cancel keys.

**Alternatives considered**: the mode logic inside `WorldDemo` (testable only through scene tests); Godot's input
remapping UI now (Spec 014).

## R11. Demo rebalance

**Decision**: Two kinds: raider (`E`, the default: health 6, defense 0, evasion 10, melee accuracy 70, damage 1-3)
and brute (`B`: health 12, defense 1, evasion 0, melee accuracy 60, damage 2-4). Player: health 20, defense 1,
evasion 15, melee accuracy 80 damage 2-4, ranged range 6 accuracy 70 damage 1-3. Hit bounds 5 and 95, seed 20261213.
Maps keep their walls and openings; each gets two or three enemies (one brute on two maps), none closer than 6 cells
to the player start. Final values are tuned in the owner's playtest (SC-003) by editing the data only.

**Rationale**: Spec 002 showed three raiders corner the player; with combat the player wins one-on-one fights most of
the time (about 3 turns to defeat a raider, about 7 turns for a raider to defeat the player alone) but loses to a
careless group. The numbers are a starting point, not a balance claim.

**Alternatives considered**: keep the enemy counts and only add combat (likely still overwhelming at the start);
many kinds now (enemy variety is Spec 005 / 006).

## R13. One shared selection, followed by a stable enemy id

**Decision**: `Targeting` holds `selected` (an enemy id, -1 for none) and `auto_targeting`; there are no modes.
- Every enemy gets an id when the world state is built (`WorldState.initial`: 0, 1, 2, ... over the maps in world
  order and the starts in reading order). `MapState` gains `ids` (a fifth list aligned with `enemies`, `homes`,
  `kinds`, `health`), `Pursuer` gains `id`, so an enemy keeps its id when it moves and when it pursues the player to
  another map. Ids are never reused before a restart; `reset` rebuilds the same ids.
- `WorldEngine` answers three queries on the current map: `enemy_at(cell) -> int` (id or -1), `enemy_cell(id) ->
  Vector2i` (or `NO_CELL`) and `enemy_ids(attack_id = &"") -> Array[int]` (every enemy, or with an attack id only
  those it can reach, nearest first, then row, then column, as `targets`).
- `Targeting.handle(action, ranked)` turns a key into a command; `ranked` is `WorldEngine.enemy_ids`. F / E with a
  selection give `attack(&"melee" / &"ranged", selected)`; with none and auto-targeting on they select
  `ranked(attack_id)[0]`; otherwise nothing. Tab selects the next of `ranked(&"")` (wraps; the nearest when nothing
  or a vanished enemy is selected). Esc clears. T flips the switch and keeps the selection. Restart clears the
  selection and keeps the switch. Moves and wait pass through unchanged.
- `Targeting.click(enemy_id)`: another enemy is selected, the selected one changes nothing, -1 (empty cell, wall,
  outside the map) clears. A click never gives an attack; it works with auto-targeting on or off.
- `Targeting.keep_only(ids)`: clears the selection when its id is not in `ids`. `WorldDemo` calls it after every
  turn and reset with `enemy_ids()` (the enemy was defeated), and `clear()` when the current map changed (a pursuer
  on the crossed edge arrives in the same turn with its id, so `keep_only` alone would keep it), and draws the outline on
  `enemy_cell(selected)`. `WorldDemo` turns an attack command into `WorldEngine.attack(attack_id,
  enemy_cell(selected))`.

**Rationale**: Owner change of 2026-12-14 (spec "Session 2026-12-14"). Enemies move every turn, so a cell cannot
name the selected enemy; an index into `MapState` shifts when an enemy is removed. A stable id is the smallest
identity that survives both and is copied and compared with the state like the other lists. The engine keeps its
cell-based `attack` (one attack rule, R1) and stays free of input concerns; the selection is input state in
`Targeting`, testable without a scene.

**Alternatives considered**: selection by cell, moved by the demo after each turn by guessing the enemy's step
(fragile with several enemies moving); selection by `MapState` index (shifts on removal and on pursuit); an `Enemy`
object per enemy (R6 alternative, still too large a refactor now); the selection inside `WorldState` (it is a player
input choice, not world state; replays and `equals` would depend on UI).

## R14. An unreachable attack uses the turn

**Decision**: `WorldEngine.attack(attack_id, target)` refuses (false, no turn, no signal) only without combat, while
defeated, for an unknown attack id, or when `target` holds no enemy of the current map. An enemy out of range, or for
`max_range > 1` behind a wall on the line of fire, is attacked "in vain": the turn starts, one `AttackOutcome` with
`reach` `TOO_FAR` or `BLOCKED` (checked in that order), `hit` false and damage 0 is recorded, no roll is taken, and
the turn finishes (enemies act, turn + 1, one signal). The HUD line uses `combat.log.too_far` and
`combat.log.blocked`.

**Rationale**: Owner answer of 2026-12-14: any enemy can be selected, and pressing an attack key on one that cannot
be reached costs the turn, with the reason on the HUD. Taking no roll keeps the roll sequence equal to "only real
attacks roll", so R3's order is unchanged. `targets` and `enemy_ids(attack_id)` still list only reachable enemies:
auto-targeting selects only enemies the attack can reach.

**Alternatives considered**: refuse the attack without a turn (the Spec 003 rule before the change; rejected by the
owner); take the hit roll anyway (a roll without effect only shifts later rolls).

## R12. Test map

| Requirement / criterion | Test |
| --- | --- |
| FR-001, FR-010, US3-2, SC-005 (messages) | `combat_parser_test.gd`, `combat_parser_attack_test.gd`: one test per message; `world_combat_state_test.gd`: world-level combat parsing and state fields; `world_parser_test.gd` stays |
| FR-003, R2, R3, R4 | `combat_test.gd`: hit chance bounds, damage minimum 1, no damage roll on a miss, seeded roll sequence, Manhattan range, line of fire with walls |
| FR-002, FR-002a, FR-007, FR-007c, US1-1, US1-2, US1-4, US2-1..3 | `world_combat_test.gd`: melee on a neighbor, too far uses the turn, refused attacks (no enemy, wall, off the map, unknown attack), move into an enemy still refused; `world_ranged_test.gd`: ranged, line of fire, too far and blocked use the turn without a roll, `targets`; `world_enemy_id_test.gd`: ids from `initial`, kept by moves, removal and pursuit, `enemy_at`, `enemy_cell`, `enemy_ids` with and without an attack id |
| FR-004, FR-005, FR-006, FR-011, US1-6..8, edge cases | `world_combat_test.gd` (removal) and `world_enemy_attack_test.gd`: removal with home, enemy attack instead of step, defeat skips the rest of the turn, refused actions while defeated, reset restores health and defeated enemies, pursuit keeps health |
| SC-002 | `world_combat_data_test.gd`: each documented value changed in the resources changes the rules' result |
| FR-009, US1-9, SC-004, SC-005 | `world_combat_replay_test.gd`: 200 actions with at least 20 attacks (through `Targeting` and the engine, as the demo does) run twice give equal states; invariants after every turn (health within bounds, no defeated enemy left, the five lists aligned, the selection none or an enemy of the current map) |
| FR-007a, FR-007b, US1-3, US1-5, US2-4..7, selection edge cases | `targeting_test.gd` (keys: moves, wait, restart, F / E with and without a selection, auto-targeting on and off, Esc, T keeps the selection), `targeting_select_test.gd` (Tab order and wrap, clicks, `keep_only`) `world_demo_targeting_test.gd` (click selects and draws the outline, F attacks the selected enemy, the selection follows a moving enemy, cleared on defeat, on a map change (also when the selected enemy pursues across the edge), empty-cell click and restart; T label) and `world_demo_ranged_test.gd` (E on the selection, too far and blocked lines, auto-targeting E selects then shoots) |
| FR-008, US3-1 | `world_demo_combat_test.gd`: health label, combat line for hit, miss, too far, blocked, defeated, player defeated, auto-target label; zh_TW text through code points |
| R7 | `map_layout_parser_test.gd`: glyph cases with the default argument unchanged |
| FR-012, US3-1, US3-3 | `demo_world_test.gd`: the combat data parses, kinds and glyphs present, no enemy within 6 cells of the start; balance itself is the owner's playtest (SC-003) |
| R8 | every Spec 002 suite unchanged and passing (no combat data) |
| FR-013 | all rule tests above run without a scene |
