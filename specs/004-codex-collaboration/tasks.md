---

description: "Task list for Spec 004: Codex and Claude collaboration (review call, research.md R86)"
---

# Tasks: Codex and Claude Collaboration

**Input**: Design documents from `/specs/004-codex-collaboration/`

**Prerequisites**: plan.md, spec.md, research.md (R86 wins over earlier sections), data-model.md, contracts/,
quickstart.md

**Tests**: REQUIRED (Constitution II). Every tool change in `tools/` has `unittest` tests with fakes (fake payloads,
fake CLIs, throwaway repositories) written first. What only the real hosts show is verified by the owner and recorded
as verdicts in `evidence.md`.

**Writer and reviewer**: Claude writes, Codex reviews (FR-019). Earlier rounds were manual; the final review uses the
review call (research.md R86).

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (US1, US2, US3, US4)

## Phase Rules (apply to every phase)

- Test tasks come before the implementation tasks they cover; run them and confirm they fail first.
- The last task of every phase is: "Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root
  cause and fix until every check passes."
- Three failed rounds on the same problem: stop and report to the owner.
- Steps marked **Owner** are never done by an agent: the agent stops and asks; it checks them off when the owner
  reports them done.

---

## Phase 1: Setup (Shared Infrastructure)

**Requirements**: FR-004, FR-006, FR-012 (preparation)

**Purpose**: Codex's trailer address accepted by the publish audit (R30); the probe that settles the Codex hook facts
(R3, R31, R43); the evidence file

- [X] T001 [P] Tests in `tools/tests/test_publish_audit.py` (extended): `noreply@openai.com` in file contents passes
  the audit; as an author or committer address it is still refused (research.md R30)
- [X] T002 Add `noreply@openai.com` to `ALLOWED_EMAILS` in `tools/publish_audit.py` with a comment (Codex's
  Co-Authored-By trailer address, owner decision 2026-12-14)
- [X] T003 [P] Tests in `tools/tests/test_codex_probe.py`: the probe records event name, the `--variant` argument,
  shell hints, field names and types, sanitized patch headers, never field values or conversation text, writes only
  under `.dev/hooks/codex/`, exposes `main(argv)`, and returns the full UserPromptSubmit envelope with a harmless
  context marker (research.md R43, R69)
- [X] T004 Create `tools/codex_probe.py` (standard library, no network)
- [X] T005 Replace the imported `.codex/hooks.json` with the probe only: every event of research.md R4 through the
  bootstrap template of contracts/agent-hooks.md with the module `codex_probe`, `command` with `--variant posix` and
  `commandWindows` with `--variant windows`, `SessionEnd` timeout 3 s
- [X] T006 **Owner**: in Codex, check whether `/hooks` exists and trust the probe hooks; start a session from the
  repository root and one from `.dev/probe-nested/<folder with spaces and non-ASCII letters>/`; ask Codex whether it
  sees the context marker `fredsstationen-probe-marker-7f3a`; ask for one patch there that adds a file, updates and
  moves `old.txt` and deletes `gone.txt`; end the sessions
- [X] T007 Create `specs/004-codex-collaboration/evidence.md` with `Status: in progress` (data-model.md
  `GuardState.capability`, `GuardState.trusted`, `GuardState.evidence`, `GuardState.fallback`): the sanitized facts of
  `.dev/hooks/codex/probe.jsonl` (variant that ran, shell, fields and types per event, the marker seen or not, patch
  header grammar and path base, `/hooks` availability), one guard row per event, agent and function (`unverified`,
  evidence `pending`), and the SC-001 answer key (reply language, file language, branch rule, check command, when to
  commit)
- [X] T008 Update the bootstrap text in `specs/004-codex-collaboration/contracts/agent-hooks.md` to the quoting the
  probe settled (or note "unchanged")
- [X] T009 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

---

## Phase 2: Foundational (Blocking Prerequisites)

**Requirements**: FR-006

**Purpose**: the Codex hook entry point (R3, R31, R43)

- [X] T010 [P] **Withdrawn (research.md R87)**: Tests in `tools/tests/test_agent_hooks.py`: the template `BOOTSTRAP`, rendered for the current file set
  (the probe with its variant arguments, later the handlers), equals every entry of `.codex/hooks.json`, and `main`
  receives the extra `--variant` arguments; the literal string run with a fixture handler returning 0 and one
  returning 1 (the exit code follows), in a folder outside git (reason on stderr, exit 0, nothing written), in a nested
  folder with spaces and non-ASCII letters; data-model.md `Heartbeat` written with start, finish and result; under
  `FRED_HANDOFF` the bootstrap exits 0 before running git or importing a project module; unknown event and malformed
  stdin pass without effect; no conversation text in any log
