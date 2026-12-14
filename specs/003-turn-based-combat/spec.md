# Feature Specification: Turn-Based Combat

**Feature Branch**: `003-turn-based-combat`

**Created**: 2026-12-13

**Status**: Implemented (2026-12-14; input changed 2026-12-14, see Clarifications)

**Input**: User description: "003 Turn-based combat: melee, ranged, hit and damage formulas (values in data/) → demo.
Note from Spec 002: without combat, two or three enemies corner the player in the world demo; revisit enemy density."

## Clarifications

### Session 2026-12-13

- Q: Do attacks have randomness? → A: Yes: a hit chance decides hit or miss, and a hit rolls its damage within a
  range. The rolls come from a generator seeded by the world data, so a restart or a replay repeats them.
- Q: How does the player choose the target of a ranged attack? → A: By mouse by default: clicking an enemy makes a
  ranged attack on it. A hotkey turns auto-targeting on or off: when it is on, the fire key targets the nearest
  enemy, another key cycles to the next one, confirming shoots and cancelling leaves without a turn; while
  auto-targeting is on, mouse targeting is off.
- Q: Which enemy kinds does this feature have? → A: Melee only, several kinds with different values (for example a
  weak and a strong one). Enemies that attack from a distance wait for Spec 005 (enemy AI).
- Q: Is moving toward an adjacent enemy a melee attack? → A: No (owner correction). Attacking has its own key:
  the melee attack key followed by a direction attacks the enemy on that neighbor cell; moving toward an enemy stays
  refused as in Spec 001 and Spec 002. Every attack, melee or ranged, is one step "use an attack on a target", so
  normal attacks and later skills plug in as further attacks without reworking input or rules.

### Session 2026-12-14 (owner change after the User Story 2 playtest)

This session replaces the melee "attack key + direction" input and the ranged "click shoots / mark only with
auto-targeting" input of the session above with one shared selection; the rules of the attacks are unchanged.

- Q: How are targets chosen now? -> A: The player first selects an enemy, drawn with the yellow outline; then the
  melee key (F) or the ranged key (E) attacks the selected enemy. The "attack key + direction" input is dropped. A
  mouse click only selects, it never attacks.
- Q: Is the selection kept after an attack? -> A: Yes: it follows the selected enemy as it moves, until the enemy is
  defeated, the player changes map, the selection is cancelled or the world restarts.
- Q: Does the auto-targeting switch stay? -> A: Yes. With it on, the melee or ranged key with nothing selected
  selects the nearest enemy that attack can reach; with it off, those keys do nothing until an enemy is selected
  (by mouse or the cycle key).
- Q: What does a click do while an enemy is selected? -> A: A click on another enemy selects it, a click on the
  selected enemy does nothing, a click on an empty cell or a wall clears the selection.
- Q: Which enemies can be selected, and what if the attack cannot reach? -> A: Any enemy on the current map. An
  attack on a selected enemy that is too far or (ranged) behind a wall still uses the turn (enemies act), deals
  nothing, and the HUD line says the target was too far or blocked by a wall.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Fight in melee (Priority: P1)

The player selects an enemy (mouse click, the cycle key, or the melee key itself with auto-targeting on) and presses
the melee key to attack it. The attack may hit or miss; a hit takes health from the enemy, and an enemy at zero
health is gone for good (until the world restarts). Enemies next to the player attack the player instead of waiting.
The HUD shows the player's health and one line describing what happened this turn. When the player's health reaches zero, the player is defeated: the world stops and only a restart is possible.

**Why this priority**: Without a way to fight back, two or three enemies corner the player (found in Spec 002).
Melee alone already makes the world demo a game: every step next to an enemy is a decision (Pillar 1).

**Independent Test**: In the world demo, select an enemy next to you and press the melee key until it is gone, let
an enemy hit you and watch the health go down, let enemies defeat you and restart. Automatically: combat rule tests
with fixed outcomes and scene tests of the HUD.

**Acceptance Scenarios**:

1. **Given** a selected enemy on a cell next to the player, **When** the player presses the melee key, **Then** the
   player attacks it without moving, the turn count goes up by one, the HUD line says whether the attack hit and for
   how much, and the enemy stays selected.
2. **Given** a selected enemy that is not next to the player, **When** the player presses the melee key, **Then** the
   turn is used (enemies act, the turn count goes up by one), no damage is dealt and the HUD line says the target is
   too far.
