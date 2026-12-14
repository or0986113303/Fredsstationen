# Fredsstationen — Project Guide

A pixel-art, open-world, fully turn-based RPG / roguelike / survival-building game (Godot 4.7.x, GDScript).
Development environment: native Windows + VS Code + Claude Code (VS Code extension).

The principles are in the constitution, [.specify/memory/constitution.md](.specify/memory/constitution.md)
(generated from [docs/constitution-draft.md](docs/constitution-draft.md), which is kept for history). This file holds
the operational rules.

## Read first

- [README.md](README.md): game design, technology, planned directory layout
- [TODO.md](TODO.md): development stages and current progress
- [.specify/memory/constitution.md](.specify/memory/constitution.md): project principles (Spec Kit constitution)
- [docs/DEV-CONFIG-PORT.md](docs/DEV-CONFIG-PORT.md): what is ported from fin_chart, Windows alternatives, English-only
  rule, translation workflow
- [docs/ENV-CHECK.md](docs/ENV-CHECK.md): environment check results, Windows install list, gamedev skills
- [docs/TOOLS.md](docs/TOOLS.md): tools, plugins, MCP servers
- [docs/SESSION_LOG.md](docs/SESSION_LOG.md): the last section says where the previous session stopped
- [specs/architecture.md](specs/architecture.md): the current design of `develop` (layers, turn engine, data formats,
  scenes); every plan's Design Delta compares against it

## Response Language

- Reply to the owner in Traditional Chinese, including explanations, summaries, questions, messages between tool calls,
  questions with choices (question, header, labels, descriptions) and Bash / PowerShell command descriptions.
- Visible thinking is written in Traditional Chinese as well. Watch for drift into Japanese (any kana).
- Everything written to a file is English: code, comments, test names, documents, specs, commit messages, PR
  descriptions, script output, node / signal / resource / file names. Only the conversation with the owner is Chinese.
- Keep code, identifiers, commands, file paths and error messages as they are in replies (do not translate).
- The only place where CJK text is accepted in the repository is `translations/` (key-based CSV, glossary, `drafts/`).
  Player-facing text is referenced by key. A language check of repository files arrives in TODO stage 4; until then,
  check by hand. CJK samples in tests are written as `\u` escapes.

## Translation workflow

- The owner writes dialogue and quest text in Chinese (in chat or as a draft under `translations/drafts/`).
- Claude splits it into the dialogue file (structure + keys, no CJK) and CSV rows (`zh_TW`, `en`, hash of the Chinese
  text the English was translated from), follows the glossary in `translations/`, and on request merges them back into a
  readable script for proofreading.
- Fallback locale during development: `zh_TW`. AI-translated text is recorded in `assets/AI_CONTENT.md`.

## Development Tools

All development tools live in `tools/` (Godot skips it through `tools/.gdignore`); `scripts/` is for GDScript only.
Python tools use the standard library only and run with `py -3.15`.

| Purpose | Command |
|---|---|
| The check: every local item / one item (each GitHub job `ci/<item>` runs this) / the item list | `py -3.15 tools/check.py`, `--only <item>`, `--list` |
| GdUnit4 tests under `tests/`, headless (imports first; reports in `.dev/reports/gdunit/`) | `py -3.15 tools/run_gdunit.py` |
| gdlint / gdformat `--check` on the project's `.gd` files (not `addons/`) | `py -3.15 tools/check_gdscript.py --lint`, `--format` |
| Assertion report since `develop` (report only; printed by every full check) | `py -3.15 tools/assertion_report.py` |
| Repository-local git setup (hooks path, line endings, fast-forward pulls, LFS filters, noreply check); run once per clone | `powershell -NoProfile -ExecutionPolicy Bypass -File tools/setup_git.ps1` |
| Publish audit of the history (every ref) / of the files about to be committed / of another repository | `py -3.15 tools/publish_audit.py`, `--worktree`, `--repo <path\|URL>` |
| Tests of the tools (throwaway repositories, fake transcripts) | `py -3.15 -m unittest discover -s tools/tests` |
| Judge a reply draft like the Stop hook (`pass` or `send back`); `--min 10` judges like a command description | `py -3.15 tools/reply_language.py --file <path> [--min <letters>]` |
| Count language verdicts over session transcripts (counts and ids only, never text) | `py -3.15 tools/reply_language.py --calibrate <transcript.jsonl>...` |
| Show where the previous session stopped | `py -3.15 tools/session_hooks.py show` |
| Branch protection of `develop` and `main` (show, apply, compare); required checks (`REQUIRED_CHECKS`) are derived from the check item list | `py -3.15 tools/github_protection.py [--show]`, `--apply`, `--check` |
| Import the project once after a clone (generates `.godot/` and the `.translation` files) | `& $env:GODOT_BIN --headless --import` |
| Build the Godot MCP server from its pinned commit (outside the repository); run once per machine and after moving the pin | `powershell -NoProfile -ExecutionPolicy Bypass -File tools/setup_godot_mcp.ps1` |

