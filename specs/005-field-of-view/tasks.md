---

description: "Task list for Spec 005 field of view"
---

# Tasks: Field of View

**Input**: Design documents from `/specs/005-field-of-view/`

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
- Every Spec 001 to 003 suite passes unchanged: their worlds have no vision data (research.md R4). The only edited
  existing suite is `tests/data/demo_world_test.gd`, which gains checks (T026).
- Implementation starts only after the owner confirmed the design (Constitution I) and the `design-review` stage
  is closed.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Test builders shared by every vision suite

- [X] T001 Create `tests/core/vision_fixtures.gd` (builders, not a suite): a `MapLayout` from rows, a
  `VisionResource` with given ranges, a `WorldResource` with vision on top of `tests/core/world_fixtures.gd` and
  `tests/core/combat_fixtures.gd` (with and without combat), and a helper that renders a `PackedByteArray` of
  visible cells as rows of `#`, `.`, `o` for readable assertions
- [X] T002 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes (T006 and T007 were done first: the fixtures of T001 refer to `VisionResource` and
  `WorldResource.vision`, plain data fields without rules)

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: The visibility rule, the vision data and its validation, and the new state fields every story uses

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

### Tests

- [X] T003 [P] GdUnit4 tests of `Vision.in_range`, `Vision.line_clear` and `Vision.sees` in
  `tests/core/vision_test.gd` (contracts/vision-engine.md "Vision" guarantees; research.md R1 to R3): the range
  circle for r = 1, 2, 8 (`dx² + dy² <= r(r+1)`), walls seen but not seen through, the corner-gap rule, a cell sees
  itself, the four orthogonal neighbors are always seen, out-of-bounds cells never seen; `visible_cells` equals
  `sees` for every cell of a small map
- [X] T004 [P] GdUnit4 symmetry tests in `tests/core/vision_symmetry_test.gd` (FR-002, SC-001, research.md R12):
  (a) `in_range(a, b, r) == in_range(b, a, r)` for every offset within 40 and every r in 1..40; (b) the
  range-independent part, `line_clear(a, b) or line_clear(b, a)`, is evaluated once per pair for every pair of cells
  of three small test maps (pillars, corridors, diagonal wall corners) and of each of the four shipped maps
  `data/maps/world/*.tres`, and `sees(a, b, r) == sees(b, a, r)` follows for every r in 1..40 from (a) and (b); the
  test also checks `sees` directly for every pair and every r on the small maps; (b2) on each shipped map, the
  production `sees(a, b, 40) == sees(b, a, 40)` and `sees(a, b, 40) == (in_range(a, b, 40) and (line_clear(a, b) or
  line_clear(b, a)))` for every pair of cells, including in-range pairs with both lines blocked (design review C05,
  C06); (c) `visible_cells(a, r)` holds `b`
  exactly when `sees(a, b, r)` for every cell `a` of the small maps at r = 1, 8, 40
- [X] T005 [P] GdUnit4 parser tests in `tests/core/world_vision_parser_test.gd`, one test per message of
  contracts/vision-format.md (V1, V2 through `WorldParser`, V3 through `CombatParser` as `combat: ...`), the
  accepted bounds 1 and 40 on a small and a full-size map, a world without vision builds with
  `World.has_vision == false`, and a world with vision fills `World.player_sight`, `World.enemy_sight` and
  `World.sight_of_kind` (kind override and default)

### Implementation

- [X] T006 [P] Create `scripts/core/vision_resource.gd` (`VisionResource`) with `VisionResource.player_sight_range`
  and `VisionResource.enemy_sight_range` per data-model.md
- [X] T007 [P] Add `WorldResource.vision` (data-model.md) to `scripts/core/world_resource.gd` and
  `CombatantResource.sight_range` (data-model.md) to `scripts/core/combatant_resource.gd`
- [X] T008 Implement `scripts/core/vision.gd` (`Vision`: `in_range`, `line_clear`, `sees`, `visible_cells` with the
  clipped bounding square of research.md R11) until T003 and T004 pass
- [X] T009 Add message V3 to `scripts/core/combat_parser.gd` and messages V1, V2 to `scripts/core/world_parser.gd`
  (bound `MapLayoutParser.MAX_WIDTH`), and the vision fields `World.has_vision`, `World.player_sight`,
  `World.enemy_sight` with `World.sight_of_kind` (data-model.md) in `scripts/core/world.gd`, filled by
  `WorldParser`, until T005 passes
