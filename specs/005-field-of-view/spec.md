# Feature Specification: Field of View

**Feature Branch**: `005-field-of-view`

**Created**: 2026-12-15

**Status**: Draft

**Input**: User description: "Spec 005 field of view: player and NPC field of view on the grid map". Roadmap entry
(TODO.md): "player field of view (visible cells, fog of war, remembered terrain) and NPC perception (sight ranges,
line of sight through walls), one symmetric visibility rule in `scripts/core/` → demo".

**Game Design Pillars**: 1 (Every step is a decision: what the player cannot see is a risk to weigh, and a wall
between the player and an enemy now matters for both) and 2 (The world is made of small maps: each map is explored
cell by cell instead of being known at a glance).

## Clarifications

### Session 2026-12-15

- Q: What does an enemy do after it loses sight of the player? → A: It first walks to the last cell where it saw
  the player (its "last known cell"); if it reaches that cell without seeing the player again, it forgets the player
  and walks home as in Spec 002. Seeing the player again at any point makes it chase again. (Expectations review
  2026-12-15: a refused step toward the last known cell also makes it forget; an enemy that does not see the player
  never steers by the player's actual cell; pursuit eligibility is decided before the player leaves the departure
  cell.)
- Q: Which enemies pursue across a map edge? → A: Only enemies within the pursuit distance of the crossed edge that
  are chasing the player at the moment of the crossing: those that see the player, and those still walking to their
  last known cell. An enemy that does not see the player and is not on its way to a last known cell stays.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - See only what the character can see (Priority: P1)

In the world demo the player no longer sees the whole map. Cells within the player's sight range and not hidden
behind walls are visible and drawn as now. Cells the player saw before but cannot see now are drawn dimmed, showing
the terrain (walls and floor) as it was remembered but no enemies. Cells never seen are drawn dark. The view is
updated after every turn, after a map change and after a restart. Only visible enemies can be selected, cycled
through or auto-targeted.

**Why this priority**: The view is the visible half of the feature and is already playable on its own: exploring a
map becomes a series of decisions about where to look next, even while enemies still behave as in Spec 003.

**Independent Test**: In the world demo, walk along a wall and see the cells behind it stay dark; walk away from a
room and see it stay dimmed without its enemies; change map and come back to find the remembered cells still
dimmed. Automatically: visibility rule tests on small fixed maps and scene tests of the drawn cell states.

**Acceptance Scenarios**:

1. **Given** the player on a map, **When** the view is drawn, **Then** every cell is in exactly one of three states:
   visible, remembered or unknown, and the player's own cell is visible.
2. **Given** a floor cell within the player's sight range with no wall between it and the player, **When** the view
   is computed, **Then** that cell is visible; **given** a cell behind a wall or beyond the sight range, **Then** it
   is not visible.
3. **Given** a wall cell within the player's sight range, next to a visible floor cell on the line from the player,
   **When** the view is computed, **Then** the wall itself is visible (walls are seen, not seen through); a wall
   beyond the sight range stays unseen like any other cell.
4. **Given** a cell that was visible on an earlier turn and is not visible now, **When** the view is drawn, **Then**
   it is drawn as remembered terrain and no enemy is drawn on it, even if an enemy stands there.
5. **Given** an enemy on a visible cell, **When** the view is drawn, **Then** it is drawn as in Spec 003; **given** an
   enemy on a cell that is not visible, **Then** it is not drawn and cannot be clicked, cycled to or auto-targeted.
6. **Given** a selected enemy that leaves the player's view at the end of a turn, **When** the turn ends, **Then**
   the selection is removed.
7. **Given** the player leaves a map and returns later, **When** the map is drawn again, **Then** the cells
   remembered on the earlier visit are still remembered.
8. **Given** a restart, **When** the world is rebuilt, **Then** every remembered cell of every map is forgotten and
   only the cells visible from the start cell are known.

---

### User Story 2 - Enemies notice the player only when they can see them (Priority: P2)

