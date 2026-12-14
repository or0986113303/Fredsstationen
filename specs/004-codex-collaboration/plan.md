# Implementation Plan: Codex and Claude Collaboration

**Branch**: `004-codex-collaboration` | **Date**: 2026-12-14 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/004-codex-collaboration/spec.md`

**Note**: This template is filled in by the `/speckit-plan` command; its definition describes the execution workflow.
It is the Fredsstationen override of the Spec Kit 1.5.0 built-in plan template (ported from fin_chart's override:
Design Delta and the project defaults). Merge upstream changes by hand after a Spec Kit upgrade.

## Summary

Codex (VS Code extension) joins the repository next to Claude Code. The work, all in `tools/`, the agent files and
the documents:
- one shared rule book (`AGENTS.md`, included by `CLAUDE.md`) and identical Spec Kit skills, both enforced by a new
  check item `agent-setup` (R1, R2);
- Codex guards through one Python entry point that finds the repository itself, each event with recorded evidence
  (R3-R7, R20);
- a commit-message hook requiring one writer trailer (R9);
- local review files with a fixed format (R8, R29);
- the review call (R86): the writer runs `tools/review_call.py` in its own session; the reviewer's bundled CLI runs
  once, synchronously and read-only, and its findings become the next review file; nothing runs in the background;
- the roadmap renumbered (field of view becomes Spec 005) and owner-approved shared working rules (R18, R19).

This spec is the dry run: Claude writes it, Codex reviews it.

**Game Design Pillar(s)**: none; a development-process feature with no demo scene, approved by the owner on
2026-12-14 (spec Clarifications), as the constitution requires for a feature that serves no pillar. It serves the
constitution's quality principles (II Testability First, III Never Weaken Checks) by adding an independent reviewer
and keeping one enforcement path for both agents.

## Technical Context

**Language/Version**: Python 3.15 (standard library only, `py -3.15`), as every tool in `tools/`; no GDScript change

**Primary Dependencies**: Claude Code 2.1.346 and Codex CLI 0.177.4 as shipped inside their VS Code extensions;
git; PowerShell 5.1 (Windows notification). No new package.

**Storage**: git-ignored output under `.dev/` (`reviews/`, `session/<agent>/`, `hooks/codex/`); no other local state
(R86); tracked: `AGENTS.md`,
`CLAUDE.md`, `.codex/hooks.json`, `.agents/skills/`, `tools/`, documents

**Testing**: `unittest` in `tools/tests/` with fakes (fake event payloads, fake CLIs, temporary repositories), as for
the existing tools; the full check `py -3.15 tools/check.py`; manual evidence for what only the real hosts can show,
recorded in `evidence.md`

**Target Platform**: Windows desktop (the owner's development machine); GitHub Actions on Linux for `ci/agent-setup`

**Project Type**: development tooling of the game repository

**Performance Goals**: every hook returns within 2 s (Codex `SessionEnd` within its 3 s limit); the review call waits for the reviewer
(time limit 1800 s) and runs nothing in the background

**Constraints**: no network use by the tools themselves; no API key in the repository; no permission bypass flag; no
remote or cloud agent; nothing private in tracked files; the existing checks unchanged or stricter

**Scale/Scope**: new `tools/agent_hooks.py`, `tools/review_call.py`, `tools/agent_setup_check.py`,
`tools/commit_trailer.py`, `tools/githooks/commit-msg`; changed `tools/gdscript_hook.py`,
`tools/reply_language.py`, `tools/session_hooks.py`, `tools/check_items.py`, `tools/check_session_log.py`,
`tools/publish_audit.py` (one allowed address); rule book
and agent files; tests for each tool

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Status |
| --- | --- | --- |
| I. Design First | Spec exists on branch `NNN-slug` (created from an up-to-date `develop`) and names its pillar(s); Design Delta below is complete; design confirmed by the owner before implementation | pass: branch `004-codex-collaboration` created by the git extension from `develop` at `e656bb4`; no game pillar and no demo scene (process feature, owner-approved 2026-12-14, stated above); Design Delta below; design confirmed by the owner on 2026-12-14 (decisions 10 and 11). The rule book move keeps "the checks listed in CLAUDE.md" true through the include (R1), so no constitution amendment |
| II. Testability First | Rules live in pure GDScript under `scripts/core/`; every requirement, scenario and success criterion has a planned automated test (GdUnit4 unit or headless scene test); node scripts stay thin; what cannot be automated is listed with the reason; tooling changes in `tools/` have `unittest` tests with fakes; playtests only supplement | pass: no game code; every tool change has `unittest` tests with fakes (test map below); document requirements are checked automatically too (rule book sections and answer-key facts, evidence table completeness, roadmap numbers, handoff note fields). Not automatable, each with an automated part: real event delivery and hook trust in the Codex extension (host behavior; the payload handling is tested, the delivery is recorded as evidence), answers of fresh agent sessions (SC-001; the facts they come from are checked in `AGENTS.md`), resuming from the repository (SC-006; the handoff note fields are checked), the Windows notification appearing (the call is tested with a fake), the real two-way handoff (SC-007 second half: an automatic review run and an owner-started writer stage; every rule of it is tested with fake CLIs). Real-service verification: the owner asks both agents the SC-001 and SC-006 questions, and one real review call runs at the final review (SC-007, T048); verdicts are recorded in `evidence.md` |
| III. Never Weaken Checks | No planned test removal, assertion loosening, lint relaxation, language-check widening or hook bypass | pass: one new check item and one new git hook; no item removed or loosened; no test removed (the probe and its test stay as a diagnostic, R43); one allowed address added to the publish audit's contents with the owner's approval (2026-12-14, R30, the same class as Claude's `noreply@anthropic.com`), never accepted as a commit address; the existing session-log fixture becomes a refused case (stricter); the git hooks become stricter while `FRED_HANDOFF` is set; Claude's hooks keep their behavior (FR-018, regression tests) |
| IV. Minimal Plugins | Core systems are our own; each new plugin is peripheral, supports Godot 4.7.x, has a redistributable licence and a stated reason | N/A: no Godot plugin; the agent CLIs are the owner's existing extensions, not repository dependencies |
| V. Data-Driven, Reproducible | No hard-coded game values (data in `data/`); systems talk through signals; randomness uses a seeded RNG; save data assigned to its layer | N/A for game data; no tool settings beyond the agent files |
| VI. English Files, Keyed Text | All new files English; player-facing text by key with CSV rows in `translations/`; no CJK outside `translations/` | pass: all files English; no player text |

## Design Delta

*GATE: Required. Compare this plan with the current design before Phase 0 and update after Phase 1.*

**Compared documents**: `specs/architecture.md`, `CLAUDE.md` ("Development Tools", hooks, "Checks", "Git
Branches"), `docs/TOOLS.md`, `tools/check_items.py`, `.claude/settings.json`, the imported `.codex/hooks.json`

| Area | Current design | This plan | Implementation impact |
| --- | --- | --- | --- |
| Systems (`scripts/core/`) | game rules | unchanged | none |
| Scenes and nodes | demos | unchanged | none |
| Flows and signals | none in tools | Codex events -> `tools/agent_hooks.py` -> guards; the writer's `tools/review_call.py` runs the reviewer read-only (R86) | **Add**: `tools/agent_hooks.py`, `tools/review_call.py` |
| Data files (`data/`) | game data | unchanged | none |
| Saved data | none | none (local output in `.dev/`, never committed) | none |
| Translation keys | game text | unchanged | none |
| Rule book and agent files | `CLAUDE.md` holds every rule; imported, untracked `AGENTS.md`, `.codex/hooks.json`, `.agents/skills/` | `AGENTS.md` shared, `CLAUDE.md` includes it; Codex hooks rewritten; skills tracked and compared | **Change**: `CLAUDE.md`; **Add**: `AGENTS.md`, `.codex/hooks.json`, `.agents/skills/` |
| Checks | seven local items plus `session-log` | plus `agent-setup` (required); `session-log` also requires the handoff note's writer, reviewer and findings lines (stricter); publish audit accepts Codex's trailer address in contents (owner approval) | **Add**: `tools/agent_setup_check.py`; **Change**: `tools/check_items.py`, `tools/check_session_log.py`, `tools/publish_audit.py` |
| Git hooks | pre-commit, pre-push, LFS hooks | plus `commit-msg`; pre-commit, commit-msg and pre-push refuse while `FRED_HANDOFF` is set | **Add**: `tools/githooks/commit-msg`, `tools/commit_trailer.py`; **Change**: `tools/githooks/pre-commit`, `pre-push` |
| Claude hooks | `.claude/settings.json` calls `reply_language.py`, `session_hooks.py`, `gdscript_hook.py` | unchanged; the scripts gain Codex inputs | **Change**: `tools/reply_language.py`, `tools/session_hooks.py`, `tools/gdscript_hook.py` |
| Roadmap numbers | Spec 004 field of view ... Spec 014 UI | Spec 004 this feature, 005 field of view ... 015 UI | **Change**: `TODO.md`, `AGENTS.md`, `docs/ENV-CHECK.md`, `docs/TOOLS.md`, `specs/architecture.md` |

**Conflicts with the current design**: none. `CLAUDE.md` keeps its role through the include; the git hooks only
become stricter.

**`specs/architecture.md` update required**: yes, only the future spec numbers it names (Spec 005 pathfinding ->
Spec 006, Spec 013 saves -> Spec 014); the game architecture is unchanged. The tooling is described in `AGENTS.md`
"Development Tools" and `docs/TOOLS.md`.

## Decisions the owner confirms before implementation

These need the owner's permission (spec Assumptions, FR-022). Owner answers of 2026-12-14 follow each item.

1. **Starting the agents automatically** (R10): the bundled `claude.exe -p` and `codex.exe exec` run in the background
   with your existing sign-ins on this machine; each automatic stage counts against your Claude and ChatGPT plans. No
   new service, key or network connection beyond those agents. **Approved**; since decision 10 only review runs start
   automatically.
2. **Permissions of an automatic run** (R10, R24, R36, R47): approved and amended by the owner on 2026-12-14 for
   writer and review runs; **superseded by decision 10**: only the read-only review profile of R72 remains.
3. **Your own commits** (R9): `Writer: owner` as the trailer of a commit you write yourself. **Approved, with a
   reminder**: the refusal of the commit-message check names the line to add, and the rule book's commit section
   states it.
4. **Required check** (R2): after the merge, you run `py -3.15 tools/github_protection.py --apply` to make
   `ci/agent-setup` required. **Approved, with a reminder**: the last task and the handoff note's Next remind the
   owner after the merge.
5. **Shared working rules** (R19): approve each of the six wordings, or reject it. **All six approved** as worded
   in research.md R19.
6. **Threat model** (R23): **defense in depth, chosen by the owner on 2026-12-14**: control state outside the
   checkout, control-file hashes, owner-only commands refused under an agent process, hard limits where the hosts
   give them; a deliberately malicious agent under your account cannot be stopped completely on this machine.
7. **Publish audit** (R30): `noreply@openai.com` allowed in contents (Codex's trailer address). **Approved by the
   owner on 2026-12-14.**
8. **Full automation after three review rounds** (R34-R45): the owner chose on 2026-12-14 to keep automatic handoff
   in both directions and harden it (pinned controller, launcher, run requests); **superseded by decision 10**.
9. **Low integrity for automatic runs** (R46-R70): **withdrawn by decision 10**; no integrity label is changed on your
   machine.
10. **Narrowed automation** (R71-R84, **chosen by the owner on 2026-12-14** after the fifth design re-review, when
    open findings stayed at 29 and critical ones rose to 10 and the writer stopped under the three-rounds rule): only
    review runs start automatically, read-only (Codex `-s read-only`, Claude `--tools Read,Grep,Glob` with `dontAsk`,
    no shell, web or MCP tool); when a review finishes you are told, and the writer's next stage waits as `ready` until
    you open the writer's session and ask it to continue. You run `whoami`, `roles`, `verify-permissions` (for the
    reviewer's agent), `on` and `start` once before the dry run (T080). Stated limits in the rule book: a review run can
    read what your account can read, as an interactive session can, and the owner-only check is a guard against
    mistakes, not a boundary against an agent you let run shell commands. A separate Windows account or sandbox for
    automatic writer runs stays possible later as its own spec.
11. **Residual risk accepted** (R85): withdrawn by decision 12.
12. **Review call instead of background handoff** (R86, **chosen by the owner on 2026-12-14**): the writer asks the
    reviewer for a read-only review with one command in its own session (the Codex CLI's `exec -s read-only`, or
    Claude's `-p` with read-only tools); the findings come back into the same turn. Decisions 1, 2, 6, 8, 9, 10 and 11
    and the control state, background runs, gates, locks and `handoff.py` are withdrawn.

## Test map (Constitution II)

| Requirement | Test |
| --- | --- |
| FR-001, FR-002, FR-003 | `tools/tests/test_agent_setup_check.py`: include missing or in a code block, broken relative link, skill folders differ (removed, renamed, one byte changed), size at and above 32,768 bytes, document-only change triggers the item |
| FR-004, FR-005, SC-002 | `tools/tests/test_agent_setup_check.py`: guard table of `evidence.md` with a pair missing, a state outside the allowed set, a manual or unavailable pair without fallback, `unverified` while the status is `final` |
| FR-015 | `tools/tests/test_roadmap_numbers.py`: every future spec named in the renumbered documents carries its R18 number, no number names two topics |
| FR-013 | `tools/tests/test_check_scripts.py` (extended): a handoff note added on a branch without `Writer:`, `Reviewer:` or `Findings:` is refused by `tools/check_session_log.py` |
| FR-006 | `tools/tests/test_agent_hooks.py`: the rendered `BOOTSTRAP` equals every entry of `.codex/hooks.json`; root from a nested folder with spaces and non-ASCII letters; outside git without writes; exit under `FRED_HANDOFF` before git; heartbeat per event; the handler's exit code |
| FR-007, SC-003 | `tools/tests/test_gdscript.py` (extended): Codex patch with add, update, move and delete, spaces, an addon and an outside path; Claude `Write` / `Edit` / `MultiEdit` unchanged |
| FR-008 | `tools/tests/test_reply_language.py` (extended): Codex Stop with English, retry, Chinese, kana, null text |
| FR-009 | `tools/tests/test_session_hooks.py` (extended): per-agent record, 3 s budget |
| FR-010, FR-011, FR-020 to FR-026, SC-007, SC-008 | `tools/tests/test_review_call.py` with fake CLIs: the exact read-only arguments per reviewer, the prompt (ask, scope, earlier files), a changed working tree records nothing (exit 3), no table (exit 4), a failure and the time limit (exit 2), exclusive create and the next round number, refusal outside git, on `develop` / `main` and under `FRED_HANDOFF`, the revision in the header, an id `Open` in the third review of a stage reported for escalation while a second id resolved in between is not |
| FR-012, SC-009 | `tools/tests/test_commit_trailer.py`: missing, malformed, two writers, valid Claude, Codex and owner trailers, merge exemption, refusal text |
| FR-017, FR-018 | the existing check items and tool tests pass unchanged |
| R3, R31, R43 (probe) | `tools/tests/test_codex_probe.py`: names and types only, sanitized patch headers, the variant argument, the UserPromptSubmit envelope, writes only under `.dev/hooks/codex/` |
| SC-001, SC-004, SC-006 | owner verification, recorded as verdicts in `evidence.md` |

## Project Structure

### Documentation (this feature)

```text
specs/004-codex-collaboration/
├── plan.md              # This file
├── research.md          # R1-R86; R86 replaces the background handoff (R10-R17, R23-R28, R34-R85)
├── data-model.md        # review call, review files, guard states
├── quickstart.md        # how to verify
├── contracts/
│   ├── review-call.md   # tools/review_call.py
│   ├── agent-hooks.md   # event x agent matrix, payloads, outputs
│   └── review-files.md  # review and response file format
├── evidence.md          # created during implementation: guard evidence, dry-run results
├── tasks.md             # /speckit-tasks
├── legacy-design.md
└── format-comparison.md
```

### Source Code (repository root)

```text
AGENTS.md                      # shared rule book (new, tracked)
CLAUDE.md                      # @AGENTS.md + Claude Code specifics
.codex/hooks.json              # Codex guards (rewritten)
.agents/skills/                # Spec Kit skills for Codex (tracked, identical to .claude/skills/)
tools/
├── codex_probe.py             # the probe of R3 and R43, kept as a diagnostic after the guards replace it
├── agent_hooks.py             # new: Codex hook entry point
├── review_call.py             # new: the review call (R86)
├── agent_setup_check.py       # new: check item agent-setup
├── commit_trailer.py          # new: writer trailer check
├── publish_audit.py           # changed: Codex trailer address allowed in contents (R30)
├── gdscript_hook.py           # changed: several files, Codex patches
├── reply_language.py          # changed: Codex Stop input
├── session_hooks.py           # changed: per-agent records
├── check_items.py             # changed: agent-setup item
├── check_session_log.py       # changed: handoff note fields (Writer, Reviewer, Findings)
├── githooks/commit-msg        # new: writer trailer
└── tests/                     # new and extended unittest suites
docs/collaboration/            # proposals, reviews, comparison, decision (tracked)
```

**Structure Decision**: all logic in Python under `tools/`, called by thin hook definitions of both agents; state
local and git-ignored; no game file changes.

## Complexity Tracking

No constitution violation to justify.
