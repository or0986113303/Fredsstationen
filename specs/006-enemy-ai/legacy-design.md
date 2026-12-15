# Enemy AI (legacy design format)

- Date: 2026-12-15
- Branch: `006-enemy-ai`
- Status: Draft

> Required for every feature (Constitution "Dual Design Documents"). Written from the spec on its own, without
> copying from `plan.md`, so `format-comparison.md` can compare the two. Spec Kit artifacts remain authoritative for
> implementation.

## Background and Goals

Since Spec 001 every enemy moves with a greedy rule: one step along the larger axis toward its target, the other
axis as a fallback, otherwise it stays. The Spec 001 playtest showed enemies pressing against walls; Spec 005 added
sight and memory, which makes walls matter even more, but a lost enemy still gets stuck at the first wall and then
forgets the player. Every enemy is also equally aggressive: it chases whatever it sees.

This feature gives enemies a way around walls and a character:
- they reach a goal by walking around walls;
- when idle they wander near home instead of standing still;
- an **initiative** (high, medium, low) decides whether they wander and whether they attack on their own;
- a **personality** (never flees, flees when wounded, flees on sight) decides what a hostile enemy does when it sees
  the player.

Pillars: 1 (every step is a decision: attacking a peaceful creature or chasing a wounded one is a choice) and 2 (each
small map's layout shapes how its enemies move). References: the "Dijkstra map" technique of roguelike AI for both
approaching and fleeing; neutral creatures that turn hostile when attacked are common in survival games.

## Requirements and Constraints

- Functional (what the player experiences):
  - an enemy that lost sight of the player behind a wall walks around it to the last place it saw the player;
  - idle enemies move around their home and pause;
  - neutral enemies ignore the player until the player attacks them; low initiative ones stay home;
  - timid enemies, and wounded enemies of a cautious kind, run away when they see the player and fight back only when
    cornered next to the player; they never follow the player to another map;
  - all values come from data files; invalid data shows the data error.
- Non-functional: a turn with 12 enemies on the largest map (40 x 22) stays under 5 ms of rule time; replays are
  identical; the Spec 001 demo is untouched.
- Constraints: rules in `scripts/core/` (pure, headless tests first); data in `data/`; randomness from a seeded
  generator kept in the world state, separate from combat rolls; no saves yet; existing tests change only with the
  owner's approval.

## Options

| Option | Approach | Pros | Cons |
| --- | --- | --- | --- |
| A | LimboAI behavior trees: one tree per personality, a blackboard per enemy, ticked by the turn engine | Visual editor, a standard tool for growing AI; named in the roadmap | Native extension binaries in a public repository; per-frame node-based design does not match enemies stored as array indices; the tests need the extension loaded; heavy for four behaviors |
| B | Own decision function per enemy action, with a pathfinding helper and parsed behavior data | Pure, headless-testable, deterministic, fits the existing `WorldEngine` structure; small | Grows into a long `if` chain if behaviors multiply; no visual editor |
| C | Dijkstra maps for everything (one "approach" map and one "flee" map per turn, combined per enemy by weights) | Elegant, flexible fleeing, one technique for all goals | Many maps per turn (every last known cell and wander goal is its own goal), weights are hard to explain in a spec and to test exactly |

**Choice**: Option B, because the decisions are few, must be exactly testable and replayable, and the enemies are
data, not nodes. From Option C it borrows the single distance map from the player per turn for chasing and fleeing.
Option A stays the candidate for later, larger AI (bosses, skill choice).

## Design

### Component diagram

```mermaid
flowchart TB
  subgraph data["data/"]
    WD["world/demo_world.tres"]:::changed
    BR["behavior (BehaviorResource + PersonalityResource)"]:::new
    CD["combat/demo_combat.tres (+ initiative, personality, scavenger)"]:::changed
    MP["maps/world/woods, marsh (+ S)"]:::changed
    WD --> BR
    WD --> CD
  end
  subgraph core["scripts/core"]
    WP["WorldParser"]:::changed --> BP["BehaviorParser"]:::new
    BP --> EB["EnemyBehavior"]:::new
    WE["WorldEngine"]:::changed --> ET["EnemyTurn"]:::new
    ET --> PS["PathStep (BFS)"]:::new
    ET --> EB
    ET --> VS["Vision"]
    WE --> WS["WorldState / MapState / Pursuer"]:::changed
    TE["TurnEngine (Spec 001)"] --> ES["EnemyStep (greedy)"]
  end
  subgraph nodes["scenes/demo + scripts/nodes"]
    WDN["WorldDemo"]:::changed --> MV["MapView (peaceful = smaller)"]:::changed
  end
  BR --> WP
  WE -- "signal state_changed" --> WDN
  classDef new fill:#1b5e20,stroke:#66bb6a,color:#fff
  classDef changed fill:#0d47a1,stroke:#42a5f5,color:#fff
```

### Flow diagram

One enemy's action in a world with vision:

```mermaid
flowchart TD
  A["Enemy acts"] --> H{"Hostile?"}
  H -- no --> W["Wander or go home (by initiative)"]
  H -- yes --> F{"Flee-minded? (personality, health)"}
  F -- yes --> FC["Forget last known cell"]
  F -- no --> S
  FC --> S{"Sees the player?"}
  S -- "yes, flee-minded" --> FL{"A cell farther away?"}
  FL -- yes --> FS["Step away"]
  FL -- no --> CA{"Player adjacent and combat?"}
  CA -- yes --> AT["Attack"]
  CA -- no --> ST["Stay"]
  S -- "yes, not flee-minded" --> CH{"Adjacent and combat?"}
  CH -- yes --> AT
  CH -- no --> CS["Record the player's cell; shortest step toward the player"]
  S -- no --> LK{"Last known cell?"}
  LK -- yes --> SK["Shortest step toward it; forget on landing or when stuck"]
  LK -- no --> W
```

The player's attack: a rolled attack (hit or miss) on a surviving enemy makes it hostile; if it is not flee-minded it
also remembers where the player stood.

### Class diagram (inheritance and dependencies)

```mermaid
classDiagram
  class Resource
  class RefCounted
  Resource <|-- BehaviorResource
  Resource <|-- PersonalityResource
  Resource <|-- CombatantResource
  RefCounted <|-- EnemyBehavior
  RefCounted <|-- EnemyTurn
  RefCounted <|-- PathStep
  RefCounted <|-- WorldEngine
  BehaviorResource *-- PersonalityResource : personalities
  WorldResource --> BehaviorResource : behavior
  World --> EnemyBehavior : behavior
  WorldEngine --> EnemyTurn : enemy actions
  EnemyTurn ..> PathStep : steps
  EnemyTurn ..> EnemyBehavior : initiative, flee
  EnemyTurn ..> Vision : sight
  EnemyTurn --> WorldState : changes
  WorldState *-- MapState
  WorldState *-- Pursuer
  BehaviorParser ..> EnemyBehavior : creates
```

### Data and saves

- New world data: wander radius, pause bounds, a seed, named personalities (flee rule and wounded threshold), the
  default personality and initiative. Enemy kinds name their personality and initiative (empty = default).
- Without behavior data: everyone is high initiative, never flees, does not wander (the Spec 005 game with
  pathfinding).
- Runtime state per enemy: hostile or not, last mode, wander cell, pause count; one more generator state. All of it
  is map state (except the generator: runtime) for the save spec (Spec 014).
- Missing or wrong values: English messages per value, the demo shows the data error.

## Impact on Existing Code

- `WorldEngine`: its enemy movement functions move into a new enemy-action class; the player's attack gains the
  provocation; a second generator is loaded and stored with the first.
- `MapState`, `Pursuer`, `WorldState`: new per-enemy lists and fields (copy and compare included).
- `WorldParser`, `World`, `WorldResource`, `CombatantResource`: the new data.
- `MapView`, `WorldDemo`: peaceful enemies drawn smaller.
- Existing tests that assert "an enemy stops at a wall" change, with the owner's approval; the Spec 001 tests do not.
- No saves exist, so no compatibility issue.

## Test Plan

- GdUnit4 unit tests (`scripts/core/`): shortest steps on small maps (U walls, dead ends, unreachable goals, ties,
  occupied first steps); exhaustive shortest-distance check on the shipped maps; data validation per message;
  wandering with fixed seeds; initiative and provocation (hit, miss, out of reach); fleeing and cornered attack;
  pursuit eligibility; mode reporting; a 200-action replay with every behavior asserted; timing on a 40 x 22 map.
- Headless scene tests: peaceful enemies drawn smaller and full size after provocation.
- Playtest (supplement only): the owner sees each behavior on the demo maps.

## Open Items

- Whether fleeing along one-step farther cells looks good enough, or needs a longer-range escape later.

## Decision Log

- 2026-12-15: The owner confirmed the scavenger name and chose to replace the marsh raider at (10, 3)
  to keep the three-start limit. Woods gained a scavenger at (8, 7).
- 2026-12-15: Use the shortest step even without behavior data. R13 lists the approved test adaptations.
  An attack that rolls provokes on a miss too. Flee-minded enemies never store the player's cell.
- 2026-12-15: The initial median wait was 5.68 ms. Stop the wander search at the requested radius and
  skip visited cells before querying floor status. The median fell to 1.745 ms with the same 5 ms limit.
  The search still emits candidates in row-major order so the seeded picks are unchanged.
- 2026-12-15: Owner passed all seven SC-005 scenarios in quickstart.md: wall detour, wandering,
  scavenger provocation and flight, cornered attack, brute initiative, wounded flight and restart.
  No data tuning requested.
- 2026-12-15: Owner approved adding the TurnEngine test cleanup here. Explicit disconnection after
  the move breaks the reference cycle. A one-shot connection would hide duplicate signals.
