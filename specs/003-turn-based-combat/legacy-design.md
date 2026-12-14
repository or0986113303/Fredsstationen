# Turn-Based Combat (legacy design format)

- Date: 2026-12-13, revised 2026-12-14 (owner change after the User Story 2 playtest)
- Branch: `003-turn-based-combat`
- Status: Implemented (2026-12-14; User Stories 1-3 playtested by the owner)

> Required for every feature (Constitution "Dual Design Documents"). Written from the spec on its own, without
> copying from `plan.md`, so `format-comparison.md` can compare the two. Spec Kit artifacts remain authoritative for
> implementation.

## Background and Goals

Spec 002's demo showed that without combat two or three enemies corner the player. This feature lets the player
fight back: the player selects an enemy (mouse, a cycle key, or the attack key itself with auto-targeting on) and
attacks it with the melee key or the ranged key; enemies hit back, health, defeat and restart. Hits and damage are random but repeatable. The
owner asked that attacking be separate from moving, so that normal attacks and later skills share one path.

Pillars: 1 (every step is a decision: attacking costs a turn and may miss), 2 (each small map is a combat space),
3 (enemy health and defeat are per-map state, the base of respawn later). Reference: Stoneshard's hit chance and
damage ranges.

## Requirements and Constraints

- Functional:
  - player and enemies have health and combat values from data files;
  - one selected enemy (click, cycle key, or with auto-targeting on the attack key with nothing selected), outlined
    and followed as it moves until it is defeated, the player leaves the map, cancels or restarts;
  - melee key and ranged key attack the selected enemy; one it cannot reach (too far, wall in the way) still costs
    the turn and the HUD says why (2026-12-14 change; before: "attack key + direction" and "click shoots");
  - an attack rolls hit or miss, then damage within a range reduced by defense, at least 1;
  - enemies next to the player attack instead of moving; enemies at zero health disappear;
  - the player at zero health is defeated; only restart works; restart restores everything;
  - HUD shows health and what happened in the last turn;
  - invalid combat data shows the data error with every problem named;
  - the demo is rebalanced.
- Non-functional: a turn with attacks resolves instantly (a handful of enemies per map); the same data and actions
  always give the same rolls.
- Constraints: rules in `scripts/core/` without nodes; values in `data/`; seeded randomness only; text by
  translation key; Spec 001 and Spec 002 tests unchanged; no plugin.

## Options

Attacks:

| Option | Approach | Pros | Cons |
| --- | --- | --- | --- |
| A | One generic "use attack X on cell Y" rule; melee and ranged are two data entries | skills later are just more entries; one place for formulas, outcomes and HUD text | the input layer must choose the attack and the target |
| B | Separate rules for melee (direction) and ranged (target) | each rule simple | every skill adds a rule; formulas duplicated |
| C | Bump to attack (moving into an enemy attacks) | fewest keys, roguelike habit | rejected by the owner: ties attacking to moving and complicates skills |

**Choice**: Option A, because the owner wants skills and normal attacks to share one path.

Choosing the target (added 2026-12-14):

| Option | Approach | Pros | Cons |
| --- | --- | --- | --- |
| A | One selection shared by all attacks, kept on the enemy across turns (each enemy gets a fixed number) | one habit for melee and ranged; repeated attacks need one key; later skills use the same selection | enemies need an identity; the input layer must follow it |
| B | Selection by map cell, cleared after every turn | no identity needed | the player re-selects every turn, since enemies move |
| C | Keep "attack key + direction" for melee and "click shoots" for ranged | already built | rejected by the owner after the playtest: two different habits |

**Choice**: Option A (owner decision).

Randomness:

| Option | Approach | Pros | Cons |
| --- | --- | --- | --- |
| A | Seeded generator whose state is part of the world state | restart and replay repeat; comparable states | the state must be carried and copied |
| B | Generator owned by the engine, reseeded on restart | simple | a state copy does not capture it; replays harder to check |

**Choice**: Option A.

Where combat values live:

| Option | Approach | Pros | Cons |
| --- | --- | --- | --- |
| A | One combat data file per world (player, enemy kinds, attacks, hit bounds, seed); kinds marked by a letter in the map rows | one place to tune; maps stay readable | map parser must know the letters |
| B | Values per enemy in the map files | per-enemy variety | duplicated values, hard to tune |

**Choice**: Option A. A world without combat data keeps the old rules (so older tests stay valid).

## Design

### Component diagram

