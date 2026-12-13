# Research: Grid Map and Turn-Based Movement

Phase 0 of [plan.md](plan.md). The Technical Context had no open questions left after reading the spec, the
constitution and the stage 4 skeleton; the decisions below record the choices and the alternatives.

## R1. Where the rules live and how they are split

- **Decision**: five pure classes under `scripts/core/`, none depending on `Node`: `MapLayout` (size, walls,
  starts), `MapLayoutParser` (rows to layout, with validation errors), `GameState` (player cell, enemy cells, turn),
  `EnemyStep` (one enemy's target cell), `TurnEngine` (applies a player action, runs the enemies, counts turns,
  resets, emits `state_changed`). `MapLayout`, `GameState` and `TurnEngine` extend `RefCounted`; `MapLayoutParser`
  and `EnemyStep` are static functions.
- **Rationale**: Constitution II (rules unit-tested headless, every public function tested); each class maps to one
  spec area (map FR-001..003, movement FR-004..007, enemies FR-008..010, restart and determinism FR-012..013), so
  each acceptance scenario has one obvious test suite. Static functions for the parser and the enemy rule keep them
  free of state and trivially deterministic.
- **Alternatives considered**: one `GridWorld` class holding everything (shorter now, but spec 003 combat and spec
  005 AI would grow it into a god class); an entity-component layout (premature for two actor kinds); rules in node
  scripts (untestable headless, against Constitution II).

## R2. Map data format

- **Decision**: a custom `Resource` (`MapLayoutResource`, `@export var rows: PackedStringArray`) saved as
  `data/maps/demo_map.tres`; one string per map row, one character per cell: `#` wall, `.` floor, `@` player start,
  `E` enemy start (both on floor). The parser works on the rows, not on the resource, so tests pass plain arrays.
  Format and errors in [contracts/map-layout-format.md](contracts/map-layout-format.md).
- **Rationale**: Constitution V (data in `data/`); a `.tres` is exported with the game without export filters,
  diffs well as text, and can be edited in the inspector; the text grid is readable in a pull request and is the
  common roguelike notation. Enemy order (FR-008) is the reading order of the `E` cells, so the data defines it.
- **Alternatives considered**: a plain `.txt` file (needs an export include filter and `FileAccess` code);
  JSON (noisy for a grid); a `TileMapLayer` scene (the map would live in a node, which the core cannot read without
  a scene, and the logic would depend on tile ids); LDtk (spec 002 evaluates it for joined maps).

## R3. Enemy step rule and its determinism

- **Decision**: with `dx = player.x - enemy.x` and `dy = player.y - enemy.y`, the preferred axis is the one with
  the larger absolute distance, horizontal on a tie; the step is one cell along it toward the player. If that cell
  is not free floor (wall, outside, player, another enemy at that moment), try one cell along the other axis toward
  the player, but only when that distance is not zero; otherwise stay. Enemies act one at a time in their fixed order
  and see the positions already updated by earlier enemies in the same turn.
- **Rationale**: FR-009 and FR-010 literally; every choice depends only on the state, so the same inputs give the
  same results (FR-013). Sequential updates resolve "two enemies want the same cell" (scenario 2.3) without a
  conflict pass.
- **Alternatives considered**: breadth-first pathfinding around walls (better chasing, but that is enemy AI, spec
  005); simultaneous moves with conflict resolution (more complex, and the spec asks for a turn order).

## R4. Input handling and key repeat

- **Decision**: six input actions in `project.godot` (`move_up`, `move_down`, `move_left`, `move_right` with arrows
  and W A S D; `wait_turn` with Space and period; `restart` with R). `GridDemo` reads them in `_unhandled_input` for
  the first press and repeats a held direction itself (exported `repeat_delay` 0.25 s, `repeat_interval` 0.12 s),
  one engine call per press or repeat, at most one action per frame. Echo events from the OS are ignored.
