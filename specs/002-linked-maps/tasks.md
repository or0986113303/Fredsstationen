---

description: "Task list for Spec 002 Joined Maps and Switching"
---

# Tasks: Joined Maps and Switching

**Input**: Design documents from `/specs/002-linked-maps/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/, quickstart.md

**Tests**: REQUIRED (Constitution II, Testability First). Every phase that adds or changes logic starts with its
test tasks. Rules go into `scripts/core/` with GdUnit4 unit tests; scene wiring is covered by headless scene tests;
a playtest is never the only verification of a task. Which test covers which spec item: research.md R9.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (US1, US2, US3)

## Path Conventions

- Godot single project: `scripts/core/`, `scripts/nodes/`, `scenes/`, `data/`, `translations/` and `tests/` at
  repository root (plan.md Project Structure)
- Game values go into `data/`, player-facing text into `translations/` by key (Constitution V, VI)
- Test files end in `_test.gd` and extend `GdUnitTestSuite`; one `class_name` per file
- Spec 001 tests (`tests/core/*_test.gd`, `tests/data/demo_map_test.gd`, `tests/scenes/grid_demo_test.gd`) are never
  edited to make a change pass (Constitution III); new cases are added next to them

## Phase Rules (apply to every phase)

- Test tasks come before the implementation tasks they cover; run them and confirm they fail first.
- The last task of every phase is: "Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root
  cause and fix until every check passes."
- Three failed rounds on the same problem: stop and report to the owner.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Translation keys the feature needs (no plugins, no new input actions: plan Design Delta)

- [X] T001 Add the keys `map.demo.station.name`, `map.demo.woods.name`, `map.demo.marsh.name`, `map.demo.ruins.name`
  to `translations/strings.csv` (`en` as in contracts/input-and-hud.md "New translation keys"; `zh_TW` as confirmed by the
  owner on 2026-12-13 (the usual Traditional Chinese words for the four `en` names), written by a Python script so no CJK is typed into other files;
  `_source_hash` = first 12 hex of SHA-256 of the `zh_TW` text); record the rows in `assets/AI_CONTENT.md`; re-import
  (`& $env:GODOT_BIN --headless --import`) so the `.translation` files are regenerated
- [X] T002 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Changed Spec 001 rules, world data, world parsing, world state and the shared input helper that every
user story depends on

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

### Tests (write first, see them fail)

- [X] T003 [P] Add cases to `tests/core/map_layout_parser_test.gd` (existing cases unchanged): with
  `require_player = false` rows without `@` parse and give `MapLayout.has_player_start == false`; rows with `@` give
  `true`; a second `@` is still an error; with the default argument a missing `@` is still an error (research R2,
  contracts/world-engine.md)
- [X] T004 [P] Add cases to `tests/core/enemy_step_test.gd` (existing cases unchanged): `EnemyStep.step_toward` with a
  target that is not the player (larger axis first, horizontal on a tie, fallback axis, stay when blocked by wall or
  by a cell in `blocked`, stay when already on the target); an exhaustive check on a small map that `choose` equals
  `step_toward(layout, enemy, player, [player] + enemies)` for every player/enemy position (research R5)
- [X] T005 [P] Create `tests/core/world_parser_test.gd`: a valid 2 x 2 world (built in the test from
  `WorldResource` / `WorldMapResource` / `MapLayoutResource` objects) gives `World.maps` in resource order,
  `World.map_size`, `World.pursuit_distance`, `World.start_map`; `World.neighbor` for all four directions and for
  gaps (-1), with negative grid cells; `World.entry_cell` and `World.distance_to_edge` for all four directions; every
  message of contracts/world-format.md "Messages" (one test per row, exact text, all errors collected in one parse);
  the unreachable-map warning (no facing floor pair; a world is still returned); a layout with row errors is not
  checked for size or `@`. (Implemented as two suites, `tests/core/world_test.gd` for the `World` queries and
  `tests/core/world_parser_test.gd` for the messages, sharing `tests/core/world_fixtures.gd`: gdlint allows at most
  20 public functions per file.) Field rules come from data-model.md `WorldResource.pursuit_distance`,
  `WorldResource.maps`, `WorldMapResource.id`, `WorldMapResource.name_key`, `WorldMapResource.grid_cell`,
  `WorldMapResource.layout`
- [X] T006 [P] Create `tests/core/world_state_test.gd`: `WorldState.initial` (player on the start map's `@`, every
  `MapState.enemies` = that map's enemy starts and `MapState.homes` equal to them, turn 0, empty `transit`);
  `current_view()` returns a new `GameState` with the player, the current map's enemies and the turn (changing it
  does not change the world state); `enemy_count()` counts enemies on every map plus `transit`;
  `duplicate_state()` is deep (changing the copy's `MapState` or `Pursuer` leaves the original unchanged);
  `equals()` compares every field including `transit` and returns false for null (data-model.md `WorldState`,
  `MapState`, `Pursuer`)
- [X] T007 [P] Create `tests/scenes/turn_input_test.gd`: `TurnInput.on_input` with `InputEventAction` events (first
  action in a frame wins, echo ignored, non-action events return false); `next_action(delta)` returns the pending
  action once, then repeats a held move (`Input.action_press`) after `repeat_delay` and every `repeat_interval`,
  never repeats `wait_turn` / `restart`, stops when released (contracts/input-and-hud.md "Input")

### Implementation

- [X] T008 Change `scripts/core/map_layout.gd` (+ `has_player_start`, constructor argument `has_player: bool = true`)
  and `scripts/core/map_layout_parser.gd` (`parse(rows, require_player := true)`) until T003 and every Spec 001
  parser test pass
- [X] T009 Add `step_toward(layout, from, target, blocked)` to `scripts/core/enemy_step.gd` and make `choose`
  delegate to it, until T004 and every Spec 001 enemy test pass
- [X] T010 [P] Create `scripts/core/world_resource.gd` (`WorldResource`) and `scripts/core/world_map_resource.gd`
  (`WorldMapResource`) with the exported fields of contracts/world-engine.md (data-model.md
  `WorldResource.pursuit_distance` default 6, `WorldResource.maps`, `WorldMapResource.id`,
  `WorldMapResource.name_key`, `WorldMapResource.grid_cell`, `WorldMapResource.layout`)
- [X] T011 Create `scripts/core/world_map.gd` (`WorldMap`), `scripts/core/world.gd` (`World` with `neighbor`,
  `entry_cell`, `distance_to_edge`), `scripts/core/world_parse_result.gd` (`WorldParseResult`) and
  `scripts/core/world_parser.gd` (`WorldParser.parse`, messages and reachability of contracts/world-format.md) until
  T005 passes
- [X] T012 Create `scripts/core/map_state.gd` (`MapState`), `scripts/core/pursuer.gd` (`Pursuer`) and
  `scripts/core/world_state.gd` (`WorldState`) until T006 passes, with the fields of data-model.md
  `MapState.enemies` and `MapState.homes` (kept the same size), `Pursuer.target_map`, `Pursuer.cell`,
  `Pursuer.due_turn`, `Pursuer.order`, `WorldState.current_map`, `WorldState.player`, `WorldState.turn`,
  `WorldState.maps`, `WorldState.transit` (kept sorted) and `WorldState.next_order`
- [X] T013 Create `scripts/nodes/turn_input.gd` (`TurnInput`) from the input path of `scripts/nodes/grid_demo.gd`
  and make `GridDemo` delegate `_unhandled_input` / `_process` to it (exports `repeat_delay` / `repeat_interval` kept
  and passed on) until T007 and every existing `tests/scenes/grid_demo_test.gd` case pass unchanged
- [X] T014 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

**Checkpoint**: Foundation ready - user story implementation can now begin

---

## Phase 3: User Story 1 - Walk from one map into the next (Priority: P1) 🎯 MVP

**Goal**: Crossing an edge into the neighbor map (one turn, one counter), refusals, the current map's enemies acting,
the demo world on screen with the map name.

**Independent Test**: In the demo, walk through an opening into the next map and back; automatically, the crossing
tests of `tests/core/world_engine_test.gd` and the HUD tests of `tests/scenes/world_demo_test.gd`.

### Tests for User Story 1

> **NOTE: Write these tests FIRST, ensure they FAIL before implementation**

- [X] T015 [P] [US1] Create `tests/core/world_engine_test.gd` with the crossing tests on small hand-made worlds:
  scenario 1 (cross right: `current_map` changes, player on `entry_cell`, turn + 1, `state_changed` emitted once)
  and the same for left, up and down; scenario 2 (no neighbor: refused, no signal, state unchanged); scenario 3
  (facing cell is a wall: refused); scenario 4 (cross back lands on the cell left from); US2 scenario 6 (facing cell
  holds an enemy of the new map: refused); a move inside the map and `wait()` behave as in Spec 001; non-unit
  directions refused; after a crossing only the new map's enemies chase (US2 scenario 1, the old map's enemies did
  not chase); one-map parity: a one-map world and `TurnEngine` on the same rows give the same player, enemies and
  turn after the same 50 seeded actions (research R6)
- [X] T016 [P] [US1] Create `tests/data/demo_world_test.gd`: `data/world/demo_world.tres` parses without errors or
  warnings; 4 maps of 24 x 14 on the grid cells of contracts/input-and-hud.md "Demo world"; the start map is
  `station`; every shared edge has at least two facing floor pairs; `pursuit_distance` is 6; every `name_key` has a
  row in `translations/strings.csv`; `project.godot` `run/main_scene` is `res://scenes/demo/world_demo.tscn`
- [X] T017 [P] [US1] Create `tests/scenes/world_demo_test.gd`: on start the HUD shows `ui.hud.turn` with 0 and the
  start map's name in `en` and in `zh_TW` (expected CJK built with `String.chr`); after `handle_action(&"move_right")`
  that crosses (from a test world with the player next to an opening), the map name label shows the new map and
  `MapView` holds the new map's layout and view in the same frame (FR-010, FR-011); refused crossing changes nothing

### Implementation for User Story 1

- [X] T018 [US1] Create `scripts/core/world_engine.gd` (`WorldEngine`: `try_move` with crossing, `wait`, `reset`,
  `signal state_changed`; finish-turn step 1 for the current map only, as data-model.md "WorldEngine turn", other
  maps untouched until US2) until T015 passes
- [X] T019 [P] [US1] Create the demo map rows `data/maps/world/station.tres` (holds `@`), `woods.tres`, `marsh.tres`,
  `ruins.tres` (24 x 14 each, at least two openings on every shared edge, three or four `E` each, some within 6 cells
  of an opening) and `data/world/demo_world.tres` (`WorldResource`, inline `WorldMapResource`s with ids, name keys and
  grid cells of contracts/input-and-hud.md "Demo world")
- [X] T020 [US1] Create `scripts/nodes/world_demo.gd` (`WorldDemo`: exported `world: WorldResource`,
  `repeat_delay`, `repeat_interval`; parses the world, logs errors with `push_error("World data: ...")` and warnings
  with `push_warning`, shows `ErrorLabel` and hides the rest on errors; owns the `WorldEngine`; `handle_action`;
  input through `TurnInput`; on `state_changed` draws `state.current_view()` with the current map's layout and
  updates `TurnLabel` and `MapLabel`; centers the map once) and `scenes/demo/world_demo.tscn` (MapView, Hud with
  TurnLabel, MapLabel, KeysLabel, ErrorLabel as in `grid_demo.tscn`)
- [X] T021 [US1] Set `run/main_scene` in `project.godot` to `res://scenes/demo/world_demo.tscn` until T016 and T017
  pass; headless smoke run (`& $env:GODOT_BIN --headless --path . --quit-after 60`) shows no errors
- [X] T022 [US1] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes

**Checkpoint**: User Story 1 is playable: the owner can walk across all four maps (stop and report for a playtest)

---

## Phase 4: User Story 2 - Enemies pursue across edges, the rest walk home (Priority: P2)

**Goal**: Pursuit within `World.pursuit_distance` with the timing and arrival rules, pursuers joining the new map,
the walk home of the enemies left behind.

**Independent Test**: In the demo, lure an enemy near an opening and cross, then cross with every enemy far away and
come back later; automatically, the pursuit and walk-home tests (`tests/core/world_pursuit_test.gd`,
`tests/core/world_walk_home_test.gd`).

### Tests for User Story 2

- [X] T023 [US2] Add pursuit tests to `tests/core/world_engine_test.gd` (written to `tests/core/world_pursuit_test.gd`,
  because gdlint allows at most 20 public methods per file; "no pursuit when the edge has no floor" cannot occur,
  the player's own facing cell being floor, so it stays a defensive guard in `WorldEngine._pursuit_cell`): distance 0 appears at the end of the
  crossing turn (or waits when it faces the player's cell); distance 3 appears after 3 more turns on the facing cell
  and acts from the next turn (US2 scenario 2); distance 6 pursues and 7 does not (scenario 3, with
  `pursuit_distance` from the world data); facing cell is a wall: nearest floor cell of the entry edge, smaller index
  on a tie, and no pursuit when the edge has no floor (scenario 4); taken arrival cell waits one turn; pursuers due in
  the same turn appear in creation order; a pursuer still arrives after the player has left its target map; pursuers
  are appended after the map's enemies and take `World.home_inward` of their arrival cell as `MapState.homes` entry
  (wall right behind the arrival cell: the arrival cell; scenario 7: a pursuer left behind walks off the opening);
  crossing back makes the
  new map's enemies (pursuers included) within the distance pursue (data-model.md `Pursuer.due_turn`,
  `Pursuer.cell`, `MapState.homes`)
- [X] T024 [US2] Add to `tests/core/world_test.gd`: `World.is_edge`, `World.home_inward` (inward floor cell, a wall
  first gives the arrival cell, corner rows) and `World.arrival_cell` (free facing cell; taken facing cell gives the
  nearest free cell of the opening, smaller index on a tie; a wall ends the opening; every cell taken gives (-1, -1)).
  Change the US1 test `test_enemy_on_the_facing_cell_refuses_the_crossing` in `tests/core/world_engine_test.gd` to
  the new US2 scenario 6 (arrives on the nearest free cell; refused only when the whole opening is taken). Add
  walk-home tests to `tests/core/world_engine_test.gd` (written to `tests/core/world_walk_home_test.gd`, same reason): an enemy 5 cells from home is 2 cells from
  home after 3 turns away (the crossing turn included) and on home after 5 or more (US2 scenario 5); an enemy on its
  home stays; a wall in the way stops it (greedy rule); enemies of one map do not step onto each other; on return the
  enemies start from where the walk took them

### Implementation for User Story 2

- [X] T025 [US2] Add pursuit (start of pursuit on crossing, arrivals at the end of the turn) and the walk home of
  non-current maps to `scripts/core/world_engine.gd` as data-model.md "WorldEngine turn" until T023 and T024 pass,
  with every US1 test still passing; adds `World.is_edge`, `World.home_inward`, `World.arrival_cell` to
  `scripts/core/world.gd` and uses `arrival_cell` in `try_move`; it sets data-model.md `Pursuer.direction`, `Pursuer.cell` (floor, fixed at the crossing),
  `Pursuer.due_turn` (moved to the next turn while the cell is taken), `Pursuer.order`, appends to
  `MapState.enemies` and `MapState.homes` together and keeps `WorldState.transit` sorted
- [X] T026 [US2] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes

**Checkpoint**: User Stories 1 and 2 work independently (stop and report for a playtest)

---

## Phase 5: User Story 3 - Restart the world and get the same result every time (Priority: P3)

**Goal**: Restart of the whole world, determinism across crossings, the invariants of SC-005, invalid world refused
on screen.

**Independent Test**: Press R after crossing maps; automatically, the reset and replay tests of
`tests/core/world_replay_test.gd` and the restart / invalid world tests of `tests/scenes/world_demo_test.gd`.

### Tests for User Story 3

- [X] T027 [US3] Add to `tests/core/world_engine_test.gd` (written to `tests/core/world_replay_test.gd`, and the replay
  runs on a 2 x 2 tour world built in the test instead of the demo world: legacy-design.md "Decision Log"): reset
  after crossings and pursuits returns
  `WorldState.initial` (scenario 1, `equals`, `state_changed` emitted); a seeded 200-action replay on the demo world
  (seed in a constant at the top of the file; the action list mixes seeded random moves and waits with a scripted
  walk through openings so that it crosses at least 10 times, asserted) run twice gives equal final states (scenario
  2, SC-004); after every turn of the replay the invariants of data-model.md hold (SC-005: actors on floor inside
  their map, no shared cells per map, `enemy_count()` unchanged, valid `transit`)
- [X] T028 [P] [US3] Add to `tests/scenes/world_demo_test.gd`: `handle_action(&"restart")` after a crossing shows the
  start map's name and turn 0; a world with errors shows `ErrorLabel` and hides MapView, TurnLabel and MapLabel
  (scenario 3; the messages themselves are covered by T005)

### Implementation for User Story 3

- [X] T029 [US3] Fix whatever T027 and T028 reveal in `scripts/core/world_engine.gd` / `scripts/nodes/world_demo.gd`
  (no change expected beyond US1 and US2: reset and determinism follow from the design); record any change in
  legacy-design.md "Decision Log"
- [X] T030 [US3] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes

**Checkpoint**: All user stories are independently functional (stop and report for a playtest)

---

## Phase 6: Demo, Documentation and Handoff

**Purpose**: Keep the design documents true to `develop` (fixed tasks)

- [X] T031 Walk through quickstart.md (automated checks and the headless smoke run; the playtest steps are for the
  owner) and fix any step that does not match
- [X] T032 Update `specs/architecture.md` as listed in plan.md Design Delta (layers diagram, "World engine (Spec
  002)", map data format, scenes, input path, turn order wording)
- [X] T033 Dual design documents: fill the "Actually changed" column, Effort and Verdict of `format-comparison.md`,
  the Decision Log and status of `legacy-design.md`; set spec.md Status to Implemented
- [X] T034 Check that the T001 rows are recorded in `assets/AI_CONTENT.md` (no other AI-generated content)
- [X] T035 Update `CLAUDE.md` (current status line for Spec 002), `TODO.md` (Spec 002 done; the map tool evaluation
  result points to research.md R8) and `docs/TOOLS.md` if the evaluation should be listed there
- [X] T036 Add a `docs/SESSION_LOG.md` note (Done / Status / Next) on this branch, including that the Spec 001 US3
  playtest passed (owner, 2026-12-13)
- [X] T037 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup (the re-import regenerates the `.translation` files the scene tests
  load; T016 of US1 needs the keys) - BLOCKS all user stories
- **US1 (Phase 3)**: Depends on Foundational
- **US2 (Phase 4)**: Depends on US1 (`WorldEngine` exists and crosses)
- **US3 (Phase 5)**: Depends on US1; the replay test is meaningful only with US2's pursuit, so it runs after US2
- **Demo, Documentation and Handoff (Phase 6)**: Depends on all user stories

### Within Each Phase

- T003 → T008, T004 → T009, T005 → T010 → T011, T006 → T012 (needs T011's `World`), T007 → T013
- T015 → T018; T016 / T017 → T019, T020 → T021
- T023, T024 → T025 (same file: T023 before T024)
- T027 → T029; T028 → T029

### Parallel Opportunities

- Phase 2 tests T003, T004, T005, T006, T007 touch different files
- T010 runs beside T008 / T009
- US1 tests T015, T016, T017 and the data files T019
- US3 tests T027 and T028

---

## Parallel Example: Phase 2

```text
T003 tests/core/map_layout_parser_test.gd   T004 tests/core/enemy_step_test.gd
T005 tests/core/world_parser_test.gd        T006 tests/core/world_state_test.gd
T007 tests/scenes/turn_input_test.gd
```

## Parallel Example: User Story 1

```text
T015 tests/core/world_engine_test.gd   T016 tests/data/demo_world_test.gd
T017 tests/scenes/world_demo_test.gd   T019 data/maps/world/*.tres, data/world/demo_world.tres
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational (CRITICAL - blocks all stories)
3. Complete Phase 3: User Story 1
4. **STOP and VALIDATE**: Test User Story 1 independently, report to the owner for a playtest

### Incremental Delivery

1. Setup + Foundational → foundation ready
2. US1 → walk the world → report
3. US2 → pursuit and walk home → report
4. US3 → restart, replay, invalid world → report
5. Phase 6 → documents, handoff note

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Verify tests fail before implementing
- Commit only when the owner asks; git hooks must never be bypassed
- Stop at every checkpoint for the owner's playtest
