# Format Comparison: Codex and Claude Collaboration

- Feature: `specs/004-codex-collaboration/`
- Spec Kit documents: `spec.md`, `plan.md`, `research.md`, `data-model.md`, `contracts/`, `tasks.md`
- Legacy document: `legacy-design.md`
- Required by the Constitution "Dual Design Documents" (every feature)

> Written after both formats are complete and before `/speckit-implement`; the "Implementation Scope" actual column,
> the Effort and the Verdict are filled in after implementation.

## Requirements

| Item | Spec Kit | Legacy | Note |
| --- | --- | --- | --- |
| One rule book (FR-001..003) | found, with the check's seven failure rules (R1, R2, extended by R31 and R32) | found (option table) | Spec Kit exact |
| Guards per event and agent (FR-004..009) | found, event x agent matrix with planned states (R4, contracts/agent-hooks.md) | "guards per event with evidence" | legacy has no matrix |
| Review files (FR-010..013) | found, file format and snapshot id (R8, contracts/review-files.md) | "local files, reviewer never changes the work" | Spec Kit exact |
| Writer trailer check (FR-012) | found, three trailer forms, merge exemption (R9) | found | same |
| Automatic handoff (FR-020) | found: completion command, dispatch rules, stage graph (R10-R12) | found (option table, flow diagram) | same choice |
| Owner gates (FR-021, FR-022) | found: owner-only console commands, git refusal under `FRED_HANDOFF`, narrowed permissions | found (option B "enforced by the machine") | same choice, Spec Kit names the mechanism |
| One writer, exactly once, round limit (FR-023..026) | found (R13-R15, state transitions) | flow diagram (idle check, acknowledgement) | legacy has no round counting rule |
| Renumbering, shared rules (FR-015, FR-016) | found, mapping table and six wordings (R18, R19) | "numbers move up by one" | Spec Kit exact |

## Decisions

| Decision | Spec Kit choice | Legacy choice | Differs? | Note |
| --- | --- | --- | --- | --- |
| Rule book | `AGENTS.md` included by `CLAUDE.md` (R1) | Option A, same | no | |
| Starting the next agent | bundled CLIs in the background (R10) | Option A, same | no | both reject cloud and panel typing |
| Permission enforcement | settings unchanged and narrowed, git refusal, owner-only gate release (R10, R12) | Option B, same | no | |
| Hook command form | bootstrap through `git rev-parse` (R3) | open item (probe) | partly | both leave the quoting to the probe |
| Telling the owner | log, Windows notification, summary in open sessions, `status` (R16) | "tell the owner" | partly | legacy does not choose a channel |

Alternatives considered: Spec Kit: 2 to 4 per decision in research.md R1-R20 vs Legacy: 3 option tables (9 options).

## Implementation Scope

| File / class / scene | Predicted by Spec Kit | Predicted by legacy | Actually changed |
| --- | --- | --- | --- |
| `AGENTS.md`, `CLAUDE.md` | yes | yes | |
| `.codex/hooks.json`, `.claude/settings.json`, `.agents/skills/` | yes | yes (hook definitions) | |
| `tools/agent_hooks.py`, `tools/handoff.py` | yes | yes (entry point, handoff) | |
| `tools/gdscript_hook.py`, `reply_language.py`, `session_hooks.py` | yes | yes | |
| `tools/commit_trailer.py`, `tools/githooks/commit-msg`, `pre-commit`, `pre-push` | yes | partly (commit check; pre-commit / pre-push refusal in words) | |
| `tools/agent_setup_check.py`, `tools/check_items.py` | yes | yes (setup check) | |
| `tools/tests/` | yes, suites named | yes, in words | |
| `TODO.md`, `docs/ENV-CHECK.md`, `docs/TOOLS.md`, `specs/architecture.md` (numbers) | yes | yes ("numbers move up") | |

## Effort

- Time or size of each format: (filled after implementation)
- Issues found by `/speckit-analyze` that the legacy document also / did not catch: (filled after `/speckit-analyze`)

## Verdict

- Which document predicted the implementation better, and why: (after implementation)
- What the other format caught that this one missed: (after implementation)
- Recommendation: (after implementation)
