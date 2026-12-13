# Quickstart: Joined Maps and Switching

How to verify this feature. Prerequisites as in Spec 001 ([quickstart](../001-grid-turn-movement/quickstart.md)):
Godot 4.7.2 as `GODOT_BIN`, the project imported once, `py -3.15`.

## Automated checks

```powershell
py -3.15 tools/run_gdunit.py      # every GdUnit4 suite, headless
py -3.15 tools/check.py           # the full check (all local items)
```

Expected: every suite passes, including the new `tests/core/world_test.gd`, `world_parser_test.gd`,
`world_state_test.gd`, `world_engine_test.gd`, `world_pursuit_test.gd`, `world_walk_home_test.gd`,
`world_replay_test.gd`, `tests/data/demo_world_test.gd`, `tests/scenes/turn_input_test.gd` and
`tests/scenes/world_demo_test.gd`, and the unchanged Spec 001 suites. The error lines in the output are the deliberate
ones of the invalid-world and invalid-map scene tests ("World data: ..." and "Map data: ..."), plus lines that
predate this feature: the runner's remote debugger port messages and, at exit, the ObjectDB leak and "resources still
in use" lines.

## Headless smoke run

```powershell
& $env:GODOT_BIN --headless --path . --quit-after 60
```

Expected: no errors or warnings (the main scene is now `scenes/demo/world_demo.tscn`).

## Playtest (supplement, SC-001 and SC-002)

Start the project from VS Code (launch configuration "Run project").

1. The HUD shows the map name ("Station" or its Traditional Chinese name) and turn 0.
2. Walk through an opening on the right edge: the map "Woods" appears at once, the counter goes up by one.
3. Cross with an enemy a few cells behind you: after as many turns as it was cells from the edge (plus the crossing
   step), it appears on the edge you came through and chases you.
4. Cross with every enemy far from the edge: none follows. Spend a few turns, cross back: the enemies left behind
   have walked toward their starting cells.
5. Let an enemy stand on an opening of a neighbor map, then cross onto it: you arrive on the nearest free cell of the
   same opening; a pursuer left behind on a map steps off the opening toward the inside.
6. Visit all four maps; press R: back on "Station", turn 0, every enemy on its start. Without combat, two or three
   enemies can corner you: press R then.
7. The Spec 001 demo is still available: open `scenes/demo/grid_demo.tscn` and run it with F6.
