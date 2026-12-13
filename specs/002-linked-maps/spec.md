# Feature Specification: Joined Maps and Switching

**Feature Branch**: `002-linked-maps`

**Created**: 2026-12-13

**Status**: Implemented

**Input**: User description: "002 Joined maps and switching (TODO.md stage 5, Spec 002): a world of several small maps, moving across map edges, loading / unloading maps (evaluate LDtk + LDtk Importer on 4.7), ending with a demo."

## Clarifications

### Session 2026-12-13

- Q: How are maps placed relative to each other? → A: Every map has the same size and sits on one cell of a world
  grid; at most one neighbor per side.
- Q: Where are a map's enemies when the player returns? → A: Enemies within 6 cells of the crossed edge pursue into
  the new map (moving one cell per turn, crossing the edge being one of the steps) and belong to it from then on; the
  others walk back toward their home cells one cell per turn while the player is away. The fill-in details (wall at
  the arrival cell, pursuers in transit, greedy walk home, computing the walk on return) were confirmed by the owner.
- Q: Adopt LDtk or only evaluate it? → A: Only evaluate (LDtk, Tiled + YATI, built-in TileMapLayer, text rows), with
  differences, performance, ease of editing and level of detail of the finished maps listed in detail.
- Q: Pursuers' homes on the arrival cell would block an opening for good; how to avoid blocked openings? → A: Both
  (owner, after the US1 playtest): a pursuer's home moves one step inward from its arrival cell, and a player whose
  facing cell holds an enemy arrives on the nearest free cell of the same opening instead (refused only when the
  whole opening is taken).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Walk from one map into the next (Priority: P1)

The world is made of several small maps that join at their edges. When the player stands on a floor cell at the edge
of the current map and moves off that edge, and a neighboring map lies in that direction, the character appears on the
matching edge cell of the neighboring map and the screen shows that map instead. Crossing an edge is an ordinary move:
it spends one turn, and the turn counter keeps counting across maps. A move off an edge with no neighbor in that
direction is refused as in Spec 001.

**Why this priority**: Crossing from map to map is what turns one room into a world; every later spec (respawn rules,
procedural maps, quests, saving) assumes a world of several maps. On its own it is a playable slice: the player can
explore every map of the demo world.

**Independent Test**: Start the demo, walk to an open edge, step across it and see the neighboring map with the
character on the matching cell; walk back the same way. The crossing rules can also be checked automatically on small
hand-made worlds.

**Acceptance Scenarios**:

1. **Given** the player stands on an open floor cell on the right edge of map A, map B lies to the right of A, and the
   matching cell on B's left edge is free floor, **When** the player presses the right arrow (or D), **Then** the
   screen shows map B, the character stands on that matching cell and the turn counter has gone up by one.
2. **Given** the player stands on the top edge of a map with no neighbor above, **When** the player presses the up
   arrow (or W), **Then** nothing happens and the turn counter does not change.
3. **Given** the matching cell on the neighboring map is a wall, **When** the player tries to cross, **Then** the move
   is refused, the current map stays on screen and no turn is spent.
4. **Given** the player has just crossed from A to B, **When** the player presses the opposite direction, **Then** the
   character is back on the cell of A it left from and the screen shows map A.
5. **Given** the player is on any map, **When** the player looks at the screen, **Then** the name of the current map
   is shown together with the turn counter.

---

### User Story 2 - Enemies pursue across edges, the rest walk home (Priority: P2)

Every map has its own enemies, placed in its data. When the player crosses an edge from map A into map B, every enemy
of A that is at most 6 cells away from the crossed edge pursues: it leaves A and, once the player has spent as many
more turns on B as it was cells away from that edge (exact timing in Edge Cases), appears on B's entry edge, on the cell facing the one it would have crossed from; from then on it
is an enemy of B. An enemy that cannot appear because its cell is taken waits and tries again the next turn. The
enemies of A that do not pursue stay on A and, while the player is away, walk back toward their starting cells one
cell per turn; when the player returns, they stand where that walk has taken them. Only the enemies of the map the
player is on act on screen.

