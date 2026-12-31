# Architecture

The current design of `develop`. Every plan's Design Delta compares against this document, and a feature that changes
what it describes updates it before merging (constitution, "Design First"). Created by Spec 001, updated by Spec 002, Spec 003, Spec 005, Spec 006, Spec 007 and Spec 008.

## Layers

| Layer | Folder | Rules |
| --- | --- | --- |
| Rules | `scripts/core/` | Pure GDScript (`RefCounted` or static), no `Node` in any signature, unit-tested headless with GdUnit4 (`tests/core/`) |
| Data definitions | `scripts/core/*_resource.gd`, `scripts/core/catalog_fields.gd` | `Resource` classes that define the data file formats, and the field tables of the catalog's JSON files; read only by the rules that parse them |
| Data | `data/` | `.tres` files of those resources and the catalog's JSON files in `data/catalog/` (`tests/data/` checks the shipped files) |
| Presentation and input | `scripts/nodes/`, `scenes/` | Thin node scripts: turn input actions into rule calls, draw state, show text by key; covered by headless scene tests (`tests/scenes/`) |
| Text | `translations/` | Key-based CSV (`zh_TW`, `en`, `_source_hash`); code and scenes use keys only |

```mermaid
flowchart TB
  subgraph data["data/"]
    M["maps/demo_map.tres (MapLayoutResource)"]
    W["world/demo_world.tres (WorldResource + WorldMapResource)"]
    WM["maps/world/*.tres (MapLayoutResource)"]
    CO["combat/demo_combat.tres (CombatResource)"]
    CA["catalog/*.json (skills, monsters, items, player)"]
    CO --> CA
    VI["vision (VisionResource, sub-resource)"]
    W --> WM
    W --> CO
    W --> VI
    W --> BE["BehaviorResource + PersonalityResource"]
  end
  subgraph core["scripts/core"]
    P["MapLayoutParser"] --> L["MapLayout"]
    T["TurnEngine"] --> S["GameState"]
    T --> L
    T --> E["EnemyStep"]
    WP["WorldParser"] --> WO["World (WorldMap, MapLayout)"]
    WP --> P
    WP --> CS["CombatSource"] --> CAP["CatalogParser (CatalogFields, CatalogRules)"]
    CAP --> CAT["Catalog (Skill, Monster, Item, PlayerEntry)"]
    WP --> CP["CombatParser"] --> C["Combat"]
    WE --> SK["SkillTurn (stamina, cooldowns)"]
    WE["WorldEngine"] --> WS["WorldState (MapState, Pursuer, AttackOutcome)"]
    WE --> WO
    WP --> BP["BehaviorParser"] --> EB["EnemyBehavior"]
    WE --> ET["EnemyTurn"] --> EB
    ET --> PS["PathStep"]
    ET --> VS
    WE --> C
    WE --> VS["Vision (line of sight)"]
    TG["Targeting (selection)"]
  end
  subgraph nodes["scenes/demo + scripts/nodes"]
    D["GridDemo"] --> V["MapView (_draw)"]
    WD["WorldDemo (HUD: map name, health, stamina, skills, combat line)"] --> V
    WD --> IP["InventoryPanel"] --> WE
    WE --> IR["InventoryRules"] --> PLAN["InventoryPlan"]
    WE --> INV["InventoryState (pack, equipment, ground)"]
    WD --> CSC["CatalogScreen"] --> CV["CatalogView (rows)"]
    D --> I["TurnInput"]
    WD --> I
    WD --> TG
  end
  M --> P
  W --> WP
  D -- "try_move / wait / reset" --> T
  T -- "signal state_changed" --> D
  CA --> CAP
  WD -- "try_move / wait / attack / reset" --> WE
  WE -- "signal state_changed" --> WD
```

## Turn engine (Spec 001)

- `TurnEngine` holds one `MapLayout` (static: size, walls, start cells) and the current `GameState` (player cell,
  enemy cells, turn count).
- A turn is one synchronous call: `try_move(direction)` or `wait()` applies the player's action, then every enemy acts
  once in turn order (`EnemyStep.choose`, each seeing the cells already taken by earlier enemies), then the count goes
  up and `state_changed` is emitted once. A refused move changes nothing and emits nothing. `reset()` returns to the
  start and emits `state_changed`.
