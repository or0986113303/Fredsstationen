# Contract: Combat Data Format

A `CombatResource` (`.tres`) referenced by `WorldResource.combat`. Fields: [data-model.md](../data-model.md)
"Data definitions". Example: `data/combat/demo_combat.tres`.

## Validation

`CombatParser.parse(resource: CombatResource) -> CombatParseResult` checks in this order and collects every problem;
`combat` is null when `errors` is not empty. `WorldParser` adds each message to the world errors as
`"combat: <message>"`, so the demo shows the data error (`ui.demo.map_error`) and logs every message with
`push_error("World data: combat: ...")`.

Placeholders: `<who>` is `player` or `enemy kind '<id>'` (`enemy kind <index>` when the id is empty); `<attack>` is
`attack '<id>'` (`attack <index>` when the id is empty).

| Order | Condition | Message |
| --- | --- | --- |
| 1 | `hit_chance_min` outside 0..100 | `hit chance minimum <n> is outside 0..100` |
| 2 | `hit_chance_max` outside 0..100 | `hit chance maximum <n> is outside 0..100` |
| 3 | `hit_chance_min > hit_chance_max` | `hit chance minimum <min> is above the maximum <max>` |
| 4 | `player` is null | `there is no player` |
| 5 | `enemy_kinds` is empty | `there are no enemy kinds` |
| 6 | per combatant (player first, then kinds in order): `max_health < 1` | `<who>: maximum health <n> is below 1` |
| 7 | `defense < 0` | `<who>: defense <n> is negative` |
| 8 | `evasion` outside 0..100 | `<who>: evasion <n> is outside 0..100` |
| 9 | `name_key` empty | `<who>: has no name key` |
| 10 | `attacks` empty | `<who>: has no attacks` |
| 11 | per attack: `id` empty | `<who>: attack <index> has no id` |
| 12 | `id` used twice in one combatant | `<who>: attack id '<id>' is used twice` |
| 13 | `max_range < 1` | `<who>: <attack>: range <n> is below 1` |
| 14 | `accuracy` outside 0..100 | `<who>: <attack>: accuracy <n> is outside 0..100` |
| 15 | `damage_min < 0` | `<who>: <attack>: minimum damage <n> is negative` |
| 16 | `damage_min > damage_max` | `<who>: <attack>: minimum damage <min> is above the maximum <max>` |
| 17 | enemy kind: `id` empty | `enemy kind <index> has no id` |
| 18 | enemy kind `id` used twice | `enemy kind id '<id>' is used by kinds <i> and <j>` |
| 19 | enemy kind `glyph` not exactly one character | `enemy kind '<id>': glyph '<glyph>' is not one character` |
| 20 | `glyph` is `#`, `.` or `@` | `enemy kind '<id>': glyph '<glyph>' is reserved` |
| 21 | `glyph` used twice | `enemy kind '<id>': glyph '<glyph>' is also used by '<other>'` |
| 22 | the player has no attack `melee` | `player: has no attack 'melee'` |
| 23 | the player's `melee` range is not 1 | `player: attack 'melee' has range <n>, expected 1` |
| 24 | the player has no attack `ranged` | `player: has no attack 'ranged'` |

A map row character that is not `#`, `.`, `@` or a kind glyph is reported by the map parser as before ("unknown
character"), prefixed with the map id by `WorldParser`.

## World without combat

`WorldResource.combat == null`: no combat checks, enemy glyph `E` only, and the Spec 002 rules apply.
