# Implementation Plan: Enemy AI

**Branch**: `006-enemy-ai` | **Date**: 2026-12-15 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/006-enemy-ai/spec.md`

**Note**: This template is filled in by the `/speckit-plan` command; its definition describes the execution workflow.
It is the Fredsstationen override of the Spec Kit 1.5.0 built-in plan template (ported from fin_chart's override:
Design Delta and the project defaults). Merge upstream changes by hand after a Spec Kit upgrade.

## Summary

Enemies of the world engine get pathfinding, wandering, initiative and personalities, all in pure GDScript under
`scripts/core/` (no plugin; LimboAI evaluated and not adopted, research.md R1):
- **Shortest ways** (`PathStep`): every enemy step toward a goal is the first step of a breadth-first shortest way,
  with a tie-break that starts with the old greedy step, so open-floor behavior is unchanged and enemies now walk
  around walls (R2, R3). One distance field from the player per turn serves chasing and fleeing (R4).
- **Wandering**: high and medium initiative enemies without a target pick random cells within a walking radius of
  home and pause there, using a second seeded generator separate from combat (R6, R7).
- **Initiative** (high, medium, low per enemy kind): high is hostile from the start; medium and low are peaceful
  until a rolled player attack hits or misses them; peaceful enemies ignore the player (R8).
- **Personality** (never, wounded with a threshold, on sight per enemy kind): a hostile flee-minded enemy that sees
  the player steps away along floor distance, attacks when cornered next to the player, never keeps a last known cell
  and never pursues (R5, R9).
- **Data**: an optional `BehaviorResource` on the world and `personality` / `initiative` on enemy kinds, validated
  with messages B1 to B14; without behavior data every enemy is high initiative and never flees (R10, R11).
- **Demo**: three personalities, a third enemy kind (`scavenger`, medium, timid), peaceful enemies drawn smaller
  (R14).

**Game Design Pillar(s)**:
- 1. Every step is a decision: walls no longer stop enemies, peaceful enemies make attacking a choice, wounded and
  timid enemies change whether a chase is worth it.
- 2. The world is made of small maps: each map's layout shapes how its enemies move and wander.

## Technical Context

**Language/Version**: GDScript, Godot 4.7.2

**Primary Dependencies**: Godot engine only; GdUnit4 (already in `addons/`) for tests. No new plugin (R1).

**Storage**: new `BehaviorResource` and `PersonalityResource` (sub-resources in `data/world/demo_world.tres`); new
fields `personality`, `initiative` on `CombatantResource`; a third enemy kind in `data/combat/demo_combat.tres`; two
map edits. No saves (Spec 014); new `MapState` lists are "map state", the behavior generator state is runtime state.

**Testing**: GdUnit4 headless (`tests/core/`, `tests/data/`, `tests/scenes/`); the checks listed in `CLAUDE.md`
(`py -3.15 tools/check.py`)

**Target Platform**: Windows desktop

**Project Type**: game (Godot, single project)

**Performance Goals**: SC-004: on a 40 x 22 map with walls and 12 enemies (wandering, chasing, fleeing), the median of
100 `wait()` turns after 10 warm-up turns is under 5 ms headless, locally and in the GitHub check (R15).

**Constraints**:
- Deterministic: wander picks and pauses from the behavior generator (seed in data, state in `WorldState`), separate
  from the combat generator; the order of combat rolls is unchanged for the same enemy decisions.
- Worlds without behavior data behave as Spec 005 with shortest ways; the Spec 001 demo (`TurnEngine`, `EnemyStep`)
  is untouched.
- Placeholder visuals (colored squares; peaceful enemies smaller).

**Scale/Scope**:
- 7 new core classes (`PathStep`, `EnemyTurn`, `EnemyBehavior`, `BehaviorParser` with `BehaviorParseResult`,
  `BehaviorResource`, `PersonalityResource`); changed: `WorldResource`, `CombatantResource`, `WorldParser`, `World`,
  `MapState`, `Pursuer`, `WorldState`, `WorldEngine`.
- Changed node scripts: `MapView`, `WorldDemo`; no scene change except the `kind_colors` default.
- Changed data: `demo_world.tres`, `demo_combat.tres`, `woods.tres`, `marsh.tres`; one translation key.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Status |
| --- | --- | --- |
| I. Design First | Spec exists on branch `NNN-slug` (created from an up-to-date `develop`) and names its pillar(s); Design Delta below is complete; design confirmed by the owner before implementation | pass so far: branch `006-enemy-ai` created by the git extension from `develop` at `d7e6e50`; pillars 1 and 2; expectations review closed in round 5 with no open id (C01-C13 accepted); R13 test changes approved by the owner on 2026-12-15; `speckit-analyze` findings fixed (F1, C1, C2, I1); design review closed in round 3 with no open id (C01-C04 accepted); Design Delta below; design confirmed by the owner on 2026-12-15 |
| II. Testability First | Rules live in pure GDScript under `scripts/core/`; every requirement, scenario and success criterion has a planned automated test (GdUnit4 unit or headless scene test); node scripts stay thin; what cannot be automated is listed with the reason; tooling changes in `tools/` have `unittest` tests with fakes; playtests only supplement | pass: `PathStep`, `EnemyBehavior`, `BehaviorParser` are static and pure, `EnemyTurn` works on `WorldState` only; suites per topic in research.md R16 and quickstart.md. Not automatable: SC-005 (the owner sees the behaviors in a playtest, a judgment of play) and the look of the smaller peaceful squares |
| III. Never Weaken Checks | No planned test removal, assertion loosening, lint relaxation, language-check widening or hook bypass | pass: the step rule changes by spec, so the assertions listed in research.md R13 (two tests and one test model) change in their own task, approved by the owner on 2026-12-15; any further changed assertion found by the full run is brought to the owner first. No test is removed or skipped; new optional arguments have defaults |
| IV. Minimal Plugins | Core systems are our own; each new plugin is peripheral, supports Godot 4.7.x, has a redistributable licence and a stated reason | N/A: no new plugin; LimboAI evaluated and not adopted (R1), recorded in `docs/TOOLS.md` |
| V. Data-Driven, Reproducible | No hard-coded game values (data in `data/`); systems talk through signals; randomness uses a seeded RNG; save data assigned to its layer | pass: initiative, personalities, thresholds, wander radius, pauses and the seed are data; bounds 40 and 20 are format limits; the built-in defaults (high, never, radius 0) reproduce Spec 005 and are not tuning values. `state_changed` stays the only signal. Randomness: the seeded behavior generator. Saves: new lists are "map state", `behavior_rng_state` runtime state |
| VI. English Files, Keyed Text | All new files English; player-facing text by key with CSV rows in `translations/`; no CJK outside `translations/` | pass: one new key `enemy.demo.scavenger.name` with `zh_TW` (confirmed by the owner before implementation) and `en` rows; data errors are English messages |

Re-check after Phase 1: unchanged. The design adds no plugin, no hard-coded game value and no node dependency in
`scripts/core/`.

## Design Delta

Test cleanup addendum: in the Spec 001 TurnEngine test, retain the snapshot callback in a local
Callable and disconnect it immediately after the synchronous move, before assertions. The test still
observes every emission during the move. No production, scene, data or save changes for this fix.

*GATE: Required. Compare this plan with the current design before Phase 0 and update after Phase 1.*

**Compared documents**: `specs/architecture.md`; `specs/005-field-of-view/` (`data-model.md`,
`contracts/vision-engine.md`, `contracts/vision-format.md`, `contracts/view-and-input.md`, `research.md` R6, R7);
`specs/003-turn-based-combat/` (`data-model.md`, `contracts/combat-engine.md`, `contracts/combat-format.md`);
`specs/002-linked-maps/` (`data-model.md`, `contracts/world-engine.md`); `specs/001-grid-turn-movement/research.md` R3

| Area | Current design | This plan | Implementation impact |
| --- | --- | --- | --- |
| Systems (`scripts/core/`) | Greedy step (`EnemyStep`) for chase, last known cell and home; every enemy hostile; the perception rule in `WorldEngine._chase`, `_wander`, `_walk_home` | Shortest-way steps; modes wandering / chasing / searching / fleeing per action; hostility from initiative and provocation; personalities; wandering with a seeded generator; departure check and pursuit only for hostile, not flee-minded enemies | **Add**: `path_step.gd` (`PathStep`), `enemy_turn.gd` (`EnemyTurn`), `enemy_behavior.gd` (`EnemyBehavior`), `behavior_parser.gd` (`BehaviorParser`), `behavior_parse_result.gd`, `behavior_resource.gd`, `personality_resource.gd`. **Change**: `WorldResource` (+ `behavior`), `CombatantResource` (+ `personality`, `initiative`), `WorldParser` (calls `BehaviorParser`; B1-B14), `World` (+ `has_behavior`, `behavior`), `MapState` (+ `hostile`, `modes`, `wander_cells`, `pauses`), `Pursuer` (+ `hostile`, `mode`), `WorldState` (+ `behavior_rng_state`, hostility at start), `WorldEngine` (delegates enemy actions, departure and pursuit checks to `EnemyTurn`; provocation in `_strike_enemy`; second generator; `enemy_hostile`, `enemy_mode`). **Unchanged**: `EnemyStep`, `TurnEngine`, `GameState`, `Vision`, `Combat`, `Targeting` |
| Scenes and nodes | `MapView` draws enemies by kind color; `WorldDemo` passes kinds, selection and cell states | Peaceful enemies drawn smaller; third kind color | **Change**: `map_view.gd` (+ `hostile` argument, `peaceful_inset`, `enemy_peaceful`, third `kind_colors` entry), `world_demo.gd` (passes `hostile`). **Unchanged**: every `.tscn` (except an inherited export default), `TurnInput`, `GridDemo` |
| Flows and signals | Player action, then every map's enemies (chase on the current map, walk home elsewhere), arrivals, `state_changed` | Same order; every enemy goes through `EnemyTurn.act`; provocation inside the player's attack | no new signal |
| Data files (`data/`) | world with combat and vision data; two enemy kinds | + behavior data, third kind, two `S` cells | **Change**: `data/world/demo_world.tres` (+ `BehaviorResource` with three personalities), `data/combat/demo_combat.tres` (+ `initiative`, `personality` on kinds, + `scavenger`), `data/maps/world/woods.tres`, `marsh.tres` (+ `S`) |
| Saved data | none | none (runtime only) | none now. For Spec 014: `hostile`, `modes`, `wander_cells`, `pauses` and the pursuer fields are "map state"; `behavior_rng_state` runtime state |
| Translation keys | Spec 003 keys | + `enemy.demo.scavenger.name` | `translations/` CSV: one row (`zh_TW` confirmed by the owner, `en`) |
| Input (`project.godot`) | eleven actions | unchanged | none |

**Conflicts with the current design**: three, all decided by the spec.
- `architecture.md` "Turn engine" and "World engine": "No pathfinding: enemies stop behind walls (pathfinding is Spec
  006)" and the greedy step for chasing and walking home. Replaced in the world engine by shortest-way steps; the
  Spec 001 `TurnEngine` keeps the greedy step. Consequence: the existing assertions of research.md R13 change, with
  the owner's approval.
- "Field of view" perception: every enemy that sees the player chases and records it. Now only hostile, not
  flee-minded enemies do; peaceful enemies ignore the player, flee-minded ones flee (spec US3, US4).
- "Pursuit": enemies with a last known cell pursue. Now also hostile and not flee-minded (a flee-minded enemy has no
  last known cell anyway; peaceful ones never get one).

**`specs/architecture.md` update required**: yes:
- Layers diagram (`PathStep`, `EnemyTurn`, `EnemyBehavior`, `BehaviorParser`, `BehaviorResource`).
- "Turn engine (Spec 001)": the greedy step is the Spec 001 demo's rule only.
- "World engine": shortest-way steps; a new section "Enemy behavior (Spec 006)" (modes, initiative and hostility,
  personality and flee-mindedness, wandering, the behavior generator, provocation, departure and pursuit changes).
- "Field of view": perception applies to hostile enemies.
- "Combat data format": `personality`, `initiative`; a new "Behavior data format" paragraph.
- "Scenes": peaceful enemies drawn smaller. "Saved data": the new lists and generator.
- `docs/TOOLS.md`: LimboAI "evaluated, not adopted in Spec 006" with the reason of R1.

## Project Structure

### Documentation (this feature)

```text
specs/006-enemy-ai/
├── plan.md                    # this file
├── research.md                # R1-R16
├── data-model.md              # resources, EnemyBehavior, PathStep, EnemyTurn, state additions, state diagram
├── quickstart.md
├── contracts/
│   ├── behavior-format.md     # data fields, messages B1-B14, demo data
│   ├── behavior-engine.md     # PathStep, turn flow, EnemyTurn, provocation, pursuit, queries
│   └── view.md                # MapView peaceful drawing, WorldDemo, translation key
├── checklists/requirements.md
├── tasks.md                   # /speckit-tasks
├── legacy-design.md
└── format-comparison.md
```

### Source Code (repository root)

```text
scripts/core/
├── path_step.gd               # new (shortest ways, flee step, cells within)
├── enemy_behavior.gd          # new (parsed initiative and personality, modes)
├── enemy_turn.gd              # new (one enemy action, departure, provocation)
├── behavior_parser.gd, behavior_parse_result.gd   # new (B1-B14)
├── behavior_resource.gd, personality_resource.gd  # new (data format)
├── world_resource.gd          # + behavior
├── combatant_resource.gd      # + personality, initiative
├── world_parser.gd, world.gd  # behavior parsing and fields
├── map_state.gd, pursuer.gd, world_state.gd       # hostility, modes, wander progress, generator state
└── world_engine.gd            # delegates to EnemyTurn, provocation, second generator, queries
scripts/nodes/
├── map_view.gd                # peaceful drawing
└── world_demo.gd              # passes hostility
data/world/demo_world.tres, data/combat/demo_combat.tres, data/maps/world/woods.tres, marsh.tres
translations/                  # + enemy.demo.scavenger.name
tests/
├── core/
│   ├── behavior_fixtures.gd   # new (builders; not a suite)
│   ├── path_step_test.gd, path_step_exhaustive_test.gd
│   ├── behavior_parser_test.gd, world_behavior_data_test.gd
│   ├── world_wander_test.gd, world_initiative_test.gd, world_flee_test.gd
│   ├── world_path_chase_test.gd, world_behavior_pursuit_test.gd, world_behavior_state_test.gd
│   ├── world_behavior_replay_test.gd, world_behavior_performance_test.gd
│   └── (changed, R13) world_walk_home_test.gd, world_perception_test.gd, world_vision_replay_test.gd
├── data/demo_world_test.gd    # + behavior data checks
└── scenes/world_demo_behavior_test.gd             # new (peaceful drawing)
specs/architecture.md, docs/TOOLS.md               # updated
```

**Structure Decision**: rules in `scripts/core/` (pure, tested first); `EnemyTurn` keeps `WorldEngine` below the
lint limits (public methods, file length); `MapView` only maps hostility to an inset.

## Complexity Tracking

No constitution violation. The R13 assertion changes follow a specified behavior change and wait for the owner's
approval (Principle III).