- Enemy rule: one step toward a target along the axis with the larger distance (horizontal on a tie), the other
  axis as fallback, otherwise stay (`EnemyStep.step_toward`; `choose` is the step toward the player). No pathfinding:
  only this standalone engine still stops behind walls.
- Deterministic: no randomness in the rules. The turn order of a map is the reading order of its start cells, then
  the order in which pursuers joined it.
- No state machine yet: Godot State Charts (installed) comes in when turns get phases (animations). Spec 003 combat
  resolves inside one synchronous turn and needs none.

## World engine (Spec 002)

- A world is a set of maps of one size on a world grid (`World`, built by `WorldParser`); maps are neighbors when
  their grid cells touch. Moving off an edge enters the neighbor on the facing cell (same row or column) and spends a
  turn; no neighbor or a wall on the facing cell refuses the move. An enemy on the facing cell moves the arrival to
  the nearest free cell of the same opening (`World.arrival_cell`); a full opening refuses the move.
- `WorldEngine` (beside `TurnEngine`) holds the `World` and a `WorldState`: current map, player cell, turn count, one
  `MapState` (enemies and their home cells) per map and the pursuers in transit. Every turn simulates every map:
  without vision, enemies chase on the current map and walk home elsewhere. With vision, perception and
  behavior decide each action on every map. All worlds use shortest paths (Spec 006).
- Pursuit: on a crossing, enemies within `pursuit_distance` (world data, 6 in the demo) of the crossed edge leave
  their map and become `Pursuer`s (with vision only those that have a last known cell after the departure check,
  see "Field of view"); one n cells from the edge appears on the new map at the end of the turn n turns
  after the crossing, on the cell facing it (the nearest floor cell of that edge when it is a wall), one turn later
  while that cell is taken. It then belongs to that map, with its home inward from the arrival cell
  (`World.home_inward`), so settled enemies leave the openings free.
- `reset()` rebuilds the whole world from its data (with combat: health, defeated enemies and the random generator
  included); the same inputs give the same world. `WorldState.current_view()` gives a `GameState` for drawing, so
  `MapView` serves both demos.
- Enemy ids (Spec 003): every enemy has a stable id (`MapState.ids`, a fifth list aligned with cells, homes, kinds
  and health; `Pursuer.id` in transit), assigned 0..n by `WorldState.initial` over the maps in world order, kept while
  it moves and pursues, never reused before a restart. Queries: `enemy_ids(attack_id)` (the current map's enemies,
  nearest first by Manhattan distance, then row, then column; with an attack id only those it can reach),
  `enemy_at(cell)`, `enemy_cell(id)`, `targets(attack_id)`.
- With combat, an adjacent chaser attacks. See Spec 006 for peaceful and fleeing enemies.

## Combat (Spec 003)

- A world with combat data (`World.combat`, a `Combat`; null keeps every Spec 002 rule) gives the player and every
  enemy health and attacks. An attack is data (`AttackResource`: range, accuracy, damage bounds), so melee, ranged and
  skills share one rule: `WorldEngine.attack(slot, target_cell)` (Spec 007: the player's attacks are addressed by
  slot, `melee`, `ranged`, `skill_1` to `skill_9`; in inline worlds each attack id is its own slot).
- Reach: Manhattan distance between 1 and the attack's range; for a range above 1 also a line of fire (the cells of a
  Bresenham line between the two cells, endpoints excluded, are not walls; `Combat.line_clear`). An attack on an
  enemy it cannot reach still uses the turn: one `AttackOutcome` with `reach` `TOO_FAR` or `BLOCKED` (checked in
  that order), no roll. `attack` refuses (false, nothing changed) without combat, while defeated, for an empty slot,
  a cell without a visible enemy, and (Spec 007) for cooldown, stamina or full health (see "Skills").
- Resolution (`Combat.resolve`): hit chance = accuracy minus the target's evasion, clamped to the combat's
  `hit_chance_min..hit_chance_max`; one hit roll 1..100; on a hit one damage roll in the attack's bounds minus the
  target's defense, at least 1. An enemy at zero health is removed (with its home, kind, health and id); the player at
  zero health is defeated, the rest of the enemies' turn is skipped and only restart is accepted.
