# Codex review of Claude's collaboration proposal

2026-12-14 · [Claude proposal](claude-proposal.md) · [Codex proposal](codex-proposal.md)

**Recommendation.** Adopt the shared model of one writer per spec and an independent reviewer.
Use Claude's earlier decision point after Spec 004. Make rotation conditional on a successful
handoff and a demonstrated workflow in the second host. The main unresolved choice is how much
automation the owner wants before the first swap.

## 1. What Claude adds

- **A concrete way to prevent drift.** My proposal linked two guides to a shared workflow.
  Claude identifies a single editing location and proposes testing the relationship. Comparing
  relative paths and file bytes in this checkout confirmed that all 14 files in each skill tree
  match. That gives us a baseline for detecting a one-sided Spec Kit upgrade.
- **A privacy decision before publication.** I proposed excluding private material. Claude adds
  an owner review of any reusable practices distilled from private notes. A publish audit cannot
  decide whether a harmless-looking preference belongs in a public project. Share only approved,
  rewritten rules. Neither agent needs access to the other's memory.
- **A cheaper pilot.** Counting rejected findings and time the owner spends relaying messages
  alongside accepted findings can expose an expensive review process even when CI stays green.
  Decide after Spec 004 whether the second trial is worth running.
- **Clearer accountability.** Keep glossary updates with the feature writer. Name the writer
  and reviewer in the handoff and give each finding a disposition. This also records useful
  review work that a commit trailer alone would miss.

## 2. Where I disagree or would qualify the claims

### Imported Codex setup

I checked the working files on `setup-codex-collaboration` at HEAD `e656bb4`. The imported
files remain untracked. The following distinguishes source inspection and documented behavior
from actual delivery in the owner's VS Code extension.

| Claim in Claude sections 1 and 4 | Evidence and consequence |
| --- | --- |
| The imported guide has broken paths and stale status. | Correct diagnosis, different literals. `AGENTS.md` lines 75, 91 and 124 say `.Codex/settings.json`, `.Codex/output-styles/fredsstationen.md` and `--integration Codex`. Only `.codex/hooks.json` exists under the project Codex directory. Spec 003 appears in `CLAUDE.md` line 218 and is absent from the imported status. I cannot establish the replacement process or exact age from that diff. |
| The guide fits a 32 KiB limit. | The file measures 17,761 bytes. The [Codex instruction guide](https://developers.openai.com/codex/guides/agents-md/) describes a configurable combined budget, defaulting to 32 KiB. Leave room for nested instructions. |
| All command paths start with an empty variable. | The two parsed hook objects match. Every command relies on `$CLAUDE_PROJECT_DIR`. It was absent from the inspected PowerShell process. That does not establish how every hook shell expands it. The [command reference](https://developers.openai.com/codex/hooks/) documents session working directory, Git-root resolution and a Windows override. Test from both the root and a subdirectory before declaring a hook operational. |
| Claude tool names prevent the edit matcher from working. | The [matcher and tool coverage tables](https://developers.openai.com/codex/hooks/) explicitly map `exec_command` to `Bash` and accept `Edit` and `Write` for `apply_patch`. My proposal also put too much weight on the visible tool names. Renaming the matcher alone leaves the actual incompatibility intact. |
| Trust applies to the entire file through `/hooks`. | The [trust rules](https://developers.openai.com/codex/hooks/) distinguish trusted project layers from review of each non-managed hook definition by hash. New or changed definitions need review. The documented `/hooks` procedure is for the CLI. Verify the VS Code session separately before claiming success. |

**The first compatibility test should exercise the payload.** Codex documents
`tool_input.command` for patches and shell calls. [gdscript_hook.py](../../tools/gdscript_hook.py)
reads one `file_path`, and [reply_language.py](../../tools/reply_language.py) looks for a shell
`description`. A matcher can fire while neither check sees the expected field. Use a synthetic
patch containing two project scripts and an excluded addon. Require evidence that both project
scripts were checked and the addon was untouched. Keep shell commands separate from prose checks.

**Avoid making transcript parsing a prerequisite.** The [event reference](https://developers.openai.com/codex/hooks/)
explicitly calls the transcript format unstable and allows a null path. Stop supplies a nullable
`last_assistant_message`, which the existing language script already handles as a fallback.
Test that path first. It cannot establish coverage of intermediate replies. The imported
`SessionEnd` requests 20 seconds against a documented maximum of three. Keep shutdown work
short and use the explicit handoff for recovery. A direct Python reminder worked in the initial
probe. Automatic delivery, local trust and end-to-end enforcement remain unverified.

### Repository policy and review mechanics

- **Do not generalize this setup branch into a permanent exemption.** The collaboration README
  establishes this branch for the decision process. [Principle I and Governance](../../.specify/memory/constitution.md)
  require Spec Kit for every change and name `CLAUDE.md` for operational details. A standing
  exemption or reassignment of that responsibility needs an owner-approved
  `/speckit-constitution` amendment. Until then, keep the existing authority and use a tooling
  spec for implementation. Test Claude's proposed import in Claude Code before removing guidance.
- **Distinguish invoking the check from rerunning every item.** The [pre-commit hook](../../tools/githooks/pre-commit)
  supplies tree information. [check.py](../../tools/check.py) can carry a recorded parent success
  for an unaffected change kind. Both agents should still run the full check after each phase.
  The [pre-push hook](../../tools/githooks/pre-push) audits history before LFS. I did not query
  live GitHub protection.
- **Keep review independent without requiring early commits.** A design review before owner
  confirmation may precede any authorized commit. Freeze edits, identify the branch and HEAD,
  include staged, unstaged and untracked files, and review in chat. A base-branch diff alone can
  miss new files. After publication, record the reviewed PR head SHA and recheck later changes.
  Only post public comments with authorization. Run reproductions separately because Godot
  imports, logs and formatter hooks can write files.
- **Narrow the proposed documentation check.** A blanket path-existence rule would flag generated
  files, machine-local paths and planned artifacts. Test explicit repository links and skill parity
  in the existing tool suite first. Ensure document-only changes actually trigger the relevant
  check through [check_items.py](../../tools/check_items.py). Add a separate required job only
  if it provides a distinct gate. Keep attribution trailers an owner decision.

## 3. Changes I would make to my proposal

1. Put formal design review **after analysis and before owner confirmation**. Keep the earlier
   independent counterexample exercise. For Spec 004, compare expected corner visibility and
   hidden-target behavior against the analyzed requirements before coding.
2. Replace the generic hook rewrite with the payload and trust tests above. Record each result
   as automatic, manual or unavailable. Test failure detection as well as a successful invocation.
3. Add an owner-approved shared-rule list, a skill parity check and named handoffs. Use the
   writer's session-log entry for accepted and rejected findings, reasons and remaining risks.
4. Let the owner choose the first writer. My default remains Claude while Codex delivery is
   unverified. Review the design and final diff every time. Add a playable-slice review where
   it addresses a specific risk, such as a visibility leak through the targeting HUD.
5. Replace my provisional 25% time threshold with a decision after the first pilot. Compare time
   spent relaying, confirmed defects, rejected findings, CI failures and playtest rework. Rotate
   only if the second writer can reproduce the checks and resume without private context.