- [X] T011 **Withdrawn (research.md R87)**: Create `tools/agent_hooks.py`: the `BOOTSTRAP` constant, `main(argv)` returning an exit code,
  `--agent`, `--event`, the heartbeat of data-model.md `Heartbeat`, and an empty handler per event of
  contracts/agent-hooks.md
- [X] T012 **Withdrawn (research.md R87)**: Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

---

## Phase 3: User Story 1 - Both agents work under one set of rules (Priority: P1) 🎯 MVP

**Requirements**: FR-001, FR-002, FR-003, FR-014, FR-015, FR-016, SC-001

**Goal**: one shared rule book `AGENTS.md`, included by `CLAUDE.md`; identical skills; the `agent-setup` check item;
the roadmap renumbered

**Independent Test**: the full check passes and fails on each broken case of `tools/tests/test_agent_setup_check.py`

### Tests for User Story 1

- [X] T013 [P] [US1] Tests in `tools/tests/test_agent_setup_check.py` (research.md R2, R44): `CLAUDE.md` include
  present, missing, only inside a code block; a `CLAUDE.md` heading outside the allowed list (Claude Code hooks,
  Output style, Godot MCP server); relative links in `AGENTS.md` valid, broken, broken with an anchor (external links
  and example paths ignored); `AGENTS.md` at 32,768 bytes and one byte above with multibyte content; a required
  section missing (Agent specifics, Collaboration, Commits, Shared working rules); skill removed from both folders,
  renamed in one, one byte changed in one; `.codex/hooks.json` invalid or naming a missing module; `evidence.md`
  guard table: a missing or duplicate row, an unknown capability, blank evidence, a Codex row without trust, a manual
  row without fallback, `unverified` passing with `Status: in progress` and failing with `Status: final`
- [X] T014 [P] [US1] Tests in `tools/tests/test_check.py` (extended): `agent-setup` is in `ITEMS` with where `both`,
  required, changes `both`, so a document-only change runs it
- [X] T015 [P] [US1] Tests in `tools/tests/test_roadmap_numbers.py` (FR-015, research.md R18, R44): the renumbered
  topics with aliases plus the roadmap table of `TODO.md`; a topic missing, a topic with another number, an old number
  with its topic, one number for two topics all fail; history files excluded by name

### Implementation for User Story 1

- [X] T016 [US1] Create `tools/agent_setup_check.py` with the rules of T013 (data-model.md `GuardState.capability`,
  `GuardState.trusted`, `GuardState.evidence`, `GuardState.fallback`); exit 1 naming each problem
- [X] T017 [US1] Add the `agent-setup` item to `tools/check_items.py`; confirm `tools/tests/test_ci.py` and
  `tools/ci_setup.py` need no tool install for it
- [X] T018 [US1] Write `AGENTS.md` as the shared rule book: today's rules from `CLAUDE.md` written for "the agent";
  "Agent specifics" (Claude Code part; Codex part with the manual fallbacks of research.md R4); "Collaboration"
  (roles, review points, the reviewer never edits the writer's branch, review files, the review call of
  contracts/review-call.md, third-round escalation, public reasons of research.md R42); "Commits" (the three
  trailers, `Writer: owner`); "Shared working rules" (the six approved wordings of research.md R19)
- [X] T019 [US1] Reduce `CLAUDE.md` to the `@AGENTS.md` line plus only the allowed headings (research.md R1)
- [X] T020 [US1] Copy `.claude/skills/` to `.agents/skills/` byte-identical and tracked
- [X] T021 [US1] Renumber the roadmap by topic per research.md R18 in `TODO.md`, `AGENTS.md`, `docs/ENV-CHECK.md`,
  `docs/TOOLS.md` and `specs/architecture.md`; keep dated history; add the note on the old "Spec 004" to
  `docs/collaboration/README.md`
- [X] T022 [US1] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes

**Checkpoint**: one rule book for both agents, enforced by `agent-setup`

---

## Phase 4: User Story 2 - The automatic guards work, or their absence is known (Priority: P2)

