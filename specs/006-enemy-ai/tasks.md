---

description: "Task list for Spec 006 enemy AI"
---

# Tasks: Enemy AI

**Input**: Design documents from `/specs/006-enemy-ai/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/

**Tests**: REQUIRED (Constitution II, Testability First). Every phase that adds or changes logic
starts with its test tasks. Rules go into `scripts/core/` with GdUnit4 unit tests; scene wiring is
covered by headless scene tests where possible; a playtest or manual check is never the only
verification of a task.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

**Template note**: Fredsstationen override of the Spec Kit 1.5.0 built-in tasks template (ported
from fin_chart's override). Merge upstream changes by hand after a Spec Kit upgrade.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

- Godot single project: `scripts/core/`, `scripts/nodes/`, `scenes/`, `data/`, `translations/` and
  `tests/` at repository root (see `plan.md` Project Structure)
- Game values go into `data/`, player-facing text into `translations/` by key (Constitution V, VI)

## Phase Rules (apply to every phase)

- Test tasks come before the implementation tasks they cover; run them and confirm they fail first.
- The last task of every phase is: "Run the checks listed in `CLAUDE.md`; on failure read the logs,
  explain the root cause and fix until every check passes."
- Three failed rounds on the same problem: stop and report to the owner.
- Test suites stay at 20 test functions or fewer (gdlint `max-public-methods`); a suite that would pass it is split
  by topic and the split is noted in the task.
- Existing suites change only as approved by the owner on 2026-12-15 (research.md R13, task T020) or by additions
  (`tests/data/demo_world_test.gd`, T036). Any other existing assertion that fails after the step-rule switch is
  reported to the owner before it is changed (Constitution III). `tests/core/enemy_step_test.gd` and
  `tests/core/turn_engine_test.gd` never change.
- Implementation starts only after the owner confirmed the design (Constitution I) and the `design-review` stage is
  closed.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: The data-format resources (plain fields, no rules) and the test builders every behavior suite uses

- [X] T001 [P] Create `scripts/core/personality_resource.gd` (`PersonalityResource`) with data-model.md
  `PersonalityResource.id`, `PersonalityResource.flee`, `PersonalityResource.wounded_threshold`, and
  `scripts/core/behavior_resource.gd` (`BehaviorResource`) with data-model.md `BehaviorResource.rng_seed`,
  `BehaviorResource.wander_radius`, `BehaviorResource.pause_min`, `BehaviorResource.pause_max`,
  `BehaviorResource.default_personality`, `BehaviorResource.default_initiative`, `BehaviorResource.personalities`
  (defaults only; validation is T009)
- [X] T002 [P] Add data-model.md `WorldResource.behavior` to `scripts/core/world_resource.gd` and data-model.md
  `CombatantResource.personality`, `CombatantResource.initiative` to `scripts/core/combatant_resource.gd` (doc
  comments per contracts/behavior-format.md)
- [X] T003 Create `tests/core/behavior_fixtures.gd` (builders, not a suite) on top of `tests/core/world_fixtures.gd`,
  `combat_fixtures.gd` and `vision_fixtures.gd`: a `PersonalityResource` per flee rule, a `BehaviorResource` with
  given radius, pauses, seed and defaults, enemy kinds with initiative and personality, a single-map world with
  vision, combat and behavior from rows, and a helper that places the player and sets an enemy's health
- [X] T004 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Shortest ways, the parsed behavior data, the new state fields and the `EnemyTurn` class (Spec 005
behavior moved out of `WorldEngine` unchanged) that every story builds on

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

### Tests

- [X] T005 [P] GdUnit4 tests of `PathStep` in `tests/core/path_step_test.gd` (contracts/behavior-engine.md
  "PathStep", research.md R2, R3, R5, R6): `step_toward` on open floor equals the greedy `EnemyStep.step_toward`
  step; around a wall end, in a U-shaped wall and through a corridor it takes the first step of a shortest way, also
  when it increases the straight-line distance; the tie-break order; an unreachable goal and a goal equal to `from`
  return `from`; a blocked first step takes another free first step of equal length, otherwise `from`; an occupied
  goal is still the search source; `distances` values and `-1` for walls and unreached cells; `step_with` equals
  `step_toward`; `flee_step` in an open room, a corridor and a dead end (cornered returns `from`, unreached counts as
  farthest); `cells_within` for radius 0, 1, 4 and a closet
- [X] T006 [P] GdUnit4 parser tests in `tests/core/behavior_parser_test.gd`, one test per message B1 to B14 of
  contracts/behavior-format.md (through `WorldParser`, prefixed `behavior: `), B1 reported together with B2 for
  behavior data without vision and a wander radius of 41 (design review C01), the accepted bounds
  (radius 0 and 40, pauses 0 and 20, threshold 1 and 99), negative, zero and large seeds accepted, a world without
  behavior data builds `EnemyBehavior.builtin` with `World.has_behavior == false`, and per-kind defaults (empty
  `personality` or `initiative` take the world's defaults); split into `behavior_parser_kind_test.gd` for B12 to B14
  if the suite passes 20 tests
- [X] T007 [P] GdUnit4 tests of the state copies and comparisons in `tests/core/behavior_state_test.gd`:
  data-model.md `MapState.hostile`, `MapState.modes`, `MapState.wander_cells`, `MapState.pauses` kept aligned by
  `add`, `remove`, `duplicate_state`, `equals`; data-model.md `Pursuer.hostile`, `Pursuer.mode` in
  `duplicate_pursuer` and `equals`; data-model.md `WorldState.behavior_rng_state` in `duplicate_state` and `equals`;
  `WorldState.initial` sets `hostile` from `EnemyBehavior.starts_hostile` and modes to `WANDERING`
- [X] T008 [P] GdUnit4 tests of `EnemyBehavior` in `tests/core/enemy_behavior_test.gd` (data-model.md
  "EnemyBehavior", research.md R9): `builtin`, `starts_hostile`, `wanders` (low initiative or radius 0 false),
  `flee_minded` for every rule, the integer threshold comparison (threshold 50, maximum 7: 3 yes, 4 no); with
  `max_health` 0 (no combat) `WOUNDED` and `NEVER` are false and `ON_SIGHT` is true (design review C02)

### Implementation

- [X] T009 Create `scripts/core/enemy_behavior.gd` (`EnemyBehavior` with data-model.md `EnemyBehavior.initiative`,
  `EnemyBehavior.flee`, `EnemyBehavior.threshold`, `EnemyBehavior.wander_radius`, `EnemyBehavior.pause_min`,
  `EnemyBehavior.pause_max`, `EnemyBehavior.rng_seed` and the enums), `scripts/core/behavior_parse_result.gd` and
  `scripts/core/behavior_parser.gd` (B1 to B14 in contract order); in `scripts/core/world_parser.gd` call it after
  the vision messages and set data-model.md `World.has_behavior`, `World.behavior` in `scripts/core/world.gd`;
  until T006 and T008 pass
- [X] T010 Create `scripts/core/path_step.gd` (`PathStep`: `distances`, `step_toward`, `step_with`, `flee_step`,
  `cells_within` per contracts/behavior-engine.md) until T005 passes
- [X] T011 Add data-model.md `MapState.hostile`, `MapState.modes`, `MapState.wander_cells`, `MapState.pauses` to
  `scripts/core/map_state.gd` (`add` gains the optional arguments of data-model.md "MapState"), data-model.md
  `Pursuer.hostile`, `Pursuer.mode` to `scripts/core/pursuer.gd`, and data-model.md
  `WorldState.behavior_rng_state` to `scripts/core/world_state.gd` (`initial` seeds the behavior generator from
  `EnemyBehavior.rng_seed`), until T007 passes
- [X] T012 Create `scripts/core/enemy_turn.gd` (`EnemyTurn`) and move the enemy part of `scripts/core/world_engine.gd`
  into it without changing behavior: `act` (today's `_chase` per enemy, `_wander`, `_walk_home`),
  `perceive_departure`, `may_pursue`; `WorldEngine` keeps its public API and loads and stores the second generator
  (`behavior_rng_state`) in `_begin_turn` / `_finish_turn`; carrying `hostile` / `mode` through pursuit is left to
  T028, after its test T026 (design review C04); every existing suite passes unchanged (a pure move; `EnemyStep`
  still used here)
- [X] T013 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

**Checkpoint**: Foundation ready - user story implementation can now begin

---

## Phase 3: User Story 1 - Enemies find their way around walls (Priority: P1) 🎯 MVP

**Goal**: Every world-engine enemy step is a shortest-way step; worlds without vision chase by the shortest way

**Independent Test**: In the demo, let a raider see you, step behind a wall with a gap and see it walk around to your
last known cell. Automatically: T014 to T016.

### Tests for User Story 1

> **NOTE: Write these tests FIRST, ensure they FAIL before implementation**

- [X] T014 [P] [US1] GdUnit4 tests in `tests/core/world_path_chase_test.gd` (FR-001 to FR-003, US1 scenarios 1-6,
  research.md R3, R12): chasing a seen player around a wall; searching a last known cell behind a wall by the
  shortest way; forgetting when the last known cell is unreachable or the only first steps are taken; an adjacent
  enemy attacks (combat) or stays (no combat); the walk home around a wall; the occupied-home exception (stays next
  to it, not refused, enters when free); a world without vision chases and walks home by the shortest way; turn
  order (an earlier enemy's new cell blocks a later one); the reported mode (`WorldEngine.enemy_mode`, FR-011) is
  `CHASING` after a chase step or an attack, `SEARCHING` after a step toward the last known cell (also on the action
  that lands on it or is refused, review C06), and `WANDERING` after a walk-home step; with combat, an enemy later in
  turn order than the one whose attack defeats the player keeps the mode of its previous action (design review C04)
- [X] T015 [P] [US1] GdUnit4 exhaustive test in `tests/core/path_step_exhaustive_test.gd` (SC-001): on each shipped map
  `data/maps/world/*.tres` and three test maps, for every ordered pair of floor cells, repeated `step_toward` with no
  other actor reaches a reachable goal in exactly `distances` steps and never moves for an unreachable one
- [X] T016 [P] [US1] Headless scene check in `tests/scenes/world_demo_behavior_test.gd` (first test): the world demo
  loads the shipped data and runs 20 `wait()` turns without errors (extended in T027 and T037)

### Implementation for User Story 1

- [X] T017 [US1] In `scripts/core/enemy_turn.gd`: replace `EnemyStep.step_toward` with `PathStep` (player field once
  per turn for chasing, research.md R4; early-exit search for last known cell and home; the occupied-home exception
  of research.md R3), with and without vision; set data-model.md `MapState.modes` for the chasing, searching and
  walk-home actions and add the query `WorldEngine.enemy_mode(id)` (contracts/behavior-engine.md "Queries"); until
  T014 and T015 pass
- [X] T018 [US1] Run the full GdUnit4 suite and list every existing test that now fails; compare the list with
  research.md R13; stop and report any test not on that list to the owner before changing it
- [X] T019 [US1] Record the T018 result in research.md R13 ("found by the first full run")
- [X] T020 [US1] Apply the owner-approved changes of research.md R13 only: `tests/core/world_walk_home_test.gd`
  `test_a_wall_in_the_way_stops_the_walk` becomes "walks around the wall" with the shortest-way cells;
  `tests/core/world_perception_test.gd` `test_a_refused_step_clears_the_memory_and_the_walk_home_starts_next` uses a
  map where the step is refused (unreachable last known cell or a blocking enemy) and keeps its assertions on
  forgetting and the walk home; `tests/core/world_vision_replay_test.gd` model calls `PathStep.step_toward` instead of
  `EnemyStep.step_toward`, every assertion kept
- [X] T021 [US1] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes; read the assertion report and confirm it shows only the T020 changes

**Checkpoint**: User Story 1 works: enemies walk around walls in every world

---

## Phase 4: User Story 2 - Enemies wander near home instead of standing still (Priority: P2)

**Goal**: High and medium initiative enemies without a target wander with the seeded behavior generator

**Independent Test**: Watch a raider wander near its start, chase, search, give up and wander again. Automatically:
T022.

### Tests for User Story 2

- [X] T022 [P] [US2] GdUnit4 tests in `tests/core/world_wander_test.gd` (FR-004, FR-009, US2 scenarios 1-7, research.md
  R6, R7): a pick excludes the current cell and steps on the same action; no candidate is a pause; landing draws a
  pause within the bounds and the enemy stays exactly that many actions (pause 0 and 2); a blocked step or a taken
  wander cell drops it without a pause; seeing the player drops the wander cell and the pause; after forgetting the
  player it picks again near home; low initiative and radius 0 walk home with no draw (generator state unchanged);
  wander cells never lie beyond the radius by walking distance; the same seed and actions give the same cells,
  wander cells and pauses; a different seed changes them; the combat generator state is unaffected by wandering;
  the reported mode is `WANDERING` for a wander step, a pause and a pick without candidates (design review C04)

### Implementation for User Story 2

- [X] T023 [US2] In `scripts/core/enemy_turn.gd`: the WANDERING mode of contracts/behavior-engine.md with
  data-model.md `MapState.wander_cells`, `MapState.pauses`, `EnemyBehavior.wander_radius`, `EnemyBehavior.pause_min`,
  `EnemyBehavior.pause_max` and the behavior generator (draws in turn order), clearing both when chasing starts,
  setting data-model.md `MapState.modes` to `WANDERING`; until T022 passes
- [X] T024 [US2] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes

**Checkpoint**: User Stories 1 and 2 work independently

---

## Phase 5: User Story 3 - Enemy initiative: who starts a fight (Priority: P3)

**Goal**: Peaceful medium and low initiative enemies, provocation by rolled attacks, peaceful enemies drawn smaller

**Independent Test**: Walk next to a scavenger and see it keep wandering; attack it and see it turn hostile; walk past
the brute at home. Automatically: T025 to T027.

### Tests for User Story 3

- [X] T025 [P] [US3] GdUnit4 tests in `tests/core/world_initiative_test.gd` (FR-005, FR-006, US3 scenarios 1-6, 8,
  research.md R8): high initiative chases from the start; a peaceful medium enemy that sees the player (also next to
  them) keeps wandering and records nothing; a peaceful low enemy walks home; a hit and a miss provoke (hostile, wander
  cleared, last known cell = player cell) and the enemy acts as hostile in the same turn; `TOO_FAR` and `BLOCKED`
  attempts do not provoke; a defeated enemy is removed as before; a provoked enemy that forgot the player stays
  hostile and chases again on sight; a hostile high enemy hit from beyond its sight range records the player's cell
  and searches (owner confirmation 2); restart makes medium and low enemies peaceful again; low initiative still
  stays home after provocation once it forgets the player; visible peaceful enemies are returned by `enemy_ids`,
  `targets` and `enemy_at` and can be attacked like hostile ones (spec edge case "Selection and targeting"); a
  peaceful enemy next to the player reports `WANDERING`; provocation does not change the reported mode until the
  enemy's next action, after which it reports `CHASING` (FR-011, design review C04)
- [X] T026 [P] [US3] GdUnit4 tests in `tests/core/world_behavior_pursuit_test.gd` (US3 scenario 7, research.md R8):
  peaceful enemies within the pursuit distance do not pursue and record no departure cell; a provoked enemy pursues
  and arrives hostile, reporting its pre-departure mode until it acts (FR-011, design review C04); worlds without
  behavior data keep the Spec 005 pursuit
- [X] T027 [P] [US3] Headless scene tests in `tests/scenes/world_demo_behavior_test.gd` (contracts/view.md):
  `MapView.enemy_peaceful` is true for peaceful enemies and false after provocation; without the `hostile` argument
  every enemy is drawn as before; the third `kind_colors` entry exists

### Implementation for User Story 3

- [X] T028 [US3] In `scripts/core/enemy_turn.gd` and `scripts/core/world_engine.gd`: hostility per data-model.md
  `MapState.hostile` (peaceful enemies always WANDERING, never read sight), `EnemyTurn.provoke` called by
  `_strike_enemy` for surviving enemies of a rolled attack, `perceive_departure` and `may_pursue` skip peaceful
  enemies, `Pursuer.hostile` and `Pursuer.mode` carried and restored on arrival (data-model.md "Pursuer"); query
  `enemy_hostile(id)` (contracts/behavior-engine.md "Queries"); until T025 and T026 pass
- [X] T029 [US3] In `scripts/nodes/map_view.gd`: the optional `hostile` argument, `peaceful_inset`, `enemy_peaceful`,
  a third `kind_colors` entry (contracts/view.md); in `scripts/nodes/world_demo.gd` pass the current map's
  `MapState.hostile`; until T027 passes
- [X] T030 [US3] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes

**Checkpoint**: User Stories 1 to 3 work independently

---

## Phase 6: User Story 4 - Enemy personalities: some flee (Priority: P4)

**Goal**: Flee-minded hostile enemies step away, attack when cornered, never keep a last known cell or pursue

**Independent Test**: Wound a raider below 40 % and see it run; corner a provoked scavenger and see it attack.
Automatically: T031, T032.

### Tests for User Story 4

- [X] T031 [P] [US4] GdUnit4 tests in `tests/core/world_flee_test.gd` (FR-007, US4 scenarios 1-3, 5-8, research.md R5,
  R9): the flee step on the player field in an open room, a corridor and a dead end; a flee-minded enemy next to the
  player with a farther free cell steps away instead of attacking (spec edge case); cornered next to the player
  attacks (combat) and stays otherwise; a flee-minded enemy without sight wanders and never walks to a last known
  cell; crossing the threshold by a hit drops the last known cell and the enemy flees from its next action; an
  on-sight enemy flees at full health; a never-flee enemy wounded to 1 keeps chasing; a peaceful on-sight enemy does
  not flee until provoked, then flees on sight; a flee-minded enemy hit from beyond its sight range records nothing
  and wanders (review C10); reacquiring sight applies the current personality (review C11); the reported mode is
  `FLEEING` for a flee step, a cornered attack and a cornered stay (FR-011, design review C04)
- [X] T032 [P] [US4] Add to `tests/core/world_behavior_pursuit_test.gd` (US4 scenario 4, review C13): flee-minded
  enemies inside and outside the pursuit distance record no departure cell, do not pursue and do not search the
  departure cell afterwards

### Implementation for User Story 4

- [X] T033 [US4] In `scripts/core/enemy_turn.gd`: flee-mindedness with `EnemyBehavior.flee_minded` at the start of
  every hostile action, in `provoke` and in `perceive_departure` (last known cell cleared at each), the FLEEING mode
  with `PathStep.flee_step` on the player field and the cornered rule (data-model.md `MapState.modes` set to
  `FLEEING`), `may_pursue` false for flee-minded enemies; until T031 and T032 pass
- [X] T034 [US4] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes

**Checkpoint**: User Stories 1 to 4 work independently

---

## Phase 7: User Story 5 - Tune initiative, personalities and wandering from data (Priority: P5)

**Goal**: The demo world has behavior data and a third kind; every documented value reaches the rules

**Independent Test**: Change a kind's initiative in `data/combat/demo_combat.tres`, run the demo and see the change;
set the wander radius to 41 and see the data error. Automatically: T035 to T037.

### Tests for User Story 5

- [X] T035 [P] [US5] GdUnit4 tests in `tests/core/world_behavior_data_test.gd` (SC-006, US5 scenarios 1, 3): changing
  data-model.md `BehaviorResource.wander_radius`, `BehaviorResource.pause_min`, `BehaviorResource.pause_max`,
  `BehaviorResource.rng_seed`, `PersonalityResource.wounded_threshold`, `CombatantResource.initiative` and
  `CombatantResource.personality` changes the enemy's decision on a fixed map; an unchanged Spec 005 world (vision,
  no behavior) loads and behaves as high initiative, never flee, radius 0; a world without combat uses the defaults
- [X] T036 [P] [US5] Extend `tests/data/demo_world_test.gd` (additions only): the shipped world has behavior data
  within the bounds of contracts/behavior-format.md, three personalities, every kind names a valid initiative and
  personality, the scavenger kind exists with glyph `S`, and at least one `S` is on the maps; expected to fail until
  T038
- [X] T037 [P] [US5] Headless scene test in `tests/scenes/world_demo_behavior_test.gd`: a world with an invalid
  behavior value shows the data error instead of the map (US5 scenario 2)

### Implementation for User Story 5

- [X] T038 [US5] Add the `BehaviorResource` sub-resource with three `PersonalityResource` entries to
  `data/world/demo_world.tres`, `initiative` / `personality` to the kinds and the `scavenger` kind to
  `data/combat/demo_combat.tres`, and one `S` each to `data/maps/world/woods.tres` and `data/maps/world/marsh.tres`,
  per contracts/behavior-format.md "Demo data" and quickstart.md (record the chosen cells there)
- [X] T039 [US5] Add the `enemy.demo.scavenger.name` row to the translations CSV under `translations/` (`zh_TW` as
  approved by the owner, `en` "Scavenger", `_source_hash`), written by a script from code points if needed (shared
  working rule 4); run the `language` check
- [X] T040 [US5] Confirm T036 and T037 pass on the shipped data; run the demo headless once and read the output for
  errors or warnings
- [X] T041 [US5] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes

**Checkpoint**: All user stories are independently functional

---

## Phase 8: Replay, State Reporting, Performance and Playtest

**Purpose**: FR-011, SC-002 to SC-005

- [X] T042 [P] GdUnit4 tests in `tests/core/world_behavior_state_test.gd` (FR-011, review C06; the per-action modes
  are tested first in T014, T022, T025, T026 and T031, and the fatal-turn skip in T014, design review C04):
  `WANDERING` for every enemy at the start and after `reset`; one integrated run on a fixture with every
  personality and initiative where each mode occurs and each reported mode equals the mode the action's rule
  selected from the state before it; written before T045 and expected to pass on the Phase 3 to 7 code (a failure is
  a bug fixed in T045)
- [X] T043 [P] GdUnit4 replay tests in `tests/core/world_behavior_replay_test.gd` (FR-009, SC-002, SC-003): a scripted
  run of at least 200 actions with crossings and attacks on a world with every initiative and personality, replayed
  after `reset` with `WorldState.equals` every turn; the run asserts that a medium and a low enemy were provoked, high
  and medium enemies wandered, both flee rules fled (the wounded one after crossing its threshold) and a wounded
  never-flee enemy kept chasing; every turn checks, from the state before each action, that the action matches its
  mode's rule, that no peaceful enemy attacked, chased, fled or pursued, that no wander cell lies beyond the radius
  and that no two enemies share a cell
- [X] T044 [P] GdUnit4 timing test in `tests/core/world_behavior_performance_test.gd` (SC-004, research.md R15): a
  fixed 40 x 22 map with walls, 12 enemies (4 wandering, 4 hostile chasers, 4 flee-minded), player range 8, enemy
  range 6, wander radius 6; the fixture's player health is large enough that no defeat can happen in the run, and
  every timed `wait()` must return true and advance the turn; 110 `wait()` turns, the last 100 timed with
  `Time.get_ticks_usec()` around `wait()`; the test asserts the intended workload over the timed turns: the modes
  `WANDERING`, `CHASING` and `FLEEING` each occur on at least 10 of the 100 turns (design review C03); median under
  5 ms, printed; no timing code in `scripts/core/`; must pass locally and in `ci/gdunit`; a failure there
  is reported to the owner, the threshold is never raised (Constitution III)
- [X] T045 Fix only what T042 to T044 show (no new rule expected); a fix that changes a rule is reported first
- [X] T046 Owner playtest of quickstart.md "Playtest" (SC-005): record the result in legacy-design.md "Decision Log";
  values changed by the owner go into `data/` only
- [X] T047 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

---

## Phase 9: Demo, Documentation and Handoff

**Purpose**: Keep the design documents true to `develop` (fixed tasks, keep them)

- [X] T048 Update the demo scene in scenes/demo/ so the stage ends with a runnable, playtestable scene (the world demo
  with behavior data, T038; no scene file change expected beyond the inherited `kind_colors` default)
- [X] T049 Update `specs/architecture.md` as listed in plan.md Design Delta (layers diagram, "Turn engine" greedy step
  for Spec 001 only, shortest ways in "World engine", a new "Enemy behavior (Spec 006)" section, perception for
  hostile enemies in "Field of view", behavior data format, `personality` / `initiative`, peaceful drawing in
  "Scenes", the new lists and generator in "Saved data"), and `docs/TOOLS.md` (LimboAI evaluated, not adopted in Spec
  006, research.md R1)
- [X] T050 Dual design documents: update `format-comparison.md` with what the implementation actually changed, and
  the legacy-design.md "Decision Log"
- [X] T051 Record AI-generated content in `assets/AI_CONTENT.md` (or note "none"); the English name of the new kind is
  written by the agent: record it if the project counts translated text of one word, otherwise note "none"
- [X] T052 Update `AGENTS.md` "Current status" (Spec 006 done) and `TODO.md` (Spec 006 checked, the LimboAI decision
  noted); `CLAUDE.md` only if commands or conventions changed
- [X] T053 Call the `final-review` stage: `py -3.15 tools/review_call.py --reviewer claude --stage final-review --ask
  "<what to check>"`; answer every id in the response file and review again after changes.
  Owner-approved exception for T053 only: Codex completed the final self-review because Claude had no
  remaining usage allowance (cost constraint). See [evidence.md](evidence.md#t053-final-review).
- [X] T054 Add a `docs/SESSION_LOG.md` note (Done / Status / Next, with `Writer:`, `Reviewer:` and `Findings:`) on this
  branch
- [X] T055 Run the checks listed in `CLAUDE.md`
- [X] T056 Disconnect the TurnEngine snapshot callback after the move. Verify duplicate detection,
  clean suite and full-test shutdown, and perform the owner-approved follow-up self-review.

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **User Stories (Phase 3+)**: All depend on Foundational phase completion; proceed in priority order (P1 → P5)
  - US2 to US4 take their steps through US1's `PathStep` switch (T017); their rule tests use fixtures and can be
    written right after Phase 2
  - US4's cornered attack and threshold need combat fixtures only; its pursuit test extends T026's suite (US3)
  - US5 depends on US2 to US4 for meaningful demo data (T038)
- **Replay, State Reporting, Performance and Playtest (Phase 8)**: after all stories
- **Demo, Documentation and Handoff (Final Phase)**: Depends on all desired user stories being complete

### Within Each User Story

- Tests MUST be written and FAIL before implementation
- Core rules and data before node scripts, node scripts before scenes and UI
- Story complete (checks pass) before moving to the next priority

### Parallel Opportunities

- Phase 1: T001, T002 together
- Phase 2: T005, T006, T007, T008 (tests) together; T009, T010, T011 touch different files; T012 after T011
- US1: T014, T015, T016 together; T017 to T020 in order
- US3: T025, T026, T027 together; T028 before T029
- US5: T035, T036, T037 together
- Phase 8: T042, T043, T044 together

### Parallel Example: Phase 2

```text
Write together: T005 tests/core/path_step_test.gd
                T006 tests/core/behavior_parser_test.gd
                T007 tests/core/behavior_state_test.gd
                T008 tests/core/enemy_behavior_test.gd
Then:           T009 (behavior files, world_parser.gd, world.gd) | T010 (path_step.gd) | T011 (state files)
Then:           T012 (enemy_turn.gd, world_engine.gd)
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational (CRITICAL - blocks all stories)
3. Complete Phase 3: User Story 1
4. **STOP and VALIDATE**: Test User Story 1 independently, report to the owner (enemies walk around walls in the
   current demo without any behavior data)

### Incremental Delivery

1. Complete Setup + Foundational → Foundation ready
2. Add User Story 1 → Test independently → report
3. Add User Story 2 → wandering (visible in the demo after T038 or with a temporary behavior sub-resource)
4. Add User Story 3 → peaceful enemies → User Story 4 → fleeing
5. Add User Story 5 → demo data → playtest
6. Each story adds value without breaking previous stories

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story should be independently completable and testable
- Verify tests fail before implementing
- Commit only when the owner asks; git hooks must never be bypassed
- Stop at any checkpoint to validate story independently
- Avoid: vague tasks, same file conflicts, cross-story dependencies that break independence
