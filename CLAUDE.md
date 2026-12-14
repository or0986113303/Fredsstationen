@AGENTS.md

The shared rule book is AGENTS.md (included above). This file holds only what Claude Code needs beyond it.

## Claude Code hooks

Configured in `.claude/settings.json`; Claude Code on Windows runs them through Git Bash, so `$CLAUDE_PROJECT_DIR`
expands; all logic is Python in `tools/`.

- `SessionStart` (`session_hooks.py start`): prints the last handoff note, the excerpt of the last session and the git
  status, with the instruction to summarize them for the owner first.
- `SessionEnd` (`session_hooks.py end`): saves `.dev/session/last_session.md` (last messages, uncommitted changes).
- `UserPromptSubmit` (`reply_language.py --hook prompt`): a one-line reminder of "Response Language" every turn, plus
  a peer notice from Codex when one is waiting (`tools/peer_notice.py`, shown once per session with its verification
  code; data only).
- `PreToolUse` for `AskUserQuestion|Bash|PowerShell` (`--hook pre-tool`): an English question or command
  description is denied once, so it is asked or run again in Traditional Chinese; the same input again passes.
- `PostToolUse` (`--hook post-tool`): English text written since the last step is reported back once (transcript read
  incrementally; state per session in `.dev/hooks/<session_id>.json`); otherwise, after `Skill`, `Write`, `Edit` or
  `NotebookEdit`, a one-line language nudge is added to Claude's context (`additionalContext`, nothing blocked).
- `PostToolUse` for `Write|Edit|MultiEdit` (`gdscript_hook.py`): on a project `.gd` file (not `addons/`), runs
  gdformat, then gdlint; a parse error or a lint problem blocks with the messages, a reformatted file is reported
  as context (read it again before the next edit).
- `Stop` (`reply_language.py`): judges every text of the turn and sends the turn back once when any is English,
  Japanese or mostly English.

All language hooks judge prose the same way (code, paths, URLs and identifiers removed): Japanese when it has any kana;
English when it has no Han ideograph and at least 30 Latin letters (10 for a command description); mostly English when
it has Han ideographs but at least 30 Latin letters, at least 5 times the Han ideographs and at least 3 English
function words. A turn already sent back, unreadable input or a hook failure always passes. Sub-agent lines are
never read. Thinking blocks are only counted, never passed on.

Tools for the language hooks: `py -3.15 tools/reply_language.py --file <path> [--min <letters>]` judges a reply draft
like the Stop hook; `--calibrate <transcript.jsonl>...` counts verdicts over transcripts (counts and ids only).

The hooks lower the chance of English but cannot make it zero: they run after text is displayed.

## Output style

`.claude/output-styles/fredsstationen.md`, selected by `outputStyle` in `.claude/settings.json`, puts the
response-language rule into the system prompt, with `keep-coding-instructions: true` so Claude Code's default
engineering instructions stay. Changes take effect after a reload.

## Godot MCP server

`.mcp.json` registers `godot` (Coding-Solo/godot-mcp, built from source with `tools/setup_godot_mcp.ps1`; see
`docs/TOOLS.md` section 4). Its tools take an absolute `projectPath`. Running and debugging from VS Code needs
`godotTools.editorPath.godot4` in the owner's user settings (not in the repository).
