# Tooling limits

## Background and Goals

Keep optional tool work from displacing game development across both clients.

## Requirements and Constraints

Keep existing gates. Limit optional setup to three minutes, each incident to five including preparation, and combined daily overhead to fifteen. Stop at three queries or one failed corrected retry. Never replay uncertain actions.

## Options

1. Use a shared instruction with chat summaries. Both clients already load it. Cross-session accounting is approximate.
2. Add a persistent timer and command interceptor. This could enforce deadlines but requires new tools, shared storage and permission changes outside scope.

## Design

### Component diagram

```mermaid
flowchart LR
    Codex --> Guide[AGENTS.md]
    Claude --> Include[CLAUDE.md] --> Guide
```

### Flow diagram

```mermaid
flowchart TD
    A{Required step?} -->|Yes| B[Follow existing gate and failure rules]
    A -->|No| C{Safe and within all limits?}
    C -->|Yes| D[Perform bounded action and reassess]
    C -->|No| E[Report and preserve the blocker]
```

### Class diagram

Conceptual relationships only.

```mermaid
classDiagram
    DayBudget --> Task
    Task --> Incident
    Incident --> Query
```

### Data and saves

Use visible conversation history. Store no runtime data.

## Impact on Existing Code

Only AGENTS.md changes outside workflow documents.

## Test Plan

Walk through the three deadlines, third query, uncertain dispatch and required log read at exhaustion.

## Open Items

Owner confirmation before adoption.

## Decision Log

Choose option 1 to avoid additional tooling.
