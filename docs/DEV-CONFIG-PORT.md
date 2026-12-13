# Porting the Development Setup from fin_chart

> Date: 2026-12-12. Source project: `E:\SW\Code\flutter\fin_chart` (Flutter, WSL).
> Target: this project (Godot 4.7, Windows native). Decisions confirmed by the owner on 2026-12-12.

fin_chart has a mature Claude Code setup (rules, hooks, Spec Kit skills, memory). This document records what is
carried over, what is rewritten for Windows, and what is rebuilt for Godot. The tasks are scheduled in
[TODO.md](../TODO.md).

## Decisions

| # | Topic | Decision |
|---|---|---|
| 1 | Hooks and their dependencies | Port in three batches (below); the hooks also need a trimmed `scripts/_env.sh`, without which they silently do nothing |
| 2 | Parts that do not run on Windows | Replace them; choices in "Windows alternatives" (confirmed 2026-12-12): Git Bash by full path, **all hook logic in Python** (no Dart in this project), no `dev_config/` mirror, fin_chart's release / PR-verification parts dropped |
| 3 | Language | Follow fin_chart: **every file is English**; only the conversation with the owner is Traditional Chinese. Required changes in "English-only migration" |
| 4 | Memory | Copy only the general feedback memories (done, batch 1) |
| 5 | Spec Kit | Install 1.5.0 with `specify init`; merge fin_chart's 1.4.3-based override templates into the 1.5.0 built-ins by hand |
| 6 | Git hooks | Do not copy fin_chart's `check.sh` pipeline; build a Godot one (gdlint, gdformat, headless tests) |

**Location**: fin_chart keeps its tools in `scripts/` and `tool/`; here `scripts/` is reserved for GDScript
(`scripts/core/`, `scripts/nodes/`), so every development tool lives in `tools/` (with a `.gdignore`, so Godot skips
it), their tests in `tools/tests/`, the git hooks in `tools/githooks/`, and the Claude Code hooks in `.claude/hooks/`.
Below, fin_chart paths name the source; the targets are under `tools/`.

## Batches

### Batch 1: copy as is (done 2026-12-12)

