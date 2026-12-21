---

description: "Task list for Spec 007 data layer"
---

# Tasks: Data Layer (Items, Skills, Monsters)

**Input**: Design documents from `/specs/007-data-layer/`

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
- Implementation starts only after the `design-review` stage is closed and the owner confirmed the design and the
  `zh_TW` texts (Constitution I, FR-020).
- Test suites stay at 20 test functions or fewer (gdlint `max-public-methods`); a suite that would pass it is split by
  topic.
- Existing tests change only as approved in research.md R11 (T021). Any other existing assertion that fails goes to the
  owner before it is changed (Constitution III).
- "D" numbers are the messages of contracts/catalog-format.md; "R" numbers are the decisions of research.md.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Record today's play before anything changes, and add the texts

- [X] T001 Write `tests/data/demo_recording.gd` (helper, not a suite): plays the 240 fixed actions of R12 in
  `data/world/demo_world.tres` and returns the recorded values per turn, without attack ids (R6). Save the result once
  as `tests/data/recordings/demo_before_catalog.json`, before any other change of this feature
- [X] T002 Write `tests/data/demo_recording_test.gd`: the replay equals the file on every turn, and the file holds at
  least 200 turns with a crossing, a melee and a ranged attack, a hit, a miss, a defeat and a provoked enemy (SC-001).
  It passes on the unchanged code
- [X] T003 [P] Add every key of contracts/view-and-input.md "Translation keys" to `translations/strings.csv` with the
  `zh_TW` texts of `translations/drafts/007-data-layer.md`, `en` and `_source_hash`, and the new terms to
  `translations/glossary.md`
- [X] T004 Run the checks listed in `CLAUDE.md`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: The typed entries and the field check that every story uses

- [X] T005 Write `tests/core/catalog_test.gd`, failing first: `Skill.is_basic()` is true only for damage with radius,
  cost and cooldown 0, with one case per condition; `Catalog` lookups give the entry, null for an unknown id and for an
  id of another type (Constitution II)
- [X] T006 Create `scripts/core/skill.gd` (`Skill`) with data-model.md `Skill.description_key`, `Skill.effect`,
  `Skill.cost`, `Skill.cooldown`, `Skill.radius`, `Skill.heal_min`, `Skill.heal_max` and `is_basic()`
- [X] T007 [P] Create `scripts/core/monster.gd` (`Monster`, data-model.md `Monster.description_key`) and
  `scripts/core/player_entry.gd` (`PlayerEntry`, data-model.md `PlayerEntry.combatant`, `PlayerEntry.max_stamina`,
  `PlayerEntry.stamina_regain`, `PlayerEntry.slots`, `PlayerEntry.numbered`); depends on T006
- [X] T008 [P] Create `scripts/core/item.gd` (`Item`) with data-model.md `Item.id`, `Item.name_key`,
  `Item.description_key`, `Item.category`, `Item.weight`, `Item.max_stack`, `Item.permanent`, `Item.skills`,
  `Item.defense`, `Item.evasion`, `Item.skill`; depends on T006
- [X] T009 Create `scripts/core/catalog.gd` (`Catalog`: data-model.md `Catalog.skills`, `Catalog.monsters`,
  `Catalog.items`, `Catalog.player`, lookups by id) and `scripts/core/catalog_parse_result.gd`
  (`CatalogParseResult.catalog`, `CatalogParseResult.errors`); depends on T006 to T008
- [X] T010 Write `tests/core/catalog_fields_test.gd`, failing first: for every field of the four tables of
  contracts/catalog-format.md the lowest and highest valid value, one below and above, a missing required field, a
  wrong kind, a fraction (`1.5`, `1.001`), `2.0` accepted, an unknown field, a field that does not apply, an unknown
  choice, empty text
  (D7 to D13, D15); messages name the entry and the field; one problem per field (SC-003, FR-023)
- [X] T011 Implement `scripts/core/catalog_fields.gd` (`CatalogFields`): the four tables and the check of one entry
  (R4); depends on T010
- [X] T012 Run the checks listed in `CLAUDE.md`

**Checkpoint**: Foundation ready - user story implementation can now begin

---

## Phase 3: User Story 1 - One catalog defines every monster and skill (Priority: P1) 🎯 MVP

**Goal**: The demo's monsters, attacks and player come from `data/catalog/` and play as before

**Independent Test**: `tests/data/demo_recording_test.gd` passes after the data move; a changed monster value reaches
every enemy of its kind

