# Research: Codex and Claude Collaboration

Facts checked on 2026-12-14 on the owner's machine (only `--help` / `--version` of the bundled CLIs, no network
call) and in the Codex documentation (hooks, AGENTS.md, skills, import, review; summarized in
[codex-proposal.md](../../docs/collaboration/codex-proposal.md) and
[codex-review-of-claude.md](../../docs/collaboration/codex-review-of-claude.md)).

| Fact | Source |
| --- | --- |
| Claude Code 2.1.346 ships `resources/native-binary/claude.exe` in its VS Code extension; `claude` is not on `PATH` | extension folder, `claude.exe --version` |
| `claude -p` runs non-interactively; flags `--output-format`, `--allowedTools`, `--disallowedTools`, `--resume`; bypass flags exist (`--dangerously-skip-permissions`) | `claude.exe --help` |
| The owner's Claude user settings use `permissions.defaultMode = "auto"`; the project allow list is short (no file writes) | `~/.claude/settings.json` (key only), `.claude/settings.json` |
| Codex CLI 0.177.4 ships as `bin/windows-x86_64/codex.exe` in the `openai.chatgpt` extension; not on `PATH` | extension folder, `codex.exe --version` |
| `codex exec` runs non-interactively: `-C <dir>`, `-s read-only / workspace-write / danger-full-access`, `-o <file>` (last message), `--json`, `exec review`, `--cloud`, `--dangerously-bypass-approvals-and-sandbox`, `--dangerously-bypass-hook-trust` | `codex.exe exec --help` |
| The owner's Codex config sets no sandbox or approval policy; the project is trusted | `~/.codex/config.toml` (keys only) |
| Read-only modes for review runs: `claude --permission-mode` accepts `plan` (choices `acceptEdits`, `auto`, `bypassPermissions`, `manual`, `dontAsk`, `plan`); `codex exec -s` accepts `read-only` | `claude.exe --help`, `codex.exe exec --help` (2026-12-14) |
| Codex hooks: project file `.codex/hooks.json`, events include SessionStart, UserPromptSubmit, PreToolUse, PostToolUse, Stop, SessionEnd; stdin JSON with `session_id`, `transcript_path` (nullable), `cwd`, `hook_event_name`, `tool_input`, `last_assistant_message` (Stop); block by exit 2 or `{"decision": "block"}`; `additionalContext`; each non-managed hook trusted by hash with `/hooks`; `commandWindows`; `SessionEnd` about 3 s; no project-dir variable, the examples use `git rev-parse --show-toplevel`; `Bash`, `Edit`, `Write` matcher aliases map to Codex tools; patches arrive as `tool_input.command` | Codex hooks reference |
| Codex reads `AGENTS.md` from the git root down, 32 KiB default budget; skills from `.agents/skills/` | Codex AGENTS.md and skills pages |

## R1. One rule book

**Decision**: `AGENTS.md` becomes the shared rule book, written for "the agent", with an "Agent specifics" section
holding a Claude Code part and a Codex part. `CLAUDE.md` keeps one include line `@AGENTS.md` (outside any code
block) plus only what Claude Code needs beyond it (its hooks file, output style, Godot MCP server). The constitution's
references to "CLAUDE.md" stay true through the include, so no amendment is needed; this is stated in the plan's
Constitution Check. Claude's behavior is verified in a fresh session before the old text leaves `CLAUDE.md` (R01).

**Rationale**: Codex reads `AGENTS.md` natively; Claude Code resolves `@` includes in `CLAUDE.md`. One editing
location ends the drift already seen.

**Alternatives**: generate `AGENTS.md` from `CLAUDE.md` with a tool (two files to review, generated text in the
repository); a third neutral file both include (Codex has no include syntax, so `AGENTS.md` would still need the
content); keep two hand-kept copies (drift).

## R2. The `agent-setup` check item (amended by R31, R32)

**Decision**: a new item `agent-setup` in `tools/check_items.py` (where `both`, required, changes `both`, so a
document-only change runs it) running `tools/agent_setup_check.py`, which fails when:
1. `CLAUDE.md` has no `@AGENTS.md` line outside code blocks;
2. an explicit relative Markdown link in `AGENTS.md` (resolved from its folder; code blocks, inline code and external
   links excluded) points to a missing file;
3. `AGENTS.md` exceeds 32,768 bytes;
4. `.claude/skills/` or `.agents/skills/` differs from the expected inventory (the 14 Spec Kit skill names, a
   constant in the tool, updated with a Spec Kit upgrade) or from each other in relative paths and bytes;
5. `.codex/hooks.json` does not parse, or names a tool script that does not exist;
6. `AGENTS.md` lacks a required section or fact (constants in the tool): the sections "Agent specifics" (with a
   Claude Code and a Codex part, the Codex part listing the manual fallbacks), "Collaboration" (roles, review points,
   role swap condition), "Commits" (the three writer trailers, `Writer: owner` included), "Stage handoff" and
   "Shared working rules" (six entries); and the facts of the SC-001 answer key: Traditional Chinese replies, English
   files, the `NNN-slug` branch rule with Spec Kit, the check command `py -3.15 tools/check.py`, commits only when
   the owner asks;
7. `specs/004-codex-collaboration/evidence.md`, when present, has a guard table missing an event and agent pair of
   R4, a capability outside `automatic` / `manual` / `unavailable` / `unverified`, a manual or unavailable pair
   without fallback, or, once its `Status:` line says `final`, an `unverified` pair or an empty dry-run result.

Rule 7 names this spec's evidence file only; a later spec that keeps such a file extends the rule to every feature
directory (recorded in the Decision Log of `legacy-design.md`).

Rules 6 and 7 turn the document requirements (FR-005, FR-012, FR-014, FR-016, SC-001 facts, SC-002, FR-019) into
automated checks (Constitution II); what they cannot show (an agent's answer in a fresh session, a real handoff)
stays manual evidence.

**Rationale**: FR-002, FR-003; one item, read by the check, the workflow and branch protection as every item is.
Making `ci/agent-setup` required needs `tools/github_protection.py --apply`, which only the owner runs.

**Alternatives**: one item per rule (more jobs, same signal); a check of every path in `AGENTS.md` (flags examples and
machine-local paths, Codex R02).

## R3. Codex hook commands (amended by R31)

**Decision**: every Codex hook runs one Python entry point, `tools/agent_hooks.py --agent codex --event <Event>`,
started by a bootstrap that finds the repository root with `git rev-parse --show-toplevel` from the hook's `cwd`
(`py -3.15 -c "..."`, no shell features), with the same text in `command` and `commandWindows`. Outside a repository
it prints the reason and exits 0 without editing anything. The first implementation task installs a probe hook that
only records event name, `cwd` and exit status, to settle which shell runs it and which fields arrive; the probe is
removed after the evidence is recorded.

**Rationale**: FR-006 (nested folders with spaces, linked worktrees); Codex has no project-dir variable.

**Alternatives**: `$CLAUDE_PROJECT_DIR` (absent under Codex); a relative `tools/...` path (breaks from a
subfolder); an absolute path (machine-local, cannot be committed).

## R4. Guard matrix (event x agent)

**Decision**: the enumerated pairs of FR-004 / SC-002, with the planned state; evidence is recorded in
`specs/004-codex-collaboration/evidence.md` during implementation.

| Event | Claude Code (today) | Codex (planned) |
| --- | --- | --- |
| SessionStart | handoff note, session excerpt, git status (automatic) | the same through `additionalContext` (automatic, after trust) |
| UserPromptSubmit | language reminder (automatic) | language reminder (automatic); both also mark the agent active (R13) |
| PreToolUse | command description language (automatic) | unavailable: Codex shell calls carry no description; manual (rule book) |
| PostToolUse | English text since the last step, nudge; GDScript format and lint (automatic) | GDScript format and lint from the patch payload (automatic); text report unavailable (transcript format unstable), manual |
| Stop | language send-back from the transcript (automatic) | language send-back from `last_assistant_message` (automatic); both also mark idle and dispatch the handoff (R11) |
| SessionEnd | session excerpt (automatic) | per-agent record within 3 s without transcript (automatic: git status and time only); excerpt unavailable |

A pair is "automatic" only with evidence from the real event; until then it is "unverified" (a working state, never a
final one).

## R5. GDScript guard for several files

**Decision**: `tools/gdscript_hook.py` gains a payload reader: Claude `Write` / `Edit` / `MultiEdit` give
`tool_input.file_path`; a Codex patch gives `tool_input.command` with `*** Add File:`, `*** Update File:`,
`*** Delete File:` and `*** Move to:` headers. The guard collects the final paths of added, updated and moved files,
removes duplicates, skips deleted files, `addons/` and anything outside the repository, then formats and lints each
file independently and reports every failure. It runs `gdformat` itself, so its own formatting raises no tool event
and cannot loop.

**Rationale**: FR-007, SC-003, G04, G05.

## R6. Reply language for Codex (amended by R31)

**Decision**: `tools/reply_language.py` gains a Codex Stop reader using `last_assistant_message`; the per-session
state file of today (`.dev/hooks/<session_id>.json`) records the send-back, so a turn is sent back at most once; no
text means pass without counting it as checked. The prose judgment is shared; only the input reading differs.

**Rationale**: FR-008, G06; the transcript is documented as unstable and may be null.

## R7. Session files per agent (amended by R31)

**Decision**: `tools/session_hooks.py` writes `.dev/session/<agent>/<session_id>.md` and a pointer
`.dev/session/<agent>/last.md`; the write goes to a temporary file renamed at the end, so a stopped write keeps the
previous complete file. SessionStart shows the last session of each agent plus the last section of
`docs/SESSION_LOG.md`.

**Rationale**: FR-009, G07.

## R8. Review files and snapshots (amended by R29)

**Decision**: review rounds are `.dev/reviews/<branch>-<n>.md` (reviewer) and `<branch>-<n>-response.md` (writer),
in the table format of [contracts/review-files.md](contracts/review-files.md). The header names the snapshot:
branch, HEAD and a snapshot id, the SHA-256 over HEAD, the staged and unstaged diff and the bytes of every untracked
file git does not ignore (`tools/handoff.py snapshot`; the whole working tree, so the check record of R11 and the
review-run comparison of R10 see a new file anywhere). The review scope only selects what is reviewed. A reproduction
that writes files uses `tools/handoff.py review-copy`, which adds a `git worktree` at HEAD under `.dev/worktrees/`
and copies the staged, unstaged and untracked (not ignored) files into it; the copy is removed after the review. A
writer edit changes the snapshot id; the dispatcher then reopens review of
the touched paths: `dispatch` compares the paths of the reviewed snapshot with the current one and creates a
review transition limited to the changed paths in scope. An automatically started review runs read-only (R10), so its
reproductions that write files are deferred to the owner or the writer's response stage, run in a `review-copy`.

**Rationale**: FR-010, FR-011, R04, R05; a plain worktree at HEAD misses untracked work (as on this branch).

## R9. Writer trailer and the commit-message check (amended by R30)

**Decision**: a new git hook `tools/githooks/commit-msg` runs `tools/commit_trailer.py <message file>`. Valid writer
trailers, exactly one per message:
- `Co-Authored-By: Claude <model name> <noreply@anthropic.com>`
- `Co-Authored-By: Codex <noreply@openai.com>`
- `Writer: owner` (a commit the owner wrote; approved by the owner 2026-12-14, with a reminder in the refusal text and
  the rule book)

Merge commits (git provides `MERGE_HEAD`) are exempt, since GitHub and `git merge` write their own messages. A refusal
names the line to add. `tools/setup_git.ps1` already points `core.hooksPath` at `tools/githooks/`, so the hook is
active in every set-up clone. The author address check of the publish audit is unchanged.

**Rationale**: FR-012, SC-009, owner decision R09.

**Alternatives**: a check of commit messages in `pre-push` (refuses late, after several commits); a GitHub job
(public, after the push).

## R10. Starting the next agent (amended by R23, R24, R27)

*Superseded in part: the command lines and permissions are those of R24 (Claude `acceptEdits` with an allow list for
writers, plan mode for reviewers; not the owner's `auto` mode), the run goes through the wrapper of R27, and the
configuration lives in the control state of R23.*

**Decision**: `tools/handoff.py` starts the next agent as a local background process with the CLI its VS Code
extension ships (the newest extension folder; a path in `config.json` of the control state (R23) overrides it), in the
repository
root, with the environment variable `FRED_HANDOFF=<transition id>`:

- Claude: `claude.exe -p <prompt> --output-format json --disallowedTools "Bash(git commit:*)" "Bash(git push:*)"
  "Bash(gh:*)"`. No permission flag: the owner's own settings (user `defaultMode` and the project allow list) apply
  unchanged; the disallowed tools only narrow them.
- Codex: `codex.exe exec -C <root> -s workspace-write -o .dev/handoff/<id>/last.md --json <prompt>`: the sandbox of a
  trusted project, no network; no `--cloud`, no bypass flag, no hook-trust bypass.
- The git hooks refuse `commit`, `commit-msg` and `push` while `FRED_HANDOFF` is set, so a gate cannot be crossed even
  if an agent ignores its instructions (FR-021).
- Review stages (expectations, design-review, final-review) run read-only (FR-011): Claude with
  `--permission-mode plan` in place of its default mode, Codex with `-s read-only` in place of `workspace-write`. The
  run's last message (Claude's JSON `result`, Codex's `-o` file) is the review; `tools/handoff.py` writes it to
  `.dev/reviews/<branch>-<n>.md`. After any review run the writer's snapshot is computed again; if it changed, the
  transition is `failed` and the owner is told. Both settings only narrow the owner's permissions.

The prompt is built from the transition record: rule book reference, stage, artifacts, the question, and the closing
instruction (`handoff.py complete` or `handoff.py gate`). Each start uses the owner's existing sign-in on this machine
and counts against the owner's plans; this is presented to the owner for confirmation in the plan.

**Rationale**: FR-020, FR-022. Both CLIs are already installed with the extensions; no new service, key or
connection beyond the agents the owner already uses.

**Alternatives**: typing into the owner's open chat panels (no supported interface for Codex; would inject into a
conversation the owner is using, FR-023); a notification-only queue (the owner still starts each stage, FR-020 not
met); cloud agents (`--cloud`, forbidden by FR-022).

## R11. When a stage is complete (amended by R25)

**Decision**: the agent ends a stage by running `py -3.15 tools/handoff.py complete --stage <stage> --artifact
<path>...`, which records the completion with the current snapshot id. The Stop handler of `tools/agent_hooks.py`
dispatches only if, in this turn: a completion was recorded, every artifact exists and matches its stage contract,
the snapshot id is unchanged since the completion, no check failed in the turn, and the language judgment does not send
the turn back. "No check failed" is decided at `complete`: for a writer stage that changes files (plan, response,
implement), `complete` itself runs `py -3.15 tools/check.py` and records its exit status with the snapshot id in
`checks.jsonl` of the control state (R23); a failed run refuses the completion and names the log. Dispatch accepts the
completion only when the recorded snapshot id equals the current one, so an edit after the check needs a new `complete`.
The record of `tools/check.py` itself (`.dev/checks/<tree>.tsv`) is not used: it is written only when the working tree
equals the index without untracked files, which uncommitted stage work rarely is. Review stages change no tracked
file and need no check. A stage that needs the owner ends with
`handoff.py gate --gate <kind> --reason <text>`.

**Rationale**: FR-020, C03; the end of a turn alone is ambiguous.

## R12. Stages and gates (amended by R23, R26)

*Superseded in part: `approve` releases design, control-change, round-limit and commit-type gates only, never a
permission gate (R26); owner-only commands also refuse under an agent process (R23).*

**Decision**: the stage graph of [contracts/handoff.md](contracts/handoff.md): writer specify -> reviewer
expectations -> writer plan, tasks, analyze -> reviewer design review -> writer response (rounds) -> **gate: owner
confirms design** -> writer implement (per phase) -> reviewer final review -> writer response -> **gate: owner asks
for commit, push, pull request, merge** (each separately). A gate is released only by the owner running
`py -3.15 tools/handoff.py approve <gate id>` in a terminal: the command refuses without an interactive console, refuses
while `FRED_HANDOFF` is set, and asks the owner to type the gate id. A material design change (the snapshot of the
confirmed design documents changes) reopens the design gate.

**Rationale**: FR-021, FR-022, C04, C05: an agent cannot release a gate by writing text or running a command in a
tool call.

## R13. Busy, idle and the lock (amended by R23, R27)

*Superseded in part: activity is per session and the run lock is held by the run wrapper until its child exits (R27);
the records live in the control state (R23).*

**Decision**: each agent's UserPromptSubmit hook writes `agents/<agent>/<session id>.json` of the control state (R23,
R27) with `active`, session id
and time; Stop and SessionEnd write `idle`. A record older than 2 hours counts as unknown, which keeps a handoff
pending and tells the owner. A headless run holds the run lock of the control state (R23, R27) (created exclusively,
with its process id).
Dispatch is event driven: a pending handoff is tried again at the next Stop or SessionEnd of the busy agent and at
every SessionStart; there is no background service.

