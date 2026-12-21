# Feature Specification: Data Layer (Items, Skills, Monsters)

**Feature Branch**: `007-data-layer`

**Created**: 2026-12-20

**Status**: Draft

**Input**: User description: "007". Roadmap entry (TODO.md): "Data layer: item, skill and monster data formats
(Pandora or native Resources, evaluate first) → demo".

**Game Design Pillars**: 1 (Every step is a decision: skills with a cooldown and a stamina cost make the player choose
what to use now and what to save) and 3 (Repeatable adventures, irreversible progress: items are marked as ordinary or
permanent, the distinction that respawning in Spec 009 builds on).

## Clarifications

### Session 2026-12-20

- Q: How far does the demo go, with inventory and equipment planned for Spec 008? → A: Monsters and skills are loaded
  from the new data and the player can use data-defined skills in the world demo. Items are defined, validated and
  shown in a simple catalog screen; picking up and using items is left to Spec 008.
- Q: What limits the use of a skill? → A: Both a cooldown in turns and a resource cost; each skill sets either, both
  or neither.
- Q: Which skill effects does the first version cover? → A: Damage to one enemy, healing oneself, and damage in an
  area around the target cell. Status effects are out of scope.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - One catalog defines every monster and skill (Priority: P1)

The owner defines each skill and each monster once, under a unique id, in a shared catalog. Monsters name their skills
by id, and worlds name the monsters they use by id. The shipped demo monsters and attacks move to the catalog without
changing how the game plays.

**Why this priority**: The other stories and Specs 008 to 014 refer to catalog entries; it is useful alone because
monsters can be shared between worlds and tuned in one place.

**Independent Test**: Replay a fixed action sequence in the demo world before and after the move and compare every
turn; change one monster value in the catalog and see it in the demo.

**Acceptance Scenarios**:

1. **Given** the demo monsters and attacks defined in the catalog with their present values, **When** a fixed sequence
   of actions using only movement, waiting, melee and ranged attacks is replayed, **Then** every turn gives the same
   cells, health, outcomes and enemy behavior as before this feature. An outcome is who attacked whom, reach, hit,
   damage and defeat; the internal ids of enemy attacks may change, because skill ids are now unique.
2. **Given** a monster used on several maps, **When** one of its values is changed in the catalog, **Then** every
   enemy of that kind uses the new value on the next run, with no code change.
3. **Given** a new monster entry that uses existing skills and personalities, **When** a world names it and a map
   places it, **Then** it appears and acts with no code change.

---

### User Story 2 - Use skills in the world demo (Priority: P2)

Besides the melee (F) and ranged (E) attacks, the player has skills on the number keys: in the demo at least one
stronger single-target attack, one self-heal and one area attack. The HUD shows each skill's key, name, stamina cost
and remaining cooldown, and the player's stamina.

**Why this priority**: This makes the skill format playable and proves it describes more than today's attacks, but it
needs the catalog first.

**Independent Test**: In the world demo, use each skill and see its effect, the stamina spent and the cooldown count
down. Automatically: rule tests of each effect and limit on small fixed maps.

**Acceptance Scenarios**:

1. **Given** a ready skill, enough stamina and a selected enemy it can reach, **When** the player uses the skill,
   **Then** its effect happens, its cost is paid, its cooldown starts and one turn passes.
2. **Given** a skill with cooldown N used on turn T, **When** the player tries it on turns T+1 to T+N, **Then** the
   use is refused; on turn T+N+1 it is ready.
3. **Given** less stamina than the cost, **When** the player tries the skill, **Then** the use is refused.
4. **Given** a refused use, **When** it is refused, **Then** no turn passes, nothing in the world changes, the
   selection stays as it was and the HUD says why (cooldown, stamina, full health or no target).
5. **Given** a wounded player, **When** they use a self-heal, **Then** no target is needed and health rises by the
   rolled amount, never above the maximum. At full health the use is refused.
