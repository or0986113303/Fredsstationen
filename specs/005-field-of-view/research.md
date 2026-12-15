# Research: Field of View

Spec: [spec.md](spec.md). Decisions R1 to R12; each has the decision, the rationale and the alternatives.

## R1 Visibility rule (symmetric line of sight)

**Decision**: `Vision.sees(layout, a, b, sight_range)` is true when `b` is within range of `a` (R2) and at least one
of the two Bresenham lines, `a` to `b` or `b` to `a`, is clear. A line is clear when none of its interior cells
(endpoints excluded) is a wall and none of its diagonal steps squeezes between two walls (R3). Walls are seen (an
endpoint is never tested) but not seen through. The rule is symmetric by construction: distance is symmetric and
"either line clear" does not depend on the order of the two cells.

**Rationale**: FR-002 asks for one symmetric rule for the player's view and enemy perception. Bresenham lines are
already used for the line of fire (`Combat.line_clear`, Spec 003), so the code and its tests are familiar. A single
Bresenham line from `a` to `b` is not symmetric (the two directions can visit different cells around a corner);
taking either direction removes the asymmetry without a new algorithm. With ranges up to 40 on a 40 x 22 map, the
cost is at most 880 lines of at most 40 steps for the player and one line per enemy, well inside SC-005 (R11).

**Alternatives considered**:
- Recursive shadowcasting: fast, standard in roguelikes, but not symmetric (an enemy can see the player who cannot
  see it); would need an extra rule to satisfy FR-002.
- Symmetric shadowcasting (Albert Ford, 2021): symmetric for floor cells and expansive, but more code and its
  symmetry has to be checked separately for walls; a better fit when maps grow or performance matters (noted for
  later specs).
- Permissive field of view: symmetric and generous, but noticeably more complex for no visible gain on small maps.
- Both lines clear (AND instead of OR): also symmetric, but loses cells that one direction sees through a corner
  gap; more blind spots near pillars.

## R2 Distance measure

**Decision**: a cell is within range `r` of another when `dx * dx + dy * dy <= r * (r + 1)` (a circle of radius
about `r + 0.5`). With `r = 1` the four neighbors and the four diagonals are within range.

**Rationale**: the spec asks for a roughly round area. `r * (r + 1)` rounds the circle so that every axis cell at
distance `r` is included and the outline has no single-cell spikes. Integer math, no floating point.

**Alternatives considered**: Manhattan distance (a diamond; explicitly not wanted), Chebyshev distance (a square;
explicitly not wanted), `dx² + dy² <= r²` (axis tips stick out as single cells).

## R3 Corner gaps

**Decision**: a diagonal step of a line from cell `c` to `c + (sx, sy)` is blocked when both `c + (sx, 0)` and
`c + (0, sy)` are walls. A step where only one of them is a wall passes.

**Rationale**: the spec forbids seeing through a crack between two walls that touch at a corner. Movement is in four
directions only, so a cell reached only through such a crack cannot be walked to either; blocking sight there keeps
view and movement consistent. The test on both orthogonal cells is the same in either direction, so symmetry (R1)
is kept.

**Alternatives considered**: block when either orthogonal cell is a wall (hides too much along every wall edge);
no corner rule (sees through cracks, against the spec).

## R4 Field of view is switched on by world data

**Decision**: `WorldResource.vision` (a new optional `VisionResource`). When it is null the world has no field of
view: every cell is visible, enemies always chase, pursuit uses distance only (the Spec 002 and Spec 003 rules,
unchanged). The demo world gets a `VisionResource`. The Spec 001 demo is untouched.

**Rationale**: the same pattern as combat (Spec 003, `WorldResource.combat`). Every Spec 002 and Spec 003 test
builds its worlds from fixtures without vision data, so none of them changes (Constitution III), and the new rules
are tested on their own fixtures. The spec's edge case "a world without combat still gets field of view" is a world
with vision data and no combat data.

**Alternatives considered**: field of view always on (would change every Spec 002 and Spec 003 chase, pursuit and
selection test; rejected by Constitution III); a project setting (not data, not per world).

## R5 Where sight ranges live

**Decision**: `VisionResource` has `player_sight_range` (default 8) and `enemy_sight_range` (default 6, the value of
every enemy kind without its own). `CombatantResource` gets `sight_range` (default 0 = use the world's
`enemy_sight_range`; only read for enemy kinds). Valid ranges are 1 to `MapLayoutParser.MAX_WIDTH` (40) inclusive;
a kind's `sight_range` is 0 or 1 to 40. Messages: [contracts/vision-format.md](contracts/vision-format.md).

