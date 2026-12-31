# Workflow Contract: Inventory and Equipment

This contract defines proposed behavior between loading, core rules, the world engine and the UI. Acceptance identifiers refer to `plan.md`.

## 1. Loading

1. Apply the condition `resource == null or resource.catalog_dir.is_empty()`.
2. If true, select legacy mode and follow section 8.
3. Otherwise, load the catalog through `WorldParser`. An invalid path is an error, never a fallback.
4. Resolve all item references. Reject any without a definition.
5. Validate the carry limit, starting loadout, pickups and weapon skill costs.
6. Split starting pickups into legal stacks.
7. Save an independent starting snapshot and return the world.

Any failure returns a null world plus the entry and reason. No partly loaded world is exposed.

| Reason | Condition |
| --- | --- |
| `invalid_catalog` | Nonempty catalog path cannot be loaded |
| `invalid_carry_limit` | Limit is missing or is not a positive whole number |
| `overweight_loadout` | Starting load exceeds the limit |
| `unknown_item` | Item reference has no definition |
| `invalid_count` | Count is not a positive whole number |
| `blocked_cell` | Pickup cell is blocked |
| `outside_cell` | Pickup cell is outside the map |
| `skill_cost_exceeds_stamina` | Weapon skill cost exceeds maximum stamina |

## 2. Planning Interface

```gdscript
class_name InventoryRules
extends RefCounted

static func plan(
    state: InventoryState,
    request: InventoryRequest,
    context: InventoryContext
) -> InventoryPlan
```

`InventoryContext` supplies read-only definitions, the current map and cell, carry limit, base defense and evasion, learned skill identifiers and defeat status.

The function must:

- leave every input unchanged;
- use no node, scene, signal, clock or RNG;
- return the same result for equal inputs;
- return a complete next state on success or a reason on refusal.

## 3. Inventory Actions

| Action | Required behavior |
| --- | --- |
| Pick up | Move the full requested quantity from the current cell. Draw and fill oldest matching stacks first. |
| Drop | Move the full requested quantity from the pack to the current cell using the same stack rules. Worn items must be removed first. |
| Equip | Take one copy from the oldest matching pack stack, return any replaced item to the pack, and update the slot in the same plan. |
| Remove | Return the worn item to the pack and clear the slot. |

Refusal checks run in this order, so one request always gives the same reason:

| Order | Reason | Condition |
| --- | --- | --- |
| 1 | `defeated` | Player is defeated |
| 2 | `invalid_quantity` | Transfer quantity is below one |
| 3 | `empty_slot` | Removal targets an empty slot |
| 4 | `already_equipped` | Requested item is identical to the worn item |
| 5 | `missing_item` | Source has no matching item |
| 6 | `insufficient_stock` | Source has too few units |
| 7 | `permanent_item` | Drop targets a permanent item |
| 8 | `incompatible_slot` | Item cannot use the requested slot |
| 9 | `over_capacity` | Resulting load exceeds the limit |
| 10 | `too_many_skills` | Resulting distinct nonbasic skill count exceeds nine |

The UI rejects text that is not a whole number as `invalid_quantity` before creating a typed request.

## 4. Turn Transaction

The integration point is `world_engine.gd:304-312`.

1. Plan the action. If refused, return the reason and stop with no state change.
2. Commit the complete inventory state.
3. Refresh defense, evasion and available skills.
4. Run enemies in existing order.
5. If a hit is fatal, skip all remaining actors and arrival. Otherwise finish the actors and run arrival.
6. Close the turn once: tick positive timers, save both RNG states, increment the turn and emit the turn signal.

A fatal turn and a surviving turn use the same closure. A timer at 4 becomes 3 in both. Defeat then locks actions until restart.

## 5. Skills and Cooldowns

- Catalog timers use `Skill.id` as the key.
- Successful use stores duration + 1. The same turn's closure reduces it to the duration.
- Every spent turn ticks each positive timer once, whether or not its weapon is equipped.
- A skill on cooldown is refused without a turn.
- Slot position never affects a timer.

| Starting X/Y | Actions | Result |
| --- | --- | --- |
| 4/7 | Remove weapon X | 3/6 |
| 3/6 | Immediately equip weapon X | 2/5, X refused free |
| 4/7 | Remove, wait twice, equip | 0/3 |

## 6. Targeting

| Target | Result |
| --- | --- |
| Visible, at or within reach, skill available | Resolve the attack normally |
| Visible, beyond reach, skill available | Spend one turn with no damage, skill cost or new cooldown |
| Skill on cooldown or insufficient resources | Refuse without a turn |
| Hidden | Cannot be selected |
| Behind cover | Apply existing sight and obstruction rules |

Existing timers still tick when an attack beyond reach spends a turn.

## 7. UI, Travel, Restart and Isolation

### Keyed UI

- Stack rows use the stack serial as their key. Gear uses the slot, and skills use `Skill.id`.
- Updates preserve focus for surviving keys and remove rows whose keys no longer exist.
- Displayed names and refusal messages use localization keys.
- Preview comes from `InventoryRules.plan`. Confirmation submits the request, and the engine plans it again.
- An open panel blocks world input. Browsing never advances a turn.

### Travel and restart

Pack, gear, load and cooldowns follow the player. Drops retain their map and cell. Restart copies the starting snapshot and restores possessions, all ground items and cooldowns.

### Shared definitions

Worlds A and B may share definitions but no mutable objects. After each pickup, equip, skill payment, trip, drop and restart in A, B's pack, gear, ground, timers, position, turn and RNG must be unchanged. The definitions must also be unchanged.

## 8. C11 Legacy Contract

- A null resource or empty catalog directory selects legacy mode.
- No carry limit is required, and a stray limit does not enable inventory.
- Inventory input opens no panel, changes no state and spends no turn.
- Movement, combat, cooldowns and turns retain their existing behavior.
- An item reference without a definition fails loading.
- A nonempty invalid catalog path is not legacy and fails through `WorldParser`.
- No component tests for the presence of a key to select the mode.

## 9. Development Gate

For each behavior change, write the test, use `tools/red_gate.py` before changing the core, implement the behavior, run `py -3.15 tools/run_gdunit.py`, then run `py -3.15 tools/check.py`. Do not add another runner.

## Remaining Assumptions

- Reason names are proposed and should map to an existing error convention if one exists.
- Both RNG states and the turn signal already exist in the engine.
- Refusal precedence is a design choice because the spec does not define it.
