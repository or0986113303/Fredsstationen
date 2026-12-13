# Feature Specification: Grid Map and Turn-Based Movement

**Feature Branch**: `001-grid-turn-movement`

**Created**: 2026-12-13

**Status**: Implemented

**Input**: User description: "Spec 001 Grid map and turn-based movement (TODO.md stage 5): one small map made of square grid cells (floor and wall cells), the player moves one cell at a time in four directions (keyboard: arrow keys and WASD), walls and other actors block movement, every player move or an explicit wait advances the game by one turn, then simple enemies act in turn order (each enemy steps one cell toward the player when it can, otherwise waits), a turn counter is visible, placeholder art only (colored squares). Pure turn and grid logic lives in scripts/core/ without node dependencies and is unit tested with GdUnit4 first; presentation lives in scenes/ and scripts/nodes/. Deterministic: the same map and the same inputs give the same result. Out of scope: combat and damage, multiple maps, field of view, saving, real art. Ends with a demo scene that the owner can play from VS Code."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Walk the player around a small map (Priority: P1)

The player sees one small map that fits on the screen: floor cells, wall cells and their own character, each drawn as a
plain colored square. Pressing an arrow key or W, A, S, D moves the character exactly one cell in that direction. A
move into a wall or off the map does nothing. Every successful move advances the game by one turn, and a turn counter
on screen shows how many turns have passed.

**Why this priority**: Grid movement and the turn as the unit of time are the foundation of every later system
(combat, survival, building). On its own it is already a playable slice: the player can explore the map and see time
pass.

**Independent Test**: Start the demo, walk around with the keyboard, bump into walls and the map edge, and watch the
turn counter; the turn rules can also be checked automatically without showing the game.

**Acceptance Scenarios**:

1. **Given** the player stands on a floor cell with floor to the right and the counter shows turn 0, **When** the
   player presses the right arrow (or D), **Then** the character is one cell to the right and the counter shows turn 1.
2. **Given** a wall cell directly above the player, **When** the player presses the up arrow (or W), **Then** the
   character does not move and the turn counter does not change.
3. **Given** the player stands on the edge of the map, **When** the player presses the direction that leaves the map,
   **Then** the character does not move and the turn counter does not change.
4. **Given** any position, **When** the player presses the same direction key several times, **Then** the character
   moves one cell per press, as long as the way is free.

---

### User Story 2 - Enemies act after every player turn (Priority: P2)

The map also holds a few enemies, drawn in a different color. After every turn the player spends, each enemy acts
once, one after the other in a fixed order: it steps one cell toward the player when a step brings it closer and the
cell is free, otherwise it waits. Enemies never enter walls, never share a cell with another enemy, and never enter the
player's cell (there is no combat in this feature, so an enemy next to the player simply waits).

**Why this priority**: Enemies acting in turn are what make the world turn-based rather than merely grid-based; they
prove the turn order before combat (spec 003) and enemy AI (spec 005) build on it.

**Independent Test**: In the demo, move a few steps and watch every enemy close in by one cell per turn and stop next
to the player; the enemy rule can also be checked automatically on small hand-made maps.

**Acceptance Scenarios**:

1. **Given** an enemy three cells to the left of the player on an open row, **When** the player spends one turn,
   **Then** the enemy is two cells to the left of the player.
2. **Given** an enemy whose step toward the player is blocked by a wall on one axis but free on the other, **When**
   the player spends one turn, **Then** the enemy takes the free step if it brings it closer, otherwise it stays.
3. **Given** two enemies that would step into the same cell, **When** the player spends one turn, **Then** the enemy
   that acts first takes the cell and the second one acts on the updated map (another step that brings it closer, or
   it waits).
4. **Given** an enemy next to the player, **When** the player waits, **Then** the enemy stays where it is.
5. **Given** the player tries to move into a wall, **When** the move is refused, **Then** no enemy acts, because no
   turn was spent.

---

### User Story 3 - Wait, restart and get the same result every time (Priority: P3)

The player can spend a turn without moving (wait), so the enemies act while the character stays in place. The player
can restart the demo at any time, which puts the map, the character, the enemies and the turn counter back to their
starting state. Playing the same keys from the start always gives exactly the same positions and turn count.

**Why this priority**: Waiting is a basic tactical choice in any turn-based game; restart makes the demo easy to try
again; and deterministic results are what later features (seeded maps, saving, replays, automated tests) rely on.

**Independent Test**: Press wait and see the counter advance while enemies move; press restart and see the starting
state; replay the same key sequence twice, automatically, and compare the final states.

**Acceptance Scenarios**:

1. **Given** the counter shows turn 4, **When** the player presses the wait key, **Then** the character stays, every
   enemy acts once and the counter shows turn 5.
2. **Given** the player has moved and the counter shows turn 12, **When** the player presses restart, **Then**
   every actor is back on its starting cell and the counter shows turn 0.
3. **Given** the same map and the same sequence of key presses from the start, **When** the sequence is played twice,
   **Then** both runs end with every actor on the same cell and the same turn count.

---

### Edge Cases

- A key press while the previous turn is still being shown on screen is not lost and not doubled: either it is
  applied after the turn finishes, or it is ignored; it never makes an actor move twice in one turn.
