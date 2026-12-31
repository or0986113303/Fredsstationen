# World demo range baseline

Read from the catalog used by [demo_combat.tres](../../data/combat/demo_combat.tres)
and [demo_world.tres](../../data/world/demo_world.tres). Values are in cells.
On 2026-12-31 the owner confirmed after playtesting that every attack and
sight distance felt appropriate. All values were retained. The reasons below
describe the verified boundaries supporting that decision.

| Actor | Attack or sight | Before | After | Decision and reason |
| --- | --- | ---: | --- | --- |
| Player | melee | 1 | 1 | Keep. Close combat requires an adjacent target. |
| Player | ranged | 6 | 6 | Keep. A visible target seven cells away remains outside shooting range. |
| Player | heavy_strike | 1 | 1 | Keep. The stronger hit still requires closing to melee distance. |
| Player | blast | 5 | 5 | Keep. The targeted cell is one step closer than the shooting limit. |
| Player | pipe_sweep | 1 | 1 | Keep adjacent targeting and a separate radius of 1 around the target. |
| Raider | raider_strike | 1 | 1 | Keep. The raider must approach before striking. |
| Brute | brute_strike | 1 | 1 | Keep. A hostile brute takes a step at distance two before it can hit. |
| Scavenger | scavenger_strike | 1 | 1 | Keep. A hostile scavenger needs contact to strike. |
| Player | sight | 8 | 8 | Keep. The player can see two cells beyond shooting range. |
| Raider | sight | 4 | 4 | Keep. Detection reaches four cells on an open row and stops at cover. |
| Brute | sight | 4 | 4 | Keep. Detection reaches four cells on an open row and stops at cover. |
| Scavenger | sight | 4 | 4 | Keep. Detection reaches four cells on an open row and stops at cover. |

[Skills](../../data/catalog/skills.json) define attack reach. The three enemy
types use the shared enemy sight value. First aid targets the player and has
no attack reach. The iron pipe grants heavy_strike, already learned
by the [player](../../data/catalog/player.json), and pipe_sweep on key 4.
The sweep costs 5 stamina and has a four-turn cooldown. Removing its source
hides the shortcut while its cooldown continues to tick.

## Evidence

[Boundary tests](../../tests/scenes/inventory_boundaries_test.gd) use the
shipped skill and monster values. The lane fixture removes initiative and
personality overrides to isolate hostile attack and sight boundaries. It
leaves the actual demo behavior data unchanged. The tests check all five
player attacks, all three hostile enemy kinds, hidden targets, stamina,
existing timers and newly triggered cooldowns.

## Repeatable checks

- Use an unobstructed row. At offsets (6,0) and (7,0) both enemies are visible
  to the player. The ranged attack reaches only the first. Try blast at (5,0)
  and (6,0). Check the selected target separately from area damage.
- At (1,1) an adjacent diagonal enemy is visible but outside melee reach.
  Combat uses Manhattan distance. Sight uses dx squared plus dy squared
  at most r times (r + 1). Check player sight at (8,0) and (9,0) and enemy
  sight at (4,0) and (5,0). Repeat with a blocking wall.
- With a valid target and sufficient stamina, an out-of-reach attack spends
  a turn without damage, payment or a new cooldown. A hidden target cannot
  be selected. A refused inventory action spends no turn.
- Repeat the boundary cases after changing gear. Change one data value at
  a time. Record each keep or change decision above, including unchanged values.
