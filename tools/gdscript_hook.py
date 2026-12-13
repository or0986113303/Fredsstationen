"""Claude Code PostToolUse hook for .gd files (replaces fin_chart's Dart analyzer hook).

After Write, Edit or MultiEdit of a .gd file of the project (not under addons/), it runs gdformat on the file, then
gdlint. A gdformat failure (usually a parse error) or a gdlint problem blocks with the messages, so they are fixed
right away; a reformatted file is reported as context, so the file is read again before the next edit. Anything
else, unreadable input, a missing tool or a hook failure, passes silently.

Usage (from .claude/settings.json): py -3.15 "$CLAUDE_PROJECT_DIR/tools/gdscript_hook.py" < hook input JSON
Tests only: FREDS_GDLINT, FREDS_GDFORMAT (the commands), FREDS_CHECK_ROOT (the project).
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
from pathlib import Path

TOOLS = ("Write", "Edit", "MultiEdit")
EXCLUDED = ("addons/",)
MAX_OUTPUT = 4000


def _run(command: list[str], cwd: Path) -> tuple[int, str]:
    result = subprocess.run(command, cwd=cwd, capture_output=True, text=True, encoding="utf-8", errors="replace",
                            timeout=60)
    return result.returncode, (result.stdout + result.stderr).strip()


def project_file(data: dict, root: Path) -> str | None:
    """The project-relative path of the edited .gd file, or None when the hook does not apply."""
    if data.get("tool_name") not in TOOLS:
        return None
    tool_input = data.get("tool_input")
    path = tool_input.get("file_path") if isinstance(tool_input, dict) else None
    if not isinstance(path, str) or not path.endswith(".gd"):
        return None
    try:
        relative = Path(path).resolve().relative_to(root.resolve()).as_posix()
    except ValueError:
        return None
    if relative.startswith(EXCLUDED) or not (root / relative).is_file():
        return None
    return relative


def hook_output(stdin: str, root: Path) -> str | None:
    try:
        data = json.loads(stdin)
        relative = project_file(data, root) if isinstance(data, dict) else None
        if relative is None:
            return None
        file = root / relative
        before = file.read_bytes()
        status, output = _run([os.environ.get("FREDS_GDFORMAT") or "gdformat", relative], root)
        if status != 0:
            reason = f"gdformat could not format {relative} (usually a parse error):\n{output[:MAX_OUTPUT]}"
            return json.dumps({"decision": "block", "reason": reason})
        reformatted = file.read_bytes() != before
        status, output = _run([os.environ.get("FREDS_GDLINT") or "gdlint", relative], root)
        note = f" gdformat reformatted {relative}; read it again before the next edit." if reformatted else ""
        if status != 0:
            reason = f"gdlint found problems in {relative}; fix them now.{note}\n{output[:MAX_OUTPUT]}"
            return json.dumps({"decision": "block", "reason": reason})
        if reformatted:
            return json.dumps({"hookSpecificOutput": {"hookEventName": "PostToolUse",
                                                      "additionalContext": note.strip()}})
        return None
    except Exception:  # noqa: BLE001 - the hook never blocks on its own failure (missing tool, timeout)
        return None


def main() -> int:
    root = Path(os.environ.get("FREDS_CHECK_ROOT") or os.environ.get("CLAUDE_PROJECT_DIR")
                or Path(__file__).resolve().parents[1])
    output = hook_output(sys.stdin.read(), root)
    if output:
        print(output)
    return 0


if __name__ == "__main__":
    sys.exit(main())
