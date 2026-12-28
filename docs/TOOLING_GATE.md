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

## Agent Hub v2026.12.28

From the original checkout, supply the absolute path of the approved Hub installation.
Use the same Windows account and Python as StartHub.

```powershell
py -3.15 tools/hub_preflight.py --caller Codex --hub $HubRoot
```

The check compares the release commit, workspace, SQLite status, stage assignments, native
validator, root binding, runner fingerprints and hook syntax. The candidate hook conversion
runs in memory and reports displaced entries. It does not install a runner or alter hooks.
A blocked check means no native dispatch. Do not clear tables or grant quota to fix a HOLD.
A successful static check still needs the native current-stage checks, a live research permit
where required, an authorized preview digest, a fresh quota grant and an original receipt.

| Responsibility | Project assignment |
|---|---|
| Architecture, implementation and fixes | Claude |
| First design review, test design and code review | Codex |
| Independent second design review, acceptance and risk review | Antigravity |

The owner retained this assignment. The release's native role validator differs on architecture,
first review, code review and acceptance. Wait for support for the approved roles. Before
activation, verify a supported transition between consecutive specs, deploy trusted external
runners with a protected operator, pin the research policy and preserve the Git feature step
before the mandatory Hub hooks. Verify both the external launcher and the Spec Kit integration.
The project's original Git extension remains active until then.

During bootstrap the local review relay supports setup branches, with the same read-only and
no-retry restrictions. A requirements review is separate from the native design stage. Keep
pending native approvals open. After integration use the review worksheet in the setup spec.
Never submit a second dispatch for an uncertain or stopped attempt.
