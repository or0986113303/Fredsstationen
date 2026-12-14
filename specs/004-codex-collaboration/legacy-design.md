# Codex and Claude Collaboration (legacy design format)

- Date: 2026-12-14
- Branch: `004-codex-collaboration`
- Status: Draft

> Required for every feature (Constitution "Dual Design Documents"). Written from the spec and the collaboration
> documents, not copied from `plan.md`. Spec Kit artifacts remain authoritative for implementation.

## Background and Goals

The owner added Codex next to Claude Code and chose, after two proposals and cross-reviews, one writer and one
independent reviewer per spec. The goal: both agents follow the same rules, the guards that keep quality work for both
(or their absence is known), review happens without the owner copying text, and a finished stage moves to the other
agent by itself, while every permission stays with the owner. No game pillar; this serves the quality principles.

## Requirements and Constraints

- One rule book for both agents; the same Spec Kit skills.
- Guards per event and agent with evidence; manual steps where a guard cannot work.
- Review in local files; the reviewer never changes the writer's work.
- Writer named in every commit; a check refuses a commit without it.
- Automatic handoff for local work; stops at design confirmation, permissions, unapproved reads or writes, and each of
  commit, push, pull request and merge.
- Constraints: Python standard library tools; nothing private published; no weaker check; Windows.

## Options

### Rule book

| Option | Approach | Pros | Cons |
| --- | --- | --- | --- |
| A | `AGENTS.md` holds the rules, `CLAUDE.md` includes it | one place; Codex reads it natively | depends on Claude's include; must be verified |
| B | a tool generates `AGENTS.md` from `CLAUDE.md` | no include needed | two files in the repository, generated text |
| C | two hand-kept files | nothing to build | already drifting |

**Choice**: A.

### Handing a finished stage to the other agent

| Option | Approach | Pros | Cons |
| --- | --- | --- | --- |
| A | the finishing agent's end-of-turn guard starts the other agent's command-line version in the background | no owner relay; local; the CLIs come with the installed extensions | uses plan quota; a background run cannot ask for permission, so it stops at a gate |
| B | write a "your turn" note; the owner starts the next agent | simple, no quota surprise | the owner still relays, the request is not met |
| C | the other agent runs in the cloud | no local process | forbidden: work must stay local |
| D | type into the open chat panel of the other agent | the owner sees it in the panel | no supported way for Codex; disturbs a conversation in use |

**Choice**: A, with B as the state when automatic handoff is off.

### Making sure permissions stay with the owner

| Option | Approach | Pros | Cons |
| --- | --- | --- | --- |
| A | instructions only ("do not commit") | nothing to build | an agent can ignore them |
| B | the background run gets no more permissions than the owner's own settings, git refuses commits and pushes during a run, and only the owner can release a gate from a terminal | enforced by the machine, not by trust | more tooling |

**Choice**: B.

## Design

### Component diagram

```mermaid
flowchart TB
  subgraph agents["Agents (owner's VS Code)"]
    CL["Claude Code"]
    CX["Codex"]
  end
  subgraph files["Repository"]
    AG["AGENTS.md (rule book)"]:::new
    CM["CLAUDE.md (includes AGENTS.md)"]:::changed
    HK["hook definitions (.claude, .codex)"]:::changed
  end
  subgraph tools["tools/"]
    EH["agent event entry point"]:::new
    HO["handoff (stages, gates, status)"]:::new
    GD["GDScript guard"]:::changed
    RL["reply language guard"]:::changed
    SE["session record"]:::changed
    CT["commit writer check"]:::new
    AS["agent setup check"]:::new
  end
  CL --> CM --> AG
  CX --> AG
  CL --> HK
  CX --> HK
  HK --> EH
  EH --> GD
  EH --> RL
  EH --> SE
  EH --> HO
  HO -- "starts in background" --> CL
  HO -- "starts in background" --> CX
  classDef new fill:#1b5e20,stroke:#66bb6a,color:#fff
  classDef changed fill:#0d47a1,stroke:#42a5f5,color:#fff
```

### Flow diagram

```mermaid
flowchart TD
  A["Agent ends its turn"] --> B{"Stage declared complete, artifact complete, reply language ok?"}
  B -- no --> Z["Nothing starts"]
  B -- yes --> C{"Automatic handoff on?"}
  C -- no --> W["Wait for the owner"]
  C -- yes --> D{"Next step is a gate? (design, permission, commit, push, PR, merge, 3 rounds)"}
  D -- yes --> G["Stop, tell the owner"]
  D -- no --> E{"Other agent idle, nothing running?"}
  E -- no --> P["Pending; retried when it becomes idle"]
  E -- yes --> F["Start the other agent in the background, tell the owner"]
  F --> H{"It acknowledges?"}
  H -- no --> X["Failed, tell the owner"]
  H -- yes --> A
```

### Class diagram (inheritance and dependencies)

```mermaid
classDiagram
  class AgentHooks {
    main(agent, event)
  }
  class Handoff {
    complete()
    gate()
    approve()
    dispatch()
    status()
  }
  class Transition {
    id
    state
    gate
  }
  AgentHooks ..> Handoff : calls
  AgentHooks ..> GdscriptGuard : calls
  AgentHooks ..> ReplyLanguage : calls
  AgentHooks ..> SessionRecord : calls
  Handoff *-- Transition
```

### Data and saves

No game data or saves. Local state only: handoff settings and records, review files, session records, heartbeats,
all under `.dev/` and never committed. Tracked: the rule book, hook definitions, skills, tools, an evidence document.

