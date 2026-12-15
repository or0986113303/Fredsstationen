# Feature Specification: Enemy AI

**Feature Branch**: `006-enemy-ai`

**Created**: 2026-12-15

**Status**: Draft

**Input**: User description: "spec 006". Roadmap entry (TODO.md): "Enemy AI: LimboAI behavior trees (patrol, chase,
flee), pathfinding around walls (BFS or A*; the greedy step of Spec 001 stops behind walls, seen in its playtest) →
demo".

**Game Design Pillars**: 1 (Every step is a decision: enemies that walk around walls, wander and flee make the
player's position and timing matter more than with enemies that stop at the first wall; an enemy's initiative and
personality are things to read and exploit, and attacking a peaceful enemy is a choice with consequences) and 2 (The
world is made of small maps: each map's layout now shapes how its enemies move, so every small map plays
differently).

## Clarifications

### Session 2026-12-15

- Q: How is a patrol defined? → A: A seeded random wander near the enemy's home: the enemy picks a random cell within
  a wander radius of its home, walks there, pauses, and picks the next one. The random generator has a seed in the
  data, so a restart with the same actions repeats every wander step.
- Q: When does an enemy flee, and what does it do when cornered? → A: Both rules exist, chosen per enemy kind by a new
  "personality" attribute defined in this spec: some personalities flee when their health falls to or below a
  threshold (fighting back when cornered next to the player), some flee from the player on sight regardless of
  health, and some never flee. The cornered rule is the same for every fleeing enemy.
- Owner addition: every enemy kind also has an "initiative" attribute, separate from its personality. Initiative is
  high, medium or low: high wanders on its own and attacks on its own; medium wanders on its own but does not attack
  on its own; low neither wanders nor attacks on its own. Personality defines what an enemy does once it is hostile
  and sees the player; initiative defines whether it wanders and whether it becomes hostile without being attacked.
- Q: When does a medium or low initiative enemy attack? → A: Once the player attacks it (hit or miss), it becomes
  hostile until restart and from then on chases and attacks like a high initiative enemy, its personality deciding
  whether it flees.
- Q: Does personality act on a medium or low initiative enemy that has not been attacked? → A: No. Before it becomes
  hostile it ignores the player completely (no chase, no flee, no last known cell, no pursuit); its personality only
  applies once it is hostile.
- Owner confirmation of three writer decisions: (1) an attack that does not reach (too far or blocked, no roll) does
  not provoke; (2) every hostile enemy that is not flee-minded records the player's cell as its last known cell when
  a rolled attack hits or misses it, high initiative enemies included (a change to Spec 005 behavior); (3) initiative
  and personality are assigned per enemy kind, and the wander radius and pause bounds are one set per world.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Enemies find their way around walls (Priority: P1)

Every enemy movement that has a goal cell (chasing the player it sees, walking to the player's last known cell,
walking to a wander cell or home, fleeing) uses the shortest way through floor cells instead of the greedy step of
Spec 001. An enemy behind a wall no longer stops there: it walks around the wall when a way exists. When no way
exists, it behaves as a refused step does today.

**Why this priority**: The greedy step stopping behind walls was the main problem seen in the Spec 001 playtest, and
every other behavior of this feature moves toward or away from a goal; pathfinding is the base they all share and is
already playable on its own.

**Independent Test**: In the world demo, let a hostile enemy see the player, then step behind a wall with a gap at
its end so that the enemy loses sight, and see it walk around through the gap to the last known cell instead of
pressing against the wall. Automatically: rule tests of the chosen step on small fixed maps (U-shaped walls,
corridors, dead ends, unreachable goals).

**Acceptance Scenarios**:

1. **Given** an enemy and a goal cell with a way through floor cells between them, **When** the enemy steps toward the
   goal, **Then** its step is the first step of a shortest way (fewest steps, four directions, no diagonal moves),
   also when that step increases its straight-line distance to the goal (for example around the end of a wall).
2. **Given** several shortest ways, **When** the enemy steps, **Then** the chosen step follows one fixed tie-break
   order, so the same situation always gives the same step.
3. **Given** a goal cell that no way of floor cells reaches (walled off), **When** the enemy steps toward it, **Then**
   it does not move; the step counts as refused (Spec 005: an enemy walking to its last known cell then forgets the
   player).
