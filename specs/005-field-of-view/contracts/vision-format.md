# Contract: Vision Data Format

Extends [002-linked-maps/contracts/world-format.md](../../002-linked-maps/contracts/world-format.md) and
[003-turn-based-combat/contracts/combat-format.md](../../003-turn-based-combat/contracts/combat-format.md).
Decisions: [research.md](../research.md) R4, R5.

## Fields

```text
WorldResource
  vision: VisionResource            # optional; null = no field of view (Spec 003 rules)
    player_sight_range: int = 8     # 1..40
    enemy_sight_range: int = 6      # 1..40, default for kinds with sight_range 0 and for worlds without combat
  combat: CombatResource            # optional (Spec 003)
    enemy_kinds[]: CombatantResource
      sight_range: int = 0          # 0 = enemy_sight_range, otherwise 1..40; ignored without vision
```

40 is `MapLayoutParser.MAX_WIDTH`, a fixed bound independent of the loaded maps (spec FR-009).

## Validation messages

English, every problem reported, the world not built when any is found (same flow as the existing messages). Added
to `WorldParser.parse` after the pursuit distance message:

| # | Condition | Message |
| --- | --- | --- |
| V1 | `player_sight_range` outside 1..40 | `vision: player sight range <n> is outside 1..40` |
| V2 | `enemy_sight_range` outside 1..40 | `vision: enemy sight range <n> is outside 1..40` |

Added to `CombatParser` per enemy kind, after the kind's other value messages (reported as `combat: ...` by
`WorldParser`, like every combat message):

| # | Condition | Message |
| --- | --- | --- |
| V3 | enemy kind `sight_range` below 0 or above 40 | `<kind>: sight range <n> is outside 0..40 (0 uses the world's enemy sight range)` |

`<kind>` is `enemy kind '<id>'` or `enemy kind <index>` as in the existing combat messages. The player's
`sight_range` is not checked (not used). V3 is checked whether or not the world has vision data, so a kind's value
is valid before vision is switched on.

## Demo data

`data/world/demo_world.tres` gets a `VisionResource` (sub-resource) with `player_sight_range = 8` and
`enemy_sight_range = 6` (lowered to 4 after the owner's playtest on 2026-12-15; legacy-design.md "Decision Log");
`data/combat/demo_combat.tres` keeps `sight_range = 0` on both kinds until the owner's
playtest asks for different values (SC-002; values are tuned in data, constitution "Feel and balance are not fixed
in specs").