3. **Given** nothing selected and auto-targeting off, **When** the player presses the melee key, **Then** nothing
   happens and no turn passes; **given** auto-targeting on, **Then** the nearest enemy next to the player is selected
   (nothing when there is none) and no turn passes.
4. **Given** an enemy on the cell next to the player, **When** the player moves toward it, **Then** the move is
   refused as in Spec 001 and Spec 002 (no attack, no turn).
5. **Given** a selected enemy, **When** the player presses cancel, **Then** the selection is removed and no turn
   passes.
6. **Given** an attack that hits, **When** the damage is applied, **Then** the enemy loses that much health; at zero
   or less it is removed from its map and no longer acts, pursues or walks home.
7. **Given** an enemy next to the player at the start of its action, **When** the enemies act, **Then** it attacks
   the player instead of stepping, with the same hit and damage rules.
8. **Given** the player's health reaches zero, **When** the turn ends, **Then** the HUD shows a defeat message,
   move, attack and wait actions are refused, and restart returns the whole world, health included, to its start.
9. **Given** the same world data and the same sequence of actions after a restart, **When** it is replayed, **Then**
   every hit, miss and damage value is the same.
10. **Given** a world with combat, **When** the HUD is drawn, **Then** it always shows the melee attack key and the
    auto-targeting key with its state (on or off), named from the current input bindings (owner request, FR-008a).

---

### User Story 2 - Attack from a distance (Priority: P2)

The player can attack the selected enemy when it is not adjacent, within a range given by the data and with no
wall between them. A ranged attack uses its own hit and damage values and costs one turn like any other action.
Selecting works by mouse, by the cycle key, or (auto-targeting on) by the ranged key itself.

**Why this priority**: Ranged attacks give a second choice besides melee (thin out a group before
it arrives), but melee alone is already playable.

**Independent Test**: In the demo, click an enemy a few cells away and press the ranged key; select an enemy behind
a wall or out of range, press the ranged key and see the turn used with "blocked" or "too far" on the HUD line.
Automatically: selection, targeting and line-of-fire tests.

**Acceptance Scenarios**:

1. **Given** a selected enemy within range with a clear line between it and the player, **When** the player presses
   the ranged key, **Then** the hit and damage rules of the ranged attack apply, the turn count goes up by one and
   the enemy stays selected.
2. **Given** a selected enemy out of range, **When** the player presses the ranged key, **Then** the turn is used,
   no damage is dealt and the HUD line says the target is too far.
3. **Given** a selected enemy with a wall on the line between it and the player, **When** the player presses the
   ranged key, **Then** the turn is used, no damage is dealt and the HUD line says a wall blocks the shot.
4. **Given** any enemy on the current map, **When** the player clicks it, **Then** it becomes the selected enemy and
   is drawn with the selection outline; no turn passes. A click on the selected enemy changes nothing; a click on an
   empty cell or a wall removes the selection; a click never attacks.
5. **Given** the player presses the auto-targeting hotkey, **When** it turns on, **Then** the HUD shows that
   auto-targeting is on, and the hotkey again turns it off; the selection is not changed by the switch.
6. **Given** auto-targeting is on and nothing selected, **When** the player presses the ranged key, **Then** the
   nearest enemy the ranged attack can reach is selected (nearest first, a fixed order on ties) and no turn passes;
   with none, nothing is selected.
7. **Given** at least one enemy on the current map, **When** the player presses the cycle key, **Then** the
   selection moves to the next enemy (nearest first, a fixed order on ties, wrapping); with nothing selected the
   nearest enemy is selected; no turn passes.

---

### User Story 3 - Tune combat from data and rebalance the demo (Priority: P3)

The owner changes health, hit and damage values of the player and of each enemy kind in data files, without
touching code, and the demo uses them on the next run. The demo world's enemy placement and values are tuned so
that a careful player can clear a map but a careless one is defeated.

**Why this priority**: Values in data are a constitution rule and the base of later balancing, but the formulas
work with built-in example values first.

**Independent Test**: Change the player's health in the data file, run the demo and see the new value on the HUD.
Automatically: tests of the shipped data files and of invalid combat data.

**Acceptance Scenarios**:

1. **Given** a changed value in a combat data file, **When** the demo starts, **Then** the new value is used.
2. **Given** combat data with an invalid value (for example negative health, a hit chance above 100 % or a damage
   minimum above its maximum), **When** the world loads, **Then** the demo shows the data error instead of the map,
   as for an invalid world in Spec 002, with a message naming the value.