```mermaid
flowchart TB
  subgraph data["data/"]
    CD["combat/demo_combat.tres"]:::new
    WD["world/demo_world.tres"]:::changed
    MD["maps/world/*.tres (kind letters)"]:::changed
  end
  subgraph core["scripts/core"]
    CP["Combat parser"]:::new --> C["Combat (formulas, range, line of fire)"]:::new
    WP["WorldParser"]:::changed --> CP
    WE["WorldEngine (attack, enemy attack, defeat)"]:::changed --> C
    WE --> WS["WorldState (health, generator, last outcomes)"]:::changed
    T["Selection (enemy number, auto-targeting switch)"]:::new
  end
  subgraph nodes["scenes/demo + scripts/nodes"]
    D["WorldDemo (keys, mouse, HUD)"]:::changed --> T
    D --> V["MapView (kind colors, selection outline)"]:::changed
  end
  WD --> CD
  CD --> CP
  D -- "move / wait / attack / restart" --> WE
  WE -- "state_changed" --> D
  classDef new fill:#1b5e20,stroke:#66bb6a,color:#fff
  classDef changed fill:#0d47a1,stroke:#42a5f5,color:#fff
```

### Flow diagram

```mermaid
flowchart TD
  K["Key or click"] --> M{"Action"}
  M -- "click / Tab / Esc / T" --> S["change the selection or the switch: no turn"]
  M -- "F or E, nothing selected" --> AS["auto-targeting on: select the nearest reachable enemy; no turn"]
  M -- "F or E, an enemy selected" --> A
  M -- "move / wait" --> MV["move or wait (Spec 002)"]
  A["attack(id, cell of the selected enemy)"] --> V{"defeated? enemy there?"}
  V -- no --> R["refused: no turn"]
  V -- yes --> RE{"in range? line clear?"}
  RE -- no --> TF["too far / blocked: no roll"] --> T
  RE -- yes --> H["roll hit; on hit roll damage - defense, min 1"]
  H --> E["enemy at 0: removed"]
  E --> T
  MV --> T["enemies of the current map: adjacent attack, others step; other maps walk home"]
  T --> P{"player at 0?"}
  P -- yes --> D["defeated: rest of the turn skipped"]
  P -- no --> AR["arrivals (Spec 002)"]
  D --> END["turn + 1, redraw HUD; drop the selection if its enemy is gone"]
  AR --> END
```

### Class diagram (inheritance and dependencies)

```mermaid
classDiagram
  class Resource
  Resource <|-- AttackData
  Resource <|-- CombatantData
  Resource <|-- CombatData
  CombatData *-- CombatantData : player, enemy kinds
  CombatantData *-- AttackData : attacks
  WorldResource --> CombatData : combat (optional)
  class Combat {
    hit_chance(attack, target)
    resolve(attack, target, rng)
    line_clear(layout, from, to)
  }
  Combat ..> CombatData : built from
  WorldEngine --> Combat
  WorldEngine --> WorldState
  WorldState *-- MapState : kinds, health, numbers
  WorldState *-- Pursuer : kind, health, number
  WorldEngine ..> AttackOutcome : records
  WorldDemo ..> Targeting : uses
  WorldDemo ..> WorldEngine : calls
```

### Data and saves

- New: a combat data file (player values, enemy kinds with a map letter, attacks with range, accuracy and damage
  range, hit chance bounds, seed). The world file points to it; maps use letters for kinds.
- State: player health, enemy kind, health and a fixed number per enemy (also on pursuers in transit), generator
  state, outcomes of the last turn. The selection and the auto-targeting switch are player input state, not world
  state. Not saved yet; for the save spec: enemies' health per map belongs to the map state, the player's
  health and the generator to the runtime state.
- Missing combat data: no combat (old rules). Invalid combat data: the data error screen with every problem logged.

## Impact on Existing Code

- World data and parsers: optional combat reference, kind letters in map rows (default `E` keeps old maps valid).
- Engine: attack entry point, enemy attack in the chase, removal of defeated enemies, defeat state; refusals while
  defeated.
- State classes: health, kinds, generator state, outcomes in copy and comparison.
- Demo: new keys, mouse selection, HUD lines, colors per kind, selection outline; rebalanced maps.
- No existing test changes; the single-map demo keeps its rules.

## Test Plan

- GdUnit4 unit tests (`scripts/core/`): data validation (each message); hit chance bounds; damage at least 1; no
  damage roll on a miss; same seed same rolls; range and line of fire; melee and ranged attacks and their refusals;
  moving into an enemy still refused; enemy attack instead of a step; removal; defeat stops the turn and refuses
  actions; restart restores; pursuit keeps health; enemies keep their number; attacks out of reach cost the turn;
  the selection for every key and click sequence; a 200-action replay with many attacks run twice.
- Headless scene tests: HUD health and combat line (both languages), click selects and outlines, F / E attack the
  selection, the outline follows the enemy, auto-targeting label, defeat message, invalid combat data shows the
  error.
