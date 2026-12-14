# Data Model: Codex and Claude Collaboration

The background handoff and its control state are withdrawn (research.md R86). Local output stays in ignored folders of
the checkout, never committed or published: `.dev/reviews/` (review and response files), `.dev/hooks/codex/`
(heartbeats), `.dev/session/` (session records). Times are UTC ISO 8601. `agent` is `claude` or `codex`.

## ReviewCall (not stored; its facts head the review file)

One synchronous run of `tools/review_call.py` (contracts/review-call.md): `reviewer` (`codex` or `claude`), `stage`
(`expectations`, `design-review`, `final-review`), `round` (the next free number of the stage's review files),
`revision` (HEAD and `worktree`, the SHA-256 of `git status --porcelain=v1 -z --untracked-files=all` plus `git diff
HEAD --binary`), `outcome` (`recorded`, `changed`, `no-table`, `failed`). Only `recorded` writes a review file;
`changed` means the revision differs after the run (FR-021).

## ReviewFile and ResponseFile (`.dev/reviews/<branch>-<stage>-<n>.md`, `...-response.md`)

Format in [contracts/review-files.md](contracts/review-files.md). The header names reviewer, stage, round and
revision (FR-026). A finding: `id` (stable across rounds, e.g. `C03`), `severity` (Critical, High, Medium, Low),
`location`, `scenario`, `expected`, `observed`, `suggested test`, `status` (`Open` or `Withdrawn`). A disposition:
`id`, `disposition` (`Accepted` / `Rejected` / `Disputed` / `Escalated`), `change or reason`, `public_reason` (column
`Public reason`, at most 100 characters, no `@`, no path outside the repository, no quotation; R42). `Rejected` and
`Disputed` keep an id open; `Accepted` and `Withdrawn` close it; an id `Open` in the third review of a stage is
`Escalated` before the writer's third answer and reported to the owner (FR-024, R81).

## GuardState (`specs/004-codex-collaboration/evidence.md`, tracked)

One row per event, agent and function: `capability` (automatic, manual, unavailable; `unverified` only while
`Status: in progress`), `trusted` (Codex: confirmed / unknown, R31), `evidence` (the action and the observed result:
event name, exit status, effect; `pending` only for `unverified` rows; never conversation text), `fallback`
(required for manual and unavailable). No duplicate rows. The file also holds `Status: in progress | final`.

## Heartbeat (`.dev/hooks/codex/<event>.last`)

`started`, `finished`, `result` (`ok` / `error`), `variant` (probe only, R43) of the last run of each Codex hook event.

## WriterTrailer

Exactly one of: `Co-Authored-By: Claude <model> <noreply@anthropic.com>`, `Co-Authored-By: Codex
<noreply@openai.com>`, `Writer: owner`; no second or conflicting trailer; the author is a GitHub noreply address.
Merge commits exempt (R30).
