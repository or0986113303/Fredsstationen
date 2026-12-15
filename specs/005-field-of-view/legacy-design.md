# Field of View (legacy design format)

- Date: 2026-12-15
- Branch: `005-field-of-view`
- Status: Confirmed (owner, 2026-12-15)

> Required for every feature (Constitution "Dual Design Documents"). Written from the spec on its own, without
> copying from `plan.md`, so `format-comparison.md` can compare the two. Spec Kit artifacts remain authoritative for
> implementation.

## Background and Goals

Until now the player sees every map in full and every enemy on the current map knows where the player is. The game
loses two kinds of decisions: where to look next, and how to use walls to avoid a fight. This feature gives both
sides eyes: the player sees only nearby cells not hidden by walls and remembers what was seen, and enemies react only
to what they see. Pillars: 1 (every step is a decision) and 2 (small maps worth exploring).

Referenced: the field-of-view conventions of classic roguelikes (visible, remembered and unknown cells; symmetric
sight so that "I can see it" means "it can see me"); the owner's decisions of 2026-12-15 (lost-sight search, pursuit
only by chasing enemies).

## Requirements and Constraints

- Functional:
  - three cell states on screen; memory per map, kept across map changes and cleared on restart;
  - only visible enemies can be selected or attacked;
  - enemies chase only when they see the player, search the last known cell, give up on arrival or when blocked,
    then go home;
  - only chasing enemies follow across an edge, decided before the player leaves;
  - sight ranges from data, 1 to 40.
- Non-functional: one turn's view and perception under 5 ms on a full-size map (spec SC-005); deterministic replays.
- Constraints: rules in `scripts/core/` without nodes; values in `data/`; existing Spec 002 / 003 tests must keep
  passing unchanged; no plugin.

## Options

| Option | Approach | Pros | Cons |
| --- | --- | --- | --- |
| A | Shadowcasting from the player for the view; a separate ray test for enemies | Fast; standard roguelike view | Two rules; shadowcasting is not symmetric, so FR-002 fails without extra work |
| B | One line-of-sight test between two cells, symmetric by testing the line in both directions; the view is that test applied to every cell in range | One rule for both sides; symmetric by construction; reuses the Bresenham idea already used for the line of fire | More line tests for the player's view (acceptable on maps of at most 880 cells) |
| C | Precomputed visibility table per map (every cell pair) built at load | Constant-time queries | Memory (880² pairs per map), load time, and complexity for no visible gain at this size |

**Choice**: Option B, because the spec's central requirement is one symmetric rule shared by player and enemies, and
the map size keeps the brute-force cost small.

How field of view is switched on:

| Option | Approach | Pros | Cons |
| --- | --- | --- | --- |
| D | Always on | Simplest data | Changes every existing chase, pursuit and selection test (against Constitution III) |
| E | On when the world data has a vision section | Old worlds and tests unchanged; same pattern as combat | One more optional section to validate |

**Choice**: Option E.

## Design

### Component diagram

```mermaid
flowchart TB
  subgraph data["data/"]
    W["world/demo_world.tres"]:::changed
    VR["vision section (ranges)"]:::new
    W --> VR
  end
  subgraph core["scripts/core"]
    LOS["LineOfSight (symmetric test, visible set)"]:::new
    WE["WorldEngine"]:::changed
    WS["WorldState + MapState (memory, last known cells)"]:::changed
    WP["WorldParser (range validation)"]:::changed
    WE --> LOS
    WE --> WS
  end
  subgraph nodes["scripts/nodes"]
    MV["MapView (fog colors)"]:::changed
    WD["WorldDemo"]:::changed
  end
  VR --> WP
  WD -- "turn calls" --> WE
  WE -- "signal state_changed" --> WD
  WD -- "cell states" --> MV
  classDef new fill:#1b5e20,stroke:#66bb6a,color:#fff
  classDef changed fill:#0d47a1,stroke:#42a5f5,color:#fff
```

### Flow diagram

