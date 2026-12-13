---

description: "Task list template for feature implementation (Fredsstationen override)"
---

# Tasks: [FEATURE NAME]

**Input**: Design documents from `/specs/[###-feature-name]/`

**Prerequisites**: plan.md (required), spec.md (required for user stories), research.md, data-model.md, contracts/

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

<!--
  ============================================================================
  IMPORTANT: The tasks below are SAMPLE TASKS for illustration purposes only.

  The /speckit-tasks command MUST replace these with actual tasks based on:
  - User stories from spec.md (with their priorities P1, P2, P3...)
  - Feature requirements from plan.md
  - Entities from data-model.md
  - Contracts from contracts/

  Tasks MUST be organized by user story so each story can be:
  - Implemented independently
  - Tested independently
  - Delivered as an MVP increment

  DO NOT keep these sample tasks in the generated tasks.md file.
  The Phase Rules and the final phase's fixed tasks MUST be kept.
  ============================================================================
-->

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Plugins, project settings and structure the feature needs

- [ ] T001 Add [plugin] under addons/ (reason recorded in research.md and docs/TOOLS.md, Constitution IV)
- [ ] T002 Run the checks listed in `CLAUDE.md`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core rules, data resources and signals that every user story depends on

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [ ] T003 [P] GdUnit4 tests for [rule] in tests/core/test_[name].gd
- [ ] T004 [P] Create [Resource] in scripts/core/[name].gd and data/[area]/[name].tres
- [ ] T005 Implement [rule] in scripts/core/[name].gd (seeded RNG where random, Constitution V)
- [ ] T006 Run the checks listed in `CLAUDE.md`

**Checkpoint**: Foundation ready - user story implementation can now begin

---

## Phase 3: User Story 1 - [Title] (Priority: P1) 🎯 MVP

**Goal**: [Brief description of what this story delivers]

**Independent Test**: [How to verify this story works on its own]

### Tests for User Story 1

> **NOTE: Write these tests FIRST, ensure they FAIL before implementation**

- [ ] T007 [P] [US1] GdUnit4 tests for [behavior] in tests/core/test_[name].gd
- [ ] T008 [P] [US1] Headless scene test for [flow] in tests/scenes/test_[scene].gd

### Implementation for User Story 1

- [ ] T009 [US1] Implement [rule] in scripts/core/[name].gd
- [ ] T010 [US1] Wire [scene] in scenes/[area]/[name].tscn with scripts/nodes/[name].gd (presentation only)
- [ ] T011 [US1] Add translation keys to translations/ (zh_TW, en with source hash)
- [ ] T012 [US1] Run the checks listed in `CLAUDE.md`

**Checkpoint**: At this point, User Story 1 should be fully functional and testable independently

---

[Add more user story phases as needed, following the same pattern]

---

## Phase N: Demo, Documentation and Handoff

**Purpose**: Keep the design documents true to `develop` (fixed tasks, keep them)

- [ ] TXXX Update the demo scene in scenes/demo/ so the stage ends with a runnable, playtestable scene
- [ ] TXXX Update `specs/architecture.md` as listed in plan.md Design Delta (or note "no change")
- [ ] TXXX Dual design documents: update `format-comparison.md` with what the implementation actually changed
- [ ] TXXX Record AI-generated content in `assets/AI_CONTENT.md` (or note "none")
- [ ] TXXX Update `CLAUDE.md` if commands, conventions or the architecture summary changed
- [ ] TXXX Add a `docs/SESSION_LOG.md` note (Done / Status / Next) on this branch
- [ ] TXXX Run the checks listed in `CLAUDE.md`

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **User Stories (Phase 3+)**: All depend on Foundational phase completion; proceed in priority order (P1 → P2 → P3)
- **Demo, Documentation and Handoff (Final Phase)**: Depends on all desired user stories being complete

### Within Each User Story

- Tests MUST be written and FAIL before implementation
- Core rules and data before node scripts, node scripts before scenes and UI
- Story complete (checks pass) before moving to the next priority

### Parallel Opportunities

- Tasks marked [P] touch different files and can be done in any order within their phase
- Tests for a user story marked [P] can be written together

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
4. Each story adds value without breaking previous stories

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story should be independently completable and testable
- Verify tests fail before implementing
- Commit only when the owner asks; git hooks must never be bypassed
- Stop at any checkpoint to validate story independently
- Avoid: vague tasks, same file conflicts, cross-story dependencies that break independence
