# Implementation Plan: Inventory and Equipment

**Spec**: 008-inventory-equipment, with the approved compatibility amendment to FR-003 (C11)
**Status**: Proposal revised after review 159. Nothing described here has been implemented or run.

## Summary

Add a pack, ground stacks and two gear slots to catalog worlds. All rules live in a native, typed Godot 4.7.2 core. One pure function, `InventoryRules.plan`, decides every inventory action and returns either a complete next state or a refusal. The world engine commits an accepted plan before enemies act. A keyed UI shows the state and submits requests but holds no rules.

Worlds without a catalog keep their existing behavior (C11).

## Design Delta

This section stands alone. It lists what this revision fixes and takes precedence over any earlier Spec 008 plan text.

| Item | Decision | Verified by |
| --- | --- | --- |
| KI-008 / C11 | A world is legacy exactly when `resource == null or resource.catalog_dir.is_empty()`, the condition at `scripts/core/combat_source.gd:13`. A nonempty invalid path is a catalog world and fails through `WorldParser`. Item references without definitions are rejected. No code infers the mode from the presence of a key. This replaces every conflicting section, including the earlier R6. | AC-08, AC-20 |
| D01 | Catalog cooldowns are stored by `Skill.id`, never by slot. Using a skill stores its duration + 1, and the end-of-turn tick brings it to the duration. | AC-13 |
| D02 | At `world_engine.gd:304-312`, gear is committed before enemies act. A fatal hit skips the remaining actors and arrival, but the turn still closes exactly once. | AC-10, AC-15 |
| D03 | Any invalid limit, loadout, pickup or weapon skill cost yields a null world and an error with entry and reason. Exact boundaries are accepted. | AC-06, AC-07, AC-08 |
| D04 | Worlds share read-only definitions and no mutable state. Actions in world A never alter world B. | AC-18 |

Unchanged: AC identifiers 01 to 21, test-first phases 0 to 5, the native typed core, atomic planning, the keyed UI, decisions R1 to R9 apart from the R6 override, stories P1 to P3, and turn and playtest coverage.

## Technical Context

- **Engine**: Godot 4.7.2, statically typed GDScript, no new addon.
- **Core boundary**: `.specify/memory/constitution.md:28` requires classes under `scripts/core/`, independent of nodes and scenes.
- **Testing**: `specs/architecture.md:10` requires core classes to be unit-tested headless with GdUnit4.
- **Tools**: `tools/red_gate.py` before core changes, then `py -3.15 tools/run_gdunit.py`, then `py -3.15 tools/check.py`. No new runner is added.
- **Out of scope**: crafting, item use, respawn and disk saves.

## Constitution Check

| Rule | Design response |
| --- | --- |
| Core independent of nodes and scenes | New state, request, plan and rule classes extend `RefCounted` and reference no node or scene. |
| Headless GdUnit4 tests | Rules, validation, cooldowns, turns, travel and isolation are tested without a scene. Only panel behavior needs scene tests. |
| Every step is a decision | Each successful transfer or gear change costs one turn. Browsing and refusals cost none. |

## Architecture

| Component | Responsibility |
| --- | --- |
| `WorldParser` | Select the world mode, resolve definitions, validate entries, split starting stacks, and return a world or an error. |
| `InventoryRules` | Pure planning for pick up, drop, equip and remove. |
| `InventoryState` | Pack, gear and ground stacks belonging to one world. |
| `WorldEngine` | Commit accepted plans, run the turn, own cooldowns, travel and restart. |
| Inventory panel | Display keyed rows, preview changes and submit requests. |

Flow: the panel submits a request, the engine calls `InventoryRules.plan`, a refusal returns its reason without changing anything, and an accepted plan replaces the inventory state before the enemy phase. The engine always plans again on submission and never trusts a plan held by the UI.

## Delivery Phases

Every phase follows the same order: write its tests, run `tools/red_gate.py` to confirm they fail for the intended reason, change the core, run the GdUnit suite, then run the repository check.