**Rationale**: FR-009: the player's and every kind's range are data; a world without combat has no kinds and uses
the default. Using `MAX_WIDTH` as the bound ties it to the largest allowed map without depending on the loaded maps
(spec, review C05). The player's range lives with the world's vision data, not with the player's combat values,
because a world without combat still has a player view.

**Alternatives considered**: per-kind ranges in a dictionary inside `VisionResource` keyed by kind id (two places to
keep in sync with the kind list); the player's range on `CombatantResource` (missing in worlds without combat).

## R6 Enemy perception and the last known cell

**Decision**: with vision, each enemy has a last known cell (`MapState.last_known`, `WorldEngine.NO_CELL` for none).
When an enemy of the current map acts (in turn order, after the player's action and the enemies before it):
1. If it sees the player (R1, its kind's range): set `last_known` to the player's cell; attack when next to the
   player (with combat), otherwise step toward the player (Spec 001 step).
2. Otherwise, if it has a last known cell: step toward it; when the step lands on it, clear it (arrival); when the
   step is refused (the step returns its own cell), clear it (it stays this turn). In both cases the walk home
   starts on its next action. (Defensive: an enemy that already stands on its last known cell clears it and steps
   home; this cannot normally happen, because a last known cell is a cell the player stood on.)
3. Otherwise step toward home (stays when it is home).

Enemies of other maps follow steps 2 and 3 (they never see the player). Without vision the Spec 002 and Spec 003
rules stay.

**Rationale**: FR-006, FR-007 and the owner's answer Q1 (spec Clarifications). Clearing on arrival keeps one step
per action and lets no expired memory survive into the next action (a crossing right after the arrival finds no
memory, design review C02); clearing on a refused step bounds the search (expectations review C04).
The step toward the player when seen is the Spec 001 step, so the chase itself is unchanged.

**Alternatives considered**: a give-up counter of N refused steps (more state, the owner preferred the simplest
rule); keep the last known cell after a refused step and wait (could wait forever behind a wall).

## R7 Departure check and pursuit

**Decision**: in `try_move`, when the move crosses an edge of a world with vision, before the player leaves the
departure cell every enemy of the departure map checks sight of the player on that cell; each one that sees updates
its `last_known` to the departure cell. Then `_start_pursuit` takes only enemies within `pursuit_distance` that
have a last known cell. A pursuer carries no last known cell; it joins the new map with none (`MapState.add` with
`NO_CELL`). Enemies that stay walk to their last known cell (the departure cell, or an older one) as in R6.

**Rationale**: FR-008, owner answer Q2 and review C02 / C07: the check must happen before the player is gone, since
sight never crosses a map edge, and it updates every enemy's memory regardless of distance.

**Alternatives considered**: deciding pursuit from the last known cells of the previous turn only (misses an enemy
that sees the player only on the departure cell); updating only enemies within the pursuit distance (review C07).

## R8 Visible and remembered cells in the state

**Decision**: `WorldState.visible` is a `PackedByteArray` of `width * height` (1 = visible) for the current map,
recomputed by `WorldEngine` at the end of every turn, after a crossing and in `reset`/`_init`. Each `MapState` gets
`seen`, a `PackedByteArray` of the same size (1 = seen since the restart); after every view update the visible cells
are added to the current map's `seen`. Both are copied by `duplicate_state` and compared by `equals` (SC-003). The
view is updated at the end of every turn, the fatal turn included, from the player's final cell and map (design
review C01); after defeat no turn runs, so the view stays until restart (spec edge case).

**Rationale**: byte arrays of at most 880 entries are cheap to copy and compare, index by `y * width + x`, and keep
the state a plain value for replays. Keeping `visible` in the state (instead of only in a node) lets the rule tests
and the selection queries read it.

**Alternatives considered**: a `Dictionary` of cells (slower to compare, order-dependent printing); computing
`visible` on demand in every query (repeated work per turn, and the demo draws it every frame request).

## R9 Selection and attacks only on visible enemies

**Decision**: with vision, `WorldEngine.enemy_ids`, `targets` and `enemy_at` skip enemies whose cell is not visible;
`attack` refuses (false, nothing changed) a target cell that is not visible. `WorldDemo` already calls
`targeting.keep_only(world_engine.enemy_ids())` after every turn, so a selected enemy that left the view is
deselected with no new node logic (FR-005). `enemy_cell(id)` stays unfiltered (it finds the selected enemy).

**Rationale**: the filter lives in the rules, where it is tested without the screen (FR-011); the demo keeps its
Spec 003 flow.

**Alternatives considered**: filtering in `WorldDemo` (node logic, harder to test); keeping a selected enemy that is
out of view and refusing the attack (against FR-005).

## R10 Drawing the fog

**Decision**: `WorldEngine.cell_states()` returns a `PackedByteArray` (0 unknown, 1 remembered, 2 visible) for the
current map; empty without vision. `MapView.show_state` gets an optional `cell_states` argument: empty draws as
before; otherwise unknown cells are drawn in `unknown_color` (near black), remembered cells in the floor or wall
color mixed toward black by `remembered_dim` (0.55), and enemies only on visible cells. `MapView.enemy_drawn(index)`
and `cell_state(cell)` expose what is drawn for scene tests.

**Rationale**: placeholder art (spec assumption), no new assets; the decision of what is visible stays in the rules,
`MapView` only maps states to colors. The accessors let headless scene tests check FR-004 without reading pixels.

**Alternatives considered**: a shader or a `CanvasModulate` fog layer (art work for later); drawing in `WorldDemo`.

## R11 Performance

**Decision**: `Vision.visible_cells` only tests cells in the bounding square of the range around the viewer, clipped
to the map; enemy perception is one `sees` call per enemy action. A headless test builds the SC-005 workload (40 x 22
map with walls, 12 enemies, player range 8, enemy range 6), plays 110 `wait()` turns, and records for each turn
every enemy's cell before the turn (the cell it stands on when it acts and checks sight, since in a wait turn only
the enemy itself moves it before its action) and the player's cell after the turn (the view position); for the last
100 turns it times exactly the engine's work (`Vision.visible_cells` from the player's cell plus one `Vision.sees`
per enemy from its pre-step cell) with `Time.get_ticks_usec()`; the median must be under 5 ms. No timing code goes
into `scripts/core/`.