**Why this priority**: Separate enemy sets make maps feel like different places; pursuit makes crossing an edge a
real tactical choice (an enemy close behind follows, a distant one gives up), and the walk home keeps maps from being
reset or exploited by stepping out and back in. It builds on the turn order of Spec 001 and prepares the respawn rules
of Spec 008 and the enemy AI of Spec 005.

**Independent Test**: In the demo, lure an enemy close to an edge and cross: after a few turns it appears on the new
map; cross again with every enemy far from the edge and none follows; come back after several turns and see the
enemies left behind closer to (or on) their starting cells. The rules can also be checked automatically.

**Acceptance Scenarios**:

1. **Given** the player crosses from map A into map B, **When** the crossing turn finishes, **Then** the enemies
   already on B have each acted once in their fixed order, and no enemy of A acts on B in that turn.
2. **Given** an enemy of A is 3 cells away from the edge the player crosses, **When** the player crosses into B and
   spends 3 more turns there, **Then** that enemy stands on B's entry edge, on the cell facing its column or row, and
   acts as an enemy of B from the next turn on.
3. **Given** an enemy of A is 7 cells away from the crossed edge (and close to another edge), **When** the player
   crosses into B, **Then** that enemy stays on A.
4. **Given** a pursuing enemy is due to appear on B but its arrival cell is a wall, **When** its turn to appear comes,
   **Then** it appears on the nearest floor cell of B's entry edge instead (waiting a turn while that cell is taken),
   and if that edge has no floor cell it does not pursue and stays on A.
5. **Given** the player left A with an enemy 5 cells from its starting cell (and nothing in its way), **When** 3
   turns have passed since the player left (the crossing turn included), **Then** that enemy is 2 cells from its
   starting cell, and after 5 or more turns it is on its starting cell; when the player comes back, the enemy starts
   from where its walk has taken it.
6. **Given** an enemy of B stands on the cell where the player would arrive and the opening has another free floor
   cell, **When** the player crosses into B, **Then** the player arrives on the nearest free cell of that opening;
   **Given** every cell of the opening holds an enemy, **When** the player tries to cross, **Then** the move is
   refused and no turn is spent.
7. **Given** a pursuer has appeared on B's entry edge, **When** the player leaves B by another edge, **Then** the
   pursuer walks to a home cell inside B (not on the edge) and never blocks the opening it came through.

---

### User Story 3 - Restart the world and get the same result every time (Priority: P3)

Restart returns the whole world to its starting state: the player on the world's starting map and cell, every map's
enemies on their starting cells, the turn counter at 0. Playing the same keys from the start always gives the same
result, including which map the player is on. A world whose data is broken is refused with a message that names the
problem, before the game starts.

**Why this priority**: Restart and determinism are what the replays, seeded worlds and saves of later specs rely on;
checking the world data catches mistakes as soon as more maps are added by hand.

**Independent Test**: Play across several maps, press restart and see the starting map and state; replay the same key
sequence twice, automatically, and compare the final states; load a deliberately broken world and read the message.

**Acceptance Scenarios**:

1. **Given** the player is on a different map than the starting one at turn 30, **When** the player presses restart,
   **Then** the starting map is shown, the character is on the world's start cell, every map's enemies are on their
   starting cells and the counter shows turn 0.
2. **Given** the same world and the same sequence of key presses that crosses maps several times, **When** the
   sequence is played twice, **Then** both runs end on the same map with every actor on the same cell and the same
   turn count.
3. **Given** world data in which two maps claim the same place, or a map has no rows, or maps differ in size, or the
   world has no player start or more than one, **When** the game starts, **Then** it shows a message naming each
   problem instead of starting.

---

### Edge Cases

- Every map has the same size and sits on one cell of a world grid, so each map has at most one neighbor per side,
  and a cell on an edge faces exactly one cell on the neighbor's opposite edge (same row for left and right, same
  column for up and down). A floor cell facing a wall is valid: crossing there is refused like a move into a wall.
- A map with no neighbor at all is valid; it is simply a closed room.
- Distance to an edge is the number of single-cell steps from the enemy's cell to the nearest cell of that edge. A
  pursuer moves like any enemy, one cell per turn, and stepping across the edge is one of those steps, counted from
  the crossing turn: an enemy n cells from the edge appears at the end of the (n + 1)-th turn, the crossing turn
  being the first. An enemy standing on the edge (0 away) appears at the end of the crossing turn itself, right
  behind the player; one 3 cells away appears after the player has spent 3 more turns on the new map.
