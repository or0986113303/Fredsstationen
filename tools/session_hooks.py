"""Claude Code session hooks: show where the previous session stopped, and save an
excerpt of the session when it ends.

Ported from fin_chart's session_start.sh, scripts/session_show.sh and session_end.py,
without fin_chart's release and pull-request verification parts.

Usage:
  py -3.15 tools/session_hooks.py start   SessionStart: prints the last handoff note, the
                                          excerpt of the last session and the git status;
                                          the output is added to Claude's context.
  py -3.15 tools/session_hooks.py show    The same, for a person in a terminal.
  py -3.15 tools/session_hooks.py end     SessionEnd: saves .dev/session/last_session.md
                                          (hook JSON on stdin).
Both hook modes always exit 0.
"""

from __future__ import annotations

import datetime
import json
import os
import subprocess
import sys
from pathlib import Path
from typing import Any, TextIO

sys.path.insert(0, str(Path(__file__).resolve().parent))

from transcript import is_user_prompt  # noqa: E402

MAX_MESSAGES = 16
MAX_CHARS = 800
LOG_TAIL_LINES = 60
STATUS_LINES = 30

START_INSTRUCTIONS = """
[Instructions for Claude]
The above is the record of the previous session of this project. Before starting work:
1. Summarize the previous progress and open items for the owner in two or three sentences, in Traditional Chinese.
2. Continue according to CLAUDE.md, TODO.md and the constitution draft."""


def project_dir(data: dict[str, Any] | None = None) -> Path:
    env = os.environ.get("CLAUDE_PROJECT_DIR")
    if env:
        return Path(env)
    if data and isinstance(data.get("cwd"), str):
        return Path(data["cwd"])
    return Path(__file__).resolve().parents[1]


def _git(project: Path, *args: str) -> str:
    try:
        result = subprocess.run(
            ["git", "-C", str(project), *args], capture_output=True, timeout=5, check=False
        )
    except (OSError, subprocess.SubprocessError):
        return ""
    return result.stdout.decode("utf-8", "replace").strip() if result.returncode == 0 else ""


def _text_of(content: Any) -> str:
    """The plain text of a message; tool calls and tool results are skipped."""
    if isinstance(content, str):
        return content.strip()
    if isinstance(content, list):
        return "\n".join(
            str(block.get("text", ""))
            for block in content
            if isinstance(block, dict) and block.get("type") == "text"
        ).strip()
    return ""


def read_messages(path: str) -> list[tuple[str, str]]:
    """The last text messages of the owner and Claude in a transcript, as (role, text)."""
    messages: list[tuple[str, str]] = []
    try:
        with open(path, encoding="utf-8", errors="replace") as handle:
            for line in handle:
                try:
                    entry = json.loads(line)
                except ValueError:
                    continue
                if not isinstance(entry, dict):
                    continue
                role = entry.get("type")
                if role == "user" and not is_user_prompt(entry):
                    continue
                if role != "assistant" and role != "user":
                    continue
                if entry.get("isMeta") or entry.get("isSidechain"):
                    continue
                message = entry.get("message")
                if not isinstance(message, dict):
                    continue
                text = _text_of(message.get("content"))
                if not text or text.startswith("<"):
                    continue
                if len(text) > MAX_CHARS:
                    text = text[:MAX_CHARS] + " ... (truncated)"
                messages.append((role, text))
    except OSError:
        pass
    return messages[-MAX_MESSAGES:]


def show(project: Path, out: TextIO) -> None:
    out.write("================ Previous session ================\n")
    log = project / "docs" / "SESSION_LOG.md"
    if log.is_file():
        lines = log.read_text(encoding="utf-8", errors="replace").splitlines()
        out.write(f"\n---- Handoff note (last {LOG_TAIL_LINES} lines of docs/SESSION_LOG.md) ----\n")
        out.write("\n".join(lines[-LOG_TAIL_LINES:]) + "\n")
    excerpt = project / ".dev" / "session" / "last_session.md"
    if excerpt.is_file():
        out.write("\n---- Interaction excerpt at last close (.dev/session/last_session.md) ----\n")
        out.write(excerpt.read_text(encoding="utf-8", errors="replace"))
    else:
        out.write("\n(No saved interaction excerpt yet; one is created when a Claude Code session ends.)\n")
    status = _git(project, "status", "--short", "--branch")
    if status:
        out.write("\n---- Git status ----\n")
        out.write("\n".join(status.splitlines()[:STATUS_LINES]) + "\n")
    out.write("==================================================\n")


def end(stdin: str) -> None:
    try:
        data = json.loads(stdin)
    except ValueError:
        data = {}
    if not isinstance(data, dict):
        data = {}
    project = project_dir(data)
    session_dir = project / ".dev" / "session"
    session_dir.mkdir(parents=True, exist_ok=True)

    now = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    session_id = str(data.get("session_id", ""))
    transcript = str(data.get("transcript_path", ""))
    messages = read_messages(transcript) if transcript else []

    lines = [
        f"Ended: {now}",
        f"Reason: {data.get('reason', '')}",
        f"Session ID: {session_id} (resume the full conversation with `claude --resume {session_id}`)",
        "",
        "Uncommitted changes:",
        _git(project, "status", "--short") or "(none, or not a git repository)",
        "",
        f"Last {len(messages)} interactions:",
    ]
    for role, text in messages:
        lines.append(f"\n[{'Owner' if role == 'user' else 'Claude'}]\n{text}")
    if not messages:
        lines.append("(no text messages to extract)")

    (session_dir / "last_session.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    with open(session_dir / "history.log", "a", encoding="utf-8") as handle:
        handle.write(f"{now}\t{session_id}\n")


def main(argv: list[str]) -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    mode = argv[0] if argv else ""
    try:
        if mode in ("start", "show"):
            show(project_dir(), sys.stdout)
            if mode == "start":
                sys.stdout.write(START_INSTRUCTIONS + "\n")
        elif mode == "end":
            end(sys.stdin.buffer.read().decode("utf-8", "replace"))
        else:
            sys.stderr.write("Usage: py -3.15 tools/session_hooks.py start|show|end\n")
            return 2
    except Exception:  # noqa: BLE001 - a hook must never block starting or exiting a session
        pass
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
