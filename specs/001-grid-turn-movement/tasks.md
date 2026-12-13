---

description: "Task list for Spec 001 Grid Map and Turn-Based Movement"
---

# Tasks: Grid Map and Turn-Based Movement

**Input**: Design documents from `/specs/001-grid-turn-movement/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/, quickstart.md

**Tests**: REQUIRED (Constitution II, Testability First). Every phase that adds or changes logic starts with its
test tasks. Rules go into `scripts/core/` with GdUnit4 unit tests; scene wiring is covered by headless scene tests;
a playtest is never the only verification of a task. Which test covers which spec item: research.md R7.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (US1, US2, US3)

## Path Conventions

- Godot single project: `scripts/core/`, `scripts/nodes/`, `scenes/`, `data/`, `translations/` and `tests/` at
  repository root (plan.md Project Structure)
- Game values go into `data/`, player-facing text into `translations/` by key (Constitution V, VI)
- Test files end in `_test.gd` and extend `GdUnitTestSuite` (as `tests/smoke/translation_test.gd`)

## Phase Rules (apply to every phase)

- Test tasks come before the implementation tasks they cover; run them and confirm they fail first.
- The last task of every phase is: "Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root
  cause and fix until every check passes."
- Three failed rounds on the same problem: stop and report to the owner.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project settings and translation keys the feature needs (no plugins: research R5)

- [X] T001 Add the input actions `move_up`, `move_down`, `move_left`, `move_right`, `wait_turn`, `restart` with
  their physical keys to `project.godot` `[input]`, exactly as in contracts/input-and-hud.md
- [X] T002 Add the keys `ui.hud.turn` (with `{turn}`), `ui.demo.keys`, `ui.demo.map_error` to
  `translations/strings.csv` (`zh_TW`, `en`, `_source_hash` = first 12 hex of SHA-256 of the `zh_TW` text, computed
  with a Python script; meanings in data-model.md "Translation keys"); record the AI-translated rows in
  `assets/AI_CONTENT.md`; re-import so the `.translation` files are regenerated
- [X] T003 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Map data, map parsing and game state that every user story depends on

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [X] T004 [P] GdUnit4 tests in `tests/core/map_layout_parser_test.gd`: a valid map gives `MapLayout.width`,
  `MapLayout.height`, `MapLayout.walls` (through `is_wall`), `MapLayout.player_start` and `MapLayout.enemy_starts` in reading order (data-model.md);
  one test per error row of contracts/map-layout-format.md (message shape, row and column); several problems are all
  reported; `MapLayoutParseResult.layout` is `null` whenever `MapLayoutParseResult.errors` is not empty
  (data-model.md); changing one row changes the layout (SC-006); `in_bounds`, `is_wall` (true outside) and
  `is_floor`
- [X] T005 [P] GdUnit4 tests in `tests/core/game_state_test.gd`: `GameState.initial(layout)` gives the starts and
  `GameState.turn` 0, `GameState.enemies` in `MapLayout.enemy_starts` order (data-model.md); `is_occupied` for player,
  enemies and free cells; `duplicate_state` is independent of the original; `equals` for equal and differing states
- [X] T006 [P] Create `MapLayoutResource` (`extends Resource`, `@export var rows: PackedStringArray`) in
  `scripts/core/map_layout_resource.gd` (data-model.md `MapLayoutResource.rows`)
- [X] T007 Implement `MapLayout` in `scripts/core/map_layout.gd` (data-model.md `MapLayout.width`,
  `MapLayout.height`, `MapLayout.player_start`, `MapLayout.enemy_starts`, `MapLayout.walls`; no `Node` anywhere)
- [X] T008 Implement `MapLayoutParser` and `MapLayoutParseResult` in `scripts/core/map_layout_parser.gd`
  (contracts/map-layout-format.md, contracts/turn-engine.md; data-model.md `MapLayoutParseResult.layout`,
  `MapLayoutParseResult.errors`) until T004 passes
- [X] T009 Implement `GameState` in `scripts/core/game_state.gd` (data-model.md `GameState.player`,
  `GameState.enemies`, `GameState.turn`) until T005 passes
- [X] T010 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

**Checkpoint**: Foundation ready - user story implementation can now begin

---

## Phase 3: User Story 1 - Walk the player around a small map (Priority: P1) 🎯 MVP

**Goal**: A playable demo: the map as colored squares, the player moves with arrows and WASD, walls, edge and actors
block, the turn counter counts accepted moves. Enemies are drawn and block but do not act yet.

**Independent Test**: `tests/core/turn_engine_test.gd`, `tests/data/demo_map_test.gd`,
`tests/scenes/grid_demo_test.gd` pass headless; F5 in VS Code shows the map and the player walks around.

### Tests for User Story 1

> **NOTE: Write these tests FIRST, ensure they FAIL before implementation**

- [X] T011 [P] [US1] GdUnit4 tests in `tests/core/turn_engine_test.gd` on small inline maps: `try_move` into floor
  moves the player and sets `GameState.turn` to 1 (scenario 1.1); into a wall, off the edge and into an enemy returns
  `false`, changes nothing and emits no `state_changed` (scenarios 1.2, 1.3, FR-005); repeated moves go one cell each
  (scenario 1.4); a non-unit direction is refused (data-model.md "TurnEngine"); an accepted move emits
  `state_changed` once; `reset()` after a few moves restores `MapLayout.player_start` and `GameState.turn` 0 and emits
  `state_changed` (data-model.md; Constitution II: every public function tested where it is added)
- [X] T012 [P] [US1] GdUnit4 test in `tests/data/demo_map_test.gd`: `res://data/maps/demo_map.tres` loads as a
  `MapLayoutResource`, parses without errors, fits 40 x 22 cells and has at least two enemies (FR-001, FR-002)
