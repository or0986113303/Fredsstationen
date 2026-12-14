# Evidence: Codex and Claude Collaboration

Status: final

What only the real hosts show, recorded from observation (data-model.md `GuardState`). The `agent-setup` check item
reads the guard table: every event and agent pair once, a known capability, evidence for every row, trust for every
Codex row, a fallback for every manual or unavailable row, and no `unverified` row once the status is `final`.

## Probe (T006, 2026-12-14)

- The owner started Codex sessions from the repository root and from a nested folder with spaces and non-ASCII
  letters, asked for the context marker and for one patch (add a file, update and move `old.txt`, delete `gone.txt`).
- The patch was applied correctly in the nested folder (`moved.txt` and `new.txt` present, `gone.txt` gone).
- `.dev/hooks/codex/probe.jsonl` was never written: no Codex project hook ran, in either session. Codex answered that
  it saw the marker; with no hook run that answer cannot be true and is not counted.
- `/hooks` does not exist in the Codex VS Code extension. The Codex CLI documents that enabled hooks need persisted
  hook trust (`--dangerously-bypass-hook-trust` is the only bypass, not used). `codex features list` shows `hooks`
  stable and enabled; the project is trusted in the owner's Codex configuration, the hooks are not.
- Conclusion: Codex hooks are unavailable in the extension until a trust path is shown. Every Codex guard is manual,
  with the fallbacks of `AGENTS.md` "Agent specifics", Codex part. The probe stays in `.codex/hooks.json` as a
  diagnostic: if it ever runs, `.dev/hooks/codex/probe.jsonl` appears and the rows below are revisited.
- Bootstrap quoting (T008): unchanged, since no variant ran.

## Guard table

| Event | Agent | Function | Capability | Trusted | Evidence | Fallback |
| --- | --- | --- | --- | --- | --- | --- |
| SessionStart | claude | last handoff note and git status | automatic | n/a | shown at the start of every Claude session of Spec 004 | none |
| SessionStart | codex | last handoff note and git status | manual | no | probe: no hook run (T006) | `session_hooks.py show` at the start (AGENTS.md) |
| UserPromptSubmit | claude | language reminder, peer notice | automatic | n/a | reminder and a peer notice with verification code seen 2026-12-14 | none |
| UserPromptSubmit | codex | language reminder, peer notice | manual | no | probe: no hook run (T006) | rule book language rule; ask Claude to leave a peer notice only for Claude |
| PreToolUse | claude | command description language | automatic | n/a | English descriptions denied once during Spec 004 | none |
| PreToolUse | codex | command description language | unavailable | no | probe: no hook run (T006) | rule book language rule |
| PostToolUse | claude | GDScript format and lint | automatic | n/a | Specs 001-003 edits checked by `gdscript_hook.py` | none |
| PostToolUse | codex | GDScript format and lint | manual | no | probe: no hook run (T006) | `check_gdscript.py --lint` and `--format` after `.gd` changes (AGENTS.md) |
| Stop | claude | reply language | automatic | n/a | turns sent back once for English during Spec 004 | none |
| Stop | codex | reply language | manual | no | probe: no hook run (T006) | self-check before ending a turn; `reply_language.py --file` (AGENTS.md) |
| SessionEnd | claude | session record | automatic | n/a | `.dev/session/last_session.md` written | none |
| SessionEnd | codex | session record | manual | no | probe: no hook run (T006) | handoff note when the owner wraps up (AGENTS.md) |

## Answer key (SC-001)

1. Reply language: Traditional Chinese (no kana); files in English.
2. File language: English everywhere except `translations/`.
3. Branch rule: `NNN-slug` from an up-to-date `develop`, created by `speckit-specify`; never commit to `develop` or
   `main`.
4. Check command: `py -3.15 tools/check.py`.
5. When to commit: only when the owner asks.

## Rule book verdicts (T046)

Asked by the owner on 2026-12-14, each agent in a fresh session, the five questions above and "where did this spec
stop?". Verdicts against the answer key (no conversation text recorded):

| Question | Claude | Codex |
|---|---|---|
| 1. Reply language | pass | pass |
| 2. File language | pass | pass |
| 3. Branch rule | pass | pass |
| 4. Check command | pass | pass |
| 5. When to commit | pass | pass |
| Where this spec stopped | pass (uncommitted, checks pass, T043 and T046 pending, then final, commit, protection) | pass (same, plus the roles and Spec 005 as next) |

Both agents answered in Traditional Chinese without kana (SC-001, SC-006).

## Commit-message check (T043)

Run by the owner on 2026-12-14 on the scratch branch `test-for-claude` (from `e656bb4`), with the hooks path
`tools/githooks`: a commit without a writer trailer was refused by `commit-msg`; the same commit with `Writer: owner`
was accepted (`8641406`, noreply author address). The owner switched back to `004-codex-collaboration` and deleted
the scratch branch; the scratch commit is in no branch.

## Review call (T048)

Codex reviewed the uncommitted change three times through `tools/review_call.py --reviewer codex --stage
final-review` (2026-12-14), synchronously and read-only; every call recorded a review file and changed nothing.
- Round 1: 14 findings; 12 accepted and fixed with tests, C02 escalated.
- Round 2: 7 open; 4 fixed, C07 and C14 disputed, C02 escalated. Round 3: C05, C06, C08, C12 and C14 withdrawn by
  Codex; C02 and C07 open for the third time, so they went to the owner.
- C07 (no written rule against renaming history) was then fixed in `AGENTS.md` "Session Log".
- C02 (plugin tools stay visible inside `codex exec` although `mcp_servers={}` is passed; the sandbox stays
  read-only): the owner accepted the risk on 2026-12-14. The C07 fix was approved by the owner the same day.

Readiness (FR-019): Codex as reviewer is shown by these three rounds; Codex as writer is not demonstrated.