- Pursuers in transit belong to the map they head for: if the player leaves B before a pursuer has appeared, it still
  appears on B at its turn, and the walk-home rule then applies to it like any enemy of B that the player is away from.
- A pursuer that has appeared on B takes as its home the first floor cell inward from its arrival cell (along the
  crossing direction) that is not on any edge of B; if a wall comes first, its home is the arrival cell. So no
  pursuer settles on an opening.
- An opening is a run of consecutive floor cells on an edge. When the player's facing cell holds an enemy, the player
  arrives on the nearest free floor cell of the opening that contains the facing cell (smaller index on a tie); a
  facing cell that is a wall still refuses the crossing.
- When the player crosses back from B to A, the enemies of B within 6 cells of that edge (pursuers included) pursue
  into A under the same rule.
- Several pursuers due to appear in the same turn appear in the order they started pursuing (for one crossing, the
  turn order of the map they left; across crossings, the earlier crossing first); one that finds its cell taken waits
  a turn.
- The walk home uses the step rule of Spec 001 with the home cell as the target, so an enemy whose way home is blocked
  by a wall stops there (pathfinding is Spec 005). An enemy standing on an edge cell may block a later crossing into
  its map (FR-005).
- A map that no crossing can reach from the starting map is valid but reported as a warning, because it is probably a
  mistake.
- A held direction key that carries the player across an edge keeps repeating on the new map at the same pace; it
  never makes the player cross twice in one turn.
- Enemies never cross an edge on their own: an enemy leaves its map only as a pursuer, at the moment the player
  crosses; an enemy standing on an edge while the player is already on the other side stays where it is.
- The player start and every enemy start are checked per map with the rules of Spec 001 (on floor, inside the map,
  one actor per cell); only one map in the whole world may hold the player start.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The game MUST hold a world of several maps of one common size, each with the cells, size limits and actor
  starts of Spec 001, each placed on its own cell of a world grid; the world MUST be defined as data that can be
  changed without changing program code.
- **FR-002**: Exactly one map of the world MUST hold the player start; every map MAY hold enemy starts.
- **FR-003**: The game MUST refuse invalid world data (two maps on one world cell, a map without rows, maps of
  different sizes, no player start or more than one, any map that breaks the map rules of Spec 001) with a message
  naming every problem, and MUST warn about maps that cannot be reached from the starting map. Neighbors follow from
  the world grid, so a link to a missing map cannot be written and needs no message.
- **FR-004**: A player move off the edge of the current map MUST, when a neighboring map lies in that direction and the
  facing cell on it (same row, or same column) is floor, place the player on that cell, or, when an enemy stands
  there, on the nearest free floor cell of the same opening (see Edge Cases), and make that map the current map.
- **FR-005**: A move off an edge with no neighbor, or whose facing cell is a wall, or whose whole opening is
  occupied by enemies, MUST be refused and MUST NOT spend a turn.
- **FR-006**: Crossing an edge MUST spend exactly one turn, like any other move; the turn counter MUST be one counter
  for the whole world.
- **FR-007**: After each spent player turn, the enemies of the current map MUST act, each exactly once, with the turn
  order and enemy rule of Spec 001; pursuers that appear in that turn act from the next turn on.
- **FR-008**: When the player crosses an edge, every enemy of the map left behind that is at most 6 cells from the
  crossed edge MUST pursue: it MUST appear on the facing cell of the new map's entry edge at the end of the
  (n + 1)-th turn counted from the crossing turn, n being its distance to that edge (see Edge Cases; the nearest
  floor cell of that edge when the facing cell is a wall; one turn later when the cell is taken), and MUST belong to
  the new map from then on. Pursuit distance (6) MUST be data, not code.
- **FR-009**: Enemies that do not pursue MUST stay on their map; while the player is away from that map, each MUST
  walk one cell per turn toward its home cell with the step rule of Spec 001, so that on the player's return they
  stand where that walk has taken them.
- **FR-010**: Only the current map MUST be shown; the screen MUST change to the new map in the same update in which the
  crossing turn is shown.
