# Spec 008 design amendment for KI-008

Status: proposed for independent design review before tasks.
Scope: [plan](plan.md), [research](research.md), [model](data-model.md),
[workflow](contracts/workflow.md) and [quickstart](quickstart.md).
The five receipt-bound files remain unchanged. This document supersedes
the conflicting instructions below for task design once approved.

## Loader and capability (C11, FR-003, AC-01 through AC-04)

The plan table and workflow ask whether a catalog key exists and reject an
empty value. That assumption also appears in the model's catalog_invalid row.
In this project CombatResource always has the field, even for valid inline data.
Use the existing CombatSource.resolve branch instead. Its current guard is
`if resource == null or resource.catalog_dir.is_empty():`.

| Input | Loader and play behavior |
| --- | --- |
| No combat resource, or empty catalog_dir | Keep existing world and inline validation. No inventory or carry limit check. |
| Nonempty path with load or validation errors | Propagate errors via WorldParser. Never downgrade to legacy behavior. |
| Nonempty path and valid catalog | Validate the catalog player, positive integral carry limit and initial contents before publishing the world. |

The standalone single-map demo keeps its current input path. Ignore inventory
input in legacy play before opening a panel, consuming a turn or changing
state. Reject newly declared pickups or gear without definitions as invalid
references. Do not reject old maps lacking those optional fields.

WorldParser already calls CombatSource.resolve(resource.combat), reads
source.errors and assigns world.catalog. Do not add a second catalog parser.
In catalog worlds start the demo empty. Reject overweight loadouts, unknown
items, blocked or out-of-map cells, nonpositive or fractional pickup counts
and weapon skills above maximum stamina. Identify the entry and cause.
Split valid oversized counts into legal stacks in declaration order.

## State and turn contract (FR-001 through FR-008)

Keep definitions immutable. WorldState owns the ordered pack, weapon, body
armor, cooldowns and ground stacks by map and cell. Use native GDScript rules
without introducing a second item registry. Preview and commit use the same
pure proposal function. Recompute on confirmation against current state.
Check stock, permanent drop restrictions, positive integral quantity, slot,
load and skill count before mutation. Remove oldest matching stacks first,
retain partial stacks in place and fill the oldest matching destination
stacks before appending. Packed and worn weight counts once. Equality is legal.

Refuse identical gear, invalid or excessive actions without RNG, turn, gear,
outcome or cooldown changes. Block world input while browsing. Show localized
keys through the UI. Confirmed gear swaps return the old item atomically.
After validation call WorldEngine._begin_turn(), commit once, derive armor
from base values and expose the new skill list before _finish_turn().
The numbered steps in the proposal must follow the actual finish order:

1. _enemies_act() uses the new defense and evasion.
2. _arrive(state.turn + 1) runs only if alive.
3. skills.end_turn() runs exactly once, even on the fatal turn.
4. Persist RNG states, increment turn, update view and emit state_changed once.

WorldState currently sizes cooldowns to combat.numbered.size(). SkillTurn
uses an index and stores cooldown + 1 on payment. For catalog play, key
remaining cooldowns by Skill.id independently of the visible slots. Replace
the indexed timer path for catalog play without ticking both stores.
Use one effective slot lookup in WorldEngine.attack, SkillTurn checks,
payment and the UI. Display learned then weapon skills, deduplicate by ID,
exclude basic attacks and reject a tenth numbered skill. Keep timers after
loss of the last source. Restore visibility on re-equipping without reset.

Preserve the existing attack validation in both modes. An otherwise legal
attack against a selected visible target beyond reach spends one turn with
no damage, skill payment or new cooldown. Hidden targets remain unselectable.
Travel moves carried state only. Defeat locks actions until restart rebuilds
starting state, including ground items and cooldowns.

## Test integration and acceptance

Replace the proposed tests/inventory/run_inventory_tests.gd and direct
godot --script instructions. Add GdUnit4 suites under tests/ using existing
test discovery. tools/run_gdunit.py sets TESTS = "res://tests" and imports
resources before execution. Record failing assertions with tools/red_gate.py
before core edits. Use `py -3.15 tools/run_gdunit.py` for the headless suites and
`py -3.15 tools/check.py` at phase boundaries. No new test runner.

- Run the three cases in compatibility.md plus null combat, nonempty unreadable
  path, malformed catalog and undeclared definitions. Compare legacy state
  before and after ignored input and the next normal action.
- Stack limit 50: drop 55 from [50,10] onto [48], obtaining [5] and [50,50,3].
  Pick up 46 and expect [50,1] and [4,50,3]. Test equality and one unit over.
- Check nine versus ten skills, overlapping sources, identical swaps, armor
  on the swap turn and two players in separate worlds sharing definitions.
  Four remaining ticks become zero after removal, two waits and re-equipping.
  Verify reordering does not transfer cooldowns between IDs.
- Run ten swaps, two round trips, defeat and restart. Check local drops,
  panel input, translated refusal text, visibility and reach boundaries.
  Record each demo attack and sight range before and after owner playtesting
  with a reason for keeping or changing it.