## Impact on Existing Code

No game code. `CLAUDE.md` shrinks to an include and Claude specifics; the Claude hooks gain an agent argument and the
handoff calls; the git hooks gain a commit-message check and refuse commits and pushes during a background run; one
new check item. Roadmap numbers move up by one from field of view.

## Test Plan

- Tool tests with fake events and fake agent programs for every guard, the handoff rules, the gates, the commit
  check and the setup check.
- Manual: trust and real events in Codex, fresh-session answers, one real handoff each way in the dry run.

## Open Items

- How Codex runs hook commands on Windows (which shell, quoting): settled by a probe before the guards are written.
- Owner confirmations: automatic starts with the owner's sign-ins and quota, the permissions of background runs, the
  owner's own commit trailer, the new required check, the shared working rules.

## Decision Log

Where the implementation differs from this design, and why.

- 2026-12-14 (analysis, before implementation): an automatically started review runs read-only (Claude in plan mode,
  Codex in the read-only sandbox); the handoff tool writes the review file from the run's last message and treats a
  review run that changed the writer's work as failed. Reason: the earlier design let the reviewer's background run
  write to the working tree, against "the reviewer never edits the writer's branch".
- 2026-12-14 (analysis): a writer stage's completion runs the full check itself and records the result with the
  snapshot; the check tool's own per-tree record is not used because it is written only for committed-like content.
- 2026-12-14 (analysis): the completeness check of the evidence file names this spec's file only; a later spec that
  keeps such a file extends it to every feature directory.
- 2026-12-14 (Codex design review, round 2): the handoff state moves out of the working copy into the owner's local
  application data, and changes to the handoff and hook files stop the chain until the owner approves them, because a
  writer working in the same copy could otherwise change its own gates. The owner chose defense in depth over a
  separate account and accepted that a deliberately malicious agent under the owner's account cannot be stopped
  completely on one machine.
- 2026-12-14 (round 2): automatic Claude runs use a narrow edit mode with an explicit command list instead of the
  owner's automatic approval mode (owner decision).
- 2026-12-14 (round 2): a review run does not declare its own completion; a small wrapper waits for the run to end,
  writes the review file and hands on, so completion cannot precede the review text. Completions are tied to the
  session and turn that made them, the design approval to a digest of the design documents, and a permission stop is
  released only by the owner continuing the stage in person.
- 2026-12-14 (round 2): the real two-way handoff is shown on the final review of this spec instead of the design
  review, which ran before the tool existed.
- 2026-12-14 (Codex design review, round 3): after three rounds the writer reported that automatic runs keep raising
  platform limits; the owner kept automatic handoff in both directions. The handoff logic runs from a copy the owner
  approved, kept outside the working copy, and only a separate control approval updates it; owner commands refuse
  whenever the caller cannot be shown to be the owner; each agent's permissions in background runs are generated per
  run and proven per version with harmless sentinels before any start; a completion counts only for the session that
  made it and only when that turn ended without a question; the owner approves only content a review round actually
  covered; background runs live in a Windows job so a crash cannot leave a stray agent behind.
- 2026-12-14 (round 3): the temporary Codex probe stays as a diagnostic instead of being removed, so no test is
  deleted; everything tracked is finished before the automatic final review, which therefore covers the merge
  candidate.
- 2026-12-14 (Codex design review, round 4): the owner kept hardening. Background agents now run at a lower Windows
  integrity level, so they cannot change the handoff records, the owner's settings or credentials even if a host
  setting were wrong; they also run without the owner's GitHub sign-in, so they cannot publish. The checks of their
  work run at the same lower level. The final review now always gets a written answer, and the automatic chain is
  started by the owner with a design confirmation round on the finished documents.
- 2026-12-14 (Codex design review, round 5): Git history, check records and the tools stay at the normal level inside
  the project folder, so background agents cannot change them; the owner's GitHub sign-in files become unreadable for
  them; whether a background agent finished is read from the agent program's own output stream, not from files the
  agent could write; only exactly the reviewed set of files can be committed. The owner's commands go through the
  pinned copy once it exists, and the label change can be undone.
- 2026-12-14 (Codex design review, round 6): the hardening did not converge (critical findings rose from 7 to 10),
  so the writer stopped and reported, and the owner narrowed the automation. Only reviews start on their own, and
  they can only read: they cannot change files, run commands or publish. When a review is done the owner is told,
  and the writer's next step waits until the owner opens the writer's session and asks it to continue. The low-level
  Windows protections, the pinned copy of the tools and the special commit check of the earlier rounds are no longer
  needed and were removed from the design.
- 2026-12-14 (Codex design review, round 7): the narrowed design converged (open findings 29 to 25, critical 10 to
  5). A prepared step now counts as started only when the owner writes to that agent; the step must name which part
  of the work it finished; when a review ends, a changed file is judged first, then a refusal, then a missing start,
  then the result. A finding that comes back a third time is handed to the owner at once. The owner can pause a step
  for a question or a playtest. Before turning automation on, the owner is told plainly what the guards cannot stop.
- 2026-12-14 (Codex design review, round 8): the findings no longer fell (25 open, critical 5 to 6), and the writer
  stopped and reported again. The owner accepted the remaining risk: a few cases the tools cannot see on this machine
  are written down as limits, and the rest become tests during the implementation. No further design review round.
- 2026-12-14 (owner decision after round 8): the background handoff is dropped. The writer asks the reviewer for a
  read-only review with one command in its own session and reads the findings right there; nothing runs on its own.