- Turn order: the player's action, then every map's enemies, maps in world order (the current map keeps its
  position) and enemies in turn order (see Spec 006), then the pursuers. Every outcome of the turn is in
  `WorldState.outcomes`, read by the HUD after `state_changed`.
- Determinism: the rolls come from one `RandomNumberGenerator` seeded by `CombatResource.rng_seed`; its state is
  `WorldState.rng_state` (loaded before and stored after the rolls of a turn), so a copy of the state, a restart or a
  replay repeats every roll.
- Selection (`Targeting`, pure): one selected enemy id that both attack keys act on, and the auto-targeting switch.
  It turns input actions into commands (move, wait, attack, restart) for the engine; a click only selects. The demo
  keeps the selection while its enemy is on the current map (`keep_only(enemy_ids())` after each turn) and clears it
  on a map change.

## Field of view (Spec 005)

- A world with vision data (`World.has_vision`, from `WorldResource.vision`; null keeps every Spec 002 / 003 rule)
  gives the player and every enemy a sight range: the player's and a default for enemies in the data, an optional
  override per enemy kind (`World.sight_of_kind`).
- One symmetric rule (`Vision.sees`, pure): the target is within the round range (`dx² + dy² <= r * (r + 1)`) and
  either of the two Bresenham lines between the cells is clear: no wall on its inner cells, and no diagonal step
  between two walls. A cell sees itself. `Vision.visible_cells` applies it to every cell of the range square.
- The view: `WorldState.visible` (one byte per cell of the current map) is recomputed at the end of every turn (the
  fatal one included), at construction and on `reset()`; every visible cell is added to `MapState.seen` of the
  current map and kept until restart, across crossings. `WorldEngine.cell_states()` gives 2 visible, 1 remembered,
  0 unknown per cell; `is_visible(cell)`.
- Perception (hostile enemies without a flight response): an enemy that sees the player records the player's cell in
  `MapState.last_known`, then attacks when next to them (with combat) or steps toward them; an enemy that does not
  see the player steps toward its last known cell and forgets it when the step lands on it or is refused (home from
  its next action for non-wanderers). Otherwise it resumes idle behavior.
- Departure check: before a crossing, each hostile enemy that sees the player and is not flee-minded records the departure
  cell; then hostiles within pursuit distance pursue if they have a last known cell and are not flee-minded. A pursuer arrives with no
  memory.
- Selection: `enemy_ids`, `targets` and `enemy_at` skip enemies on cells that are not visible, and `attack` on such a
  cell is refused; the existing `keep_only` call therefore deselects an enemy that leaves the view.

## Enemy behavior (Spec 006)

- `EnemyTurn` chooses an action synchronously. `enemy_mode(id)` reports the last action's mode and
  `enemy_hostile(id)` the current disposition. High initiative starts hostile. Medium and low start peaceful.
  A rolled attack, even a miss, makes a survivor hostile until reset. A blocked or out-of-range attack does not.
- **Chasing and searching** use `PathStep`. Breadth-first search from the goal ignores actors until the first
  step. Choose a free neighbor one step closer, preferring the longer axis toward the goal (horizontal on ties),
  then the other axis, then right, left, down, up. Stay if none qualifies. Chasers share the player's distance
  field with fleeing enemies for this turn. Other point searches stop when they label the starting cell.
- **Fleeing** overrides chase on sight. A flee-minded hostile forgets the player and cannot pursue across edges.
  It takes the free neighbor farthest by walking distance if that increases distance, breaking ties right, left,
  down, up. When cornered beside the player it attacks if combat is enabled.
- **Wandering** includes pauses and walking home. Low initiative or radius zero means walk home. Otherwise pick
  a floor cell other than the current cell within walking radius of home in row-major candidate order using a separate seeded
  generator. An occupied target or refused step drops the target. Arrival draws a pause that begins on the following action.

## Catalog (Spec 007)

- Shipped combat content lives in one catalog folder (`data/catalog/`): `skills.json`, `monsters.json`, `items.json`
  and `player.json`. JSON is read by our own parser, because `.tres` rounds a fractional value into an `int` field
  without a message and Pandora is still alpha (`specs/007-data-layer/research.md` R1, R2).