- [X] T013 [P] [US1] Headless scene test in `tests/scenes/grid_demo_test.gd`: every action of
  contracts/input-and-hud.md has its keys in `InputMap`; instantiating `scenes/demo/grid_demo.tscn` shows turn 0;
  `handle_action(&"move_right")` on a free cell returns `true` and updates the HUD label before returning (SC-002);
  the label reads the translated counter for `en` and `zh_TW` (FR-011; CJK expected text as `\u` escapes); a blocked
  move returns `false`; an invalid map shows `ui.demo.map_error` instead of the map; through the input path of
  contracts/input-and-hud.md: two move events in one frame (`_unhandled_input` twice, then one `_process`) move the
  player once (edge cases "two keys", "key press while a turn is shown"); an echo event is ignored; a held move
  (`Input.action_press`) does not repeat before 0.25 s, repeats once at 0.25 s and then once every 0.12 s, and stops
  after `Input.action_release` (spec assumption "held keys repeat")

### Implementation for User Story 1

- [X] T014 [US1] Implement `TurnEngine` in `scripts/core/turn_engine.gd` (contracts/turn-engine.md: `_init`,
  `try_move`, `reset`, signal `state_changed`; data-model.md "TurnEngine"); the "run enemies" step is an empty
  private method for now; until T011 passes
- [X] T015 [P] [US1] Create `data/maps/demo_map.tres` (`MapLayoutResource`, a walled map of about 24 x 14 cells
  with inner walls, one `@` and four `E`; plan.md Performance Goals, research R6) until T012 passes
- [X] T016 [P] [US1] Implement `MapView` (`Node2D`) in `scripts/nodes/map_view.gd`: `_draw` with `draw_rect` for
  floor, wall, player and enemies; exported colors and `cell_size` 16; `show_state(layout, state)` calls
  `queue_redraw()` (research R6)
