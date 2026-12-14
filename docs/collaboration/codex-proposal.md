# Codex proposal for shared development

2026-12-14 | Independent proposal | Awaiting owner decision

**Recommendation.** Give each feature one writer and one independent reviewer. Start with Claude
driving Spec 004 and Codex reviewing it. Reverse the roles on the next comparable feature once
Codex has demonstrated the workflow in a disposable checkout. Keep one branch and one PR per spec.

## 1. Starting point

### Verified in this checkout

| Evidence | Observation | Practical consequence |
| --- | --- | --- |
| Git status and history | On `setup-codex-collaboration`, HEAD `e656bb4` records PR #14 merging Spec 003. Git lists `.agents/`, `.codex/`, `AGENTS.md` and `docs/collaboration/` as untracked. | The last session note still anticipates the merge. Check Git before acting on a handoff. A fresh checkout of HEAD will miss the imported setup. |
| Instructions and skills | This session received the project guide and listed all 14 Spec Kit skills. Each corresponding directory under `.agents/skills/` has a `SKILL.md`. The imported guide's progress list ends at Spec 002. | Instruction delivery and skill discovery work here. Neither establishes that branch creation, template selection or the whole chain works. |
| Direct Python probes | `py -3.15 -B tools/check.py --list` returned seven local items and the develop PR session-log item. With empty JSON, `tools/reply_language.py --hook prompt` printed the reminder referencing `CLAUDE.md`. | The launcher, item listing and reminder function work when invoked directly. |
| Hook configuration | Parsed `.codex/hooks.json` and the hooks object in `.claude/settings.json` compare equal. All six events use `$CLAUDE_PROJECT_DIR`, absent in this PowerShell process. The only repository file under `.codex/` is `hooks.json`. | The settings file and output style claimed in `AGENTS.md` are missing. Claude's permission list, style selection and Godot MCP enablement are outside the copied hooks. No Godot MCP tools were exposed in this session. |
| Event consumers | The matchers name Claude tools such as Bash, Write and Edit. Here I have `exec_command` and `apply_patch`. The GDScript hook reads one `tool_input.file_path`. The language and session scripts expect Claude transcript records. Session end writes one `.dev/session/last_session.md` with a Claude resume command. | A multi-file patch cannot be represented by that single path alone. A successful script exit can mean missing input. Sharing the session file can overwrite another agent's handoff. |
| Git enforcement | Local `core.hooksPath` resolves to `tools/githooks`. Pre-commit invokes the shared check with tree information. Pre-push audits all refs before Git LFS. Post-checkout, post-commit and post-merge forward to LFS. | Both writers can use the same repository checks regardless of editor integration. |

**Limits of verification.** I inspected the tools and hook definitions and ran the read-only probes
above. I did not exercise automatic event delivery, run a feature skill, import Godot, run the full
suite, query live branch protection or test a push. A hook host could supply its own environment or
translate tool names. Treat those behaviors as unverified. The last log reports 305 GdUnit4 tests
passing for Spec 003, a historical result.

**Assumptions to test.** The owner can relay a short handoff between separate VS Code sessions.
Claude's existing workflow remains usable on this machine. Independent review catches enough errors
to justify the extra time. No performance ranking of the two agents is assumed.

## 2. Principles

- The owner decides gameplay, approves the summarized design before implementation, and authorizes
  publication steps. A review verdict conveys no Git permission.
- The constitution governs both agents. Spec Kit artifacts govern implementation. Keep the independent
  legacy design and the retrospective comparison for every spec, including fixes.
- One writer owns code, tests, generated files and documentation together. The reviewer returns
  evidence in chat. Neither agent needs the other's private transcript.
- Use Traditional Chinese with the owner and English in files, with the translation exception.
  Keep player text keyed, the owner's Chinese source intact and English source hashes current.

## 3. Division of work

| Stage | Writer, initially Claude | Reviewer, initially Codex | Owner |
| --- | --- | --- | --- |
| Specify | Start from updated develop, run `/speckit-specify`, identify pillars and acceptance scenarios. | Read the spec alone and propose counterexamples before seeing the plan. | Resolve gameplay choices. |
| Design | Draft independent `legacy-design.md` before reading a generated plan. Run `/speckit-plan`, compare against architecture and related specs, then `/speckit-tasks`. | Trace requirements to tests, challenge the Design Delta and compare the two designs. | Confirm the summarized design. |
| Analyze and implement | Run `/speckit-analyze`, resolve findings, then `/speckit-implement`. Demonstrate failing tests before changes, run checks after each phase and read failure logs. | Review the first playable slice and final diff. Inspect assertion changes, seeded replays, data validation, scene wiring and translations. | Playtest and decide any design changes. |
| Integrate | Update architecture, comparison and session log. On explicit request, commit, push and open the PR into develop. Merge on GitHub only when authorized and required checks pass, then fast-forward locally. | Recheck fixes against the reviewed revision and report remaining risks. | Decide unresolved trade-offs and authorize Git actions. |

For Spec 004, ask whether a player and an NPC can see each other across the same corner, what
remains visible after leaving a map, and whether targeting can reveal a hidden enemy. Agree expected
results first. The writer turns them into headless tests. The reviewer checks both rule and HUD paths.

