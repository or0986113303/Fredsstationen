# Spec 008 playtest and integration evidence

## Owner playtest

On 2026-12-31 the owner confirmed the current attack and sight distances
after playing. [Range decisions](ranges.md) lists each retained value.
The station starts empty-handed. G selects the current pile, I the pack,
Q changes equipment and Enter transfers items. The pipe and jacket are
one step east. The pipe adds Pipe Sweep on key 4. English and Traditional
Chinese HUD, pack, preview and catalog views were inspected at 640 by 360.

## Automated controls

| Scenario | Evidence |
| --- | --- |
| Legacy input | [Boundaries](../../tests/scenes/inventory_boundaries_test.gd) checks inline and no-combat worlds and the grid demo. Inventory input spends no turn. World movement and grid wait still work. |
| D01 | [Gear](../../tests/core/inventory_gear_test.gd) checks hidden timers in a different weapon slot, both immediately and after two waits. |
| D02 | [World](../../tests/scenes/inventory_world_test.gd) compares removal with a seeded wait and a survivor. |
| D03 | [Loading](../../tests/core/inventory_loading_test.gd) checks limits, initial gear, pickup errors, skill costs and stack splitting. |
| D04 | [World](../../tests/scenes/inventory_world_test.gd) checks two sessions, two round trips, ten swaps, a local drop and restart. |

## D02 recorded control

The values below are a replay of the test fixture at closeout, not a
pre-implementation capture. The original test evidence remains local.
The fixture uses seed 20261213 and guarantees a hit of six before defense.
After taking and wearing the jacket, set HP to one and a learned timer to
four. Pursuer 99 is due at turn 3 on map 0 at (0, 0).

| Value | Before removal | After removal |
| --- | ---: | ---: |
| Turn | 2 | 3 |
| Combat generator state | -7169799607928302577 | -9175053370096043454 |
| Behavior generator state | -8330585842245805678 | -8330585842245805678 |
| Learned timer | 4 | 3 |
| Signals observed during removal | 0 | 1 |

The fatal unarmored strike deals five. The second attacker does not act and
the pursuer keeps its original due turn. The wait control has the same final
generator states. In the 100 HP control both enemies act and the pursuer arrives.

## Fixture changes

Tests write isolated catalog copies under Godot user storage. The limit
fixture uses one-gram scrap to reach 100, 101 and 102 grams against a limit
of 101. The starting gear fixture uses a 3050 gram load and limits of 3050
and 3049. Neither changes the demo limit of 3600 grams or the shipped
item definitions.