6. **Given** an area skill with radius R aimed at a reachable enemy, **When** it is used, **Then** every enemy within R
   steps of the target cell (horizontal plus vertical distance) with a clear line from that cell gets its own hit roll
   and, only on a hit, its own damage roll, also when that enemy is outside the skill's range or has no clear line
   from the player; enemies behind a wall as seen from the target cell and the player are not affected.
7. **Given** a selected enemy that is too far or blocked, **When** a ready and affordable damage skill is used on it,
   **Then** one turn passes without a roll as in Spec 003, and neither the cost nor the cooldown applies.
8. **Given** a peaceful enemy in the area, **When** it is rolled against and survives, hit or miss, **Then** it
   becomes hostile as in Spec 006; peaceful enemies outside the area stay peaceful.
9. **Given** a restart, **When** the world is rebuilt, **Then** stamina is full and every skill is ready.

---

### User Story 3 - Define items and browse the catalog (Priority: P3)

The owner defines items in the same catalog. From the world demo, a key opens a simple catalog screen that lists
items, skills and monsters and shows the values of the selected entry.

**Why this priority**: It fixes the item format before the inventory is built on it and lets the owner check the data,
but nothing in play depends on it yet.

**Independent Test**: Open the catalog, visit every entry in both languages and compare the values with the data.
Automatically: a scene test that every shipped entry is listed and shown.

**Acceptance Scenarios**:

1. **Given** the world demo, **When** the player opens the catalog, **Then** items, skills and monsters are listed in
   separate groups, in catalog order, by translated name.
2. **Given** a selected entry, **When** it is shown, **Then** its name, its description and every value that applies
   to its type appear, and references to other entries appear by translated name.
3. **Given** the open catalog, **When** movement, attack or skill keys are pressed, **Then** no turn passes; closing
   it returns to the unchanged world, with the same selected enemy.
4. **Given** the shipped catalog, **When** it is read, **Then** it has at least one item of each category.

---

### User Story 4 - Mistakes in the data are reported clearly (Priority: P4)

When an entry is invalid, the demo shows the data error instead of the map, and an English message names the entry, the
field and the problem. All problems are reported together.

**Why this priority**: The amount of data grows with every later spec; until then the shipped data can be checked by
its own tests.

**Independent Test**: Load data with each kind of mistake and compare the messages; load one file with several
mistakes and see all of them.

**Acceptance Scenarios**:

1. **Given** data with one invalid value, **When** it is loaded, **Then** a message names the entry id, the field and
   the problem, and the demo shows the data error.
2. **Given** data with several mistakes in different entries, **When** it is loaded, **Then** all are reported at once.
3. **Given** a reference to an id that does not exist or has the wrong type, **When** it is loaded, **Then** the
   message names both the referring entry and the missing id.

---

### Edge Cases

- The same id may be used by an item and a skill, but not by two entries of the same type.
- An entry without an id is reported by its type and position in the catalog.
- An empty catalog group is valid; a reference into it is an unknown reference.
- A skill with cost 0 and cooldown 0 can be used every turn; melee and ranged attacks stay this way.
- A skill whose cost exceeds the player's maximum stamina could never be used and is a data error when the player has
  it.
- When several limits refuse a use, the HUD names the first in this order: cooldown, stamina, full health, no target.
- With no enemy selected, a damage skill follows the Spec 003 rule for attack keys: auto-targeting, when on, selects
  the nearest visible enemy the skill can reach; otherwise there is no target. Cooldown and stamina are checked first:
  a use refused for either leaves the selection as it was, also when nothing was selected.
- An area skill can hit enemies the player does not see. They are affected normally, but the combat line reports only
  enemies whose cell the player saw when the skill was used.
- Area rolls happen in a fixed order: the target cell first, then the other cells row by row, left to right.
- Area radius 0 affects only the target cell, exactly like a single-target skill.
- Cooldowns and stamina continue across map edges. Waiting, moving and unreachable attacks count as turns for both; a
  refused action does not.
- If the player is defeated during a turn, only a restart is accepted, for skills as for attacks; the catalog does
  not open either.