**Rationale**: SC-005 and review C06. The bounding square keeps the player view at about 300 lines for range 8. The
timing test is the only timing assertion in the suite; it measures our code only, after warm-up, by median. It runs
locally and in `ci/gdunit` on GitHub runners (spec SC-005); whether the runners stay well under 5 ms is not yet
measured, so a failure there is reported to the owner and the threshold is never raised (Constitution III).

**Alternatives considered**: caching views per cell (memory and invalidation for no need); measuring whole turns
(includes combat rolls and movement, not what SC-005 names).

## R12 Test map of requirements

| Item | Test |
| --- | --- |
| FR-001, US1 1-3, R2, R3 | `tests/core/vision_test.gd`: range circle, walls seen not through, corner gaps, map edges |
| FR-002, SC-001 | `tests/core/vision_symmetry_test.gd`: `sees` is `in_range` (symmetric, checked for every offset and range 1..40) and a range-independent line part (checked once per pair of cells on small test maps and every shipped demo map), so every range 1..40 is covered; `sees` directly for every pair and range on the small maps, and the production `sees` in both directions at range 40 (and against that decomposition) for every pair on each shipped map; `visible_cells(a)` contains `b` exactly when `sees(a, b)` |
| FR-003, US1 4, 7, 8 | `tests/core/world_vision_test.gd`: remembered cells after moves, map changes, restart |
| FR-004, US1 4-5 | `tests/scenes/world_demo_vision_test.gd`: cell states and drawn enemies through `MapView` accessors |
| FR-005, US1 5-6 | `tests/core/world_vision_select_test.gd` (queries, attack refusal) and the scene test (deselect after a turn) |
| FR-006, FR-007, US2 1-2, 4-7, 9 | `tests/core/world_perception_test.gd`: chase when seen, home when not, last known cell, refused step forgets, attack when adjacent |
| FR-008, US2 8 | `tests/core/world_vision_pursuit_test.gd`: departure check, eligible and ineligible enemies, older memory overwritten (C07), pursuer without memory |
| FR-009, US3, SC-006 | `tests/core/world_vision_parser_test.gd` (one test per message), `tests/data/demo_world_test.gd` (+ vision data), `tests/core/world_vision_data_test.gd` (every documented value reaches the rules) |
| FR-010, SC-003, SC-004 | `tests/core/world_vision_replay_test.gd`: 200+ actions with crossings and attacks, replay equal every turn; per turn: no non-visible enemy selectable, every step consistent with R6 |
| SC-005 | `tests/core/vision_performance_test.gd` (R11) |
| SC-002 | owner playtest (not automatable: "can pass an enemy" is a judgment of play) |
| Spec 002/003 unchanged | every existing suite runs unchanged (worlds without vision, R4) |
