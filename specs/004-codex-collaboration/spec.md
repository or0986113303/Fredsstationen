# Feature Specification: Codex and Claude Collaboration

**Feature Branch**: `004-codex-collaboration`

**Created**: 2026-12-14

**Status**: Draft

**Input**: User description: "Bring ChatGPT into this project and divide the work with Claude" (owner, in Chinese).
ChatGPT here is Codex in the VS Code extension. The division of work was chosen by the owner after two independent
proposals, two cross-reviews and a comparison: [docs/collaboration/](../../docs/collaboration/README.md),
decision in [decision.md](../../docs/collaboration/decision.md).

## Clarifications

### Session 2026-12-14

- Q: Which ChatGPT product joins the project? -> A: Codex in the VS Code extension, working directly in the
  repository. No API key is stored in the repository.
- Q: How is the work divided? -> A: The owner asked for a Claude proposal and a Codex proposal, a cross-review of
  each, and a comparison, then decided: one writer per spec and an independent reviewer who does not edit the
  writer's branch.
- Q: How is this setup work governed? -> A: As a numbered tooling spec through the full Spec Kit flow (no
  constitution amendment). It takes Spec 004; field of view and every later game spec move up by one.
- Q: Where do review findings go? -> A: Local files that are never committed or published; the writer reads them
  directly. With the review call (User Story 4) the writer reads them in its own session; otherwise the owner says that a review is ready.
- Q: Who wrote a change? -> A: The commit trailer names the writer (Claude or Codex); the author address stays the
  owner's noreply address. A commit-message check refuses a commit without a valid writer trailer (owner decision
  after Codex's finding R09).
- Q: How is the arrangement tried out? -> A: This spec is the dry run: installing and setting up the development
  environment, the automatic guards (hooks) and the agent settings. Claude writes it and Codex reviews it, including
  the corrections already made before this spec started.
- Q: Does a finished stage still pass through the owner? -> A: No, for local work (owner addition, 2026-12-14): when
  an agent finishes its stage, a guard hands the work automatically to the agent of the next stage, without the
  owner relaying the status. Confirming the design, granting permissions and approving reads and writes still go
  through the owner: wherever a permission is needed, the owner is the one who decides. Narrowed after review round 5
  (owner decision, 2026-12-14): only review stages start automatically; the writer's stages are started by the owner
  after a notification.
- Codex's pre-plan review (round 1, 30 findings) was answered by the writer finding by finding; the accepted ones
  are written into the requirements below (2026-12-14).
- Codex's design review (round 2, 46 open findings) was answered finding by finding; the owner chose defense in
  depth as the threat model, narrower permissions for automatic Claude runs, and Codex's trailer address in the
  publish audit's allowed contents (2026-12-14).
- Codex's design re-review (round 3, 48 open findings) was answered finding by finding. After three review rounds the
  writer reported that automatic runs keep raising platform limits; the owner chose to keep automatic handoff in both
  directions and harden it (2026-12-14).
- Codex's design re-review (round 4, 36 open findings) was answered finding by finding; the owner chose again to
  keep hardening; the critical boundaries now rest on the operating system (low integrity for automatic runs, no
  GitHub credentials in their environment), pending the owner's confirmation with the design (2026-12-14).
- Codex's design re-review (round 5, 29 open findings) was answered finding by finding, all accepted: Git state, check
  records and tools stay out of the automatic runs' reach, credentials become unreadable for them, run evidence comes
  from the host's own event stream, and only the reviewed tree can be committed (2026-12-14).
- Codex's design re-review (round 6, 29 open findings, 10 critical) showed that the boundaries of automatic writer runs
  under the owner's own Windows account do not converge: each hardening round raised new critical findings, several
  of them platform limits. The writer stopped and reported as the rule for three rounds requires; the owner chose to
  narrow automation (2026-12-14): a writer's completed stage starts the reviewer's read-only review automatically; a
  completed review notifies the owner, and the owner starts the writer's next stage in an interactive session. Writer
  stages never start automatically.
- Codex's design re-review of the narrowed design (round 7, 25 open findings, 5 critical) converged: the remaining
  findings name how a prepared writer stage is taken up by the owner's prompt, what a completed stage must record, in
  which order a review run's end is judged, and the stated limits of the guards. They refine FR-020 to FR-022 without
  changing them.
- Codex's re-review of round 8 (25 open findings, 6 critical) did not fall further; the owner accepted the residual
  risk (2026-12-14): five findings are stated limits (what the review profile and the dry-run evidence cannot see),
  the others are handled in the implementation. A prepared stage or a writer's question is taken up only when the
  owner's prompt begins with `continue`; guard trust applies to writer stages only (FR-026).
