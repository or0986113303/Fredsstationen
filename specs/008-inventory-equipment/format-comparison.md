# Format comparison for Spec 008

This is the implementation comparison of [the proposal](plan.md) and
[the independent design](legacy-design.md). [C11](compatibility.md) governs
both designs. [Tasks](tasks.md) track the implementation. See [owner range decisions](ranges.md).

## Requirements

| Behavior | Spec Kit | Independent design | Verification |
| --- | --- | --- | --- |
| Transfer and weight | Ordered stacks and atomic changes | Same, with a two-way numerical example | Assert stack order as well as total count |
| Gear and combat | Preview and commit share rules | Commit before enemy actions | Test armor on the swap turn |
| Skill sources | Cooldown by skill ID | Same | Remove, wait twice and re-equip |
| Legacy worlds | Null combat or empty catalog_dir | Preserve existing loader semantics | AC-20 and C11 |
| Range review | Acceptance matrix and playtest | Before and after evidence | Record unchanged values too |

## Decisions

The proposal compares GLoot and native rules. The independent design compares
copying affected containers with in-place rollback. These decisions are
compatible. Both favor a deterministic proposal committed once. The GLoot
comparison is conceptual. No release compatibility or benchmark was verified.

### Revision 1 acceptance crosswalk

The revised plan regrouped the criteria. Use the revision 1 column for new
tests. Keep the original examples when several criteria now share one row.

| Original AC | Revision 1 AC | Regression case |
| --- | --- | --- |
| 01, 02, 03 | 20 | Inline, single map, ignored input and invalid path |
| 04 | 06, 07, 08 | Loader failures and declaration order |
| 05, 06, 07 | 02, 03 | Start with 4/5 units, load 8/10, pick up two then refuse one |
| 08 | 04, 05 | Multi-stack drop and permanent item refusal |
| 09, 10, 11 | 09, 10, 11 | Full-load swap, jacket removal and free refusals |
| 12, 13, 14 | 12, 10, 12 | Nine skills, preview parity, last versus overlapping source |
| 15 | 13 | D01 immediate re-equip and waiting paths |
| 16, 17 | 16, 17 | Repeated travel, gear changes, defeat and restart |
| 18 | 19 | Visible attack boundary and cost |
| 19, 20 | 01, 14 | Panel input and every refusal in both locales |
| 21 | 19, 21 | Cover, reach and [range decisions](ranges.md) |

Revision 1 also isolates turn cost (14), fatal closure (15) and independent
worlds (18). Research IDs changed too. Consult the topic titles, especially
R4 for cooldowns, R5 for turn order and R6 for the corrected legacy rule.

### Repository checks against the original proposal

1. **C11 and the loader.** The key-presence test in the proposed plan and
   workflow cannot be applied literally. [CombatResource](../../scripts/core/combat_resource.gd)
   always defines `catalog_dir`. [CombatSource.resolve](../../scripts/core/combat_source.gd)
   treats null combat or an empty path as no catalog. Preserve that behavior.
   Test an inline resource with the default empty string and a world without
   combat. A nonempty path that fails parsing must still fail. Never infer
   legacy mode from a failed parse. The single-map demo needs no new dependency.
2. **Skill identity.** [SkillTurn](../../scripts/core/skill_turn.gd) currently
   uses indexed cooldowns, stores duration plus one and ticks at turn end.
   Verify that reordering or removing a slot cannot transfer or reset its
   timer. Reuse the existing end-of-turn tick, including on successful swaps.
3. **Combat.** [WorldEngine](../../scripts/core/world_engine.gd) already
   resolves a visible out-of-range attack as a spent turn without paying the
   skill cost. Preserve that path in inline worlds. Confirm the same outcome
   in catalog worlds without adding a second turn.
4. **Test integration.** The proposed quickstart names a runner that does
   not exist. Use GdUnit4 suites under `tests/` and the existing commands
   `py -3.15 tools/run_gdunit.py` and `py -3.15 tools/check.py`.
   Record failing assertions before core edits under the local red gate.
5. **Constitution.** Keep keyed UI text and translation rows, data-driven
   definitions, deterministic rules and the existing checks. Review these
   mappings before tasks. The authenticated proposal remains unchanged.

## Implementation scope

| Area | Proposal | Independent design | Actual |
| --- | --- | --- | --- |
| State and transfer rules | Separate inventory module | Copy affected containers inside world transactions | InventoryRules checks stock and load. Both transfers and gear produce independent inventory candidates. |
| Loader | Dedicated validator | Extend catalog and world parsers | CatalogFields and CatalogRules check limits and costs. WorldParser delegates placement checks to InventoryRules, including optional starting gear. |
| Scenes | Inventory panel | Panel and demo input routing | WorldDemo routes I and G separately. InventoryPanel handles gear with Q. MapView marks piles. CatalogScreen shows bound keys. |
| Tests | Existing GdUnit4 harness in revision 1 | Existing GdUnit4 harness | Gear, panel, world journey and boundary suites reuse the existing runner. |

The diagrams show the commit point relative to enemy actions. The proposal
adds command contracts and a detailed acceptance matrix.

## Effort

The proposal spans five documents. The independent design uses one document
and three diagrams. The implementation uses InventoryRequest, InventoryPlan, InventoryRules
and InventoryState. Ordered dictionaries and map-indexed cell keys represent
stacks and piles. A bounded quantity selector replaces free text.

## Verdict

Keep the acceptance matrix for timing and visibility. The independent
diagrams help identify where gear must change before enemies act. Existing
loader and turn hooks were sufficient for legacy worlds and map crossings.
Use the codebase's actual field names in future plans. Skill identity is
preserved through an ID-to-index map into the packed timer array. A future
optimization could avoid copying unrelated ground piles on previews and transfers.
