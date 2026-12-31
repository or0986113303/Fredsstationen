# Session Log

Handoff notes between work sessions. Each section: date and topic, then **Done**, **Status** and **Next**.

## 2026-12-12 — Windows environment check, fin_chart setup port plan, English-only rule

**Done**
- Checked the native Windows environment (results in `docs/ENV-CHECK.md` section 2).
- Installed the gamedev skills: router, godot, disciplines, genres, workflows (user scope).
- Analysed fin_chart's Claude Code setup and recorded the port plan and the owner's decisions in
  `docs/DEV-CONFIG-PORT.md` (batches, Windows alternatives, English-only migration, translation workflow).
- Batch 1: copied five general memories from fin_chart into this project's memory.
- Stage 0.5: rewrote CLAUDE.md, README.md, TODO.md, docs/TOOLS.md, docs/ENV-CHECK.md and
  docs/constitution-draft.md (v0.2) in English; translated the comments of .gitattributes and .gitignore;
  created this log.
- Owner decisions: the AI agent is a paid subscription; the repository will be public, following fin_chart's rules,
  with the author address hidden (noreply in the repository-local config, publish audit before the first push,
  protected `develop` / `main`). `.gitignore` now ignores `.claude/settings.local.json`, `.claude/worktrees/`, `.dev/`.
- GitHub email privacy settings confirmed on by the owner.
- Licences: code MIT (`LICENSE`), assets CC BY-NC-ND 4.0 (`LICENSE-ASSETS.md` with the scope table).

- Stage 1: installed Godot 4.7.2 (shim `godot.cmd`, `GODOT_BIN`), uv 0.13.14, gh 2.106.1, specify-cli 1.5.0 and
  gdtoolkit 4.5.0 (Python 3.15), VS Code extensions (godot-tools, GitLens, GitHub Pull Requests); `git init` on
  `develop` with repository-local noreply email, `core.autocrlf false`, `pull.ff only`, Git LFS; LFS rules enabled;
  `.python-version` = 3.15.

- Node LTS 26.15.0 (owner removed the v27 alpha), `gh auth login` (owner), Start Menu shortcut for Godot, public
  GitHub repository created with `gh repo create` (empty, `origin` set); the noreply address matches the account.

- Dev tools in `tools/` (not `scripts/`, which is reserved for GDScript): `publish_audit.py` (port of fin_chart's,
  plus personal e-mail addresses in file content) with 12 `unittest` tests; `setup_git.ps1`; git hooks in
  `tools/githooks/` (pre-commit: audit of the working tree; pre-push: audit of the history; Git LFS hooks).
  `.gitignore` ignores `__pycache__/` and `*.pyc`.
- First commit on `develop`, pushed to GitHub.
- Dev setup batch 2: `tools/transcript.py`, `tools/reply_language.py`, `tools/session_hooks.py` and
  `.claude/settings.json` (SessionStart, SessionEnd, UserPromptSubmit, PreToolUse, PostToolUse, Stop). The hooks took
  effect in this session at once (Git Bash runs them; `$CLAUDE_PROJECT_DIR` expands). Memory
  `reply-language-self-check` added.

- Branch protection: `tools/github_protection.py` with tests; `main` created from `develop`; both protected (pull
  requests only, 0 approvals, admins included, no force pushes or deletions, `develop` strict; no required checks
  until CI exists). The protection took effect before this change was committed (a chained command did not stop when
  the pre-commit audit flagged an SSH URL in a test), so this change went in through the first pull request, on
  branch `setup-branch-protection`; setup branches are named `setup-<slug>` so they take no spec number.

