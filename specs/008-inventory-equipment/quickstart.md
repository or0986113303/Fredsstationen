# Quickstart: Verifying Inventory and Equipment

This is a verification guide for the future implementation. None of these checks has been run as part of this proposal.

## Prerequisites

- Godot 4.7.2
- Python 3.15 available through `py -3.15`
- The repository's existing GdUnit4 setup
- A demo catalog world with one weapon pickup granting a distinct skill and one body armor pickup

## Development Loop

1. Write tests for the current phase in the existing GdUnit4 test directory.
2. Use `tools/red_gate.py` before changing core code. Confirm that failures come from the missing behavior, not from a broken test. Follow the script's own help for its arguments.
3. Implement the smallest change that satisfies the tests.
4. Run the suite and then the repository check:

```powershell
py -3.15 tools/run_gdunit.py
py -3.15 tools/check.py
```

Do not add a new runner. Phase 0 tests characterize existing behavior and should pass before feature code changes.

## Core Scenarios

### P1 Pack supplies

1. Start with a stack one short of full and capacity for two more units.
2. Pick up two. Expect one full stack, one new stack of one and one spent turn.
3. Attempt another pickup above capacity. Expect a reason, no turn and the item still on the ground.
4. Repeat with results one unit below, exactly at and one unit above the limit.

### P2 Change gear

1. At full load, equip a carried weapon over another weapon.
2. Expect the old weapon in the pack, unchanged load and one spent turn.
3. Equip and remove the jacket. Expect the preview to match, enemies to use the new values immediately and base defense to return after removal.
4. Try an identical copy, a wrong slot and an empty removal. Each must be refused free.
5. Test swaps that produce nine and ten distinct nonbasic skills. Nine succeeds and ten changes nothing.

### P3 Fight and travel

1. Equip the weapon that grants a new skill and cross an exit. The skill must remain available.
2. Drop an item, leave and return. It must still be on its original cell.
3. Remove the only source of the skill. The skill must disappear.
4. Complete two round trips and ten gear swaps, checking counts, bonuses and skill sources after every step.

## Review Findings

### D01 Cooldowns

Set X to 4 and Y to 7.

- Remove the weapon granting X: expect 3/6.
- Equip it immediately: expect 2/5. Try X and expect a free refusal.
- Reset to 4/7, remove, wait twice and equip: expect 0/3.
- Repeat with reordered skill slots and expect the same values for each `Skill.id`.
- Use a ready skill with duration 4: expect 4 after that turn closes.

### D02 Fatal turn

1. Seed a world where the first enemy kills the player, with another actor and an arrival pending. Set one timer to 4.
2. Change to gear with no defense or evasion difference.
3. Expect the gear change to remain, the later actor and arrival to be skipped, and the timer to be 3.
4. Expect both RNG states to be saved, the turn to increase by one and one turn signal.
5. Repeat from the same seed with a wait and compare the closure results.
6. Run a surviving control and confirm that the later actor and arrival both run before one closure.

### D03 Loading

| Case | Expected result |
| --- | --- |
| Limit missing, 0, -1 or 12.5 | Null world with entry and reason |
| Loadout one unit over the limit | Null world with entry and reason |
| Loadout equal to the limit | World loads |
| Unknown item | Null world with entry and reason |
| Count 0, -1 or 1.5 | Null world with entry and reason |
| Blocked or outside cell | Null world with entry and reason |
| Weapon skill cost 13, maximum stamina 12 | Null world with entry and reason |
| Weapon skill cost 12, maximum stamina 12 | World loads |
| A103 then B1, maximum stack 50 | A50, A50, A3, B1 |

### D04 Shared definitions

1. Create A and B from the same definitions. Snapshot B and the definitions.
2. In A, pick up, equip, pay for a skill, travel, drop and restart.
3. After every step, compare B's pack, gear, all ground stacks, timers, position, turn and RNG with the snapshot. Also compare the definitions.
4. After restart, confirm that A matches its own starting state.

## C11 Compatibility

| World | Expected result |
| --- | --- |
| Valid inline Spec 003 combat, no catalog or limit | Loads. Inventory input changes nothing and the next ordinary action works. |
| Single-map demo without catalog settings | No panel opens, no turn passes and movement works. |
| Empty catalog directory with a stray carry limit | Remains legacy |
| No catalog but an item reference without a definition | Load fails with entry and reason |
| Nonempty invalid catalog path | Load fails through `WorldParser` |
| Catalog world with missing, zero or negative limit | Load fails before play |
| Catalog world with a valid positive limit | Inventory is enabled when other checks pass |

Review the mode selection as well. It must use the null resource or empty directory condition and must not check for key presence.

## UI Checks

1. Open, inspect and close the panel. The turn must not change, and world input must be blocked while it is open.
2. Check localized names, quantities, weights, slots, load and gear effects.
3. Fill, split and remove stacks. Focus must remain on surviving keyed rows.
4. Confirm that every refusal shows a localized reason.

## Range Checks and Owner Playtest

For every demo attack, test a visible target at reach, one cell beyond and behind cover. An available attack beyond reach must spend one turn without damage, skill cost or a new cooldown. Hidden targets must not be selectable.

Before playtesting, list every demo attack range and sight range from the current data. After the owner plays, record these fields for each entry:

| Field | Content |
| --- | --- |
| Attack or viewer | Catalog identifier |
| Range type | Attack or sight |
| Before | Value measured in phase 0 |
| After | Final value |
| Decision | Keep or change |
| Reason | Owner's playtest observation |

The feature is not accepted until every entry has a decision and reason.

## Completion Checklist

- AC-01 to AC-21 each have passing test output or a completed playtest record.
- Red-gate evidence exists for each new core behavior.
- The GdUnit suite and repository check both pass.
- D01 to D04 and all C11 cases are covered.
- The reconstructed AC and R wording has been compared with the previous approved plan.

## Remaining Assumptions

- The demo can provide the seeded enemy, exit and arrival cases, or small test fixtures can supply them.
- Range values were not included in the source packet, so phase 0 must read them from repository data.
- The owner is available for the phase 5 playtest.
