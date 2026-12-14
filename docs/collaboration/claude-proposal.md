# Collaboration Proposal by Claude (Claude Code)

- Date: 2026-12-14
- Branch: `setup-codex-collaboration` (owner decision: a setup branch, outside Spec Kit numbering)
- Written independently, before reading Codex's proposal. The owner compares both proposals and both cross-reviews
  (see [README.md](README.md)) and decides.

## 1. Starting point (facts)

- Codex (VS Code extension) was introduced on 2026-12-14 with an import from Claude Code. It produced
  `AGENTS.md`, `.codex/hooks.json` and `.agents/skills/` (14 skills). None of them is committed yet.
- `AGENTS.md` is `CLAUDE.md` with a text replacement of "Claude" by "Codex" / "Claude Code". The replacement broke
  paths (`.Claude Code/settings.json`, `.Claude Code/output-styles/...`, `--integration Claude Code`), and the copy
  is already one day behind `CLAUDE.md` (no Spec 003 status).
- `.agents/skills/` is byte-identical to `.claude/skills/` (the Spec Kit skills).
- `.codex/hooks.json` copies the Claude Code hooks. They do not work as they are:
  - Codex sets no `CLAUDE_PROJECT_DIR` (documentation: hooks run with the session `cwd`; the examples resolve the root
    with `git rev-parse --show-toplevel`), so every command path starts with an empty variable.
  - The matcher `Write|Edit|MultiEdit` names Claude Code tools; Codex edits files through its own tools.
  - `tools/reply_language.py` and `tools/session_hooks.py` read the Claude Code transcript format; the Codex
    transcript (`transcript_path`, may be null) is a different format.
  - A project `.codex/hooks.json` runs only after the owner trusts it with `/hooks` in Codex (trust is tied to the
    file's hash, so every change needs a new review).
- What is already agent-neutral and protects the repository whoever writes to it: the git hooks
  (`tools/githooks/`: the full check before every commit, the publish audit before every push), the GitHub required
  checks, branch protection, and the Spec Kit documents under `specs/`.
- What only Claude has: the Claude Code hooks (language, session start, GDScript format on edit), the output style,
  and Claude's private memory on the owner's machine (working rules learned in past sessions, not in the
  repository).

## 2. Principles

1. **One rule book.** The repository rules exist once. Two hand-kept copies will drift (they already do).
2. **One writer per branch.** Two agents never write to the same branch or working tree at the same time. Handoffs
   go through committed files: `specs/`, `docs/SESSION_LOG.md`, pull requests.
3. **The owner decides.** Same confirmation points as today: design before implementation, playtests, commits,
   merges. Neither agent commits, pushes or merges unless the owner asks.
4. **The checks are the referee.** Both agents pass the same `tools/check.py` through the same git hooks; no agent
   gets a weaker path.
5. **Independent review.** The agent that did not write a change reviews it. A second model catches different
   mistakes than a self-review.

## 3. Division of work (proposal)

**Implementer / reviewer per spec, alternating.**

| Role | Does | Does not |
| --- | --- | --- |
| Implementer | runs the Spec Kit steps for the spec on its `NNN-slug` branch, writes code, tests and documents, writes the handoff note | — |
| Reviewer | reviews the design documents after `/speckit-analyze` (before the owner's confirmation) and the pull request before the merge (Codex: `/review` against `develop`; Claude: `/code-review`), writes findings as PR comments or a review file; may run the checks | edit the implementer's branch; fixes go back to the implementer |
| Owner | picks the implementer of each spec, confirms the design, playtests, asks for commits and merges, settles disagreements | — |

- Default: the roles alternate per spec (Spec 004 implementer: the owner's choice), so both agents know the whole
  code base and the comparison of their work is fair.
- A disagreement between implementer and reviewer goes to the owner with both positions in a few lines, as in this
  proposal process.
- Translation work (Chinese drafts to keys and CSV rows) and the glossary stay with the implementer of the spec that
  needs the text.

Why not split by folder (one agent for `tools/`, one for the game): almost every spec touches `scripts/`, `tests/`,
`data/`, `translations/` and the documents together; a folder split would put two writers on one branch, against
principle 2. Why not split by Spec Kit step (one specifies, the other implements): the implementer then works from a
design it did not reason through, and the cross-check of design against code is lost; a design review by the other
agent keeps that benefit without the cost.

## 4. Setup work (this branch)

1. **Single rule book**: make `AGENTS.md` the shared rule book (Codex reads it natively; within its 32 KiB limit),
   written for "the agent", with no product names except where a rule is product-specific. `CLAUDE.md` becomes a
   short file that imports it (`@AGENTS.md`, supported by Claude Code) and adds only the Claude Code specifics:
   `.claude/settings.json` hooks, the output style. A check item (`agent-docs`) fails when `CLAUDE.md` stops
   importing `AGENTS.md` or when `AGENTS.md` names a path that does not exist.
2. **Skills**: keep `.claude/skills/` and `.agents/skills/` identical (both generated by Spec Kit); a check item
   compares them, so a Spec Kit upgrade updates both or fails.
3. **Codex hooks**: rewrite `.codex/hooks.json` with paths from the working directory (or
   `git rev-parse --show-toplevel`) and Codex tool names. Add Codex transcript reading to
   `tools/reply_language.py` and `tools/session_hooks.py` with `unittest` tests on fake Codex transcripts (the tool
   tests already use fakes). Hooks that cannot be made correct for Codex are left out and listed, not shipped
   half-working. The owner trusts the final file once with `/hooks`.
4. **Shared working rules**: move the working rules that apply to any agent from Claude's private memory into the
   rule book (for example: CJK test strings built from code points with a script, not typed `\u` escapes; name the
   next Spec Kit step; GitHub work through `gh pr`). Personal or Claude-only notes stay private. The owner approves
   the list, because the repository is public.
5. **Attribution**: commits keep the owner's noreply address; the trailer names the agent that wrote the change
   (`Co-Authored-By:` Claude or Codex), so the history shows who did what.
6. **Process rule**: `CLAUDE.md` / `AGENTS.md` gain "development-environment changes may use `setup-<slug>` branches
   without Spec Kit (owner decision 2026-12-14)".
7. **Session log**: every handoff note names the agent that wrote it.

## 5. Rollout and evaluation

| Step | What | Done when |
| --- | --- | --- |
| A | Setup work of section 4 on this branch, merged through a PR | checks pass; Codex starts in the repository with the correct rule book and hooks trusted by the owner |
| B | Pilot: Spec 004 with one implementer and the other as reviewer | the spec is merged; every reviewer finding is answered |
| C | Evaluation by the owner after Spec 004 | the owner keeps, changes or drops the split, recorded in `docs/collaboration/` |

Measures for step C (counted from the PR and the session log, no extra tooling): findings by the reviewer that led to
a change, findings rejected, check failures after review, rework after the owner's playtest, and the owner's time
spent relaying between agents.

## 6. Risks

| Risk | Mitigation |
| --- | --- |
| Both agents edit the same working tree in parallel | principle 2; the reviewer works read-only; the session-start hook shows the git status to both |
| Rule book drift | one file plus the `agent-docs` check |
| Hooks silently not running under Codex | owner trusts the file with `/hooks`; a smoke step in the setup checklist runs each hook once in Codex |
| Codex replies in English or Japanese | the language rule is in the shared rule book; the language hooks gain Codex transcript support; until then the Stop hook does not cover Codex (stated, not hidden) |
| Cost and usage limits of two subscriptions | the reviewer role is lighter than implementing; the owner can drop the reviewer per spec |
| Publishing private notes when moving memory rules into the public repository | the owner approves the list; the publish audit still runs |

## 7. Questions for the owner

1. Who implements Spec 004 (the pilot)?
2. Should the reviewer also review the design documents before your confirmation, or only the pull request?
3. Which of Claude's private working rules may become shared rules in the public repository (a list will be shown)?
