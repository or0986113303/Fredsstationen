# Inventory and equipment (legacy design format)

- Date: 2026-12-31
- Branch: `008-inventory-equipment`
- Status: Draft

## Background and Goals

Scavenging connects survival to turn-based combat. A player at capacity should
be able to swap gear, see what changes and know when enemies will move.
This independent design follows [Spec 008](spec.md) and [C11](compatibility.md).

## Requirements and Constraints

Keep all decisions in the deterministic core. The localized screen previews
a proposed loadout without consuming a turn or drawing random numbers.
Only catalog worlds provide inventory. Preserve the existing combat and
movement paths for inline worlds and the single-map demo.

## Options

| Option | Approach | Benefit | Cost |
| --- | --- | --- | --- |
| A | Propose changes on copies of the affected stacks and gear | Rejection discards the proposal | Copies touched containers |
| B | Mutate the live pack and reverse each step on failure | Less allocation | Rollback must restore order, gear and skill sources exactly |

Choose A. A failed tenth skill or a full pack must leave all observable state
unchanged. Copying the entire world or scanning other maps is unnecessary.

## Design

### Component diagram

```mermaid
flowchart TB
  subgraph nodes["Scene layer"]
    UI["Inventory panel"]:::new
    Demo["World demo"]:::changed
  end
  subgraph core["Deterministic core"]
    Engine["WorldEngine"]:::changed
    Rules["Inventory rules"]:::new
    State["WorldState"]:::changed
    Skills["SkillTurn"]:::changed
  end
  UI --> Demo --> Engine
  Engine --> Rules
  Rules -->|proposal| Engine
  Engine -->|commit once| State
  Engine --> Skills
  classDef new fill:#1b5e20,stroke:#66bb6a,color:#fff
  classDef changed fill:#0d47a1,stroke:#42a5f5,color:#fff
```

### Flow diagram

```mermaid
flowchart TD
  A[Inventory input] --> B{Catalog and active player?}
  B -->|No| C[Ignore without advancing time]
  B -->|Yes| D{Confirmed action?}
  D -->|No| E[Browse or preview]
  D -->|Yes| F[Build proposed containers and effective stats]
  F --> G{Valid stock, load, slots and skill count?}
  G -->|No| H[Show reason and discard proposal]
  G -->|Yes| I[Commit gear and contents together]
  I --> J[Resolve one normal turn with new defenses]
```

### Class diagram

```mermaid
classDiagram
  WorldEngine --> WorldState
  WorldEngine ..> InventoryRules
  InventoryRules ..> Catalog
  WorldState *-- InventoryState
  InventoryState *-- Stack
  InventoryRules ..> InventoryState
  WorldEngine ..> SkillTurn
```

### Data and saves

Catalog definitions supply unit weights, stack limits, slot eligibility,
bonuses and skill IDs. Validate a positive carry limit, affordable weapon
skills and walkable pickup cells at load. Split positive integral starting
counts at the stack maximum. Reject unknown items and malformed counts.
An invalid catalog must never trigger the legacy path.

Keep ordered stacks per map and cell. The player's pack, weapon, armor and
cooldowns travel together. Start with empty gear and pack. Restore starting
state on restart. Disk persistence is outside this feature.

## Impact on Existing Code

Extend `catalog_fields.gd`, `catalog_rules.gd` and `world_parser.gd` for
validation. Add inventory state to `world_state.gd` and route transactions
through `world_engine.gd`. Derive armor from base values on every change.
Keep cooldowns keyed by skill ID in the turn path even when no source remains.
In `world_demo.tscn`, block world input during inspection and display translated
rejection reasons. Keep attacks beyond reach on the existing spent-turn path.

## Test Plan

- GdUnit4 first. Drop 55 from [50, 10] onto [48] with maximum 50. Expect
  [5] and [50, 50, 3]. Pick up 46 and expect [50, 1] and [4, 50, 3].
  Verify weight equality, one unit over, permanent items and insufficient stock.
- Check identical swaps, immediate armor, source deduplication, nine versus ten
  distinct nonbasic skills and four cooldown ticks across removal, two waits
  and re-equipping. Repeat ten swaps and two round trips, then defeat and restart.
- Headless scenes. Verify modal input, inspection, localized errors, unchanged
  legacy controls and no turn on refusal. Test visibility, cover, maximum reach
  and one cell beyond it with stamina and cooldown assertions.
- Record every demo attack and sight range before and after owner playtesting
  with a reason for each change or retained value.

## Open Items

Final range values depend on playtesting.

## Decision Log

C11 limits inventory to catalog worlds. Record deviations here after implementation.