- [X] T017 [US1] Implement `GridDemo` in `scripts/nodes/grid_demo.gd`: exported `map: MapLayoutResource`; parses it
  on `_ready` (errors: `push_error` each message, show `ui.demo.map_error`); owns the `TurnEngine`; HUD on
  `state_changed`; `handle_action(action) -> bool`; the input path of contracts/input-and-hud.md
  (`_unhandled_input` stores one pending action and ignores echo events; `_process(delta)` applies at most one action
  per frame and repeats a held move after `repeat_delay` 0.25 s every `repeat_interval` 0.12 s; research R4)
- [X] T018 [US1] Create `scenes/demo/grid_demo.tscn` (`GridDemo` root, `MapView` child, `CanvasLayer` HUD with the
  turn label and the key help label `ui.demo.keys`, `map` = `demo_map.tres`); set `run/main_scene` in
  `project.godot` to it; delete `scenes/main.tscn` (plan.md Design Delta); until T013 passes
- [X] T019 [US1] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes

**Checkpoint**: User Story 1 is playable from VS Code and tested headless; report to the owner

---

## Phase 4: User Story 2 - Enemies act after every player turn (Priority: P2)

**Goal**: After every accepted move each enemy, in reading order, steps one cell toward the player or waits.

**Independent Test**: `tests/core/enemy_step_test.gd` and the enemy tests of `tests/core/turn_engine_test.gd` pass;
in the demo the enemies close in and stop next to the player.

### Tests for User Story 2

> **NOTE: Write these tests FIRST, ensure they FAIL before implementation**

- [X] T020 [P] [US2] GdUnit4 tests in `tests/core/enemy_step_test.gd` (rule: research R3, data-model.md
  "EnemyStep"): open row (scenario 2.1); larger axis first; horizontal on a tie (edge "tie"); preferred step blocked
  by a wall, fallback on the other axis (scenario 2.2); other-axis distance zero, stays; next to the player, stays
  (scenario 2.4); target occupied by another enemy; fully surrounded, stays without error (edge "surrounded"); never
  returns a wall, outside or player cell (FR-010)
- [X] T021 [P] [US2] Add GdUnit4 tests to `tests/core/turn_engine_test.gd`: after an accepted move every enemy acts
  once in `GameState.enemies` order (data-model.md; FR-008); two enemies wanting the same cell, the first takes it
  and the second acts on the updated state (scenario 2.3); a refused move runs no enemy (scenario 2.5);
  `state_changed` is emitted once, after all enemies

### Implementation for User Story 2

- [X] T022 [US2] Implement `EnemyStep.choose(layout, state, index)` in `scripts/core/enemy_step.gd`
  (contracts/turn-engine.md) until T020 passes
- [X] T023 [US2] Fill the "run enemies" step of `TurnEngine` in `scripts/core/turn_engine.gd`: for each index in
  order, `GameState.enemies[i] = EnemyStep.choose(...)` on the live state (data-model.md `GameState.enemies`) until
  T021 passes
- [X] T024 [US2] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes

**Checkpoint**: User Stories 1 and 2 work independently; report to the owner

---

## Phase 5: User Story 3 - Wait, restart and get the same result every time (Priority: P3)

**Goal**: Wait spends a turn, restart returns to the start, the same inputs give the same state.

**Independent Test**: the wait, reset and determinism tests pass headless; in the demo Space or period waits and R
restarts.

### Tests for User Story 3

> **NOTE: Write these tests FIRST, ensure they FAIL before implementation**

- [X] T025 [P] [US3] Add GdUnit4 tests to `tests/core/turn_engine_test.gd`: `wait()` keeps the player, runs every
  enemy and adds one turn (scenario 3.1, FR-006, FR-007); `reset()` after moves restores the starts and
  `GameState.turn` 0 and emits `state_changed` (scenario 3.2, FR-012); 200 actions from a `RandomNumberGenerator`
  with a fixed seed, played on two engines, give `equals` states (scenario 3.3, FR-013, SC-004); after every turn
  of that run every actor is on floor inside the map and no two share a cell (SC-005; data-model.md "Invariant");
  `reset()` also after waits and in the middle of the 200-action run
