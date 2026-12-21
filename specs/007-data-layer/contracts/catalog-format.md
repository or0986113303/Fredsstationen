# Contract: Catalog Format

A catalog is a folder with `skills.json`, `monsters.json`, `items.json` (each a list of objects) and `player.json` (one
object). List order is catalog order. A world uses it through its `CombatResource`:
`catalog_dir = "res://data/catalog"`, `monsters = [&"raider", ...]` (list order is kind order; the first is the
default kind).

Numbers are whole; `2.0` counts as whole, and so does a value that a 64-bit float cannot tell from a whole number. "0+"
means 0 to 1,000,000. Ids and keys are text that is not empty.

## skills.json

| Field | Value | Required | Applies to |
| --- | --- | --- | --- |
| `id`, `name_key`, `description_key` | text | yes | all |
| `effect` | `damage`, `heal` | yes | all |
| `cost` | 0+ | yes | all |
| `cooldown` | 0+ | yes | all |
| `range` | 1 to 1,000,000 | yes | damage |
| `accuracy` | 0 to 100 | yes | damage |
| `damage_min`, `damage_max` | 0+ | yes | damage |
| `radius` | 0+ | yes | damage |
| `heal_min`, `heal_max` | 1 to 1,000,000 | yes | heal |

## monsters.json

| Field | Value | Required |
| --- | --- | --- |
| `id`, `name_key`, `description_key` | text | yes |
| `glyph` | one character, not `#`, `.`, `@` | yes |
| `max_health` | 1 to 1,000,000 | yes |
| `defense` | 0+ | yes |
| `evasion` | 0 to 100 | yes |
| `skills` | list of skill ids, at least one, the first basic | yes |
| `sight_range` | 0 to 40, 0 uses the world's | no, 0 |
| `personality` | text, a personality of the world | no, the world's default |
| `initiative` | `high`, `medium`, `low` | no, the world's default |

A basic skill is a damage skill with radius, cost and cooldown 0.

## items.json

| Field | Value | Required | Applies to |
| --- | --- | --- | --- |
| `id`, `name_key`, `description_key` | text | yes | all |
| `category` | `weapon`, `armor`, `consumable`, `material`, `key_item` | yes | all |
| `weight` | grams, 0+ | yes | all |
| `max_stack` | 1 to 1,000,000; 1 for weapon, armor, key item | yes | all |
| `permanent` | true or false; true for a key item | yes | all |
| `skills` | list of skill ids, at least one of them a damage skill | yes | weapon |
| `defense`, `evasion` | 0+ and 0 to 100, at least one above 0 | yes | armor |
| `skill` | one skill id | yes | consumable |

## player.json

| Field | Value | Required |
| --- | --- | --- |
| `name_key` | text | yes |
| `max_health` | 1 to 1,000,000 | yes |
| `defense` | 0+ | yes |
| `evasion` | 0 to 100 | yes |
| `max_stamina`, `stamina_regain` | 0+ | yes |
| `melee` | id of a basic skill with range 1 | yes |
| `ranged` | id of a basic skill | yes |
| `skills` | list of 0 to 9 skill ids, keys 1 to 9 | yes |

## Messages

Each starts with its place: `skills.json: skill 'blast'`, `items.json: item 2` (no id, counted from 0) or
`player.json`. `WorldParser` puts `combat: ` in front. All problems are reported: files first, then entries in file
order, then references, then the world's use of the catalog.

| No. | Problem | Text after the place |
| --- | --- | --- |
| D1 | file missing | `cannot be read` |
| D2 | broken JSON | `line N: <message>` |
| D3 | wrong outer form | `is not a list` / `is not an object` |
| D4 | entry is not an object | `is not an object` |
| D5 | empty or missing id | `has no id` |
| D6 | id used again | `id is also used by <type> N` |
| D7 | required field missing | `<field> is missing` |
| D8 | wrong kind of value | `<field> is not a number` / `text` / `a list` / `true or false` |
| D9 | fraction | `<field> 1.5 is not a whole number` |
| D10 | outside limits | `<field> N is outside A..B` |
| D11 | unknown field | `<field> is not a known field` |
| D12 | field of another effect or category | `<field> does not apply to <effect or category>` |
| D13 | unknown choice | `<field> 'x' is not one of ...` |
| D14 | bounds swapped | `damage_min N is above damage_max M` (also `heal_`) |
| D15 | empty text | `<field> is empty` |
| D16 | bad reference | `<field> names unknown skill 'x'`, or `<field> names 'x', which is an item, not a skill` |
| D17 | list too short | `skills is empty` |
| D18 | id twice in one list | `skills names 'x' twice` |
| D19 | map character | `glyph 'x' is not one character` / `is reserved` |
| D20 | first monster skill | `first skill 'x' is not a basic damage skill` |
| D21 | weapon without attack | `skills has no damage skill` |
| D22 | armor without bonus | `defense and evasion are both 0` |
| D23 | stack of a single item | `max_stack N must be 1 for <category>` |
| D24 | key item | `permanent must be true for key_item` |
| D25 | player slot | `melee 'x' is not a basic damage skill` (also `ranged`) |
| D26 | player melee range | `melee 'x' has range N, expected 1` |
| D27 | too many skills | `skills has N entries, at most 9` |
| D28 | skill in a slot and the list | `skills names 'x', which is already the melee skill` (also ranged) |
| D29 | cost never payable | `skill 'x' costs N, above max_stamina M` |
| D30 | catalog and inline data | `combat data has both a catalog and its own player or enemy kinds` |
| D31 | no monsters | `the world names no monsters` |
| D32 | unknown monster | `the world names unknown monster 'x'` |
| D33 | monster twice | `the world names monster 'x' twice` |
| D34 | shared map character | `monsters 'x' and 'y' both use glyph 'E'` |

D8 to D10 report at most one problem per field. An unknown effect or category (D13) skips D7 and D12 for the fields
that depend on it. An unknown personality is reported by the Spec 006 behavior checks, for the monsters the world
names.

## Demo data

| Skill | Effect | Range | Radius | Accuracy | Amount | Cost | Cooldown |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `melee` | damage | 1 | 0 | 80 | 2-4 | 0 | 0 |
| `ranged` | damage | 6 | 0 | 70 | 1-3 | 0 | 0 |
| `heavy_strike` | damage | 1 | 0 | 75 | 5-8 | 4 | 3 |
| `first_aid` | heal | | | | 4-7 | 5 | 6 |
| `blast` | damage | 5 | 1 | 75 | 2-4 | 6 | 4 |
| `raider_strike` | damage | 1 | 0 | 70 | 1-3 | 0 | 0 |
| `brute_strike` | damage | 1 | 0 | 60 | 2-4 | 0 | 0 |
| `scavenger_strike` | damage | 1 | 0 | 60 | 1-2 | 0 | 0 |

Monsters `raider`, `brute`, `scavenger` and the player keep their Spec 006 values. Player: `max_stamina` 12,
`stamina_regain` 1, `skills` = `heavy_strike`, `first_aid`, `blast`.

Items: `iron_pipe` (weapon, `heavy_strike`, 1200 g), `padded_jacket` (armor, defense 1, evasion 0, 1800 g), `bandage`
(consumable, `first_aid`, 50 g, stack 10), `scrap_metal` (material, 300 g, stack 50), `station_key` (key item, 20 g,
permanent).

New values are starting points for the playtest.