An enemy chases the player only when it can see the player: within its own sight range and with no wall in between.
The line rule is the same one the player uses and it is symmetric: if an enemy can see the player's cell from its
own cell at some range, the player can see the enemy's cell from the player's cell at that range. An enemy that
loses sight of the player walks to the last cell where it saw the player; if the player is not seen there either, or
the way there is blocked, it gives up and walks home. An enemy that does not see the player never uses the player's
actual position. Only enemies that are chasing follow the player across a map edge.

**Why this priority**: With perception, walls and distance become cover, and sneaking past an enemy becomes a
choice. It needs the visibility rule of User Story 1, but the view alone is already a playable step.

**Independent Test**: In the demo, stay behind a wall near an enemy and see that it does not come; step into its
line of sight and see it start chasing. Automatically: rule tests of enemy decisions with and without sight on fixed
maps.

**Acceptance Scenarios**:

1. **Given** an enemy within its sight range of the player with no wall between them, **When** it acts, **Then** it
   chases (or attacks when next to the player) as in Spec 003.
2. **Given** an enemy that does not see the player (beyond its sight range, or a wall between them) and has no last
   known cell, **When** it acts, **Then** it steps toward its home cell (or stays when it is home), wherever the
   player stands, even when that step happens to bring it closer to the player.
3. **Given** any two cells and a range, **When** visibility is checked from either cell, **Then** both checks give the
   same answer (symmetry).
4. **Given** an enemy next to the player (one of the four neighbor cells), **When** it acts, **Then** it always sees
   the player and attacks as in Spec 003.
5. **Given** an enemy that does not see the player now and still has a last known cell (it saw the player earlier
   and has not forgotten them since, scenarios 6 and 9), **When** it acts,
   **Then** it steps toward its last known cell (the cell where it last saw the player), regardless of where the
   player actually is (for example when the unseen player stands beyond that cell in the same corridor).
6. **Given** an enemy that reaches its last known cell and still does not see the player, **When** it acts on later
   turns, **Then** it has forgotten the player and walks toward its home cell as in Spec 002.
7. **Given** an enemy walking to its last known cell or home, **When** it sees the player again, **Then** its last
   known cell is updated and it chases again.
8. **Given** the player crosses a map edge, **When** enemies of the left map are considered for pursuit, **Then**
   only enemies within the pursuit distance of the crossed edge that, before the player moves, see the player on
   the departure cell or have a last known cell pursue; every other enemy stays on its map. An enemy that sees the
   departure cell but had no last known cell pursues; the same enemy with a wall in between does not.
9. **Given** an enemy walking to its last known cell whose step is refused on a turn (a wall in the greedy direction
   and its fallback, or another enemy on the cell), **When** that turn ends, **Then** it has forgotten the player and
   from the next turn walks home; if it sees the player again, it chases again.

---

### User Story 3 - Tune sight ranges from data (Priority: P3)

The owner sets the player's sight range and each enemy kind's sight range in the data files, without touching code,
and the demo uses them on the next run. Invalid values are reported like other world data errors.

**Why this priority**: Values in data are a constitution rule and the base of later balancing (lighting, stealth,
night), but the rules work with built-in example values first.

**Independent Test**: Change the player's sight range in the data file, run the demo and see a larger or smaller
visible area. Automatically: tests of the shipped data files and of invalid sight values.

**Acceptance Scenarios**:

1. **Given** a changed sight range in a data file, **When** the demo starts, **Then** the new value is used.
2. **Given** a sight range below 1 or above 40 (the largest allowed map width, a fixed bound that does not depend on
   the loaded maps), **When** the world loads, **Then** the demo shows the data error instead of the map, with a
   message naming the value; 1 and 40 are accepted on any map size.

---

### Edge Cases

- Map edges block sight: the player never sees into a neighbor map, and enemies on a neighbor map never see the
  player. After a crossing, the new map's view is computed from the arrival cell before the next input.
- Enemies, the player and pursuers do not block sight; only walls do. A wall cell can be visible but nothing behind
  it along the same line is.
- Diagonal gaps: a line that passes exactly between two walls touching at a corner is blocked (no seeing through a
  diagonal crack); the plan fixes the exact line rule, and the symmetry requirement holds for it.
