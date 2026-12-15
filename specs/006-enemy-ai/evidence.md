# Spec 006 writer handoff

On 2026-12-15 the owner reassigned the remaining implementation to Codex. Claude
wrote T001-T044. Codex verified the handoff against the working tree, the
16 completed requirements checks and the SC-004 fixture. The active branch
is 006-enemy-ai. The existing design and assertion approvals in R13 stand.

Codex ran Godot 4.7.2 headless on the benchmark layout before editing core code.
Over 100 calls each, a player field averaged 2057 us and a radius-six wander
query averaged 2065 us. The writer can reproduce the workload locally and
run the project checks. Claude is the independent reviewer for the takeover.


After the change the same queries averaged 851 us and 101 us respectively.
All eight local checks passed, including 528 GdUnit4 cases. The SC-004 median
was 1745 us across 100 timed waits. The four changed assertions and two
renamed tests in the report match R13. No timing threshold changed.

## Replay verification after the second handoff

The revised model checks actions in world order on crossing and non-crossing turns.
The replay now also reports any action that fails to advance exactly one turn.
A temporary headless probe ran seed 7007 for 240 accepted turns with 48 crossings.
All original snapshots passed. Four separate changes to copies were rejected:

| Turn | Enemy ID | Injected error | Expected |
| --- | --- | --- | --- |
| 1 | 0 | Cleared wander target | (3, 1) |
| 1 | 1 | Stayed at (11, 1) | (10, 1) |
| 2 | 0 | One pause turn left | Two pause turns left |
| 96 | 0 | Moved to (2, 2) during crossing | (1, 2) |

The architecture now matches WorldEngine._enemies_act. These checks address the three
self-review findings. They do not constitute the independent review required by T053.

## T053 final review

On 2026-12-15 the owner authorized Codex to complete T053 by self-review for Spec 006 only.
The owner reported that Claude had no remaining usage allowance. The reason for the exception
was cost. The earlier Claude response lacked a valid findings table and remains unrecorded.
Codex contributed to the implementation, so this review provides no independent sign-off.
The normal review process remains in effect for future specs.

Scope: the uncommitted 006-enemy-ai changes based on d7e6e50. Codex checked the shortest-path
and radius rules, initiative and flight decisions, departure and arrival state, replay and reset,
behavior parsing, peaceful rendering and the turn-order documentation against the Spec 006 contracts.

| ID | Severity | Finding | Disposition and verification |
| --- | --- | --- | --- |
| C01 | Medium | Crossing turns skipped the rule check. | Accepted and resolved. The replay calls check_turn on every advanced turn, including 48 crossings. The altered crossing snapshot failed. |
| C02 | Medium | Wander steps and pauses lacked exact checks. | Accepted and resolved. The model replays the behavior generator and compares positions, goals and pauses. All three altered snapshots failed. |
| C03 | Low | Architecture described current-map-first execution. | Accepted and resolved. The documented world order matches WorldEngine._enemies_act and the replay model. |

No open findings from this self-review. The local check does not establish GitHub CI results.

## T056 signal cleanup self-review

The owner extended the Spec 006 cost exception to this test-only follow-up. Codex verified
that the same Callable stays connected throughout try_move and is disconnected before
assertions. An extra emission in a disposable copy failed the intended count assertion
(two instead of one). The original four assertions remain intact. Both the isolated suite
(16 cases, verbose) and the full run (528 cases) exited without the prior ObjectDB and
resource diagnostics. No open findings.
