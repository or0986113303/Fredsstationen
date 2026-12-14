# Contract: review and response files

Location: `.dev/reviews/` (git-ignored). Names: `<branch>-<stage>-<n>.md` (reviewer, stage and round n) and
`<branch>-<stage>-<n>-response.md` (writer), stage = `expectations`, `design-review` or `final-review` (research.md
R29, R41). The reviewer writes nothing: `tools/review_call.py` writes the review file from the reviewer's final
message (contracts/review-call.md), only under the checkout's real `.dev/reviews/` (not a link or junction, confirmed
ignored by `git check-ignore`), with exclusive create, never over an existing file. The writer writes only the
response. The manual bootstrap files of Spec 004 (`004-codex-collaboration-<n>.md`) keep their names.

## Review file

```text
# Spec NNN | Round n | <stage> review by <agent>

Reviewer <agent>; branch <branch> at <HEAD>; worktree <hash>; scope <paths>.

| ID | Severity | Location | Scenario | Expected | Observed | Suggested test | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| C03 | Critical | spec.md FR-020 | ... | ... | ... | ... | Open |
```

The reviewer's final message is one Traditional Chinese status line followed by this file's content in a
fenced `text` block (the language judgment removes code blocks, so the English table is not sent back; R29).

- `ID`: stable across rounds: the same issue keeps its id; a new issue gets a new id.
- `Severity`: Critical (an owner gate could be crossed), High, Medium, Low.
- `Status`: `Open`, or `Withdrawn` when the reviewer drops an id it re-lists. A later round lists only ids it raises
  again or new ones.

## Response file

```text
# Spec NNN | Round n | Writer response (<agent>)

| ID | Disposition | Change or reason | Public reason |
| --- | --- | --- | --- |
| C03 | Accepted | FR-020 rewritten: ... | completion now bound to session and turn |
```

- `Observed`: what the reviewer saw (for a design review: what the documents say now).
- `Disposition`: `Accepted` (with the change; closes the id), `Rejected` (with the reason), `Disputed` (the writer
  asks the reviewer to reconsider). `Rejected` and `Disputed` keep the id open: the next reviewer round re-raises it
  (one more round) or leaves it out (closed). A round counts every review in which the id is `Open`, whatever its
  earlier disposition (an `Accepted` id raised again counts too); an id `Open` in the third review of a stage is
  escalated at once, before the writer's response: its row gets `Escalated` with both positions, the writer reports
  it to the owner, and the other ids are answered in the same response
  (research.md R15, R28, R81).
- `Public reason`: at most 100 characters, no quotes from conversations, no names or addresses; the only text that
  reaches the public note (R42).
- Every `Open` id of the review file appears exactly once; `Withdrawn` ids get no row. A design review with no `Open` id
  needs no response file (R38); the first final-review round always gets one, possibly with no row (R65).

## What becomes public

The handoff note in `docs/SESSION_LOG.md` has a `Findings:` line: each id with its last disposition (`Accepted`,
`Rejected`, `Disputed`, `Withdrawn`, `Escalated`) and its public reason, or `none` when the branch has no review file;
no raw finding text. The writer writes it from the branch's response files (research.md R30, R42).
