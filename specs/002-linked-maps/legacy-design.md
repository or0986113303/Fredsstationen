# Joined Maps and Switching (legacy design format)

- Date: 2026-12-13
- Branch: `002-linked-maps`
- Status: Implemented

> Required for every feature (Constitution "Dual Design Documents"). Written from the spec on its own, without
> copying from `plan.md`, so `format-comparison.md` can compare the two. Spec Kit artifacts remain authoritative for
> implementation.

## Background and Goals

Spec 001 gave one map with a turn loop. The game's world is "many independent small maps" (pillar 2), so the next step
is a world: several maps that join at their edges, with the player walking from one to the next. Owner decisions:
maps of one size on a world grid; enemies close to the edge the player leaves follow (within 6 cells, one cell per
turn), the rest walk back home while the player is away; map tools (LDtk and others) are only evaluated now.

What the player sees: a map name on the HUD, an opening in a map's edge that leads to the next map, enemies that come
through the same opening a few turns later, and a map that has "calmed down" when they come back.

## Requirements and Constraints

- Functional: cross an open edge into the neighbor (one turn); refused crossings cost nothing; pursuit within a data
  distance; walk home off screen; restart of the whole world; same inputs, same world; invalid world refused with
  messages; demo of at least four maps.
- Non-functional: a turn well under 1 ms for a handful of maps; crossing shown in the same frame.
- Constraints: rules in `scripts/core/` without nodes, tested first; world as data in `data/`; keyed text; no new
  plugin; Spec 001 behavior and tests must stay intact.

## Options

| Option | Approach | Pros | Cons |
| --- | --- | --- | --- |
| A | Lazy maps: freeze a map's state when the player leaves; on return, replay the turns spent away (walk home, arrivals) before the player acts | Only the current map is worked on per turn; scales to hundreds of maps | Two code paths (live and replay) for one rule; arrivals on a map the player has left must be replayed in the right order with the walk home; harder to test |
| B | Eager world: every turn, run every map (current map chases, others walk home) and deliver due pursuers | One code path; trivially the same result as turn by turn; simple tests | Work grows with the number of maps and enemies (negligible for the demo, a concern for large worlds) |
| C | One big map: place all maps into one large grid and show a window of it | Crossing is ordinary movement; pursuit is natural | Contradicts "independent small maps", Spec 008 per-map respawn and the "map state" save layer; screen scrolling |

**Choice**: Option B, because the demo world is small and one code path is easier to prove deterministic; Option A
can replace it later behind the same engine interface, verified by the same tests.

Engine placement options: (1) extend the Spec 001 turn engine to worlds, (2) a separate world engine next to it.
Choice (2): the Spec 001 engine and its tests stay as they are; a one-map world must behave the same, which a test
compares.

## Design

### Component diagram

```mermaid
flowchart TB
  subgraph data["data/"]
    WR["world/demo_world.tres (WorldResource)"]:::new
    MR["maps/world/*.tres (MapLayoutResource)"]:::new
  end
  subgraph core["scripts/core"]
    WP["WorldParser"]:::new --> MLP["MapLayoutParser"]:::changed
    WP --> W["World / WorldMap"]:::new
    WE["WorldEngine"]:::new --> W
    WE --> WS["WorldState / MapState / Pursuer"]:::new
    WE --> ES["EnemyStep"]:::changed
    TE["TurnEngine"] --> ES
  end
  subgraph nodes["scenes/demo + scripts/nodes"]
    WD["WorldDemo"]:::new --> MV["MapView"]
    WD --> TI["TurnInput"]:::new
    GD["GridDemo"]:::changed --> TI
  end
  WR --> WP
  MR --> WR
  WD -- "try_move / wait / reset" --> WE
  WE -- "signal state_changed" --> WD
  classDef new fill:#1b5e20,stroke:#66bb6a,color:#fff
  classDef changed fill:#0d47a1,stroke:#42a5f5,color:#fff
```

### Flow diagram (one world turn)

```mermaid
flowchart TD
  A["Move key"] --> B{"Target inside the map?"}
  B -- yes --> C{"Floor and free?"}
  C -- no --> R["Refuse: nothing changes"]
  C -- yes --> M["Player steps"]
  B -- no --> N{"Neighbor map, facing cell floor, a free cell in its opening?"}
  N -- no --> R
  N -- yes --> P["Enemies of the old map within the pursuit distance leave it as pursuers (due = turn + 1 + distance)"]
  P --> X["Current map = neighbor, player on the facing cell (or the nearest free cell of the opening)"]
  M --> E
  X --> E["Every map in order: current map chases, other maps walk home"]
  W["Wait key"] --> E
  E --> D["Due pursuers appear (taken cell: try next turn)"]
  D --> T["Turn + 1, signal state_changed"]
```