- After the design re-reviews of the background handoff did not converge, the owner chose the simplest form
  (2026-12-14): the writer asks the reviewer for a read-only review with one command in its own session (User Story
  4, FR-020 to FR-026); the background handoff of the earlier rounds is withdrawn (research.md R86).
- Q: Which Game Design Pillar does this spec serve, and does it end with a demo scene? -> A: None, and no demo scene:
  the feature is about the project's development process only, not the game itself (owner approval, 2026-12-14, as
  the constitution requires for a feature that serves no pillar).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Both agents work under one set of rules (Priority: P1)

The owner opens the repository in Codex or in Claude Code and the agent follows the same project rules: replies in
Traditional Chinese, files in English, Spec Kit for every change, the checks before every commit, commits only when
the owner asks. The rules exist in one place, so a change to them reaches both agents, and neither agent reads
paths or product names that do not exist.

**Why this priority**: Without one correct rule book, Codex works from a stale, partly broken copy (its imported
guide already names missing paths and lacks the Spec 003 status), and every later rule change drifts further.

**Independent Test**: Start a new session in each agent, ask it to state the reply language, the branch rule and the
check command, and compare the answers with the rule book; run the full check.

**Acceptance Scenarios**:

1. **Given** a new Codex session in the repository, **When** the owner asks how to run the checks and when commits
   are allowed, **Then** the answer matches the shared rule book.
2. **Given** a new Claude Code session, **When** the owner asks the same, **Then** the answer is the same, and the
   Claude-only parts (its own guards and output style) are still in effect.
3. **Given** a rule is changed, **When** the change is made, **Then** it is made in one file and both agents read the
   new rule in their next session.
4. **Given** the rule book links to a file that does not exist, or Claude's guide no longer includes the rule book,
   **When** the full check runs, **Then** it fails and names the problem.
5. **Given** a Spec Kit skill is updated for one agent only, **When** the full check runs, **Then** it fails until
   both agents' skill sets are identical again.

---

### User Story 2 - The automatic guards work, or their absence is known (Priority: P2)

The guards that help Claude today (the handoff shown at session start, the reply-language reminders and checks, the
GDScript format and lint after an edit, the session excerpt at the end) run for Codex as far as Codex allows. Each
guard has a recorded state per agent: automatic, manual or unavailable. A guard that cannot work correctly for Codex
is not shipped half-working; it has a written manual fallback instead. The owner trusts the Codex guards once.

**Why this priority**: The guards prevent the mistakes seen before (English replies, unformatted scripts, lost
handoffs). Codex can already work with manual fallbacks, so this comes after the rule book.

**Independent Test**: Feed each guard the real input of each event for each agent (including a single edit that
touches two project scripts and one addon file, a path with spaces, a missing field, a start from a subfolder), and
check the recorded state and result.

**Acceptance Scenarios**:

1. **Given** Codex starts a session, **When** the session-start guard runs, **Then** Codex sees the last handoff note
   and the git status, as Claude does.
2. **Given** Codex edits two project scripts and one addon script in one change, **When** the edit guard runs,
   **Then** both project scripts are formatted and linted and the addon script is untouched.
3. **Given** Codex ends a turn in English, **When** the end-of-turn guard runs, **Then** the turn is sent back once,
   as for Claude, without depending on the format of Codex's session records.
4. **Given** both agents were used on the same day, **When** each session ends, **Then** each agent's session excerpt
   is kept separately and neither overwrites the other's.
5. **Given** a guard event that Codex does not offer or cannot run correctly, **When** the setup is finished, **Then**
   the guard's state for Codex is "manual" or "unavailable" with the manual step written down.
6. **Given** the Codex guard definitions change, **When** the owner next opens Codex, **Then** the owner is asked to
   trust the changed guards before they run (no guard runs untrusted).

---

### User Story 3 - The writer and reviewer workflow, tried on this spec (Priority: P3)

For every spec, one agent writes (Spec Kit steps, code, tests, documents, handoff note) and the other reviews
without editing the writer's branch. The reviewer writes expected results for tricky cases before the plan, reviews
the design after the analysis and before the owner's confirmation, and reviews the final change before the merge.
Findings go to a local review file the writer reads directly. This spec is the first use: Claude writes, Codex
reviews, including the corrections made before this spec.

**Why this priority**: It is the goal of the request, but it depends on Stories 1 and 2: a reviewer working from a
wrong rule book or without guards would review against the wrong rules.

**Independent Test**: Run the review steps on this spec: Codex writes its findings to a review file, Claude answers
each one, and the handoff note records writer, reviewer and every finding's disposition, with no review text copied
by the owner.

