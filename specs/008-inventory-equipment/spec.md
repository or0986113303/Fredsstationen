# Feature Specification: Inventory and Equipment

**Feature Branch** 008-inventory-equipment

**Created** 2026-12-29

**Status** Draft

**Input** Spec 008 Inventory and equipment. Let players carry, inspect and manage catalog items, respect weight and stack limits, equip and swap weapons and armor, and see their effects on skills and combat. Revisit attack and sight ranges for the turn-based world demo. Define testable behavior for rejected actions, map transitions and the weight limit. Reserve GLoot evaluation for planning.

## Clarifications

### Session 2026-12-30

- Q: **Question:** Should attacking a selected visible enemy beyond reach spend one turn without damage, skill cost or new cooldown, with free refusals in SC-003 limited to inventory actions? (FR-008) → A: yes
- Q: **Question:** Should a new demo start with an empty pack and empty gear slots, require a positive carry limit from the player settings, and refuse to start with an invalid limit or an overweight loadout? (FR-003) → A: yes
- Q: **Question:** Should only dropped items stay on their original cells while the pack, gear and load travel with the player, with defeat locking actions until restart restores starting possessions, ground items and cooldowns? (FR-007) → A: yes
- Q: **Question:** Should a gear change take effect before enemies act that turn, using the new defense and evasion immediately, while swapping identical copies of the same item is refused without spending a turn? (FR-004) → A: yes
- Q: **Question:** Should the nine numbered slots count distinct skills after the proposed swap, excluding basic melee and ranged attacks, so nine is allowed and ten rejects the entire swap without spending a turn? (FR-005) → A: yes

### Session 2026-12-31

- Q: **Question:** Should both pack and ground display stacks oldest first, transfer a quantity across matching stacks in that order, remove empty stacks, and fill existing stacks before appending new ones? (FR-002) → A: yes
- Q: **Question:** Should weapon skill cooldowns tick once per spent turn even while unequipped, including the turns spent removing and re-equipping the weapon? (FR-005) → A: yes
- Q: **Question:** Should loading split oversized starting pickups into legal stacks and reject the world with a specific data error for unknown items, nonpositive or fractional counts, blocked or out-of-map cells, or weapon skills costing more than maximum stamina? → A: yes
- Q: **Question:** Should acceptance require recording each demo attack and sight range before and after owner playtesting, with a reason to keep or change each value? (SC-004) → A: yes

## User Scenarios & Testing *(mandatory)*

Pillar 1, Every step is a decision. Choosing gear trades time for combat options.

### User Story 1 - Pack supplies (P1)
As a scavenger I want to know what I can carry. Given a stack one short of full and room for two units, picking up two fills it and starts another. When the next pickup exceeds capacity, it stays on the ground.

### User Story 2 - Change gear (P2)
As a fighter I want to compare and swap gear. Given a full load, swapping a carried weapon for the equipped one returns the old weapon to the pack in one turn. Removing the jacket restores base defense.

### User Story 3 - Fight and travel (P3)
As a traveler I want reliable skills across maps. Equip a weapon granting a new attack, cross an exit and verify the attack remains available. Remove its only source and the attack disappears.

### Edge Cases
Reject a missing item, invalid quantity, incompatible slot, empty removal or already equipped copy. Retain learned skills when an overlapping weapon is removed.

## Requirements *(mandatory)*

- FR-001 Show localized names, quantities, unit weights, slots, current and maximum load and gear effects. Opening, inspecting and closing consume no turn and block world input while browsing.
- FR-002 Pick up a selected positive whole quantity from the current cell or drop it there from the pack. Transfer all or none. Display pack and ground stacks oldest first. Draw across matching stacks in that order and remove empty stacks. Fill matching destination stacks in the same order to the catalog maximum before appending new stacks. Protect permanent items from dropping.
- FR-003 Count packed and worn units once each. Allow equality with the load limit. Reject excess weight or insufficient stock without partial transfer. Start the demo with an empty pack and empty gear slots. Require a positive carry limit in player settings. Refuse to start with an invalid limit or an overweight loadout. Split oversized starting pickups into stacks within the catalog limit. Reject world loading with a data error identifying the entry and reason for an unknown pickup item, a count other than a positive integer, a blocked or out-of-map cell, or a weapon skill costing more than the player's maximum stamina.
- FR-004 Allow one weapon and one body armor. Equip, swap or return to pack atomically. Apply only current armor bonuses to base defense and evasion. Preview changes before confirmation. Apply changes to defense and evasion before enemies act that turn. Refuse swaps between identical copies of the same item without spending a turn.
- FR-005 Show learned skills first, then distinct weapon skills in listed order. Count distinct skills after the proposed swap, excluding basic melee and ranged attacks. Allow nine. Reject the entire swap without spending a turn if the count exceeds nine. Preserve cooldowns by skill through swaps, ticking down once per spent turn even while unequipped, including removal and re-equipping turns.
- FR-006 Each successful transfer or gear change spends one normal turn. Refusals explain why and change no possessions, combat state or time.
- FR-007 The pack, gear and load travel with the player across exits. Drops remain on their original map cells. Defeat locks actions until restart restores starting possessions, ground items and cooldowns.
- FR-008 Review tunable attack and sight ranges in the demo. Permit attacks at maximum reach against visible targets with sufficient resources and no cooldown. Attacking a selected visible target beyond reach spends one turn without damage, skill cost or a new cooldown. Hidden targets cannot be selected. Keep existing sight and obstruction rules.

## Success Criteria *(mandatory)*

- SC-001 At one weight unit below, exactly at and one above capacity, all transfers match FR-003 with zero lost or duplicated units.
- SC-002 Across two round trips and ten gear swaps, counts, bonuses and skill sources match the current loadout every time.
- SC-003 Inventory browsing and refused inventory actions spend zero turns. Each successful inventory action spends exactly one.
- SC-004 For each demo attack, verify visible targets at reach, one cell beyond and behind cover. Confirm no hidden target is selectable. Record each demo attack and sight range before and after owner playtesting and explain each decision to keep or change it.

## Assumptions

Use the existing catalog, combat, visibility and linked maps. Supply a demo pickup for each gear slot and a weapon with a distinct skill. Assume weight is the only pack limit. Exclude crafting, item use, respawn and disk saves. Final balance values follow playtesting.


## Specification Review

The catalog supports the three stories with weighted stacks, armor and weapon skills. At full load, a swap conserves weight because worn items already count. The five clarifications distinguish free inventory refusals from a turn spent attacking beyond reach, establish an empty start with a valid limit, separate carried gear from local drops through travel and restart, apply gear before enemy actions and reject identical swaps, and place the skill boundary at nine distinct nonbasic skills after a swap. SC-001 through SC-004 cover capacity, repeated swaps and travel, turn costs and visible attack boundaries. The 16 checklist items remain in scope. Range tuning awaits playtesting and GLoot evaluation stays in planning.
