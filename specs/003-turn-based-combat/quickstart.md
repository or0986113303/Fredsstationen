# Quickstart: Turn-Based Combat

How to verify this feature. Prerequisites as in Spec 002 ([quickstart](../002-linked-maps/quickstart.md)): Godot
4.7.2 as `GODOT_BIN`, the project imported once (again after the new translation rows), `py -3.15`.

## Automated checks

```powershell
py -3.15 tools/run_gdunit.py      # every GdUnit4 suite, headless
py -3.15 tools/check.py           # the full check (all local items)
```

Expected: every suite passes, including the new combat suites listed in [plan.md](plan.md) "Source Code" and every
Spec 001 and Spec 002 suite unchanged. The deliberate error lines are those of the invalid-data scene tests
("World data: ..." and "Map data: ...") plus the lines that predate Spec 002 (runner debugger port, ObjectDB leak and
"resources still in use" at exit).

## Headless smoke run

```powershell
& $env:GODOT_BIN --headless --path . --quit-after 60
```

Expected: no errors or warnings.

## Playtest (supplement, SC-001 and SC-003)

Start the project from VS Code (launch configuration "Run project").

1. The HUD shows the map name, turn 0, the health (`HP: 20/20`), the melee key (`Melee [F]`), the auto-targeting
   key and state (`Auto-target [T]: off`) and the combat key help.
2. Click an enemy: it gets a yellow outline (no turn). Click another enemy: the outline moves; click an empty cell
   or a wall: it disappears. Tab selects the nearest enemy and then the next ones; Esc clears.
3. Select an enemy next to you and press F: the combat line says hit or miss and the damage, the turn goes up by
   one, the enemy stays selected. Press F on a selected enemy that is not next to you: the turn is used and the
   line says it is too far. Walking into an enemy is still refused.
4. Select an enemy a few cells away with no wall between and press E: a ranged attack. Select one behind a wall and
   press E: the turn is used and the line says a wall blocks the attack; one out of range: too far.
5. Move or wait while an enemy is selected: the outline follows it. Defeat it: the outline disappears. With nothing
   selected F and E do nothing. Press T (`Auto-target [T]: on`): now F selects the nearest neighbor enemy and E the
   nearest enemy in range; press again to attack. Clicks still select. Press T again to turn it off.
6. Stand next to an enemy and wait: it attacks you. Let a group defeat you: "You are defeated. Press R to restart."
   appears and only R works; R restores the whole world and your health, and keeps the auto-targeting setting.
7. Clear each map from full health with careful play (openings, walls, ranged attacks); edit
   `data/combat/demo_combat.tres` to tune values and run again.