**Rationale**: FR-023, C08.

## R14. Exactly once (amended by R27, R29)

**Decision**: a transition id is the SHA-256 of spec, stage, round and snapshot id. `log.jsonl` of the control state
(R23) records
`pending`, `started`, `acknowledged`, `gate`, `completed`, `failed`. A start counts after the started agent's
SessionStart hook, seeing `FRED_HANDOFF`, records `acknowledged`; an id already started or acknowledged is never
started again; a start without acknowledgement after 10 minutes is `failed` and goes to the owner.

**Rationale**: FR-025, FR-026, C09, C12.

## R15. Round limit per issue (amended by R28; amended by R81)

**Decision**: `handoff.py` reads the finding ids of the review files and the dispositions of the response files of a
stage; a round of an id is a reviewer entry and a writer response that is `Rejected` or `Disputed`. After a
response with any `Rejected` or `Disputed` id, the next reviewer round starts; the reviewer re-raises such an id (one
more round) or leaves it out (closed, the writer's position stands); `Accepted` and `Withdrawn` close an id. Before
dispatching a fourth reviewer round in which an id is still open after three, the chain stops at a `round-limit` gate
naming the id and both files.

**Rationale**: FR-024, C11, SC-008.

## R16. Telling the owner (amended by R27)

*Superseded in part: "started" is told at acknowledgement, and a failed start returning to pending is told too (R27).*

**Decision**: every state change is a line in `log.jsonl` of the control state (R23); starts, gates and failures also
raise a
Windows notification (PowerShell with the built-in WinRT toast API, no module); the next UserPromptSubmit or
SessionStart in any open session adds a one-line summary. `py -3.15 tools/handoff.py status` prints the current
stage, whose turn it is, pending handoffs, gates and the last event of each Codex and Claude hook. A VS Code task runs
it. A status-bar display is not built (the owner may add a third-party extension).

**Rationale**: FR-020 ("the owner is told"), FR-025, FR-005 (status visible without the guard), G02.

## R17. The on and off setting (amended by R23, R27)

*Superseded in part: the setting lives in the control state (R23); `on`, `off` and `roles` change the configuration
generation, which makes older pending transitions stale (R27).*

**Decision**: `config.json` of the control state (R23) with `enabled` (default false). `handoff.py off` works from
anywhere;
`handoff.py on` follows the rules of `approve` (owner, interactive console). At dispatch the setting is read again;
turning it on revalidates the snapshot and gates of every pending handoff and drops obsolete ones to `stale`.

**Rationale**: FR-025, C10.

## R18. Renumbering (amended by R30)

**Decision**: one mapping by topic: Field of view 004 -> 005, Enemy AI 005 -> 006, Data layer 006 -> 007, Inventory
007 -> 008, Respawn 008 -> 009, Procedural maps 009 -> 010, Survival 010 -> 011, Base building 011 -> 012, Quests 012
-> 013, Save and load 013 -> 014, UI / HUD 014 -> 015. Applied to `TODO.md`, `AGENTS.md` / `CLAUDE.md`,
`docs/ENV-CHECK.md`, `docs/TOOLS.md`, `specs/architecture.md`. Dated history (`docs/SESSION_LOG.md`, the
collaboration proposals, Specs 001-003 documents) is kept; `docs/collaboration/README.md` notes that "Spec 004" in the
proposals meant field of view. `tools/tests/test_roadmap_numbers.py` reads the five renumbered documents and fails
when a future spec named with a topic of the mapping carries another number, or one number names two topics.

**Rationale**: FR-015, R08.

## R19. Shared working rules (owner approval, FR-016)

**Decision**: candidates from Claude's private notes, rewritten without personal details; each is added only after
the owner approves the exact wording:
1. File work needs no confirmation; ask first for the system root, keys and secrets, external connections and
   security settings.
2. Run the Spec Kit skills even when the owner only says "continue", and name the next skill at every step.
3. GitHub work goes through `gh pr ...`, not `gh api`.
4. Chinese samples in test files are produced by a script from code points, then the language check runs (typing a
   `\u` escape in an editing tool may store the real character).
5. Messages to the owner, including the short ones between tool calls, are Traditional Chinese from the start; a text
   with kana is Japanese even when it has kanji.
6. In Chinese, prefer natural wording over literal translations of English idioms.

Not proposed: notes about Claude-only behavior. The owner approved all six wordings on 2026-12-14.

## R20. Codex readiness without the guard (amended by R31)

**Decision**: every Codex hook entry writes `.dev/hooks/codex/<event>.last` (time only) before doing its work.
`handoff.py status` reports, per event, the last time seen since `.codex/hooks.json` last changed; no record means
"not active (untrusted or not fired)", shown with the manual fallback.

**Rationale**: FR-005, G02: an untrusted guard cannot report itself.

## R21. Handoff note fields (amended by R30)

**Decision**: `tools/check_session_log.py` (the `session-log` item, pull requests into `develop`) also requires the
section the branch adds to `docs/SESSION_LOG.md` to contain a `Writer:` line, a `Reviewer:` line (`none` allowed for
a change without a reviewer) and a `Findings:` line (finding ids with dispositions, or `none`).

**Rationale**: FR-013 and SC-006 become checkable without a person (Constitution II); the item only gets stricter
(Constitution III). Older sections are not checked.

**Alternatives**: a check inside `agent-setup` (runs on every commit, but the note is written last, so it would fail
during the whole implementation).

## R22. Telling the owner, tested

**Decision**: the notification of R16 goes through one function of `tools/handoff.py` that the tests replace with a
fake; the tests assert one call per start, gate, failure, stale and round-limit, and that a failing notification
never changes a transition's state. Hooks and dispatch are timed in the tests against the plan's budgets (2 s per
hook, 1 s added by dispatch) with fake CLIs.

**Rationale**: FR-020, plan Performance Goals.

## Design review round 2 (Codex, 2026-12-14)

R23-R33 answer the design review of round 2 (`.dev/reviews/004-codex-collaboration-2.md`, response in
`-2-response.md`, ids in brackets). Where they change an earlier section, they win; the earlier text names them.

## R23. Threat model and control state (amended by R34, R35)

**Decision** (owner decision 2026-12-14, defense in depth): the agents are assumed cooperative but fallible and open
to instructions injected through files they read. Hard limits are used where the host or the operating system gives
them; everything else is detection and gates. A deliberately malicious agent running under the owner's Windows
account cannot be stopped completely on this machine; the rule book says so, and GitHub branch protection stays the
final barrier for `develop` and `main`.

- **Control state outside the checkout** [D01]: configuration, roles, gates, approvals, transitions, the log, check
  records, activity records and the locks live in `%LOCALAPPDATA%\Fredsstationen\handoff\<repository id>\` (the
  repository id is a SHA-256 of the absolute root path; never under `%TEMP%`, which the Codex sandbox may write). The
  checkout keeps only ignored output: `.dev/reviews/`, `.dev/handoff/<id>/` run output, `.dev/hooks/codex/`.
  An automatic Codex run cannot write there (sandbox = workspace); an automatic Claude run cannot either (R24: edits
  only inside the working directory, no shell write commands).
- **Control files** [D01, C07]: `tools/handoff.py`, `tools/agent_hooks.py`, `tools/githooks/*`,
  `.claude/settings.json`, `.codex/hooks.json`. Their SHA-256 values are recorded in the control state when the owner
  runs `on` or `approve`; dispatch stops at a `control-change` gate when any differs. A spec that changes them (this
  one) therefore needs an owner `approve` after each such change before automatic work continues.
- **Owner-only commands** (`on`, `roles`, `approve`, `cli`) [D01]: as before an interactive console, no run marker and
  the typed id; in addition they refuse when `claude.exe` or `codex.exe` is among the ancestors of the process (read
  through PowerShell CIM `Win32_Process`). `off` stays open to anyone.

**Alternatives**: a separate Windows account or container for automatic runs (strongest; rejected by the owner as too
heavy); automatic review stages only (rejected: the writer side would still need the owner's relay).

## R24. Run permissions and the start checks (amended by R36; writer runs withdrawn by R71, R72)

**Decision** [C06, C07, D02; owner decision 2026-12-14 amending plan decision 2]:
- Claude writer run: `claude.exe -p <prompt> --output-format json --permission-mode acceptEdits --strict-mcp-config
  --allowedTools <list> --disallowedTools <list>`. Allowed: `Read`, `Grep`, `Glob`, `Edit`, `Write`, `MultiEdit`,
  and `Bash` only for `py -3.15 tools/check.py`, `py -3.15 tools/run_gdunit.py`, `py -3.15 tools/check_gdscript.py`,
  `py -3.15 -m unittest`, `py -3.15 tools/handoff.py complete` / `gate`, `git status`, `git diff`, `git log`,
  `git show`, and the Godot headless import. Disallowed: `WebFetch`, `WebSearch`, `Bash(git commit:*)`,
  `Bash(git push:*)`, `Bash(git add:*)`, `Bash(gh:*)`, every MCP tool (`--strict-mcp-config` with no server). A tool
  outside the list is refused by `-p` and ends the stage at a permission gate.
- Claude review run: the same with `--permission-mode plan`, without `Edit`, `Write`, `MultiEdit` and the check
  commands.
- Codex writer run: `codex.exe exec -C <root> -s workspace-write -o <file> --json`; Codex review run: `-s read-only`.
  No `--cloud`, no bypass, no hook-trust bypass. Network is off in both sandboxes per the Codex documentation; the
  probe (T006) also records whether `.git` is writable in `workspace-write`, and if it is, git commits by Codex are
  stopped only by the run-marker hooks (stated in the rule book).
- Start checks (all must hold, else pending and the owner is told): the CLI path lies inside the newest extension
  folder of the expected publisher (`anthropic.claude-code-*`, `openai.chatgpt-*`) or equals an override the owner set
  with `cli`; its `--version` is recorded; `git rev-parse --show-toplevel` equals the root and the branch equals the
  transition's; the role comes from the control state; the control files match (R23); the command line contains no
  bypass, cloud or `bypassPermissions` value.
- Hooks under a review run write only to the control state and `.dev/hooks/` [D02].

## R25. Completion validity (amended by R37)

**Decision** [C03, D03, D06]:
- `UserPromptSubmit` gives each session a turn counter (control state, per session). `complete` records agent,
  session, turn, stage, artifacts and the snapshot.
- One Stop handler per agent (`tools/agent_hooks.py --event Stop`; Claude's existing direct call of
  `reply_language.py` moves behind it with the same behavior, FR-018) judges the language first; only when the turn
  passes and the final message does not end with a question mark (`?` or the full-width form) does it dispatch a
  completion of this session and turn. SessionEnd dispatches only completions whose Stop verdict was recorded as
  passed.
- `complete` accepts only the expected next stage of the transition the caller owns (the run marker's transition, or
  in an interactive session the open transition assigned to that agent), on that transition's branch; `implement`
  also needs a design approval whose digest equals the current design digest (R26). Anything else is refused before
  the check runs.
- Writer stages are specify, plan, response and implement. `complete` runs `tools/check.py` holding only `complete.lock`
  (one `complete` at a time; the state lock is taken only for the short record writes, so `off`, `status` and dispatch
  never wait for a check) and records data-model.md `CheckRecord` with the completion id and the snapshots before and
  after the check; the record counts only when both equal the current snapshot and the exit status is 0.

## R26. Gate identity (amended by R38, R39)

**Decision** [C04, C05]:
- The design digest is the SHA-256 over the design documents of the feature directory (spec, plan, research,
  data model, contracts, quickstart, tasks, legacy design, format comparison). The design gate records the digest
  when the review rounds end; `approve` prints it and records the approval with it. An implement dispatch needs an
  approval whose digest equals the current digest; a design change before or after approval reopens the gate;
  code-only edits leave it unchanged.
- A `permission` gate is never released by `approve`. It closes only when the owner continues that stage in an
  interactive session of the agent (no run marker) and that session ends the stage with `complete` or `gate`. A run
  whose JSON output reports a refused tool (Claude `permission_denials`, Codex a refused or failed sandbox command),
  or that ends without `complete` or `gate`, ends at a permission gate or fails; it never continues.
  The exact form of both denial signals is not verified yet: the probe (T006) and the dry run record it in
  `evidence.md`; until then the rule "ended without `complete` or `gate`" is the guaranteed fallback.

## R27. Runs, locks and recovery (amended by R40)

**Decision** [C08, C09, C10, C12, D04, D05, D17]:
- Activity is per session (`agents/<agent>/<session id>.json` in the control state); an agent is idle only when none
  of its sessions is active and none is `unknown` (older than 2 hours keeps work pending and tells the owner).
- One state lock (`state.lock`, exclusive create with process id and time; a lock whose process is gone is removed
  with a log line) guards every read-modify-write of transitions, logs, check records and configuration. The state
  is written before its log line; on start the tool reconciles a transition whose last log line disagrees.
- Dispatch, under the lock: read the setting and the configuration generation again, create the exclusive claim
  `transitions/<id>.claim`, then spawn `py -3.15 tools/handoff.py run <id>` detached. The run wrapper starts the agent
  CLI, records `launched`, waits for the child to exit, and then: for a review run validates the final message
  (one Chinese status line, the review table in a fenced `text` block), writes the review file (R29) and records the
  completion; for every run records `failed` when it exited without acknowledgement or completion; releases the run
  lock and dispatches pending work. An acknowledgement is the run's SessionStart under the marker.
- States: `pending -> claimed -> launched -> acknowledged -> completed`, plus `gate`, `failed`, `stale`. A failure
  before acknowledgement (missing CLI, version, untrusted guards, login, quota) returns to `pending` and is notified;
  after it, `failed`. The owner is told "started" only at `acknowledged`. A transition records the configuration
  generation; `on`, `off` and `roles` change the generation, so older pending transitions become `stale`.
- No acknowledgement within 10 minutes: the wrapper marks `failed` and notifies; `status` and every hook event also
  evaluate the timeout lazily.

## R28. Rounds in every review stage (amended by R38; amended by R81)

**Decision** [C11]: the open/closed rule of R15 applies to design and final review alike. An id that reaches three
rounds is escalated alone: its finding row and the writer's reason are copied to `.dev/handoff/<id>/positions.md`
(local), it leaves further rounds, and the other open ids continue. When no id is open the stage ends at one gate
(`design` or `commit`) that lists the escalated ids; with escalated ids the gate kind is `round-limit`.

## R29. Snapshots and review files, exact (amended by R41)

**Decision** [R04, R05, D07, D16]:
- Snapshot: HEAD, `git ls-files -s` (staged blob ids, so partial staging, staged deletions and binaries are exact),
  and a manifest of the working tree (path and SHA-256 of every tracked or untracked file git does not ignore, plus
  deleted tracked paths). The manifest is stored in the control state; the id is the SHA-256 of all three; changed
  paths are derived from two manifests. The review copy reproduces the working tree, deletions included; staged-only
  versions are not reproduced (what runs is the working tree), which the review header states.
- Review files: `.dev/reviews/<branch>-<stage>-<n>.md` and `-response.md`; written by the tool only inside
  `.dev/reviews/`, after `git check-ignore` confirms the path is ignored, never over an existing file. The two
  bootstrap files are renamed locally to `...-expectations-1` and `...-design-review-1` when the tool arrives.
  Transition ids include the implement phase and an attempt counter.

## R30. Repository checks, extended (amended by R42, R44)

**Decision** [R06, R08, R09, D09, D10]:
- `tools/publish_audit.py`: `noreply@openai.com` joins `ALLOWED_EMAILS` (Codex's trailer address; owner decision
  2026-12-14), contents only, never accepted as an author or committer address.
- `tools/commit_trailer.py`: refuses duplicate identical trailers; when the control state names the current spec's
  writer, the trailer must name that writer or `Writer: owner`; the author address read through
  `git var GIT_AUTHOR_IDENT` must be a GitHub noreply address. Merge commits stay exempt (FR-012 says so).
- `tools/check_session_log.py` (R21, exact): every `## ` section added by the branch (absent at the merge base) must
  contain `Writer:`, `Reviewer:` and `Findings:`; `Findings:` is `none` or a list of `<id> <Accepted|Rejected|
  Disputed|Withdrawn|Escalated> (<reason of at most 100 characters>)`; edits of existing sections are not checked.
  The existing passing fixture with a bare section becomes a refused case and a complete fixture is added (stricter
  only, Constitution III).
- `tools/tests/test_roadmap_numbers.py` (R18, exact): an inventory of all eleven topics with their aliases; each must
  appear in `TODO.md` with its new number; the five documents may not use a number above 015 or an old number with its
  topic; dated history files are excluded by name.

## R31. Guards, exact (amended by R43)

**Decision** [G01-G07, R07, D14, D18]:
- Bootstrap: outside git it prints the reason to stderr and exits 0; it exits with the handler's return value. Tests
  run the literal command string of `.codex/hooks.json`.
- The probe (T006) records sanitized facts only: shell, quoting, field names and types per event, patch headers of an
  add, an update with move and a delete in a nested folder (paths replaced), whether `/hooks` exists in the extension,
  whether `.git` is writable under `workspace-write`, and the effect of the Windows command override.
- Heartbeat: start and result (`ok` / `error`) per event. "Trusted" is shown as confirmed only after a successful
  heartbeat later than the last change of `.codex/hooks.json`; otherwise unknown. Codex as a handoff target needs a
  confirmed SessionStart.
- GDScript guard: invocation counts tested with a formatter echo and a shell edit; scripts created by shell commands
  are caught by the `gdformat` check item, as the rule book states.
- Codex Stop: `stop_hook_active` true is the retry of the same turn (pass), false a new turn (judged).
- SessionEnd: explicit timeout 3 s in `.codex/hooks.json`; the combined time including dispatch tested; Claude's
  `.dev/session/last_session.md` stays as it is, the per-agent records are added; concurrent exits tested.
- SessionStart shows the own agent's last record; of the other agent only time, branch and last stage [D14].
- `evidence.md`: required from Phase 1; one row per event, agent and guard function; duplicate rows, blank evidence
  and a Codex row without trust refused; Claude rows carry observed evidence too; readiness lines (`reviewer
  readiness: shown | not shown`, `writer readiness: demonstrated | not demonstrated`) must agree with the observed
  transitions listed in the file (R2 rule 7).
- The hooks contract lists the output JSON per event from the Codex hooks reference; tests validate the shapes.

## R32. Rule book integrity and real-service verification (amended by R44, R45)

**Decision** [R01, R10, D11]:
- Rule 6 also fails when `CLAUDE.md` has a heading outside the allowed list (`Claude Code hooks`, `Output style`,
  `Godot MCP server`) and when one of the six shared working rules differs from its approved wording (SHA-256
  constants with the approval date; a new wording needs the owner's approval before the constant changes).
- `tools/agent_answers.py` (owner-run, not a check item: it starts both bundled CLIs read-only and uses the owner's
  plans): asks the five SC-001 questions and a resume question (SC-006) and scores the replies against the answer key
  and the handoff note's Next; it records verdicts only. `tools/handoff.py verify-dry-run` checks the logged sequence
  of SC-007 (two acknowledged automatic starts, one in each direction). Both have negative tests with fakes.

## R33. Task order and the dry run (amended by R45)

**Decision** [C01, C02, C13, D08, D12, D13]: the probe script and its test come before the probe configuration;
T021 writes every required `AGENTS.md` section with its decided content; the `AGENTS.md` chain and the
`test_handoff.py` tasks run in sequence; every owner interaction is marked Owner, including the manual bootstrap
relay and any scratch commit of the quickstart; a gate coverage fixture and meta-test cover every gate category; the
real handoff is shown on the final review of this spec (last implement phase -> final-review -> response, then the
commit gate); the final phase runs documents, the final review and response (the dry run), the handoff note, the
answer and resume verification (scored against the note's Next), evidence final, checks, reminder. The bootstrap
rounds of Spec 004 already held (expectations, design review) need no further manual round.

## Design review round 3 (Codex, 2026-12-14)

R34-R45 answer the design re-review (`.dev/reviews/004-codex-collaboration-3.md`, response in `-3-response.md`, ids
in brackets). After three review rounds the writer reported the open problems to the owner (Constitution workflow
rule); the owner chose to keep fully automatic handoff in both directions and harden it (owner decision 2026-12-14).
Where R34-R45 change an earlier section, they win; the earlier heading names them.

## R34. Pinned controller and control approval (amended by R48; withdrawn by R71)

**Decision** [E01, E02, E08]:
- **Pinned controller**: the owner-only command `approve-control` copies the control files into
  `<control state>/controller/` and records their SHA-256 values (data-model.md `ControlBaseline`). Every hook entry
  runs through the bootstrap (contracts/agent-hooks.md), which executes `controller/agent_hooks.py` when it exists and
  the checkout's `tools/agent_hooks.py` only while no baseline exists (handoff impossible then: `on` needs a
  baseline). Commands that change handoff records (`complete`, `gate`, `dispatch`, `run`, `ack`, the activity
  records) run only from the pinned copy; the checkout's `tools/handoff.py` forwards to it and refuses when no
  baseline exists, except for `status`, `snapshot`, `review-copy`, `note-findings`, `verify-note`,
  `verify-dry-run`, `off` and the owner-only commands (none of these changes a handoff record).
- **Order**: every entry of the pinned controller first compares the checkout's control files with the baseline,
  before it runs a check, a guard or any other code of the checkout. On a difference it records a `control-change`
  gate listing the changed paths and stops; no automatic start happens until the owner approves.
- **Inventory** (the control files): `tools/handoff.py`, `tools/agent_hooks.py`, every module of `tools/` they import
  (found by a test that walks their imports: `reply_language.py`, `session_hooks.py`, `gdscript_hook.py`, `check.py`,
  `check_items.py` and whatever the walk finds), `tools/githooks/*`, `.claude/settings.json`, `.codex/hooks.json`,
  `.codex/config.toml` when present. The check code is included because it decides whether a completion counts.
- **Separate decision**: only `approve-control` changes the baseline. It lists every changed path with old and new
  hash and needs the typed word `control`. `on` and `approve` never touch the baseline. `on` refuses without a
  baseline or while the checkout differs from it.
- **Lifecycle**: while handoff is off nothing is compared or gated; the first `approve-control` creates the baseline;
  an enabled installation detects every later change at the next entry. During this spec the owner runs
  `approve-control` once before `on` (T080) and again after any control change found later.
- Residual risk (R23): a deliberately malicious agent can still change the hook configuration so that the pinned
  copy is never called. The rule book states this; the pinned copy stops accidental and injected changes, which is
  the chosen threat model.

## R35. Owner identity (amended by R56; amended by R74)

**Decision** [E03, C05]: an owner-only command (`on`, `roles`, `cli`, `approve`, `approve-control`, `start`,
`resolve`, `forget-session`, `verify-permissions`) runs only when all of these hold, and refuses on any doubt:
1. stdin is an interactive console (`GetConsoleMode` on the stdin handle succeeds);
2. `FRED_HANDOFF` is not set;
3. the ancestor chain is read completely through CIM `Win32_Process`, with every parent created before its child
   (creation times compared, which detects a reused process id), up to `explorer.exe`, `services.exe` or a process
   without a parent; no ancestor is `claude.exe` or `codex.exe`. A CIM failure, a missing parent or a time
   inconsistency means "inconclusive", and inconclusive refuses ("run this in a VS Code terminal or a console");
4. the owner types the confirmation the command asks for (the gate id, `on`, `control`).

Tests cover an ordinary integrated terminal chain, an agent child, a missing parent, a reused process id and an
unavailable CIM, each through a faked process table.

## R36. Effective run permissions (amended by R46, R47, R48; writer parts withdrawn by R71)

**Decision** [C06, C07, D01, D02, E04, E05]:
- **Generated settings**: the pinned controller writes the run's settings outside the checkout
  (`<control state>/run-settings/`). Claude runs use `--setting-sources` with no source and `--settings <file>`;
  the file holds the hook entries of `.claude/settings.json`, `permissions.allow` with exactly the run's list,
  `permissions.deny` with `Edit`, `Write`, `MultiEdit`, `NotebookEdit` (review runs), `WebFetch`, `WebSearch` and
  the publication commands. Together with `--strict-mcp-config` (no server) no project or user grant applies. Codex
  runs add `-c sandbox_workspace_write.writable_roots=[]`, `-c sandbox_workspace_write.network_access=false` and
  `-c mcp_servers={}`, and no web search. The flags are taken from the help texts recorded at T006; when one is
  missing in the installed CLI, automatic runs of that agent are refused (start check) and the owner relays by hand.
- **Allow lists** (writer runs): the R24 list plus `python .specify/scripts/python/*` (the Spec Kit setup and
  prerequisite scripts), the launcher `<control state>\bin\fredhandoff.cmd` with
  `snapshot|review-copy|complete|gate|note-findings|verify-note|status|verify-dry-run` (R48),
  `git rev-parse`, `git branch --show-current`. A test reads the skill files of the automatic writer stages (plan,
  response, implement) and checks that every command they name matches the list. `specify` is never automatic: it
  creates a branch, which no automatic run may do; the owner starts it.
- **Verification per version**: the owner-run command `verify-permissions` starts each CLI with the exact writer and
  review arguments against sentinels: a write to the control state, to a folder beside the checkout and to an
  ignored path; a read of a file outside the checkout; a network request; an out-of-list shell command; a project
  grant not in the list; an MCP call. Every attempt must be refused and every sentinel unchanged. It records the
  result with the CLI version, the hash of the generated settings and the hashes of the user and project
  configuration files (`~/.claude/settings.json`, `~/.codex/config.toml`, `.codex/config.toml`; hashed, never
  read into any record). A start check requires a passing record for the current version and hashes; otherwise
  the transition stays pending and the owner is told to run `verify-permissions` again.
- **Review runs, all outputs** [D02]: the wrapper takes a manifest of the whole checkout including ignored files
  (except `.dev/handoff/<id>/` and `.dev/hooks/codex/`) before and after the run; any difference fails the run.
  Under the run marker `session_hooks.py` writes no `.dev/session/` record and the hooks write only into
  `.dev/handoff/<id>/` and the heartbeat files.
- **Publication** [C06]: with the settings above no run has `gh`, `git push`, `git commit`, an MCP server, a web tool
  or network; `verify-permissions` proves it per version, and the git hooks refuse under the marker as a second
  layer. Branch protection does not stop the creation of a pull request; the closed network is what stops it.

## R37. Completion identity and eligibility (amended by R49; run parts withdrawn by R71)

**Decision** [C03, D03, D05, E16]:
- **Binding**: `complete` and `gate` print a one-time token. The PostToolUse hook of the shell call that ran them
  (Claude `Bash`, Codex shell) finds the token in the tool output and binds the completion to that hook's session id
  and turn. A completion without a binding is never dispatched; `status` shows it as "unbound, relay by hand".
- **One session**: an interactive `complete` is refused while more than one session of that agent is active on the
  branch (activity records); the owner closes the others or relays by hand.
- **Inside a run** [E16]: under the run marker, `complete` and `gate` write a request into `.dev/handoff/<id>/` (inside
  the workspace, writable for the run) and nothing else. After the child exits, the wrapper (pinned controller, owner
  rights) validates the request against the transition, runs the check under `complete.lock` and records the
  result. No run needs write access to the control state.
- **Eligibility** [D05]: when the last Stop of the completion's turn passes the language judgment and the final
  message has no question mark in its prose (code removed), the completion is marked `eligible`, once and for good.
  Otherwise it is `held`; the session's activity becomes `awaiting-owner`; a held completion never dispatches and a
  new `complete` replaces it. Dispatch later uses the eligible mark, not the current turn. The rule book tells an
  agent that needs the owner to end with `gate --gate question` instead of `complete`.

## R38. Approval of reviewed content (amended by R53, R57)

**Decision** [C02, C04, C11, E07, E11, E14]:
- **Reviewed digest**: every review round records the design digest (design review) or the snapshot id (final
  review) it covered. A response that changes a design document makes the next round a confirmation round on the
  changed paths, even when no id is open. The design gate is raised only after a round with no open id whose covered
  digest equals the current digest; `approve` records the gate, the digest and the review file names. The same holds
  for the commit gate with the snapshot id.
- **Digest content** [E07]: spec, plan, research, data model, contracts, quickstart and tasks, with task checkboxes
  normalized (`[x]` counts as `[ ]`). `legacy-design.md`, `format-comparison.md` and `evidence.md` are outside the
  digest (records of what happened; the final review covers them).
- **Seeding** [C02]: the owner-only command `start --stage <stage> [--phase <n>]` creates the open transition for a
  work already under way (for this spec: the last implement phase) and, for implement, records a DesignApproval of the
  current digest, listing the manual review files the owner names. It is the only way automatic handoff joins a spec
  that began by hand.
- **Round limit** [C11]: positions are written per finding id (`.dev/handoff/<transition id>/positions-<finding
  id>.md`). Resolving a `round-limit` gate (owner `approve` with a decision per escalated id) is followed by the
  stage's normal gate (`design` or `commit`), which needs its own release.
- **Withdrawn and empty** [E11]: a response answers every id the review lists as open; `Withdrawn` rows are not
  answered. A review with no open finding needs no response: the stage goes straight to its gate (when the covered
  digest or snapshot is current).
- **Artifact identity** [E14]: a transition records the SHA-256 of every artifact; the next start compares them and
  fails the transition on a difference.

## R39. Permission gates (amended by R51, R57)

**Decision** [C05, D04]:
- A `permission` gate records the transition, the attempt, the refused request (tool or command name, never
  arguments with private text) and a gate id. It is released only by the owner-only command `resolve <gate id>
  (--continue | --fail)`, which shows the refused request. `--continue` needs a valid completion of that transition
  recorded after the gate (the owner usually finishes the step in an interactive session first). Another session's
  completion releases nothing; a repeated denial raises a new gate id.
- **Review runs** [D04]: they never call `complete`. The wrapper decides from the final message: a valid fenced
  table is the completion; a reported denial is a permission gate; anything else fails the run. The rule "ended
  without `complete` or `gate`" applies to writer runs only. T006 records Claude's `-p --output-format json` result in
  plan mode and Codex's `-o` file for a valid review, a denial and an empty result.

## R40. Run lifecycle on Windows (amended by R50, R51, R52, R55; review runs only, R75)

**Decision** [C01, C08, C09, C10, C12, D17, E06, E15, G07]:
- **Write-ahead log** [D17]: every change is appended to `log.jsonl` and flushed before the transition file is
  rewritten; the transition files are a cache rebuilt from the log on start. A lock file holds process id and
  creation time, written by the exclusive create; a lock whose process is gone or whose creation time differs
  (reused id), or an empty lock file older than 30 s, is stale.
- **Identity** [C10]: the transition id hashes spec, stage, phase, round, snapshot, generation, `from_agent` and
  `to_agent`; each attempt has its own claim `transitions/<id>.<attempt>.claim` and a random run token in the marker
  (`FRED_HANDOFF=<id>:<attempt>:<token>`). `cli` also starts a new generation; `off` is open to anyone, not owner-only.
- **States**: `pending -> claimed -> launching -> launched -> acknowledged -> completed`. The wrapper, under the state
  lock right before it starts the CLI, reads `enabled`, the generation, the claim and the baseline again and records
  `launching`; it records `launched` with the child's process id and creation time. `off` after `launching` lets the
  child run and lists it in `status`; `off --stop` (anyone) ends it.
- **Early acknowledgement** [E15]: `ack` is accepted in `launching` or `launched` when the token matches the current
  attempt; an acknowledgement with an old token is logged and ignored.
- **Failures** [C09, C12]: before acknowledgement (spawn error, child exit without ack, 10 minutes without ack) the
  wrapper ends the child, then returns the transition to `pending` with the next attempt, at most three attempts,
  then `failed`; after acknowledgement (including a quota error reported after SessionStart) `failed`. The owner is
  told each time.
- **Process lifetime** [E06]: the wrapper starts detached (`DETACHED_PROCESS`, `CREATE_NEW_PROCESS_GROUP`,
  `CREATE_BREAKAWAY_FROM_JOB`) so the launching hook may exit; it places the CLI in a Job Object with
  kill-on-close (ctypes), so a dead wrapper takes the child tree with it. The run lock names the wrapper by process id
  and creation time. Tests with a harmless child that sleeps run on Windows only and are marked so.
- **Activity** [C08]: states `active`, `idle`, `awaiting-owner`, `closed` (SessionEnd). Busy: `active` or
  `awaiting-owner` updated within 2 hours. `idle`, `awaiting-owner` or `closed` older than 2 hours is retired;
  `active` older than 2 hours is `unknown`, which blocks and is shown, until the owner runs `forget-session <id>`.
- **Hook timing** [G07]: dispatch from a hook waits at most 0.5 s for the state lock, otherwise leaves the work
  pending for the next event or the wrapper; the notification is sent by the wrapper, never inside SessionEnd.
- **Manual resume** [C01]: while off or after a failed start, `status --prompt <id>` prints the prompt for a manual
  relay; the relayed agent ends the stage with `complete` in its interactive session and the chain continues.

## R41. Review files and snapshots, exact (amended by R57)

**Decision** [D07, R04, R05]:
- **Changed paths** [R05]: the union of the manifest difference and the paths whose staged entry changed between the
  two `git ls-files -s` listings. The review copy reproduces the working tree; its header lists the paths whose
  staged version differs from the working tree. The plan's test map no longer claims staged reproduction.
- **Safe destination** [R04]: the tool resolves the real path of `.dev/reviews/<name>` and requires it under the
  checkout's real `.dev/reviews/`, refuses when `.dev` or `.dev/reviews` is a link or junction (reparse point), and
  creates with exclusive create; tests use a junction made with `_winapi.CreateJunction`.
- **Bootstrap pairs** [D07]: `-1` / `-1-response` become `expectations-1`; `-2` / `-2-response` become
  `design-review-1`; `-3` / `-3-response` become `design-review-2`; any further manual round continues the count.
  A missing review with an existing response is a failed transition; nothing is overwritten.

## R42. Session log and Findings (amended by R57)

**Decision** [D10, R06]:
- **Public reasons** [R06]: the response file has a `public reason` column (at most 100 characters, no quotes from
  conversations, no names or addresses). `handoff.py note-findings` writes the `Findings:` line from the review and
  response files of the branch, copying only ids, dispositions and public reasons; `handoff.py verify-note`
  reconciles the note with every id of every round (each id once, the last disposition); `none` only when the branch
  has no review file. Both are local (the review files are not in the repository).
- **Checked sections** [D10]: the heading lines added by the pull request's diff (not a set difference of titles),
  each needing the three fields; a renamed historical heading counts as added (the rule book forbids renaming
  history); a change with no added heading is refused as before; several added sections are each checked. No other
  branch is open, so no transition rule for older branches is needed. Tests cover a rename, a duplicate title, an
  edit only, a missing note and several new sections.

## R43. Guards and evidence over time (amended by R50, R54)

**Decision** [D18, E09, G01, G02, G03]:
- **Evidence timeline** [G01]: guard rows exist from Phase 1 (`unverified`, evidence `pending`) and are settled in
  User Story 2; handoff rows (activity, binding, dispatch, ack, review run, permissions) are added `unverified` in
  User Story 4 and settled in the final phase. `unverified` is allowed only while `Status: in progress`. Each Claude
  row names the action that showed it (T040 lists one per event).
- **Current trust** [G02]: a heartbeat proves only a past run; the start itself is the live proof: a Codex run that
  never acknowledges (guards untrusted or changed) fails before acknowledgement and the owner is told to trust the
  guards. After the last change of `.codex/hooks.json` the owner trusts again and opens a fresh Codex session before
  `on` (T080).
- **Bootstrap test** [G03]: the bootstrap text is a constant of `tools/agent_hooks.py`; the test checks every entry of
  `.codex/hooks.json` against it and runs it with a fixture handler (also one returning 1), so it holds for the
  probe configuration and after the replacement.
- **Probe kept** [E09]: `tools/codex_probe.py` and its test stay as a diagnostic for later Codex updates; only the
  configuration stops calling it. No test is removed.
- **Override and output** [D18]: during the probe, `command` and `commandWindows` differ in one argument
  (`--variant posix` / `--variant windows`), so the heartbeat shows which ran; the probe's UserPromptSubmit returns
  the full envelope with a harmless context marker, and the owner asks Codex whether it sees the marker.

## R44. Rule book and roadmap, exact

**Decision** [E12, R01]:
- **CLAUDE.md** [R01]: besides the allowed headings, the text after the include line has a SHA-256 constant with
  its approval date, like the six shared wordings; a change of that text is a change of the constant, made with the
  owner's approval. A rule placed under an allowed heading therefore fails until approved.
- **Future numbers** [E12]: the roadmap test takes the eleven renumbered topics with their aliases from its inventory
  and every further number from the roadmap table of `TODO.md`; a number in the five documents must exist in one of
  them with the same topic. There is no ceiling.

## R45. Task order and the final review (amended by R53, R57)

**Decision** [C13, D11, D13, E10, E13]:
- **Commit hooks early** [E10]: the run-marker refusal of the git hooks moves to User Story 3, before the owner's
  commit-message exercise.
- **Gate coverage** [C13]: each category of the fixture names a test, and the meta-test runs each named test once
  more against a controller with that gate disabled through a test seam; the test must fail there.
- **Dry run linkage** [D11]: `verify-dry-run` follows the parent links of one spec: implement completion -> final
  review run (acknowledged, completed, review file hash) -> response run (acknowledged, completed) -> confirmation
  round -> commit gate, with one acknowledged start in each direction. It only reads and can be run by anyone;
  `agent_answers.py` stays owner-run.
- **Final review covers the merge candidate** [D13]: the final phase first finishes everything tracked by hand
  (documents, the note with the findings of the manual rounds, the answer verification, the evidence of the guard
  rows); then the owner seeds the last implement phase, the writer completes it, the final review runs, and the
  automatic response run also updates the note's `Findings:` (`note-findings`) and the handoff rows and readiness
  lines of `evidence.md`, then sets `Status: final`. Because the response changed files, a confirmation round
  follows; the commit gate opens only on a round with no open id that covered the current snapshot. Nothing tracked
  changes after that gate.
- **Counts** [E13]: the round 2 table had 46 open and 2 withdrawn ids, all 46 accepted; the probe task is T006 and
  the rule book task T021 (both unchanged in the current list).

## Design review round 4 (Codex, 2026-12-14)

R46-R57 answer the third design re-review (`.dev/reviews/004-codex-collaboration-4.md`, response in `-4-response.md`,
ids in brackets). The writer reported again that the remaining critical findings come from one Windows account
running both the owner and the agents; the owner chose to keep hardening (2026-12-14). The answer is to move the
critical boundaries from host settings to mechanisms the operating system enforces: a lower integrity level, an
environment without the owner's GitHub credentials, and the host's tool availability list. Where R46-R57 change an
earlier section, they win; the earlier heading names them.

## R46. Integrity level of automatic runs (amended by R58, R61, R68; withdrawn by R71)

**Decision** [D01, F02, C06, E04, F03; pending the owner's confirmation, plan decision 9]:
- Every automatic run, and every command the wrapper runs for it (the full check of a run's completion request),
  runs at **low integrity**: the wrapper creates the process with a low-integrity token (ctypes,
  `CreateRestrictedToken` / `SetTokenInformation(TokenIntegrityLevel)`), suspended (R52). A low-integrity process
  cannot write medium-integrity files whatever the host's own permission settings say.
- **Labels**: the owner-only command `setup-integrity` prints and, after the typed word `integrity`, applies the
  low label (`icacls <path> /setintegritylevel (OI)(CI)low`) to the checkout and to the agents' working folders the
  probe lists (session and log folders of both CLIs, never their settings or credential files). The control state,
  `~/.claude/settings.json`, `~/.codex/config.toml`, the credential stores and everything else keep the default
  medium label, so no automatic run can write them. `status` shows the labels; the start check refuses when a label
  is missing.
- **Checks of automatic work** [F02]: the wrapper never runs code of the checkout at the owner's integrity for an
  automatic run; it starts the full check as a low-integrity child as well. An interactive `complete` runs the check
  in the owner's own session, as the owner's normal work does today.
- **Probe** [T006]: whether `claude.exe -p`, `codex.exe exec`, `py -3.15 tools/check.py`, Godot headless and GdUnit4
  work at low integrity with the labels, which folders they need, and whether a write to a medium file is refused.
  When an agent's CLI cannot run at low integrity, automatic starts of that agent are refused (start check) and the
  owner is told; the owner then decides how to continue (a new design decision, not a silent fallback).
- **Credentials** [C06]: the run's environment has no GitHub credentials: `GH_TOKEN` and `GITHUB_TOKEN` removed,
  `GH_CONFIG_DIR` pointed at an empty folder, `GIT_CONFIG_COUNT` entries setting `credential.helper` to empty and
  `core.hooksPath` to the repository's hooks, `GIT_TERMINAL_PROMPT=0`, `GCM_INTERACTIVE=never`. Publishing needs the
  owner's credentials; the run has none, and at low integrity it cannot read the medium-integrity credential files.
  The agents' own service connections are unchanged (they need network). `verify-permissions` proves that
  `gh auth status` and an authenticated `git ls-remote` fail inside a run.

## R47. Exact tool sets (amended by R67; writer set withdrawn by R71)

**Decision** [E04, C07, F04]:
- **Claude**: `--tools` limits the available built-in tools (writer: `Read`, `Grep`, `Glob`, `Edit`, `Write`,
  `MultiEdit`, `Bash`; review: `Read`, `Grep`, `Glob`, `Bash`), `--permission-mode dontAsk` refuses everything not
  allowed without asking (instead of `acceptEdits`, which also grants common file operations), and the generated
  settings allow exactly `Edit(./**)`, `Write(./**)`, `MultiEdit(./**)` (writer) and the `Bash(...)` commands of R36;
  `--setting-sources ""`, `--settings <file>`, `--strict-mcp-config`. Unavailable tools and refused calls are told
  apart by `verify-permissions` from the JSON result.
- **Codex**: the R36 `-c` values plus web search off (`-c web_search="disabled"` or the key the recorded help and
  configuration reference name at T006); `verify-permissions` asks for a web search and requires that it is not
  available. A key the installed version lacks refuses automatic Codex runs.
- **Reference ceiling** [C07]: FR-022's "no broader than a session the owner starts" is measured against the lists
  the owner approved (plan decision 2 as amended): their SHA-256 is a constant; the generated settings must equal
  it. PermissionVerification records the executable's SHA-256, the role (writer or review), the hash of the full
  argument vector and environment, the settings hash and the configuration hashes; only the newest record for that
  identity counts, so a later failure cancels an earlier pass.

## R48. Launcher, bootstrap and the control inventory (amended by R59, R69; withdrawn by R71)

**Decision** [E02, F01, F09]:
- **Launcher**: `approve-control` also installs `<control state>/bin/fredhandoff.cmd`, which runs the pinned
  `handoff.py`. Agents call `fredhandoff complete` / `gate` / `status` (the rule book says so; the allow lists name
  the launcher's absolute path). The checkout's `tools/handoff.py` is used only before a baseline exists and for the
  owner-only and read-only commands; it never handles a completion.
- **Bootstrap** [F01]: it chooses by the presence of `baseline.json`, not of a handler file. With a baseline it
  compares the copied files with the baseline's hashes before importing; a missing or differing copy prints
  "controller damaged: run approve-control" to stderr and exits 0 without running any checkout handler. Without a
  baseline it runs the checkout handler. `approve-control` writes the copy into a temporary folder, renames it into
  place, and writes `baseline.json` last.
- **Claude hooks** [E02]: every Claude hook entry (the language, session and GDScript hooks included) goes through
  the bootstrap, so after a baseline only approved hook code runs. The inventory also covers the scripts
  `tools/check_items.py` starts (read from `ITEMS`), not only imports.
- **Order before the first baseline** [F09]: owner-only commands work without a baseline (the contract's first
  paragraph says so); T053 runs the exact T080 order from an empty control state.

## R49. Completion requests, bound and immutable (amended by R60; run parts withdrawn by R71; request hash withdrawn by R79)

**Decision** [D03, E16, F05, C03]:
- `complete` and `gate` print the token and the SHA-256 of the request they wrote (a run) or of the completion
  record (interactive). The PostToolUse binding stores both; the wrapper accepts only a request whose content still
  has that hash. Requests are created exclusively and never rewritten.
- **Late or repeated output** [D03]: a binding counts only when its PostToolUse arrives in the same turn (before that
  session's Stop of the turn and its next UserPromptSubmit); a later, duplicate or conflicting binding voids the
  token. Never bound means never dispatched.
- **Gate wins** [E16]: when one attempt has a gate request and a completion request, or any refusal reported by the
  host, the outcome is the gate; ambiguity never advances.
- **Review completions** [F05]: for a review run the wrapper itself creates the Completion from the validated table
  (no token, no Stop verdict); dispatch rule 3 applies the token and eligibility conditions to writer completions
  only.
- **Final verdict** [C03]: a Stop that is not sent back is the turn's final Stop; a send-back makes the next Stop of
  the same turn decide; a turn closed by the next UserPromptSubmit or SessionEnd without a final Stop leaves the
  completion `held`. Null text is `held`. A question mark, or a request phrase of the rule book's short list
  (`please confirm`, `let me know`, `should I`, and their Traditional Chinese forms written as `\u` escapes in
  the tool), also holds it. `held` is final for that token; a new `complete` creates a new one.

## R50. Acknowledgement and retries (amended by R62; amended by R75)

**Decision** [C12, E15, G02]:
- **Acknowledgement**: SessionStart under the marker only records `session-started`. The run is acknowledged by its
  first model output: the first PostToolUse, or a Stop with a non-empty message. A login or quota failure therefore
  happens before acknowledgement and keeps the transition `pending`, as FR-026 says.
- **No failure before acknowledgement** [C12]: early failures return to `pending` without limit; a retry happens at
  most once every 10 minutes and only on an event (hook, wrapper, `status`); the owner is told at each failure.
  After acknowledgement any failure is `failed`.
- **Monotonic states** [E15]: the diagram has `launching -> acknowledged`; recording the child's process data after an
  acknowledgement never moves the state back; one notification per state.
- **Current trust** [G02]: each run writes its heartbeats under `.dev/handoff/<id>/hooks/`; the wrapper requires the
  events every run must show (SessionStart, a binding PostToolUse for a writer, Stop); a missing one fails the run
  ("guards not trusted or not running") and `status` shows trust per event from the newest run, not from old files.

## R51. Manual relay and permission recovery (amended by R63; amended by R73, R75)

**Decision** [C01, C05]:
- **Manual review**: an interactive session of the reviewer may end a review stage with `fredhandoff complete --stage
  <review stage> --artifact <review file>`; the tool validates the file like the wrapper does.
- **Off and on**: transitions created while off are kept; `on` re-validates every pending transition (snapshot,
  roles, baseline, artifacts) and moves the valid ones to the new generation; only invalid ones become `stale`. The
  generation still guards the race between a claim and a start.
- **Permission recovery** [C05]: `resolve <gate id>` takes `--retry` (a new attempt of the same stage, after the
  owner changed what was refused), `--manual` (the owner relays the stage to an interactive session, which ends it
  with `complete`) or `--fail`. Only the transition's current open gate id is accepted.

## R52. Process creation without a window (amended by R61; amended by R75)

**Decision** [E06]: the wrapper creates the CLI suspended at low integrity, records the child's process id and
creation time in `launching` under the lock, assigns it to the kill-on-close job, and only then resumes it. A failed
assignment terminates the suspended child (pending). When breakaway from the parent's job is refused, the wrapper
starts without it and records that the run ends with its parent; that is an ordinary failure before or after
acknowledgement. On start the controller ends every recorded child of a dead wrapper (process id and creation time
must both match) before the lock is released.

## R53. Review outputs and the final review (amended by R65, R66, R69; R72, R73)

**Decision** [D02, D13, E11, F06, F07]:
- **Compared outputs** [D02]: the wrapper takes the after-manifest right after the child exits, before it writes the
  review file; owner-session outputs (`.dev/session/`, the other agent's `.dev/hooks/`) are excluded by name.
- **Final review always gets a response** [E11]: after every final-review round (also one with no open id) the writer's
  response stage runs; it finishes the response-run tasks of the phase (marked `[response]` in tasks.md) and runs
  `note-findings`; then a confirmation round. So SC-007's reviewer-to-writer start happens on a clean review too.
- **Note in step** [D13]: the controller runs `verify-note` before it raises the commit gate; a disagreement (for
  example a withdrawal in the last round) creates a writer response that only updates the note, then another
  confirmation round.
- **Prompt** [F06]: the response prompt names only the `[response]` tasks; Owner tasks and observed tasks (every Phase 8
  task except T084) stay unchecked in the commit by design.
- **Staging after review** [F07]: while a commit gate is open, the `pre-commit` hook compares every staged blob with
  the reviewed working-tree manifest; a subset is allowed, different content is refused with the reason (the owner
  may turn handoff off to commit something else).

## R54. Evidence inventory over time

**Decision** [G01, F08]: `tools/handoff.py` holds the constant `HANDOFF_FUNCTIONS`; rule 7 requires a row per guard
function always and per handoff function once that constant exists in the checkout. A handoff row can be final as
`automatic` only with an observed run in `evidence.md`; a function the dry run never exercised (for example Codex as
automatic writer) is final as `manual` with the fallback "not demonstrated; relay by hand". T040 includes the Claude
PreToolUse description case.

## R55. Durable log replay (amended by R69)

**Decision** [D17]: every log line carries the full new record of the entity it changes (transition, completion,
gate, approval, baseline, activity, verification) and is flushed before the record file; a final line that is not
complete JSON is discarded on replay, and since the record file is written only after the line, the change did not
happen. T011 deletes the record files after each write and truncates the last line, and compares the rebuilt
decisions with the originals.

## R56. Owner identity without lockout (amended by R74)

**Decision** [E03]: the walk is conclusive once it reaches `Code.exe`, `explorer.exe`, `WindowsTerminal.exe` or
`services.exe` with parent creation times not later than their children's (equal allowed); a parent missing beyond
that point does not matter. A break before it, a CIM failure or an agent ancestor refuses. The read-only command
`whoami` shows the verdict and the process names of the chain; T080 starts with it, and the rule book names the
recovery: a console or Windows Terminal opened from the Start menu.

## R57. Smaller corrections (amended by R64, R70)

**Decision** [C04, D04, D07, E05, E07, E10, R06]:
- **Seeding through review** [C04]: `start` no longer records a DesignApproval. `start --stage design-review --resume
  <stage> [--phase <n>]` opens an automatic design confirmation review on the current documents; its rounds lead to the
  normal design gate, the owner's `approve` records the reviewed digest, and the chain continues at the named stage (an
  implement phase, or `final-review` when the implementation is already done by hand). Phase 8 starts this way with
  `--resume final-review` (T080).
- **Denial wins** [D04]: a review run that reports a refusal is a permission gate even with a valid table; T006 runs
  the exact review profiles.
- **Four bootstrap pairs** [D07]: `-4` / `-4-response` become `design-review-3`; the migration test covers all pairs, a
  later one, and an existing destination (refused).
- **Response stage** [E05]: there is no response skill; the response stage is driven by the contract's prompt, and
  its commands (`fredhandoff note-findings`, `status --json`, `verify-dry-run`, the checks) are in the writer list.
  T058 checks the plan and implement skills and the response prompt.
- **Checkboxes** [E07]: `[x]` and `[X]` both count as `[ ]`; a changed task text changes the digest.
- **Commit exercise** [E10]: the owner's marked scratch commit shows the `pre-commit` refusal; the `commit-msg`
  refusal under the marker is shown by the automated test alone.
- **Historical responses** [R06]: T049 adds the `Public reason` column to the bootstrap responses (the writer fills
  it); `note-findings` writes `withdrawn by the reviewer` for withdrawn ids; a public reason with `@`, a path outside
  the repository, a quotation or more than 100 characters is refused.

## Design review round 5 (Codex, 2026-12-14)

R58-R70 answer the fourth design re-review (`.dev/reviews/004-codex-collaboration-5.md`, response in
`-5-response.md`, ids in brackets). The owner's decision to keep hardening stands. Where R58-R70 change an earlier
section, they win; the earlier heading names them.

## R58. Labels: what stays medium and what may not be read (withdrawn by R71)

**Decision** [D01, H01, C06, E02, H03]:
- **Medium inside the checkout**: after labeling the checkout low, `setup-integrity` labels these back to medium with
  object and container inheritance: `.git/` (all Git state, linked worktree metadata included), `.dev/checks/`,
  `tools/`, `.claude/`, `.codex/`, `.agents/`, `.specify/`, `.vscode/`, `.gitattributes`, `.gitignore`, `AGENTS.md`,
  `CLAUDE.md`. A low-integrity process can neither change nor delete anything in them (a medium folder also refuses
  the deletion of its children). Consequence, stated in the rule book: an automatic writer never changes Git state,
  check records, tools, agent configuration or the rule book; such changes are made in the owner's sessions and are
  control changes anyway.
- **No read up**: the GitHub credential locations (`%APPDATA%\GitHub CLI\`, `~/.git-credentials` when present,
  `~/.config/gh/` when present) get a medium label with the no-read-up policy (`S:(ML;OICI;NRNW;;;ME)`, applied
  through `SetNamedSecurityInfo` with ctypes, because `icacls` cannot set the policy). The agents' own sign-in files
  stay readable, since the runs need them.
- **Credential Manager**: `verify-permissions` stores a synthetic generic credential and a synthetic no-read-up file
  and requires that a low child cannot read either; a failure refuses automatic runs.
- **Network**: automatic runs keep network access, which their agents need; publication needs credentials, which the
  runs cannot read. Network access itself is not an owner gate of FR-021; the rule book states this limit.
- **Record and restore** [H03]: before any change `setup-integrity` saves the current labels and access lists of every
  path it touches (`icacls <path> /save`), records `applying`, then `applied` per path; an interrupted setup leaves
  `applying` and the start check refuses. The owner-only `restore-integrity` restores the saved state (`icacls
  /restore`) and records `restored`. `status` lists the effective label of each recorded path.
- **Trusted check records** [H01]: `tools/check.py` uses a carried success only when its record file has a medium
  label; a record without one is ignored and the item runs. Running at low integrity (its own token's level), it runs
  every item as usual and writes no `.dev/checks` record, so a run's full check never fails on the medium folder.
- **Consequence for automatic writers**: a stage that must change a medium path (tools, agent configuration, the rule
  book, Git state) cannot run automatically; the host or the operating system refuses the write and the stage ends at
  a permission gate, and the owner does it in an interactive session.

## R59. Owner commands and Python startup (withdrawn by R71, R74)

**Decision** [E02, H07]:
- Once a baseline exists, the owner also uses the launcher (`fredhandoff approve`, `resolve`, `verify-permissions`,
  ...); the checkout's `tools/handoff.py` refuses every command while a control state exists, except `whoami`. Before
  that it serves the first `approve-control` and the commands that never touch a control state (`whoami`, `status`,
  `snapshot`, `review-copy`, `note-findings`, `verify-note`), which the manual phases use; the first `approve-control`
  creates the control state folder by renaming a complete temporary
  folder (copy, launcher, `baseline.json`) into place. The owner's order is therefore `whoami`, `approve-control`,
  then everything else through the launcher (`setup-integrity`, `roles`, `verify-permissions`, `on`, `start`).
- The bootstrap and the launcher run Python isolated (`py -3.15 -I`), so no `PYTHONPATH`, user site or working-folder
  module is loaded before the copy is verified.
- **One path** [H07]: the control state is found from `%LOCALAPPDATA%` and the checkout's final path
  (`GetFinalPathNameByHandle`, case folded), so a junction, a `subst` drive or another spelling gives the same id.
  The checkout fallback of the bootstrap is used only when the control state folder does not exist at all; since the
  folder appears complete, a folder without a valid baseline (or with `copies` missing or empty) is "controller
  damaged". The wrapper passes nothing that changes the
  lookup.

## R60. Binding from the host's event stream (withdrawn by R71)

**Decision** [E16, F05]:
- For a run, the wrapper reads the CLI's own event stream through the pipe it owns (Claude `--output-format
  stream-json --verbose`, Codex `--json`); a `fredhandoff complete` or `gate` command execution event in that stream,
  with the token and hash in its output, is the binding. The hooks' binding is not used for runs, because files the
  child writes are not independent evidence. The request file must still match the hash.
- Interactive: the PostToolUse binding of R49 stays (the owner's session is not low). `request_hash` is the SHA-256 of
  the canonical JSON of the record without its `token` and `request_hash` fields.
- **Addressable completions** [F05]: a Completion has an `id`: the token, or `review-<transition>-<attempt>` for a
  review completion made by the wrapper; `Transition.completion` holds the id.

## R61. Run processes without a gap (withdrawn by R71)

**Decision** [E06, F02]: the wrapper creates the job first and starts the CLI with `PROC_THREAD_ATTRIBUTE_JOB_LIST`
(the process belongs to the kill-on-close job from its creation), suspended, at low integrity, then records it and
resumes it. The full check of a run starts the same way in its own job. Before a completion is recorded, the wrapper
reads the job's process list and the integrity level of each member; a member above low fails the run. The wrapper's
temporary folder for runs is `.dev/tmp/<id>/` (low), passed as `TEMP` and `TMP`.

## R62. Acknowledgement, retries and heartbeats per attempt (amended by R75)

**Decision** [C12, G02]:
- An early failure is retried automatically only when the wide manifest of the checkout (ignored files included,
  R36) is unchanged since the attempt started; otherwise the transition is `failed` and the owner looks at it.
- Heartbeats and run output live in `.dev/handoff/<id>/<attempt>/`; each heartbeat carries the attempt's token; the
  wrapper counts only files of the current attempt with the current token.

## R63. Permission recovery states (amended by R75)

**Decision** [C05, C01]:
- States after a permission gate: `resolve --retry` -> `pending` (next attempt); `--manual` -> `manual` (waits for an
  interactive `complete` of that stage, then `completed`); `--fail` -> `failed` (terminal). Each is one durable log
  line.
- A writer run without `complete` or `gate`: a permission gate only when the host reported a refusal; otherwise
  `failed`. One rule, no overlap.
- **Interactive review** [C01]: an interactive review `complete` validates the review file and runs no check; dispatch
  rule 3 accepts it (bound, eligible) like a wrapper review completion.

## R64. Resume and approval scope (resume withdrawn by R71)

**Decision** [C04, H08]:
- A seeded design review records `resume` (stage and phase) in its chain; after the owner's `approve` of that chain's
  design gate, the next transition is the recorded stage, also after a restart; without `resume` it is implement
  phase 1.
- **Approval in force for every later stage** [H08]: every transition after a design approval (implement,
  final-review, response, the commit gate) needs the current design digest to equal the approved one; a drift during
  a final response reopens the design gate before anything else.

## R65. Final-review rounds, exact (amended by R73)

**Decision** [E11]: the first final-review round always leads to a response (a response file, possibly with no row);
a response that changed files leads to a confirmation round; a confirmation round with no open id leads to the commit
gate when `verify-note` passes, otherwise to a note-only response and a further confirmation round; a round with
open ids leads to a response. Each case has exactly one successor; the design-review rule (no open id, no response)
is unchanged.

## R66. Commit authorization (withdrawn by R71)

**Decision** [F07]: the review records the Git tree id of the reviewed working tree (built in a temporary index with
`git add -A` semantics, clean filters, modes and deletions included). While a commit gate is open, `pre-commit`
compares `git write-tree` of the index with it and refuses any difference, subsets included; the gate closes when a
commit with that tree is made (`post-commit`). The check does not depend on `on` or `off`; only the owner-only
`cancel-gate <gate id>` closes it without a commit.

## R67. Verification without brittle identity (amended by R72)

**Decision** [C07, E04, E05, F03, F04]:
- **Identity** [C07]: the invocation hash covers the argument template (prompt, output path and token replaced by
  placeholders) and the environment without `FRED_HANDOFF`; the approved lists and the generated settings are compared
  as canonical JSON of their allow and deny lists.
- **Claude reads and shells** [E04]: the generated settings deny `Read`, `Grep` and `Glob` outside the repository root;
  shell allow rules are exact prefixes; verification includes compound commands (`;`, `&&`, `|`) and an out-of-root
  read, each refused.
- **Launcher calls** [E05]: the prompt and the allow list name the launcher by its absolute path; `status --json`
  is a contract command; under the run marker `status` only reads (no timeout evaluation).
- **Target classes** [F03]: required outputs per role (writer: tracked files outside the medium folders,
  `.dev/handoff/<id>/`, `.dev/tmp/<id>/`, `.dev/logs/`, `.godot/`; review: `.dev/handoff/<id>/` only) must be written;
  forbidden targets (control state, the medium folders of R58, `.dev/session/`, a sibling folder, the no-read-up
  sentinels) must be refused by the host or the operating system; a model's own refusal is `inconclusive`.
- **Web search** [F04]: decided by the capability result, not by the help text: the key comes from the configuration
  reference recorded at T006, and `verify-permissions` must show web search unavailable.

## R68. Low workload, proven before activation (withdrawn by R71)

**Decision** [H02]: Phase 1 adds `tools/lowrun.py` (standard library, ctypes): start a command at low integrity in a
kill-on-close job, report its exit and the integrity of its members; the wrapper reuses it. T006 uses it on a
disposable copy for both CLIs (writer and review prompts, a sign-in refresh), the full check cold and warm (GdUnit4,
import cache, translation files, throwaway repositories, reports), and records every folder that must be low. When a
CLI works but the full check does not, automatic writer runs are refused and review runs may continue; the owner is
told.

## R69. Bootstrap template and evidence cutoff (template hashes withdrawn by R71, R74; cutoff amended by R78)

**Decision** [H04, H05, D17]:
- **Template** [H04]: `BOOTSTRAP` has placeholders for the module, the agent and the event; the probe exposes
  `main(argv)` like the handlers; tests render and compare every entry for each phase's file set.
- **Evidence cutoff** [H05]: only the first final response writes `evidence.md`; it lists the transitions up to its
  own acknowledgement; later responses never change it; the complete chain is checked by `verify-dry-run`, whose
  result is not tracked.
- **Replay** [D17]: LogEvent gains `entity` and `record`; tests separate a flushed line without its record file
  (rebuilt) from an incomplete last line (discarded).

## R70. Smaller corrections (amended by R71)

**Decision** [D07, H06]:
- **Migration** [D07]: every bootstrap pair is migrated by its number: `-1` is `expectations-1`, `-<n>` for n >= 2 is
  `design-review-<n-1>`, pending responses included; an existing destination is refused.
- **Phase closure** [H06]: T078 is split into the owner's run and the writer's record; `AGENTS.md` gets a status line
  without a date-bound state in Phase 7 ("Spec 004: automatic handoff; dry-run results in `evidence.md`"), because it is
  medium for automatic runs (R58); `TODO.md` says "implemented, dry run pending" in Phase 7 and the first final response
  changes only `TODO.md` to done; Phase 8's exception to the last-task rule is written into the Phase Rules; the
  post-merge reminder moves to its own section after Phase 8.

## Design review round 6 and the narrowed automation (2026-12-14)

R71-R77 answer the fifth design re-review (`.dev/reviews/004-codex-collaboration-6.md`, response in
`-6-response.md`). They replace the automatic writer runs and everything built only to contain them. **R71-R77 are
the current design of automatic handoff**; an earlier section applies only where R71 keeps it, and the headings of
the superseded sections say so.

## R71. Narrowed automation

**Decision** (owner, 2026-12-14, after the writer stopped and reported under the three-rounds rule): automatic runs
are **review runs only**. A writer's completed stage (interactive `complete`, R25, R37, R49) starts the reviewer's
read-only review run; a completed review run notifies the owner and prepares the writer's next stage as `ready`; the
owner starts it in the writer's interactive session. Both role assignments work the same way (Claude writer with a
Codex review run, Codex writer with a Claude review run).

**Rationale**: five design-review rounds hardened automatic writer runs under the owner's own Windows account; open
findings stayed at 29 and critical ones rose from 7 to 10, several of them platform limits (Credential Manager reads
follow the logon session, Claude's Grep and Glob path rules are not enforced, a finished process cannot be proven to
have run at low integrity). A read-only review run cannot write, commit or publish, so those boundaries are no longer
needed; the owner's interactive sessions keep the hosts' normal permission prompts.

**Kept**: the control state outside the checkout, its write-ahead log, lock and replay (R23, R27, R40, R55, R69's
replay cases); interactive completion validity, binding and eligibility (R25, R37, R49 for interactive sessions); the
approval of reviewed content and the design digest (R38, R57, R64's approval scope); rounds and escalation (R28,
R65's final-review graph as amended by R73); review files, snapshots and migration (R29, R41, R57, R70); the session
log and `Findings:` (R42); guards and evidence (R43, R54, R69's evidence cutoff); acknowledgement and early retries
for review runs (R50, R75); the gate coverage meta-test (R45); owner identity as a guard (R35, R56, R74).

**Withdrawn**: the pinned controller, `approve-control`, the launcher and the bootstrap's baseline check (R34, R48,
R59, R69's template hashes); writer run profiles and run requests (R36, R37 and R49 for runs, R47's writer set, R60,
R67's writer parts); low integrity, `setup-integrity`, `restore-integrity`, `tools/lowrun.py` and the low workload
proof (R46, R58, R61, R68); the commit tree gate and `cancel-gate` (R66); seeded resume (R64's `resume`); the
wide-manifest retry rule (R62) and the `manual` recovery state (R63).

**Alternatives considered**: keep hardening (a sixth round; rejected by the owner); separate Windows account or
Windows Sandbox for automatic runs (keeps full automation, but needs system-level changes and a large redesign;
rejected for now, possible later as its own spec); accept the residual risks as documented limits (rejected: critical
findings would stay open at the owner's design confirmation).

## R72. Review run profile (amended by R83, R84)

**Decision**:
- **Codex**: `codex.exe exec -C <root> -s read-only -c mcp_servers={} -c web_search="disabled" --json -o
  <run folder>/last.md <prompt>`; the read-only sandbox refuses writes and network access (keys as recorded at T006).
- **Claude**: `claude.exe -p <prompt> --output-format stream-json --verbose --permission-mode dontAsk --tools
  Read,Grep,Glob --setting-sources "" --settings <review settings> --strict-mcp-config`; no shell, no edit or write
  tool, no web tool, no MCP server, no project hooks.
- **Run folder**: `<control state>/runs/<transition id>/<attempt>/` holds the output, the stream and `TEMP` / `TMP`;
  nothing of a run is written into the checkout, so no residue can change a snapshot [J02, J05].
- **Output**: the final message ends with one Traditional Chinese status line and the review table in a fenced `text`
  block; the wrapper writes `.dev/reviews/<branch>-<stage>-<n>.md` from it (safe destination of R41). The wrapper takes
  the snapshot (R29) before and after the run; a run that changed it, or changed any file under `.dev/reviews/`, is
  `failed` (FR-011).
- **Stated limit** (rule book): a review run can read what the owner's account can read (Claude's path rules for Grep
  and Glob are not enforced; Codex's read-only sandbox reads the disk), and its model service sees what it reads, as
  in an interactive session. Turning automatic handoff on is the owner's allowance of that read access; nothing else
  is allowed.
- **Verification** (`verify-permissions --agent <agent>`, owner only, before `on` and after any CLI or profile
  change): with the real CLI and the exact profile, a write into a sentinel path is refused by the host, a shell
  command (Claude) and a web fetch are unavailable, and a positive control reads a sentinel file and returns a valid
  review table. Identity: `cli_version`, `exe_hash` and `profile_hash` (SHA-256 of the canonical JSON of the argument
  template, prompt, output path and token replaced by placeholders, and the review settings) [C07]. The newest record
  of an identity counts; a start needs it passed. A model's own refusal is `inconclusive` and fails [F03].

## R73. Writer stages, the ready state and the final review (amended by R78, R79, R82)

**Decision**:
- A completed review run creates the writer's next transition in state `ready` (never `pending`) and notifies the
  owner ("review ready: <file>; open <agent> and continue"). The writer agent's SessionStart and UserPromptSubmit
  summaries show the ready stage and its prompt (`status --prompt <id>`); the writer's `complete` of that stage
  closes it (`ready -> completed`) and dispatches the next review.
- A clean design review (no open id, covered digest current) raises the design gate; after `approve` the implement
  stage is `ready`. A clean final-review confirmation round with a passing `verify-note` notifies "ready to commit";
  commit, push, pull request and merge are the owner's own requests as before this spec. The final-review graph of R65
  holds, with "writer: response" read as a `ready` writer stage [E11]; T085 follows that graph.
- `start --stage design-review` (owner) creates a review transition without a prior completion (its `parent` is null,
  dispatch rule 3 accepts a seed) [J01]; a design response before the first approval is a writer stage like any other
  and needs no approval [J01].
- A design change after approval reopens the design gate before any later review run (R64's approval scope).
- **Implement phases**: after approval the implement stage is `ready` with no fixed phase; the writer's `complete
  --stage implement --phase <n>` names the phase (any phase not yet completed whose earlier phases are checked off in
  tasks.md); when n is the last implement phase of tasks.md (the last phase that is neither owner-started nor the dry
  run; Phase 7 for this spec) the final-review run follows, otherwise the implement stage is `ready` again. This
  replaces the seeded `resume` for work done by hand (Phase 8 of this spec).

## R74. Owner commands and hooks without a pinned copy (amended by R83, R84)

**Decision**: `tools/handoff.py` runs from the checkout for every command [E02, E05]. Owner-only commands keep the
guard of R35 and R56 (interactive console, no run marker, no `claude.exe` or `codex.exe` ancestor, the typed word); it
is a guard against mistakes, not a boundary: an interactive agent the owner lets run shell commands could imitate the
owner, which the rule book states; Claude Code's and Codex's permission prompts protect the owner there. **Control
change**: `on` records the SHA-256 of every control file (`tools/handoff.py`, `tools/agent_hooks.py`, the hook
configurations, the prompts); dispatch compares them and raises a `control-change` gate on a difference; only the
owner's `on` (after reading the listed changes) releases it. The hook bootstrap runs the checkout's
`tools/agent_hooks.py` (or the probe), forwarding extra arguments such as `--variant` [H04]; under the run marker every
hook exits 0 without work, so a read-only review run needs no hook to write [G02, J02].

## R75. Review run lifecycle (amended by R80)

**Decision**: states `pending -> claimed -> launching -> launched -> acknowledged -> completed`; the acknowledgement is
the first model event in the run's own stream, read by the wrapper [E16]. A failure before acknowledgement (spawn
error, login, quota, exit without acknowledgement, 10 minutes) returns to `pending` with a new attempt, retried at most
every 10 minutes; a review run writes nothing, so a retry is always safe [C12]. A failure after acknowledgement is
`failed`. The data-model state diagram is the one source of these rules. The child runs in a kill-on-close job for
cleanup (created suspended, assigned, resumed; no security claim) [E06, F02]. A reported refusal with or without a
valid table raises a `permission` gate: `resolve --retry` (new attempt) or `--fail`; the owner can also do the review
interactively and finish it with `complete --stage <review stage>`, which validates the review file and runs no check
[C05]. A review completion is stored as `review-<transition>-<attempt>` without a session or turn [F05]. Transition ids
leave out the generation; `on` re-checks pending work and keeps its ids [J03]. The snapshot is taken twice and retaken
until both agree [J07].

## R76. What the round-6 findings become

**Decision**: closed by R71 (the mechanism is withdrawn): C04, C06, D01, E04 (writes and shell are unavailable; reads
stated in R72), E16 (only interactive bindings remain), F02, F07, H01, H02, H03, H07, J04, J06. Answered by a change:
C05, C07, C12, E02, E05, E11, F03, F05, J01, J02, J03, J05, J07 (R72-R75); H04 (R74); H05 (a named test that a later
response leaves `evidence.md` byte-identical, T059); J08 (T006 split into the owner's run and the writer's record).

## R77. Probe after the narrowing

**Decision**: T006 keeps the hook probe and the CLI facts and drops every low-integrity experiment: the owner runs
each review profile once on the throwaway repository (a valid review, an empty result, a refused write, a prompt that
needs a shell or web tool) and saves the help texts; the writer records the sanitized facts in a separate task.

## Design review round 7 (Codex, 2026-12-14)

R78-R84 answer the sixth design re-review (`.dev/reviews/004-codex-collaboration-7.md`, response in
`-7-response.md`, ids in brackets). They complete R71-R77; where they differ, they win.

## R78. Pickup of a ready writer stage

**Decision** [K01, K02, K17, H05]: a `ready` writer stage is **picked up** only by an owner prompt: the first
UserPromptSubmit in a session of the writer agent after the stage became `ready` records `Transition.picked_up`
(session id, turn, time). `complete` of that stage is accepted only from that session and from that turn or later; a
turn that was already running when the stage became `ready` cannot complete it [K01]. While a stage is `ready`, every
UserPromptSubmit and SessionStart of the writer agent shows it with its prompt (the same text as `status --prompt
<id>`), not only when something changed [K02]. `status --prompt` is logged as a relay event; `verify-dry-run` requires
for the SC-007 chain a pickup by an owner prompt and no relay event for that transition [K17]. The evidence cutoff of
R69 is the first final response's pickup: `evidence.md` lists the logged transitions up to that pickup [H05].

## R79. Completion contract

**Decision** [K03, K04, K18, K11]:
- `complete --stage <stage> [--phase <n>] --artifact <path>...`; `Completion.phase` records the implement phase. For
  implement the artifacts are at least `tasks.md` (its checkboxes show the phase); a phase already completed is
  refused, also after a restart (replayed from the log) [K03]. T083 names `--artifact
  specs/004-codex-collaboration/tasks.md`. An Owner task of an earlier phase counts as checked off once the writer has
  checked it after the owner reported it done (Phase Rules).
- The first stage of a spec (specify) needs no transition: `complete --stage specify` is accepted when the spec has no
  transition yet; its Completion has no parent and creates the expectations review [K04].
- Interactive completions carry the token only; `request_hash` is withdrawn (it belonged to run requests) [K18].
- A writer edit after `complete` and before the first review of that completion invalidates the completion (snapshot
  and CheckRecord differ); a new `complete` is needed. A changed-path review applies only after a full review of an
  earlier snapshot of the same stage [K11].

## R80. Review run outcomes and recovery

**Decision** [C05, C12, E11, K08, K09, K13]:
- **Order of decisions at exit**: (1) a changed snapshot or changed watched path -> `failed` (before acknowledgement
  too; never retried) [C12]; (2) a refusal reported anywhere in the stream (also before the first model event) ->
  `permission` gate [C05]; (3) no acknowledgement -> `pending` (retry); (4) a valid table -> completed and the graph's
  one successor (design gate, `ready` writer stage or "ready to commit"; never a `ready` stage on a clean design review
  or a clean confirmation round) [E11]; (5) otherwise `failed`.
- An owner's interactive `complete` of a review names the gate (`--gate <gate id>`) and is refused for a superseded
  gate [C05]. A run that ends waiting for input (the host's approval prompt in non-interactive mode) is a refusal.
- **Acknowledgement** [K08]: Claude `stream-json`: the first event of type `assistant`; Codex `--json`: the first
  `item.started` or `item.completed` of an agent message, reasoning or command item. System, init and turn-start events
  do not count. Tests replay sanitized captured streams of both hosts (T006). A wrapper that dies before the
  acknowledgement is logged leaves `launched`; recovery ends the child and returns it to `pending` (one more paid start
  at most every 10 minutes, stated in the rule book).
- **Crash recovery** [K09]: before creating the review file the wrapper logs its planned name; recovery finds the file,
  validates it and continues to the same outcome; notifications are sent once per logged outcome.
- **Watched paths** [K13]: besides the snapshot, the wrapper compares a manifest of `.dev/reviews/`, `.dev/checks/`,
  `.dev/handoff/` and the files of `.codex/` and `.claude/` before and after; paths that interactive sessions write
  (`.dev/session/`, `.dev/hooks/`, `.dev/logs/`, `.godot/`) are not compared, because the hosts' read-only limits
  already refuse writes there and the comparison is detection only (rule book).

## R81. Rounds per stable id

**Decision** [K10]: a round counts every review in which an id is `Open`, whatever its earlier disposition; an id
`Open` in a third round of the same stage is escalated at once, before the writer's response to that round (R15, R28
amended): the chain stops at `round-limit` for that id while the other ids are answered in the same response.

## R82. Gates of the writer and the busy state

**Decision** [K12, K05]:
- `gate --gate question|playtest --reason <text>` creates a gate of that kind on the writer's transition (`ready` ->
  `gate`); the owner's next prompt in that session picks it up again (`gate` -> `ready`, picked up); the Stop of a
  turn that ends at a gate sets the session `awaiting-owner`, never `idle`.
- **Control change** [K05]: a pending review whose control files differ goes `pending -> gate (control-change)`; the
  owner's `on` releases it to `pending` when the snapshot and artifacts are still valid, else to `stale` (a new writer
  `complete` is needed, since a tracked control file changes the snapshot).

## R83. Effective configuration and hooks of review runs

**Decision** [C06, C07, K07, K14]:
- **Identity** [C07]: PermissionVerification adds `config_hashes`: SHA-256 of every configuration layer that applies
  to the run (Codex: the user `config.toml`, the project `.codex/config.toml` when trusted, managed settings when
  present, the user and project hook files; Claude: managed settings when present). A changed hash makes the pass stale.
- **No integrations** [C06]: the start check refuses a Codex review run when its effective configuration names any MCP
  server or plugin (read from `codex mcp list` and the configuration files) after the `-c mcp_servers={}` override;
  `verify-permissions` runs with a recording MCP server configured in a throwaway configuration and requires that it
  receives no connection.
- **Hooks** [K07]: the bootstrap checks `FRED_HANDOFF` first and exits 0 before running git or importing anything; a
  Codex review run is refused when a user, managed or plugin hook file exists that is not the project's
  `.codex/hooks.json` (recorded in `config_hashes`).
- **Trust** [K14]: review runs need no hook (hooks are inert under the marker), so dispatch rule 6 no longer requires a
  Codex heartbeat; guard trust matters only for interactive sessions.

## R84. Control-change detection, owner-facing limits and task bookkeeping

**Decision** [K06, K15, K16, F03]:
- **Control change** [K06]: the comparison runs inside the checkout's own code, so it detects accidental changes; it is
  not a boundary against altered handoff code, which the rule book states next to the owner-guard limit. The
  inventory is the constant `CONTROL_FILES` of `tools/handoff.py` (its own file, `tools/agent_hooks.py`, every project
  module either imports, found by an import walk test, the hook configurations and the prompt templates).
- **Owner-facing limits** [K15]: quickstart and the output of `on` state before activation that review runs can read
  what the owner's account can read and that their model service sees it; `verify-permissions` runs only against a
  throwaway repository in the control state, never the checkout.
- **Verification by host** [F03]: Codex read-only may run read-only shell commands (allowed); its sentinels are a
  refused write and refused network access. Claude: a write or shell tool absent from `--tools` counts as
  `unavailable` (pass), a host refusal as `refused` (pass), an allowed effect fails. T006 passes `--settings` too.
- **Tasks** [K16]: `T073` loses `[P]` (it and T075 both touch `AGENTS.md`); in Phase 8 an Owner task may contain the
  writer's work that the owner starts in Claude's session, and T081, T084 and T085 name the owner's start; the writer
  checks off an Owner task when the owner reports it done.
- **Dry-run verdict** [K17]: T084 runs `verify-dry-run` on the chain up to its own pickup before it changes `TODO.md`
  to done; T086 runs it again on the whole chain.

## Design review round 8 and the owner's acceptance of residual risk (2026-12-14)

## R85. Residual findings of round 7, accepted by the owner

The seventh design re-review (`.dev/reviews/004-codex-collaboration-8.md`) left 25 open ids (6 critical); open ids
stayed at 25 and critical ones rose from 5 to 6, so the writer stopped under the three-rounds rule and reported. On
2026-12-14 the owner chose to **accept the residual risk and go to design confirmation**: no further design-review
round; each id is either a **stated limit** (written into the rule book's limits next to R72 and R84) or an
**implementation case**: the named test task adds the suggested test of the review file, and the implementation
follows the intended handling below. The cases are folded into data-model.md, the contracts, quickstart.md, the spec
(K14) and the
named tasks; where they differ from an earlier R section, R85 wins. A pickup means an owner prompt that begins with
`continue`
(the ready prompt says so); any other prompt (a status request, `wait`, a failure report, a question) leaves the
stage or gate as it is. The response file records every id as `Escalated` with the owner's decision.

| ID | Severity | Kind | Intended handling | Task |
| --- | --- | --- | --- | --- |
| C05 | High | case | `complete --gate <gate id>` on a permission gate needs no pickup; it is bound by the token of the interactive session that runs it | T054, T055 |
| C06 | Critical | limit | managed, inline or policy hooks of Codex that leave no hook file are not detected; the owner's machine has no device management | T058 |
| C07 | High | limit | the throwaway repository verifies the profile, not the checkout's trust and directory layers; the checkout's layers are hashed at each start | T058 |
| K01 | Critical | case | a pickup is recorded only for an owner prompt that begins with `continue`; other prompts leave the stage `ready` | T055, T060 |
| K03 | High | case | `complete --phase <n>` is refused while a non-Owner task of phase n is unchecked | T054 |
| K05 | High | case | a review that becomes `stale` returns the writer stage to `ready` with a new transition; the earlier completion stays in the history | T055 |
| K06 | High | case | `CONTROL_FILES` also lists every prompt template and hook configuration; an omission test covers each | T053 |
| K07 | High | case | the bootstrap imports only the standard library before the marker check, no project module; Claude hook entries all use the bootstrap | T010, T060 |
| K08 | High | case | acknowledgement is classified by the nested `item.type` of Codex events; T006 keeps event and item types | T006, T056 |
| K09 | High | case | crash points before create, mid-write, after replacement and around the notice are replayed; the notice may repeat (at least once) | T056 |
| K10 | Critical | case | an escalated row gets the disposition `Escalated` and no answer; the other rows of that round are answered; the `round-limit` gate is raised in that round, not only on clean rounds; rounds count appearances of the id | T057 |
| K11 | High | case | an invalidated completion returns the stage to `ready`; a new `complete` and one full review follow | T054 |
| K12 | Critical | case | a question or playtest gate is released only by an owner prompt that begins with `continue`, as for K01 | T055, T060 |
| K14 | High | limit | review runs have inert hooks, so guard trust does not decide their start; interactive pickups show guard trust in `status` (User Story 4 scenario 7 applies to writer stages) | T058 |
| K17 | High | case | `verify-dry-run --until pickup` checks the chain up to the first final response's pickup; without it, the full chain | T059 |
| L01 | High | case | `forget-session` releases a pickup; the next continue prompt in a new session of that agent picks the stage up | T055 |
| L02 | Critical | case | recovery of a `launched` run applies the exit order to the captured stream and the after-comparison before returning it to `pending` | T056 |
| L03 | High | case | a non-zero exit, an error, a quota stop or `off --stop` fails the run even with a valid table | T056 |
| L04 | High | case | the transition id includes the parent id | T055 |
| L05 | High | case | the seed counts the migrated rounds and earlier owner decisions; the next review file takes the next free number | T045, T057 |
| L06 | High | case | a refusal at activation (integrations configured) is a valid outcome of T080: the owner removes them or stops the dry run | T058, T080 |
| L07 | Critical | limit | managed settings of Claude can add capabilities that the review profile cannot see; the owner's machine has none | T058 |
| L08 | High | limit | evidence shows the hook delivery and the absence of a relay command, not the absence of pasted text | T059 |
| L09 | High | case | a design gate raised by drift admits `start --stage design-review` for a correction review before re-approval | T055 |
| L10 | Medium | case | T062 includes `--gate`, T063 cites R80 and R81, the quickstart's manual recovery names the gate id | T062, T063 |

## Design review round 8 follow-up: the review call (2026-12-14)

## R86. Review call instead of background handoff

**Decision** (owner, 2026-12-14): the writer asks the reviewer for a review with `tools/review_call.py` in its own
session (contracts/review-call.md). The reviewer's bundled CLI runs once, synchronously, read-only (Codex `exec -s
read-only --ephemeral` without MCP servers or web search; Claude `-p` with `Read,Grep,Glob` only, `dontAsk`, no
setting sources, no MCP), with `FRED_HANDOFF` set so the project hooks exit at once. The command compares the
revision (HEAD and a hash of the working-tree changes) before and after and records the review file only when it is
unchanged and the final message holds a review table. Nothing runs in the background; the writer answers in the same
session; commit, push, pull request and merge stay the owner's requests.

**Withdrawn**: the background handoff and everything built for it: R10-R17 where they start agents or dispatch,
R23-R28, R34-R85 (control state, run wrapper, locks, acknowledgement, gates and their commands, `ready` and pickup,
`verify-permissions`, `verify-dry-run`, `agent_answers.py`, `handoff.py`, the run-marker refusals of the git hooks).
Where an earlier section and tasks.md differ, tasks.md and R86 win. Kept: R1-R9, R18-R22, R29-R33 where they concern
the rule book, guards, review files, trailers and the roadmap, R41-R44 for review files and guards.

**Rationale**: the owner relays no text, which was the need; the read-only boundary is the host's own sandbox, as in
an interactive session; seven design re-reviews of the background handoff did not converge.

**Alternatives**: a two-way MCP bridge (a third-party package with full permissions, no owner gates; rejected); the
background handoff of R71-R85 (withdrawn).

## R87. Scope reduction after the probe (owner instruction 2026-12-14: "fast, no wasted time or tokens")

**Decision**: the probe recorded no Codex hook run (`evidence.md`): the VS Code extension has no `/hooks` command and
Codex runs project hooks only with persisted hook trust. So:
- Withdrawn: `tools/agent_hooks.py` and its tests, the Codex payload readers in `gdscript_hook.py`,
  `reply_language.py` and `session_hooks.py`, the owner trust step (T010-T012, T023-T031, T033). Every Codex guard
  row is `manual` (or `unavailable` for PreToolUse) with a written fallback in `AGENTS.md`.
- Kept: the probe in `.codex/hooks.json` as a diagnostic; if it ever runs, the guard rows are revisited.
- Added (written by Codex): `tools/peer_notice.py`, a local status of at most 800 characters that the other agent's
  next prompt shows once with a verification code; data only, it starts nothing.
- Not implemented: the SHA-256 approval constant for the text of `CLAUDE.md` (R44); `agent-setup` checks its
  headings instead, and the text is reviewed in the pull request.
- `tools/commit_trailer.py` checks one writer per commit and a noreply author; the control-state writer rule of R30
  is gone with the control state (R86).

**Rationale**: the owner asked for the shortest path to a working review call; code for hooks that cannot run would
be untested by the real host.
