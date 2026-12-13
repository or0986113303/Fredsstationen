# Research: Joined Maps and Switching

Phase 0 of [plan.md](plan.md). The owner's clarifications (spec "Clarifications") settled the open questions of the
spec; the decisions below record the technical choices and the alternatives. R8 is the map tool evaluation the
owner asked for.

## R1. World data format

- **Decision**: a new data resource `WorldResource` (`data/world/demo_world.tres`) with `pursuit_distance: int` (6)
  and `maps: Array[WorldMapResource]`. Each `WorldMapResource` has `id: StringName` (unique, for messages and
  tests), `name_key: String` (translation key of the name shown on the HUD), `grid_cell: Vector2i` (its place on the
  world grid) and `layout: MapLayoutResource` (the text rows of Spec 001, one file per map under
  `data/maps/world/`). Neighbors are not stored: the neighbor across an edge is the map on the adjacent world grid
  cell. The starting map is the one whose rows hold `@`. Format and messages:
  [contracts/world-format.md](contracts/world-format.md).
- **Rationale**: Constitution V (data in `data/`, pursuit distance as data, FR-008); reusing `MapLayoutResource`
  keeps one map format and lets Spec 001's parser and its tests stand. Implicit neighbors make "a link to a missing
  map" and "links that disagree" impossible to write (the format cannot express them, as the Spec 001 edge case
  allows), which leaves only checks that can fail: duplicate ids, two maps on one grid cell, size mismatch, player
  start count.
- **Alternatives considered**: explicit neighbor links per edge (more checks, more ways to be wrong, needed only for
  non-grid worlds, which the owner ruled out); one big file with all rows (hard to read and to edit one map); maps
  as scenes (the core cannot read nodes, see R8).

## R2. Map parser change for maps without a player start

- **Decision**: `MapLayoutParser.parse(rows, require_player := true)`. With `require_player = false` a missing `@` is
  not an error; `MapLayout` gets `has_player_start: bool` (a new optional constructor argument, default `true`). A
  second `@` is still an error. `WorldParser` parses every map with `require_player = false` and checks that exactly
  one map of the world holds `@`.
- **Rationale**: only one map in a world holds the player start (FR-002). Default arguments keep every Spec 001 call
  and test unchanged (Constitution III: no test edited to pass).
- **Alternatives considered**: a separate world-map parser (duplicates the row rules); a placeholder `@` on every map
  (wrong data to satisfy a check).

## R3. Where enemies stand while the player is away: eager simulation

- **Decision**: every turn, the engine runs every map: enemies of the current map chase the player (Spec 001 rule);
  enemies of every other map take one step toward their home cell (the same step rule with the home cell as the
  target and no player on the map); pursuers due in that turn appear. Maps are processed in world order, enemies in
  their turn order.
- **Rationale**: the spec allows working the walk out on return "as long as the result is the same"; doing it every
  turn is that same result by construction, needs no catch-up code and no "last visited" bookkeeping, and pursuers
  arriving on a map the player has left interleave correctly with the walk home. Cost is a few dozen steps per turn
  in the demo world (four maps, about 16 enemies), far below 1 ms. A lazy catch-up can replace it later (many maps,
  Spec 008 respawn, Spec 013 saves) and must pass the same tests.
- **Alternatives considered**: lazy catch-up on return (less work per turn but a second code path for the same rule,
  and transit arrivals on unvisited maps must be replayed in order); freezing maps (rejected by the owner, Q1).

## R4. Pursuit timing and arrival cell

- **Decision**: when the player crosses edge `d` from map A in the turn that ends with counter `t + 1`, every enemy of
  A with distance `n <= pursuit_distance` to that edge (cells between it and the edge, e.g. `width - 1 - x` for the
  right edge) is removed from A and becomes a `Pursuer` with `due_turn = t + 1 + n` and `cell` = the cell facing its
  column or row on the new map's entry edge; if that cell is a wall, the nearest floor cell of the entry edge
  (smaller index on a tie); if the entry edge has no floor cell, the enemy does not pursue. At the end of each turn,
  after every map's enemies have stepped, pursuers with `due_turn <= ` the new counter appear in order (`due_turn`,
  then creation order): if the cell holds the player or an enemy, `due_turn` is moved to the next turn; otherwise the
  enemy is appended to the map's turn order with that cell as its home.
- **Rationale**: the spec's model, one cell per turn with the crossing as a step (spec Edge Cases, FR-008). Walls are
  static, so the arrival cell is fixed at the crossing; occupancy changes, so it is checked at arrival. Appearing
  after the map's enemies have acted gives FR-007 "act from the next turn on" without a flag.
- **Blocked openings (owner, after the US1 playtest)**: a pursuer's home is not its arrival cell (always on an
  opening, so the walk home would park it there for good) but the first floor cell inward from it, not on any edge
  (`World.home_inward`). A player whose facing cell holds an enemy arrives on the nearest free cell of the same
  opening (`World.arrival_cell`), refused only when the whole opening is taken. Together: no enemy settles on an
  opening, and a passing one only shifts the arrival.
