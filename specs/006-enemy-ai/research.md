# Research: Enemy AI

Spec: [spec.md](spec.md). Decisions R1 to R16; each has the decision, the rationale and the alternatives.

## R1 How the behaviors are organized (LimboAI or our own code)

**Decision**: no plugin. The behaviors are a small decision function in pure GDScript under `scripts/core/`: a new
`EnemyTurn` class (one enemy action: perception, mode, step) using `PathStep` (shortest ways) and `EnemyBehavior`
(the parsed initiative and personality data). The four modes (wandering, chasing, searching, fleeing) are an enum
recomputed at every action from the enemy's state, not a stored state machine with transitions of its own.

**Rationale**:
- The turn engine is synchronous and works on data arrays (`MapState`), not on nodes: an enemy is an index, not a
  `Node`. LimboAI's `BTPlayer` and `LimboHSM` tick per frame on a scene-tree agent; using them would mean creating
  nodes for enemies or calling the trees by hand on fake agents, and every enemy decision would leave `scripts/core/`
  (constitution II: game rules are pure GDScript, unit-tested headless).
- LimboAI 1.8.x ships as a C++ module (based on Godot 4.7) or a GDExtension (Godot 4.6 or newer); no release note
  names a GDExtension build tested on 4.7.2. Adopting it would add per-platform binaries to the public repository, a
  version pin, a `ci_setup` step and the extension's load in every headless test run, for four modes.
- The spec's decisions are a short ordered list (hostile? sees the player? flee-minded? last known cell? initiative?)
  that is easier to read, test and replay as one function than as a tree resource edited in an editor plugin.
- Constitution IV allows a plugin for AI behavior trees; it does not require one. LimboAI stays the candidate when
  behavior grows (bosses, skill choice, group tactics); `docs/TOOLS.md` keeps it listed as "evaluated, not adopted in
  Spec 006" with this reason.

**Alternatives considered**:
- LimboAI behavior trees driven by `BTPlayer` nodes per enemy: real-time ticking does not match the synchronous turn;
  rules leave `scripts/core/`.
- LimboAI trees ticked manually from `WorldEngine` with a fake agent: possible, but the trees still need the
  extension loaded in tests and their blackboard duplicates `MapState`; no gain for four modes.
- A stored state machine (Godot State Charts, already installed): transitions would duplicate what the mode
  computation already derives from the state; State Charts is reserved for turn phases (animations).

Sources: LimboAI README version table (github.com/limbonaut/limboai), Godot Asset Library entry "LimboAI: Behavior
Trees & State Machines (Godot 4.6+)".

## R2 Shortest way and the tie-break order

**Decision**: `PathStep.step_toward(layout, from, goal, blocked) -> Vector2i` runs a breadth-first search from the
goal over floor cells (four directions, walls block, the goal cell is the source even when it is occupied) and stops
as soon as `from` is labeled. The candidate first steps are the neighbors of `from` whose distance is one less than
`from`'s, tried in this fixed order:
1. the step the Spec 001 greedy rule would take (along the axis with the larger distance to the goal, horizontal on a
   tie);
2. the other axis toward the goal;
3. the remaining two directions in the order right, left, down, up.

The first candidate that is floor and not in `blocked` is the step; none means `from` (no move).

**Rationale**: FR-001 asks for a shortest way with one fixed tie-break. Starting the order with the greedy step means
that on open floor, where the greedy step is already a shortest step, the chosen step is exactly the Spec 001 / 005
step; only situations where walls make the greedy step wrong or impossible change. Most existing Spec 002 / 003 / 005
tests therefore keep their results (R13). The breadth-first search from the goal labels every cell at distance
`d - 1` before any cell at distance `d`, so stopping when `from` is labeled already knows every candidate; on the
demo maps most searches stop after a few dozen cells (R15).

**Alternatives considered**:
- A* from the enemy to the goal: the same result on a uniform grid, but its tie-breaks follow the open-list order and
  are harder to state; no speed need on maps of at most 880 cells.