- [X] T010 Add `MapState.last_known` (a sixth aligned list; `add` gains the optional argument, `remove`,
  `duplicate_state`, `equals` keep it) and `MapState.seen` (data-model.md) to `scripts/core/map_state.gd`, and
  `WorldState.has_vision` and `WorldState.visible` (data-model.md; `initial`, `duplicate_state`, `equals`) to
  `scripts/core/world_state.gd`, with GdUnit4 tests of the copies and comparisons in
  `tests/core/world_vision_state_test.gd` written first
- [X] T011 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

**Checkpoint**: Foundation ready - user story implementation can now begin

---

## Phase 3: User Story 1 - See only what the character can see (Priority: P1) 🎯 MVP

**Goal**: The player's view, the per-map memory, fog drawing, and selection and attacks limited to visible enemies

**Independent Test**: In the world demo, walk along a wall and see the cells behind it stay dark; leave a room and
see it dimmed without its enemies; change map and return; Tab and clicks only find visible enemies. Automatically:
T012 to T014.

### Tests for User Story 1

> **NOTE: Write these tests FIRST, ensure they FAIL before implementation**

- [X] T012 [P] [US1] GdUnit4 tests in `tests/core/world_vision_test.gd` (FR-001, FR-003, US1 scenarios 1-3, 7, 8):
  the view after construction, after a move, a wait, an attack turn and a crossing; `seen` grows and is kept per map
  across crossings and returns; `reset` clears every map's `seen` and leaves the start view; a fatal turn right after
  a move and right after a crossing shows the view from the final cell on the destination map, and it stays
  unchanged until `reset` (design review C01); `cell_states()` values 2 / 1 / 0; worlds without vision return empty
  `cell_states()` and
  `is_visible` true
- [X] T013 [P] [US1] GdUnit4 tests in `tests/core/world_vision_select_test.gd` (FR-005, research.md R9): `enemy_ids`,
  `targets` and `enemy_at` skip enemies on cells that are not visible; `enemy_cell` is not filtered; `attack` on a
  cell that is not visible returns false with nothing changed and no signal; `Targeting.keep_only(enemy_ids())`
  drops a selected enemy that left the view
- [X] T014 [P] [US1] Headless scene tests in `tests/scenes/world_demo_vision_test.gd` (FR-004, FR-005, US1 scenarios
  4-6, contracts/view-and-input.md): `MapView.cell_state` matches `cell_states()`; `MapView.enemy_drawn` is false for
  enemies on remembered or unknown cells; Tab and a click find only visible enemies; a click on a dark cell clears
  the selection; a selected enemy that walks out of view is deselected after the turn; a world without vision draws
  every cell as visible

### Implementation for User Story 1

- [X] T015 [US1] In `scripts/core/world_engine.gd`: `_update_view()` (fills `WorldState.visible` and the current
  map's `MapState.seen` from the player's final cell, also in the fatal turn), called from `_init`, `reset` and
  `_finish_turn` before
  `state_changed`; `cell_states()` and `is_visible(cell)` per contracts/vision-engine.md; until T012 passes
- [X] T016 [US1] In `scripts/core/world_engine.gd`: filter `enemy_ids`, `targets` and `enemy_at` by visibility and
  refuse `attack` on a cell that is not visible (contracts/vision-engine.md "Queries"), until T013 passes
- [X] T017 [US1] In `scripts/nodes/map_view.gd`: the optional `cell_states` argument of `show_state`, the exports
  `unknown_color` and `remembered_dim`, the accessors `cell_state` and `enemy_drawn`, fog drawing per
  contracts/view-and-input.md; in `scripts/nodes/world_demo.gd` pass `world_engine.cell_states()`; until T014 passes
- [X] T018 [US1] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes

**Checkpoint**: At this point, User Story 1 should be fully functional and testable independently (the demo still
has no vision data until T029; the scene tests use fixtures with vision)

---

## Phase 4: User Story 2 - Enemies notice the player only when they can see them (Priority: P2)

**Goal**: Enemy perception, the last known cell on every map, the departure sight check and pursuit by chasing
enemies only

**Independent Test**: In the demo, stay behind a wall near an enemy and see that it does not come; step into its
sight and see it chase; break sight and see it search, then go home; cross an edge hidden from enemies that never
saw you (or gave up) and see nobody follow, while an enemy still searching for you follows. Automatically: T019 to
T021.

### Tests for User Story 2

- [X] T019 [P] [US2] GdUnit4 tests in `tests/core/world_perception_test.gd` (FR-006, FR-007, US2 scenarios 1, 2,
  4-7, 9, research.md R6): an enemy that sees the player chases and records `last_known`; an adjacent enemy always
  attacks (with combat); an enemy without sight and without `last_known` steps home, also when that step brings it
  closer to the unseen player (review C01); an enemy steps toward `last_known` while the unseen player stands beyond
  it in the same corridor; a step that lands on `last_known` clears it (exactly one step that action), the enemy
  walks home from its next action, and a hidden crossing right after that arrival is not followed by it (design
  review C02); a refused step clears it and the enemy stays that turn, then walks home; seeing again resets
  `last_known`; sight is
  checked after the earlier enemies' steps (turn order); enemies on other maps follow `last_known` first, then home
