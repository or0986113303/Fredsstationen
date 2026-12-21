# Contract: Skill Engine

Extends [003 combat-engine](../../003-turn-based-combat/contracts/combat-engine.md). Reasons:
[research.md](../research.md) R5 to R9.

## WorldEngine.attack(slot, target = NO_CELL) -> bool

`slot` is `melee`, `ranged`, `skill_1` to `skill_9`; in inline worlds an attack id. Returns false, with no signal and
nothing changed, when:

1. there is no combat, the player is defeated or the slot is empty;
2. `skills.check(slot)` gives a refusal;
3. a damage skill has no visible enemy of the current map on `target`.

Otherwise it runs one turn:

1. clear the outcomes and load the generators;
2. heal: pay; one roll `heal_min..heal_max`; health rises up to the maximum; one outcome (player to player, `hit`,
   `healed` = health actually gained);
3. damage, target out of reach: one `TOO_FAR` or `BLOCKED` outcome; no cost, cooldown or roll;
4. damage, target in reach: pay; fix the list of hit enemies; strike each (hit roll, damage roll on a hit, outcome,
   then removal or provocation);
5. enemies act and pursuers arrive as before;
6. stamina + regain up to the maximum; every cooldown above 0 goes down by 1; store the generators, turn + 1, view,
   `state_changed`.

Step 6 also runs for moves, waits and crossings, and on the turn that defeats the player.

## SkillTurn (as WorldEngine.skills)

- `check(slot) -> Dictionary`: `{known: bool, needs_target: bool, refusal: Refusal}`.
  `Refusal`: `NONE`, `COOLDOWN`, `STAMINA`, `FULL_HEALTH`, `NO_TARGET`; the first that applies, in this order.
  `check` itself never gives `NO_TARGET`. While the player is defeated, `known` is false for every slot, so the defeat
  line stays. A slot that holds an inline attack (not a `Skill`) is known, needs a target and is never refused.
- `check_numbered(number) -> Dictionary`: the same answer for key `number` (1 to 9), looked up only in
  `Combat.numbered`; not known when the list has no such entry, whatever the ids of inline attacks are.
- `remaining(slot) -> int`: refused turns left, 0 when ready.
- `area_targets(skill, target) -> Array[int]`: ids, the target first, then by row, then by column: enemies of the
  current map with Manhattan distance at most `radius` from the target and `Combat.line_clear(layout, target, cell)`,
  visible or not.

`enemy_ids(slot)` and `targets(slot)` accept every slot; a heal skill gives an empty list.

## Targeting.handle(action, ranked, check = Callable())

`check` is `check_numbered`; `Targeting` calls it with the number of the `skill_N` action.

| Situation for `skill_N` | Command | Selection |
| --- | --- | --- |
| no `check`, or not known | `none` | kept |
| refusal | `refused` with `refusal` | kept |
| heal | `attack`, `enemy` = NONE | kept |
| damage, an enemy selected | `attack` on it | kept |
| damage, none selected, auto-targeting finds one | `none` | the nearest reachable enemy |
| damage, none selected, otherwise | `refused` with `NO_TARGET` | none |

As with F and E in Spec 003, the press that auto-selects does not attack; the next press does. Other actions give the
same commands as before.

## Determinism

Every roll uses the combat generator in the order above. Same data and actions give equal `WorldState`s, stamina and
cooldowns included.
