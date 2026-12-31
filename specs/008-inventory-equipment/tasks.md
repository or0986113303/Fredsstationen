# Tasks: Inventory and equipment

Implementation tracking against [revision 1](plan.md), [C11](compatibility.md),
[workflow](contracts/workflow.md) and [D01-D04](design-review.md).
The owner approved the design and prioritized the playable pack. Paths are repository-relative.

## Playable pack (2026-12-31)

Start the world demo at the station. Press G for pickups or I for the pack.
Select a stack with Up or Down,
set a quantity with Left or Right and confirm with Enter. Tab switches between
ground and pack. Esc closes the panel. Pick up 12 scrap metal units to reach
3,600 g, then try one more. Drop two and pick up a bandage. The station key
cannot be dropped. Gold markers indicate visible supplies.

The first slice uses ordered dictionary stacks and a map-indexed cell key.
InventoryRules checks the entire transfer before WorldEngine commits it.
The bounded quantity selector replaces free text. The pack, focus, boundaries and
world suites under tests/scenes cover input and integration. The loading
and gear suites under tests/core cover the data and transaction rules.
See [playtest.md](playtest.md) for the replayed D02 baseline. The local
phase checks were consolidated across the playable slices.
[P] marks work on independent files. Phase numbers follow the plan.

## Phase rules

Before each core change, record the failing GdUnit4 suite with
`py -3.15 tools/red_gate.py record SUITE --core PATH --reason WHY` for all
affected paths. Check the assertion and guard each core path. Characterize
existing behavior using existing passing suites. Do not invent failures.
After GDScript edits run lint and format checks. At each phase gate run
`py -3.15 tools/check.py`, inspect failures before edits, and stop after
three failed attempts on the same issue. Keep player text in translations.

## Phase 0: Setup and baseline

- [x] T001 Record the seven damage skills and four sight entries from data/catalog/skills.json and data/world/demo_world.tres in specs/008-inventory-equipment/ranges.md.
- [x] T002 Document the replayed controls for inline combat, single-map movement and a seeded fatal wait using tests/core/ and tests/scenes/. Record the starting turn, both RNG states, due pursuer and signal count for D02 in specs/008-inventory-equipment/playtest.md.
- [x] T003 Run the checks listed in CLAUDE.md.

## Phase 1: Foundational loading and state