3. **Given** the rebalanced demo world, **When** the owner plays it, **Then** a player who uses openings, walls and
   ranged attacks can clear any one map from full health.

---

### Edge Cases

- Enemy kinds: all melee; the map data says which kind each enemy start is, and a map without kinds uses a default
  kind.
- Hit chance is kept between a minimum and a maximum given by the data (no certain hit, no impossible hit), and the
  rolls are taken in a fixed order (attacks in turn order, hit roll before damage roll) so a replay repeats them.
- The selection follows the selected enemy when it moves; it is removed when that enemy is defeated, when the player
  changes map, on cancel and on restart. Moving and waiting are allowed while an enemy is selected and keep it.
- A mouse click outside the map, on an empty cell or on a wall removes the selection and costs no turn; a click on an
  enemy selects it whether or not an attack can reach it.
- The cycle key orders the enemies by their distance at the moment it is pressed; after enemies moved, "the next"
  follows the new order, so an enemy may come round again sooner.
- Mouse selection works whether auto-targeting is on or off (a click only selects, so it cannot conflict with the
  auto-targeting keys).
- The auto-targeting switch is a player setting: restart does not change it; it is not saved between runs yet
  (settings and saves arrive with Specs 013 and 014).
- An attack on a selected enemy that the attack cannot reach (too far; for a ranged attack also a wall on the line)
  uses the turn and deals nothing; with nothing selected and auto-targeting off, the attack keys do nothing.
- An enemy on the neighbor map is never a neighbor for melee; a move off the edge is still a crossing (Spec 002),
  and an enemy on the neighbor map's facing cell moves the arrival along the opening as before.
- A ranged attack never crosses a map edge; pursuers in transit cannot be targeted or attacked.
- A pursuer that arrives next to the player attacks from the next turn on, like any enemy (it does not act on its
  arrival turn, Spec 002).
- Enemies on maps the player is not on never attack; they walk home as before and keep their current health.
- A defeated enemy is removed with its home cell; it does not respawn before a restart (respawn is Spec 008).
- Several enemies next to the player each attack once per turn, in turn order; the player is defeated by the first
  attack that brings health to zero, and the remaining enemies do not act that turn.
- Damage after defense is at least 1 on a hit (no hit that does nothing).
- Health never goes above its maximum; there is no healing in this feature (healing items are Spec 007, rest and
  injuries Spec 010).
- The Spec 001 one-map demo (`grid_demo`) keeps its Spec 001 rules: no combat there.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The player and every enemy MUST have health (current and maximum) and combat values (accuracy, evasion,
  defense and, per attack, a damage range; the player also a ranged attack with its range), read from data files.
- **FR-002**: The player MUST have a melee attack key that attacks the selected enemy and costs one turn. Moving
  toward an enemy MUST stay refused (no attack).
- **FR-002a**: Every player attack (melee, ranged, and later skills) MUST go through one shared step "use an attack
  on a target", where an attack is a kind with its own range, hit and damage values from the data; input only
  chooses the attack and the target.
- **FR-003**: An attack MUST first decide hit or miss, then on a hit apply damage reduced by the target's defense,
  at least 1, as defined in the combat formulas of this feature.
- **FR-004**: An enemy whose health reaches zero or less MUST be removed from its map (with its home) and MUST NOT
  act, pursue, walk home or be counted afterwards.
- **FR-005**: An enemy on the current map that is next to the player (one of the four neighbor cells) at its turn
  to act MUST attack the player instead of stepping; otherwise it acts as in Spec 002.
- **FR-006**: When the player's health reaches zero or less, the game MUST enter a defeated state at the end of
  that attack: further enemy actions of the turn are skipped (also the walk home and the arrivals on other
  maps; the turn is still counted), the HUD shows a defeat message and only restart is
  accepted.
- **FR-007**: The player MUST have a ranged attack key that attacks the selected enemy and costs one turn; it hits
  only within range on the current map with no wall on the line between them.
- **FR-007a**: The player MUST be able to select one enemy of the current map by mouse click, by a cycle key (nearest
  first, wrapping) and, with auto-targeting on, by an attack key pressed with nothing selected (the nearest enemy that
  attack can reach). A hotkey MUST switch auto-targeting on and off. With nothing selected and auto-targeting off, the
  attack keys MUST do nothing. Selecting, cycling, cancelling and switching cost no turn; a click never attacks.
- **FR-007b**: The selection MUST follow the selected enemy across turns and MUST be kept after attacks, moves and
  waits; it MUST be removed when the enemy is defeated, the player changes map, the player cancels it, the player
  clicks an empty cell or a wall, or the world restarts. The selected enemy MUST be drawn with an outline.