Memories copied (rewritten without fin_chart references) into the Windows memory folder of this project:
`autonomy-file-writes`, `safety-classifier-stops`, `speckit-every-step-named`, `zh-wording-thin-wrapper`,
`reply-language-japanese-drift` (the lesson of fin_chart's `reply-language-kana-gap`).

Not copied: `dart-edit-one-per-message`, `no-expect-in-fake-handlers`, `flaky-icons-perf-test` (Dart / Flutter
specific); `commit-checks-by-change`, `lth-sth-research`, `open-branches-*`, `wallet-count-029-request` (fin_chart
work); `reply-language-self-check` (comes with batch 2, it needs `tool/reply_language.dart`).

The "Git Branches" and "Session Log" sections of fin_chart's `CLAUDE.md` are adapted as part of the English rewrite of
`CLAUDE.md` (TODO stage 0.5), so they are written once, in English.

### Batch 2: rewrite for Windows (done 2026-12-12)

Result: `tools/transcript.py`, `tools/reply_language.py`, `tools/session_hooks.py` (standard library only) with 51
`unittest` tests next to the 12 of the publish audit; hooks in `.claude/settings.json` call
`py -3.15 "$CLAUDE_PROJECT_DIR/tools/..."` directly. Deviations from the plan below:

- No shell wrappers and no `_env.sh`: with all logic in Python the wrappers added nothing. Claude Code on Windows runs
  hook commands through Git Bash (verified: `$CLAUDE_PROJECT_DIR` expanded and the hooks fired in the same session), so
  the WSL `bash` on `PATH` is never involved.
- Thinking blocks are never quoted or passed on (fin_chart's lesson about the safety classifier). Since 2026-12-13
  `tools/transcript.py` counts the thinking blocks with kana, and the `PostToolUse` and `Stop` hooks report the count
  only; visible thinking in Chinese is also in the output style.
- The pre-tool check also covers the PowerShell tool's `description`; the prompt reminder is `--hook prompt`.
- The edit order guard is not ported (no Dart; reconsider with the GDScript post-edit hook in stage 4).

Original plan:

From `fin_chart/dev_config/claude/`:

| Item | Source | Change |
|---|---|---|
| Reply-language hooks | `prompt_language_reminder.sh`, `pre_tool_language.sh`, `post_tool_language.sh`, `stop_reply_language.sh` | keep the wrappers; they call the Python tools instead of `dart` |
| Language judge | `tool/reply_language.dart`, `tool/transcript.dart` | **port to Python** (`tool/reply_language.py`, `tool/transcript.py`, standard library only), keeping the rules (kana → Japanese, English / mostly-English thresholds) and porting fin_chart's tests to `pytest` or `unittest` |
| Edit order guard | `pre_edit_guard.sh`, `tool/edit_guard.dart` | only if a GDScript post-edit hook needs it (batch 3); port to Python then |
| Session hooks | `session_start.sh`, `session_end.py`, `scripts/session_show.sh` | drop fin_chart's release and PR-verification parts; `session_end.py` reuses `tool/transcript.py` |
| Environment | `scripts/_env.sh` | drop WSL Flutter / Android paths; keep `PROJECT_DIR`, `LOG_DIR`, `SESSION_DIR`, `strip_ansi`; add the Godot executable path |
| Settings | `settings.json` | new allow list for Godot / gdtoolkit commands; same hook events |
| Memory | `reply-language-self-check` | add with the tools |
| Publish audit | `scripts/publish_audit.sh` | **done**: `tools/publish_audit.py` (history mode, `--worktree`, `--repo`; also flags personal e-mail addresses in file content), tests in `tools/tests/`; run by the `pre-commit` (`--worktree`) and `pre-push` (history) hooks in `tools/githooks/` |
| Git setup | `scripts/install_dev_config.sh` (git part) | **done**: `tools/setup_git.ps1` (`core.hooksPath`, `core.autocrlf false`, `pull.ff only`, LFS filters, noreply check); the LFS hooks live in `tools/githooks/` |
| Branch protection | `scripts/github_protection.sh` | **done**: `tools/github_protection.py` (`--show`, `--apply`, `--check`; required checks in `REQUIRED_CHECKS`, empty until CI); applied to `develop` and `main` on 2026-12-12 |

### Batch 3: rebuild for Godot (before writing game code)

- **Done (2026-12-13)**: Spec Kit 1.5.0 via `specify init --here` with the git extension; fin_chart's overrides
  (`plan-template.md` with Design Delta, `tasks-template.md`, `legacy-design-template.md`,
  `format-comparison-template.md`) ported to Godot in `.specify/templates/overrides/`; the 1.5.0 built-ins equal
  fin_chart's 1.4.3 ones, so no upstream merge was needed.
- Post-edit hook for `.gd` files: `gdformat` then `gdlint`, blocking on errors (replaces `post_edit_analyze.sh`).
- Git hooks and CI: gdlint, gdformat `--check`, GdUnit4 headless tests, language check of repository files.

## Windows alternatives

Findings on this machine (2026-12-12):

- `bash` on `PATH` is `C:\WINDOWS\system32\bash.exe`, the **WSL** launcher, not Git Bash. A hook command
  `bash "$CLAUDE_PROJECT_DIR/..."` would start WSL with a Windows path.
- `python3` is the Microsoft Store alias and fails (exit 49); real Python 3.15.2 runs through `py -3`.
- `timeout` resolves to Windows `timeout.exe` (a pause command, different meaning); `setsid` and `rsync` are missing.
- `dart` is available (`C:\dev\flutter\bin\dart.bat`, from the Flutter SDK).

| Problem | Decision (owner, 2026-12-12) |
|---|---|
| `bash` is WSL's | Call Git Bash by full path in `settings.json` (`"C:/Program Files/Git/bin/bash.exe" ...`); the wrappers stay as in fin_chart. Verify how Claude Code on Windows expands `$CLAUDE_PROJECT_DIR` once with a test hook |
| `python3` stub (`session_end.py`) | Settle one Python version for the project during environment setup (TODO stage 1), and call it the same way everywhere (hooks, scripts, CI) |
| Dart tools (`reply_language`, `transcript`, `edit_guard`) | Port to Python; this project has no Dart dependency |
| `rsync` (`install_dev_config.sh`) | Drop the `dev_config/` mirror: commit `.claude/settings.json` and `.claude/hooks/` directly; a small `tools/setup_git.ps1` sets `core.hooksPath` and `pull.ff only`. The hooks are listed in `CLAUDE.md` so they can be reviewed before they run |
| `setsid`, `timeout` (`session_start.sh`) | Removed together with the release and PR-verification parts, which are fin_chart specific |
| Executable bits (`chmod +x`) | `git update-index --chmod=+x` for the git hook scripts only (Claude Code hooks are started through an interpreter) |

### Python version (to settle in TODO stage 1)

Current state: Python 3.15.2 in `C:\Python315` (reached through `py -3`); `python3` is the Store alias and fails.
Proposal: pin **3.15** in `.python-version`; hooks and scripts call `py -3.15` (works without `PATH` changes and never
hits the Store alias); hook tools use the standard library only, so no virtual environment is needed. `uv tool`
installs (specify-cli, gdtoolkit) manage their own Python. CI uses `actions/setup-python` with the same version.
Optionally turn off the `python.exe` / `python3.exe` App Execution Aliases in Windows settings.

## English-only migration

Rule (from fin_chart): everything written to a file is English — code, comments, test names, documents, specs,
commit messages, PR descriptions, script output, node and resource names. Replies to the owner are Traditional
Chinese. Code, paths and identifiers are never translated in replies.

What this project must change before development starts (TODO stage 0.5):

| # | File / area | Change |
|---|---|---|
| 1 | `CLAUDE.md` | Rewrite in English; add "Response Language" (replies zh-Hant, files English), "Git Branches" and "Session Log" sections adapted from fin_chart; remove "documents are Traditional Chinese" |
| 2 | `README.md` | Rewrite in English (the Chinese title of the reference game goes) |
| 3 | `TODO.md` | Rewrite in English |
| 4 | `docs/constitution-draft.md` | Rewrite in English; add a language principle; change the Git rule from `spec/NNN-<Chinese name>` branches merged into `main` to fin_chart's `develop` / `main` with `NNN-slug` branches (ASCII, kebab-case); use the current skill names (`/speckit-constitution`) |
| 5 | `docs/TOOLS.md`, `docs/ENV-CHECK.md` | Rewrite in English |
| 6 | `.gitattributes` | Translate the comments |
| 7 | Player-facing text | Decided 2026-12-12: CJK only in Godot translation files under `translations/`, the **only** place where CJK is accepted (like fin_chart's `app_strings_zh_hant.dart`). The owner writes dialogue and quest text in Chinese; Claude translates it into English when the English version is needed. Details in "Player-facing text and translation" |
| 8 | Language check for repository files | New tool: scan `.gd` (comments, strings), `.tscn`, `.tres`, `.md`, `.json`, `.cfg` for CJK, with the translation folder as the only exception; part of the checks and CI (batch 3). fin_chart's `language_scan.dart` is Dart-syntax specific and is not reused |
| 9 | Names | Branches, spec folders, node names, signal names, resource ids and file names in ASCII English |

## Player-facing text and translation

Decided by the owner on 2026-12-12.

| # | Topic | Decision |
|---|---|---|
| 1 | Framework | Godot's built-in i18n (TranslationServer) with **key-based CSV** files under `translations/` (columns: `keys`, `zh_TW`, `en`, plus the source hash, see 2). Code and scenes only use keys (`tr("QUEST_001_TITLE")`). A translation management platform (Weblate, Crowdin or Tolgee; the repository is public, so open-source plans may apply once a licence is chosen) is evaluated only when an English release or outside translators come |
| 2 | Out-of-date English | When Claude translates a row, it records a hash of the Chinese text it translated from. A check lists rows whose Chinese changed since (hash differs), rows missing English, and keys used in code but missing in the CSV. Part of the stage 4 language check tool |
| 3 | Dialogue workflow | Dialogue files hold only structure and keys (no CJK); lines live in the CSV. The owner never edits keys: (1) the owner writes the script in plain Chinese, in chat or as a draft under `translations/drafts/`; (2) Claude splits it into the dialogue file (structure + keys) and CSV rows (`zh_TW`, `en`, hash); (3) on request Claude merges them back into a readable script for proofreading. Spec 011 picks Dialogic or Dialogue Manager by how well it supports key-based translation |
| 4 | Glossary | A glossary file under `translations/` fixes the English names of characters, places and items; Claude follows it when translating |
| 5 | Longer English text | Adjusted by hand when found; Godot's pseudolocalization may be used to look for overflow |
| 6 | Fallback locale | `zh_TW` during development (`internationalization/locale/fallback`), so untranslated rows show Chinese, not keys |
| 7 | CJK left in the English column | Checked by hand |
| 8 | Steam | No Steam release planned; development still follows Steam's rules (AI content recorded in `assets/AI_CONTENT.md`, AI translation included) |
| 9 | Fonts | Non-commercial project, but only freely licensed fonts (for example SIL OFL); record each font and its licence. Candidates with CJK coverage for pixel art: Cubic 11, Fusion Pixel Font (verify the licence when choosing) |
