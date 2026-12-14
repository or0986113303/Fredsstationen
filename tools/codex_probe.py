"""Diagnostic Codex hook: records sanitized facts about each hook event (research.md R3, R31, R43).

Called through the bootstrap of specs/004-codex-collaboration/contracts/agent-hooks.md with
`--agent codex --event <Event>` and, during the probe, `--variant posix|windows`. It records, per call, one
JSON line in `.dev/hooks/codex/probe.jsonl`:

- the event name and the variant;
- shell hints (base names of a few environment variables, never full paths);
- the payload's field names and types, never field values;
- the shape of `cwd` and of patch header paths (placeholders, never the paths themselves).

It never records conversation text. Prompt notices use local receipts under `.dev/handoff/`. For UserPromptSubmit it
prints the full output envelope with a harmless context marker, so the owner can ask Codex whether it sees it.
It always exits 0. The probe stays as a diagnostic for later Codex updates (R43); only the configuration stops
calling it.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
import time
from pathlib import Path
from typing import TextIO

CONTEXT_MARKER = "fredsstationen-probe-marker-7f3a"
LOG_DIR = Path(".dev") / "hooks" / "codex"
LOG_NAME = "probe.jsonl"
SHELL_VARIABLES = ("ComSpec", "SHELL", "MSYSTEM", "TERM_PROGRAM")
SHELL_FLAGS = ("PSModulePath",)
PATCH_HEADER = re.compile(r"^\*\*\* (Begin Patch|End Patch|Add File|Update File|Delete File|Move to)(?::\s*(.*))?$")


def _type_name(value: object) -> str:
    if value is None:
        return "null"
    if isinstance(value, bool):
        return "bool"
    if isinstance(value, int):
        return "int"
    if isinstance(value, float):
        return "float"
    if isinstance(value, str):
        return "str"
    if isinstance(value, list):
        return "list"
    if isinstance(value, dict):
        return "dict"
    return type(value).__name__


def field_types(payload: object, prefix: str = "") -> dict[str, str]:
    """Map every dotted field name of a JSON object to its type name (values are dropped)."""
    result: dict[str, str] = {}
    if isinstance(payload, dict):
        for key, value in payload.items():
            name = f"{prefix}.{key}" if prefix else str(key)
            result[name] = _type_name(value)
            if isinstance(value, dict):
                result.update(field_types(value, name))
    return result


def path_shape(path: str) -> dict[str, object]:
    """Describe a path without revealing it."""
    stripped = path.strip()
    if "\\" in stripped and "/" not in stripped:
        separator = "\\"
    elif "/" in stripped and "\\" not in stripped:
        separator = "/"
    elif "/" in stripped:
        separator = "mixed"
    else:
        separator = "none"
    absolute = bool(re.match(r"^([A-Za-z]:[\\/]|[\\/])", stripped))
    segments = [part for part in re.split(r"[\\/]", stripped) if part]
    return {
        "absolute": absolute,
        "separator": separator,
        "segments": len(segments),
        "spaces": " " in stripped,
        "non_ascii": any(ord(char) > 127 for char in stripped),
    }


def _strings(value: object) -> list[str]:
    if isinstance(value, str):
        return [value]
    if isinstance(value, list):
        return [text for item in value for text in _strings(item)]
    if isinstance(value, dict):
        return [text for item in value.values() for text in _strings(item)]
    return []


def patch_headers(payload: object) -> list[dict[str, object]]:
    """Sanitized patch header lines found in `tool_input` (kind and path shape only)."""
    tool_input = payload.get("tool_input") if isinstance(payload, dict) else None
    headers: list[dict[str, object]] = []
    count = 0
    for text in _strings(tool_input):
        for line in text.splitlines():
            match = PATCH_HEADER.match(line.rstrip("\r"))
            if not match:
                continue
            kind, path = match.group(1), match.group(2)
            header: dict[str, object] = {"kind": kind}
            if path:
                count += 1
                header["path"] = f"<path{count}>"
                header["shape"] = path_shape(path)
            headers.append(header)
    return headers


def cwd_shape(payload: object, root: Path) -> dict[str, object] | None:
    cwd = payload.get("cwd") if isinstance(payload, dict) else None
    if not isinstance(cwd, str):
        return None
    try:
        relative = Path(cwd).resolve().relative_to(root.resolve())
        relation = "root" if str(relative) == "." else "nested"
    except ValueError:
        relation = "outside"
    shape = path_shape(cwd)
    return {"relation": relation, "spaces": shape["spaces"], "non_ascii": shape["non_ascii"]}


def shell_hints() -> dict[str, object]:
    hints: dict[str, object] = {}
    for name in SHELL_VARIABLES:
        value = os.environ.get(name)
        if value:
            hints[name] = re.split(r"[\\/]", value.strip())[-1]
    for name in SHELL_FLAGS:
        hints[name] = name in os.environ
    return hints


def _read_payload(stdin: TextIO) -> tuple[str, object]:
    try:
        text = stdin.read()
    except (OSError, UnicodeDecodeError):
        return "unreadable", None
    if not text.strip():
        return "empty", None
    try:
        return "json", json.loads(text)
    except json.JSONDecodeError:
        return "malformed", None


def _repo_root() -> Path:
    return Path(__file__).resolve().parents[1]


def main(
    argv: list[str] | None = None,
    *,
    root: Path | None = None,
    stdin: TextIO | None = None,
    stdout: TextIO | None = None,
) -> int:
    parser = argparse.ArgumentParser(add_help=False)
    parser.add_argument("--agent", default="codex")
    parser.add_argument("--event", default="unknown")
    parser.add_argument("--variant", default=None)
    args, _ = parser.parse_known_args(sys.argv[1:] if argv is None else argv)
    root = root or _repo_root()
    stdin = stdin or sys.stdin
    stdout = stdout or sys.stdout

    started = time.time()
    kind, payload = _read_payload(stdin)
    record = {
        "time": round(started, 3),
        "agent": args.agent,
        "event": args.event,
        "variant": args.variant,
        "stdin": kind,
        "shell": shell_hints(),
        "fields": field_types(payload),
        "cwd": cwd_shape(payload, root),
        "patch_headers": patch_headers(payload),
        "result": "ok",
    }
    try:
        log_dir = root / LOG_DIR
        log_dir.mkdir(parents=True, exist_ok=True)
        with (log_dir / LOG_NAME).open("a", encoding="utf-8") as log:
            log.write(json.dumps(record, ensure_ascii=True) + "\n")
    except OSError as error:
        print(f"codex_probe: cannot write the log: {error.strerror}", file=sys.stderr)

    if args.event == "UserPromptSubmit":
        from peer_notice import receive
        context = CONTEXT_MARKER
        notice = receive("codex", payload, root)
        if notice:
            context += "\n" + notice
        envelope = {"hookSpecificOutput": {"hookEventName": "UserPromptSubmit", "additionalContext": context}}
        stdout.write(json.dumps(envelope) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