MCP servers (`.mcp.json`): `godot` (Coding-Solo/godot-mcp, built from source; see `docs/TOOLS.md` section 4). Its tools
take an absolute `projectPath`. There is no GitHub MCP server: GitHub work goes through `gh` (`gh pr`, not `gh api`).

Git hooks (`tools/githooks/`, enabled by `tools/setup_git.ps1`):
- `pre-commit`: the check (`tools/check.py`) with the commit's kind of change and carried parent-tree successes;
  a failing item cancels the commit. The publish audit is one of its items.
- `pre-push`: publish audit of the history, then Git LFS; a finding cancels the push. Author / committer addresses
  must be GitHub noreply addresses; GitHub's own `noreply@github.com` (committer of merge commits made on GitHub) is
  accepted.
- `post-checkout`, `post-commit`, `post-merge`: Git LFS only.

Claude Code hooks (`.claude/settings.json`; Claude Code on Windows runs them through Git Bash, so
`$CLAUDE_PROJECT_DIR` expands; all logic is Python in `tools/`):
- `SessionStart` (`session_hooks.py start`): prints the last handoff note, the excerpt of the last session and the git
  status, with the instruction to summarize them for the owner first.
- `SessionEnd` (`session_hooks.py end`): saves `.dev/session/last_session.md` (last messages, uncommitted changes).
- `UserPromptSubmit` (`reply_language.py --hook prompt`): a one-line reminder of "Response Language" every turn.
- `PreToolUse` for `AskUserQuestion|Bash|PowerShell` (`--hook pre-tool`): an English question or command
  description is denied once, so it is asked or run again in Traditional Chinese; the same input again passes.
- `PostToolUse` (`--hook post-tool`): English text written since the last step is reported back once (transcript read
  incrementally; state per session in `.dev/hooks/<session_id>.json`); otherwise, after `Skill`, `Write`, `Edit` or
  `NotebookEdit` (where replies drifted into English), a one-line language nudge is added to Claude's context
  (`additionalContext`, nothing blocked).
- `PostToolUse` for `Write|Edit|MultiEdit` (`gdscript_hook.py`): on a project `.gd` file (not `addons/`), runs
  gdformat, then gdlint; a parse error or a lint problem blocks with the messages, a reformatted file is reported
  as context (read it again before the next edit).

Output style (`.claude/output-styles/fredsstationen.md`, selected by `outputStyle` in `.claude/settings.json`):
puts the response-language rule into the system prompt, with `keep-coding-instructions: true` so Claude Code's
default engineering instructions stay. Changes take effect after a reload.

The three layers lower the chance of English but cannot make it zero: hooks run after text is displayed, and no
hook can stop or rewrite a reply before the owner sees it. The Stop hook makes sure the turn ends in Chinese.
- `Stop` (`reply_language.py`): judges every text of the turn and sends the turn back once when any is English,
  Japanese or mostly English.