- After PR #1 was merged, the history audit flagged GitHub's merge-commit committer `noreply@github.com`, which would
  have blocked every later push. Owner decision (option A): the audit accepts exactly that address as author /
  committer; other addresses at github.com are still reported. Changed on branch `setup-audit-github-committer`
  (PR #2) with two tests.

**Status**
- Tool tests pass (74); the publish audit finds nothing; `github_protection.py --check` passes.
- Stage 1 is done.
- Godot's external editor points to VS Code (global editor setting, set by the owner and verified).
- Missing: MCP servers (stage 2).

**Next**
- Stage 2: Godot MCP and GitHub MCP (the GitHub MCP connection still fails with a badly formatted Authorization
  header). Every change now goes through a pull request into `develop`.

## 2026-12-13 — Stage 2: Godot MCP, GitHub MCP decision

**Done**
- GitHub MCP: the HTTP 400 came from the plugin synced from the claude.ai account, which sends
  `Bearer ${GITHUB_PERSONAL_ACCESS_TOKEN}` with the variable unset. Owner decision: no GitHub MCP; GitHub work goes
  through `gh`. Disabling the plugin (`github@anthropic-plugin-directory`) in `.claude/settings.json` had no effect;
  see the close-out section below.
- Godot MCP: owner chose Coding-Solo/godot-mcp built from source, because the npm release 0.1.1 predates the fix for
  arbitrary script instantiation (merged 2026-04-16). Read `src/index.ts` and the relevant parts of
  `godot_operations.gd` (stdio only, no network, `execFile` with argument arrays); checked the lockfile (44 packages,
  all from the npm registry, none with install scripts); `npm audit` advisories are not reachable over stdio.
- `tools/setup_godot_mcp.ps1` clones to `%USERPROFILE%\.local\share\godot-mcp`, pins commit `1209744`, runs
  `npm ci --ignore-scripts` and the build; `.mcp.json` starts it with `GODOT_PATH` = `GODOT_BIN`.
- Smoke test over stdio (throwaway project in the session scratchpad): 14 tools listed, Godot 4.7.2,
  `run_project` + `get_debug_output` capture `print` and `push_error`, `stop_project` works.
- Updated CLAUDE.md, TODO.md, docs/TOOLS.md, docs/ENV-CHECK.md.

**Status**
- On branch `setup-godot-mcp`; tool tests and the publish audit pass.
- Not yet verified inside Claude Code: needs a restart (approve the project's `godot` server if asked).

**Next**
- After the restart: check that the `godot` MCP tools are available and that the GitHub plugin no longer loads (if it
  does, the owner turns it off in the claude.ai plugin settings); tick the last stage 2 item in TODO.md.
- Then stage 3: Spec Kit.

## 2026-12-13 — Stage 2 close-out

**Done**
- PR #3 merged (Godot MCP from a pinned source build).
- Verified inside Claude Code after a reload: the `godot` MCP server connects; `get_godot_version`, `run_project`,
  `get_debug_output` (stdout and `push_error` with the GDScript backtrace) and `stop_project` work.
- The GitHub plugin kept loading: `enabledPlugins` in the project settings does not override a plugin synced from the
  claude.ai account, and "not enabled" in the claude.ai plugin page still syncs it. The owner removed it there; after
  two more reloads the sync manifest and the local copy under `~/.claude/plugins/synced/` were gone and the HTTP 400
  stopped. The useless `enabledPlugins` entry was removed from `.claude/settings.json`.

**Status**
- Stage 2 is done. Tool tests and the publish audit pass.

**Next**
- Stage 3: Spec Kit (`specify init`, constitution from `docs/constitution-draft.md`).

## 2026-12-13 — Stage 3: Spec Kit

**Done**
- Previewed `specify init` in a scratch directory first: it only adds `.claude/skills/speckit-*` and `.specify/`.
- `specify init --here --force --integration claude --script py --extension git --non-interactive
  --ignore-agent-tools` (the `claude` CLI is not on `PATH`; the skills call `python`, which is `C:\Python315`).
- Git extension: branch creation before `/speckit-specify` kept; its 16 auto-commit hooks disabled in
  `.specify/extensions.yml` (commits only when the owner asks). It branches from the current `HEAD`, so
  `/speckit-specify` runs from an up-to-date `develop`. The `before_constitution` initialize hook skips an existing
  repository.
- Owner decision: Dual Design Documents adopted permanently (as in fin_chart).
- Constitution 1.0.0 generated with `/speckit-constitution` from the draft v0.2: Principles I Design First,
  II Testability First, III Never Weaken Checks, IV Minimal Plugins, V Data-Driven, Reproducible Game Logic,
  VI English Files, Keyed Text; sections Game Design Pillars, Development Workflow, Dual Design Documents, Public
  Repository and Licences, Art Specification (TBD), Governance. The draft is marked superseded.
- fin_chart's four overrides ported to Godot (`.specify/templates/overrides/`); the 1.5.0 built-ins equal fin_chart's
  1.4.3 ones, so no upstream merge was needed. The resolver picks the overrides.
- CLAUDE.md: constitution location, Spec Kit workflow, new "Checks" section (tool tests and publish audit until
  stage 4); TODO, README, DEV-CONFIG-PORT updated; `python .specify/scripts/python/` allowed in the settings.

**Status**
- On branch `setup-speckit`; tool tests and the publish audit pass.
- Constitution 1.0.0 confirmed by the owner (2026-12-13); stage 3 is done. The Sync Impact Report was removed
  before the commit, as `/speckit-constitution` requires; its content is in this note.

**Next**
- Owner reviews the constitution; amendments go through `/speckit-constitution`.
- Stage 4: Godot project skeleton, i18n setup, GdUnit4, CI, `.gd` post-edit hook (still `setup-<slug>` branches).
- Addendum: the publish audit flagged the SSH URL example `git@github.com:<owner>/<repo>.git` in two documents of
  the git extension. Owner decision: `tools/publish_audit.py` accepts exactly `git@github.com` in file content (not
  as a commit address); three tests added (77 pass).
- Addendum: compared with fin_chart's constitution 2.3.0 (same on GitHub) and its check scripts and workflows. Owner
  decisions: a "Checks" section folded into the unmerged constitution 1.0.0 (one item list read by the local check,
  GitHub and branch protection; the same `--only <item>` command on GitHub; every commit checked in the pre-commit
  hook with change kinds and carried parent-tree successes, the full fin_chart version; pinned Godot / GdUnit4 /
  gdtoolkit versions; assertion report; `ci/session-log`). Not taken: reporting local-only results as commit
  statuses (no local-only item yet), emulator / Chrome items, the lock file report. Stage 4 items added to TODO.md.

## 2026-12-13 — Language nudge and output style

**Done**
- Every English slip of the day (three messages between tool calls, one final reply) came right after English
  work (a skill run, a batch of English file writes); the hooks caught all four, but only after the owner saw them.
  The owner asked whether 100 % prevention exists: no, hooks run after text is displayed and none can stop or
  rewrite a reply (documented by claude-code-guide; `MessageDisplay` can only replace displayed text, is aimed at
  Agent SDK apps and was not adopted).
- Layer 1, system prompt: output style `.claude/output-styles/fredsstationen.md` (`keep-coding-instructions: true`,
  so the default engineering instructions stay), selected by `outputStyle` in `.claude/settings.json`.
- Layer 2, timing: `tools/reply_language.py --hook post-tool` adds a one-line nudge (`additionalContext`) after
  `Skill`, `Write`, `Edit` and `NotebookEdit` when nothing is reported; English text is still reported first. Four
  tests added (81 pass); seen working live in this session right after the change.
- Layer 3, after the fact: the existing PostToolUse and Stop checks, unchanged.
- Memory `reply-language-self-check` records the trigger.
- Japanese thinking: one visible thinking block drifted into Japanese, which no hook read. Owner decision "A+B":
  (A) the output style also requires visible thinking in Traditional Chinese; (B) `tools/transcript.py` counts
  non-sidechain thinking blocks with kana (`has_kana`, `TranscriptChunk.japanese_thinking`,
  `current_turn_japanese_thinking`) and never returns their text; `PostToolUse` (per step) and `Stop` (per turn)
  report the count only. Tests check that the reason never contains the thinking text or any kana.
- Pre-existing CJK in repository files fixed: the samples in `tools/tests/hook_fixtures.py` are now `\u` escapes;
  full-width slash and space in `TODO.md` replaced by ASCII.
- `MessageDisplay` experiment (probe hook in `.claude/settings.local.json`, not committed): in VS Code the hook fired
  once per message (index 0, final) but only for some messages; whether `displayContent` replaced the text was not
  confirmed. Not adopted.

**Status**
- On branch `setup-language-nudge`; tool tests (90) and the publish audit pass. The output style takes effect after
  a reload.

**Next**
- After the reload: check that the output style is active (`/` → Output styles shows Fredsstationen).
- Remove the `MessageDisplay` probe hook from `.claude/settings.local.json`.
- Stage 4: Godot project skeleton and the checks of the constitution section "Checks".

## 2026-12-13 — Stage 4 batch 1: Godot project skeleton and translations

**Done**
- Owner decisions: stage 4 is split into five batches with one pull request each (1 skeleton and i18n, 2 check
  framework, 3 GdUnit4 / gdlint / gdformat / `.gd` post-edit hook, 4 GitHub Actions and required checks, 5 State
  Charts and VS Code debugging); the pixel font is postponed (see below).
- `project.godot`: 640x360 viewport, 1280x720 window, `viewport` stretch with integer scaling, nearest texture
  filtering, Compatibility renderer, fallback locale `zh_TW`, main scene `scenes/main.tscn` (a centred label showing
  `ui.common.loading`).
- Directory layout of the README (`addons/`, `assets/`, `data/`, `scenes/`, `scripts/core/`, `scripts/nodes/`,
  `tests/`, `translations/`); `assets/AI_CONTENT.md` started.
- `translations/`: `strings.csv` (`keys,zh_TW,en,_source_hash`, three sample keys), `glossary.md`, `drafts/` (skipped
  by Godot through `.gdignore`), `README.md` with the key and hash rules. Verified: the import creates only the
  `zh_TW` and `en` translations (the `_` column is skipped); `tr()` gives the English text for `en`, the Chinese
  for `zh_TW`, and falls back to `zh_TW` for `fr`; the project runs with no errors.
- Pixel font: Fusion Pixel 12px (`2026.11.10`, `zh_tw`, OFL) was chosen, but its bundled upstream licences must ship
  unchanged and break two repository rules (Chinese text in Cubic 11's licence, the author's address in Galmuri's).
  Owner decision: no font for now; recorded as an open decision in TODO.md.
- `MessageDisplay` follow-up: the owner did not see the marker messages replaced, so `displayContent` did not change
  the display in VS Code; the probe hook was removed from `.claude/settings.local.json`. Not adopted.

**Status**
- On branch `setup-godot-skeleton`; tool tests and the publish audit pass; the project imports and runs.

**Next**
- Stage 4 batch 2: the check framework of the constitution section "Checks".

## 2026-12-13 — Stage 4 batch 2: check framework

**Done**
- `tools/check_items.py`: the one item list (`ITEMS`: name, where, required, kinds of change, command) with
  `--list`, `--ci-json` and `--required develop|main` for the workflow and branch protection of batch 4.
- `tools/check.py` (ported from fin_chart's `check.sh`): every local item, or `--only <item>`; logs in
  `.dev/logs/<item>-latest.log`; results recorded per tree in `.dev/checks/<tree>.tsv`; kinds of change from the
  trees the pre-commit hook hands over (`FREDS_RECORD_TREE`, `FREDS_PARENT_TREE`), carried parent-tree successes
  only when the checked content is the committed tree; the assertion report after a full run.
- Items: `tool-tests`, `publish-audit`, `language` (new `tools/check_language.py`: CJK outside `translations/` named by
  file, line, column and code point; translation rows; keys used in code), `versions` (new `tools/check_versions.py`
  and `tools/versions.json`: Godot `4.7.2-stable`, gdtoolkit `4.5.0`), `session-log` (new
  `tools/check_session_log.py`, GitHub only).
- `tools/assertion_report.py`: changed or removed assertions, removed test cases and added skips in `tests/*.gd` and
  `tools/tests/*.py` since the fork from `develop` (report only).
- `tools/githooks/pre-commit` now runs the check (the publish audit is one of its items).
- 33 tests added (`test_check.py`, `test_check_scripts.py`; 123 pass). The new language check found real CJK in one of
  the new test files on its first run (escapes decoded by the editing tool); fixed to `\u` escapes.

**Status**
- On branch `setup-check-framework`; `py -3.15 tools/check.py` passes. `REQUIRED_CHECKS` in
  `tools/github_protection.py` stays empty until the workflow exists (batch 4), so pull requests are not blocked by
  checks nothing reports yet.

**Next**
- Stage 4 batch 3: GdUnit4 (pinned), gdlint and gdformat items, the `.gd` post-edit hook.

## 2026-12-13 — Stage 4 batch 3: GdUnit4, gdlint, gdformat, `.gd` post-edit hook

**Done**
- GdUnit4 v6.2.3 (release archive sha256 `8fb1a298...`, MIT) in `addons/gdUnit4/`, enabled in `project.godot`;
  checked before adding: no CJK, licence file included. The import created 237 `.uid` files, committed as Godot
  recommends.
- The publish audit reported `class_@globalscope.html` (a Godot class reference URL in GdUnit4) as an address. Owner
  decision: accept exactly that string in content (`ALLOWED_EMAILS`), tests first; similar strings are still reported.
- `tests/smoke/translation_test.gd`: the first GdUnit4 tests (keys resolve for `en` and `zh_TW`, `fr` falls back to
  `zh_TW`). Verified that a failing test makes the run exit non-zero (100).
- `tools/run_gdunit.py` (import, then GdUnit4 headless with reports in `.dev/reports/gdunit/`),
  `tools/check_gdscript.py` (gdlint, gdformat `--check` on the project's `.gd` files, not `addons/`), GdUnit4 pinned
  in `tools/versions.json` (checked against `addons/gdUnit4/plugin.cfg`). New items `gdlint`, `gdformat`, `gdunit`.
- `tools/gdscript_hook.py`: Claude Code PostToolUse hook for `Write|Edit|MultiEdit` on project `.gd` files (gdformat,
  then gdlint; blocks on parse errors and lint problems). Verified live: an extra blank line was reformatted and
  reported.
- The CJK escape problem happened again (a GDScript test); memory `cjk-escapes-via-python` records the remedy.
- 9 tests added (132 pass).

**Status**
- On branch `setup-gdunit4`; `py -3.15 tools/check.py` passes (7 items). The assertion report lists the rewritten
  version-check assertions (now expecting the GdUnit4 pin as well).

**Next**
- Stage 4 batch 4: GitHub Actions (one job `ci/<item>` per item, pinned tools, `ci/session-log`) and the required
  checks in `tools/github_protection.py`.

## 2026-12-13 — Stage 4 batch 4: GitHub Actions and required checks

**Done**
- `.github/workflows/checks.yml`: an `items` job lists the items (`tools/check_items.py --ci-json`), then one job
  `ci/<item>` per item runs `tools/ci_setup.py --item <item>` (the pinned tools the item needs) and
  `tools/check.py --only <item>`, the local command; logs uploaded as artifacts. `.github/workflows/session-log.yml`:
  `ci/session-log` on pull requests into `develop`. Actions pinned by SHA (checkout v7.0.1, setup-python v7.1.0,
  upload-artifact v7.0.2), read-only permissions, the item passed to the shell through `env`.
- Items name the pinned tools they need (`tools` field: `godot`, `gdtoolkit`); `tools/versions.json` gained
  `godot_linux_sha512` (from Godot's `SHA512-SUMS.txt` of `4.7.2-stable`), checked before the download is used.
- `REQUIRED_CHECKS` in `tools/github_protection.py` is derived from the item list (`develop`: 8 contexts including
  `ci/session-log`; `main`: 7).
- 10 tests added (`test_ci.py`; 142 pass), no network: a local zip stands in for the Godot download.

**Status**
- On branch `setup-ci`; `py -3.15 tools/check.py` passes locally. First run on GitHub: every job green except
  `ci/tool-tests`: the hook tests copied the pre-commit hook without the executable bit, which Git on Linux skips
  (Windows does not look at it); fixed in the test, then all 8 `ci/*` checks green. The repository's own hooks are
  `100755`.
- Owner decision: merge and apply the required checks to `develop` and `main` (`tools/github_protection.py --apply`,
  then `--check`) right after the merge.

**Next**
- Stage 4 batch 5: Godot State Charts and VS Code debugging.

## 2026-12-13 — Stage 4 batch 5: Godot State Charts and VS Code launch configurations

**Done**
- Godot State Charts v0.22.5 (tag archive sha256 `8124286e...`, MIT) in `addons/godot_state_charts/`, unchanged
  (its `csharp/` wrappers included; unused in a GDScript project), enabled in `project.godot`; the examples of the
  archive are left out. Checked before adding: no CJK, no addresses, licence file included.
- `tests/smoke/state_charts_test.gd`: a chart built in code enters its initial state and an event takes a transition
  (4 GdUnit4 tests pass).
- `.vscode/launch.json` (run the main scene, run the current scene; godot-tools 2.7.1) and `.vscode/extensions.json`.
  The Godot path stays in the owner's user settings (`godotTools.editorPath.godot4`), since it holds a personal path.

**Status**
- On branch `setup-state-charts`; `py -3.15 tools/check.py` passes.
- The owner set `godotTools.editorPath.godot4` and ran the main scene from VS Code (F5): the "Fredsstationen (DEBUG)"
  window showed the Chinese placeholder text, the debug toolbar appeared and the Debug Console showed Godot's output.
  Breakpoints wait for game scripts (the test file is not run by the main scene). Stage 4 is done.

**Next**
- Stage 5: the first game spec through Spec Kit (`/speckit-specify` from an up-to-date `develop`).

## 2026-12-13 — Stage 5: Spec 001 grid map and turn-based movement

**Done**
- The first spec through every Spec Kit step: `/speckit-specify`, `/speckit-plan`, `/speckit-tasks`,
  `/speckit-analyze` (three rounds; the first found two untested input edge cases, a late-tested `reset()` and
  count mismatches, all fixed), `/speckit-implement`. Documents in `specs/001-grid-turn-movement/` with both design
  formats; `specs/architecture.md` created.
- Owner decision: player and NPC field of view become their own Spec 004; Spec 004-013 renumbered to 005-014 in
  `TODO.md`, `docs/` and the Spec 001 documents.
- Rules in `scripts/core/`: `MapLayoutResource`, `MapLayout`, `MapLayoutParser`, `MapLayoutParseResult` (own file:
  one `class_name` per file), `GameState`, `EnemyStep`, `TurnEngine`. Demo `scenes/demo/grid_demo.tscn` with
  `GridDemo` and `MapView` is the main scene (`scenes/main.tscn` removed); map `data/maps/demo_map.tres` (24 x 14,
  four enemies); six input actions; translation keys `ui.hud.turn`, `ui.demo.keys`, `ui.demo.map_error`.
- Tests first for every phase: 58 new GdUnit4 tests (62 in all) in `tests/core/`, `tests/data/`, `tests/scenes/`,
  including the input path (one action per frame, echo ignored, held-key repeat timing) and a 200-action seeded
  replay with the invariant checked after every turn.
- Owner request: `tools/tests/test_check.py` finds git's own `sh` when PATH has none, so `tools/check.py` passes
  in PowerShell too (before, `tool-tests` failed to import there); the pre-commit hook tests run in both shells.

**Status**
- On branch `001-grid-turn-movement`, nothing committed yet; `py -3.15 tools/check.py` passes in PowerShell and in
  Git Bash. The assertion report shows "1 added skip": the rewritten `skipUnless` line of the hook tests, whose
  condition now skips less often.
- The owner played US1 and US2 from VS Code. Playtest finding: enemies stop behind walls when both steps toward the
  player are blocked; expected by the Spec 001 rule, pathfinding added to Spec 005 in `TODO.md`. Wait and restart
  (US3) still to be tried in the window.

**Next**
- Owner playtest of wait (Space / period) and restart (R); then commit, push and a pull request into `develop`.
- Next spec: Spec 002 joined maps and switching (`/speckit-specify` from an up-to-date `develop`).

## 2026-12-13 — Stage 5: Spec 002 joined maps and switching

**Done**
- Spec 001 US3 (wait and restart) passed the owner's playtest; the Spec 001 branches were merged and removed.
- Spec 002 through every Spec Kit step: `/speckit-specify` (owner answers: pursuit within 6 cells of the crossed
  edge with a delay by distance, enemies left behind walk home; same-size maps on a world grid; map tools only
  evaluated), `/speckit-plan`, `/speckit-tasks`, `/speckit-analyze` (three rounds, every finding fixed),
  `/speckit-implement` in five phases. Documents in `specs/002-linked-maps/` with both design formats;
  `specs/architecture.md` updated (world engine, world data format, scenes, `TurnInput`).
- Rules in `scripts/core/`: `WorldResource`, `WorldMapResource`, `WorldParser`, `WorldParseResult`, `WorldMap`,
  `World`, `MapState`, `Pursuer`, `WorldState`, `WorldEngine`; `MapLayoutParser` gains `require_player`,
  `EnemyStep` gains `step_toward`. Demo `scenes/demo/world_demo.tscn` (`WorldDemo`, shared `TurnInput`) is the main
  scene: four 24 x 14 maps (station, woods, marsh, ruins; placeholder names in `translations/strings.csv`).
- Owner decision after the US1 playtest (enemies would park on openings): a pursuer's home lies inward from its
  arrival cell, and a player facing an enemy arrives on the nearest free cell of the same opening.
- Map tools evaluated in `research.md` R8 (LDtk, Tiled + YATI, TileMapLayer); nothing installed.
- Tests first for every phase: 147 GdUnit4 tests in all; world engine tests split by topic (gdlint's 20 public
  methods per file). The seeded 200-action replay runs on a tour world built in the test: without combat, the
  demo's enemies corner any scripted walker (legacy-design.md "Decision Log").

**Status**
- On branch `002-linked-maps`, nothing committed yet; `py -3.15 tools/check.py` passes; the assertion report shows 0
  changed or removed assertions. Headless smoke run: no errors or warnings.
- The owner played US1 (crossing), US2 (pursuit, walk home) and US3 (restart) in the world demo: all passed.
- Open design question: without combat, two or three enemies corner the player (noted under Spec 003 in `TODO.md`).

**Next**
- Commit, push and a pull request into `develop` (when the owner asks).
- Next spec: Spec 003 turn-based combat (`/speckit-specify` from an up-to-date `develop`).

## 2026-12-13 — Stage 5: Spec 003 turn-based combat (in progress, User Story 1 done)

**Done**
- Spec 002 merged into `develop` (pull request #13); branch `002-linked-maps` removed locally and on GitHub.
- Spec 003 through `/speckit-specify` (owner answers: hit chance plus a damage range from a seeded generator; ranged
  targets by mouse by default, an auto-targeting hotkey that turns mouse targeting off; melee enemies only, several
  kinds; owner correction: melee has its own attack key plus a direction, no bump attack, every attack goes through
  one shared "use an attack on a target" step), `/speckit-plan`, `/speckit-tasks`, `/speckit-analyze` (four rounds,
  every finding fixed; owner request: the HUD always shows the melee key and the auto-targeting key with its state).
- `zh_TW` text of the 14 new keys confirmed by the owner ("HP" kept in Latin letters; `Brute` has a non-literal
  `zh_TW` name), recorded in `translations/drafts/spec-003-combat.md` and `translations/glossary.md`.
- `/speckit-implement` T001-T021 (Setup, Foundational, User Story 1): `AttackResource`, `CombatantResource`,
  `CombatResource`, `CombatParser` (24 messages), `Combat` (formulas, range, Bresenham line of fire), `AttackOutcome`,
  `Targeting` (modes `NONE` and `MELEE_DIRECTION`); `WorldEngine.attack` / `targets`, enemies next to the player
  attack, defeat stops the turn, the generator state lives in `WorldState.rng_state`. Six input actions (F, E, Tab,
  Enter, Esc, T); the demo HUD shows health, the combat line, `Melee [F]`, `Auto-target [T]: off` and the combat key
  help. `data/combat/demo_combat.tres` (research.md R11 values); demo maps reduced to two or three enemies, a brute
  (`B`) on marsh and ruins.
- Decision Log in `legacy-design.md`: English combat lines in the past tense ("You hit Raider"); the demo data test
  now expects 2-3 enemies per map (the one changed assertion in the report); `wait()` returns a bool;
  `WorldState.has_combat`.

**Status**
- On branch `003-turn-based-combat`, nothing committed yet. `py -3.15 tools/check.py` passes (234 GdUnit4 tests);
  the assertion report shows 1 changed assertion (`tests/data/demo_world_test.gd`, enemy count 3-4 to 2-3, from
  the rebalance). Headless smoke run: no errors or warnings.
- Waiting for the owner's playtest of User Story 1 (melee with F + direction, enemy attacks, defeat and R).

**Next**
- Owner playtest of User Story 1; adjust `data/combat/demo_combat.tres` if the balance is off.
- `/speckit-implement` continues with User Story 2 (T022-T028: ranged attack, mouse click, auto-targeting), then
  User Story 3 (T029-T032) and Phase 6 (T033-T039).

## 2026-12-14 — Stage 5: Spec 003 turn-based combat (shared selection, User Stories 2 and 3, handoff)

**Done**
- First User Story 2 (T022-T028: ranged attack, mouse click, auto-targeting modes) implemented; the owner's playtest
  replaced the two input styles with one shared selection: a click or Tab selects an enemy (yellow outline), F
  attacks it in melee and E with the ranged attack, Esc clears, a click never attacks; with auto-targeting (T) on,
  F / E with nothing selected select the nearest enemy that attack can reach. The selection follows the enemy until
  it is defeated, the player changes map, Esc or a restart. An attack on a selected enemy that is too far or behind a
  wall uses the turn with a "too far" / "blocked" line. Enter (`confirm`) and "F + direction" removed.
- The change went through `/speckit-specify` (in place, no new branch), `/speckit-plan` (research.md R13 stable
  enemy ids, R14 unreachable attack), `/speckit-tasks` (Phases 5-9, Phases 1-4 kept as the record) and
  `/speckit-analyze` (three rounds; F1: clear the selection on a map change, because a pursuer on the crossed edge
  arrives in the same turn and keeps its id).
- `/speckit-implement` Phases 5-9: `MapState.ids`, `Pursuer.id`, `AttackOutcome.reach`, `WorldEngine.enemy_ids` /
  `enemy_at` / `enemy_cell`, `Targeting` rewritten without modes, `WorldDemo` input through it with mouse clicks;
  translation rows `combat.log.too_far`, `combat.log.blocked`, changed `ui.demo.combat_keys` (confirmed by the
  owner), `ui.hud.melee_direction` removed. User Story 3: a seeded 200-action replay through `Targeting` and a data
  test of every combat value. The owner playtested User Stories 1, 2 and 3; the balance of research.md R11 is kept.
- Handoff: `specs/architecture.md` (combat, enemy ids, combat data format, input path), dual design documents
  (format comparison filled, both documents Implemented), `CLAUDE.md`, `TODO.md` (Spec 003 done, the enemy density
  note resolved).

**Status**
- On branch `003-turn-based-combat`, nothing committed yet. `py -3.15 tools/check.py` passes (305 GdUnit4 tests);
  the assertion report shows 1 changed assertion (`tests/data/demo_world_test.gd`, enemy count, from the
  rebalance). Headless smoke run: no errors or warnings.

**Next**
- On the owner's request: commit on `003-turn-based-combat`, push, `gh pr create --base develop`, merge on GitHub
  once the checks pass, then `git pull --ff-only` on `develop`.
- Spec 004 field of view (`/speckit-specify` from an up-to-date `develop`).

## 2026-12-14 Spec 004 Codex collaboration

Writer: Claude
Reviewer: Codex
Findings: C01 Accepted (index in the revision digest), C02 Escalated (plugin tools in codex exec; owner accepted the risk), C03 Accepted (clean review is exit 0), C04 Accepted (one trailer per commit), C05 Accepted (author must match local user.email), C06 Accepted (trailer block only), C07 Accepted (rule against renaming history), C08 Accepted (strict Findings format), C09 Accepted (skill inventory with SKILL.md), C10 Accepted (missing evidence or hooks fails), C11 Accepted (tilde and indented code ignored), C12 Accepted (collaboration rules completed), C13 Accepted (email privacy settings restored), C14 Withdrawn (owner steps still pending)

**Done**
- `AGENTS.md` is the shared rule book; `CLAUDE.md` includes it and keeps only Claude Code specifics; skills copied to
  `.agents/skills/`; roadmap renumbered by topic (field of view is Spec 005).
- New checks: `agent-setup` item (`tools/agent_setup_check.py`), `commit-msg` hook (`tools/commit_trailer.py`),
  handoff-note fields in `tools/check_session_log.py`.
- Review call (`tools/review_call.py`, by Codex) and peer notice (`tools/peer_notice.py`, by Codex); Spec Kit
  review points in three skills. Codex final review: three rounds.
- Codex project hooks never ran (no hook trust in the extension): every Codex guard is manual (`evidence.md`,
  research.md R87).

**Status**
- Uncommitted on `004-codex-collaboration`. The full check passes (8 items including `agent-setup`).

**Next**
- Owner: T043 commit-message check on a scratch branch; T046 five questions in fresh sessions.
- Then `Status: final` in `evidence.md`, commit, push, pull request; after the merge
  `py -3.15 tools/github_protection.py --apply`.

## 2026-12-14 Spec 004 Codex collaboration (owner verification, final)

Writer: Claude
Reviewer: Codex
Findings: C01 Accepted (index in the revision digest), C02 Escalated (plugin tools in codex exec; owner accepted the risk), C03 Accepted (clean review is exit 0), C04 Accepted (one trailer per commit), C05 Accepted (author must match local user.email), C06 Accepted (trailer block only), C07 Accepted (rule against renaming history), C08 Accepted (strict Findings format), C09 Accepted (skill inventory with SKILL.md), C10 Accepted (missing evidence or hooks fails), C11 Accepted (tilde and indented code ignored), C12 Accepted (collaboration rules completed), C13 Accepted (email privacy settings restored), C14 Withdrawn (owner steps still pending)

**Done**
- T043: the owner ran the commit-message check on a scratch branch (refused without a trailer, accepted with
  `Writer: owner`) and deleted the branch.
- T046 / T047: both agents answered the five questions of the answer key and "where did this spec stop?" in fresh
  sessions; every verdict passes (`evidence.md`, SC-001, SC-006).
- T049: `evidence.md` is `Status: final`; Codex is shown ready as reviewer, not demonstrated as writer (FR-019).

**Status**
- Every task of Spec 004 is done; uncommitted on `004-codex-collaboration`. T050: `py -3.15 tools/check.py` passes (8 items);
  the assertion report shows 0 changed assertions since `develop`.

**Next**
- On the owner's request: commit, push, `gh pr create --base develop`, merge on GitHub once the checks pass,
  `git pull --ff-only` on `develop`, then `py -3.15 tools/github_protection.py --apply`.
- Spec 005 field of view (`/speckit-specify` from an up-to-date `develop`).

## 2026-12-15 Spec 005 field of view

Writer: Claude
Reviewer: Codex
Findings: E-C01 Accepted (unseen enemies steer by last known cell or home only), E-C02 Accepted (pursuit decided before leaving the departure cell), E-C03 Accepted (one movement rule for every map), E-C04 Accepted (one refused step forgets the player), E-C05 Accepted (sight range 1 to 40 inclusive), E-C06 Accepted (SC-005 workload and median defined), E-C07 Accepted (departure check updates every enemy first), E-C08 Accepted (a wall is visible only within range), E-C09 Escalated (owner accepted the fix of US2 scenario 5), D-C01 Accepted (view updated every turn incl. the fatal one), D-C02 Accepted (memory cleared on arrival, home from the next action), D-C03 Accepted (hidden-crossing playtest split in two), D-C04 Accepted (benchmark uses pre-turn enemy cells), D-C05 Accepted (symmetry checked at range 40 on shipped maps), D-C06 Escalated (owner accepted the T004 wording fix), F-C01 Accepted (replay compares exact cells and memory per map, fatal turns too)

**Done**
- Spec 005 (`specs/005-field-of-view/`): `Vision` (one symmetric line-of-sight rule with a round range and the
  corner rule), optional `VisionResource` on the world and `sight_range` per enemy kind (1..40, errors V1-V3);
  `MapState.seen` / `last_known`, `WorldState.visible`; enemies chase only what they see, search the last known
  cell, then go home, on every map; departure sight check before pursuit; selection, cycling, auto-targeting and
  attacks only on visible enemies; fog of war in `MapView` (visible, remembered, unknown).
- Tests first for `scripts/core/` (12 new suites, 396 test cases in all); timing test: median 759 us per turn on a
  40 x 22 map with 12 enemies (limit 5 ms).
- Owner playtest passed after lowering the demo's enemy sight range from 6 to 4 (data only; legacy-design.md
  "Decision Log"). `specs/architecture.md`, `format-comparison.md`, `AGENTS.md` and `TODO.md` updated.
- Spec 004 T051: the owner ran `py -3.15 tools/github_protection.py --apply` on 2026-12-15.
- AI-generated content: none in this feature.

**Status**
- Every task of Spec 005 is done; uncommitted on `005-field-of-view`. `py -3.15 tools/check.py` passes (8 items);
  the assertion report shows 0 changed assertions since `develop`. Final review round 2 has no open id.

**Next**
- On the owner's request: commit, push, `gh pr create --base develop`, merge on GitHub once the checks pass,
  `git pull --ff-only` on `develop`.
- Owner decision: retune attack ranges and sight ranges once weapons and skills exist (Spec 007 / 008).
- Spec 006 enemy AI (`/speckit-specify` from an up-to-date `develop`).
## 2026-12-15 Spec 006 enemy AI implementation handoff

Writer: Codex (taking over from Claude after T044)
Reviewer: Codex (expectations and design), Claude (final review unrecorded)
Findings: E-C01 Accepted (US1 test and SC-005 now gain sight first then lose it behind a wall), E-C02 Accepted (Current cell excluded from wander picks; pause starts after the landing action), E-C03 Accepted (Seeing the player drops wander cell and pause; wandering restarts with a new pick), E-C04 Accepted (Seed is a signed 64-bit integer negatives and 0 valid omitted means 0), E-C05 Accepted (Behavior data optional; built-in never-flee radius-0 personality when absent), E-C06 Accepted (FR-010 reports the state of the most recent action; init skip and arrival defined), E-C07 Accepted (SC-001 limited to empty maps; blocked and occupied cases checked separately), E-C08 Accepted (SC-002 asserts per-personality coverage; never-flee personality keeps chasing), E-C09 Accepted (FR-002 now exempts the walk home that ends next to an occupied home cell), E-C10 Accepted (FR-007 defines flee-minded without sight; it records nothing when hit flees on sight), E-C11 Accepted (US3.6 now chases or flees by personality and current health on reacquiring sight), E-C12 Accepted (Wander radius 0 always means walk home; stated in US2 intro US2.5 and US3.2), E-C13 Accepted (Flee-minded enemies record no departure cell and never search it US4.4 FR-007), D-C01 Accepted (B1 no longer stops validation; T006 expects B1 together with B2), D-C02 Accepted (T008: with max_health 0 only WOUNDED is false; ON_SIGHT stays true), D-C03 Accepted (T044 and R15: no defeat possible every wait advances mode mix asserted), D-C04 Accepted (Fatal-turn skip asserted in T014; pursuit mode transfer moved from T012 to T028)

**Done**
- Claude implemented shortest paths, initiative, provocation, wandering, searching and flight, plus demo data,
  peaceful drawing, the scavenger translation and tests. See research.md R13 for approved test changes.
- Codex bounded the wander search by radius and avoided repeated floor checks. Updated architecture,
  design comparison, tools and content records. See specs/006-enemy-ai/evidence.md for the handoff.

**Status**
- The owner passed all seven SC-005 scenarios. Uncommitted on 006-enemy-ai. All eight local checks passed, including 528 GdUnit4 cases. Median wait
  1745 us over 100 timed turns (limit 5000 us). The previous GdUnit4 exit warnings about 11 ObjectDB
  instances and five resources persisted. No test orphans reported.
- The final review returned a header without its separator row. The review tool rejected it and wrote no
  record. T053 stays open. No automatic retry.

**Next**
- Resolve final review before closing the spec. Run the full check
  on the final revision. Commit and publish only on the owner's instructions.


## 2026-12-15 Spec 006 replay verification

Writer: Codex
Reviewer: Independent final review pending (T053)
Findings: Self-C01 Accepted (Checked crossing turns against the model), Self-C02 Accepted (Checked exact wander steps and pause counts), Self-C03 Accepted (Confirmed world order in architecture)

**Done**
- Verified the existing crossing and wandering fixes after the handoff. Added an explicit failure for any
  replay action that does not advance one turn. The 240-turn probe included 48 crossings and rejected
  four corrupted snapshots. See specs/006-enemy-ai/evidence.md.
- Confirmed the documented turn order matches WorldEngine._enemies_act.

**Status**
- All eight local checks passed. All 528 GdUnit4 cases passed. Median wait was 1757 us against 5000 us.
  The prior Godot exit warnings remain. No gameplay changes in this follow-up. Uncommitted on 006-enemy-ai.

**Next**
- T053 is the only open task. The owner deferred independent review. No retry was made.

## 2026-12-15 Spec 006 final self-review

Writer: Codex
Reviewer: Codex (owner-approved self-review for T053 only)
Findings: C01 Accepted (Verified crossing actions on every advanced turn), C02 Accepted (Verified exact wander cells and pause counts), C03 Accepted (Verified world order against the engine)

**Done**
- Closed T053 by owner request. The owner reported that Claude had exhausted its usage allowance.
  This was a cost exception for Spec 006 only. No independent final sign-off was obtained.
- Recorded the scope and verification in specs/006-enemy-ai/evidence.md. All 55 tasks are checked.

**Status**
- All eight local checks passed with 528 GdUnit4 cases on the reviewed implementation. The owner passed
  all seven playtest scenarios. No open self-review findings. The branch is uncommitted.

**Next**
- Commit and publish only on the owner's instructions. Verify SC-004 again in GitHub CI.

## 2026-12-15 Spec 006 TurnEngine test cleanup

Writer: Codex
Reviewer: Codex (owner-approved self-review under the Spec 006 cost exception)
Findings: none

**Done**
- T056 disconnects the snapshot callback after the synchronous move to break its reference cycle.
  Duplicate notifications still fail the test. No production code changed in this follow-up.

**Status**
- All 56 tasks complete. All eight local checks passed. Neither the isolated 16-case suite nor the
  full 528-case run reported leaked ObjectDB instances or resources still in use at shutdown.

**Next**
- Await owner instructions for commit and publication. GitHub CI remains pending.

## 2026-12-20 Spec 007 design complete

Writer: Claude
Reviewer: Codex
Findings: C01 Accepted (Tiny fractions are a recorded exception in FR-023), C02 Accepted (Number keys use numbered skills only), C03 Accepted (The catalog stays closed after defeat)

**Done**
- Spec 007 "Data layer" went through specify, plan, tasks and analyze. The documents are in
  `specs/007-data-layer/`, with 60 tasks. The owner accepted the design and the Chinese texts, which wait in
  `translations/drafts/007-data-layer.md` for T003.
- The findings above are from `design-review`, closed in round 2. The seven `expectations` findings closed in round 3.
- `TODO.md` records Gemini as a third reviewer, in its own later spec.
- Read the owner's Agent-Hub (read-only, nothing dispatched) and gave the owner an analysis request for Codex about
  role assignment and project selection.

**Status**
- No code is written and no task is checked. `language`, `publish-audit` and `agent-setup` passed. The full check and
  GdUnit4 were not run, because only documents changed. Uncommitted on `007-data-layer`.

**Next**
- `speckit-implement` for Spec 007. T001 and T002 record the current gameplay before any other change. Stop and report
  to the owner after Phase 3 (T023).

## 2026-12-21 Spec 007 data layer implementation

Writer: Claude
Reviewer: Codex
Findings: E-C01 Accepted (Reach is checked only for the aimed enemy of an area), E-C02 Accepted (Both slots need radius cost and cooldown 0; melee range is 1), E-C03 Accepted (A skill named twice by the player is a data error), E-C04 Accepted (Cost and cooldown are whole numbers of 0 or more), E-C05 Accepted (A damage roll is made only on a hit enemy by enemy), E-C06 Accepted (Cooldown and stamina are checked before auto-targeting), E-C07 Accepted (All entry numbers are whole; a fraction is a data error), D-C01 Accepted (Tiny fractions are a recorded exception in FR-023), D-C02 Accepted (Number keys use numbered skills only), D-C03 Accepted (The catalog stays closed after defeat), F-C01 Accepted (Hit chance bounds checked while the catalog has errors), F-C02 Accepted (Duplicate entries keep their reference checks), F-C03 Accepted (Pressing C clears a shown refusal), F-C04 Accepted (KI-002 counts one message per monster cell), F-C05 Accepted (Entries without an id keep their reference checks), F-C06 Escalated (Owner kept the empty-map early return as known defect KI-003)

**Done**
- Implemented all 60 tasks of `specs/007-data-layer/`: the catalog folder `data/catalog/` (skills, monsters, items,
  player as JSON), `CatalogParser` with `CatalogFields` and `CatalogRules` (messages D1 to D29), `CombatSource`
  (D30 to D34), skills with cost, cooldown, heal and area in `SkillTurn` and `WorldEngine.attack`, stamina, number
  keys 1 to 9, the catalog screen on C, 83 translation rows. Pandora evaluated and not adopted.
- A 240-action recording of the demo, made before any data moved, replays identically (SC-001). 500 catalog entries
  load in about 19 ms (SC-004). The owner passed the playtest of quickstart.md.
- Phase 6 tests were not run red before implementation; the red run was made afterwards in a throwaway copy (18 of
  19 failed for the right reason, the wiring test is marked expected green). From then on every new test was run red
  first. The owner decided on a red-first gate as the next spec (`TODO.md`).
- New `docs/KNOWN_ISSUES.md` (linked from `AGENTS.md`): KI-001 (a broken start map also reports no player start,
  Spec 002), KI-002 (an unusable `monsters.json` makes monster glyphs unknown characters), KI-003 (a world without
  maps checks nothing else, Spec 002); all three reproduced, root causes known, kept by owner decision.
- Updated `specs/architecture.md`, `docs/TOOLS.md`, `TODO.md`, `assets/AI_CONTENT.md`, `AGENTS.md`, and the dual
  design documents (`format-comparison.md` verdict, `legacy-design.md` decision log).

**Status**
- All eight local checks pass. Final review closed in round 3 (F-C06 decided by the owner). Uncommitted on
  `007-data-layer`.

**Next**
- Commit, push, pull request and merge only on the owner's instructions, each step separately.
- After the merge: the red-first test gate spec (`speckit-specify` from an up-to-date `develop`), then Spec 008.

## 2026-12-21 Red-first test gate paused

**Done**
- Drafted the specification and quality checklist on `setup-red-first-test-gate`. No implementation started.

**Status**
- Paused by the owner pending the Agent Hub upgrade. All eight local checks passed before this note.
- The expectations review did not start because the review tool requires a numbered branch. Work remains uncommitted.

**Next**
- After the upgrade, verify review support for setup branches and complete the expectations review before planning.

Writer: Claude
Reviewer: Pending at pause (the numbered-branch check prevented review)
Findings: none

## 2026-12-28 Red-first tooling and Hub compatibility

Writer: Codex
Reviewer: Claude
Findings: E-C01 Accepted (Keep approved roles), E-C02 Accepted (Separate local and native acceptance), E-C03 Accepted (Use a loadable assertion), E-C04 Accepted (Restore original evidence or defer), E-C05 Accepted (Disclose fixtures), E-C06 Accepted (Define rollover), F-C01 Accepted (Normalize line endings), F-C02 Accepted (Scan full test bodies), F-C03 Accepted (Include merge parents)

**Done**
- Added the private red recorder, Claude pre-edit guard, manual guard, proposed-tree check and
  setup review support. Verified a real red-to-green GdUnit run in a temporary project.
- Checked the active external Hub configuration and tested a hook proposal in memory.
  Prepared the roadmap worksheet under specs/setup-red-first-test-gate/.

**Status**
- All nine local checks passed in the proposed-tree rehearsal after corrections, including
  219 tool tests and 673 GdUnit tests. The second requirements and implementation reviews
  had no open findings.
  The work remains on setup-red-first-test-gate. No native handoff is claimed.

**Next**
- Keep the project assignments and current Git feature hook. Resume T05 only with compatible
  native role validation, approved runners, research hooks and a supported spec transition.
  After a verified handoff, complete the eight pending roadmap reviews in T06.

## 2026-12-29 Agent Hub develop compatibility update

Writer: Codex
Reviewer: Pending local review
Findings: none

**Done**
- Pinned the external Hub to develop b4d13023e2ac89186756dae48d98f16f72c233c2.
  Read native onboarding blockers and accept explicit inventory and ledger paths.
  The active installation reported matching roles. Its untracked draft was left intact.
- Verified the in-memory Git-first hook preview with the pinned parser. A temporary clean
  clone without a database blocked as expected. No live hooks, grants or assignments changed.

**Status**
- Nine local checks passed before the optional evidence arguments were added. All seven
  focused Hub tests passed with those arguments. Native dispatch remains blocked.

**Next**
- Verify a clean installation with the active project configuration. Resolve HOOK_MISMATCH,
  CHECKPOINT_UNKNOWN, INVENTORY_UNKNOWN and BATCH_STOP before native acceptance.

## 2026-12-29 Claude review diagnostics

**Done**
- Split execution errors, permission denials and invalid Claude responses. Keep the
  read-only profile and single invocation. Suppress raw Claude failure output.

**Status**
- Four simulated CLI tests failed before the change and passed afterward. The last
  live review returned a combined error. Its exact cause remains unknown.

**Next**
- Use the new diagnostics at the next authorized review. No automatic retry.

Writer: Codex
Reviewer: Claude
Findings: C04 Accepted (Complete the handoff fields and check status), C05 Accepted (Cover preflight failure paths), C06 Accepted (Separate historical and current Hub evidence)

**Status update**
- All nine checks passed for the diagnostics revision, including 228 tool tests.
  The subsequent live review completed with C04 through C06. Only the last scope
  was recorded, so a full review is still required for that revision.

## 2026-12-29 Setup review corrections

Writer: Codex
Reviewer: Claude
Findings: C04 Accepted (Appended missing metadata), C05 Accepted (Added isolated preflight regression tests), C06 Accepted (Dated both validator results)

**Done**
- Preserved all repeated and grouped review paths. Added isolated checks for onboarding
  failures and missing checkpoint storage. Updated the Hub evidence and handoff fields.

**Status**
- The repeated scope test failed before the fix. Three preflight tests passed on the
  existing implementation. All nine local checks passed after the fixes, including
  232 tool tests and 673 GdUnit tests. The working copy passed the session log field check.

**Next**
- Verify the full scope in the review report before publishing. Keep T05 and T06 pending.

## 2026-12-29 T05 hook migration and enrollment request

Writer: Codex
Reviewer: Claude (local review relay)
Findings: none

**Done**
- Verified the previous review covered all 13 paths. Resumed T05 with Hub df153cc.
  Verified the isolated hook migration and byte restoration, then applied the approved four
  additions with a private backup. The live restore preview matches the original file.
- Updated the pin and native blocker diagnostics. Counted the Git command separately from
  its preserved prompt. Submitted one local enrollment request for this setup branch.

**Status**
- All nine local checks passed, including 234 tool tests and 673 GdUnit tests.
  The 13 isolated Hub tests passed. The actual roles and hooks match. The operator request
  is pending. Eight custom entries differ and the release has no verified batch ledger here.

**Next**
- Have the independent operator verify the queued request and partial design inputs.
  Recheck the partition before runner and policy deployment. Reconcile inventory and
  batch evidence without replacing custom routes. No live dispatch or T06 approval yet.

## 2026-12-29 T05 review corrections

Writer: Codex
Reviewer: Claude
Findings: C07 Accepted (Document mandatory hooks and prerequisites), C08 Accepted (Report hook drift alongside earlier blockers)

**Done**
- Documented external checkpoint execution and verified a hook drift regression before
  preserving the other preflight blockers. The original request digest still matches.

**Status**
- Nine local checks passed with 235 tool tests and 673 GdUnit tests. Enrollment remains pending.

**Next**
- Continue from the operator decision on the existing request. Keep dispatch blocked until
  all onboarding and runtime checks pass.

## 2026-12-29 T05 direct project enrollment

Writer: Codex
Reviewer: Claude (local review relay)
Findings: none

**Done**
- Pinned d9e015d. Added single-project doctor checks and retained explicit batch validation.
  Reused the original request for one approved enrollment. Confirmed BOUND on reopening the
  same partition. Queued a separate INSTALL request and verified its target.

**Status**
- All nine local checks passed, including 237 tool tests. The isolated Hub clone passed
  28 enrollment, deployment and trust tests. Direct installation, roles and hooks match.
  The live partition is at init with no runners. Dispatch is blocked.

**Next**
- The protected operator must verify the current INSTALL request and specify policy,
  install the native validator and check the partition before initialization.
  Do not repeat enrollment or reuse batch evidence. T06 still requires live receipts.

**Review update**
- The local Claude invocation reported two Glob permission denials. No findings table
  was recorded for this revision. Review remains open pending an authorized new call.

## 2026-12-29 T05 installation stopped on Hub branch change

Writer: Codex
Reviewer: Pending
Findings: none

**Done**
- Updated the project tool and test pin to 5f71795. Preserved the original bound spec.
  Ran the native installer once. Its release recheck stopped before backup or installation.

**Status**
- All nine local checks passed, including 237 tool tests. Five isolated Hub install tests
  passed. The active Hub left develop during confirmation. No installation ledger was
  created. Enrollment remains BOUND at init. No repeat attempt or dispatch was made.

**Next**
- Wait for external work to finish. Verify the active Hub is back on the approved develop
  revision and reconcile the original request before any new operator confirmation.
  The local peer review remains pending.

## 2026-12-29 Agent Hub v1.1 installation and init

Writer: Codex
Reviewer: Claude (local review relay)
Findings: none

**Done**
- Pinned the verified v1.1 develop candidate ea17fda. Kept the bound spec and hooks
  unchanged. The confirmed native installer used the existing INSTALL request and
  completed init. Verified the event, settled evidence, receipt and backup integrity.

**Status**
- All nine local checks passed, including 237 tool tests. Both preflights passed in
  project mode at specify. No stage was dispatched through the Hub. Acceptance is
  still unverified and the shared entry differences remain outside project mode.

**Next**
- Do not repeat installation or init. Check the current stage and obtain a valid
  research permit before starting specify. Keep live review and T06 pending.

## 2026-12-31 Spec 008 inventory and equipment closeout

Writer: Codex
Reviewer: Claude
Findings: C01 Accepted (Show selected and available gear drop quantities before confirmation.)

- **Done**: Completed loadout validation, atomic transfer planning, stack focus
  and gear quantity feedback. Recorded the replayed D02 controls, one-gram
  boundaries and owner playtest in specs/008-inventory-equipment/. The demo
  retains its empty start and all approved ranges. The two-jacket preview
  was inspected in English and Traditional Chinese.
- **Status**: Local implementation complete. All nine project check items passed
  across the phase run and affected reruns. GdUnit4 passed 704 cases and the
  tool suite passed 239. Final review round 2 withdrew C01 with no open IDs.
  The work remains on 008-inventory-equipment without a commit or publication.
- **Next**: Obtain separate owner instructions for commit, push, pull request
  and merge. Spec 009 covers roguelike respawn and permanent flags.

## 2026-12-31 Shared limits on incidental tool work

Writer: Codex
Reviewer: Claude
Findings: none

- **Done**: Added shared time, query and retry limits in AGENTS.md on
  setup-tooling-limits. CLAUDE.md includes the same guide. Required checks
  and independent game work remain available. Accounting uses visible
  history without a background timer or a persistent usage log.
- **Status**: All nine local checks passed. Requirements and design
  follow-ups closed all findings. Local final review had no open findings.
- **Next**: Await publication instructions. Spec 009 stays paused with
  its separate changes in the named Git stash. Hub state is unchanged.