| Phase | Work | Exit criteria |
| --- | --- | --- |
| 0. Baseline | Characterize legacy worlds, the existing turn sequence and the seeded fatal wait. Record current attack and sight ranges. | Characterization tests pass on unchanged code. The pre-playtest range record is complete. |
| 1. Data and validation | World mode, item resolution, carry limit, loadout, pickup and skill cost validation, stack splitting. | AC-06, AC-07, AC-08, AC-20 core cases |
| 2. Transfers | Stack state, pick up, drop, weight and refusals. | AC-02, AC-03, AC-04, AC-05 |
| 3. Gear and skills | Equip, swap, remove, bonuses, skill list and cooldowns by `Skill.id`. | AC-09, AC-11, AC-12, AC-13, AC-10 bonus cases |
| 4. World integration | Turn cost, gear before enemies, fatal turns, travel, restart and isolation. | AC-14 to AC-18, AC-10 enemy cases |
| 5. UI and ranges | Keyed panel, previews, input blocking, legacy input, reach behavior and owner playtest. | AC-01, AC-19, AC-20 UI cases, AC-21 |

Phase 0 characterizes existing behavior, so its tests are expected to pass at once. The red gate applies to tests for new behavior from phase 1 onward.

## Acceptance Criteria

| ID | Criterion | Source |
| --- | --- | --- |
| AC-01 | The panel shows localized names, quantities, unit weights, slots, current and maximum load and gear effects. Opening, inspecting and closing spend zero turns, and world input is blocked while open. | FR-001, SC-003 |
| AC-02 | With a stack one short of full and room for two units, picking up two fills it and appends a stack of one. | FR-002, P1 |
| AC-03 | Pickups that end one unit below or exactly at capacity succeed. One unit above is refused and stays on the ground. Total units are conserved in all cases. | FR-003, SC-001 |
| AC-04 | Pack and ground list stacks oldest first. Transfers draw across matching stacks in that order, remove empty stacks, and fill matching destination stacks before appending. | FR-002 |
| AC-05 | Zero or negative quantities, missing items, insufficient stock and drops of permanent items are refused with a reason and no state change. | FR-002, FR-006 |
| AC-06 | A new demo starts with an empty pack and gear. Missing, zero, negative, fractional or nonnumeric carry limits and overweight loadouts fail to load. A loadout exactly at the limit loads. | FR-003 |
| AC-07 | With a maximum stack of 50, starting entries A103 then B1 on one cell produce A50, A50, A3, B1. | FR-003 |
| AC-08 | Unknown items, bad counts, blocked or outside cells, and a weapon skill costing 13 against maximum stamina 12 each return a null world and the entry and reason. Cost 12 loads. | FR-003 |
| AC-09 | At full load, swapping a carried weapon for the equipped one returns the old weapon to the pack in one turn with the load unchanged. One weapon and one body armor may be worn. | FR-004, P2 |
| AC-10 | The preview equals the committed result. Only current armor bonuses apply to base defense and evasion, enemies use the new values in the same turn, and removing the jacket restores base values. | FR-004, P2 |
| AC-11 | Incompatible slots, removal from an empty slot and swaps between identical copies are refused free of charge. | FR-004, FR-006 |
| AC-12 | Learned skills appear first, then distinct weapon skills in listed order. Nine distinct nonbasic skills are accepted, ten reject the entire swap, and an overlapping learned skill survives weapon removal. | FR-005 |
| AC-13 | All D01 cooldown sequences below hold, including with reordered slots. | FR-005 |
| AC-14 | Each successful transfer or gear change advances exactly one turn. Every refusal leaves possessions, combat state, RNG and turn unchanged. | FR-006, SC-003 |
| AC-15 | All D02 fatal-turn results below hold. | FR-004, FR-006 |
| AC-16 | Pack, gear, load and cooldowns cross exits while drops stay on their original map cells. Across two round trips and ten gear swaps, counts, bonuses and skill sources match the loadout at every step. | FR-007, SC-002, P3 |
| AC-17 | Defeat locks actions until restart, which restores starting possessions, ground items and cooldowns. | FR-007 |
| AC-18 | All D04 isolation assertions below hold. | FR-007 |
| AC-19 | A visible target at maximum reach can be attacked. One cell beyond reach spends one turn with no damage, skill cost or new cooldown. Targets behind cover follow existing obstruction rules, and hidden targets cannot be selected. | FR-008, SC-004 |
| AC-20 | Legacy worlds behave as before, open no panel and need no carry limit. Broken catalog paths and undefined item references fail to load. | C11, KI-008 |
| AC-21 | Every demo attack range and sight range is recorded before and after owner playtesting, with a reason to keep or change it. | SC-004 |