All language hooks judge prose the same way (code, paths, URLs and identifiers removed): Japanese when it has any kana;
English when it has no Han ideograph and at least 30 Latin letters (10 for a command description); mostly English when
it has Han ideographs but at least 30 Latin letters, at least 5 times the Han ideographs and at least 3 English
function words. A turn already sent back, unreadable input or a hook failure always passes. Sub-agent lines are
never read. Thinking blocks are only counted: `PostToolUse` (per step) and `Stop` (per turn) report how many contained
kana, never their text (fin_chart's lesson: passing thinking text on triggered the safety classifier).

## Development Workflow

Spec Kit exists since stage 3 (2026-12-13). Until the checks and the Godot project skeleton exist (TODO stage 4),
setup work is done directly on `setup-<slug>` branches and keeps the documents up to date. From then on:

1. Every change goes through the Spec Kit skills (`/speckit-specify` → `/speckit-plan` → `/speckit-tasks` →
   `/speckit-analyze` → `/speckit-implement`), bug fixes included; name the next skill at every step.
2. Before `/speckit-specify`: `git switch develop` and `git pull --ff-only`; the git extension creates the
   `NNN-slug` branch from the current `HEAD`.
3. Every plan has a Design Delta; every feature directory has `legacy-design.md` and `format-comparison.md`
   (constitution "Dual Design Documents"). The overrides in `.specify/templates/overrides/` define them.
4. Summarize the design to the owner and wait for confirmation before implementing.
5. Tests first for `scripts/core/`; run the checks after every phase and read the logs on failure before changing
   code.
6. Never weaken checks to pass (Constitution III). After three rounds on the same problem, stop and report what was
   tried.

Spec Kit setup: `specify init --here --integration claude --script py --extension git` (1.5.0; the skills call
`python`, which is `C:\Python315`). The git extension's auto-commit hooks are disabled in `.specify/extensions.yml`
(commits only when the owner asks); only the branch creation before `/speckit-specify` runs.

## Checks

The rules are in the constitution section "Checks" (one item list, the same command locally and on GitHub, every
commit checked with change kinds and carried successes, pinned tool versions, assertion report, `ci/session-log`);
implemented in stage 4. "The checks listed in CLAUDE.md" (constitution, tasks template) are the check:
`py -3.15 tools/check.py`.

- The item list is `ITEMS` in `tools/check_items.py`: name, where (`local`, `ci`, `both`, `ci-pr-develop`), whether
  `ci/<name>` is required, the kinds of change it checks (`documents` = `.md` files, `code` = every other file) and the
  command. Add a check there once; the check, the GitHub workflow and branch protection read it.
- Items: `tool-tests` (the tool tests), `publish-audit` (`--worktree`), `language` (CJK outside `translations/`;
  translation rows: header, key format, duplicates, missing English, `_source_hash`; keys used in `.gd` / `.tscn` /
  `.tres` but missing), `versions` (Godot, gdtoolkit and GdUnit4 against `tools/versions.json`), `gdlint`,
  `gdformat` (`--check`; the project's `.gd` files, not `addons/`), `gdunit` (GdUnit4 headless), `session-log`
  (GitHub only, pull requests into `develop`).
- Logs: `.dev/logs/<item>-latest.log` (printed when the item fails). Results of a full run are recorded per tree in
  `.dev/checks/<tree>.tsv`, only when the checked content is that tree; the pre-commit hook uses them to carry the
  parent tree's successes for items whose kinds the commit leaves unchanged.
- GitHub: `.github/workflows/checks.yml` runs one job `ci/<item>` per item whose `where` is `ci` or `both`
  (`tools/check.py --only <item>`, after `tools/ci_setup.py --item <item>` installs the pinned tools it needs; Godot
  is checked against `godot_linux_sha512`), on pull requests into and pushes to `develop` and `main`; logs are kept as
  artifacts for 14 days. `.github/workflows/session-log.yml` runs `ci/session-log` on pull requests into `develop`.
  Actions are pinned by commit SHA (the tag in a comment); permissions are read-only.
- On a failure, read the log before changing code; never weaken an item to pass (Constitution III).

## Git Branches

The repository is **public** on GitHub (`origin` = https://github.com/or0986113303/Fredsstationen, default branch
`develop`). Since 2026-12-12 `develop` and `main` are protected (`tools/github_protection.py`); since stage 4 batch 4
the required checks are the `ci/<item>` jobs of `.github/workflows/` (derived from `tools/check_items.py`). Every
change goes through a pull request.

- **Author privacy**: commits use the owner's GitHub noreply address, set in the repository's local config
  (`git config user.email`, the same value as fin_chart's); the global address is not a noreply one, so never commit
  before the local value is set. GitHub's "Keep my email addresses private" and "Block command line pushes that expose
  my email" stay on, so pushes exposing the personal address are refused. Never write the personal address into any
  file.
- **Before the first push**, run the publish audit (keys, tokens, passwords, sensitive files, non-noreply author
  addresses in the history). Only redistributable assets are committed (freely licensed fonts, own art, assets whose
  licence allows public redistribution).
- `develop`: the default branch for daily work. `main`: stable versions only. Both are **protected** (pull requests
  only, required checks green, no direct or force pushes, admins included).
- Work branches are created by `/speckit-specify` from an up-to-date `develop` and named **`NNN-slug`**: `NNN` is the
  next free number shared with `specs/NNN-slug/`, `slug` is short lowercase kebab-case English.
- **Merging into `develop`**: push the branch, open a pull request (`gh pr create --base develop`), bring it up to date
  with `develop` when `develop` moved, and merge on GitHub (`gh pr merge --merge`) once the checks pass; then
  `git pull --ff-only` on `develop` locally. Never merge into `develop` or `main` locally and push: protection
  refuses it.
- **Write a handoff note before the merge**: add a section to `docs/SESSION_LOG.md` on the branch and commit it there.
- **Releases**: a pull request from `develop` into `main`.
- Commit and merge only when the owner asks. Commit messages are English.
- Never skip the checks with `git commit --no-verify` or `-n`; ask the owner first if truly necessary.

## Session Log

- **At the start**: the SessionStart hook shows the last section of `docs/SESSION_LOG.md`, the excerpt of the last
  session and the git status; summarize the previous progress and open items for the owner in two or three sentences
  before starting.
- **Before finishing** (when the owner wraps up or a piece of work is complete): add a section at the end of
  `docs/SESSION_LOG.md`, titled with the date and topic, always with three items: **Done**, **Status** (including
  whether the checks pass, once they exist) and **Next**.

## Current status (2026-12-14)

- Stage 0.5 is done; stage 1 is mostly done (Godot 4.7.2, uv, gh, specify-cli, gdtoolkit, VS Code extensions,
  Node LTS, `gh auth login`, `git init`, the empty public GitHub repository). Godot's external editor points to VS Code.
  `tools/setup_git.ps1` and `tools/publish_audit.py` with the git hooks are in place; dev setup batch 2 (language and
  session hooks in Python) is active; `develop` and `main` are protected. Stage 1 is done. Stage 2 (2026-12-13): Godot MCP set up
  (`.mcp.json`, `tools/setup_godot_mcp.ps1`); GitHub MCP not used (owner decision; `gh` instead).
- Setup work (until stage 4 is done) uses branches named `setup-<slug>` (no number, so Spec Kit's numbering starts
  at 001 for the first game spec), merged into `develop` through a pull request.
- Tools: `godot` (shim in `%USERPROFILE%\.local\bin`, `GODOT_BIN`), `gdlint` / `gdformat`, `specify`, `py -3.15`.
- Stage 4 batch 1 (2026-12-13): `project.godot` (640x360 viewport, integer scaling, nearest filtering,
  Compatibility renderer), the directory layout of the README, `translations/` (`strings.csv`, glossary, drafts),
  fallback locale `zh_TW`. The pixel font is postponed (open decision in TODO.md).
- Stage 2 is done. The GitHub plugin synced from the claude.ai account was removed in the claude.ai plugin settings
  (project settings cannot disable synced plugins).
- Stage 3 (2026-12-13): Spec Kit 1.5.0 initialized with the git extension; constitution 1.0.0 generated from the
  draft and confirmed by the owner; fin_chart's overrides ported to Godot; Dual Design Documents adopted permanently.
  Next: stage 4 (Godot project skeleton, GdUnit4, CI).
- Stage 4 (2026-12-13), five batches: project skeleton and translations; the check framework (`tools/check.py`);
  GdUnit4, gdlint, gdformat and the `.gd` post-edit hook; GitHub Actions with required checks on `develop` and
  `main`; Godot State Charts and the VS Code launch configurations (`.vscode/launch.json`). Running and debugging
  from VS Code needs `godotTools.editorPath.godot4` in the owner's user settings (not in the repository).
- Stage 5 (2026-12-13): Spec 001 grid map and turn-based movement, the first spec through every Spec Kit step; the
  main scene is the demo `scenes/demo/grid_demo.tscn`. Player and NPC field of view is its own Spec 004 (owner
  decision); later specs were renumbered by one.
- Spec 002 (2026-12-13): joined maps and switching (`WorldEngine`, pursuit across edges, walk home); the main scene is
  now `scenes/demo/world_demo.tscn` (`grid_demo.tscn` kept). Map tools only evaluated (`specs/002-linked-maps/research.md`
  R8).
- Spec 003 (2026-12-13 to 2026-12-14): turn-based combat (`Combat`, `CombatParser`, `Targeting`, `WorldEngine.attack`,
  data in `data/combat/demo_combat.tres`). After the owner's playtest of User Story 2 the input became one shared
  selection (click / Tab / T auto-targeting; F melee, E ranged on the selected enemy; Esc clears); an unreachable
  attack uses the turn. The main scene stays `scenes/demo/world_demo.tscn`.