- `CombatSource.resolve(resource)` gives the effective combat data: inline Spec 003 data as it is; with
  `CombatResource.catalog_dir`, a `CombatResource` whose player is the catalog's and whose enemy kinds are the
  monsters named in `CombatResource.monsters`, in that order. `WorldParser` passes the effective data to
  `BehaviorParser` and `CombatParser` and keeps the `Catalog` in `World.catalog`.
- `CatalogParser.parse(folder)` checks files, then entries in file order (`CatalogFields` field tables, then the
  entry rules of `CatalogRules`), then references (`CatalogRules`); `CombatSource` adds the world's use of the
  catalog (messages D30 to D34). Every problem is one English message, `WorldParser` prefixes them with `combat: `;
  a broken entry or an unusable file adds no follow-up message for what names it.
- `Catalog` holds `Skill` (extends `AttackResource`), `Monster` (extends `CombatantResource`, with a description
  key), `Item` (category weapon, armor, consumable, material or key item) and `PlayerEntry` (combatant, stamina,
  slots, numbered skills). InventoryState refers to these read-only definitions by ID.
- `CatalogView.rows(entry)` gives the label keys and values the catalog screen shows.

## Skills (Spec 007)

- A `Skill` has an effect (damage or heal), a cost in stamina, a cooldown in turns and, for damage, a radius. A basic
  skill is a damage skill without cost, cooldown or radius; melee, ranged and every enemy's first skill are basic.
- `SkillTurn` (`WorldEngine.skills`) answers `check(slot)` and `check_numbered(n)` with the first refusal of
  cooldown, stamina and full health (`NO_TARGET` comes only from `Targeting`), `remaining(slot)` and
  `area_targets(skill, target)`: enemies of the current map within Manhattan distance `radius` of the target with a
  clear line from it, target first, then by row and column, visible or not (unseen outcomes are flagged
  `seen = false` and left out of the combat line).
- Order inside a turn: refusals before anything changes; a heal pays, then rolls; a damage skill out of reach uses the
  turn without cost; in reach it pays, fixes the targets and strikes each. At the end of every turn (moves, waits,
  crossings and the fatal turn included) stamina regains up to the maximum and every cooldown above 0 goes down by
  one; a used skill's cooldown is stored as N + 1, so N turns are refused after the use turn.
- Details: [007-data-layer/contracts/skill-engine.md](007-data-layer/contracts/skill-engine.md).

## Inventory and equipment (Spec 008)

- A catalog player requires a positive integer `carry_limit` in grams. Weapon skills must fit the
  maximum stamina. Each `WorldMapResource.pickups` array holds dictionaries with a walkable
  `cell` (Vector2i), an `item` ID and a positive whole `count`. InventoryRules validates raw entries
  and splits them in declaration order. Inline and noncombat worlds have no inventory.
- `WorldResource.starting_loadout` defaults to an empty array. Each dictionary names an
  `item` (string) and a positive integer `count`. Omit `slot` to carry the stack or set it to
  `weapon` or `armor` for a single compatible item. Duplicate slots, excess load, invalid
  references and more than nine numbered skills stop loading.
- WorldParser builds `World.starting_inventory`. Each session and restart copies its ordered stacks,
  serial counter, slots and ground piles. A pile key is (cell x, cell y, map index). A crossing
  changes the accessible pile while the player keeps all carried items and timers.
- `WorldEngine.transfer` checks the entire quantity before starting a turn. The oldest matching stacks
  drain or fill first. Permanent items cannot be dropped. Each worn item counts once toward load.
- `InventoryRules.plan` checks a typed `InventoryRequest` and returns an independent candidate
  or a refusal. The panel tracks surviving stack serials and shows equipment previews. Gear and
  transfers both revalidate and replace the inventory before enemy actions. EnemyTurn resolves the strike
  against base stats plus the current armor. A rejected action starts no turn and emits no signal.
- SkillTurn resolves learned skills then distinct weapon skills, excluding the two basic slots.
  More than nine numbered skills rejects a swap. `WorldState.cooldown_index` maps each skill ID
  to a stable position in the packed timers. Hidden timers tick at the same turn boundary as
  visible timers. A fatal action still completes its turn, skipping later enemies and arrivals.