- A number key without a skill does nothing and spends no turn. Number keys use only the player's ordered list of
  further skills, also when an attack of an older world happens to have a matching id.

## Requirements *(mandatory)*

### Functional Requirements

**Catalog**

- **FR-001**: Items, skills and monsters MUST be defined in shared data, each with an id that is not empty and is
  unique within its type, a name key and a description key. Adding or changing an entry MUST need no code change.
- **FR-002**: Entries and worlds MUST refer to other entries by id. Each shipped monster and skill MUST be defined in
  exactly one place.
- **FR-003**: The order of entries MUST be fixed by the data, so that lists and rules that depend on order are the same
  on every run.

**Skills**

- **FR-004**: A skill MUST define its effect (damage or self-heal), a stamina cost (0 or more) and a cooldown in turns
  (0 or more). A damage skill also defines its range (1 or more), accuracy (0 to 100), damage bounds (0 or more, lower
  not above upper) and area radius (0 or more). A self-heal defines healing bounds (1 or more, lower not above upper)
  and no range, accuracy or area.
- **FR-005**: Damage skills MUST use the Spec 003 rules. Reach (range and line of fire from the player) MUST be checked
  only for the enemy the skill is aimed at. Hit chance, damage and defeat MUST be resolved separately for each affected
  enemy: one hit roll, then one damage roll only on a hit, before the next enemy's rolls. A miss uses no damage roll.
- **FR-006**: An area skill MUST affect every enemy whose horizontal plus vertical distance from the target cell is at
  most the radius and whose line from the target cell is clear by the Spec 003 line-of-fire rule. The player's range
  and line of fire to those other enemies MUST NOT matter. It MUST NOT affect the player.
- **FR-007**: A performed skill MUST pay its cost and start its cooldown before its effect. An attack on an unreachable
  enemy MUST spend the turn without cost, cooldown or roll.
- **FR-008**: A use MUST be refused, with no turn and no change to the world, when the skill is on cooldown, stamina is
  too low, a self-heal is used at full health, or a damage skill has no target. The reason MUST be shown.
- **FR-009**: The player MUST have a maximum stamina and an amount regained at the end of every turn, both from data.
  Both are whole numbers of 0 or more; a negative value is a data error. With a maximum of 0 the player can only have
  skills that cost 0; with a regain of 0 spent stamina returns only on restart. Stamina starts full and never leaves
  the range from 0 to the maximum. The turn in which a skill is used also regains.
- **FR-010**: The player's data MUST name the melee skill, the ranged skill and an ordered list of 0 to 9 further
  skills, used with keys 1 to 9 in that order. The melee and ranged skills MUST be damage skills with area radius 0,
  cost 0 and cooldown 0, and the melee skill MUST have range 1. A skill MUST NOT appear twice in the list, nor be both
  in the list and the melee or ranged skill; each of these is a data error.
- **FR-011**: All skill rolls MUST come from the seeded combat generator in a fixed order. Stamina and cooldowns MUST be
  part of the world state and return to their start values on restart.

**Monsters**

- **FR-012**: A monster MUST define everything an enemy kind defines today (map character, health, defense, evasion,
  attacks, sight range, personality, initiative) with the same meaning and limits, naming its attacks as skills.
- **FR-013**: Enemies MUST keep using only their first skill, which MUST be a damage skill with area radius 0, cost 0
  and cooldown 0.

**Items**

- **FR-014**: An item MUST define its category (weapon, armor, consumable, material or key item), its weight in whole
  grams (0 or more), its largest stack (1 or more) and whether it is permanent.
- **FR-015**: A weapon MUST name at least one damage skill it grants. Armor MUST define a defense bonus and an evasion
  bonus (each 0 or more, at least one above 0). A consumable MUST name exactly one skill it performs. Weapons, armor
  and key items have a largest stack of 1. A key item MUST be permanent.
- **FR-016**: Items MUST NOT affect play in this feature.

**Validation and display**