```mermaid
flowchart TD
  A["Player action accepted"] --> X{"Crossing?"}
  X -- yes --> P["Departure map enemies look at the player's cell; seers remember it"]
  P --> Q["Enemies near the edge that remember the player pursue"]
  Q --> E
  X -- no --> E["Each enemy acts in turn order"]
  E --> S{"Sees the player?"}
  S -- yes --> C["Remember cell; attack if adjacent, else step toward player"]
  S -- no --> L{"Remembers a cell?"}
  L -- yes --> M["Step toward it; forget on arrival or when blocked"]
  L -- no --> H["Step toward home"]
  C --> V
  M --> V
  H --> V["Recompute player's visible cells; add them to the map's memory"]
  V --> N["Emit state_changed; demo redraws with fog"]
```

### Class diagram (inheritance and dependencies)

```mermaid
classDiagram
  class LineOfSight {
    <<static>>
    +can_see(layout, a, b, range) bool
    +visible_set(layout, from, range) PackedByteArray
  }
  class WorldEngine {
    +cell_states() PackedByteArray
    -_update_view()
    -_enemy_act(index)
  }
  class MapState {
    +last_known: Array~Vector2i~
    +seen: PackedByteArray
  }
  class WorldState {
    +visible: PackedByteArray
  }
  class VisionData {
    +player_range: int
    +enemy_range: int
  }
  Resource <|-- VisionData
  WorldState *-- MapState
  WorldEngine --> WorldState
  WorldEngine ..> LineOfSight : uses
  WorldParser ..> VisionData : validates
  MapView ..> WorldEngine : cell states via WorldDemo
```

### Data and saves

- World data: a vision section with the player's range and the enemies' default range; each enemy kind may override
  its range. Missing section: no field of view. Ranges outside 1..40: load error naming the value.
- State: per map, the set of seen cells and every enemy's last known cell (or none); the current visible set.
- Saves: none in this feature; seen cells and last known cells belong to the map-state layer when saves arrive.

## Impact on Existing Code

- `WorldEngine`: enemy turn logic splits into "sees" and "does not see" branches when vision is on; the crossing
  gains a sight check before pursuit; selection queries filter by visibility.
- `MapState`, `WorldState`: new aligned list and byte arrays; copy and compare updated.
- `WorldParser` / combat parsing: new range checks.
- `MapView`: draws three cell states; `WorldDemo` passes them.
- Existing scenes and input unchanged; existing tests unchanged (their worlds have no vision section).

## Test Plan

- GdUnit4 unit tests (`scripts/core/`): line-of-sight cases (walls, corner gaps, range edge), exhaustive symmetry on
  small maps and the demo maps, memory across crossings and restart, each enemy branch (sees, searches, forgets on
  arrival, forgets when blocked, goes home), departure sight check and pursuit eligibility, range validation, replay
  determinism, a timing test on a full-size map.
- Headless scene tests: fog states and hidden enemies in `MapView`, deselection after an enemy leaves the view,
  clicks on dark cells.
- Playtest (supplement only): passing an enemy behind cover; overall feel of the ranges.

## Open Items

- Ranges 8 (player) and 6 (enemies) were starting values; the playtest lowered the demo's enemy range to 4 (see
  Decision Log). Attack and sight ranges are tuned again with weapons and skills.
- Darkness, light sources and stealth are later specs.

## Decision Log

Where the implementation differs from this design, and why.

- 2026-12-15, tasks: T006 and T007 (the `MapState` and `WorldState` fields) were done before the Phase 2 tests that
  need them, so those tests could parse; the order in tasks.md is otherwise kept.
- 2026-12-15, owner playtest (T033, SC-002): with enemy range 6, a chasing enemy could hardly be shaken off on the
  24 x 14 demo maps (a radius of about 6.5 cells covers most of a room, enemies move as fast as the player and the
  short walls are rounded quickly). The demo's `enemy_sight_range` was lowered to 4 in `data/world/demo_world.tres`
  (data only, no rule change); the playtest then passed. The player range stays 8.
- Follow-up (owner decision): attack ranges and sight ranges are tuned again once weapons and skills exist.