## Map data format (Spec 001)

`MapLayoutResource.rows`: one string per row, `#` wall, `.` floor, `@` player start (exactly one), `E` enemy start;
at most 40 x 22 cells. Since Spec 003 `MapLayoutParser.parse` takes the enemy glyphs (`"E"` by default); in a world
with combat every enemy kind's glyph marks an enemy start of that kind (`MapLayout.enemy_glyphs`). `MapLayoutParser.parse` returns a layout or every problem as an English message; with
`require_player = false` (world maps) a map without `@` is valid.
Details: [001-grid-turn-movement/contracts/map-layout-format.md](001-grid-turn-movement/contracts/map-layout-format.md).

## World data format (Spec 002)

`WorldResource`: `pursuit_distance` and `maps`, each a `WorldMapResource` (`id`, `name_key`, `grid_cell`, `layout`).
Every map has the same size, one grid cell, a unique id and a name key; exactly one map holds the `@`. Neighbors are
implicit from the grid cells. `WorldParser.parse` returns a `World` or every problem as an English message, plus
warnings (maps that cannot be reached). Details:
[002-linked-maps/contracts/world-format.md](002-linked-maps/contracts/world-format.md).

## Combat data format (Spec 003)

`WorldResource.combat` (optional): a `CombatResource` with `rng_seed`, `hit_chance_min`, `hit_chance_max`, the
`player` and `enemy_kinds` (`CombatantResource`: `id`, `name_key`, `glyph` for enemy kinds, `max_health`, `defense`,
`evasion`, `attacks`; `AttackResource`: `id`, `name_key`, `max_range`, `accuracy`, `damage_min`, `damage_max`). The
player has the attacks `melee` (range 1) and `ranged`; enemies use their first attack; the first kind is the default.
`CombatParser` (called by `WorldParser`) reports every problem as an English message. The demo uses
`data/combat/demo_combat.tres`. Details:
[003-turn-based-combat/contracts/combat-format.md](003-turn-based-combat/contracts/combat-format.md).

Since Spec 007 a `CombatResource` may instead name a catalog: `catalog_dir` and `monsters` (the ids of the world's
monster kinds; the first is the default), with no `player` and no `enemy_kinds` of its own (D30). The demo's
`demo_combat.tres` keeps only the seed, the hit chance bounds, the folder and the monster ids. With catalog data
`CombatParser` checks only the world-level values.

## Catalog data format (Spec 007)

Four JSON files in the catalog folder: three lists of objects (`skills.json`, `monsters.json`, `items.json`) and one
object (`player.json`). Whole numbers only; text keys for names and descriptions; ids unique per file. Skills:
effect, cost, cooldown, and range, accuracy, damage bounds, radius for damage or heal bounds for heal. Monsters:
glyph, health, defense, evasion, skills (the first attacks), optional sight range, personality and initiative.
Items: category, weight, max stack, permanent, and per category skills (weapon), defense and evasion (armor) or one
skill (consumable). Player: health, defense, evasion, stamina and regain, carry limit, melee, ranged and up to nine numbered
skills. Messages D1 to D34:
[007-data-layer/contracts/catalog-format.md](007-data-layer/contracts/catalog-format.md).

## Vision data format (Spec 005)

`WorldResource.vision` (optional): a `VisionResource` with `player_sight_range` and `enemy_sight_range`, each
1..40; `CombatantResource.sight_range` overrides the enemy range for one kind (0 uses the world's, otherwise
1..40). `WorldParser` and `CombatParser` report a value outside the bounds as an English message. The demo world
uses 8 for the player and 4 for enemies (lowered from 6 after the Spec 005 playtest). Details:
[005-field-of-view/contracts/vision-format.md](005-field-of-view/contracts/vision-format.md).

## Behavior data format (Spec 006)

Optional `WorldResource.behavior` requires vision. Without it all enemies start hostile, never flee and have
radius zero. `BehaviorResource` sets a signed seed, radius (0..40), inclusive pause bounds (0..20), defaults
and named personalities. Enemy kinds can override `personality` and `initiative` (high, medium, low).
Flight policies are never, on_sight and wounded (health percentage at or below a threshold of 1..99).
See [validation B1-B14](006-enemy-ai/contracts/behavior-format.md).