- The sight range is a distance in cells; the area within range is roughly round, not a square or a diamond (the
  plan fixes the distance measure and documents it).
- Remembered terrain is what the cell held when last seen; walls do not change in this feature, so remembered
  terrain is always correct terrain. Remembered cells never show enemies.
- Pursuers in transit and enemies on other maps are never visible and never selectable.
- A ranged attack still needs its line of fire (Spec 003) and now also a visible target; since only visible enemies
  can be selected, an attack on an unseen enemy cannot be chosen. A selected enemy that steps out of view during the
  enemies' turn is deselected at the end of that turn (acceptance scenario 1.6).
- The player's own cell and the four neighbor cells are always visible when they are floor or wall (sight range is
  at least 1), so an adjacent enemy is always seen and can always be selected.
- An enemy with a last known cell that is too far from the crossed edge to pursue stays on its map: on every later
  turn it steps toward its last known cell until it reaches it or a step is refused, then forgets the player and
  walks home. This is the one movement rule for every enemy on every map (FR-007); enemies on maps the player is not
  on never see the player, so they never gain a new last known cell.
- A last known cell can be next to a wall or in a dead end, or another enemy can stand in the way; the greedy step
  then cannot move. One refused step is enough to forget the player (scenario 2.9), whether the obstacle is a wall or
  an enemy that would have moved later, so no enemy waits forever. Pathfinding around obstacles is Spec 006.
- Timing of perception: each enemy checks whether it sees the player at the moment it acts, after the player's
  action and the steps of the enemies before it in turn order. For a crossing, every enemy of the departure map
  checks sight once, before the player leaves the departure cell; the check updates last known cells for all of
  them, also those too far from the edge to pursue, which then walk to the departure cell before going home.
- Defeat: the view of the fatal turn is computed from the player's final cell and map (also after a move or a
  crossing in that turn), then stays as it is until restart, since no further turn runs.
- The Spec 001 one-map demo (`grid_demo`) keeps its Spec 001 rules: no field of view there.
- A world without combat data (Spec 002 worlds) still gets field of view, using the sight ranges given by the world
  data's defaults.
- A world whose data has no field-of-view section keeps the Spec 003 rules: the whole map is visible and enemies
  always chase. Field of view is switched on per world by its data, like combat (plan, research.md R4).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The game MUST compute, after every turn, map change and restart, the set of cells of the current map
  visible to the player: cells within the player's sight range with an unblocked line from the player's cell. Walls
  block lines; a wall cell itself can be visible.
- **FR-002**: Visibility MUST be symmetric: for any two cells A and B of a map and any range, "A sees B" MUST equal
  "B sees A". The same rule MUST be used for the player's view and for enemy perception.
- **FR-003**: The game MUST remember, per map, every cell the player has seen; remembered cells MUST persist across
  map changes and MUST be cleared by restart.
- **FR-004**: The world demo MUST draw every cell in one of three states: visible (as in Spec 003), remembered
  (dimmed terrain, no enemies) and unknown (dark). Enemies MUST be drawn only on visible cells.
- **FR-005**: Selecting by click, cycling and auto-targeting MUST consider only enemies on visible cells; a selected
  enemy that is not visible at the end of a turn MUST be deselected. An attack on a cell that is not visible MUST be
  refused (no turn passes, nothing changes).
- **FR-006**: An enemy on the current map MUST chase or attack the player only when it sees the player (within its
  own sight range, unblocked line), checked at the moment it acts. An enemy next to the player MUST always see the
  player.
- **FR-007**: Each enemy MUST keep a last known cell (none at the start), set to the player's cell whenever it sees
  the player. An enemy that does not see the player MUST choose its step from its last known cell or its home only,
  never from the player's actual cell: with a last known cell it steps toward that cell; without one it steps toward
  its home as in Spec 002. The last known cell MUST be cleared when the enemy's step lands on it (one step per
  action; the walk home starts on its next action), or when its step toward it is refused (no move possible that
  turn). This rule applies to enemies on every map.
