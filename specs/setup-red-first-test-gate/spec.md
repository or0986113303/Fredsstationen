# Feature Specification: Red-first test gate

**Feature Branch**: `setup-red-first-test-gate`
**Created**: 2026-12-21
**Status**: Draft
**Input**: Make test-first development verifiable and integrate Agent Hub (initially v2026.12.28, updated to develop d9e015d) in this tooling branch. Keep the game checkout in place and preserve product numbering.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Demonstrate the missing behavior (Priority: P1)

As a writer, I want to preserve what each new or revised test showed before implementation so a reviewer can distinguish a meaningful failure from a broken test run.

**Why this priority**: A passing final suite alone cannot show what the test detected.

**Independent Test**: Run a small suite against unchanged behavior with one failing example and one passing compatibility check.

**Acceptance Scenarios**:

1. **Given** a completed run, **When** the new example fails for the intended behavior, **Then** the writer can record its identity, revision and observed failure before implementing the change.
2. **Given** the compatibility check already passes, **When** the writer supplies a specific reason, **Then** it is recorded separately as expected-green and never counted as a failure.
3. **Given** only passing tests, skipped tests or a runner startup error, **When** a writer requests red evidence, **Then** the request fails and explains why.

### User Story 2 - Stop premature core edits (Priority: P1)

As a Claude Code writer, I want immediate feedback before a core edit would destroy the opportunity to observe the original failure.

**Why this priority**: A later reconstruction cannot establish the order of the original work.

**Independent Test**: Attempt the same core edit before and after recording the relevant failure.

**Acceptance Scenarios**:

1. **Given** missing, unrelated or outdated evidence, **When** Claude Code requests Write or Edit on a non-test file under `scripts/core/`, **Then** the file stays unchanged and the writer learns which evidence is needed.
2. **Given** valid evidence for the intended change, **When** the writer retries, **Then** the gate permits the edit and subsequent implementation edits for that change.
3. **Given** no evidence, **When** the writer edits tests or files outside core, **Then** this edit restriction does not intervene.

### User Story 3 - Review the proposed commit (Priority: P1)

As a maintainer, I want the same evidence standard for Claude, Codex and human commits, including work done without an editor guard.

**Why this priority**: Codex cannot rely on editor hooks in this workspace.

**Independent Test**: Propose two changed tests in separate suites with evidence for only one, then supply the missing record.

**Acceptance Scenarios**:

1. **Given** a partial record, **When** a commit is checked, **Then** it is blocked with the uncovered suite and test identified.
2. **Given** complete matching records, **When** the same commit is checked, **Then** this gate passes and existing checks remain mandatory.
3. **Given** an earlier commit on the branch added a test, **When** a later commit changes only documentation, **Then** the earlier test remains in scope and its matching record remains reusable.

### User Story 4 - Adopt staged collaboration safely (Priority: P1)

The maintainer can verify the active project, workflow and assignments before a handoff. A tooling
review can run on this setup branch during integration. Product branches retain their existing rules.

1. Given an active workflow but missing checkpoints, the integration reports both states separately.
2. Given a mismatched spec, incompatible mandatory hooks or absent trusted runners, the integration
   blocks dispatch without replacing existing branch creation, enrolling an empty runner set or
   changing another project's configuration.
3. Given completed integration, the team revisits each remaining roadmap topic under the active
   assignments and records independent findings, disposition and evidence for every topic.

### Edge Cases

- Identical test names in different suites require independent coverage. A renamed test counts as new.
- A later edit to a test file invalidates its previous fingerprint. Records for other files remain usable.
- Unstaged changes cannot supply evidence for different staged content. A missing comparison base or unreadable required record blocks the decision with a recovery instruction.
- A change containing only deletions or documentation relative to the base has no new test evidence obligation. Existing coverage rules still apply.
- For a missing class, first write a loadable test using a runtime file-existence assertion and
  dynamic loading after the assertion. Avoid a static reference or preload until the file exists.
  Keep the test meaningful by checking the loaded behavior too. No stub exception is granted.
- Freeze suite formatting before observation. If a later cosmetic edit invalidates coverage,
  restore the exact observed suite or leave the edit out of the proposal. Additional passing
  checks may be deferred to a future relevant red run, with an individual justification each.
  Restore lost records only from verified originals. Otherwise escalate the uncovered tests
  to the owner and keep the proposal blocked. A new unrelated failure cannot repair missing history.