## Scenes

| Scene | Purpose |
| --- | --- |
| `scenes/demo/world_demo.tscn` | Main scene. `WorldDemo` loads `data/world/demo_world.tres`, owns the `WorldEngine` and a `Targeting`, maps the input actions and mouse clicks and shows the HUD (`ui.hud.turn`, the map name by its `map.*.name` key, `ui.demo.keys`, `ui.demo.map_error` for an invalid world; with combat `ui.hud.health`, the combat line `combat.log.*`, `ui.hud.attack_key`, `ui.hud.auto_target`, `ui.demo.combat_keys`; with a catalog `ui.hud.stamina`, one `ui.hud.skill` / `ui.hud.skill_wait` line per numbered skill, `ui.demo.skill_keys`, the refusal line `skill.refused.*`) |
| `scenes/ui/inventory_panel.tscn` | I selects the pack, G the current pile. Tab switches panes. Up/down select a stack or slot, left/right set quantity, Enter transfers and Q equips or removes. Esc closes. MapView marks visible piles only. |
| `scenes/ui/catalog_screen.tscn` | `CatalogScreen` (Spec 007), shown over the world demo with C (`toggle_catalog`) while a catalog exists and the player is not defeated: items, skills and monsters grouped, name, description and the rows of `CatalogView`; up and down move, C or Esc closes; while open every action goes to it and no turn passes |
| `scenes/demo/grid_demo.tscn` | The Spec 001 one-map demo: `GridDemo` with `data/maps/demo_map.tres` and the `TurnEngine` |

The world demo draws peaceful enemies smaller using `peaceful_inset` and gives scavengers a third color.
Both use `MapView` (colored squares; with combat one color per enemy kind and a yellow outline on the selected
enemy, `cell_at(position)` for clicks) and `TurnInput`. With vision `MapView` draws fog from the cell states the
world demo passes (`show_state(..., cell_states)`): visible cells as before, remembered cells as dimmed terrain
(`remembered_dim`) without enemies, unknown cells in `unknown_color`; the selection outline only on a visible cell.

Input path: `TurnInput` (a plain helper owned by each demo) stores one pending action per frame from
`_unhandled_input`; the demo's `_process` asks it for the action to apply, including the repeat of a held move
(0.25 s delay, 0.12 s interval). In the world demo, open panels consume input first. Ordinary world input goes through `Targeting.handle`, whose command the
demo runs on the engine: F (`attack_melee`) and E (`fire`) attack the selected enemy, or with nothing selected and
auto-targeting on (T, `toggle_auto_target`) select the nearest enemy that attack can reach; Tab (`target_next`)
cycles through the current map's enemies, nearest first; Esc (`cancel`) clears; a left click selects the enemy on
the clicked cell or clears on an empty cell (a key action in the same frame wins). Spec 007 adds 1 to 9
(`skill_1` to `skill_9`) for the numbered skills, with the same selection rules as F and E, and C for the catalog
screen. Details:
[001-grid-turn-movement/contracts/input-and-hud.md](001-grid-turn-movement/contracts/input-and-hud.md),
[002-linked-maps/contracts/input-and-hud.md](002-linked-maps/contracts/input-and-hud.md),
[003-turn-based-combat/contracts/input-and-hud.md](003-turn-based-combat/contracts/input-and-hud.md),
[007-data-layer/contracts/view-and-input.md](007-data-layer/contracts/view-and-input.md).

## Saved data

None yet (three save layers arrive with Spec 014). Noted for it: `MapState` (with enemy kinds, health and ids) and
the pursuers are the "map state" layer, with Spec 005's `MapState.seen` and `MapState.last_known`
(`WorldState.visible` is recomputed, not saved); the player's map, cell, turn, health and the random generator state are
runtime state. Spec 006 adds aligned `MapState.hostile`, `modes`, `wander_cells` and `pauses`, hostility and
mode in transit, and `WorldState.behavior_rng_state` for the independent wander generator. Spec 007 adds
`WorldState.stamina` and `WorldState.cooldowns`. Spec 008 adds the cooldown index, pack, worn slots, ground piles and next stack serial to runtime state. Catalog definitions stay shared.