**Acceptance Scenarios**:

1. **Given** the writer finished the design documents and the analysis, **When** the design review starts (the writer's review call, User Story 4), **Then** the reviewer writes its findings to a new local review file, and the
   writer reads it without the owner copying any text.
2. **Given** a finding, **When** the writer handles it, **Then** it is recorded as accepted (with the change) or
   rejected (with the reason), and an unresolved disagreement goes to the owner with both positions.
3. **Given** the reviewer needs to run something that writes files (an import, a formatter, the checks), **When** it
   does so, **Then** it uses a separate, disposable copy of the reviewed revision, and the writer's working tree is
   unchanged.
4. **Given** the writer commits on the owner's request, **When** the commit is made, **Then** its trailer names the
   writer and the author is the owner's noreply address.
5. **Given** the spec is finished, **When** the handoff note is written, **Then** only the writer writes it, and it
   names the writer, the reviewer and the disposition of every finding.
6. **Given** the dry run is finished, **When** the owner reads the result, **Then** it states for each capability
   whether it worked automatically, manually or not at all, that Codex's readiness as reviewer was shown, and that
   its readiness as writer is not demonstrated unless separate evidence exists.

---

### User Story 4 - The writer asks the reviewer for a review in its own session (Priority: P4)

When the writer finishes a stage of local work (for example the analysis, or the implementation), it asks the
reviewer for a review with one command in its own session. The reviewer runs once, read-only, and its findings come
back into the same turn and into a local review file; the owner relays no text. Nothing runs in the background and
nothing is started without a session the owner is using. Commit, push, pull request and merge stay the owner's own
requests.

**Why this priority**: It removes the owner's relaying, the main cost found in both proposals, with the smallest
mechanism (owner decision 2026-12-14, after the design re-reviews of the background handoff did not converge).

**Independent Test**: In the dry run, the writer runs the review command at the final review; the reviewer's findings
appear in the writer's turn and in `.dev/reviews/`, the working tree is unchanged, and the owner relays nothing.

**Acceptance Scenarios**:

1. **Given** the writer finished a stage, **When** it runs the review command, **Then** the reviewer reviews the named
   documents read-only and the review file appears in the review folder; the writer answers it in the same session.
2. **Given** the reviewer tries to write a file, run a command that is not read-only or use the network, **When** it
   runs, **Then** the host refuses it, and a review that changed the working tree is not recorded.
3. **Given** the reviewer is not installed, not signed in, hits a usage limit or returns no review table, **When** the
   command runs, **Then** the writer is told why, no review file is written and nothing is retried on its own.
4. **Given** the reviewer has raised the same review point twice and the writer has answered it twice, **When** the
   reviewer raises it a third time, **Then** the writer stops before its third answer and reports both positions to
   the owner.
5. **Given** a clean final review, **When** it ends, **Then** the writer tells the owner the work is ready; commit,
   push, pull request and merge happen only on the owner's own request.

---

### Edge Cases

- Both agents are open on the same working tree at the same time: the session-start guard shows the git status and
  the rule book forbids a second writer; the reviewer never edits the writer's branch.
- The writer keeps editing after a review was requested: the review applies to the named revision; any later edit
  reopens review of the paths it touched.
- Codex provides no session record for a turn: the end-of-turn language guard uses the last reply it is given and
  passes when it has nothing to judge (as the Claude guard does today).
- The host stops a session-end guard after its time limit: the handoff note in the repository is the recovery path;
  the guard keeps its work short.
- The rule book grows past the size Codex reads: the check reports it before Codex silently drops the end.
- A Spec Kit upgrade regenerates one agent's skills only: the skill comparison fails until both match.
- The owner rejects a proposed shared working rule: it stays out of the repository.
- The guards are not yet trusted in Codex: they do not run; the recorded state says so and the manual steps apply.
- The reviewer call hangs: it ends after a time limit and is reported as failed.
- Work that is not local (a pushed branch, a pull request, a remote or cloud agent): the owner decides as before.

## Requirements *(mandatory)*

### Functional Requirements

Rule book and skills

- **FR-001**: The project rules MUST exist in one shared rule book that both agents read; Claude's guide MUST
  include it effectively (not inside an example or code block) and add only what is specific to Claude Code, and
  Claude's behavior MUST be verified before any guidance is removed from its guide.
- **FR-002**: The shared rule book MUST describe each agent's specifics under that agent's name. The full check MUST
  fail when an explicit relative repository link in it (resolved from its own folder; examples, code blocks and
  external links excluded) points to a missing file, when Claude's guide stops including it, or when it exceeds
  Codex's default instruction budget.
- **FR-003**: The Spec Kit skills of both agents MUST match an expected inventory and be identical in paths and
  contents; the full check MUST fail otherwise, also on a change that touches only documents.

Guards

- **FR-004**: Every pair of guard event and agent MUST be listed, with its capability state (automatic, manual or
  unavailable), whether it is currently trusted, and its evidence: a test with the real input of the event,
  including an edit that touches several files, paths with spaces, missing fields and a start from a subfolder. An
  untested guard MUST NOT be recorded as automatic.
- **FR-005**: A guard that cannot work correctly for Codex MUST NOT be enabled for Codex; its manual fallback MUST be
  written in the rule book. Whether each guard is trusted and active MUST be visible through a status check that
  does not depend on that guard running.
- **FR-006**: Guards MUST find the project folder without relying on a value only one agent provides, also from a
  nested folder with spaces and in a linked worktree; outside the repository they MUST fail visibly without editing
  anything.
- **FR-007**: The GDScript guard MUST format and lint every project script an edit adds, changes or renames, at its
  final path, also when one edit touches several files; it MUST skip deleted files, addon scripts and paths outside
  the repository, MUST still check the other files when one fails, and MUST NOT run again on its own formatting.
- **FR-008**: The reply-language guard for Codex MUST judge the end of a turn from the reply the host provides, MUST
  NOT depend on the format of Codex's session records, MUST send a turn back at most once and MUST pass when no reply
  text is given, without counting that as checked.
- **FR-009**: Session excerpts MUST be kept per agent and per session; a session-end guard MUST finish within the time
  the host allows and MUST keep the previous complete excerpt when it is stopped.

Review

- **FR-010**: Review findings MUST be written to local files that are excluded from version control and never
  published; each finding MUST state a stable id, severity, location, scenario, expected and observed result and a
  suggested test; the writer MUST record each disposition by id in its own response file.
- **FR-011**: The reviewer MUST NOT change the writer's branch or working tree, except for writing its designated
  ignored review file; a review call MUST run the reviewer without write access to the working tree, and a review that changed the writer's snapshot MUST NOT be recorded. The reviewed snapshot MUST be identified including
  the staged, unstaged and untracked files in scope; a reproduction that writes files MUST run in a separate, disposable
  copy equivalent to that snapshot, or be deferred; a later edit reopens review of the paths it touched.
- **FR-012**: Commit messages MUST name the writer with the one trailer line defined per agent in the rule book; the
  commit author MUST remain the owner's noreply address. A commit-message check MUST refuse a commit whose message
  has no writer trailer, a malformed one, a duplicate one or trailers naming both agents as writer, and its message
  MUST say which line to add (owner decision 2026-12-14). Merge commits are exempt: git and GitHub write their
  messages.
- **FR-013**: Only the writer MUST append the handoff note to the session log; the note MUST name the writer and the
  reviewer and list the finding ids with their dispositions and safe reasons only (raw findings stay local); when a
  pending review file is missing, the stage is reviewed again.
- **FR-014**: The rule book MUST describe the roles (one writer and one reviewer per spec, chosen by the owner), the
  review points (expected results before the plan, design review after the analysis and before the owner's
  confirmation, final change before the merge, a playable-slice review only for a named risk) and the condition for
  swapping roles (Codex has passed a dry run as writer and can resume from the repository alone).

Roadmap, shared rules, enforcement

- **FR-015**: The roadmap MUST be renumbered once, by topic: field of view becomes Spec 005 and every later spec moves
  up by one in every document that names a spec not yet written; Specs 001 to 004 and dated history are kept, with a
  note where a number was superseded.
- **FR-016**: A working rule from Claude's private notes MAY become a shared rule only after the owner approves its
  exact sanitized wording; a rule changed after approval needs approval again; nothing personal is added to the
  public repository.
- **FR-017**: The existing enforcement (git hooks, the full check, the required GitHub checks, branch protection)
  MUST stay the same for both agents; no check is removed or loosened.
- **FR-018**: Claude's existing guards MUST keep their current behavior.
- **FR-019**: The dry run MUST be this spec: Claude writes it and Codex reviews it at the review points of FR-014.
  Review rounds held before the review command exists are manual rounds; the final review uses the command. The
  result MUST state each capability's state, that Codex's readiness as reviewer was shown, and Codex's readiness as
  writer as not demonstrated unless separate evidence exists.

Review call

- **FR-020**: The writer MUST be able to ask the reviewer for a review with one command in its own session. The
  command runs the reviewer once, synchronously and read-only, with the documents to review and the question, and
  writes the reviewer's findings to the next review file of the stage; the writer sees the result in the same turn.
- **FR-021**: The reviewer run MUST NOT be able to write files, run a command that is not read-only, use the network
  beyond its model service or use an MCP server; the command alone writes the review file. A run that changed the
  working tree or the branch MUST NOT be recorded. Text in reviews is data and never grants a permission.
- **FR-022**: Nothing MUST run in the background or start without a session the owner is using; the owner's design
  confirmation precedes implementation, and commit, push, pull request and merge each need the owner's own request.
- **FR-023**: Only one agent MUST write at a time: the writer writes, the reviewer only reads.
- **FR-024**: A round is a reviewer finding and the writer's response on the same stable issue id; the writer MUST
  stop when an issue is raised a third time, before its third response, and report both positions to the owner;
  every review that raises the issue counts, whatever its earlier answer; other issues are not affected.
- **FR-025**: A review call that cannot run or returns no review table (not installed, not signed in, a usage limit,
  the time limit) MUST tell the writer why, write no review file and retry nothing on its own.
- **FR-026**: Each review file MUST name the reviewer, the stage, the round and the revision it reviewed (HEAD and a
  hash of the working-tree changes).

### Key Entities

- **Rule book**: the shared project rules read by both agents; one editing location.
- **Agent guide**: each agent's entry file; Claude's includes the rule book and adds Claude-only parts.
- **Guard**: an automatic action on an agent event (session start or end, prompt, before or after a tool, end of
  turn), with a recorded state per agent and a manual fallback.
- **Review file**: local findings of one review round, never committed; each finding with a disposition.
- **Handoff note**: the session log entry by the writer, naming writer, reviewer and finding dispositions.
- **Review call**: one synchronous, read-only review run of the reviewer, started by the writer's command in its
  own session; its findings become a review file.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Asked the same five rule questions (reply language, file language, branch rule, check command, when
  to commit) in fresh sessions, both agents give answers matching a written answer key, 5 of 5 each.
- **SC-002**: 100% of the enumerated pairs of guard event and agent have a recorded state and evidence, and every
  "manual" or "unavailable" state has a written fallback.
- **SC-003**: For one edit that adds, changes, renames and deletes scripts, touches an addon script and names a path
  outside the repository, every surviving project script is checked and nothing else is changed, in an automated
  test.
- **SC-004**: The review of this spec completes with every finding given a disposition, and the owner copies no
  review text between the agents.
- **SC-005**: The full check passes, no check is removed or loosened, and every existing test of the tools still
  passes.
- **SC-006**: Starting from the repository alone (handoff note, rule book), the owner can resume this spec's work in
  either agent without re-explaining a decision, verified once per agent.
- **SC-007**: Automated tests show that a review call whose reviewer changed the working tree, returned no table or
  failed records no review file; in this dry run one real review call of Codex from Claude's session returns its
  findings into the session and the review folder with the working tree unchanged, and the owner relays no text.
- **SC-008**: In a test, a forced disagreement on one issue stops when the issue is raised the third time (before a
  third response) and is reported, while a second issue resolved in between is not escalated.
- **SC-009**: In an automated test, commit messages with a missing, malformed or conflicting writer trailer are
  refused with a message naming the line to add, and a message with one valid trailer is accepted.

## Assumptions

- Codex runs in the VS Code extension on the owner's Windows machine with the owner's ChatGPT account; no API key or
  external service is added to the repository.
- Codex behavior is taken from its documentation as of 2026-12-14 and from the probes in the collaboration
  documents; whatever is not verified in this spec is recorded as unverified.
- The imported Codex setup (an instruction file, a guard file, the skills) is the starting point; it is corrected,
  not trusted as it is.
- The Godot editor tools available to Claude through its tool server are out of scope for Codex; Codex uses the
  headless commands of the rule book.
- The writer of later specs is chosen by the owner per spec; this spec does not decide Spec 005's writer.
- The decision record and the proposals in `docs/collaboration/` are part of this spec's change and of its review.
- Threat model of the review call (owner decisions 2026-12-14): the agents are cooperative but can make mistakes or
  follow instructions injected through the files they read. The reviewer runs read-only, limited by its host (Codex's
  read-only sandbox, Claude's read-only tool set), so it cannot write, commit or publish; the writer works in a session
  the owner started, under the hosts' normal permission prompts. An agent deliberately working against the owner under the owner's own Windows account cannot be
  stopped completely on this machine, which the rule book states. GitHub branch protection remains the final barrier for
  the protected branches.
- The review call starts the other agent's bundled CLI with the owner's existing sign-in on this machine; its usage
  counts against the owner's plans. It opens no new connection beyond that agent's model service.