### Tests for User Story 1

- [X] T013 [US1] Write `tests/core/catalog_fixtures.gd` (builders that write a catalog folder to a temporary
  directory) and `tests/core/catalog_parser_test.gd`: valid skills, monsters and player in file order, optional monster
  fields, slots and numbered skills, a missing file, broken JSON with its line, wrong outer form, an entry that is not
  an object, a missing id, an id used twice, the same id in two types, an unknown skill and an empty
  skill list of a monster (D1 to D6, D16, D17, FR-001, FR-003, FR-010, FR-012)
- [X] T014 [P] [US1] Write `tests/core/combat_source_test.gd`: catalog data gives the same `Combat` values, sight and
  behavior per kind as equal inline data (builders of T013); kind order follows `CombatResource.monsters`; inline data
  is returned unchanged with one slot per attack id; worlds without combat still load (FR-002, FR-003, FR-021)
- [X] T015 [P] [US1] Write `tests/data/demo_catalog_test.gd`: the shipped catalog has no errors; `demo_combat.tres` has
  no inline player or kinds; a changed value in a copied catalog reaches every enemy of that kind; a new monster entry,
  its id and its glyph on a copied map give an acting enemy (US1.2, US1.3, SC-007; builders of T013)

### Implementation for User Story 1

- [X] T016 [US1] Implement `scripts/core/catalog_parser.gd` (`CatalogParser`): read the folder, skills, monsters and
  player, best-effort entries, D1 to D6, unknown skills (D16) and empty skill lists (D17), so that no world with an
  unresolved attack is created (R2, R4)
- [X] T017 [US1] Add data-model.md `CombatResource.catalog_dir` and `CombatResource.monsters` to
  `scripts/core/combat_resource.gd`, `Combat.slots`, `Combat.numbered`, `Combat.max_stamina` and
  `Combat.stamina_regain` to `scripts/core/combat.gd`, and `World.catalog` to `scripts/core/world.gd`
- [X] T018 [US1] Implement `scripts/core/combat_source.gd` (`CombatSource.resolve`) and let
  `scripts/core/combat_parser.gd` check only the hit chance bounds and the world-level rules for catalog data (R3)
- [X] T019 [US1] Use the effective combat data in `scripts/core/world_parser.gd` for behavior, map characters, sight and
  `Combat`, and look up the player's attack by slot in `scripts/core/world_engine.gd` (R5)
- [X] T020 [US1] Create `data/catalog/skills.json`, `monsters.json`, `player.json` and an empty list in `items.json`
  with the demo data of contracts/catalog-format.md, and reduce `data/combat/demo_combat.tres` to the seed, the hit
  chance bounds, the folder and the monster ids
- [X] T021 [US1] Change the two tests of R11 in `tests/data/demo_world_test.gd` as approved: same assertions on the
  parsed world's kinds, plus a check that the list is not empty
- [X] T022 [US1] Confirm that `tests/data/demo_recording_test.gd` passes with the recording of T001 unchanged (SC-001)
- [X] T023 [US1] Run the checks listed in `CLAUDE.md`

**Checkpoint**: The demo plays as before, from the catalog

---

## Phase 4: User Story 2 - Use skills in the world demo (Priority: P2)

**Goal**: Keys 1 to 9 use skills limited by stamina and cooldowns

**Independent Test**: Use each demo skill; see the effect, the cost, the countdown and each refusal

### Tests for User Story 2

- [X] T024 [P] [US2] Write `tests/core/skill_limit_test.gd`: cost and cooldown paid, refused on turns T+1 to T+N and
  ready on T+N+1, regain on every kind of turn and never above the maximum, maximum 0 and regain 0, refusal order,
  nothing changed and no signal on refusal, heal amount and cap, no heal at full health, unreachable target without
  payment or roll, limits kept across map edges, restart, every slot unknown
  while defeated, inline attacks never refused (US2.1 to US2.5, US2.7, US2.9, FR-007 to FR-009)
- [X] T025 [P] [US2] Write `tests/core/skill_area_test.gd`: radius 0 equals a single target, distance and walls from the
  target cell, an enemy outside the player's range or line is hit, the player is not, roll order with a miss followed
  by a hit, defeats inside the area, provoked and untouched peaceful enemies, an unseen enemy is hit with `seen` false
  (US2.6, US2.8, FR-005, FR-006)
