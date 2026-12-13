# [Topic] (legacy design format)

- Date: YYYY-MM-DD
- Branch: `NNN-slug`
- Status: Draft / Confirmed / Implemented

> Required for every feature (Constitution "Dual Design Documents"). Write this document from the spec
> on your own, without copying from `plan.md`, so `format-comparison.md` can compare the two.
> Spec Kit artifacts remain authoritative for implementation.

## Background and Goals

Why the change is made, which Game Design Pillar(s) it serves and what the player will see. Referenced games or
documents.

## Requirements and Constraints

- Functional requirements (what the player can do)
- Non-functional requirements (turn resolution time, number of actors, platforms)
- Constraints (existing architecture principles such as rules living in `scripts/core/`, data in `data/`,
  seeded randomness, layered saves)

## Options

| Option | Approach | Pros | Cons |
| --- | --- | --- | --- |
| A | | | |
| B | | | |

**Choice**: Option ?, because ...

## Design

### Component diagram

Mark new components with `:::new` and changed ones with `:::changed`.

```mermaid
flowchart TB
  subgraph core["scripts/core"]
    R["TurnRules"]:::changed
  end
  subgraph nodes["scenes / scripts/nodes"]
    N["MapView"]:::new
  end
  R -- "signal turn_ended" --> N
  classDef new fill:#1b5e20,stroke:#66bb6a,color:#fff
  classDef changed fill:#0d47a1,stroke:#42a5f5,color:#fff
```

### Flow diagram

```mermaid
flowchart TD
  A["Player action"] --> B{"Valid?"}
  B -- yes --> C["Resolve turn"]
  B -- no --> D["Reject, world does not advance"]
```

### Class diagram (inheritance and dependencies)

`<|--` inheritance / implementation, `*--` composition, `-->` association (field),
`..>` dependency (parameter, call, creation).

```mermaid
classDiagram
  class Base {
    <<abstract>>
  }
  Base <|-- Impl
  Impl ..> Helper : uses
```

### Data and saves

New data resources in `data/`, save fields and their layer (permanent / map state / runtime), defaults, and
handling of missing or corrupt data.

## Impact on Existing Code

Files and scenes to change and why; compatibility with existing saves.

## Test Plan

- GdUnit4 unit tests (`scripts/core/`):
- Headless scene tests:
- Playtest (supplement only):

## Open Items

## Decision Log

Where the implementation differs from this design, and why.