- Playtest (supplement only): balance of the demo (clear a map with care, lose with carelessness), readability of
  colors and marker.

## Open Items

- Final numbers of the demo after the playtest.
- Decided (2026-12-13): `zh_TW` text of the new keys, confirmed by the owner and recorded in
  `translations/drafts/spec-003-combat.md` ("HP" kept in Latin letters; the `zh_TW` name of `Brute` per
  `translations/glossary.md`).
- Whether enemies should block the line of fire (not now; field of view is Spec 004).
- Decided (2026-12-14): `zh_TW` text of the 2026-12-14 keys (too far, blocked, the changed combat key help),
  confirmed by the owner and recorded in `translations/drafts/spec-003-combat.md` ("Change of 2026-12-14").

## Decision Log

Where the implementation differs from this design, and why.

- 2026-12-13, T020: `tests/data/demo_world_test.gd` asserted 3 to 4 enemy starts per demo map (Spec 002 demo data);
  the rebalance of research.md R11 makes it 2 to 3. This is a test of the shipped demo data, not of the rules
  (research.md R8 keeps the rule suites unchanged); the assertion follows the data change the spec asks for.
- 2026-12-13, T016: the English text of `combat.log.hit` and `combat.log.miss` is in the past tense
  ("{attacker} hit {target} ...", "{attacker} missed {target}.") so it reads correctly with "You" as attacker or
  target; the `zh_TW` text confirmed by the owner is unchanged.
- 2026-12-13, T017: `WorldEngine.wait()` returns a bool (false while defeated) instead of nothing; Spec 001 and
  Spec 002 callers ignore the value. `WorldState.has_combat` was added so `is_defeated()` needs no world.
- 2026-12-14, T025: no engine change. T017 already wrote `targets` with its ordering and the line of fire for a
  range above 1 (one `_is_target` check shared by `attack` and `targets`), so `tests/core/world_ranged_test.gd`
  passed when written; the test-first order was kept for T023 and T024, which failed first.
- 2026-12-14, T026: the data-model table did not cover a click while waiting for a melee direction; a click on a
  target then shoots and leaves `MELEE_DIRECTION` (`Targeting.click` calls `clear()`). `cancel` in `AUTO_MARKED`
  also clears `Targeting.marked`, so the marker disappears.
- 2026-12-14, T027: a left click is kept until `_process` and applied only when no key action came in the same
  frame (one action per frame, as `TurnInput`). `MapView.marked` is a public read-only field so scene tests can see
  the marker; the `show_state` argument is named `marked_cell`.
- 2026-12-14, T030, T034-T038 (owner change of the input, spec "Session 2026-12-14"): suites written on this branch
  for the first input were rewritten or removed because the rule or input they checked changed: in
  `tests/core/world_combat_test.gd` and `tests/core/world_ranged_test.gd` the "out of range / behind a wall is
  refused" cases became "uses the turn without a roll" cases (research.md R14); `tests/core/targeting_test.gd`,
  the melee path of `tests/scenes/world_demo_combat_test.gd` and `tests/scenes/world_demo_targeting_test.gd` were
  rewritten for the selection; `tests/core/targeting_auto_test.gd` was deleted and replaced by
  `tests/core/targeting_select_test.gd` (its modes no longer exist; the switch and the clicks are tested again
  there). None of these suites exists on `develop`, so the assertion report is unchanged.
- 2026-12-14, T040: `WorldDemo.handle_click` ignores clicks in a world without combat (there is nothing to attack, and
  `enemy_ids` is empty there, so a selection would be dropped after the next turn anyway). A pending click is kept
  with its own flag, because a click outside the map, `(-1, -1)`, now clears the selection. The combat key help
  label holds its translation key and is translated when drawn, so the scene test compares
  `TranslationServer.translate(label.text)`.
- 2026-12-14, T043/T044: `tests/scenes/world_demo_ranged_test.gd` passed when it was written, because T040 already
  routes E through the same selection as F; T044 needed no change in `scripts/nodes/world_demo.gd`.
- 2026-12-14, T046-T048: `tests/core/world_combat_replay_test.gd` (a seeded 200-action replay through `Targeting` on
  an arena built in the test, the player's health raised to 2000 so no defeat cuts the run short) and
  `tests/core/world_combat_data_test.gd` passed when they were written: the rules read every value from the
  resources since Phase 2, so T048 needed no code change. The first run of the replay had 91 player attacks
  (12 melee and 36 ranged rolled, 33 too far, 10 blocked) and 7 of 9 enemies defeated, well above the asserted
  minimums. The owner's playtest of User Story 3 (2026-12-14) accepted the balance as it is: the demo keeps the
  values of research.md R11, with no tuning (SC-003).
