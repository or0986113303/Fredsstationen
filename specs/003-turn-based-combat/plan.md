# Implementation Plan: Turn-Based Combat

**Branch**: `003-turn-based-combat` | **Date**: 2026-12-13, revised 2026-12-14 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/003-turn-based-combat/spec.md`

**Note**: This template is filled in by the `/speckit-plan` command; its definition describes the execution workflow.
It is the Fredsstationen override of the Spec Kit 1.5.0 built-in plan template (ported from fin_chart's override:
Design Delta and the project defaults). Merge upstream changes by hand after a Spec Kit upgrade.

## Summary

Combat in the world of Spec 002. The player and every enemy have health and attacks; an attack is one data entry
(range, accuracy, damage range) and every attack, melee or ranged, goes through one rule
`WorldEngine.attack(attack_id, target_cell)`, so normal attacks and later skills are further entries, not new code
paths. Input only chooses the attack and the target. Since the owner's change of 2026-12-14 (spec "Session
2026-12-14", research.md R13 and R14) there is one shared selection:
- the player selects an enemy of the current map by mouse click or Tab (or, with auto-targeting T on, by F / E
  with nothing selected: the nearest enemy that attack can reach); it is drawn with a yellow outline and followed by
  a stable enemy id as the enemy moves;
- F attacks the selected enemy in melee, E with the ranged attack; a click only selects; Esc clears;
- an attack on a selected enemy that is too far or behind a wall uses the turn with a "too far" / "blocked" line and
  no roll.

A hit is decided by a hit chance (accuracy minus evasion, kept between a minimum and a maximum from the data), then
damage is rolled in a range minus defense, at least 1. The rolls come from a `RandomNumberGenerator` seeded by the
world data whose state is part of `WorldState`, so a restart or a replay repeats every roll. Enemies next to the
player attack instead of stepping; an enemy at zero health is removed; the player at zero health is defeated and
only restart is accepted. Combat values live in a combat resource referenced by the world; enemy kinds have a glyph
in the map rows (`E` the default kind). A world without combat data keeps the Spec 002 rules, so Spec 002 tests and
the Spec 001 demo stay unchanged. The demo world gets two enemy kinds and fewer, rebalanced enemies.

**Game Design Pillar(s)**:
- 1. Every step is a decision: an attack costs a turn and may miss; when to fight, shoot or retreat is the choice.
- 2. The world is made of small maps: "each small map is a complete exploration and combat space".
- 3. Repeatable adventures, irreversible progress: enemy health and defeat are per-map state, the base of Spec 008
  respawn.

## Technical Context

**Language/Version**: GDScript, Godot 4.7.2

**Primary Dependencies**: Godot engine only; GdUnit4 (already in `addons/`) for tests. No new plugin.

**Storage**: new `data/combat/demo_combat.tres` (`CombatResource` with `CombatantResource` and `AttackResource`
entries) referenced by `data/world/demo_world.tres`; the demo map files gain kind glyphs and fewer enemies. No saves
(Spec 013); health, defeat and the random state are runtime state.

**Testing**: GdUnit4 headless (`tests/core/`, `tests/data/`, `tests/scenes/`); the checks listed in `CLAUDE.md`
(`py -3.15 tools/check.py`)

**Target Platform**: Windows desktop

**Project Type**: game (Godot, single project)

**Performance Goals**: an attack and a full turn resolve in well under 1 ms in the demo world (4 maps, about 12
enemies); the line-of-fire check is at most one line of 40 cells per candidate target. The result is drawn in the
same frame as the key press or click.

**Constraints**:
- Deterministic with a fixed seed: rolls in a fixed order (player attack, then enemies in turn order; hit roll before
  damage roll, damage roll only on a hit); the generator state is copied and compared with the world state.
- Turn-based only; no animation.
- Placeholder visuals (colored squares; one color per enemy kind, a yellow outline on the selected enemy).
- No combat without combat data (Spec 002 worlds and the Spec 001 demo unchanged).

**Scale/Scope**:
- 8 new core classes (`AttackResource`, `CombatantResource`, `CombatResource`, `Combat`, `CombatParser`,
  `CombatParseResult`, `AttackOutcome`, `Targeting`); changed: `MapLayoutParser`, `MapLayout`, `WorldResource`,
  `WorldParser`, `World`, `MapState`, `Pursuer`, `WorldState`, `WorldEngine`.
- Changed node scripts: `TurnInput`, `WorldDemo`, `MapView`; changed scene `world_demo.tscn` (health and combat
  lines).
- 1 new data file, 5 changed (world and four maps); 5 new input actions (6 before 2026-12-14; `confirm` removed);
  15 new translation keys (14 before 2026-12-14: `ui.hud.melee_direction` removed, `combat.log.too_far` and
  `combat.log.blocked` added, `ui.demo.combat_keys` text changed); the HUD always shows the attack and
  auto-targeting keys, read from the input bindings.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Status |
| --- | --- | --- |
| I. Design First | Spec exists on branch `NNN-slug` (created from an up-to-date `develop`) and names its pillar(s); Design Delta below is complete; design confirmed by the owner before implementation | pass: branch `003-turn-based-combat` created by the git extension from `develop` at `72963c5`; pillars 1, 2 and 3; Design Delta below; owner confirmation pending before `/speckit-implement` |
| II. Testability First | Rules live in pure GDScript under `scripts/core/`; every requirement, scenario and success criterion has a planned automated test (GdUnit4 unit or headless scene test); node scripts stay thin; what cannot be automated is listed with the reason; tooling changes in `tools/` have `unittest` tests with fakes; playtests only supplement | pass: test map in [research.md](research.md) R12. Rolls are tested with fixed seeds and with a rules entry that forces hits (hit chance bounds 100/100) or misses (0/0). The selection logic is a pure class (`Targeting`), and the replay drives it with the engine as the demo does. Not automatable: SC-003 balance ("a careful player can clear a map", owner playtest) and SC-001 "first try"; the look of the colors and markers |
| III. Never Weaken Checks | No planned test removal, assertion loosening, lint relaxation, language-check widening or hook bypass | pass: no Spec 001 or Spec 002 test is removed or edited. The 2026-12-14 change rewrites suites written on this branch for the old input (`targeting_test.gd`, the melee path of `world_demo_combat_test.gd`, `world_demo_targeting_test.gd`), deletes `targeting_auto_test.gd` and replaces it with `targeting_select_test.gd` (the modes it tested no longer exist; every remaining behavior it covered, the switch and clicks, is tested again there) and turns the "out of range / behind a wall is refused" cases of `world_combat_test.gd` and `world_ranged_test.gd` into "uses the turn" cases: the rule they check changed by owner decision, recorded in legacy-design.md "Decision Log"; none of these suites exists on `develop`; worlds without combat data keep the Spec 002 rules, and changed signatures use default arguments. The demo world data tests (`tests/data/demo_world_test.gd`) are extended for the new data, not loosened |
| IV. Minimal Plugins | Core systems are our own; each new plugin is peripheral, supports Godot 4.7.x, has a redistributable licence and a stated reason | N/A: no new plugin; combat is a core system |
| V. Data-Driven, Reproducible | No hard-coded game values (data in `data/`); systems talk through signals; randomness uses a seeded RNG; save data assigned to its layer | pass: health, attacks, hit bounds, seed and enemy kinds are data. `WorldEngine` emits `state_changed` once per turn (outcomes read from the state). Randomness only through the seeded generator held in `WorldState`. Nothing saved; noted for Spec 013: enemy health and defeated enemies are "map state", player health and the generator state are runtime state |
| VI. English Files, Keyed Text | All new files English; player-facing text by key with CSV rows in `translations/`; no CJK outside `translations/` | pass: HUD and combat lines by key (`ui.hud.health`, `combat.log.*`, `enemy.demo.*.name`, ...) with `zh_TW` and `en` rows; data errors are English log messages |

Re-check after Phase 1: unchanged. The design adds no plugin, no hard-coded value and no node dependency in
`scripts/core/`.

## Design Delta

*GATE: Required. Compare this plan with the current design before Phase 0 and update after Phase 1.*

**Compared documents**: `specs/architecture.md`; `specs/002-linked-maps/` (`data-model.md`,
`contracts/world-engine.md`, `contracts/world-format.md`, `contracts/input-and-hud.md`);
`specs/001-grid-turn-movement/contracts/map-layout-format.md`

| Area | Current design | This plan | Implementation impact |
| --- | --- | --- | --- |
| Systems (`scripts/core/`) | `WorldEngine` moves, crosses, pursues, walks home; enemies next to the player stay | Attacks through one rule; enemies next to the player attack; health, removal, defeat; seeded rolls; stable enemy ids; an unreachable attack uses the turn | **Add**: `attack_resource.gd` (`AttackResource`), `combatant_resource.gd` (`CombatantResource`), `combat_resource.gd` (`CombatResource`), `combat.gd` (`Combat`: validated combat data, hit and damage formulas, line of fire), `combat_parser.gd` (`CombatParser`), `attack_outcome.gd` (`AttackOutcome`), `targeting.gd` (`Targeting`: the shared selection and the auto-targeting switch). **Change**: `MapLayoutParser.parse` (+ `enemy_glyphs = "E"`), `MapLayout` (+ `enemy_glyphs` per start), `WorldResource` (+ `combat`), `WorldParser` (combat validation, glyphs), `World` (+ `combat`, nullable), `MapState` (+ `kinds`, `health`, `ids`), `Pursuer` (+ `kind`, `health`, `id`), `WorldState` (+ `player_health`, `rng_state`, `outcomes`; ids in `initial`), `AttackOutcome` (+ `reach`), `WorldEngine` (+ `attack`, `targets`, `enemy_ids`, `enemy_at`, `enemy_cell`, `is_defeated`; enemy attack in the chase). **Unchanged**: `TurnEngine`, `GameState`, `EnemyStep` |
| Scenes and nodes | `WorldDemo` maps six actions; `MapView` draws walls, player, enemies | Five new actions, mouse selection, HUD health and combat line, kind colors and the selection outline | **Change**: `turn_input.gd` (new actions), `world_demo.gd` (every action and click through `Targeting`, click to cell to enemy id, `keep_only` after each turn, HUD), `map_view.gd` (+ optional kind colors and the selected cell; `cell_at(position)`), `world_demo.tscn` (HealthLabel, CombatLabel, AttackKeyLabel, AutoTargetLabel, CombatKeysLabel; `TargetLabel` removed on 2026-12-14). **Unchanged**: `grid_demo.tscn`, `GridDemo` |
| Flows and signals | `WorldEngine.state_changed` once per turn | Same; the outcomes of the turn are read from `WorldState.outcomes` | no new signal |
| Data files (`data/`) | world file and four maps; enemies are `E` | combat data, enemy kinds by glyph, rebalanced maps | **Add**: `data/combat/demo_combat.tres`. **Change**: `data/world/demo_world.tres` (+ `combat`), `data/maps/world/*.tres` (kind glyphs, fewer enemies) |
| Saved data | none | none (runtime only) | none now. For Spec 013: enemy kinds and health per map are "map state"; player health and the generator state are runtime state |
| Translation keys | `ui.hud.turn`, `ui.demo.*`, `map.demo.*.name` | health, combat lines (including too far and blocked), kind names, auto-targeting state, new key help | **Add**: `ui.hud.health`, `ui.hud.attack_key`, `ui.hud.auto_target`, `ui.hud.on`, `ui.hud.off`, `combat.log.too_far`, `combat.log.blocked`, `combat.log.hit`, `combat.log.miss`, `combat.log.defeated`, `combat.log.player_defeated`, `combat.name.player`, `enemy.demo.raider.name`, `enemy.demo.brute.name`, `ui.demo.combat_keys`. **Change**: none (`ui.demo.keys` stays; the combat keys get their own line) |
| Input (`project.godot`) | six actions | eleven actions (six existing + five new) | **Add**: `attack_melee` (F), `fire` (E), `target_next` (Tab), `cancel` (Escape), `toggle_auto_target` (T); mouse left button handled by `WorldDemo`. `confirm` (Enter), added in US1, is removed again (2026-12-14) |

**Conflicts with the current design**: one, justified. `architecture.md` says the enemy rule is "one step toward a
target ... otherwise stay"; in a world with combat, an enemy next to the player attacks instead of staying. Worlds
without combat data keep the old rule, so the Spec 001 and Spec 002 behavior and tests are unchanged.

**`specs/architecture.md` update required**: yes:
- Layers diagram (combat classes, `Targeting`).
- A new section "Combat (Spec 003)": attacks as data, the shared attack rule, formulas, seeded rolls, defeat.
- "World engine (Spec 002)": enemy attack, removal of defeated enemies, no combat without combat data.
- "Map data format": enemy kind glyphs. "World data format": the combat resource.
- "Scenes" and the input path: new actions, the shared selection (mouse, Tab, auto-targeting), `Targeting`, enemy
  ids.

## Project Structure

### Documentation (this feature)

```text
specs/003-turn-based-combat/
├── plan.md                    # this file
├── research.md                # R1-R12
├── data-model.md              # combat data, state additions, attack and enemy turn
├── quickstart.md
├── contracts/
│   ├── combat-format.md       # combat resource fields and validation messages
│   ├── combat-engine.md       # WorldEngine.attack / targets, Combat, Targeting
│   └── input-and-hud.md       # actions, keys, mouse, HUD lines, new translation keys, demo data
├── checklists/requirements.md
├── tasks.md                   # /speckit-tasks
├── legacy-design.md
└── format-comparison.md
```

### Source Code (repository root)

```text
scripts/core/
├── attack_resource.gd         # new
├── combatant_resource.gd      # new
├── combat_resource.gd         # new
├── combat.gd                  # new (validated combat data and formulas)
├── combat_parser.gd           # new
├── combat_parse_result.gd     # new
├── attack_outcome.gd          # new
├── targeting.gd               # new (the selection, pure)
├── map_layout.gd, map_layout_parser.gd          # enemy glyphs
├── world_resource.gd, world_parser.gd, world.gd # combat reference and validation
├── map_state.gd, pursuer.gd, world_state.gd     # kinds, health, rng state, outcomes
└── world_engine.gd            # attack, enemy attack, defeat
scripts/nodes/
├── turn_input.gd              # new actions
├── world_demo.gd              # selection, mouse, HUD
└── map_view.gd                # kind colors, selection outline, cell_at
scenes/demo/world_demo.tscn    # HUD labels
data/combat/demo_combat.tres   # new
data/world/demo_world.tres, data/maps/world/*.tres  # changed
project.godot                  # five actions
translations/strings.csv       # new keys
tests/
├── core/
│   ├── combat_fixtures.gd     # new (builders; not a suite)
│   ├── combat_parser_test.gd, combat_parser_attack_test.gd  # new (one test per message)
│   ├── combat_test.gd         # new (formulas, line of fire, seeded rolls)
│   ├── world_combat_state_test.gd   # new (parsing with combat, state fields)
│   ├── world_combat_test.gd   # new (player melee, refusals, removal)
│   ├── world_enemy_attack_test.gd   # new (enemy attacks, defeat, reset, pursuit with health)
│   ├── world_ranged_test.gd   # new (ranged attacks, too far / blocked, targets)
│   ├── world_enemy_id_test.gd # new (stable ids and the three queries)
│   ├── targeting_test.gd, targeting_select_test.gd  # new (keys; Tab, clicks, keep_only)
│   ├── world_combat_replay_test.gd  # new (SC-004 / SC-005)
│   ├── world_combat_data_test.gd    # new (SC-002: every documented value reaches the rules)
│   └── map_layout_parser_test.gd    # + glyph cases
├── data/demo_world_test.gd    # + combat data checks
└── scenes/
    ├── world_demo_combat_test.gd     # new (HUD, combat lines, defeat, invalid combat data)
    ├── world_demo_targeting_test.gd  # new (selection by click and keys, outline, F on the selection)
    └── world_demo_ranged_test.gd     # new (E on the selection, too far, blocked, auto-targeting E)
specs/architecture.md          # updated
```

**Structure Decision**: rules and the input-mode logic in `scripts/core/` (pure, tested first); the node scripts only
translate events and draw. Test suites split by topic from the start (gdlint allows at most 20 public methods per
file, lesson of Spec 002).

## Complexity Tracking

No constitution violation.
