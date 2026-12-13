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