- [x] T004 [P] Cover null combat, empty catalog_dir, broken nonempty paths, legacy input and invalid references in tests/core/inventory_loading_test.gd and tests/scenes/inventory_boundaries_test.gd (AC-20).
- [x] T005 [P] Add the D03 table in tests/core/inventory_loading_test.gd. Require a null world, offending entry and reason for each invalid case. Test exact capacity, 12 versus 13 stamina and A50/A50/A3/B1 (AC-06 to AC-08).
- [x] T006 Extend scripts/core/player_entry.gd, scripts/core/catalog_fields.gd and scripts/core/catalog_rules.gd. Validate [Player.carry_limit](data-model.md#player-and-world-additions). Map [Item.id, Item.name_key, Item.unit_weight, Item.max_stack, Item.slot, Item.permanent, Item.defense_bonus, Item.evasion_bonus and Item.skill_ids](data-model.md#item-definition) to existing Item fields id, name_key, weight, max_stack, category, permanent, defense, evasion and ordered skills. Reject invalid costs and fractional inputs before conversion.
- [x] T007 Define [ItemStack.serial, ItemStack.item_id, ItemStack.count](data-model.md#itemstack) and [GroundPile.map_id, GroundPile.cell, GroundPile.stacks](data-model.md#groundpile) as ordered stack dictionaries and Vector3i pile keys in scripts/core/inventory_state.gd. Allocate unique serials, retain declaration order and split oversized stacks.
- [x] T008 Initialize [InventoryState.pack, InventoryState.weapon_id, InventoryState.armor_id, InventoryState.ground, InventoryState.next_serial](data-model.md#inventorystate) in scripts/core/inventory_state.gd. Deep-copy [World.starting_state](data-model.md#player-and-world-additions) in scripts/core/world_state.gd. Keep definitions read-only and one pile per map and cell. Include nested stacks and serials in WorldState.duplicate_state and equals with isolation tests.
- [x] T009 Resolve optional placements in scripts/core/world_map_resource.gd and scripts/core/world_parser.gd via scripts/core/combat_source.gd. Validate bounds, walls, references and starting gear. Reject inventory data without definitions. Leave legacy state absent. Update data/catalog/player.json and valid tests/core/catalog_fixtures.gd together. Export raw pickups as Array of dictionaries with item String, count Variant and cell Vector2i. Reject fractional counts before conversion after a ResourceSaver and ResourceLoader .tres round trip.
- [x] T010 Run the checks listed in CLAUDE.md.

## Phase 2: US1 Pack supplies (P1, MVP)

Independent check: pick up two units with one slot left in a stack, fill to
capacity, refuse one more and drop a quantity spanning multiple stacks.

- [x] T011 [P] [US1] Test conservation, ordered transfers, partial stacks, permanent items, refusal precedence, unchanged serials and exact weight in tests/core/inventory_loading_test.gd and tests/scenes/inventory_focus_test.gd (AC-02 to AC-05, AC-14).
- [x] T012 [P] [US1] Test browsing, closing, bounded quantities and blocked movement in tests/scenes/inventory_panel_test.gd and tests/scenes/inventory_boundaries_test.gd (AC-01).
- [x] T013 [US1] Implement [InventoryRequest.kind, InventoryRequest.item_id, InventoryRequest.quantity, InventoryRequest.slot](data-model.md#inventoryrequest) in scripts/core/inventory_request.gd and [InventoryPlan.reason, InventoryPlan.candidate, InventoryPlan.after, InventoryPlan.skills](data-model.md#inventoryplan) in scripts/core/inventory_plan.gd. Check transfer quantity and stock before permanence and capacity. Preserve the existing wrong-slot diagnostic for structurally incompatible gear requests.
- [x] T014 [US1] Implement InventoryRules.plan in scripts/core/inventory_rules.gd. Copy affected stacks, drain and fill oldest first, count pack and worn weight once, reject partial changes. Revalidate at confirmation.
- [x] T015 [US1] Add transfer input to scripts/core/world_engine.gd. Skip legacy and refused commands before _begin_turn. Commit once between _begin_turn and _finish_turn. Add starter supplies to data/world/demo_world.tres on a reachable station cell.
- [x] T016 [US1] Build scenes/ui/inventory_panel.tscn and scripts/nodes/inventory_panel.gd. Wire scripts/nodes/world_demo.gd and project.godot. Reuse modal input handling, show quantities, unit weights and total capacity. Add keyed labels and reasons in translations/strings.csv. Register actions in scripts/nodes/turn_input.gd ACTIONS with InputEvent tests. Instance the panel under Hud in scenes/demo/world_demo.tscn. Test visible-only pile markers in scripts/nodes/map_view.gd fed by WorldDemo._show_map.
- [x] T017 Run the checks listed in CLAUDE.md.

## Phase 3: US2 Change gear (P2)

Move one tile east from the station start. Press G, then Enter twice for the
pipe and jacket. Press I and select an item with Up or Down. Q equips or
swaps it. Select a worn slot and press Q to remove it. Close with Esc.
Pipe Sweep occupies key 4 with the starting skills.

The six equipment scenarios share tests/core/inventory_gear_test.gd, including
armor timing and the demo scene. The catalog count and new skill are covered
in tests/data/demo_catalog_test.gd. WorldState maps skill IDs to stable timer
indices so existing packed cooldown arrays remain compatible.

Independent check: at capacity, swap weapons, inspect the returned weapon,
remove the jacket and verify base defense. An identical swap is free.

- [x] T018 [P] [US2] Add tests/core/inventory_gear_test.gd for slots, simultaneous return and equip, full load, preview parity, repeated armor changes, identical copies and refusals (AC-09 to AC-12). Cover armor on the enemy turn and slot selection in the same suite before T020.
- [x] T019 [P] [US2] Test skill overlap, loss of last source, nine versus ten and both D01 sequences in tests/core/inventory_gear_test.gd, including slot reordering (AC-12, AC-13).
- [x] T020 [US2] Extend scripts/core/inventory_rules.gd and scripts/core/inventory_plan.gd for atomic equip, swap and removal. Derive preview and combat stats from base plus current armor only. Expose bonuses to scripts/core/world_engine.gd before enemy actions. Use effective defense and evasion in scripts/core/enemy_turn.gd _strike_player without mutating shared data. Compare seeded armor and wait turns.
- [x] T021 [US2] Resolve learned then distinct weapon skills in scripts/core/skill_turn.gd and scripts/core/world_engine.gd. Keep [WorldState.cooldowns](data-model.md#player-and-world-additions) by [Skill.id](data-model.md#skill-definition) for catalog sessions, preserve inline behavior, pay duration plus one and tick hidden skills only at turn end. Copy and compare independent ID timers in scripts/core/world_state.gd duplicate_state and equals with isolation tests.
- [x] T022 [US2] Extend scripts/nodes/inventory_panel.gd and tests/core/inventory_gear_test.gd with slot selection, before/after stats, skill changes and localized refusal messages. Place iron_pipe and padded_jacket in data/world/demo_world.tres.
- [x] T023 The combined US2 and US3 project gate passed with 689 GdUnit4 cases.

## Phase 4: US3 Fight and travel (P3)

Independent check: equip a weapon with a distinct skill, cross a map exit,
use the skill, remove its source and verify that the skill disappears.

The three scenarios share tests/scenes/inventory_world_test.gd. The shipped
station route uses simulated keyboard events and target selection. The two
controlled maps use the shipped items and skills plus a spare test weapon.
The fatal case compares removal with a wait under identical combat seeds.
Existing map-indexed piles, session copies and end-of-turn logic passed the
travel and defeat scenarios unchanged.

- [x] T024 [P] [US3] Add a scene-level turn test for D02 fatal gear, seeded wait and surviving control, enemy order, armor timing, arrival, both RNG states, turn and signal count (AC-10, AC-14, AC-15).
- [x] T025 [P] [US3] Add a scene-level travel test for D04, two round trips, ten swaps, local drops, defeat lock and restart. Snapshot both worlds and definitions after each action (AC-16 to AC-18). Write the distinct-skill journey in tests/scenes/inventory_world_test.gd before T026.
- [x] T026 [US3] Integrate travel and restart in scripts/core/world_state.gd and scripts/core/world_engine.gd. Reuse existing _finish_turn order and restore independent starting state. Keep dropped stacks on their original map.
- [x] T027 [US3] Add a distinct weapon-only skill to data/catalog/skills.json and data/catalog/items.json. Retain heavy_strike as the overlap case. Record its initial reach in specs/008-inventory-equipment/ranges.md and localize new keys in translations/strings.csv.
- [x] T028 [US3] Update scripts/nodes/world_demo.gd and scripts/nodes/catalog_screen.gd to reflect the active numbered skills after gear changes, travel and restart. Verify the end-to-end path in tests/scenes/inventory_world_test.gd.
- [x] T029 Run the checks listed in CLAUDE.md.

## Phase 5: Demo, documentation and handoff

The boundary suite shares the main scene and the controlled combat lane in
tests/scenes/inventory_boundaries_test.gd. The owner confirmed every distance
on 2026-12-31. Both locales were inspected at 640 by 360 in Godot.

- [x] T030 [P] Verify each attack at reach, beyond reach and behind cover in tests/scenes/inventory_boundaries_test.gd. Check costs, visibility and existing cooldowns (AC-19).
- [x] T031 [P] Exercise both locales, all refusal keys, browsing, gear preview and legacy input in tests/scenes/inventory_panel_test.gd and tests/scenes/inventory_boundaries_test.gd (AC-01, AC-20).
- [x] T032 Update scenes/demo/world_demo.tscn so all stories are playable. Have the owner playtest, then record each range decision and reason in specs/008-inventory-equipment/ranges.md (AC-21). Retest any changed boundary.
- [x] T033 Update specs/architecture.md for the plan Design Delta and final file layout.
- [x] T034 Complete specs/008-inventory-equipment/format-comparison.md with actual changes and verdict.
- [x] T035 Record AI-generated content in assets/AI_CONTENT.md or note none.
- [x] T036 Update shared conventions in AGENTS.md if needed. Keep CLAUDE.md as the include.
- [x] T037 Add Done, Status, Next, Writer, Reviewer and Findings in docs/SESSION_LOG.md.
- [x] T038 Run the checks listed in CLAUDE.md.

## Dependencies and implementation strategy

T001-T010 precede all stories. Deliver US1 before US2 and US2 before US3.
Build the playable US1 slice first. Each subsequent story extends the same
transaction and panel. T011/T012, T018/T019 and T024/T025 are independent
test-writing pairs within their stories. Execute the red gate before the
corresponding implementation. T030 and T031 may proceed together after US3.
Finish with T032-T038.
