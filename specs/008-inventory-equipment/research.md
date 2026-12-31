# Research: Inventory and Equipment

This document records design decisions for Spec 008. It reports no executed experiments. The wording of R1 to R9 is reconstructed because the earlier research text was not supplied. KI-008 overrides any conflicting earlier decision, including R6.

## R1 Native core or GLoot

**Decision**: Build a small native typed core.

| Criterion | Native typed core | GLoot |
| --- | --- | --- |
| Core boundary | Plain `RefCounted` classes fit the constitution | Its inventories are node-based, which conflicts with a core independent of nodes and scenes |
| Stacks and weight | Must be written, but the rules are small and specific | Provides stacking and weight constraints |
| Oldest-first transfers | Implemented directly from FR-002 | Would need verification and probably an adapter |
| Atomic swap with skill limit and turn cost | One plan covers all conditions | Project rules would still be needed around the addon |
| Definitions | Uses the existing catalog | Would need conversion or a second item definition source |
| UI | Must be written | Provides reusable controls |
| Maintenance | Project owns a small rule set | Adds an external dependency and engine compatibility work |

**Rationale**: GLoot's main savings are generic storage and UI. The difficult parts of this feature are project rules that remain either way.

**Limits**: The GLoot column reflects general knowledge of the addon, not an inspection of a specific release. Reconsider it if the project later needs grid inventories, containers or drag-and-drop layouts.

## R2 Stack representation

**Decision**: Store ordered arrays of stacks, oldest first. Each stack holds an item identifier, a count and a serial number for UI identity.

**Rationale**: Array order directly expresses the display, draw and fill rules. A dictionary of totals would lose stack age.

## R3 Atomic planning

**Decision**: `InventoryRules.plan` reads the current state, works on a copy and returns a full next state or a refusal.

**Rationale**: No partial transfer can escape, and preview and commit share one calculation. Mutating first and rolling back was rejected because every new field would add another rollback path.

## R4 Cooldowns

**Decision**: Catalog worlds store timers by `Skill.id`. Skill use stores duration + 1 and every spent turn ticks each positive timer once.

**Rationale**: Slots change when gear changes, while identifiers do not. The extra one offsets the tick at the end of the same turn. Timers therefore survive removal, re-equipping and reordered slots.

## R5 Turn order

**Decision**: Commit gear before enemies act. If the player dies, skip the remaining actors and arrival, then run the normal turn closure once.

**Rationale**: The player receives the previewed defense immediately. A shared closure prevents fatal turns from losing a tick, an RNG save, a turn increment or a signal.

## R6 Catalog scope and C11

**Decision**: Use the existing condition from `scripts/core/combat_source.gd:13`:

```gdscript
if resource == null or resource.catalog_dir.is_empty():
```

- True means a legacy world. Existing behavior remains and no carry limit is required.
- False means a catalog world. An invalid path fails through `WorldParser` and never falls back to legacy mode.
- An item reference without a definition is rejected, including one in a world with no catalog.
- Key presence never selects the mode.

**Rationale**: A single condition prevents a broken reference from disabling validation. A key-presence check could mistake an incomplete catalog world for a legacy world. This decision implements KI-008 and replaces earlier R6 text.

## R7 Load validation

**Decision**: Validate before constructing a playable world. Return a null world with the failing entry and reason.

**Rationale**: Startup errors are easier to correct than partial worlds. Whole-number values are accepted even when a data parser represents them as floating-point numbers. Fractional and nonfinite values are rejected.

## R8 Isolation, travel and restart

**Decision**: Share definitions as read-only data. Give each world its own inventory state, timers, position, turn and RNG. Restart from an independent copy of the starting state.

**Rationale**: Godot arrays, dictionaries and objects are passed by reference, so accidental sharing is a real risk. The D04 test checks the second world after every action.

## R9 Ranges and playtesting

**Decision**: Keep attack and sight ranges in existing tunable data. Record current values in phase 0 and final values after owner playtesting in phase 5.

**Rationale**: Automated tests can verify boundaries, but only play can judge balance. Existing sight and obstruction rules remain unchanged.

## Coverage of Design Findings

| Finding | Decision |
| --- | --- |
| D01 | R4 |
| D02 | R5 |
| D03 | R7 |
| D04 | R8 |
| KI-008 and C11 | R6 |

## Remaining Assumptions

- The existing catalog exposes item weight, maximum stack, slot, permanence, armor bonuses and weapon skills.
- The parser can report an entry and reason without a separate error system.
- Existing saved RNG state is sufficient to compare seeded turns.
