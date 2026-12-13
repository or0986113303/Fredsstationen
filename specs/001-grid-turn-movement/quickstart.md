# Quickstart: Grid Map and Turn-Based Movement

How to validate the feature end to end. Behavior details: [data-model.md](data-model.md),
[contracts/](contracts/).

## Prerequisites

- The stage 4 setup (Godot 4.7.2 as `GODOT_BIN`, gdtoolkit, `py -3.15`), the project imported once
  (`& $env:GODOT_BIN --headless --import`), and `godotTools.editorPath.godot4` set in VS Code.

## Automated validation

```powershell
py -3.15 tools/run_gdunit.py      # GdUnit4: tests/core, tests/data, tests/scenes, tests/smoke
py -3.15 tools/check.py           # every local check item
```

Expected: every test passes; `tests/core/turn_engine_test.gd` includes the 200-action replay (determinism) and the
invariant check after every turn.

## Playtest (supplement)

1. In VS Code press F5 and choose "Godot: run the game (main scene)": the demo map appears with the player (one
   color), walls, floor, enemies (another color), the turn counter at 0 and the key help line.
2. Move with the arrow keys and with W A S D: one cell per press, the counter goes up by one per move.
3. Walk into a wall and off the edge: nothing moves, the counter stays.
4. Watch the enemies: each steps one cell toward the player per spent turn and stops next to the player.
5. Press Space or period: the player stays, the enemies act, the counter goes up.
6. Hold a direction: the player keeps moving at a steady pace you can follow.
7. Press R: everything is back at the start, the counter shows 0.
8. Change a row of `data/maps/demo_map.tres` (for example add a `#` or an `E`), run again: the demo shows the change.
9. Break the map (for example remove the `@`), run again: the screen shows the map error and the output log names
   the problem.
