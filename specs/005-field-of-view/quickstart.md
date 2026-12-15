# Quickstart: Field of View

Validation guide for [spec.md](spec.md). Rules: [contracts/vision-engine.md](contracts/vision-engine.md); drawing:
[contracts/view-and-input.md](contracts/view-and-input.md); data: [contracts/vision-format.md](contracts/vision-format.md).

## Prerequisites

- The project imported once (`& $env:GODOT_BIN --headless --import`).
- Branch `005-field-of-view`.

## Automated checks

```powershell
py -3.15 tools/run_gdunit.py      # every GdUnit4 suite, including the vision suites of research.md R12
py -3.15 tools/check.py           # the full check (every item)
```

Expected: every item passes; the assertion report lists no changed or removed assertion in a Spec 001 to 004 suite
(worlds without vision keep their rules, research.md R4). `vision_performance_test.gd` prints the measured median.

## Playtest (supplement, SC-002)

Run `scenes/demo/world_demo.tscn` (F5 in the Godot editor, or the VS Code launch configuration).

1. **View** (User Story 1): at the start only the area around the player is drawn; unknown cells are dark. Walk
   along a wall: cells behind it stay dark; the wall itself is drawn.
2. **Memory**: walk away from a room; it stays dimmed and its enemies disappear from the drawing. Cross to another
   map and come back: the dimmed cells are still there. Restart (R): everything is forgotten except the start view.
3. **Selection**: Tab, auto-targeting (T then F or E) and clicks only find enemies you can see; an enemy that walks
   out of view loses its yellow outline at the end of the turn.
4. **Perception** (User Story 2): approach an enemy from behind a wall; it does not come. Step into its line of
   sight; it chases. Break the line of sight and wait: it walks to where it last saw you, then home.
5. **Pursuit**: cross an edge while an enemy near the edge sees you; it follows a few turns later. Then two hidden
   crossings: (a) an enemy near the edge saw you earlier and is still searching (walking to where it last saw you):
   it follows; (b) no enemy near the edge has seen you, or every one has already given up: nobody follows.
6. **Data** (User Story 3): change `player_sight_range` in `data/world/demo_world.tres` (vision sub-resource), run
   again: the visible area grows or shrinks. Set it to 0: the demo shows the data error.

Expected for SC-002: each of the four maps can be explored until fully remembered, and at least one enemy can be
passed without being chased by keeping a wall between you.