- Two direction keys pressed at once: only one move happens in that turn.
- An enemy fully surrounded by walls and other enemies waits every turn without error.
- An enemy at equal distance on both axes from the player chooses the same step every time (a fixed tie rule), so
  results stay deterministic.
- A map whose layout is invalid (no player start, an actor placed on a wall, an actor outside the map, two actors on
  one cell, rows of different lengths) is refused with a clear message naming the problem instead of starting. A map
  format that cannot express a problem (for example one character per cell, so two actors cannot share a cell)
  needs no message for it.
- The map is entirely walled in: the player and enemies can never leave it.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The game MUST show one map made of square cells, each cell either floor or wall, small enough to be
  seen whole on the screen without scrolling.
- **FR-002**: The map layout (cells, player start, enemy starts) MUST be defined as data that can be changed without
  changing program code.
- **FR-003**: The game MUST refuse an invalid map layout (see Edge Cases) with a message that names the problem.
- **FR-004**: The player MUST be able to move the character one cell up, down, left or right with the arrow keys and
  with W, A, S, D.
- **FR-005**: A move MUST be refused when the target cell is a wall, outside the map, or occupied by another actor; a
  refused move MUST NOT spend a turn.
- **FR-006**: The player MUST be able to wait (spend a turn without moving) with a dedicated key.
- **FR-007**: Every successful move and every wait MUST advance the turn counter by exactly one.
- **FR-008**: After each spent player turn, every enemy MUST act exactly once, in a fixed order that does not change
  during play.
- **FR-009**: An enemy MUST step one cell toward the player when such a step reduces its distance to the player and
  the target cell is free floor; it MUST prefer the axis with the larger distance and, on a tie, the horizontal axis;
  when the preferred step is not possible it MUST try the other axis; otherwise it MUST wait.
- **FR-010**: Enemies MUST NOT enter wall cells, cells outside the map, the player's cell, or cells occupied by
  another enemy at the moment they act.
- **FR-011**: The current turn number MUST be visible on screen at all times, shown through the translation system
  (Traditional Chinese and English text).
- **FR-012**: The player MUST be able to restart, which returns the map, all actors and the turn counter to the
  starting state.
- **FR-013**: Given the same map and the same sequence of player inputs, the game MUST always produce the same actor
  positions and the same turn count.
- **FR-014**: The turn and movement rules MUST be verifiable automatically, without showing the game.
- **FR-015**: All visuals MUST be placeholders: plain colored squares that tell floor, wall, player and enemy apart.
- **FR-016**: The feature MUST end with a demo the owner can start from VS Code and play with the keyboard.

### Key Entities

- **Map**: a rectangle of cells, each floor or wall; has a width and a height; defined as data together with the
  starting positions of the actors.
- **Cell position**: a column and a row on the map.
- **Actor**: something that stands on one cell and takes turns; either the player or an enemy. Each enemy has a fixed
  place in the turn order.
- **Turn**: one round in which the player acts once (move or wait) and then every enemy acts once; counted from 0 at
  the start.
- **Game state**: the map, every actor's position and the turn count at a given moment; what restart returns to and
  what two identical runs must agree on.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: The owner can start the demo from VS Code and walk the whole reachable map with the keyboard on the
  first try, without instructions beyond the key list shown in the demo.
- **SC-002**: Every accepted key press updates the character, the enemies and the turn counter on screen within a
  tenth of a second, with no visible stutter on the owner's machine.
- **SC-003**: 100% of the acceptance scenarios above pass as automated checks that run without showing the game.
- **SC-004**: Replaying the same sequence of at least 100 key presses twice gives identical final states in 100% of
  runs.
- **SC-005**: In 100% of checked turns, no actor ends inside a wall, outside the map, or on another actor's cell.
- **SC-006**: Changing the map layout data (for example adding a wall or an enemy) changes the demo after a restart of
  the game, with no program change.

## Assumptions

- The map is hand-made for this feature (procedural maps are spec 009); one map is enough (several maps are spec 002).
- The wait key is Space, with "." (period) as an alternative; restart is R. The demo shows these keys and the move
  keys on screen, through the translation system.
- A refused move (wall, edge, actor) gives no turn and needs no message; feedback such as a bump sound comes later.
- Holding a direction key repeats the move at a steady pace that the player can follow; each repeat is a separate turn.
- Distance means the number of single-cell steps along rows and columns (no diagonal moves anywhere in this feature).
- Enemies have no goal other than approaching the player; patrol, chase and flee behaviors are spec 005, attacks and
  damage are spec 003.
- No field of view for the player: the whole map and every enemy are always shown on screen (fog of war and
  remembered terrain are spec 004).
- No perception for enemies: every enemy always knows where the player is, whatever the distance and whatever walls
  are in between; sight ranges are spec 004, the difference between patrolling and chasing is spec 005.
- Nothing is saved; closing the demo loses the state (saving is spec 013).
- Placeholder colors are chosen for clarity, not style; the art specification is still open (constitution, "Art
  Specification").
- The demo runs on the owner's Windows machine; other platforms are not checked in this feature.