## Detailed Verification

### D01 Cooldowns

Start with X at 4 and Y at 7, where X is granted by the weapon being changed.

| Sequence | Expected X/Y |
| --- | --- |
| Remove the weapon granting X | 3/6 |
| Then equip it immediately | 2/5, and using X is refused without spending a turn |
| Alternatively: remove, wait twice, equip | 3/6, then 2/5, 1/4, and finally 0/3 with X off cooldown |

Repeat both sequences with skills in a different slot order. The values must follow the skill identifiers.

### D02 Turn closure

Use gear with no defense or evasion change so that a seeded gear turn and a seeded wait consume the same enemy rolls.

| Case | Expected result |
| --- | --- |
| Fatal gear change | Gear is committed, the first enemy kills the player, later actors and arrival do not run |
| Fatal wait, same seed | Same closure, turn number, timers and both saved RNG states as the fatal gear change |
| Surviving control | Remaining actors and arrival run, followed by the same single closure |

In every case a timer at 4 becomes 3, both RNG states are saved, the turn number increases by one and the turn signal is emitted once.

### D03 Loading

Test each invalid value as the only fault in an otherwise valid world. Assert the null world, the entry and the reason. Pair each boundary failure with its accepted neighbor: load at the limit, cost 12, and the A103 plus B1 split.

### D04 Isolation

Build worlds A and B from the same definitions and snapshot B. In A, pick up, equip, use a skill that pays stamina and cooldown, travel, drop and restart. After each step, assert that B's pack, gear, ground stacks on all maps, timers, position, turn and RNG are unchanged, and that the shared definitions are unchanged. After restart, assert that A equals its own starting snapshot.

### C11 Compatibility

Cover inline Spec 003 combat and the single-map demo without catalog settings. In each, inventory input opens no panel and changes no turn, combat state or position, and the next ordinary action works. A stray carry limit does not turn a legacy world into a catalog world.

## Risks

| Risk | Mitigation |
| --- | --- |
| Turn changes alter existing seeded results | Phase 0 characterization tests run before and after integration. |
| Shared resources are mutated | Core state stores identifiers and copies, and AC-18 compares definitions after every step. |
| UI preview differs from the result | Preview and commit use the same planning function. |
| Range tuning becomes subjective | AC-21 requires before and after values and a reason for each. |

## Remaining Assumptions

1. The packet did not include review 159, KI-008, the previous plan or the earlier wording of AC-01 to AC-21 and R1 to R9. Their identifiers are preserved, but their wording here is reconstructed from the spec, amendment and task instructions. Compare it with the earlier text before approval.
2. The cited source lines come from the task instructions and were not inspected.
3. P1 to P3 refer to the three prioritized user stories.
4. Arrival means the existing engine step that runs after actors finish. The two RNG states are those the engine already saves.
5. Catalog weights are nonnegative integers in the same unit as the carry limit.
6. The skill cost check covers every weapon in the loaded catalog, because FR-003 states no narrower scope.
7. Cooldown and resource refusals are checked before reach, so an unavailable skill aimed beyond reach is refused without spending a turn.
8. New class and test names are proposals and should follow existing repository names where equivalents exist.