- A fixed direction order only (right, left, down, up): simpler, but changes enemy steps on open floor and would
  break many existing assertions for no gameplay reason.
- Precomputed all-pairs distances per map: 880 x 880 entries per map; unnecessary.

## R3 Blocked steps, refusals and the occupied home

**Decision**:
- `blocked` holds every enemy of the map (the cells already moved to by enemies earlier in turn order) and the player
  when on that map; ways are searched on walls only (spec: other actors are obstacles only for the first step).
- A step is refused when no candidate is free or the goal is unreachable. Refusal matters only for searching (Spec
  005: forget the last known cell) and wandering (drop the wander cell, R6).
- The walk home: an enemy next to its home cell while another enemy or the player stands on it has arrived (FR-002
  exception); the walk home never counts as refused, since no rule reacts to it.
- Chasing: the goal is the player's cell. An enemy next to the player attacks with combat, otherwise stays (the
  player's cell is in `blocked`); a chase step that cannot move just stays.

**Rationale**: keeps the Spec 005 forgetting rule and turn-order rule unchanged; only the choice of step is new.

**Alternatives considered**: treating other enemies as walls in the search (enemies would take long detours around a
friend standing in a corridor and the result would change with every move of the others); waiting several turns
before forgetting (a new tunable that the spec does not ask for).

## R4 One distance field from the player per turn

**Decision**: chasing and fleeing both need distances from the player's cell. `EnemyTurn` computes the full
breadth-first distance field from the player on the current map once per turn, lazily on the first enemy that needs
it, after the player's action (the player does not move during the enemies' part). Searching, wandering and walking
home use the early-exit search of R2 from their own goal.

**Rationale**: the player's cell is the most common goal; one full field (880 cells at most) replaces up to 12 searches.

**Alternatives considered**: one search per enemy (simpler but up to 12 times the work); caching fields across turns
(the player moves every turn; walls never change, but the source does).

## R5 The flee step and the cornered rule

**Decision**: a flee-minded enemy that sees the player takes the free neighbor cell with the largest distance in the
player field (R4), when that distance is larger than its current cell's; a cell the field does not reach counts as
farther than every reached cell. Ties follow the order right, left, down, up. With no such cell (cornered) it attacks
the player when next to them in a world with combat, otherwise stays.

**Rationale**: FR-007 and US4 scenarios 1 and 2. Distances along floor (not straight-line) make a fleeing enemy leave
a dead end through its exit instead of pressing into its far wall.

**Alternatives considered**: maximize straight-line distance (runs into dead ends); flee several cells ahead with a
"safety map" (Dijkstra maps with a negative factor, a well-known roguelike technique): better long-range escapes, but
more code and tuning; noted for a later spec if fleeing looks poor in playtests.

## R6 Wandering

**Decision**:
- Candidates: the floor cells whose breadth-first distance from the enemy's home is at most `wander_radius`
  (`PathStep.cells_within(layout, home, radius)`), in row-major order, without the enemy's current cell. Occupied
  cells are not removed (spec: a taken wander cell is dropped when tried).
- Pick: `rng.randi_range(0, count - 1)` on the behavior generator (R7); no candidate makes the action a pause.
- Arrival: the step that lands on the wander cell clears it and draws the pause `rng.randi_range(pause_min,
  pause_max)`; each later action with a pause above 0 stays and counts it down; at 0 the next action picks again.
- A refused step toward the wander cell, or a wander cell taken by another enemy or the player at that moment, clears
  the wander cell without drawing a pause; the next action picks again.
- Initiative low or `wander_radius` 0: no wander cell, no pause, no draw: the Spec 005 walk home (R3).
- Becoming hostile, chasing or fleeing clears the wander cell and the pause.

**Rationale**: FR-004 and US2 scenarios 1 to 7, with every random draw made at a defined moment in turn order so a
replay repeats it (FR-009).

**Alternatives considered**: a random step each turn (jittery, no visible destination); wander cells by straight-line
radius (could pick cells behind a wall far away by walking distance).

## R7 The behavior random generator