- **Alternatives considered**: simulating the pursuer walking through A to the edge (needs pathfinding, Spec 005,
  and visible enemies on a map the player has left); arrival at the start of the turn (a fresh arrival would block or
  be blocked by enemies acting in the same turn, harder to read).

## R5. Shared enemy step rule

- **Decision**: add `EnemyStep.step_toward(layout, from, target, blocked: Array[Vector2i]) -> Vector2i` with the rule
  of Spec 001 (larger axis first, horizontal on a tie, other axis as fallback, otherwise stay; the target cell must be
  floor and not in `blocked`). `EnemyStep.choose(layout, state, index)` calls it with the player as target and the
  player and every enemy as `blocked`. The walk home calls it with the home cell as target and the map's enemies as
  `blocked`.
- **Rationale**: one rule for chasing and walking home (the owner confirmed the greedy walk home); `choose` keeps its
  signature and its 10 tests, including the exhaustive one, which now also cover `step_toward`.
- **Alternatives considered**: a second step function for walking home (duplicate rule); passing a `Callable`
  occupancy test (harder to read and to type).

## R6. Engine: a new WorldEngine next to TurnEngine

- **Decision**: a new `WorldEngine` (`RefCounted`) with the same interface as `TurnEngine` (`try_move`, `wait`,
  `reset`, `signal state_changed`) over a `World` and a `WorldState`. `TurnEngine` stays unchanged as the single-map
  engine of the Spec 001 demo (`scenes/demo/grid_demo.tscn`, still runnable, no longer the main scene).
  `WorldState.current_view()` returns a `GameState` (player, the current map's enemies, turn) so `MapView` draws a
  world without changes.
- **Rationale**: Constitution III (no test removed: `TurnEngine` and its 20+ tests stay valid); one engine per
  scope keeps each small. A one-map world behaves like `TurnEngine` on the same rows, which a test checks, so the two
  cannot drift apart silently.
- **Alternatives considered**: growing `TurnEngine` into the world engine (every Spec 001 test would have to build
  a world, and the class would mix two scopes); removing `TurnEngine` and its demo (removes tests and a working demo
  for no gain).

## R7. Demo scene and shared input path

- **Decision**: a new main scene `scenes/demo/world_demo.tscn` (`WorldDemo`) with `MapView` and a HUD of
  `TurnLabel`, `MapLabel` (current map name by key), `KeysLabel` and `ErrorLabel`. The input path of Spec 001
  (pending action per frame, echo ignored, held-move repeat) moves from `GridDemo` into a helper `TurnInput`
  (`RefCounted`, `scripts/nodes/turn_input.gd`) used by both demos; the existing `grid_demo_test.gd` checks that
  the refactor keeps the behavior. The demo world is 2 x 2 maps of 24 x 14 cells.
- **Rationale**: no duplicated input code; every map has the same size (owner Q2), so the map is centered once and
  stays put across crossings (FR-010: the new map is drawn in the same frame).
- **Alternatives considered**: `WorldDemo` extends `GridDemo` (couples the two scenes' node trees); copying the input
  code (two places to fix the next input bug).

## R8. Map tools evaluation (evaluation only, owner Q3)

Compared against the current text rows; facts checked on 2026-12-13 against the projects' pages (sources at the end).
Nothing is installed by this feature; adopting a tool is a later spec, which starts with a hands-on spike on Godot
4.7.2 that measures what the table below can only state from documentation.

| Criterion | Text rows (current) | LDtk + godot-ldtk-importer | Tiled + YATI | Godot TileMapLayer (built-in) |
| --- | --- | --- | --- | --- |
| What it is | `.tres` with one string per row, parsed by `MapLayoutParser` | Standalone level editor (Deepnight, author of Dead Cells); importer plugin turns `.ldtk` into scenes | Standalone general map editor; importer plugin turns `.tmx` / `.tmj` / `.world` into scenes | Godot's own tile painting node and editor |
| Licence | ours (MIT) | editor MIT; importer MIT | editor GPL-2.0-or-later (maps you make are yours; only the editor's code is GPL); YATI MIT | engine MIT |
| Godot 4.7 support | native | importer 2.0.1 (2024-09) lists Godot 4.3; no statement for 4.7 found: highest risk | YATI 2.2.9 (GDScript) states "tested with Godot 4.7.2 and Tiled 1.12.2" | native |
| Multi-map world | our `WorldResource` (R1) | built in: world view with "GridVania" layout (levels on a grid), which matches owner Q2 directly | built in: `.world` files place maps by position | none: one scene per map, a world resource of ours on top |
| Cell logic for `scripts/core/` | direct (rows) | IntGrid layer (integer per cell: floor / wall / more kinds) and entities with fields (enemy starts); the `.ldtk` JSON is documented for games to read, so a core parser of our own could read it without the importer | tile layers plus custom properties, object layer for starts; TMJ is JSON and readable by a parser of ours | tile custom data layers; cells live in a node, so they must be read in the node layer (or a headless import step) and converted to plain data |
| Ease of editing | easy for a few small maps; no preview, every cell typed by hand, error-prone beyond ~10 maps | easiest for this game type: painting, auto-layer rules turn IntGrid into art automatically, world overview, entity fields with types | mature and flexible but a busier interface; terrain (Wang) sets for auto-tiling; world view less integrated than LDtk | inside the Godot editor (no second program), terrain auto-tiling; no world overview, maps edited one scene at a time |
| Level of detail of finished maps | colored squares only; one character per cell, one layer | several layers (IntGrid, auto-layers, tiles, entities), pixel-perfect grid, auto-tiling; aimed at 2D pixel games | unlimited layers, objects, animated tiles, isometric and hexagonal maps, any tile size: the most detailed | everything the engine renders (layers, terrains, animated and alternative tiles, per-tile physics and data): what ships is drawn by it anyway |
| Performance | parse of a 24 x 14 map is microseconds; no import step | import runs in the editor (not at game start); at run time the generated scene loads like any scene; a core JSON parser would cost about as much as the text rows | same as LDtk (editor import, normal scene load) | no import; fastest load (native data); reading cells into core data is a loop over the used cells |
| Version pinning and migration | none needed | two pins that must match: editor version (outside the repository, not in CI) and importer (in `addons/`); LDtk upgrades its JSON format and migrates project files on save, so an editor upgrade forces an importer check of every map | two pins as well; TMX / TMJ formats are very stable across Tiled versions | pinned with Godot itself (already in `tools/versions.json`); tile data format changed once (4.3 `TileMap` to `TileMapLayer`) |
| Diffs in pull requests | best (one character per cell) | JSON, readable but long | XML / JSON, readable but long | `tile_map_data` is a base64 byte blob: no readable diff |
| CI | nothing to install | importer runs on `--import` (already done in CI); editor not needed | same | nothing to install |

**Conclusion for this feature**: keep the text rows (owner decision). For the adoption spec: the rule data (floor,
wall, starts) and the art are separate concerns. The strongest candidates are LDtk (best fit for a world grid of small
pixel maps, IntGrid matches our cell logic, JSON a core parser of ours can read without a plugin) and Tiled + YATI
(the only importer with a stated Godot 4.7.2 test). TileMapLayer is the natural renderer for the art in either case.
The spike should measure import time, run-time load time and the effort of a core reader for each candidate.

Sources: [LDtk repository](https://github.com/deepnight/ldtk), [LDtk Importer in the Godot Asset Library](https://godotengine.org/asset-library/asset/2181),
[godot-ldtk-importer releases](https://github.com/heygleeson/godot-ldtk-importer/releases),
[YATI repository](https://github.com/Kiamo2/YATI), [Tiled repository](https://github.com/mapeditor/tiled).

## R9. Test map (how every requirement is verified)

| Requirement / scenario / criterion | Test |
| --- | --- |
| FR-001, FR-002, FR-003, US3-3 | `tests/core/world_parser_test.gd`: valid world, each error message, unreachable warning |
| FR-004, FR-005, FR-006, US1-1..4, US2-6 | `tests/core/world_engine_test.gd` crossing tests on small hand-made worlds |
| FR-007, US2-1 | `world_engine_test.gd`, `world_pursuit_test.gd`: only the current map's enemies chase; arrivals act from the next turn |
| FR-008, US2-2..4, pursuit edge cases | `world_pursuit_test.gd` pursuit tests (timing per distance, distance 7 stays, wall at the arrival cell, taken cell waits, pursuers in transit after the player left, pursuit back) |
| FR-009, US2-5 | `world_walk_home_test.gd` walk-home tests (one cell per turn, blocked by wall stops) |
| FR-012, US3-1 | `world_replay_test.gd` reset after crossings |
| FR-013, SC-004, US3-2 | `world_replay_test.gd` seeded 200-action replay crossing at least 10 times, run twice |
| SC-005 | invariant checked after every turn of the replay |
| R5 | `tests/core/enemy_step_test.gd`: `step_toward` cases; Spec 001 tests unchanged |
| R2 | `tests/core/map_layout_parser_test.gd`: `require_player = false` cases; Spec 001 tests unchanged |
| R6 | `world_engine_test.gd`: a one-map world matches `TurnEngine` on the same input sequence |
| FR-010, FR-011, US1-5 | `tests/scenes/world_demo_test.gd`: map name in `en` and `zh_TW`, map redrawn in the same frame as the crossing |
| FR-014 | all of the above run headless |
| FR-015, FR-017, SC-006 | `tests/data/demo_world_test.gd`: the shipped world parses, has 4 maps, every map reachable; main scene setting |
| SC-001, SC-002 (feel) | playtest only (see plan, Constitution II) |
