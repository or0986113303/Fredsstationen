# Contract: Behavior Data Format

Extends [005-field-of-view/contracts/vision-format.md](../../005-field-of-view/contracts/vision-format.md) and
[003-turn-based-combat/contracts/combat-format.md](../../003-turn-based-combat/contracts/combat-format.md).
Decisions: [research.md](../research.md) R10, R11.

## Fields

```text
WorldResource
  vision: VisionResource                 # required when behavior is given (Spec 005)
  behavior: BehaviorResource             # optional; null = built-in: high initiative, never flees, radius 0
    rng_seed: int = 0                    # any signed 64-bit value
    wander_radius: int = 0               # 0..40 (walking distance from home)
    pause_min: int = 0                   # 0..20
    pause_max: int = 0                   # 0..20, >= pause_min
    default_personality: StringName      # id of one of personalities
    default_initiative: StringName       # high | medium | low
    personalities[]: PersonalityResource
      id: StringName                     # non-empty, unique
      flee: StringName = &"never"        # never | wounded | on_sight
      wounded_threshold: int = 0         # 1..99 (percent of maximum health) when flee is wounded
  combat: CombatResource                 # optional (Spec 003)
    enemy_kinds[]: CombatantResource
      personality: StringName = &""      # empty = default_personality; requires behavior
      initiative: StringName = &""       # empty = default_initiative; requires behavior
```

40 is `MapLayoutParser.MAX_WIDTH`. A world without combat data uses the defaults for every enemy.

## Validation messages

English, every problem reported, the world not built when any is found. Produced by `BehaviorParser` and reported by
`WorldParser` after the vision messages, each prefixed with `behavior: ` (B12 to B14 name the kind like the combat
messages: `enemy kind '<id>'` or `enemy kind <index>`).

| # | Condition | Message |
| --- | --- | --- |
| B1 | `behavior` given, `vision` null | `the world has behavior data but no vision data` |
| B2 | `wander_radius` outside 0..40 | `wander radius <n> is outside 0..40` |
| B3 | `pause_min` outside 0..20 | `pause minimum <n> is outside 0..20` |
| B4 | `pause_max` outside 0..20 | `pause maximum <n> is outside 0..20` |
| B5 | `pause_min > pause_max` | `pause minimum <a> is above the maximum <b>` |
| B6 | a personality with an empty id (or an empty slot) | `personality <index> has no id` |
| B7 | two personalities with one id | `personality id '<id>' is used by personalities <i> and <j>` |
| B8 | `flee` not one of the three values | `personality '<id>': flee rule '<value>' is not never, wounded or on_sight` |
| B9 | `flee` is `wounded`, threshold outside 1..99 | `personality '<id>': wounded threshold <n> is outside 1..99` |
| B10 | `default_personality` empty or not an id | `default personality '<value>' is not a personality id` |
| B11 | `default_initiative` not one of the three values (empty included) | `default initiative '<value>' is not high, medium or low` |
| B12 | a kind's `personality` not empty and not an id | `<kind>: personality '<value>' is not a personality id` |
| B13 | a kind's `initiative` not empty and not one of the three values | `<kind>: initiative '<value>' is not high, medium or low` |
| B14 | `behavior` null and a kind's `personality` or `initiative` not empty | `<kind>: names a personality or an initiative, but the world has no behavior data` |

B1 does not stop the validation: the rest of the behavior data is checked and every other problem is reported with
it (FR-008, design review C01). B14 is reported once per kind.
`rng_seed` has no message (every value is valid; left out of the file it is 0).

## Demo data

`data/world/demo_world.tres` gets a `BehaviorResource` sub-resource:

| Field | Value |
| --- | --- |
| `rng_seed` | 20261215 |
| `wander_radius` | 4 |
| `pause_min`, `pause_max` | 1, 3 |
| `personalities` | `steadfast` (never), `cautious` (wounded, 40), `timid` (on_sight) |
| `default_personality`, `default_initiative` | `steadfast`, `high` |

`data/combat/demo_combat.tres`:

| Kind | Glyph | Initiative | Personality | Note |
| --- | --- | --- | --- | --- |
| `raider` | E | high | cautious | flees at 40 % health |
| `brute` | B | low | steadfast | stays home, fights when attacked |
| `scavenger` (new) | S | medium | timid | wanders, flees on sight once attacked; name key `enemy.demo.scavenger.name` |

Values are tuned by playtest in the data (constitution "Feel and balance are not fixed in specs").