- [X] T020 [P] [US2] GdUnit4 tests in `tests/core/world_vision_pursuit_test.gd` (FR-008, US2 scenario 8, research.md
  R7, reviews C02 and C07): an enemy within the pursuit distance that sees only the departure cell pursues; the same
  enemy behind a wall does not; an enemy with an older `last_known` within the distance pursues; an enemy beyond
  the distance that sees the departure cell stays and its `last_known` becomes the departure cell (overwriting an
  older one in the opposite direction), then it walks there and home; a pursuer joins with no `last_known`; worlds
  without vision keep the Spec 002 pursuit
- [X] T021 [P] [US2] GdUnit4 replay tests in `tests/core/world_vision_replay_test.gd` (FR-010, SC-003, SC-004): a
  scripted run of at least 200 actions with crossings and at least 20 attacks on a vision world with combat, replayed
  after `reset`, with `WorldState.equals` every turn; every turn checks that no enemy on a cell that is not visible is
  returned by `enemy_ids` and that every enemy's step matches research.md R6 given the state before its action

### Implementation for User Story 2

- [X] T022 [US2] In `scripts/core/world_engine.gd`: the R6 rule for the current map's enemies (`_chase` with
  vision: sight check with `World.sight_of_kind`, `MapState.last_known` update, attack or step toward the player,
  otherwise toward `last_known` with clearing, otherwise home) and for other maps (`_walk_home` with vision:
  `last_known` first, then home), without changing the no-vision paths, until T019 passes
- [X] T023 [US2] In `scripts/core/world_engine.gd`: `_perceive_departure(map_index)` in `try_move` before
  `_start_pursuit` for a crossing; `_start_pursuit` with vision takes only enemies with a `last_known`; `_arrive`
  adds pursuers with `last_known = NO_CELL`; until T020 and T021 pass
- [X] T024 [US2] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes

**Checkpoint**: User Stories 1 and 2 work independently

---

## Phase 5: User Story 3 - Tune sight ranges from data (Priority: P3)

**Goal**: The demo world has vision data; every documented value reaches the rules; invalid values are reported

**Independent Test**: Change `player_sight_range` in `data/world/demo_world.tres`, run the demo and see the visible
area change; set it to 0 and see the data error. Automatically: T025, T026.

### Tests for User Story 3

- [X] T025 [P] [US3] GdUnit4 tests in `tests/core/world_vision_data_test.gd` (SC-006): changing
  `VisionResource.player_sight_range`, `VisionResource.enemy_sight_range` and an enemy kind's
  `CombatantResource.sight_range` (data-model.md) changes the computed view or the enemy's decision on a fixed map;
  a world without combat uses `enemy_sight_range` for every enemy
- [X] T026 [P] [US3] Extend `tests/data/demo_world_test.gd` (additions only): the shipped world has vision data within
  1..40, the view at the start is not the whole map, and every enemy kind's `sight_range` is 0 or within 1..40.
  Expected to fail until T029 adds the data; the check run of T028 shows only this failure, T031 passes
- [X] T027 [P] [US3] Headless scene test in `tests/scenes/world_demo_vision_test.gd` (or a second suite
  `world_demo_vision_data_test.gd` when the first reaches 20 tests): a world with an invalid sight range shows the
  data error instead of the map (US3 scenario 2)

### Implementation for User Story 3

- [X] T028 [US3] Run T025 to T027 against the Phase 2 to 4 code; fix only what they show (no new rule expected)
- [X] T029 [US3] Add the `VisionResource` sub-resource (`player_sight_range = 8`, `enemy_sight_range = 6`) to
  `data/world/demo_world.tres` per contracts/vision-format.md "Demo data"; `data/combat/demo_combat.tres` unchanged (T033 lowered the enemy range to 4 in data)
- [X] T030 [US3] Confirm T026 passes on the shipped data; run the demo headless once and read the output for errors
  or warnings
- [X] T031 [US3] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes

**Checkpoint**: All user stories are independently functional

---

## Phase 6: Performance and Playtest

**Purpose**: SC-005 and the owner's playtest (SC-002)