- External fixtures and imported helpers are outside the suite fingerprint. Writers disclose
  changes to these inputs. Reviewers compare both revisions and require a new original observation
  for changed behavior or escalate the gap before approval.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The shared project rules MUST require writers to run changed tests before implementing their behavior, review the failure cause and preserve the result. A later reconstruction MUST be disclosed separately and cannot substitute for the original run.
- **FR-002**: Each red record MUST identify the work branch, pre-change revision, run time, covered core paths where applicable, suite, individual test outcomes and exact test file fingerprints. It MUST contain at least one observed failure of a changed test for the intended reason, with the writer's explanation.
- **FR-003**: A passing changed test MAY be covered only as expected-green in a qualifying run with a nonblank test-specific justification. Skipped, unexecuted and unexplained passing tests MUST remain uncovered.
- **FR-004**: Before either guarded operation in Story 2, Claude Code MUST require a current record linking the requested project-relative path to a failing test on this branch. Equivalent path spellings MUST give the same decision.
- **FR-005**: The shared pre-commit check named `red-evidence` MUST compare the proposed commit including earlier branch work against the common ancestor with `develop`. It MUST cover every added or modified game and development-tool test function, including renamed functions, using suite, test identity and proposed file fingerprint.
- **FR-006**: Multiple valid runs MAY jointly cover a change. Evidence from another branch, mismatched content or unrelated failures MUST grant no coverage. Later green runs MUST preserve valid historical failures.
- **FR-007**: A refusal MUST identify the affected path or test, cause and corrective action. A reviewer MUST be able to inspect failures and exceptions without personal paths, credentials or raw session transcripts.
- **FR-008**: The gate MUST preserve all existing checks, including the requirement for passing final tests. No product feature, gameplay change or roadmap renumbering is in scope.

- **FR-009**: Keep the existing review isolation, protected branch refusals and no-retry policy.
  Distinguish local review from native Hub approval. Require a clean transition to the next spec.
- **FR-010**: Check project identity, pinned version, current stage, role conflicts, runner pins and
  research hooks before native dispatch. Never infer quota approval from the existence of a plan.
- **FR-011**: Recheck roadmap entries 008 through 015 for dependencies, scope and acceptance after
  integration. Distinguish proposed changes from owner decisions and unreviewed entries from approvals.
- **FR-012**: Preserve Claude for architecture, implementation and fixes, Codex for initial review,
  test design and code review, and Antigravity for second review, acceptance and risk. Only the
  owner can reassign roles. Report every native mismatch by stage and block native dispatch.
- **FR-013**: Verify the old spec has closed with no active or uncertain work. Only an owner-approved
  operator may use a supported transition. Require a new binding for the new branch and spec,
  a fresh initial state, no inherited approvals and a receipt. Otherwise leave the old record
  intact, report the transition pending and retain the local review path.

### Key Entities

- **Run record**: A dated observation connecting a work revision and intended change to specific test results.
- **Test obligation**: A changed test in the proposed revision requiring a recorded failure or justified passing result.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In the three run scenarios, every genuine failure is traceable and zero passing, skipped or unstarted tests count as failures.
- **SC-002**: Both guarded operations reject all missing, stale and unrelated cases before any file changes and allow every matched retry.
- **SC-003**: Across all three writer types, a two-suite proposal with one uncovered test is rejected every time and passes this gate once fully covered.
- **SC-004**: For every refusal in the acceptance scenarios, a writer can identify the next corrective action from the refusal alone. A reviewer can distinguish all justified exceptions from observed failures without consulting chat history.

- **SC-005**: A synthetic second branch cannot silently use the first spec's enrollment. An
  incomplete installation issues no dispatch. A successful handoff has a verifiable receipt.
- **SC-006**: Eight roadmap decisions have independent review evidence before closeout.

## Deferred integration

The local gate and preflight can be accepted separately after passing local checks and peer
review. Commit, push, pull request and merge require the owner's separate instructions. On
native incompatibility the integration and roadmap review remain pending even if the local
changes merge. The project maintainer resumes T05 when a compatible release supports the
approved roles, mandatory hooks and safe spec transition. T06 follows a verified live handoff.
SC-005's positive receipt and SC-006 are required for integration closeout. A blocked
preflight or a local review supplies neither.

## Assumptions

- The gate supports cooperative writers. Writers attest to failure relevance and ordering where no edit guard runs. Commit coverage alone cannot prove chronology or detect omitted tests.
- The comparison uses the local development history. Enforcement requested here is local. Remote evidence publication and retrospective certification of existing tests are outside scope.
- Automated verification uses isolated project copies and simulated writer actions. No player demo is required.