- **FR-007c**: An attack on a selected enemy that the attack cannot reach (out of range, or for a ranged attack a
  wall on the line) MUST still use the turn (enemies act, the turn count goes up), MUST deal no damage and MUST be
  described on the HUD line (too far, or blocked by a wall).
- **FR-008**: The HUD MUST show the player's current and maximum health and one line describing the attacks of the
  last turn (hit or miss and damage, an attack that was too far or blocked, enemies defeated, the player defeated),
  all text by translation key.
- **FR-008a**: The HUD MUST always show the melee attack key and the auto-targeting key, the latter with the current
  state (on or off); the key names come from the input bindings, so a changed binding shows without a text change.
- **FR-009**: Attacks MUST roll a hit chance and, on a hit, damage within a range, from a random generator seeded by
  the world data; the same data and the same actions after a restart MUST give the same hits, misses and damage.
- **FR-010**: Combat data MUST be validated when the world loads; invalid values MUST be reported (every problem,
  as English log messages) and the demo MUST show the data error instead of the map.
- **FR-011**: Restart MUST return the health of the player and of every enemy, and every defeated enemy, to the
  start of the world.
- **FR-012**: The demo world MUST be rebalanced (enemy placement, counts or values) so that the owner can clear any
  one map from full health by careful play; the result is checked by the owner's playtest.
- **FR-013**: The combat rules MUST be usable and testable without the screen, like the movement rules.

### Key Entities

- **Combat values (stats)**: health maximum and the attack and defense numbers of one kind of combatant; the player
  has one set, each enemy kind one set. Stored in data files.
- **Enemy kind**: a named set of melee combat values that the map data refers to for each enemy start.
- **Selection**: the one enemy of the current map the attack keys act on (or none), followed as the enemy moves;
  with the auto-targeting switch, a player setting that lets the attack keys select the nearest reachable enemy.
- **Combatant health**: the current health of the player and of each enemy on each map, part of the world state.
- **Attack**: one way to attack (melee, ranged; later skills): its range and hit and damage values. The player
  and the enemy kinds list the attacks they have.
- **Attack outcome**: who attacked whom, hit, miss, too far or blocked, damage dealt, whether the target was
  defeated; what the HUD
  line describes and what the tests check.
- **Defeated state**: the world state after the player's health reached zero, in which only restart is accepted.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: The owner can select an enemy and defeat it in melee and with a ranged attack in the demo on the first
  try, with the HUD line telling what happened every turn (including too far and blocked).
- **SC-002**: Changing a combat value in a data file changes the demo's behavior on the next run with no code
  change, in 100 % of the documented values.
- **SC-003**: In the rebalanced demo, the owner can clear each of the four maps from full health in at least one
  playtest each, and is defeated at least once by careless play.
- **SC-004**: Replaying the same sequence of at least 200 actions, with at least 20 attacks, after a restart gives
  identical hits, misses, damage and final world state in 100 % of runs.
- **SC-005**: In 100 % of checked turns, no health exceeds its maximum, no defeated enemy remains on a map, the
  selection is either none or an enemy on the current map, and every invalid combat data value is reported with a
  message that names it.

## Assumptions

- Movement and attacks are in the four directions only, as in Spec 001 and Spec 002; adjacency means one of the four
  neighbor cells.
- One player character, no allies; enemies never attack each other.
- No equipment, items, skills or ammunition yet: the player's attack values come from the player's data (weapons and
  ammunition are Spec 007, skills later); ranged attacks have unlimited use.
- No healing and no health regeneration in this feature.
- Defeat is not permanent death: restart rebuilds the world (permanent progress and respawn are Spec 008, saves Spec
  013).
- Line of fire uses the map's walls only; there is no field of view yet (Spec 004). Enemies see the player through
  walls as before (they chase by the Spec 001 step).
- Enemy behavior other than "attack when adjacent" stays the greedy chase of Spec 001 (pathfinding and behavior
  trees are Spec 005).
- Combat data uses plain data files of this project; the general item, skill and monster data layer is Spec 006,
  which may later move these values into its own format.
- Animations and sound for attacks are out of scope; the outcome is shown at once with colored squares and the HUD
  line.
- Player-facing combat text (HUD line, defeat message, too far, blocked) is new translation keys with `zh_TW` and
  `en` rows; the `zh_TW` text of the keys added on 2026-12-14 is confirmed by the owner before implementation.
