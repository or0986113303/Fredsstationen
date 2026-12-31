# Data Model: Inventory and Equipment

Names below are proposed typed Godot 4.7.2 core types unless described as existing. They extend `RefCounted` and use no nodes or scenes.

## World Mode and C11

| Condition | Mode | Inventory state |
| --- | --- | --- |
| Resource is null or `catalog_dir` is empty | Legacy | None. Existing behavior is retained and no carry limit is required. |
| `catalog_dir` is nonempty and valid | Catalog | Required |
| `catalog_dir` is nonempty and invalid | Load failure through `WorldParser` | No world is returned |

The mode never depends on the presence of a key. An item reference without a definition is a load failure in any mode.

## Shared Definitions

Definitions come from the existing catalog and are read-only after loading.

### Item definition

| Field | Type | Rule |
| --- | --- | --- |
| `id` | `StringName` | Unique |
| `name_key` | `StringName` | Localization key |
| `unit_weight` | `int` | Zero or greater |
| `max_stack` | `int` | At least one |
| `slot` | `StringName` | Weapon, body armor or none |
| `permanent` | `bool` | True prevents dropping |
| `defense_bonus`, `evasion_bonus` | `int` | Applied only while worn as armor |
| `skill_ids` | `Array[StringName]` | Ordered weapon skills |

### Skill definition

The feature uses the existing `Skill.id`, stamina cost, cooldown duration and reach. Basic melee and ranged attacks are identified separately and do not count toward the nine-skill limit.

## Mutable State

### ItemStack

| Field | Type | Rule |
| --- | --- | --- |
| `serial` | `int` | Unique within one world and used as a UI key |
| `item_id` | `StringName` | Resolves to a definition |
| `count` | `int` | From one to the item's maximum stack |

### GroundPile

| Field | Type | Rule |
| --- | --- | --- |
| `map_id` | `StringName` | Existing map |
| `cell` | `Vector2i` | Inside the map and not blocked |
| `stacks` | `Array[ItemStack]` | Oldest first |

### InventoryState

| Field | Type | Rule |
| --- | --- | --- |
| `pack` | `Array[ItemStack]` | Oldest first |
| `weapon_id` | `StringName` | Empty or a weapon |
| `armor_id` | `StringName` | Empty or body armor |
| `ground` | `Array[GroundPile]` | At most one pile per map and cell |
| `next_serial` | `int` | Greater than every serial already used |

A `copy()` operation creates new stacks and piles. It never returns shared mutable members.

### Player and world additions

| Field | Type | Rule |
| --- | --- | --- |
| `carry_limit` | `int` | Positive in catalog worlds |
| `cooldowns` | `Dictionary[StringName, int]` | Remaining turns by `Skill.id` in catalog worlds |
| `starting_state` | Snapshot | Independent starting possessions, ground items and cooldowns |

Legacy worlds retain their existing cooldown representation.

## Derived Values

| Value | Calculation |
| --- | --- |
| Load | Every pack unit plus each worn item, counted once |
| Defense and evasion | Base value plus the current armor bonus |
| Skill list | Learned skills first, then unseen weapon skills in listed order |
| Skill count | Distinct listed skills excluding basic attacks, at most nine |

Derived values are not saved separately, so they cannot drift from the loadout.

## Request and Plan

### InventoryRequest

| Field | Type | Use |
| --- | --- | --- |
| `kind` | Enum | Pick up, drop, equip or remove |
| `item_id` | `StringName` | Pick up, drop or equip |
| `quantity` | `int` | Pick up or drop |
| `slot` | `StringName` | Equip or remove |

### InventoryPlan

| Field | Type | Rule |
| --- | --- | --- |
| `accepted` | `bool` | Selects success or refusal |
| `reason` | `StringName` | Empty on success and set on refusal |
| `next_state` | `InventoryState` | Complete on success and null on refusal |
| `preview` | `GearPreview` | Load, defense, evasion and skills after a successful action |

## Load Validation

`WorldLoadError` contains `entry: String` and `reason: StringName`. A failed load returns a null world.

| Input | Rejected | Accepted boundary |
| --- | --- | --- |
| Carry limit | Missing, nonnumeric, nonfinite, zero, negative or fractional | Any positive whole number |
| Starting loadout | Load above the limit | Load equal to the limit |
| Pickup item | No matching definition | Defined item |
| Pickup count | Nonnumeric, nonfinite, zero, negative or fractional | Positive whole number |
| Pickup cell | Blocked or outside | Open cell inside the map |
| Weapon skill cost | 13 with maximum stamina 12 | 12 with maximum stamina 12 |

Starting pickups use the normal fill and append rule. For a maximum stack of 50, A103 followed by B1 becomes A50, A50, A3, B1.

## State Transitions

| Event | Inventory | Cooldowns |
| --- | --- | --- |
| Refusal or browsing | Unchanged | Unchanged |
| Successful inventory action | Replaced by the complete next state | Tick once at turn end |
| Skill use | Unchanged | Store duration + 1, then tick once |
| Travel | Pack and gear follow the player, ground stays | Follow the player |
| Fatal turn | Committed action remains | Tick once, for example 4 to 3 |
| Restart | Copied from the starting snapshot | Restored from the starting snapshot |

## Invariants

1. A successful transfer conserves the total units of each item across pack, gear and ground.
2. No empty or oversized stack exists.
3. Load never exceeds the carry limit.
4. Gear changes do not change load.
5. A refusal changes no field, including `next_serial` and RNG.
6. Two worlds share definitions only. Actions and restart in one leave the other's complete state unchanged.
7. Under C11, a legacy world never creates inventory state.

## Remaining Assumptions

- Existing definition field names may differ. Implementation should map to them rather than duplicate the catalog.
- Weights are whole units.
- Starting loadouts obey the same slot and nine-skill rules as later gear changes.