- [X] T032 GdUnit4 timing test in `tests/core/vision_performance_test.gd` (SC-005, research.md R11): a fixed 40 x 22
  map with walls, 12 enemies, player range 8, enemy range 6; the test plays 110 `wait()` turns through `WorldEngine`
  and records every enemy's cell before each turn (where it acts and checks sight) and the player's cell after it
  (design review C04); for the last 100 turns (the first 10 are warm-up) it times, with `Time.get_ticks_usec()`,
  exactly the work the engine does for that turn: `Vision.visible_cells` from the player's cell plus one
  `Vision.sees` per enemy from its pre-step cell; the workload includes an enemy that crosses the edge of its sight
  range during its step; the median is under 5 ms and is printed. No
  timing code is added to `scripts/core/`. The test must pass locally and in `ci/gdunit` on GitHub; a failure there
  is reported to the owner, the threshold is never raised (Constitution III)
- [X] T033 Owner playtest of quickstart.md "Playtest" (SC-002): record the result in legacy-design.md "Decision Log";
  sight ranges changed by the owner go into `data/` only
- [X] T034 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

---

## Phase 7: Demo, Documentation and Handoff

**Purpose**: Keep the design documents true to `develop` (fixed tasks, keep them)

- [X] T035 Update the demo scene in scenes/demo/ so the stage ends with a runnable, playtestable scene (the world demo
  with vision data, T029; no scene file change expected)
- [X] T036 Update `specs/architecture.md` as listed in plan.md Design Delta (layers diagram, "Field of view (Spec
  005)" section, the two vision-only changes in "World engine", vision data format, `sight_range`, fog drawing in
  "Scenes", `seen` and `last_known` in "Saved data")
- [X] T037 Dual design documents: update `format-comparison.md` with what the implementation actually changed, and
  the legacy-design.md "Decision Log"
- [X] T038 Record AI-generated content in `assets/AI_CONTENT.md` (or note "none": no art, audio or translated text in
  this feature); result: none
- [X] T039 Update `AGENTS.md` "Current status" (Spec 005 done) and `TODO.md` (Spec 005 checked, the Spec 004 entry
  checked); `CLAUDE.md` only if commands or conventions changed
- [X] T040 Call the `final-review` stage: `py -3.15 tools/review_call.py --reviewer codex --stage final-review --ask
  "<what to check>"`; answer every id in the response file and review again after changes
- [X] T041 Add a `docs/SESSION_LOG.md` note (Done / Status / Next, with `Writer:`, `Reviewer:` and `Findings:`) on this
  branch, also noting that T051 of Spec 004 (`github_protection.py --apply`) was run by the owner on 2026-12-15
- [X] T042 Run the checks listed in `CLAUDE.md`

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **User Stories (Phase 3+)**: All depend on Foundational phase completion; proceed in priority order (P1 → P2 → P3)
  - US2 uses the view update of US1 (T015) only for the replay test's selection check (T021); its rule tests
    (T019, T020) depend on Phase 2 alone
  - US3 depends on US1 and US2 only for T029/T030 (the demo with vision should behave fully)
- **Performance and Playtest (Phase 6)**: after all stories
- **Demo, Documentation and Handoff (Final Phase)**: Depends on all desired user stories being complete

### Within Each User Story

- Tests MUST be written and FAIL before implementation
- Core rules and data before node scripts, node scripts before scenes and UI
- Story complete (checks pass) before moving to the next priority

### Parallel Opportunities

- Phase 2: T003, T004, T005 (tests) together; T006, T007 together
- US1: T012, T013, T014 together; T015 and T016 touch the same file (sequential)
- US2: T019, T020, T021 together; T022 and T023 touch the same file (sequential)
- US3: T025, T026, T027 together

### Parallel Example: User Story 1

```text
Write together: T012 tests/core/world_vision_test.gd
                T013 tests/core/world_vision_select_test.gd
                T014 tests/scenes/world_demo_vision_test.gd
Then in order:  T015 -> T016 (world_engine.gd) -> T017 (map_view.gd, world_demo.gd)
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational (CRITICAL - blocks all stories)
3. Complete Phase 3: User Story 1
4. **STOP and VALIDATE**: Test User Story 1 independently, report to the owner (to playtest US1 before T029, the
   owner can add the vision sub-resource temporarily, or T029 can be moved forward on request)

### Incremental Delivery

1. Complete Setup + Foundational → Foundation ready
2. Add User Story 1 → Test independently → report
3. Add User Story 2 → Test independently → report
4. Add User Story 3 → demo data → playtest
5. Each story adds value without breaking previous stories

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story should be independently completable and testable
- Verify tests fail before implementing
- Commit only when the owner asks; git hooks must never be bypassed
- Stop at any checkpoint to validate story independently
- Avoid: vague tasks, same file conflicts, cross-story dependencies that break independence