- **Rationale**: the input map is the Godot way to rebind keys later (spec 014); handling the repeat in the scene
  gives a steady pace independent of the OS repeat rate (spec assumption) and makes "two keys at once" (edge case)
  one action, since the engine is called once per frame.
- **Alternatives considered**: OS key repeat via `InputEvent.echo` (rate depends on the user's settings); polling
  `Input.is_action_pressed` every frame without a delay (moves too fast to follow).

## R5. Turn flow without State Charts

- **Decision**: no state machine for this feature: a turn is one synchronous call (`try_move` or `wait`) that applies
  the player action, runs every enemy and increments the counter before returning; the scene redraws on
  `state_changed`.
- **Rationale**: there is no animation or waiting phase yet, so "player turn / enemy turn / animating" states would
  be empty; the synchronous call also makes the edge case "input while a turn is shown" impossible. Godot State
  Charts (installed in stage 4) is the planned tool once turns get phases (animations, spec 003 combat).
- **Alternatives considered**: a State Chart with player and enemy phases now (structure without behavior).

## R6. Presentation

- **Decision**: `MapView` (a `Node2D`) draws every cell and actor with `draw_rect` in `_draw()`; colors and the cell
  size (16 px) are exported properties; `queue_redraw()` on `state_changed`. The HUD is a `CanvasLayer` with two
  labels: the turn counter (`tr("ui.hud.turn").format({"turn": n})`) and the key help (`ui.demo.keys`). An invalid
  map shows `ui.demo.map_error` on screen and the parser's English messages in the log (`push_error`).
- **Rationale**: FR-015 placeholders without any art files; one draw call path keeps the scene trivial; a 24 x 14
  map at 16 px (384 x 224) fits the 640 x 360 viewport with room for the HUD.
- **Alternatives considered**: a `TileMapLayer` with a generated placeholder tileset (more files for the same
  squares); one `ColorRect` node per cell (hundreds of nodes for nothing).

## R7. Test map

Every requirement, scenario and success criterion and where it is verified (GdUnit4 unless noted):

| Spec item | Test |
| --- | --- |
| FR-001, FR-002, SC-006 | `tests/data/demo_map_test.gd` (the shipped map parses, fits 40 x 22 cells); `map_layout_parser_test.gd` (a changed row changes the layout) |
| FR-003, edge "invalid map" | `map_layout_parser_test.gd`: one test per error of the contract |
| FR-004 | `tests/scenes/grid_demo_test.gd`: each action has its keys in the input map |
| FR-005, scenarios 1.1-1.4 | `turn_engine_test.gd`: accepted move, wall, edge, actor, repeated moves |
| FR-006, FR-007, scenario 3.1 | `turn_engine_test.gd`: wait, counter after moves and waits |
| FR-008, FR-009, FR-010, scenarios 2.1-2.5, edges "surrounded", "tie" | `enemy_step_test.gd` and `turn_engine_test.gd` (order, refused move runs no enemy) |
| FR-011 | `grid_demo_test.gd`: the HUD label shows the translated counter for `en` and `zh_TW` |
| FR-012, scenario 3.2 | `turn_engine_test.gd`: reset; `grid_demo_test.gd`: the restart action |
| FR-013, SC-004, scenario 3.3 | `turn_engine_test.gd`: 200 seeded random actions replayed twice give equal states |
| FR-014, SC-003 | every test above runs headless in `ci/gdunit` |
| SC-005 | `turn_engine_test.gd`: invariant checked after every turn of the 200-action run |
| SC-002 | `grid_demo_test.gd`: the action handler updates the state and the HUD before returning (same frame); feel: playtest |
| Edges "two keys", "key press while a turn is shown", key repeat | `grid_demo_test.gd` through the input path of [contracts/input-and-hud.md](contracts/input-and-hud.md): one action per frame, echo ignored, repeat timing with chosen `delta` steps |
| FR-015, FR-016, SC-001 | look, feel and first-try play: playtest from VS Code ([quickstart.md](quickstart.md)) |