4. **Given** the first step of the shortest way is taken by another enemy or by the player, **When** the enemy steps,
   **Then** it takes another first step of equal shortest length that is free when there is one; otherwise it does
   not move and the step counts as refused.
5. **Given** a hostile enemy next to the player that sees them and does not flee, **When** it acts in a world with
   combat, **Then** it attacks as in Spec 003; without combat it stays next to the player (enemies never enter the
   player's cell).
6. **Given** a hostile enemy chasing the player it sees, **When** the player moves away around a corner, **Then** the
   enemy keeps following by the shortest way to the player's cell as long as it sees the player, and by the shortest
   way to the last known cell afterwards (Spec 005 rule, now with pathfinding).

---

### User Story 2 - Enemies wander near home instead of standing still (Priority: P2)

An enemy whose initiative lets it wander (high or medium) and that is not chasing, searching or fleeing wanders near
its home: it picks a random wander cell among the floor cells whose shortest-way distance from its home is at most
the world's wander radius, walks there by the shortest way, pauses there for a random number of turns, and then picks
the next wander cell. A low initiative enemy, or any enemy when the wander radius is 0, walks home and stands there as
in Spec 005; wherever this spec says an enemy wanders, a wander radius of 0 means exactly this walk home, with no
wander cell and no pause drawn. After a chase or a flight ends, a wandering enemy picks a new wander cell, which
brings it back near its home.

**Why this priority**: Wandering makes a map feel alive and makes sneaking past enemies a question of timing, but
chasing and pathfinding work without it.

**Independent Test**: In the demo, watch a wandering enemy move around its home for several turns without seeing the
player, then step into its view and see a high initiative enemy chase; break the line of sight and see it search,
give up and wander again near its home. Automatically: rule tests of wander steps over many turns with fixed seeds,
and of the return after a chase.

**Acceptance Scenarios**:

1. **Given** a wandering enemy without a wander cell and without a remaining pause, **When** it acts, **Then** it
   picks a wander cell from the random generator among the floor cells within the wander radius of its home
   (shortest-way distance), excluding its current cell, and takes the first shortest-way step toward it on the same
   action; when there is no such cell, it stays and the action is a pause.
2. **Given** a wandering enemy whose step lands on its wander cell, **When** that action ends, **Then** it drops the
   wander cell and draws a pause of N actions, N between the world's pause bounds; on each of its next N actions it
   stays, and on the action after them it picks the next wander cell (scenario 1).
3. **Given** a wandering enemy whose step toward its wander cell is blocked (another enemy or the player on the only
   first steps) or whose wander cell is taken, **When** it acts, **Then** it does not move that turn and drops the
   wander cell, picking a new one on its next action (a blocked wander step never leaves an enemy stuck forever).
4. **Given** a wandering hostile enemy (walking to a wander cell or pausing), **When** it sees the player, **Then** it
   chases (or attacks) as in Spec 005, or flees (User Story 4), and drops both its wander cell and its remaining
   pause; when it wanders again later, it starts with scenario 1.
5. **Given** an enemy that forgot the player after a chase (Spec 005), **When** it acts on later turns, **Then** a
   high or medium initiative enemy picks a new wander cell near its home and walks there (with wander radius 0 it
   walks home), and a low initiative enemy walks home and stands there.
6. **Given** a low initiative enemy, or a wander radius of 0, **When** the enemy has no target, **Then** it walks home
   and stands there as in Spec 005.
7. **Given** the same world data and the same player actions after a restart, **When** the turns are replayed,
   **Then** every wandering enemy is on the same cell, with the same wander cell and pause, after every turn.

---

### User Story 3 - Enemy initiative: who starts a fight (Priority: P3)

Every enemy kind has an initiative, defined in the data:

- **high**: wanders on its own and is hostile from the start: it chases and attacks the player it sees (the Spec 005
  behavior, with its personality deciding whether it flees);
- **medium**: wanders on its own but is peaceful until the player attacks it;
- **low**: stays at home and is peaceful until the player attacks it.

A peaceful enemy ignores the player completely: it does not chase, attack, flee, record a last known cell or pursue
across a map edge, even when it sees the player or stands next to them. When the player attacks it (an attack that
reaches it and is rolled, hit or miss), it becomes hostile until restart and from then on behaves like a high
initiative enemy, except that initiative still decides whether it wanders.

**Why this priority**: Initiative turns some enemies into neutral creatures the player can pass or choose to fight,
which makes attacking a decision; it depends on perception and wandering, and the feature works without it.

**Independent Test**: In the demo, walk next to a medium initiative enemy and see it keep wandering; attack it and
see it fight back and chase; walk past a low initiative enemy that stays at home. Automatically: rule tests of
peaceful and hostile enemies on fixed maps, and of the provocation by a hit, a miss and an attack that does not reach.

**Acceptance Scenarios**:

1. **Given** a high initiative enemy, **When** it sees the player, **Then** it chases, attacks or flees as its
   personality says (User Stories 1 and 4).
2. **Given** a peaceful medium initiative enemy that sees the player, also next to them, **When** it acts, **Then**
   it keeps wandering (User Story 2; with wander radius 0 it walks home and stands there) and records no last known
   cell.
3. **Given** a peaceful low initiative enemy that sees the player, **When** it acts, **Then** it walks home or stands
   there and records no last known cell.
4. **Given** a peaceful medium or low initiative enemy, **When** the player attacks it and the attack is rolled (hit
   or miss) and the enemy survives, **Then** it becomes hostile, drops its wander cell and pause, records the
   player's cell as its last known cell unless it is flee-minded (FR-007), and from its next action on behaves as a
   hostile enemy; a flee-minded one that does not see the player then wanders until it sees the player, and flees
   when it does.
5. **Given** a peaceful enemy, **When** the player's attack on it does not reach (too far or blocked, no roll),
   **Then** it stays peaceful.
6. **Given** a hostile enemy that lost the player and forgot them, **When** it acts later, **Then** it stays hostile
   (until restart), and as soon as it sees the player again it chases or flees as its personality and current health
   say (User Story 4).
7. **Given** the player crosses a map edge, **When** enemies are considered for pursuit, **Then** peaceful enemies do
   not pursue; a hostile enemy that pursues stays hostile on the new map.
8. **Given** a restart, **When** the world is rebuilt, **Then** every medium and low initiative enemy is peaceful
   again.

---

### User Story 4 - Enemy personalities: some flee (Priority: P4)

Every enemy kind has a personality, defined in the data. A personality says what a hostile enemy does when it sees
the player:

- **never flees**: the enemy chases and attacks as in User Story 1 (the Spec 005 behavior);
- **flees when wounded**: the enemy flees from the player it sees once its health is at or below a threshold of its
  maximum health; health does not regenerate, so it keeps fleeing on sight until restart;
- **flees on sight**: the enemy flees from the player whenever it sees them, at any health.

A fleeing enemy that sees the player steps away from them. When it has nowhere farther to go (cornered), it attacks
the player if the player is next to it (in a world with combat) and otherwise stays. A fleeing enemy never walks to
the player's last known cell and never pursues across a map edge. A peaceful enemy (User Story 3) never flees.

**Why this priority**: Personalities add decisions (chase the wounded enemy into a corner, or let it go; corner a
timid one or ignore it), but depend on pathfinding and, for the wounded rule, on combat health; the feature is
complete without them.

**Independent Test**: In the demo, wound a hostile enemy whose personality flees when wounded below its threshold and
see it move away from the player while it sees them; walk toward a hostile enemy that flees on sight and see it keep
its distance; corner one and see it fight back. Automatically: rule tests of the flee step on fixed maps (open room,
corridor, dead end) for each personality.

**Acceptance Scenarios**:

1. **Given** a hostile fleeing enemy that sees the player, **When** it acts, **Then** it steps to the free neighbor
   cell whose shortest-way distance from the player is the largest, when that distance is larger than from its
   current cell (ties broken by the fixed order).
2. **Given** a hostile fleeing enemy that sees the player and has no free neighbor cell farther from the player
   (cornered), **When** it acts, **Then** it attacks the player if the player is next to it in a world with combat,
   and otherwise stays.
3. **Given** a hostile fleeing enemy that does not see the player, **When** it acts, **Then** it has no last known
   cell and behaves as a wandering or home-bound enemy (User Story 2, starting with scenario 1; its wander cell and
   pause were dropped when it fled); it never walks toward where it last saw the player.
4. **Given** the player crosses a map edge, **When** the departure check runs and enemies are considered for pursuit,
   **Then** flee-minded enemies (by their personality and health at that moment) record no departure cell and do not
   pursue, whether inside or outside the pursuit distance, and afterwards do not search the departure cell.
5. **Given** a hostile enemy whose personality flees when wounded, **When** its health is above its threshold,
   **Then** it chases and attacks like a never-fleeing enemy; **when** a hit brings its health to or below the
   threshold, **Then** it drops its last known cell and, from its next action on, flees whenever it sees the player
   (without sight it wanders, User Story 2).
6. **Given** a hostile enemy whose personality flees on sight, **When** it sees the player at full health, **Then**
   it flees.
7. **Given** an enemy whose personality never flees, **When** its health drops to any value, **Then** it never flees.
8. **Given** a peaceful medium or low initiative enemy whose personality flees on sight, **When** it sees the player,
   **Then** it does not flee; once the player attacks it and it is hostile, it flees on sight.

---

### User Story 5 - Tune initiative, personalities and wandering from data (Priority: P5)

The owner defines personalities (flee rule, health threshold), the wander radius and pause bounds, the default
personality and initiative, and assigns a personality and an initiative to each enemy kind, all in the data files
and without touching code; the demo uses them on the next run. Invalid values are reported like other world data
errors.

**Why this priority**: Values in data are a constitution rule and the base of later balancing, but the behaviors work
with the shipped demo values first.

**Independent Test**: Change an enemy kind's initiative or personality, a threshold or the wander radius in the data
file, run the demo and see the changed behavior. Automatically: tests of the shipped data files and of every invalid
value.

**Acceptance Scenarios**:

1. **Given** a changed behavior value or assignment in a data file, **When** the demo starts, **Then** the new value
   is used.
2. **Given** an invalid behavior value (a threshold, wander radius or pause bound outside its bounds in FR-008, pause
   bounds in the wrong order, an unknown flee rule or initiative, an empty or duplicate personality id, a missing or
   unknown default personality, a missing default initiative, an enemy kind naming an unknown personality, a kind
   naming a personality or an initiative in a world without behavior data, or behavior data in a world without
   vision data), **When** the world loads, **Then** the demo shows the data error instead of the map, with an English
   message naming the value.
3. **Given** a world with vision data and no behavior data (for example the unchanged Spec 005 demo world), **When**
   it loads, **Then** it loads without error and every enemy behaves as a high initiative enemy that never flees, with
   wander radius 0 (the Spec 005 behavior, with pathfinding).

---

### Edge Cases

- Ways never cross map edges: pathfinding is within one map. Pursuit across edges keeps the Spec 002 / 005 rules for
  hostile enemies; a pursuer that arrives on a new map then paths on that map, keeps its initiative, personality and
  hostility, and wanders around its new home there (Spec 002 arrival-based home) when its initiative lets it.
- Other enemies and the player are not obstacles when the way is chosen, only when the first step is taken
  (acceptance scenario 1.4); a corridor blocked by another enemy makes the enemy wait, drop its wander cell, or, when
  it is walking to a last known cell, forget the player (Spec 005 refused-step rule).
- Turn order still matters: each enemy sees the cells already taken by the enemies before it in turn order (Spec
  001), so two enemies never end on the same cell.
- A home cell taken by another enemy (for example two enemies with the same home after pursuit) is reached when the
  enemy stands next to it; it then stays and the walk home does not count as refused (the exception in FR-002).
- A wander radius that reaches no other floor cell (a home in a closet) leaves the enemy at home; the wander area is
  limited to the enemy's own map.
- Being attacked: a hostile enemy (of any initiative) that is attacked by a rolled attack, survives and is not
  flee-minded records the player's cell as its last known cell, so an enemy shot from beyond its sight range searches
  for the player instead of ignoring the shot; a flee-minded one shot from beyond its sight range records nothing and
  wanders until it sees the player, then flees. An enemy defeated by the attack is removed as in Spec 003.
- A peaceful enemy next to the player stays peaceful; walking into an enemy's cell is still refused as in Spec 001.
- Worlds without vision data (Spec 002 / 003 worlds) keep "every enemy on the current map always chases, the others
  walk home", now by the shortest way; they cannot have behavior data, since wandering, fleeing and peaceful enemies
  depend on whether the enemy sees the player.
- Worlds without combat data have no health, no attacks and no enemy kinds: every enemy uses the world's default
  personality and initiative (from the behavior data, or the built-in ones without behavior data); medium and low
  initiative enemies can never be provoked there, "flees when wounded" never triggers, "flees on sight" works for
  high initiative enemies, and a cornered enemy stays.
- The wounded threshold is a whole percentage of maximum health, compared without rounding: an enemy is wounded when
  `health * 100 <= max_health * threshold` (for example threshold 50 and maximum health 7: wounded at 3, not at 4).
- A fleeing enemy next to the player with a farther free cell steps away instead of attacking.
- Pause and wander choices use their own seeded random generator, separate from the combat rolls, so adding or
  tuning wandering does not change which attacks hit.
- Selection and targeting (Spec 003 / 005) are unchanged: peaceful enemies can be selected and attacked like hostile
  ones; auto-targeting picks among visible enemies as before, peaceful ones included.
- Defeat: as in Spec 003, the rest of the enemies' turn is skipped when the player is defeated.
- The Spec 001 one-map demo (`grid_demo`) keeps its Spec 001 rules (greedy step, no field of view).
- The demo's maps and enemy kinds may need small changes so that walking around walls, wandering, each initiative and
  each personality can be seen; the changes are recorded in the plan.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Every enemy step toward a goal cell (the player it sees, its last known cell, its home, its wander cell)
  MUST be the first step of a shortest way of four-direction steps through floor cells of its map, chosen by one
  fixed tie-break order. Walls block ways; the map edge ends them.
- **FR-002**: When the first step of every shortest way is taken by another enemy or the player, or no way exists,
  the enemy MUST NOT move, and the step MUST count as refused for the Spec 005 rules (an enemy walking to its last
  known cell then forgets the player). One exception: an enemy walking home that stands next to its home cell while
  another enemy or the player occupies it has arrived; it stays, and its action is not refused. When the home cell is
  free again, it steps onto it on its next action.
- **FR-003**: Enemy perception, last known cells, attacks next to the player and pursuit across edges MUST keep the
  Spec 003 and Spec 005 rules for hostile enemies except where this spec changes them: the choice of step,
  wandering, fleeing, and the last known cell recorded when attacked.
- **FR-004**: In a world with vision, an enemy that is not chasing, searching or fleeing MUST wander when its
  initiative is high or medium: with no wander cell and no remaining pause, pick a wander cell uniformly at random
  among the floor cells other than its current cell whose shortest-way distance from its home is at most the world's
  wander radius (stay as a pause when there is none) and take the first step toward it in the same action; when a
  step lands on the wander cell, drop it and draw a pause of N actions within the world's pause bounds, staying on
  each of them. A blocked wander step or a taken wander cell MUST make it drop the wander cell. Becoming hostile,
  chasing or fleeing MUST drop the wander cell and the remaining pause. A low initiative enemy, and every enemy when
  the wander radius is 0, MUST walk home as in Spec 005.
- **FR-005**: Every enemy kind MUST have an initiative (high, medium or low) and a personality: the ones it names,
  otherwise the world's defaults from the behavior data, otherwise (no behavior data) the built-in high initiative and
  a built-in personality that never flees. Enemies of a world without combat data use the defaults.
- **FR-006**: A high initiative enemy MUST be hostile from the start. A medium or low initiative enemy MUST be
  peaceful until the player attacks it with an attack that reaches it and is rolled (hit or miss); it MUST then be
  hostile until restart. A peaceful enemy MUST NOT chase, attack, flee, record a last known cell or pursue across a
  map edge. A hostile enemy that is attacked by a rolled attack, survives and is not flee-minded (FR-007) MUST record
  the player's cell as its last known cell, whether or not it sees the player. Hostility MUST be kept across pursuit and reset by restart.
- **FR-007**: A hostile enemy is flee-minded when its personality flees on sight, or flees when wounded and its health
  is at or below the threshold (only in a world with combat); flee-mindedness does not depend on sight. In a world
  with vision, a flee-minded enemy that sees the player MUST step to the free neighbor cell with the largest
  shortest-way distance from the player when that is larger than from its current cell; otherwise (cornered) it MUST
  attack the player when the player is next to it in a world with combat, and otherwise stay. A flee-minded enemy
  that does not see the player MUST wander (FR-004). A flee-minded enemy MUST NOT record, keep or follow a last known
  cell (also not from the departure check or from being attacked; an enemy that becomes flee-minded drops its last
  known cell) and MUST NOT pursue across a map edge.
- **FR-008**: Personalities, the defaults, the wander values, the seed and each enemy kind's initiative and
  personality MUST be read from optional behavior data in the world files and validated when the world loads. Valid
  values: a personality id is a non-empty text, unique in the world; the flee rule is one of never, when wounded, on
  sight; the wounded threshold is a whole number from 1 to 99 (percent of maximum health), required only by the
  when-wounded rule; an initiative is one of high, medium, low; the wander radius is a whole number from 0 to 40; the
  pause bounds are whole numbers from 0 to 20 with the lower bound not above the upper; the seed is a signed 64-bit
  whole number (negative values and 0 are valid; a seed left out of the data is 0, as for the combat seed), so no
  seed value is invalid; the default personality names an existing personality and the default initiative is set,
  both required when behavior data is present. Behavior data requires vision data; an enemy kind naming a
  personality or an initiative requires behavior data. Every invalid value MUST be reported as an English message
  naming it, and the demo MUST show the data error instead of the map. A world without behavior data MUST load as
  before (FR-005 built-in defaults, wander radius 0).
- **FR-009**: All enemy behavior MUST be deterministic: the wander and pause choices MUST come from a random generator
  whose seed is in the data and whose state is part of the world state, separate from the combat generator, so the
  same world data and the same actions after a restart give the same enemy cells, last known cells, wander cells,
  pauses, hostility and behavior states on every turn.
- **FR-010**: The behavior rules MUST be usable and testable without the screen, like the movement, combat and vision
  rules, and MUST NOT change the rules of the Spec 001 one-map demo.
- **FR-011**: Each enemy's hostility and behavior state MUST be readable from the world state for tests and for the
  demo. The behavior state is the state under which its most recent action was chosen (wandering, which includes
  walking home, pausing and ignoring the player while peaceful; chasing, which includes attacking; searching its last
  known cell; fleeing, which includes the cornered attack or stay). Forgetting the player or becoming hostile does
  not change the reported state until the next action. At the start and after a restart every enemy reports
  wandering; an enemy whose action was skipped (the player was defeated earlier in the turn) keeps its previous
  state; a pursuer that arrives on a new map reports the state of its last action before it left. The world demo MAY
  show hostility and the state with the existing placeholder shapes and colors.

### Key Entities

- **Way (path)**: a shortest sequence of four-direction steps through floor cells of one map from an enemy's cell to
  a goal cell; only its first step is used each turn; recomputed every action, never stored.
- **Initiative**: per enemy kind, high, medium or low; decides whether the enemy wanders (high, medium) and whether
  it is hostile from the start (high) or only after the player attacks it (medium, low). The world names a default.
- **Personality**: a named set of behavior values in the data: flee rule (never, when wounded, on sight) and the
  health threshold for the wounded rule; decides what a hostile enemy does when it sees the player. Each enemy kind
  names one; the world names a default.
- **Hostility**: per enemy, peaceful or hostile; starts from its initiative, turns hostile when the player attacks it,
  kept until restart; part of the world state.
- **Behavior state**: per enemy, the state of its most recent action (wandering, chasing, searching, fleeing);
  readable from the world state.
- **Wander values**: the world's wander radius and pause bounds, in the behavior data.
- **Wander progress**: per enemy, its current wander cell (or none) and remaining pause turns; part of the world
  state (map-state layer when saves arrive), reset by restart.
- **Behavior random generator**: one seeded generator for wander and pause choices, seed in the data, state in the
  world state, separate from the combat generator.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: On every checked pair of floor cells of the shipped demo maps and a set of test maps, with no other enemy
  and no player on the map, an enemy stepping toward a reachable goal reaches it in exactly the shortest number of
  steps in 100 % of cases; for an unreachable goal it never moves. Cases with a blocker on the way or an occupied goal
  are checked separately against acceptance scenarios 1.4 and 1.5 and the home-cell edge case.
- **SC-002**: In a replay of at least 200 actions with map changes and attacks, in which enemies of every initiative
  appear, a medium and a low initiative enemy are provoked, high and medium initiative enemies wander, both fleeing
  personalities flee (the wounded one after crossing its threshold) and a never-fleeing enemy is wounded and keeps
  chasing, the enemy cells, last known cells, wander progress, hostility and behavior states after every turn are
  identical to the first run in 100 % of turns, and the replay asserts each of those behaviors occurred.
- **SC-003**: In 100 % of checked turns, every enemy's action matches the rule for its hostility, behavior state,
  initiative and personality (shortest-way step toward its goal, wander step or pause, flee step, cornered attack or
  stay), no peaceful enemy attacks, chases, flees or pursues, no wander cell lies beyond the wander radius from home,
  and no two enemies share a cell.
- **SC-004**: Enemy turns stay without noticeable delay on the largest allowed map: on a fixed 40 x 22 test map with
  walls and 12 enemies (some wandering, some chasing, some fleeing), after 10 warm-up turns, the median time of 100
  turns spent on enemy decisions, perception and the player's view is under 5 ms in the headless test run, both on
  the development machine and in the GitHub check.
- **SC-005**: In a playtest the owner sees, on the demo maps, at least one enemy that saw the player and lost sight
  behind a wall walk around the wall to the last known cell, at least one enemy wander near its home, a medium
  initiative enemy ignore the player until attacked and then fight, a low initiative enemy stay at home, one wounded
  enemy flee, one enemy flee on sight, and one cornered enemy fight back.
- **SC-006**: Changing an initiative, a personality value or an assignment in a data file changes the demo's
  behavior on the next run with no code change, and every invalid behavior value is reported with a message that
  names it.

## Assumptions

- Movement stays four-directional with no diagonal steps (Spec 001); pathfinding uses the same moves.
- Ways are recomputed for every enemy action; the maps are small (at most 40 x 22 cells), so no stored paths or
  caches are needed in this feature (the plan confirms it with SC-004).
- Initiative and personality are assigned per enemy kind, not per individual enemy; per-enemy overrides can come with
  a later map format if needed. The wander radius and pause bounds are one set per world; per-kind wander values can
  come later if playtests ask for them.
- Only the player's own attacks provoke; attacks between enemies do not exist, and provocation does not spread to
  nearby enemies (group reactions are out of scope).
- How the behaviors are organized (a behavior tree plugin such as LimboAI, as the roadmap names, or a small state
  machine written in this project) is decided in the plan's research, after checking Godot 4.7.2 support, the
  licence for public redistribution and headless testability (constitution IV: plugins are allowed for AI behavior
  trees; II: the rules stay testable without the screen). The behaviors in this spec do not depend on that choice.
- Doors, keys, terrain costs, enemies opening or breaking walls, group tactics, sound or noise, searching beyond the
  last known cell and fixed patrol routes are out of scope.
- Enemy attack choice stays "the first attack of its kind" (Spec 003); choosing among attacks comes with skills
  (Spec 007 / 008).
- Health does not regenerate in this feature, so an enemy that flees when wounded stays wounded until restart.
- No new art: hostility and behavior states, if shown, use the existing colored squares and outlines.
- New player-facing text, if any (for example a personality or initiative name in the HUD), uses new translation
  keys with `zh_TW` and `en` rows; the `zh_TW` text is confirmed by the owner before implementation.

## Test cleanup addendum (2026-12-15)

The owner approved including the Spec 001 test leak in Spec 006 and retaining the cost exception for self-review.
Run `py -3.15 tools/run_gdunit.py` and inspect shutdown after the test summary. Before the fix, even the
TurnEngine suite alone leaves 11 ObjectDB instances and five resources. Both the suite and full run must
exit without those diagnostics. Preserve detection of duplicate emissions and all existing assertions.