- [X] T026 [P] [US2] Write `tests/core/targeting_skill_test.gd`: every row of the `Targeting` table in
  contracts/skill-engine.md; unchanged commands for all other actions; in an inline world with an attack called
  `skill_1`, key 1 changes neither selection nor world while `attack` with that id still works (FR-008, FR-021)
- [X] T027 [P] [US2] Write `tests/core/skill_replay_test.gd`: at least 200 actions with every effect, every refusal
  reason and an area skill on at least two enemies, equal states after a restart and from a copied state (SC-002,
  FR-011); `equals()` notices a difference in each new field
- [X] T028 [P] [US2] Write `tests/scenes/world_demo_skill_test.gd`: stamina and skill lines, waiting turns, each refusal
  text, heal line, unseen outcomes left out, number keys with and without a skill, labels hidden without a catalog, the
  texts inside the 640 x 360 view in both languages (FR-019)

### Implementation for User Story 2

- [X] T029 [US2] Add data-model.md `WorldState.stamina` and `WorldState.cooldowns` to `scripts/core/world_state.gd`
  (start, copy, equality) and `AttackOutcome.healed` and `AttackOutcome.seen` to `scripts/core/attack_outcome.gd`
- [X] T030 [US2] Implement `scripts/core/skill_turn.gd` (`SkillTurn`: `check`, `check_numbered`, `remaining`,
  `area_targets`, pay, heal,
  regain and countdown) as in contracts/skill-engine.md (R7, R8)
- [X] T031 [US2] Extend `attack`, `enemy_ids` and the end of the turn in `scripts/core/world_engine.gd` with the steps
  of contracts/skill-engine.md
- [X] T032 [US2] Extend `scripts/core/targeting.gd` with the skill actions and the optional `check` argument (R9)
- [X] T033 [US2] Add `skill_1` to `skill_9` and `toggle_catalog` to `project.godot` and `scripts/nodes/turn_input.gd`
- [X] T034 [US2] Add the stamina label, the skill list, the key line and the refusal and heal texts to
  `scenes/demo/world_demo.tscn` and `scripts/nodes/world_demo.gd`
- [X] T035 [US2] Run the checks listed in `CLAUDE.md`

**Checkpoint**: The three demo skills are playable

---

## Phase 5: User Story 3 - Define items and browse the catalog (Priority: P3)

**Goal**: Items exist as data, and C shows the whole catalog

**Independent Test**: Every shipped entry is listed and shown in both languages; no turn passes

### Tests for User Story 3

- [X] T036 [P] [US3] Write `tests/core/catalog_item_test.gd`: an item of each category with its fields, weapon skills
  and the consumable's skill resolved, file order, an empty list is valid; a skill reference that names an item says so
  (D16); a weapon with an empty skill list (D17) (FR-014, FR-015)
- [X] T037 [P] [US3] Write `tests/core/catalog_view_test.gd`: the exact rows for both effects, all five categories and a
  monster with and without world defaults (FR-018)
- [X] T038 [P] [US3] Write `tests/scenes/catalog_screen_test.gd`: groups, order and names; the rows of every shipped
  entry; opening and closing with C and Esc; movement, attack and skill keys and clicks change neither turn nor
  selection; a held move stops; C does nothing without a catalog; after defeat C keeps the catalog closed and the
  defeat line shown, and restart
  works (US3.1 to US3.3)
- [X] T039 [US3] Extend `tests/data/demo_catalog_test.gd`: an item of every category; every name, description and
  personality key has both languages in `translations/strings.csv` (US3.4, SC-005, R14)

### Implementation for User Story 3

- [X] T040 [US3] Parse items in `scripts/core/catalog_parser.gd` (with the item form of D16, and D17 for
  weapons) and fill `data/catalog/items.json` with the demo items of contracts/catalog-format.md
- [X] T041 [P] [US3] Implement `scripts/core/catalog_view.gd` (`CatalogView.rows`)
- [X] T042 [US3] Create `scenes/ui/catalog_screen.tscn` and `scripts/nodes/catalog_screen.gd` (R10); depends on T041
- [X] T043 [US3] Open and close the screen from `scripts/nodes/world_demo.gd` and `scenes/demo/world_demo.tscn`, and
  stop a held move through `scripts/nodes/turn_input.gd`
- [X] T044 [US3] Run the checks listed in `CLAUDE.md`

**Checkpoint**: The catalog can be browsed in the demo

---

## Phase 6: User Story 4 - Mistakes in the data are reported clearly (Priority: P4)

**Goal**: Every mistake between fields, entries and the world is reported, all at once