- **FR-011**: The name of the current map MUST be visible on screen together with the turn counter, shown through the
  translation system (Traditional Chinese and English text).
- **FR-012**: Restart MUST return the whole world to its starting state: the starting map, the player start, every
  map's enemy starts and turn 0.
- **FR-013**: Given the same world and the same sequence of player inputs, the game MUST always produce the same
  current map, the same actor positions on every map and the same turn count.
- **FR-014**: The world, crossing, pursuit and walk-home rules MUST be usable without the screen (no window, no
  input device), so that automated checks can drive them directly; SC-003 measures how many scenarios those checks
  cover.
- **FR-015**: All visuals MUST stay placeholders (the colored squares of Spec 001).
- **FR-016**: Maps that are not current MUST NOT need to be shown or kept ready for display; only what FR-008 and
  FR-009 need (enemy cells, home cells, pursuers in transit) MUST be kept about them.
- **FR-017**: The feature MUST end with a demo world of at least four maps that the owner can start from VS Code and
  play with the keyboard, replacing the single-map demo of Spec 001 as the main scene.

### Key Entities

- **World**: the maps, the common map size, the world grid cell of each map and the pursuit distance; the starting map
  is the one holding the player start.
- **Map**: as in Spec 001 (cells, size, enemy starts), plus a name shown to the player and its world grid cell; its
  neighbors are the maps on the adjacent world grid cells.
- **Enemy**: as in Spec 001, plus the map it belongs to and its home cell (its start cell, or the cell inward from its arrival
  cell after a pursuit).
- **Pursuer in transit**: an enemy that has left one map and will appear on another at a known turn on a known cell.
- **Map state**: the enemy positions and home cells of one map.
- **World state**: the current map, the player cell on it, every map state, the pursuers in transit and the turn count;
  what restart returns to and what two identical runs must agree on.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: The owner can start the demo from VS Code and visit every map of the demo world with the keyboard on the
  first try, without instructions beyond the key list shown in the demo.
- **SC-002**: Crossing into another map shows the new map, the character and the turn counter within a tenth of a
  second, with no visible stutter on the owner's machine.
- **SC-003**: 100% of the acceptance scenarios above pass as automated checks that run without showing the game.
- **SC-004**: Replaying the same sequence of at least 200 key presses that crosses maps at least 10 times gives
  identical final states in 100% of runs.
- **SC-005**: In 100% of checked turns, no actor ends inside a wall, outside its map, or on another actor's cell, and
  every enemy is on exactly one map or in transit to exactly one map.
- **SC-006**: Adding a map to the world, or changing how maps are placed, changes the demo after a restart of the game,
  with no program change.

## Assumptions

- The demo world is hand-made (procedural maps are Spec 009) and small enough (a handful of maps) that keeping all of
  it in memory is no concern; "loading and unloading" means that only the current map is active and shown.
- Map editing tools are only evaluated in this feature (owner decision): the maps keep the text-row format of
  Spec 001. The plan's research compares LDtk (with its Godot 4.7 importer), Tiled (with the YATI importer) and
  Godot's built-in TileMapLayer editor against the text rows, listing in detail their differences, performance,
  ease of editing and the level of detail of the finished maps, as well as licence, version pinning and format
  migration. Adopting a tool, if the evaluation favours one, is a later feature.
- Enemies of maps the player is not on do nothing but walk home (and pursuers arrive); they never chase or attack
  off screen. The walk home may be worked out when the player returns rather than turn by turn, as long as the result
  is the same. Respawn rules are Spec 008.
- Pursuit is this spec's only cross-map enemy behavior; smarter pursuit (paths around walls, giving up, searching)
  belongs to enemy AI (Spec 005) and perception (Spec 004): here every enemy within the distance follows, whatever it
  can see.
- No transition effect (fade, slide) is required; the new map simply replaces the old one in the same update that
  shows the crossing turn (FR-010).
- The camera shows one whole map at a time, as in Spec 001; scrolling worlds are out of scope.
- Map names are translation keys with Traditional Chinese and English text.
- Nothing is saved; closing the demo loses the state (saving is Spec 013).
- No field of view (Spec 004), no combat (Spec 003), no pathfinding (Spec 005).
- The demo runs on the owner's Windows machine; other platforms are not checked in this feature.
