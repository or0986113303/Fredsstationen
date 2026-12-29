# Local tooling gate and Agent Hub

## Record before implementing

Use the work branch in the project root. Keep HEAD and the test file unchanged during observation.
For Python, use unittest classes under tools/tests. For GDScript, use tests/ and the existing
GdUnit runner. A record is private to this clone and branch. It is never a CI credential.

```powershell
py -3.15 tools/red_gate.py record tools/tests/test_example.py --reason "The new assertion detects a missing limit" --green "Example.test_existing=Compatibility behavior already supported"
py -3.15 tools/red_gate.py record tests/core/example_test.gd --core scripts/core/example.gd --reason "The new assertion exposes the missing limit"
py -3.15 tools/red_gate.py guard scripts/core/example.gd
py -3.15 tools/check.py --only red-evidence
```

Replace the examples with actual files. Repeat --core for each affected path. Each invocation
runs the suite (all suites for GdUnit) and records only the selected suite in .dev/red.
Read the output and verify each failure's relevance. Green exceptions need exact test names
and individual reasons. Keep explanations public-safe. A passing run, skip, loader error or
missing report cannot supply a red result. Use distinct names for cases. The standard
unittest loader does not run free functions, so put tool tests on TestCase classes.
For a new class assert file existence at runtime and return on absence before a dynamic
load and behavior checks. Static references can prevent the suite from loading.
If an assertion was unrelated, set the record aside outside .dev/red and repeat before editing.
After a test file changes, the entire file needs matching evidence. Restore the original
test content and original record. Defer cosmetic changes and passing-only additions until a
related red run. Disclose external fixture changes to the reviewer. Escalate lost evidence
if an original backup is unavailable and leave the commit blocked. Report
a missed red run explicitly. Never describe a reconstructed run as original.

The local pre-commit hook passes the proposed tree including earlier branch changes. A manual
check uses working files and untracked suites. To inspect just the proposed commit run
`py -3.15 tools/red_gate.py check --tree (git write-tree)`. After a rebase, check ancestry
and preserve the evidence backup. Never fabricate records. The local check trusts the
writer's explanations and cannot prove the timing of edits outside guarded operations.
A fresh clone cannot certify another clone's private observations. CI runs the regression
tests and the other existing checks. It does not receive private records.
Both modes normalize CRLF to LF. During a pending merge, the comparison includes the
incoming parents so unchanged tests from develop do not need branch-local records.

## Agent Hub develop (2026-12-29)

The project pins [ea17fda](https://github.com/or0986113303/Agent-Hub/commit/ea17fdaa5aa0bc13290b90feb47ce2dcb9d8ccb7),
the develop candidate recorded in the [v1.1 release](https://github.com/or0986113303/Agent-Hub/releases/tag/v1.1).
It shares the Git tree of the release commit 2861b48. Keep the live checkout on the verified
develop revision and use a separate worktree for Hub development.
Use a clean external checkout with the correct local database. A code-only clone does not
inherit enrollment. By default the project check runs the native single-project doctor.
It uses the current release inventory unless an explicit `--inventory PATH` is supplied.
It verifies direct entry points and reports shared route differences separately.
For a formal release batch supply `--inventory PATH --ledger PATH`. That selects the
batch validator and requires full inventory and ledger evidence. A project check never
certifies a batch or changes shared routes.
The native report alone does not verify that the selected roles match the table below.

### Before branch creation

Give the independent operator the project root, pinned release and proposed branch and spec
name (for example, `008-inventory`). Ask the operator to confirm that the previous spec is
closed or no binding exists, that no work is pending and that enrollment or transition is
supported for that exact target. Stop if the operator cannot confirm readiness. This is a
planning check only. Do not run the current-branch commands below on develop or use develop
as the target. After confirmation, follow the Git feature step once. On the matching branch,
coordinate enrollment or transition, init and policy checks before the first research hook.
Do not create a draft to bypass a missing permit.

### Existing work branch

Run the project preflight only after the branch and its matching spec.md exist. It checks
an existing installation and draft, and cannot authorize their creation.
From the original checkout, supply the absolute path of the approved Hub installation.
Use the same Windows account and Python as StartHub.

```powershell
py -3.15 tools/hub_preflight.py --caller Codex --hub $HubRoot
```

The check compares the release commit, workspace, SQLite status, stage assignments, native
validator, root binding, runner fingerprints and hook syntax. The fallback preview reproduces
the approved four additions in memory. It does not install a runner or alter hooks.
A blocked check means no native dispatch. Do not clear tables or grant quota to fix a HOLD.
A successful static check still needs the native current-stage checks, a live research permit
where required, an authorized preview digest, a fresh quota grant and an original receipt.

| Responsibility | Project assignment |
|---|---|
| Architecture, implementation and fixes | Claude |
| First design review, test design and code review | Codex |
| Independent second design review, acceptance and risk review | Antigravity |

The native project role validator accepts this assignment. The installed hooks preserve
the Git extension, run branch creation first and leave automatic commits disabled.
There is no project-local checkpoints.py. Use the verified external launcher's absolute
path for the corresponding before and run commands from the project root, as described in
[Hub Spec 017](https://github.com/or0986113303/Agent-Hub/blob/df153cc8ff3d108f4694a765f1e5bbb0ae89b7a0/specs/017-speckit-hook-coexistence/plan.md).
Do not start specify or plan without enrollment, init and the applicable research policy.
Keep private inventory and ledger files outside the repository. Preserve custom routes
when the inventory differs. Do not reuse an older ledger or infer evidence from a preview.

For a read-only check of the actual installation on the matching work branch, use:

```powershell
py -3.15 -E -s -B -X utf8 "$HubRoot/hub_operator.py" doctor "$PWD" --spec (git branch --show-current)
```

This report cannot replace the clean checkout check. An approved local enrollment may
reuse a matching request and creates an empty binding. Reopen the project and verify
ENROLLED, BOUND and the same partition before requesting INSTALL. A request in
AWAITING_OPERATOR is only a queue entry. For an unused INSTALL request use the
[first installation procedure](https://github.com/or0986113303/Agent-Hub/blob/v1.1/specs/018-project-onboarding/management.md)
from an independently verified release. The operator confirms the project, policy scope,
backup and init in the native dialog. Keep the bound spec and hook inputs unchanged.
Verify the init evidence and the next stage before proceeding. Do not repeat enrollment
or installation. Initialization does not grant research or dispatch approval.

During bootstrap the local review relay supports setup branches, with the same read-only and
no-retry restrictions. A requirements review is separate from the native design stage. Keep
pending native approvals open. After integration use the review worksheet in the setup spec.
Never submit a second dispatch for an uncertain or stopped attempt.