### Class diagram

```mermaid
classDiagram
  class Resource
  class RefCounted
  Resource <|-- WorldResource
  Resource <|-- WorldMapResource
  WorldResource *-- WorldMapResource : maps
  WorldMapResource --> MapLayoutResource : layout
  RefCounted <|-- World
  RefCounted <|-- WorldMap
  RefCounted <|-- WorldState
  RefCounted <|-- MapState
  RefCounted <|-- Pursuer
  RefCounted <|-- WorldEngine
  World *-- WorldMap : maps
  WorldMap --> MapLayout : layout
  WorldState *-- MapState : maps
  WorldState *-- Pursuer : transit
  WorldEngine --> World
  WorldEngine --> WorldState
  WorldEngine ..> EnemyStep : step_toward
  WorldParser ..> MapLayoutParser : parse rows
  WorldParser ..> World : creates
  WorldState ..> GameState : current_view
```

### Data and saves

- New data: one world file (pursuit distance, list of maps with id, name key, world grid cell and rows file) and
  four map rows files. Missing or broken data refuses the world with a message per problem; an unreachable map is a
  warning.
- Saves: none in this feature. Layer assignment for Spec 013: enemies, homes and pursuers per map are "map state";
  the player's map, cell and the turn count are runtime state.

## Impact on Existing Code

- Map parser: accept a map without a player start when asked (default unchanged).
- Map layout: remember whether it has a player start.
- Enemy step rule: a general "step toward a target, avoiding these cells" used for chasing and walking home.
- Grid demo: its input handling moves to a shared helper; behavior unchanged.
- Main scene: the world demo.
- No existing save data to be compatible with.

## Test Plan

- GdUnit4 unit tests (`scripts/core/`): world parsing and every message; neighbor and entry cell helpers; crossing
  allowed / refused in each direction; turn counter across maps; pursuit timing for distances 0, 3, 6 and 7; arrival
  on a wall cell, on a taken cell, with an edge without floor; pursuers arriving after the player left; pursuit back;
  walk home one cell per turn and stopping at a wall; reset; seeded 200-action replay crossing at least 10 times with
  the invariants every turn; one-map world equals the Spec 001 engine; the new step function.
- Headless scene tests: map name in both languages; crossing redraws in the same frame; invalid world shows the error
  label; Spec 001 scene tests still pass after the input refactor.
- Playtest (supplement only): find openings, lure a pursuer, see the walk home, feel of crossing.

## Open Items

- Map names in Traditional Chinese: proposed during implementation, confirmed by the owner.
- Large worlds: switch to lazy maps (Option A) when the number of maps makes eager turns measurable.

## Decision Log

Where the implementation differs from this design, and why.

- 2026-12-13, after the US1 playtest: a pursuer's home on its arrival cell would park it on an opening for good once
  the player left by another edge. Owner decision: both remedies. The home moves to the first floor cell inward
  from the arrival cell, and a player whose facing cell holds an enemy arrives on the nearest free cell of the same
  opening (refused only when the whole opening is taken). Spec, data-model, research R4 and tasks T023-T025 updated
  before the code.
- 2026-12-13, US2 implementation: "the entry edge has no floor, so no pursuit" cannot happen, because a crossing
  is refused unless the player's own facing cell on that edge is floor. `WorldEngine._pursuit_cell` keeps the
  guard (it returns no cell and the enemy stays), but no test can reach it. The pursuit and walk-home tests live in
  `tests/core/world_pursuit_test.gd` and `tests/core/world_walk_home_test.gd` instead of
  `tests/core/world_engine_test.gd`, which would pass gdlint's 20 public methods per file.
- 2026-12-13, US3 implementation: the seeded replay (SC-004, SC-005) was planned on the demo world, but every
  scripted walker tried (shortest path with or without avoiding enemies, 10 % or 30 % random actions, turning back
  after some crossings, either tour direction) crossed 0 times in 200 actions: without combat, the station's three
  enemies move as fast as the player and corner it before it reaches an opening. The replay runs instead on a 2 x 2
  tour world built in `tests/core/world_replay_test.gd` (11 x 9 maps, pillars, one enemy each, openings five cells
  wide), where the chosen walker crosses far more than 10 times and pursuits happen (asserted through
  `WorldState.next_order`). SC-004 asks for a replay that crosses at least 10 times, not for the demo world, so the
  criterion is unchanged. The cornering itself is a game design question for the combat spec, reported to the owner.
