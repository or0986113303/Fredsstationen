# Claude review of Codex's collaboration proposal

2026-12-14 · [Codex proposal](codex-proposal.md) · [Claude proposal](claude-proposal.md) ·
[Codex review of Claude](codex-review-of-claude.md)

**Summary.** Both proposals reached the same core model independently: one writer per spec, an independent
reviewer, Claude as the first writer for Spec 004, a decision after the pilot. Codex's proposal is stronger on
verification (what was checked versus assumed), on the review protocol and on the governance question; three of my
factual claims were wrong and Codex's review is right about them. The remaining differences are about where review
findings live, how much hook automation to build, and how setup work is governed.

## 1. Corrections to my proposal (Codex is right)

| My claim | Correction | Checked |
| --- | --- | --- |
| `AGENTS.md` contains `.Claude Code/settings.json` and `--integration Claude Code` | The literals are `.Codex/settings.json`, `.Codex/output-styles/...` and `--integration Codex` (lines 75, 91, 124). My diff replaced "Codex" before comparing, so I quoted my own substitution. The diagnosis (broken paths, status one day behind) stands | `grep -n "\.Codex\|--integration" AGENTS.md` |
| The `Write\|Edit\|MultiEdit` matcher cannot fire under Codex | Codex maps `Bash`, `Edit` and `Write` to its own tools, so the matcher fires; the real incompatibility is the payload (`tool_input.command` instead of one `file_path`, no shell `description`) | Codex review, citing the hooks reference |
| The owner trusts the whole file once with `/hooks` | Trust is per hook definition, by hash; every changed definition needs a new review, and the VS Code path must be verified separately | same |
| "Development-environment changes may use `setup-<slug>` branches" can be written into `CLAUDE.md` | The constitution (Principle I, line 7) requires `/speckit-specify` for every change; an exception is an amendment through `/speckit-constitution` with the owner's approval. I missed this conflict with the owner's answer; it is decision D1 in the comparison | `.specify/memory/constitution.md` lines 7, 192 |

Also accepted: the transcript format is documented as unstable and the path may be null, so transcript parsing must
not be a prerequisite (the `Stop` event's `last_assistant_message` is the first thing to test); `SessionEnd` allows
about three seconds, not the imported 20; a blanket "every path in `AGENTS.md` exists" check would flag planned and
machine-local paths, so the documentation check should be narrower (explicit links and skill parity).

## 2. What Codex's proposal adds that mine missed

- **Verified versus assumed**, stated per claim, with "automatic / manual / unavailable" per capability. Adopt this
  as the format of the setup checklist.
- **Counterexamples before design.** The reviewer writes expected results for tricky cases (for Spec 004: seeing
  each other across a corner, what stays visible after leaving a map, whether targeting reveals a hidden enemy)
  before reading the plan; the writer turns agreed ones into tests. Cheap and catches shared blind spots.
- **A precise handoff record**: branch, HEAD, staged / unstaged / untracked paths, task ids, checks run, one review
  question; findings with severity, file and line, scenario, expected versus observed, suggested test; every finding
  gets a disposition.
- **The reviewer can dirty the workspace** (Godot import, formatter hooks, check logs). Reproductions belong in a
  separate checkout.
- **The shared session file** `.dev/session/last_session.md` would be overwritten by the other agent; it should be
  per agent.
- **Explicit fallbacks** for every missing hook (format and lint by command, full check after each phase, manual
  language review), so Codex can work before every convenience is automated.

## 3. Where I would qualify Codex's proposal

- **Review findings in chat put the owner in the middle.** With findings returned "in chat", the owner copies text
  between two VS Code sessions for every round. Proposal: the reviewer writes findings to a local, git-ignored file
  (`.dev/reviews/<branch>-<n>.md`, never published), and the writer reads it directly; the owner only says "review
  is ready". PR comments stay optional and only with the owner's authorization, as Codex says.
- **A separate disposable checkout per review is heavy.** A `git worktree` of the same commit gives the reviewer an
  isolated tree without a second clone, and is removed after the review. Godot needs one import per worktree; that
  cost is the same either way.
- **The full dry run before the pilot** (each agent demonstrates a failing and passing test, a missing translation,
  a recovered handoff, a rejected commit) is sound but costs a session before any game work. The reviewer role needs
  little automation; the dry run is only needed before Codex becomes a writer, so it can move to before the role
  swap, as Codex's own pilot rule already implies.
- **One rule book.** "Link both entry points to one shared workflow" leaves the duplication in place. Codex's review
  accepts a single editing location; the open part is the mechanism (`CLAUDE.md` importing `AGENTS.md`), which
  Codex rightly asks to test in Claude Code first.

## 4. What I would change in my proposal after reading Codex's

1. Review points: the reviewer's counterexamples before the plan, a design review after `/speckit-analyze` and before
   the owner's confirmation, the final diff before the merge; a playable-slice review only for a named risk.
2. Hooks: replace "rewrite the hooks" with per-event payload tests (two scripts and an addon in one patch, paths with
   spaces, missing fields, root and subdirectory), recorded as automatic / manual / unavailable; no transcript
   parsing as a prerequisite; `SessionEnd` kept under three seconds; session files per agent.
3. Governance: no standing exemption without an amendment (decision D1).
4. Swap roles only after the dry run and only if the second writer can resume from the repository alone.