- **FR-017**: All data MUST be validated when the world loads: the limits above, unknown or wrongly typed references,
  duplicate or empty ids, missing keys, and values set on a type they do not apply to. Every problem MUST be reported
  together as English messages naming the entry, the field and the problem, and the demo MUST show the data error
  instead of the map.
- **FR-023**: Every number in an item, skill, monster or player entry MUST be a whole number. A fraction (for example a
  cooldown of 1.5) MUST be reported as a data error naming the entry and the field, never rounded silently.
  The one exception: a value so close to a whole number that the engine's number format (about 15 significant
  digits) cannot tell them apart, such as 1.00000000000000001, counts as that whole number (owner decision,
  2026-12-20).
- **FR-018**: The catalog screen MUST list every entry by type and show all values that apply to the selected entry.
  Opening, using and closing it MUST NOT pass a turn or change the world.
- **FR-019**: The HUD MUST show current and maximum stamina and, for each of the player's numbered skills, its key,
  name, cost and remaining cooldown.
- **FR-020**: All player-facing text MUST use translation keys with `zh_TW` and `en` text. The owner confirms the
  `zh_TW` text before implementation.

**Compatibility**

- **FR-021**: The rules of Specs 001 to 006 MUST stay unchanged except where this spec extends them, including worlds
  without combat, vision or behavior data and the one-map demo.
- **FR-022**: Catalog, skill and validation rules MUST be usable and testable without the screen.

### Key Entities

- **Catalog**: the ordered collection of all items, skills and monsters.
- **Skill**: an action with an effect, a cost and a cooldown; used by the player and monsters, granted by weapons and
  performed by consumables.
- **Monster**: an enemy kind with its combat, sight and behavior values and its skills.
- **Item**: a thing the player can own from Spec 008 on, with a category, weight, stack size and permanence.
- **Stamina**: the player's resource for skills; part of the world state.
- **Cooldown**: the remaining turns before a skill can be used again, one per player skill; part of the world state.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A replay of at least 200 actions recorded before the data move, with map changes and both attacks, gives
  identical cells, health, outcomes (as defined in User Story 1, scenario 1) and behavior on 100 % of turns
  afterwards.
- **SC-002**: A replay of at least 200 actions that uses every skill effect, refuses a use for each reason and hits at
  least two enemies with one area skill is identical on 100 % of turns after a restart.
- **SC-003**: 100 % of the validation rules have a test with invalid data whose message names the entry and the field,
  and one load of data with at least five mistakes reports all of them.
- **SC-004**: A catalog of 500 entries loads and is validated in under 1 second in the headless test run, both on the
  development machine and in the GitHub check.
- **SC-005**: 100 % of shipped entries appear in the catalog screen with a name and a description in both languages.
- **SC-006**: In a playtest the owner uses a single-target skill, a self-heal and an area skill, sees a use refused for
  cooldown and for stamina, and browses an item of every category.
- **SC-007**: The owner can add a new monster that uses existing skills to the demo by editing data files only.

## Assumptions

- The resource is called stamina and belongs to the player only. How it relates to fatigue is decided in Spec 011.
- Enemies choosing among several skills, or using costs, cooldowns, healing or areas, is left to a later spec.
- Inventory, picking up, using, equipping and dropping items, equipment slots and weight limits belong to Spec 008;
  loot and respawning to Spec 009; recipes to Spec 012. Formats for these are added by those specs.
- Retuning attack and sight ranges stays with Spec 008, as the roadmap says.
- Status effects, damage types, levels and learning skills are out of scope.
- Whether the data uses Pandora, the engine's own data files or plain text files is decided in the plan's research,
  checking Godot 4.7.2 support, the licence, headless testing and readable diffs. This spec does not depend on the
  choice.
- Actual values (costs, cooldowns, damage, stamina) are tuned by playtesting in the data.
- Placeholder presentation is enough: text lists and the existing colored squares, without item icons.
- There are no saved games yet, so no saved data has to be converted.