**Requirements**: FR-004, FR-005, FR-006, FR-007, FR-008, FR-009, FR-018, SC-002, SC-003

**Goal**: the Codex guards of contracts/agent-hooks.md run through `tools/agent_hooks.py`; every guard row has a
recorded state and evidence; Claude's guards unchanged

**Independent Test**: the suites below pass with the payload shapes the probe recorded; `evidence.md` has a state,
trust and evidence for every guard row (SC-002)

### Tests for User Story 2

- [X] T023 [P] **Withdrawn (research.md R87)**: [US2] Tests in `tools/tests/test_gdscript.py` (extended): a Codex patch with add, update, update with
  move, move followed by delete, relative paths, spaces, an `addons/` script and a path outside the repository: every
  surviving project script checked once at its final path, the others untouched, the first failure lets the others
  run (SC-003); Claude `Write` / `Edit` / `MultiEdit` payloads unchanged
- [X] T024 [P] **Withdrawn (research.md R87)**: [US2] Tests in `tools/tests/test_reply_language.py` (extended): Codex Stop with `last_assistant_message`
  in English (sent back), `stop_hook_active` true (passes), Chinese, kana, a status line plus fenced English table
  (passes), null text (passes)
- [X] T025 [P] **Withdrawn (research.md R87)**: [US2] Tests in `tools/tests/test_session_hooks.py` (extended): the Codex record under
  `.dev/session/codex/last.md` (git status and time only) within 3 s with a slow git faked; Claude's
  `.dev/session/last_session.md` unchanged
- [X] T026 [P] **Withdrawn (research.md R87)**: [US2] Tests in `tools/tests/test_agent_hooks.py` (extended): Codex SessionStart, UserPromptSubmit,
  PostToolUse and Stop outputs match the envelopes of contracts/agent-hooks.md; SessionEnd writes the record; no field
  values or conversation text in heartbeats or logs

### Implementation for User Story 2

- [X] T027 **Withdrawn (research.md R87)**: [US2] Payload reader in `tools/gdscript_hook.py` (research.md R5)
- [X] T028 **Withdrawn (research.md R87)**: [US2] Codex Stop reader in `tools/reply_language.py` with `stop_hook_active` (research.md R6)
- [X] T029 **Withdrawn (research.md R87)**: [US2] The Codex session record in `tools/session_hooks.py` (research.md R7)
- [X] T030 **Withdrawn (research.md R87)**: [US2] Fill the Codex event handlers of `tools/agent_hooks.py` as listed in contracts/agent-hooks.md
- [X] T031 **Withdrawn (research.md R87)**: [US2] Replace the probe in `.codex/hooks.json` with the handlers through `BOOTSTRAP` (one text for `command`
  and `commandWindows`; `SessionEnd` timeout 3 s); keep `tools/codex_probe.py` and its test as a diagnostic
- [X] T032 [US2] Refine the Codex fallbacks in `AGENTS.md` from the probe results
- [X] T033 **Withdrawn (research.md R87)**: [US2] **Owner**: trust the changed hooks in Codex with `/hooks`, then run quickstart.md "Codex guards" steps
  2-4
- [X] T034 [US2] Record every guard row in `specs/004-codex-collaboration/evidence.md` from the observed results
  (data-model.md `GuardState.capability`, `GuardState.trusted`, `GuardState.evidence`, `GuardState.fallback`; no
  `unverified` guard row left; SC-002)
- [X] T035 [US2] Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until
  every check passes

**Checkpoint**: Codex guards active where they work; every other guard row has a written fallback

---

## Phase 5: User Stories 3 and 4 - Review workflow and the review call (Priority: P3, P4)

**Requirements**: FR-010, FR-011, FR-012, FR-013, FR-020 to FR-026, SC-007 (tests), SC-008, SC-009

**Goal**: commits name their writer; the handoff note has its fields; the writer gets a read-only review with one
command

**Independent Test**: `tools/tests/test_commit_trailer.py`, `test_check_scripts.py` and `test_review_call.py` pass

### Tests

- [X] T036 [P] [US3] Tests in `tools/tests/test_commit_trailer.py` (SC-009, research.md R9, R30): data-model.md
  `WriterTrailer`: missing, malformed (wrong address, missing model name), two writers, a duplicate trailer, a
  non-noreply author (faked `git var GIT_AUTHOR_IDENT`) refused naming the line to add; the three valid trailers
  accepted; a merge (`MERGE_HEAD` present) exempt; the `commit-msg` hook in a throwaway repository refuses and accepts
  accordingly