- [X] T026 [P] [US3] Add headless scene tests to `tests/scenes/grid_demo_test.gd`: `handle_action(&"wait_turn")`
  advances the HUD counter; `handle_action(&"restart")` shows turn 0 and the starts; `wait_turn` and `restart` do not
  repeat when held (contracts/input-and-hud.md)

### Implementation for User Story 3

- [X] T027 [US3] Implement `wait()` in `scripts/core/turn_engine.gd` (contracts/turn-engine.md; `reset()` exists
  and is tested since T014/T011, extend it only if T025 shows a gap) until T025 passes
- [X] T028 [US3] Handle `wait_turn` and `restart` in `scripts/nodes/grid_demo.gd` (no repeat) until T026 passes
- [X] T029 [US3] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes

**Checkpoint**: All user stories are independently functional

---

## Phase 6: Demo, Documentation and Handoff

**Purpose**: Keep the design documents true to `develop` (fixed tasks, keep them)

- [X] T030 Update the demo scene `scenes/demo/grid_demo.tscn` so the stage ends with a runnable, playtestable scene;
  ask the owner to play it with the steps of quickstart.md (FR-015, FR-016, SC-001, SC-002 feel)
- [X] T031 Create `specs/architecture.md` as listed in plan.md Design Delta (layers, `TurnEngine` and
  `state_changed`, the map data format, the demo scene)
- [X] T032 Dual design documents: update `format-comparison.md` (Implementation Scope actual column, Effort,
  Verdict) and the Decision Log of `legacy-design.md`
- [X] T033 Record AI-generated content in `assets/AI_CONTENT.md` (the translation rows of T002, or note "none"
  otherwise)
- [X] T034 Update `CLAUDE.md` if commands, conventions or the architecture summary changed; mark Spec 001 in
  `TODO.md`
- [X] T035 Add a `docs/SESSION_LOG.md` note (Done / Status / Next) on this branch
- [X] T036 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **User Stories (Phase 3+)**: All depend on Foundational phase completion; proceed in priority order (P1 → P2 → P3)
- **US2** builds on `TurnEngine` from US1 (T014, the "run enemies" step); **US3** extends `TurnEngine` and `GridDemo`
  from US1; neither needs the other
- **Demo, Documentation and Handoff (Final Phase)**: Depends on all user stories being complete

### Within Each User Story

- Tests MUST be written and FAIL before implementation
- Core rules and data before node scripts, node scripts before scenes and UI
- Story complete (checks pass) before moving to the next priority

### Parallel Opportunities

- Phase 2: T004, T005, T006 together; then T007 before T008 (the parser creates layouts); T009 after T007
- US1: T011, T012, T013 together; T015 and T016 together once T014 is done
- US2: T020 and T021 together
- US3: T025 and T026 together

### Parallel Example: User Story 1

```text
Write together: T011 tests/core/turn_engine_test.gd, T012 tests/data/demo_map_test.gd,
                T013 tests/scenes/grid_demo_test.gd
Then:           T014 scripts/core/turn_engine.gd
Then together:  T015 data/maps/demo_map.tres, T016 scripts/nodes/map_view.gd
Then:           T017 scripts/nodes/grid_demo.gd, T018 scenes/demo/grid_demo.tscn
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational (CRITICAL - blocks all stories)
3. Complete Phase 3: User Story 1
4. **STOP and VALIDATE**: Test User Story 1 independently, report to the owner

### Incremental Delivery

1. Complete Setup + Foundational → Foundation ready
2. Add User Story 1 → Test independently → report
3. Add User Story 2 → Test independently → report
4. Add User Story 3 → Test independently → report
5. Phase 6 → playtest by the owner → handoff

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story should be independently completable and testable
- Verify tests fail before implementing
- CJK expected texts in tests are `\u` escapes, converted with a Python script, then the language check runs
- Commit only when the owner asks; git hooks must never be bypassed
- Stop at any checkpoint to validate story independently
