# Quickstart: Codex and Claude Collaboration

How to verify this feature. Prerequisites: the repository set up (`tools/setup_git.ps1`), `py -3.15`, the Claude
Code and Codex VS Code extensions signed in. Steps marked **Owner** are done by the owner, never by an agent.

## Automated checks

```powershell
py -3.15 -m unittest discover -s tools/tests   # tool tests, including the new suites of plan.md "Test map"
py -3.15 tools/check.py                         # the full check, now with agent-setup
```

Expected: every test and item passes; `agent-setup` fails when `CLAUDE.md` loses `@AGENTS.md`, when a link in
`AGENTS.md` breaks, when the two skill folders differ, or when a shared rule's wording changes (the tests cover each
on throwaway copies).

## Commit-message check (**Owner**)

On a scratch branch, the owner commits a trivial change without a writer trailer: refused, naming the line to add.
With `Writer: owner`: accepted. Delete the scratch branch afterwards.

## Codex guards (evidence in `evidence.md`)

1. **Owner**: in Codex, run `/hooks` and trust the hooks of `.codex/hooks.json`.
2. **Owner**: start a Codex session: the handoff note and git status appear; `.dev/hooks/codex/SessionStart.last`
   shows `ok`.
3. **Owner**: ask Codex for a patch touching two scripts and an addon script: both scripts are formatted and linted,
   the addon is untouched.
4. **Owner**: let Codex end a turn in English: it is sent back once.
5. The writer records each event, agent and guard function in `evidence.md` (state, trust, evidence, fallback).

## Rule book and resuming (SC-001, SC-006)

**Owner**: in a fresh session of each agent, ask the five questions of the answer key in `evidence.md` and "where did
this spec stop?"; the writer records the verdicts in `evidence.md`.

## Review call (dry run, SC-007)

Shown at the final review of this spec (research.md R86; contracts/review-call.md).
1. Claude, in its own session: `py -3.15 tools/review_call.py --reviewer codex --stage final-review --ask "<what to
   review>" --scope specs/004-codex-collaboration tools AGENTS.md`. Codex runs once, read-only; the status line and
   `.dev/reviews/004-codex-collaboration-final-review-1.md` appear in Claude's turn; `git status` is unchanged.
2. Claude answers every open id in the response file in the same session and calls again until a round has no open
   id; an id raised a third time goes to the owner.
3. **Owner**: commits, pushes and merges on request only.
