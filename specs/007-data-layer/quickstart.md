# Quickstart: Data Layer

Prerequisites: Godot 4.7.2 (`GODOT_BIN`), Python 3.15, project imported once.

## Automated

| Command | Expected |
| --- | --- |
| `py -3.15 tools/run_gdunit.py` | every suite passes |
| `py -3.15 tools/check.py` | every local item passes |

| Suite | Covers |
| --- | --- |
| `tests/core/catalog_test.gd` | `Skill.is_basic`, `Catalog` lookups |
| `tests/core/catalog_fields_test.gd`, `catalog_parser_test.gd`, `catalog_item_test.gd`, `catalog_reference_test.gd`, `catalog_world_test.gd` | FR-001 to FR-004, FR-010, FR-012 to FR-015, FR-017, FR-022, FR-023, SC-003 (D1 to D34) |
| `tests/core/combat_source_test.gd` | FR-002, FR-003, FR-021 |
| `tests/core/skill_limit_test.gd` | FR-007 to FR-009, FR-013, US2.1 to US2.5, US2.7, US2.9 |
| `tests/core/skill_area_test.gd` | FR-005, FR-006, US2.6, US2.8 |
| `tests/core/targeting_skill_test.gd` | FR-008, refusals and selection |
| `tests/core/skill_replay_test.gd` | FR-011, SC-002 |
| `tests/core/catalog_view_test.gd` | FR-018 rows |
| `tests/core/catalog_performance_test.gd` | SC-004 |
| `tests/data/demo_recording_test.gd` | SC-001, FR-016, US1.1 |
| `tests/data/demo_catalog_test.gd` | SC-005, SC-007, FR-020, US1.2, US1.3, US3.4 |
| `tests/scenes/world_demo_skill_test.gd` | FR-019, refusal text, data error |
| `tests/scenes/catalog_screen_test.gd` | US3.1 to US3.3, FR-018 |

## Playtest (supplement, SC-006 and SC-007)

Start `scenes/demo/world_demo.tscn`.

1. Select an enemy next to you and press 1: heavy strike; 4 stamina paid, 1 regained. Press 1 again: refused, with the
   turns left.
2. Wounded, press 2: health rises. At full health it is refused.
3. Select an enemy with another beside it and press 3: both are attacked.
4. With full stamina, use 3 and then 1 on enemies in reach, then 2 while wounded: refused for stamina.
5. Press C: one item of every category, all skills and monsters with their values. Close with Esc: same turn, same
   selection.
6. In `data/catalog/monsters.json` copy an entry with a new id and glyph, add the id to `monsters` in
   `data/combat/demo_combat.tres` and the glyph to a map: the monster appears.
7. Set a skill's cost to `1.5`: the demo shows the data error and the output names the skill and `cost`. Undo it.
