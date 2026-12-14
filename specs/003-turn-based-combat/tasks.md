---

description: "Task list for Spec 003 turn-based combat"
---

# Tasks: Turn-Based Combat

**Input**: Design documents from `/specs/003-turn-based-combat/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/

**Tests**: REQUIRED (Constitution II, Testability First). Every phase that adds or changes logic
starts with its test tasks. Rules go into `scripts/core/` with GdUnit4 unit tests; scene wiring is
covered by headless scene tests where possible; a playtest or manual check is never the only
verification of a task.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

**Revision 2026-12-14**: after the User Story 2 playtest the owner replaced "melee key + direction" and "click
shoots" with one shared selection (spec "Session 2026-12-14", research.md R13 and R14). Phases 1-4 are kept as the
record of what was built (task ids unchanged, so legacy-design.md "Decision Log" references stay valid); tasks whose
result is replaced are marked "superseded by" below. The rework is Phases 5-7; User Story 3 and the handoff follow
as Phases 8 and 9.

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
- Every Spec 001 and Spec 002 suite passes unchanged (research.md R8).

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Translation keys and input actions the feature needs

- [X] T001 Add the fourteen keys of contracts/input-and-hud.md "New translation keys" to `translations/strings.csv`
  (`en` as listed, `zh_TW` as confirmed by the owner in `translations/drafts/spec-003-combat.md`, names as in
  `translations/glossary.md`, `_source_hash` of the `zh_TW` text, written by a Python script
  with `\u` escapes so no CJK enters any other file), add one row to `assets/AI_CONTENT.md`, then re-import the
  project (`& $env:GODOT_BIN --headless --import`) so the `.translation` files are regenerated
- [X] T002 Add the six input actions of contracts/input-and-hud.md (`attack_melee` F, `fire` E, `target_next` Tab,
  `confirm` Enter and keypad Enter, `cancel` Escape, `toggle_auto_target` T) to `project.godot`
- [X] T003 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Combat data, its validation, the formulas and the state fields every story uses

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

### Tests

- [X] T004 [P] Add enemy glyph cases to `tests/core/map_layout_parser_test.gd`: `parse(rows, true, "EB")` records
  `MapLayout.enemy_glyphs` per start in reading order; a glyph outside the list stays "unknown character"; the
  default argument gives `"E"` for every start (data-model.md `MapLayout.enemy_glyphs`)
- [X] T005 [P] Create `tests/core/combat_fixtures.gd` (builders of `AttackResource`, `CombatantResource`,
  `CombatResource` with valid defaults; not a suite) and the validation tests, one per message of
  contracts/combat-format.md plus "every error collected": messages 1-10 and 22-24 in
  `tests/core/combat_parser_test.gd`, messages 11-21 in `tests/core/combat_parser_attack_test.gd` (split: more than
  20 tests)
- [X] T006 [P] Create `tests/core/combat_test.gd`: `Combat.hit_chance` clamped to the bounds; `Combat.resolve` with
  bounds 100/100 always hits and 0/0 always misses; damage = roll - defense with a minimum of 1; a miss takes exactly
  one roll (generator state compared with a generator that rolled once); the same seed gives the same sequence;
  `Combat.in_range` (Manhattan, 0 is out of range); `Combat.line_clear` (clear row, wall in between, diagonal line,
  endpoints ignored); `kind_of_glyph`, `attack_of`
- [X] T007 [P] Create `tests/core/world_combat_state_test.gd`: `WorldParser` with combat data maps glyphs to kinds
  (`World.map_kinds`), prefixes combat errors with `combat: `, reports an unknown glyph as the map's unknown
  character, and a world without combat has `World.combat == null`; `WorldState.initial` sets
  `player_health`, enemy `kinds` and `health` and `rng_state`; `MapState.add` / `remove` keep the four lists aligned;
  `duplicate_state` / `equals` cover `MapState.kinds`, `MapState.health`, `Pursuer.kind`, `Pursuer.health`,
  `WorldState.player_health`, `WorldState.rng_state` and `WorldState.outcomes`

### Implementation

- [X] T008 [P] Create `scripts/core/attack_resource.gd` (data-model.md `AttackResource.id`, `AttackResource.name_key`,
  `AttackResource.max_range`, `AttackResource.accuracy`, `AttackResource.damage_min`, `AttackResource.damage_max`),
  `scripts/core/combatant_resource.gd` (`CombatantResource.id`, `.name_key`, `.glyph`, `.max_health`, `.defense`,
  `.evasion`, `.attacks`), `scripts/core/combat_resource.gd` (`CombatResource.rng_seed`, `.hit_chance_min`,
  `.hit_chance_max`, `.player`, `.enemy_kinds`) and add `WorldResource.combat` to `scripts/core/world_resource.gd`
- [X] T009 Add `MapLayout.enemy_glyphs` (data-model.md) to `scripts/core/map_layout.gd` and the `enemy_glyphs`
  argument to `MapLayoutParser.parse` in `scripts/core/map_layout_parser.gd` until T004 passes
- [X] T010 Create `scripts/core/combat.gd` (`Combat`), `scripts/core/combat_parse_result.gd` (`CombatParseResult`)
  and `scripts/core/combat_parser.gd` (`CombatParser`, every rule of the data-model.md field tables, in the order of
  contracts/combat-format.md) until T005 and T006 pass
- [X] T011 Add combat to the world: `World.combat` and `World.map_kinds` in `scripts/core/world.gd`, combat parsing
  and glyphs in `scripts/core/world_parser.gd`; `MapState.kinds` and `MapState.health` in
  `scripts/core/map_state.gd`; `Pursuer.kind` and `Pursuer.health` in `scripts/core/pursuer.gd`;
  `scripts/core/attack_outcome.gd` (`AttackOutcome.attacker`, `.target`, `.attack_id`, `.hit`, `.damage`,
  `.defeated`); `WorldState.player_health`, `WorldState.rng_state`, `WorldState.outcomes` and `is_defeated()` in
  `scripts/core/world_state.gd`, until T007 passes with every Spec 002 suite unchanged
- [X] T012 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

**Checkpoint**: Foundation ready - user story implementation can now begin

---

## Phase 3: User Story 1 - Fight in melee (Priority: P1) 🎯 MVP

**Goal**: Melee attack with its own key, enemies attacking back, health, removal, defeat and restart, the HUD.

**Independent Test**: In the demo, F + direction on an enemy until it is gone; be hit; be defeated and restart.
Automatically: the tests below.

### Tests for User Story 1

> **NOTE: Write these tests FIRST, ensure they FAIL before implementation**

- [X] T013 [P] [US1] Create `tests/core/world_combat_test.gd`: `WorldEngine.attack(&"melee", cell)` on a neighbor
  enemy (forced hit: health down by the damage, one `AttackOutcome`, turn + 1, one signal; forced miss: outcome with
  `hit` false); refused without a turn or signal when the cell holds no enemy, is a wall, is off the map, is two
  cells away, the attack id is unknown, the world has no combat or the player is defeated; moving into an enemy is
  still refused; an enemy at zero health is removed with its home, kind and health (US1 scenarios 1-5)
- [X] T014 [P] [US1] Create `tests/core/world_enemy_attack_test.gd`: an enemy next to the player attacks instead of
  stepping, others chase; enemies on other maps never attack; the defeating attack skips the remaining enemies, the
  walk home and the arrivals, still counts the turn and emits once; while defeated `try_move`, `wait`, `attack`
  return false; `reset` restores health, defeated enemies and `rng_state`; a pursuer keeps its health across the
  crossing and attacks from the turn after its arrival; the same actions after `reset` give equal outcomes and state
  (US1 scenarios 6-8, edge cases)
- [X] T015 [P] [US1] Create `tests/core/targeting_test.gd`: `Targeting.handle` in mode `NONE` (moves, wait, restart,
  `attack_melee` enters `MELEE_DIRECTION`), in `MELEE_DIRECTION` (a direction gives `attack(&"melee", player +
  direction)` and returns to `NONE`, cancel returns to `NONE` with command `none`, other actions ignored), `restart`
  from any mode (data-model.md `Targeting.mode`)
- [X] T016 [P] [US1] Create `tests/scenes/world_demo_combat_test.gd`: with a small combat world, the HUD shows
  `HP: 20/20`, `Melee [F]` and `Auto-target [T]: off` (key names from the `InputMap`); F then right attacks the
  enemy (turn + 1, combat line of a hit or a miss); F then Esc changes nothing; the melee direction label shows while waiting for the direction; the defeat line and only restart working; the
  `zh_TW` health text built from code points; a world with invalid combat data shows `ErrorLabel` and logs
  `World data: combat: ...`

### Implementation for User Story 1

- [X] T017 [US1] Add `attack`, `targets`, the enemy attack, the removal of defeated enemies, the defeat stop and the
  refusals to `scripts/core/world_engine.gd` as data-model.md "WorldEngine (changed)", loading and storing
  `WorldState.rng_state` around the turn's rolls and clearing `WorldState.outcomes` at the start of each turn, until
  T013 and T014 pass
- [X] T018 [P] [US1] Create `scripts/core/targeting.gd` with the `NONE` and `MELEE_DIRECTION` transitions of
  data-model.md "Targeting" (`Targeting.mode`; `Targeting.auto_targeting` and `Targeting.marked` declared for US2)
  until T015 passes
- [X] T019 [US1] Route every action through `Targeting` in `scripts/nodes/world_demo.gd`; add the six actions to
  `scripts/nodes/turn_input.gd` (moves keep the held repeat, the new actions do not); add HealthLabel, CombatLabel,
  AttackKeyLabel, AutoTargetLabel, TargetLabel and CombatKeysLabel to `scenes/demo/world_demo.tscn` (key names
  through `key_of` of contracts/input-and-hud.md, FR-008a); draw enemies by kind color in
  `scripts/nodes/map_view.gd` (`show_state` with default arguments, Spec 001 scene tests unchanged), until T016 passes
- [X] T020 [US1] Create `data/combat/demo_combat.tres` with the research.md R11 values (`CombatResource.rng_seed`
  20261213), reference it from `data/world/demo_world.tres` (`WorldResource.combat`), mark brutes with `B` and reduce
  the enemies of `data/maps/world/*.tres` to two or three per map, none within 6 cells of the player start; extend
  `tests/data/demo_world_test.gd` first (combat data parses, two kinds, glyphs used, the distance rule) and see it fail
- [X] T021 [US1] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes

**Checkpoint**: User Story 1 works on its own (stop and report for a playtest)

**Superseded on 2026-12-14**: the `confirm` action of T002; the `MELEE_DIRECTION` mode of T015 and T018; the melee
direction path, `TargetLabel` and `ui.hud.melee_direction` of T016 and T019; the "out of range is refused" case of
T013. Reworked in Phases 5 and 6.

---

## Phase 4: User Story 2 - Attack from a distance, first version (record, superseded)

**Goal**: Ranged attacks within range and line of fire, by mouse (default) or auto-targeting.

**Independent Test**: In the demo, click an enemy a few cells away; T, E, Tab, Enter, Esc; enemies behind walls or
out of range refused. Automatically: the tests below.

### Tests for User Story 2

- [X] T022 [P] [US2] Create `tests/core/world_ranged_test.gd`: `attack(&"ranged", cell)` within range with a clear
  line (enemies on the line do not block); refused out of range, behind a wall, on an empty cell; `targets(&"ranged")`
  lists only valid cells, nearest first then row then column, and is empty without combat or while defeated (US2
  scenarios 1-3)
- [X] T023 [P] [US2] Create `tests/core/targeting_auto_test.gd`: `toggle_auto_target` flips
  `Targeting.auto_targeting` from any mode; with auto-targeting on, `fire` marks the first target
  (`Targeting.marked`), `target_next` moves along the list and wraps, `confirm` or `fire` gives
  `attack(&"ranged", marked)`, `cancel` leaves without a command, `fire` with no target does nothing, a mark no
  longer in the list returns to `NONE`, other actions are ignored while marked; `click` gives an attack only when
  auto-targeting is off and the cell is a target; `clear()`; `restart` while marked returns to `NONE` with
  `Targeting.marked` cleared and `Targeting.auto_targeting` unchanged (US2 scenarios 4-7, edge case "restart does
  not change the switch")
- [X] T024 [P] [US2] Create `tests/scenes/world_demo_targeting_test.gd`: `handle_click` on a target shoots (turn +
  1), on an empty cell or a wall does nothing; T changes the auto-target label to on (and back to off) and turns
  clicks off; E, Tab, Enter shoots the marked enemy; Esc leaves it; R keeps the auto-target label on; the mark is
  cleared when the player changes map; `MapView.cell_at` maps
  positions to cells and gives (-1, -1) outside

### Implementation for User Story 2

- [X] T025 [US2] Complete the ranged path in `scripts/core/world_engine.gd` (`targets` ordering, line of fire for
  `AttackResource.max_range` above 1) until T022 passes
- [X] T026 [US2] Add the auto-targeting transitions and `click` to `scripts/core/targeting.gd` (`Targeting.mode`
  `AUTO_MARKED`, `Targeting.auto_targeting`, `Targeting.marked`) until T023 passes
- [X] T027 [US2] Add the mouse path (`handle_click`, left click through `MapView.cell_at`), the auto-target label and
  the marker to `scripts/nodes/world_demo.gd` and `scripts/nodes/map_view.gd`, until T024 passes
- [X] T028 [US2] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes

**Checkpoint (2026-12-14)**: built and checked (266 tests), then replaced after the owner's playtest: T022's
"refused out of range / behind a wall" cases, T023 and T026 (modes, `click` shoots), T024 and T027 (click shoots,
`confirm`, mark) are reworked in Phases 5-7.

---

## Phase 5: Revision Foundation - enemy ids and the unreachable attack (2026-12-14)

**Purpose**: The engine pieces the shared selection needs: a stable id per enemy, the three queries, and an attack
on an unreachable enemy that uses the turn (research.md R13, R14)

**⚠️ CRITICAL**: Phases 6 and 7 depend on this phase

### Tests

- [X] T029 [P] Create `tests/core/world_enemy_id_test.gd`: `WorldState.initial` gives ids 0, 1, 2, ... over the maps in
  world order and the starts in reading order, also without combat (data-model.md `MapState.ids`); an enemy keeps its
  id when it chases and when it walks home; a defeated enemy's id leaves with it; a pursuer carries its id
  (data-model.md `Pursuer.id`) and arrives with it; ids stay unique; `reset` rebuilds equal ids; `duplicate_state` /
  `equals` see a changed id; `MapState.add` / `remove` keep the five lists aligned; `WorldEngine.enemy_at`,
  `enemy_cell` (`NO_CELL` for an id on another map or defeated), `enemy_ids()` (nearest, then row, then column) and
  `enemy_ids(&"melee")` / `enemy_ids(&"ranged")` (reachable only; empty for an unknown attack, without combat and while
  defeated)
- [X] T030 [P] Change the unreachable cases of `tests/core/world_combat_test.gd` and `tests/core/world_ranged_test.gd`
  to research.md R14: melee on an enemy two cells away, ranged on an enemy out of range and ranged behind a wall now
  return true with turn + 1, one signal, one outcome with `AttackOutcome.reach` `TOO_FAR` / `BLOCKED` (data-model.md
  `AttackOutcome.reach`), `hit` false, damage 0, the enemy's health unchanged and, with no enemy next to the player,
  `WorldState.rng_state` unchanged (no roll); the refusals (empty cell, wall, off the map, unknown attack, no combat,
  defeated) stay; every rolled outcome has `reach` `REACHED`

### Implementation

- [X] T031 Add data-model.md `MapState.ids` (`add(..., id = -1)`, `remove`, `duplicate_state`, `equals`) to
  `scripts/core/map_state.gd`, data-model.md `Pursuer.id` to `scripts/core/pursuer.gd`, the id assignment of
  data-model.md `WorldState.initial` to `scripts/core/world_state.gd` and data-model.md `AttackOutcome.reach` (enum
  `Reach`, default `REACHED`) to `scripts/core/attack_outcome.gd`, until the state part of T029 passes with every Spec 002 suite unchanged
- [X] T032 Change `WorldEngine.attack` in `scripts/core/world_engine.gd` to research.md R14 (refuse only without
  combat, while defeated, for an unknown attack or without an enemy on the cell; `TOO_FAR` before `BLOCKED`; no roll),
  add `enemy_ids`, `enemy_at`, `enemy_cell` and carry the id through `_start_pursuit` and `_arrive`, until T029 and
  T030 pass
- [X] T033 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

---

## Phase 6: User Story 1 - Fight in melee, on the shared selection (Priority: P1, rework 2026-12-14)

**Goal**: Select an enemy (click, Tab, or F with auto-targeting on), F attacks it; the selection follows the enemy;
an unreachable melee attack uses the turn with "too far".

**Independent Test**: In the demo, click an enemy next to you and press F until it is gone; F on a selected enemy
farther away uses the turn with the "too far" line; Esc clears; the outline follows a moving enemy. Automatically:
the tests below.

### Tests for User Story 1 (rework)

> **NOTE: Write these tests FIRST, ensure they FAIL before implementation**

- [X] T034 [P] [US1] Rewrite `tests/core/targeting_test.gd` for the `handle` table of data-model.md "Targeting"
  (`Targeting.selected`, `Targeting.auto_targeting`): moves and wait pass through and keep the selection; restart
  clears it and keeps the switch; `toggle_auto_target` flips the switch and keeps the selection; cancel clears; F / E
  with a selection give `attack` with `&"melee"` / `&"ranged"` and the selected id; with nothing selected and the switch
  on they select `ranked(attack_id)[0]` (the callable called with that attack id) or nothing when it is empty; with
  the switch off they do nothing; other actions give `none`
- [X] T035 [P] [US1] Create `tests/core/targeting_select_test.gd` (replaces `tests/core/targeting_auto_test.gd`, whose
  modes no longer exist): `target_next` selects the first of `ranked(&"")` with nothing selected or a vanished
  selection, then the next, wrapping, and clears on an empty list; `click(id)` selects, changes to another id, does
  nothing for the selected id, clears for -1, the same with the switch on; `keep_only` keeps or clears; `clear()`
- [X] T036 [P] [US1] Rework the melee path of `tests/scenes/world_demo_combat_test.gd`: `handle_click` on the enemy
  next to the player, then F, attacks (turn + 1, combat line, the enemy still selected); F with nothing selected and
  the switch off does nothing; F on a selected enemy two cells away uses the turn with "Raider is too far away.";
  Esc clears the selection; the defeat test selects before attacking; no `TargetLabel`; the combat key help shows the
  new `ui.demo.combat_keys` text; the `zh_TW` too-far line built from code points
- [X] T037 [P] [US1] Rewrite `tests/scenes/world_demo_targeting_test.gd` for the selection: a click on an enemy selects
  it and `MapView.marked` is its cell; a click on another enemy changes it; on the selected enemy changes nothing; on
  an empty cell, a wall or outside the map clears it; `handle_click` always returns false and never uses a turn; after
  a wait the outline is on the moved enemy's new cell; the selection is cleared when the enemy is defeated, when the
  player changes map (also when the selected enemy stands on the crossed edge and arrives on the new map in the same
  turn) and on restart (switch kept); Tab selects the nearest enemy, then the next; T changes the
  auto-target label and keeps the selection; `MapView.cell_at` as before

### Implementation for User Story 1 (rework)

- [X] T038 [US1] Rewrite `scripts/core/targeting.gd` to data-model.md "Targeting" (`Targeting.selected`,
  `Targeting.auto_targeting`, `handle(action, ranked)`, `click`, `keep_only`, `clear`; no `Mode`), delete
  `tests/core/targeting_auto_test.gd`, until T034 and T035 pass
- [X] T039 [US1] Translations and input: in `translations/strings.csv` add `combat.log.too_far` and `combat.log.blocked`,
  change the `zh_TW` / `en` text and `_source_hash` of `ui.demo.combat_keys` and remove `ui.hud.melee_direction`,
  with the `zh_TW` text confirmed in `translations/drafts/spec-003-combat.md` (Python script with `\u` escapes, as
  T001); update the row of `assets/AI_CONTENT.md`; remove `confirm` from `project.godot` and from
  `TurnInput.ACTIONS` in `scripts/nodes/turn_input.gd`; re-import (`& $env:GODOT_BIN --headless --import`)
- [X] T040 [US1] Wire the selection in `scripts/nodes/world_demo.gd` as contracts/input-and-hud.md: actions through
  `Targeting.handle(action, world_engine.enemy_ids)`, an attack command to `attack(attack_id, enemy_cell(enemy))`,
  clicks through `MapView.cell_at`, `enemy_at` and `Targeting.click` (applied in `_process` only without a key action
  in the frame), after each `state_changed` `Targeting.clear()` when the current map changed and otherwise
  `keep_only(enemy_ids())` (data-model.md "Targeting"), the outline on `enemy_cell(selected)`, the
  combat line for `AttackOutcome.reach` (`too_far`, `blocked`); remove the mode handling, `TargetLabel` (also from
  `scenes/demo/world_demo.tscn`), `ui.hud.melee_direction` and `TurnInput.stop_repeat` in
  `scripts/nodes/turn_input.gd` with its call (no mode consumes a move key any more), until T036 and T037 pass
- [X] T041 [US1] Record in `legacy-design.md` "Decision Log" the rewritten and removed suites and cases (T030, T034,
  T035, T036, T037, and `tests/core/targeting_auto_test.gd` deleted in T038 and replaced by
  `tests/core/targeting_select_test.gd`: the rule or input they checked was changed by the owner on 2026-12-14; none
  exists on `develop`)
- [X] T042 [US1] Run the checks listed in `CLAUDE.md` and the headless smoke run; on failure read the logs, explain the
  root cause and fix until every check passes

**Checkpoint**: Melee on the shared selection works (stop and report for a playtest)

---

## Phase 7: User Story 2 - Attack from a distance, on the shared selection (Priority: P2, rework 2026-12-14)

**Goal**: E attacks the selected enemy; out of range or behind a wall uses the turn with "too far" / "blocked";
with the switch on, E selects the nearest enemy the ranged attack can reach.

**Independent Test**: In the demo, click an enemy a few cells away and press E; select one behind a wall and one out
of range and press E; turn T on and press E twice. Automatically: the tests below.

### Tests for User Story 2 (rework)

- [X] T043 [P] [US2] Create `tests/scenes/world_demo_ranged_test.gd`: a selected enemy in range with a clear line, E
  shoots (turn + 1, combat line, still selected); behind a wall, E uses the turn with "A wall blocks the attack on
  Raider."; out of range, "Raider is too far away."; with the switch on and nothing selected, E selects the nearest
  reachable enemy (not the closer one behind a wall) without a turn and a second E shoots; with the switch off and
  nothing selected, E does nothing; the `zh_TW` blocked line built from code points

### Implementation for User Story 2 (rework)

- [X] T044 [US2] Fix whatever T043 reveals in `scripts/nodes/world_demo.gd` (no change expected beyond T040), until
  T043 passes
- [X] T045 [US2] Run the checks listed in `CLAUDE.md` and the headless smoke run; on failure read the logs, explain the
  root cause and fix until every check passes

**Checkpoint**: User Stories 1 and 2 work on the shared selection (stop and report for a playtest)

---

## Phase 8: User Story 3 - Tune combat from data and rebalance the demo (Priority: P3)

**Goal**: Combat values from data without code changes, determinism over a long replay, the rebalanced demo.

**Independent Test**: Change the player's health in `data/combat/demo_combat.tres` and see it on the HUD; replay
test; owner playtest of the balance.

### Tests for User Story 3

- [X] T046 [P] [US3] Create `tests/core/world_combat_replay_test.gd`: a seeded 200-action replay with at least 20
  attacks (melee and ranged, some of them too far or blocked, asserted) on a combat world built in the test, the
  actions going through `Targeting` (Tab, clicks by enemy id, F, E, moves, waits) and the engine as `WorldDemo` does,
  run twice: equal actions, outcomes and final state (SC-004); after every turn the data-model.md invariants (health
  between 1 and the kind's maximum, no defeated enemy on a map, the five `MapState` lists aligned, ids unique,
  `enemy_count()` down only by defeats, no outcome on a refused action) and the selection none or an enemy of the
  current map (SC-005)
- [X] T047 [P] [US3] Add to `tests/scenes/world_demo_combat_test.gd` (or a new suite if it would pass 20 tests): a
  combat world whose player health is changed in the resource before the scene starts shows the new value on the HUD
  (US3 scenario 1); and create `tests/core/world_combat_data_test.gd`: each documented value changed in the
  resources reaches the rules with no code change (SC-002): `CombatantResource.max_health` of an enemy kind (its
  starting health), `CombatantResource.defense` and `CombatantResource.evasion` (damage and hit chance of a forced
  roll), `AttackResource.accuracy`, `AttackResource.damage_min` / `damage_max` (equal bounds give that damage),
  `AttackResource.max_range` (an enemy one cell further becomes reachable), `CombatResource.hit_chance_min` /
  `hit_chance_max` (the clamp moves) and `CombatResource.rng_seed` (a different seed gives a different roll sequence)

### Implementation for User Story 3

- [X] T048 [US3] Fix whatever T046 and T047 reveal (no change expected beyond Phases 5-7); tune
  `data/combat/demo_combat.tres` and the demo maps after the owner's playtest (SC-003) by data only; record any change
  of rules or values against research.md R11 in legacy-design.md "Decision Log"
- [X] T049 [US3] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes

**Checkpoint**: All user stories are independently functional (stop and report for a playtest)

---

## Phase 9: Demo, Documentation and Handoff

**Purpose**: Keep the design documents true to `develop` (fixed tasks, keep them)

- [X] T050 Walk through quickstart.md (automated checks and the headless smoke run; the playtest steps are for the
  owner) and fix any step that does not match
- [X] T051 Update `specs/architecture.md` as listed in plan.md Design Delta (layers diagram, "Combat (Spec 003)",
  "World engine (Spec 002)" enemy attack, removal and enemy ids, map and world data formats, scenes and the input path
  with the shared selection)
- [X] T052 Dual design documents: fill the "Actually changed" column, Effort and Verdict of `format-comparison.md`,
  the Decision Log and status of `legacy-design.md`; set spec.md Status to Implemented
- [X] T053 Check that the T001 and T039 rows are recorded in `assets/AI_CONTENT.md` (no other AI-generated content)
- [X] T054 Update `CLAUDE.md` (current status line for Spec 003) and `TODO.md` (Spec 003 done; the enemy density note
  resolved or moved)
- [X] T055 Add a `docs/SESSION_LOG.md` note (Done / Status / Next) on this branch
- [X] T056 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies; the re-import regenerates the `.translation` files the scene tests load
- **Foundational (Phase 2)**: Depends on Setup - BLOCKS all user stories
- **US1 (Phase 3)** and **first US2 (Phase 4)**: done; kept as the record
- **Revision Foundation (Phase 5)**: Depends on Phases 2-4 - BLOCKS Phases 6 and 7
- **US1 rework (Phase 6)**: Depends on Phase 5
- **US2 rework (Phase 7)**: Depends on Phase 6 (the selection in `Targeting` and `WorldDemo` is shared)
- **US3 (Phase 8)**: Depends on Phases 6 and 7 (the replay drives melee and ranged through the selection)
- **Demo, Documentation and Handoff (Phase 9)**: Depends on all user stories

### Within Each Phase

- T029 → T031, T032; T030 → T032
- T034, T035 → T038; T036, T037 → T040 (needs T038, T039)
- T043 → T044
- T046, T047 → T048

### Parallel Opportunities

- Phase 5: T029 and T030 together (different files)
- Phase 6: T034-T037 together; T039 alongside T038
- Phase 8: T046 and T047 together

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Phases 1-3 (done): combat data, formulas, melee by direction
2. Phase 5: enemy ids and the unreachable attack
3. Phase 6: melee on the shared selection
4. **STOP and VALIDATE**: select, F, too far, outline following, defeat and restart; report to the owner

### Incremental Delivery

1. Revision foundation → engine ready for the selection
2. US1 rework → melee on the selection → report
3. US2 rework → ranged on the selection → report
4. US3 → replay, data tuning, rebalance → report
5. Phase 9 → documents and handoff

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story should be independently completable and testable
- Verify tests fail before implementing
- Commit only when the owner asks; git hooks must never be bypassed
- Stop at any checkpoint to validate story independently
- Avoid: vague tasks, same file conflicts, cross-story dependencies that break independence