- **FR-008**: When the player crosses a map edge, before the player leaves the departure cell, every enemy of the
  departure map MUST check whether it sees the player on the departure cell, and every enemy that does MUST set its
  last known cell to the departure cell (FR-007), whatever its distance to the edge. Then only enemies within the
  pursuit distance of the crossed edge that have a last known cell MUST become pursuers; others MUST stay on their
  map, and those that stay walk toward their (possibly updated) last known cell as in FR-007. A pursuer that arrives on the
  new map has no last known cell until it sees the player there.
- **FR-009**: The player's sight range and every enemy kind's sight range MUST be read from data files; a world
  without combat data MUST take them from the world data. A sight range MUST be a whole number from 1 to 40
  inclusive, independent of the loaded map sizes. Invalid values MUST be reported as English messages naming the
  value and the demo MUST show the data error instead of the map.
- **FR-010**: The visibility rule and enemy perception MUST be deterministic (no randomness): the same world data and
  the same actions after a restart MUST give the same views, the same remembered cells and the same enemy decisions.
- **FR-011**: The visibility and perception rules MUST be usable and testable without the screen, like the movement
  and combat rules.

### Key Entities

- **Sight range**: how far, in cells, a viewer can see; one for the player, one per enemy kind, with world defaults
  for worlds without combat. Stored in data files.
- **Visible cells**: the cells of the current map the player sees this turn; recomputed after every turn, map change
  and restart; not saved.
- **Remembered cells**: per map, the cells the player has ever seen since the last restart; part of the world state
  (map-state layer when saves arrive).
- **Enemy perception**: whether an enemy sees the player this turn, from its sight range and the shared visibility
  rule; decides whether it chases.
- **Last known cell**: per enemy, the cell where it last saw the player, or none; it steers the enemy after it
  loses sight and decides whether it pursues across an edge. Part of the world state, reset by restart.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: On every checked pair of cells on the shipped demo maps and a set of test maps, at every range from 1
  to 40, visibility from A to B equals visibility from B to A in 100 % of cases.
- **SC-002**: The owner can explore each of the four demo maps from unknown to fully remembered, and in a playtest
  can pass at least one enemy without being chased by keeping a wall between them.
- **SC-003**: After every turn of a replay of at least 200 actions (with map changes and attacks), the visible cells,
  remembered cells and enemy positions are identical to the first run in 100 % of turns.
- **SC-004**: In 100 % of checked turns, no enemy is drawn or selectable on a cell that is not visible; every enemy
  that saw the player when it acted chose its step or attack from the player's cell; every other enemy's step is
  the greedy step toward its last known cell, or toward its home when it has none, whatever the player's actual
  position.
- **SC-005**: The view after a turn appears with no noticeable delay on the largest allowed map: on a fixed 40 x 22
  test map with walls, 12 enemies, player sight range 8 and enemy sight range 6, after 10 warm-up turns, the median
  time of 100 turns spent computing the player's view and every enemy's perception is under 5 ms in the headless
  test run, both on the development machine and in the GitHub check.
- **SC-006**: Changing a sight range in a data file changes the demo's behavior on the next run with no code change,
  and every invalid sight value is reported with a message that names it.

## Assumptions

- Only walls block sight; there are no doors, windows, light levels, darkness or stealth values in this feature
  (light and night belong to later survival specs).
- Sight is all-around (no facing direction or vision cone); the player and enemies have no facing in this project yet.
- Remembered terrain is runtime state in this feature (no saves until Spec 014); the plan notes which save layer it
  belongs to.
- Enemies on maps other than the current one follow the same movement rule (FR-007): a last known cell first, home
  otherwise; since they never see the player, they only lose last known cells, never gain them.
- Enemy behavior beyond "see, then chase or follow the lost-sight rule" stays the greedy step of Spec 001; patrols,
  search patterns and pathfinding are Spec 006.
- The fog is drawn with the existing colored squares (dimmed and dark colors); no new art. No debug "reveal map"
  switch is added unless the owner asks.
- New player-facing text, if any (for example a HUD hint), uses new translation keys with `zh_TW` and `en` rows; the
  `zh_TW` text is confirmed by the owner before implementation.
