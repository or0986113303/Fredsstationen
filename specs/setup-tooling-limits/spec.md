# Feature Specification: Limit time spent on external tools

**Feature Branch**: `setup-tooling-limits`
**Created**: 2026-12-31
**Status**: Draft
**Input**: Keep work focused on Fredsstationen. Limit tool troubleshooting in the shared agent guide. Leave Spec 009 paused.

## User Scenarios & Testing

### User Story 1 - Return to game work (P1)

As the owner, I want a stalled tool to stop consuming development time.
Independent check: A failed tool blocks one task while an unrelated design question remains answerable.

1. At three minutes stop optional tool setup. A required first Godot import may run for four minutes.
2. Given two diagnostic queries, when the third completes, stop troubleshooting that incident. Continue only independent authorized work.
3. Given fourteen minutes of tool overhead today, when another minute elapses, stop even if the incident is new.
4. Two minutes of related preparation plus three minutes of diagnosis exhaust the incident budget.
5. A safe correction identified by query three cannot be retried. The first limit reached ends the attempt.

### User Story 2 - Avoid duplicate actions (P1)

As the owner, I want agents to consult the operating procedure and preserve uncertain results.
Independent check: Compare a corrected read-only invocation with a dispatch that timed out.

1. A known, safe failure allows one corrected retry within budget if existing rules allow it. A second failure ends that path.
2. An uncertain dispatch, charge or state change gets no retry. A failed required gate stays blocked.

### User Story 3 - Avoid redundant validation (P2)

As the owner, I want both clients to use existing evidence and honor required checks.
Independent check: An unchanged setup with valid evidence needs no optional repeat. A mandatory phase check still applies.

1. After a tool version or relevant input changes, reject stale evidence and follow the applicable check rules.
2. At fifteen minutes a required check still starts. Its runtime and game defect work are outside the budget. If tooling fails, stop incidental troubleshooting immediately.

### Edge Cases

Changing clients, restarting a session or renaming an incident must not reset known usage. A long mandatory check may finish. Its failure does not grant unlimited diagnosis. A held product spec stays paused.

## Requirements

### Functional Requirements

Preparation here means incidental setup only. Explicitly required prerequisites, checks, reviews and one required failure-log read and cause report are outside both time and query limits. At exhaustion read the mandatory log once, report the known cause or uncertainty, keep the gate blocked and do no extra diagnosis.

- FR-001 Both clients must read the same rules. Read the relevant project procedure before operating a tool. Keep external debugging, maintenance, exploratory testing and additional reports out of scope unless requested.
- FR-002 Limit preparation to 3 minutes per task, troubleshooting to 5 minutes per incident including related preparation, and combined overhead to 15 minutes per local calendar day. Count overlapping time once. Stop at the earliest limit. Include waiting on optional operations. Bound optional calls by remaining time.
- FR-003 Allow at most three diagnostic queries per incident and one safe corrected retry. A batch counts each independent query. Existing stricter rules prevail. Never replay an uncertain action.
- FR-004 On stop, summarize the blocker, time used and next decision in chat. Preserve evidence, request explicit authorization for extra work and continue independent work only. Use available conversation history across sessions and disclose gaps. Do not claim a machine-enforced or complete daily total.
- FR-005 Reuse applicable evidence only for unchanged inputs and environment where existing rules permit. Retain mandatory checks, review, approvals and failure handling. Do not start optional suites by default.

### Key Entities

A task is one owner-requested outcome, including its subtasks. An incident groups attempts to resolve one blocker, including changed errors after a correction or a shared cause across tasks. A new error alone does not reset limits. Distinct unrelated blockers share the daily total. No stored records are introduced.

## Success Criteria

### Measurable Outcomes

- SC-001 Both clients resolve one shared policy. The three time boundaries and third-query example all produce a stop.
- SC-002 A safe correction has at most one retry. Uncertain operations and prohibited retries have zero.
- SC-003 One blocked example leaves the dependent step paused and permits unrelated work. Mandatory checks remain required in every example.
- SC-004 No new automation, permanent usage log, cross-project change or game behavior is introduced.

## Assumptions

The owner approved a local setup branch and read-only reviews. This is a behavioral policy with best-effort time accounting. Mandatory game checks and requested deliverables are distinct from incidental tool maintenance. The 95 percent game-work target is aspirational. No change to product numbering, Hub state or Spec 009.
