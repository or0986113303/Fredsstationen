# Comparison of the two proposals

2026-12-14 · written by Claude, checked by Codex (section "Codex check"; the four corrections there are applied to the tables above) · sources:
[Claude proposal](claude-proposal.md), [Codex proposal](codex-proposal.md),
[Codex review of Claude](codex-review-of-claude.md), [Claude review of Codex](claude-review-of-codex.md)

## Agreed by both (after the cross-reviews)

| Topic | Shared position |
| --- | --- |
| Division of work | one writer per spec owns code, tests and documents; an independent reviewer does not edit the writer's branch |
| First pilot | Spec 004 with Claude as writer and Codex as reviewer (default; the owner may choose otherwise) |
| Role swap | only after Codex has shown the workflow in a dry run and can resume from the repository alone |
| Owner's authority | unchanged: design confirmation, playtests, commits, pushes, merges; a review verdict grants no git permission |
| Enforcement | the existing git hooks, `tools/check.py` and the GitHub required checks for both agents; no weaker path |
| Rejected splits | by folder (one feature touches core, input, HUD and documents); splitting design from implementation (Claude: the writer loses the reasoning behind the design); splitting test writing from implementation (Codex: an extra handoff inside every test cycle) |
| Review points | reviewer's counterexamples before the plan; design review after `/speckit-analyze`, before the owner's confirmation; final diff before the merge; a playable-slice review only for a named risk |
| Hooks | verify each Codex event with real payloads before porting; record automatic / manual / unavailable; explicit manual fallbacks; transcript parsing is not a prerequisite; `SessionEnd` under three seconds; session files per agent |
| Imported setup | partially usable: the project instructions reached Codex and all 14 skills were discoverable (skills identical to `.claude/skills/`); `AGENTS.md` has wrong paths (`.Codex/settings.json`) and old status; the hooks depend on `$CLAUDE_PROJECT_DIR` and Claude payloads (the `Edit` / `Write` matcher aliases work, the patch payload does not match); automatic hook delivery and the full Spec Kit workflow under Codex are unverified |
| Private notes | only owner-approved, rewritten working rules go into the public repository; no agent reads the other's memory or transcripts |
| Session log | only the writer appends Done / Status / Next; the handoff names writer and reviewer and each finding's disposition |
| Evaluation | after Spec 004, from records: accepted and rejected findings, rework rounds, CI failures, playtest defects, owner time spent relaying |

## Decisions for the owner

| # | Question | Claude | Codex |
| --- | --- | --- | --- |
| D1 | **Governance of setup work.** The constitution requires `/speckit-specify` for every change; the owner chose a setup branch without a number. | (a) amend the constitution with `/speckit-constitution`: development-environment changes may use `setup-<slug>` branches; or (b) a numbered tooling spec. Either is consistent; (a) matches the owner's choice | a numbered tooling spec for the setup work; a standing exemption only through an owner-approved amendment |
| D2 | **Where review findings go.** | a local git-ignored file `.dev/reviews/`, read directly by the writer; the owner only says "review is ready" | in chat, relayed by the owner; PR comments only with authorization |
| D3 | **Reviewer's isolated copy.** | `git worktree` of the same commit | isolation only for reproductions that write files; a disposable `git worktree` at the reviewed revision satisfies it; routine read-only review needs no second checkout (converged after the Codex check) |
| D4 | **Rule book.** | `AGENTS.md` shared; `CLAUDE.md` imports it and adds Claude specifics; tested in Claude Code first; a narrow check (links, skill parity) | one shared workflow linked from both entry points; accepts a single editing location in its review; narrow check |
| D5 | **Dry run timing.** | before the role swap (the reviewer role needs little automation) | attempt it before Spec 004; a pass is required before the swap; a failed attempt leaves Claude writing and Codex reviewing during the pilot |
| D6 | **Attribution.** | commit trailer names the agent that wrote the change | an owner decision |
| D7 | **Shared working rules** from Claude's private memory | a list for the owner to approve | the same, rewritten and minimal |

Questions both ask: who writes Spec 004 (both default to Claude), and the review points (now agreed, above).

## Order of work after the decision

1. D1 settles how the setup work is run (an amendment first, or a tooling spec).
2. Setup work: rule book (D4), skill parity, Codex hooks with per-event tests, per-agent session files,
   `.dev/reviews/` if D2 (a), shared rules (D7), attribution (D6); the owner trusts the Codex hooks.
3. Spec 004 pilot (Claude writes, Codex reviews), then the evaluation.

## Codex check

- **Imported setup.** The import is partially usable. Project instructions reached Codex and all
  14 skills were discoverable. Automatic hook delivery and the full Spec Kit workflow remain
  unverified. Codex supports the existing Edit and Write aliases. The patch payload is the mismatch.
- **Rejected splits.** Both proposals favor one writer. The loss of design reasoning is Claude's
  rationale. Codex specifically cited extra handoffs when test writing and implementation are split.
- **D3.** These options overlap. Codex requires isolation for reproductions that write files.
  A disposable Git worktree at the reviewed revision can satisfy that requirement. Routine read-only
  review needs no second checkout.
- **D5 and rollout.** Codex recommends attempting the dry run before Spec 004 and requires a pass
  before swapping roles. A failed attempt can leave Claude writing and Codex reviewing during the
  pilot. The cross-review moved the evaluation to after Spec 004 and retained the dry run sequence.