**Independent Test**: One load with several mistakes lists all of them, and the demo shows the data error

### Tests for User Story 4

- [X] T045 [P] [US4] Write `tests/core/catalog_reference_test.gd`: D14 and D18 to D29, each with the entry, the field
  and the other id; a broken entry causes no follow-up message for entries that refer to it (FR-004, FR-010, FR-013,
  FR-015, FR-017)
- [X] T046 [P] [US4] Write `tests/core/catalog_world_test.gd`: D30 to D34; an unknown personality through the Spec 006
  message; at least five mistakes in different files reported by one load in the order of the contract; no world is
  created (SC-003, US4.1 to US4.3)
- [X] T047 [P] [US4] Extend `tests/scenes/world_demo_skill_test.gd`: a broken catalog shows the data error, no map, no
  skill labels, and C does nothing

### Implementation for User Story 4

- [X] T048 [US4] Add the rules between fields and the references (D14, D18 to D29) to `scripts/core/catalog_parser.gd`;
  split them into `scripts/core/catalog_rules.gd` if the file passes the lint limits, and record it in plan.md
- [X] T049 [US4] Add D30 to D34 to `scripts/core/combat_source.gd`
- [X] T050 [US4] Make the error view of `scripts/nodes/world_demo.gd` hide the new labels and refuse the catalog
- [X] T051 [US4] Run the checks listed in `CLAUDE.md`

**Checkpoint**: All user stories are complete

---

## Phase 7: Demo, Documentation and Handoff

**Purpose**: Keep the design documents true to `develop` (fixed tasks, keep them)

- [X] T052 [P] Write `tests/core/catalog_performance_test.gd`: 500 entries from files, median of 5 loads under 1 second
  (SC-004, R13)
- [X] T053 Check the demo scene `scenes/demo/world_demo.tscn` with the playtest steps of quickstart.md that can be run
  headless, then ask the owner for the playtest (SC-006, SC-007); tune values only in `data/catalog/`
- [X] T054 Update `specs/architecture.md` as listed in plan.md Design Delta, `docs/TOOLS.md` (Pandora evaluated, not
  adopted) and the Spec 007 line of `TODO.md`, with a note to confirm the `.json` files at the first export (R2)
- [X] T055 Dual design documents: update `specs/007-data-layer/format-comparison.md` with what the implementation
  actually changed, and the decision log of `legacy-design.md`
- [X] T056 Record the AI-written texts in `assets/AI_CONTENT.md`
- [X] T057 Update "Current status" in `AGENTS.md`, and `CLAUDE.md` only if commands or conventions changed
- [X] T058 Run the `final-review` call of AGENTS.md "Collaboration" and answer every id until none is open
- [X] T059 Add a `docs/SESSION_LOG.md` section (Done / Status / Next, Writer, Reviewer, Findings) on this branch
- [X] T060 Run the checks listed in `CLAUDE.md`

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: T001 comes before every other change; T003 needs the confirmed `zh_TW` texts
- **Foundational (Phase 2)**: depends on Setup; blocks all stories
- **US1 (Phase 3)**: depends on Phase 2
- **US2 (Phase 4)** and **US3 (Phase 5)**: depend on US1. They share `world_demo.gd`, `world_demo.tscn` and
  `turn_input.gd`, so they are done one after the other; T043 uses the action added in T033
- **US4 (Phase 6)**: depends on US1 to US3, because its rules cover player skills and items
- **Demo, Documentation and Handoff (Phase 7)**: depends on all stories

### Within Each User Story

- Tests MUST be written and FAIL before implementation
- Core rules and data before node scripts, node scripts before scenes and UI
- Story complete (checks pass) before moving to the next priority

### Parallel Opportunities

- Phase 2: T007 and T008, after T006
- US1: T014 and T015, after T013
- US2: T024 to T028
- US3: T036, T037, T038; T041 beside T040
- US4: T045, T046, T047

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1 and Phase 2
2. Complete Phase 3 and confirm the unchanged recording
3. **STOP and VALIDATE**: report to the owner

### Incremental Delivery

Each later story is tested and reported on its own: skills (US2), catalog screen and items (US3), complete validation
(US4). Until US4 is done, the shipped data is guarded by `tests/data/demo_catalog_test.gd` and the field checks.

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Verify tests fail before implementing; T002 is the exception, it records present behavior
- Commit only when the owner asks; git hooks must never be bypassed
- Stop at any checkpoint to validate a story independently