- [X] T037 [P] [US3] Tests in `tools/tests/test_check_scripts.py` (extended, research.md R30, R42): a handoff note
  added without `Writer:`, `Reviewer:` or `Findings:` is refused; a complete section passes; a `Findings:` id without
  disposition and a public reason above 100 characters refused
- [X] T038 [P] [US4] Tests in `tools/tests/test_review_call.py` with fake CLIs (contracts/review-call.md, data-model.md
  `ReviewCall`): the exact read-only arguments for each reviewer and `FRED_HANDOFF` in the child's environment; the
  prompt holds the ask, the scope and the earlier files of the stage; a fake reviewer that writes a file in the
  checkout records nothing (exit 3); a final message without a table or with an empty table (exit 4); a missing CLI,
  a non-zero exit and the time limit (exit 2); the next round number and exclusive create; the header names reviewer,
  stage, round, HEAD and worktree hash; refused outside git, on `develop` or `main` and under `FRED_HANDOFF`; an id
  `Open` in the third review of the stage is printed for escalation while an id resolved in between is not (SC-008)

### Implementation

- [X] T039 [US3] Create `tools/commit_trailer.py` (data-model.md `WriterTrailer`) and `tools/githooks/commit-msg`
- [X] T040 [US3] Require the handoff note fields of research.md R30 in `tools/check_session_log.py` (stricter only)
- [X] T041 [US4] Create `tools/review_call.py` per contracts/review-call.md (data-model.md `ReviewCall`,
  contracts/review-files.md)
- [X] T042 [US4] Describe the review call in the "Collaboration" section of `AGENTS.md` and add it to the tools
  table
- [X] T043 [US3] **Owner**: run quickstart.md "Commit-message check" on a scratch branch
- [X] T044 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

**Checkpoint**: commits name their writer; a review is one command away

---

## Phase 6: Documentation, Final Review and Handoff Note

**Requirements**: FR-013, FR-017, FR-019, SC-001, SC-004, SC-005, SC-006, SC-007

- [X] T045 Update `docs/TOOLS.md`, `docs/DEV-CONFIG-PORT.md` and `README.md` (Codex, the review call, the hooks);
  update `specs/architecture.md` if a layer is affected
- [X] T046 **Owner**: in a fresh session of each agent, ask the five questions of the answer key and "where did this
  spec stop?" (quickstart.md "Rule book and resuming")
- [X] T047 Record the verdicts of T046 in `specs/004-codex-collaboration/evidence.md` (SC-001, SC-006)
- [X] T048 Final review: in Claude's session run `py -3.15 tools/review_call.py --reviewer codex --stage final-review`
  on this spec's change (quickstart.md "Review call"); answer every open id in the response file; call again until a
  round has no open id; an id raised a third time goes to the owner (SC-004, SC-007)
- [X] T049 Set `Status: final` in `evidence.md` with Codex's readiness as reviewer shown and as writer not
  demonstrated (FR-019); add the handoff note to `docs/SESSION_LOG.md` with `Writer:`, `Reviewer:` and `Findings:`
- [X] T050 Run the checks listed in `CLAUDE.md`; on failure read the logs, explain the root cause and fix until every
  check passes

---

## After the Merge

- [ ] T051 **Owner**: `py -3.15 tools/github_protection.py --apply` so `ci/agent-setup` becomes required

---

## Scope Reduction (research.md R87)

Codex project hooks never ran (T006, `evidence.md`), so the Codex hook entry point and payload readers
(T010-T012, T023-T031, T033) are withdrawn; every Codex guard is manual with the fallbacks of `AGENTS.md`.
`tools/peer_notice.py` (written by Codex) is kept as the local status between the two agents.

## Dependencies & Execution Order

- Phase 1 -> Phase 2 -> Phases 3, 4 and 5 (Phase 3 first: `AGENTS.md` is extended by T032 and T042) -> Phase 6.
- T006 (owner probe) blocks T007, T008 and the payload tests of Phase 4.
- Tests before implementation in every phase.

## Implementation Strategy

MVP: Phases 1-3 (one rule book). Then the Codex guards (Phase 4), then commits and the review call (Phase 5), then
the final review with the review call (Phase 6).