**Decision**: `BehaviorResource.rng_seed` (int, default 0) seeds a second `RandomNumberGenerator` in `WorldEngine`;
its state is `WorldState.behavior_rng_state`, loaded in `_begin_turn` and stored in `_finish_turn` like the combat
generator (`rng_state`). Draws happen only for wander picks and pauses, in turn order. `reset()` reseeds it.

**Rationale**: FR-009 requires a separate seeded generator whose state is part of the world state; separate from
combat so tuning wandering does not change attack rolls (spec edge case).

**Alternatives considered**: one shared generator (wander tuning would change every later hit roll and break the
combat replay expectations); deriving wander from a hash of (turn, enemy id) (deterministic but not a "seeded
generator in the data" and harder to reason about).

## R8 Initiative, hostility and provocation

**Decision**:
- `MapState.hostile` (per enemy, bool): true at the start for high initiative, false for medium and low; set by
  `WorldState.initial` and `reset()`; carried by `Pursuer`.
- Provocation happens in `WorldEngine._strike_enemy`, which runs only for a `REACHED` attack (a roll, hit or miss): a
  surviving peaceful enemy becomes hostile; every surviving hostile enemy that is not flee-minded (R9) then records
  the player's cell as its last known cell; the wander cell and pause are cleared. `TOO_FAR` and `BLOCKED` attempts
  change nothing (owner confirmation 1).
- A peaceful enemy never reads perception: it is always in the wandering mode (walk home for low initiative).
- `_perceive_departure` and `_start_pursuit` skip peaceful and flee-minded enemies.

**Rationale**: FR-006 and US3, with provocation tied to the existing reach outcome so no new attack rule is needed.
The enemy acts after the player in the same turn, which is "its next action" of US3 scenario 4.

**Alternatives considered**: provocation for every attempt, reachable or not (owner chose rolled attacks only);
hostility as a mode (it is independent of the mode: a hostile enemy can wander).

## R9 Personality and flee-mindedness

**Decision**: `EnemyBehavior.flee_minded(kind, health, max_health) -> bool`: on-sight personalities always; wounded
personalities when `health * 100 <= max_health * threshold` (integer, no rounding; never without combat); never
otherwise. `EnemyTurn` checks it at the start of every action of a hostile enemy, in `_strike_enemy` after the damage
and in the departure check. A flee-minded enemy has its last known cell cleared at each of these points.

**Rationale**: FR-007's definition does not depend on sight; checking at every point where a last known cell could be
recorded or used makes "a flee-minded enemy never keeps a last known cell" hold everywhere (review C10, C13).

**Alternatives considered**: storing a "fleeing" flag set when the threshold is crossed (redundant with health, which
never regenerates in this feature, and one more field to keep in sync).

## R10 Behavior data format

**Decision**: a new optional `WorldResource.behavior: BehaviorResource` with `rng_seed`, `wander_radius`,
`pause_min`, `pause_max`, `default_personality` (StringName), `default_initiative` (StringName) and `personalities:
Array[PersonalityResource]` (`id`, `flee` StringName, `wounded_threshold` int). `CombatantResource` gains
`personality` and `initiative` (StringName, empty = the world's default). Text values (`&"high"`, `&"on_sight"`)
rather than integers, so a data file reads clearly and an unknown value can be named in a message. A new
`BehaviorParser` validates them and builds `EnemyBehavior`; messages B1 to B14 in
[contracts/behavior-format.md](contracts/behavior-format.md).

**Rationale**: FR-008; the same pattern as `combat` and `vision` (optional sub-resource on the world, per-kind
override on `CombatantResource`, Spec 005 R5). Initiative and personality are per kind (owner confirmation 3).

**Alternatives considered**: enums as `@export_enum` integers (unreadable in `.tres`, an out-of-range integer is a
less helpful message); personalities as separate `.tres` files in `data/` (more files for three small records; can
come later when kinds move to their own files in Spec 007).

## R11 Defaults when the world has no behavior data

**Decision**: `World.behavior` is always an `EnemyBehavior`. Without behavior data it is built in: every kind high
initiative, flee rule never, wander radius 0, pauses 0..0, seed 0; `World.has_behavior` is false. A world without
vision data cannot have behavior data (message B1).

**Rationale**: FR-005 and US5 scenario 3: unchanged Spec 005 worlds load and behave as before, with pathfinding;
the engine has one code path instead of null checks.

**Alternatives considered**: `World.behavior = null` with checks everywhere (more branches, more chances to differ).

## R12 Worlds without vision

**Decision**: keep the Spec 002 / 003 structure (current map: every enemy chases or attacks; other maps: walk home)
but take every step with `PathStep.step_toward` instead of `EnemyStep.step_toward`. `EnemyStep` stays for
`TurnEngine` (the Spec 001 demo, FR-010).

**Rationale**: the spec's edge case "now by the shortest way" without vision; `TurnEngine` is untouched.

**Alternatives considered**: keep the greedy step without vision (contradicts the spec edge case and US5 scenario 3).

## R13 Effect on existing tests (Constitution III)

**Decision**: the change of step rule is a spec decision, so the few existing assertions that encode "a wall stops
the enemy" change with it. They are listed here and in the plan, approved by the owner on 2026-12-15, changed in
their own task, and visible in the assertion report:
- `tests/core/world_walk_home_test.gd` `test_a_wall_in_the_way_stops_the_walk`: becomes "walks around the wall" (a new
  name and the cells of the shortest way).
- `tests/core/world_perception_test.gd` `test_a_refused_step_clears_the_memory_and_the_walk_home_starts_next`: the
  wall no longer refuses the step (the enemy walks around); the test keeps its purpose with a map where the step is
  refused by an enemy or an unreachable cell.
- `tests/core/world_vision_replay_test.gd`: its expected-step model calls `EnemyStep.step_toward`; it is changed to
  `PathStep.step_toward` (the model follows the rule it checks), every assertion kept.
- Any other suite whose expected cells change is reported by the first full test run after the switch (T-task
  "switch the step rule") and brought to the owner before its assertions change; none is expected from R2's greedy
  first tie-break, because the other Spec 002 / 003 / 005 movement tests run on open floor or check refusals.
- `tests/core/enemy_step_test.gd` and `turn_engine_test.gd` are untouched (Spec 001 keeps `EnemyStep`).

**Found by the first full run** (T018, 2026-12-15): the three tests above failed as expected
(`world_vision_replay_test` passed even with its old model; its model was switched as approved). Three further tests
failed and were brought to the owner, who approved on 2026-12-15:
- `tests/core/world_engine_test.gd` `test_one_map_world_matches_the_turn_engine`: compares the world engine with
  `TurnEngine` step by step on `demo_map`; the two rules differ at walls (R12). The parity now runs on `demo_map` with
  its inner walls cleared, where both rules agree; every assertion kept.
- `tests/scenes/world_demo_targeting_test.gd` `test_the_outline_follows_the_selected_enemy`: enemy 0 now walks around
  its wall to (3, 1) and holds the selected enemy 1 in place; the test selects the moving enemy 2 instead (two
  assertions name the other enemy, same meaning).
- `tests/core/world_combat_replay_test.gd`: the seeded run changed (no blocked shot, 83 accepted turns); the seed
  moved to 20261255, the first later seed meeting every unchanged threshold.

**Found with provocation** (T028, 2026-12-15): `tests/core/world_vision_replay_test.gd` failed because its model did
not know the owner-confirmed rule that a rolled attack records the player's cell (clarification 2, R8). The model now
applies that rule to the attacked id; no assertion changed.

**Found with the demo data** (T038, 2026-12-15): `tests/data/demo_world_test.gd`
`test_the_combat_data_parses_with_two_kinds` became `test_the_combat_data_parses_with_three_kinds` (the scavenger
added, the raider and brute checks kept), approved by the owner; marsh keeps three enemy starts because the owner chose
to turn its raider at (10, 3) into the scavenger. `tests/core/vision_symmetry_test.gd` parses the shipped maps with the
glyphs `EBS` instead of `EB` (no assertion changed).

**Rationale**: Constitution III forbids loosening assertions to pass; changing an assertion because the specified
behavior changed is allowed only with the owner's explicit approval, which the design confirmation asks for.

**Alternatives considered**: keep the greedy step when the world has no behavior data, so no old test changes
(contradicts the owner-approved spec, US5 scenario 3 and the no-vision edge case).

## R14 Demo data and presentation

**Decision**:
- `data/world/demo_world.tres` gets a `BehaviorResource`: seed 20261215, wander radius 4, pauses 1..3, personalities
  `steadfast` (never), `cautious` (wounded, 40) and `timid` (on sight); default personality `steadfast`, default
  initiative `high`.
- `data/combat/demo_combat.tres`: `raider` high + `cautious`; `brute` low + `steadfast` (a peaceful heavy that fights
  only when attacked); a new kind `scavenger` (glyph `S`, 4 health, a weak melee attack) medium + `timid`.
- Two `S` cells are added to the demo maps (woods and marsh); the existing walls already give corridors for the
  walk-around and the dead ends for cornering. The edits are listed in the quickstart.
- New translation key `enemy.demo.scavenger.name` (`zh_TW` proposed as the scavenger's name, confirmed by the owner
  before implementation; `en` "Scavenger").
- `MapView`: a third kind color; peaceful enemies are drawn as a smaller square (`peaceful_inset`), so the owner can
  tell them apart in the playtest (FR-011 MAY); `show_state` gains an optional `hostile` list and `enemy_peaceful(i)`
  for scene tests. No mode display (no new art).

**Rationale**: SC-005 needs every initiative and every personality visible on the demo maps; values are tuned later
in data.

**Alternatives considered**: reuse only the two existing kinds (cannot show three initiatives and three
personalities at once); show the mode as text over enemies (new art and HUD text for a debugging aid).

## R15 Performance (SC-004)

**Decision**: a performance suite on a fixed 40 x 22 map with walls and 12 enemies (4 wandering, 4 hostile
chasers, 4 flee-minded), player range 8, enemy range 6, wander radius 6; median of 100 turns after 10 warm-up turns,
limit 5 ms, timing the whole `wait()` (enemy decisions, perception and the view update). The player cannot be
defeated in the run (large health in the fixture), every timed `wait()` advances the turn, and the test asserts the
mode mix over the timed turns, so the measurement covers wandering, chasing and fleeing (design review C03). Costs: one full field from
the player per turn (R4), early-exit searches for the other goals (R2), and the wander candidate search only on a
pick.

**Rationale**: Spec 005 measured 759 us for perception and view on the same map size; a full breadth-first search
over 880 cells with four neighbors is a few thousand array reads, so 12 enemies stay well within the limit.

**Alternatives considered**: caching wander candidate lists per home (homes change only after pursuit; add if the
measurement asks for it).

## R16 Tests

**Decision**: tests first for `scripts/core/`, split by topic (gdlint: at most 20 public methods per file):
`path_step_test.gd` (shortest ways, tie-break, unreachable, blocked, cells within), `path_step_exhaustive_test.gd`
(SC-001 on the shipped maps and test maps), `behavior_parser_test.gd` (B1 to B14, defaults, no-behavior worlds),
`world_wander_test.gd`, `world_initiative_test.gd`, `world_flee_test.gd`, `world_path_chase_test.gd`,
`world_behavior_pursuit_test.gd`, `world_behavior_state_test.gd` (FR-011), `world_behavior_replay_test.gd` (SC-002,
SC-003), `world_behavior_performance_test.gd` (SC-004), `world_behavior_data_test.gd` (SC-006), plus
`tests/data/demo_world_test.gd` additions and `tests/scenes/world_demo_behavior_test.gd` (peaceful drawing). Shared
builders in `tests/core/behavior_fixtures.gd`.

**Rationale**: constitution II: every FR, scenario and SC has an automated test; only SC-005 (the owner sees the
behaviors in a playtest) is a judgment of play.

**Alternatives considered**: one large behavior suite (exceeds the lint limits, slower to read).