**Handoff.** The writer pauses edits and sends branch, HEAD, dirty and untracked paths, task IDs,
design decisions, checks run with results, and one review question. For uncommitted work include
the staged and unstaged diffs plus new files in scope. The reviewer returns severity, file and line,
scenario, expected versus observed result and a suggested test. The writer resolves or records each
finding. Any intervening edit reopens review of the affected paths. Escalate unresolved rule conflicts
to the owner and stop after three failed rounds on one problem.

**Why this split.** Claude starts with the existing project integration. Codex can inspect artifacts
immediately while its automation is validated. Permanent assignment by subsystem would split changes
such as visibility across core, input and HUD. Separating test authorship from implementation would
add a handoff inside each test cycle. Two simultaneous writers could also race on feature selection,
Godot imports and check logs. Rotation tests whether either agent can deliver an entire feature.

## 4. Setup work needed in the repository

After the owner records the decision, use a tooling spec for changes. No setup change is part of
this proposal.

1. **Correct the guides.** Link both entry points to one shared workflow and the session log. Keep
   host-specific paths and tested capabilities separate. Compare both skill sets against the pinned
   templates and overrides. Verify one branch creator and disabled automatic commits in a scratch repo.
   Route any governance amendment through `/speckit-constitution` with owner approval.
2. **Verify each event before porting it.** Exercise start/resume, prompt, pre-tool, post-tool,
   stop and end in each host on Windows. Record event name, exit status and observable effect only.
   Test paths with spaces, missing fields and a patch touching two scripts. Use synthetic fixtures
   in `tools/tests/` and a real extension smoke test. Resolve the project root from validated host
   context. Share Python rules and isolate host-specific parsing. Document unsupported events.
3. **Provide explicit fallbacks.** Read Git status and the last handoff at start. Review reply
   language manually. Run `py -3.15 tools/check_gdscript.py --format` and `--lint` after edits,
   then `py -3.15 tools/check.py` after each phase. Use `tools/run_gdunit.py` for focused test
   cycles. Use headless Godot when MCP is unavailable. Keep session excerpts local and separate by
   agent and session. Only the writer appends Done, Status and Next to `docs/SESSION_LOG.md`.
4. **Retain one enforcement path.** Verify local Git setup, noreply identity and LFS per clone.
   Keep `tools/check_items.py` authoritative. Review `tools/assertion_report.py` separately.
   Check protection with `tools/github_protection.py --check` during setup. No automatic protection
   changes, extra server or duplicated CI matrix are needed.

## 5. Rollout and evaluation

1. **Dry run.** In a disposable checkout containing the proposed setup, have each agent locate the
   same feature, demonstrate a failing and passing test, identify a deliberately missing translation
   and recover a handoff. Confirm the Git hook rejects a failing check. Record automatic, manual or
   unavailable for every capability. Require a demonstrated fallback for each missing convenience.
2. **Pilot.** Use the first arrangement on Spec 004. Reverse roles for the next comparable spec only
   after Codex passes the dry run. Otherwise retain the first arrangement and fix the specific gap.
3. **Decide.** At each handoff record review minutes, accepted findings by severity, rework rounds,
   first CI result, defects found only in playtest and owner interventions. Compare with Spec 003
   where records exist. Mark missing measurements unknown. Two different features cannot establish
   which agent is faster.

Proposed acceptance criteria are zero unauthorized writes or publications, zero weakened checks,
all required checks green before merge, no unresolved blocking findings and a successful resume
without reconstructing decisions from chat. If review takes over one quarter of active work time
on both pilots, narrow routine review to design and final diff, retaining extra review for risky changes.

## 6. Risks with mitigations

| Risk | Mitigation |
| --- | --- |
| Green check covers the wrong files | Inspect staged, unstaged and untracked paths. Language and worktree audit include non-ignored untracked files. Pre-commit may decline to record a tree when files are left out. Recheck the exact PR revision in CI. |
| Reviewer changes the workspace | Keep review read-only. Godot import, formatter hooks and check runs can write files. Run independent reproductions in a separate disposable checkout of the same revision. |
| Both agents miss the same design error | Collect counterexamples before sharing implementation details. Require an automated regression for confirmed defects. |
| Stale guidance or silent hooks | Compare Git history with the log, rerun event probes after upgrades and use explicit checks on failure. Never assume language reminders guarantee compliant output. |
| Private material reaches the public repository | Share minimal task evidence. Exclude transcripts, credentials and personal addresses. Run the worktree audit before publication and retain the history audit and licence review. |

If a pilot violates ownership or publication boundaries, pause writes, inspect the diff with the
owner and return to one writer using the existing checks. Preserve uncommitted work.

## 7. Questions for the owner

1. Should Claude drive Spec 004 with Codex reviewing, followed by a role swap after the dry run?
2. Are design, first playable slice and final diff the right review points, or should any subsystem
   receive review after every phase?
3. Which editor conveniences must work automatically before Codex can write features? My proposed
   minimum is verified manual coverage plus functioning Git and CI checks.
4. Is the proposed 25% review-time threshold reasonable, and which outcome matters most if review
   takes longer but prevents playtest defects?
