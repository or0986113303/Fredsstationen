"""Commit-message check (Spec 004 research.md R9, R30; data-model.md WriterTrailer), run by the commit-msg hook.

Every commit names exactly one writer with one of these trailers:
    Co-Authored-By: Claude <model name> <noreply@anthropic.com>
    Co-Authored-By: Codex <noreply@openai.com>
    Writer: owner
and its author address is a GitHub noreply address. Merge commits (MERGE_HEAD present) are exempt.

Usage: py -3.15 tools/commit_trailer.py <commit message file>
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

VALID = {
    "claude": re.compile(r"^Co-Authored-By: Claude \S(?:.*\S)? <noreply@anthropic\.com>$"),
    "codex": re.compile(r"^Co-Authored-By: Codex <noreply@openai\.com>$"),
    "owner": re.compile(r"^Writer: owner$"),
}
TRAILER = re.compile(r"^(?:Co-Authored-By|Writer):", re.IGNORECASE)
NOREPLY = re.compile(r"<[^<>\s]+@users\.noreply\.github\.com>")
HINT = ("add exactly one of: 'Co-Authored-By: Claude <model name> <noreply@anthropic.com>', "
        "'Co-Authored-By: Codex <noreply@openai.com>' or 'Writer: owner' (a commit the owner wrote)")


def trailer_block(message: str) -> list[str]:
    """The last paragraph of the message (comment lines removed): git's trailer block."""
    text = "\n".join(line.rstrip() for line in message.splitlines() if not line.startswith("#")).strip()
    block = [line.strip() for line in text.split("\n\n")[-1].splitlines()] if text else []
    # A paragraph with prose is not a trailer block (git's rule): every line must be `Key: value`.
    return block if all(re.match(r"^[A-Za-z][A-Za-z0-9-]*: \S", line) for line in block) else []


def check(message: str, author_ident: str, expected_email: str | None = None) -> list[str]:
    """Problems with the message's writer trailer and the author address; empty when valid."""
    problems = []
    lines = trailer_block(message)
    seen: dict[str, int] = {}
    for line in (line for line in lines if TRAILER.match(line)):
        writer = next((name for name, pattern in VALID.items() if pattern.match(line)), None)
        if writer is None:
            problems.append(f"malformed writer trailer '{line}': {HINT}")
            continue
        if line in seen:
            problems.append(f"the trailer '{line}' is written twice")
        seen[line] = seen.get(line, 0) + 1
    writers = {next(name for name, pattern in VALID.items() if pattern.match(line)) for line in seen}
    if not seen and not problems:
        problems.append(f"no writer trailer: {HINT}")
    elif len(writers) > 1 or len(seen) > 1:
        problems.append("a commit names one writer only: keep one of " + ", ".join(sorted(seen)))
    address = NOREPLY.search(author_ident)
    if not address:
        problems.append("the author address is not a GitHub noreply address: set the repository's user.email "
                        "(tools/setup_git.ps1)")
    elif expected_email is not None and address.group(0)[1:-1].lower() != expected_email.lower():
        problems.append("the author address differs from the repository's user.email (set it with "
                        "tools/setup_git.ps1)")
    return problems


def _git(*args: str) -> str:
    return subprocess.run(["git", *args], capture_output=True, text=True, encoding="utf-8",
                          errors="replace").stdout.strip()


def main(args: list[str]) -> int:
    if len(args) != 1:
        print("Usage: py -3.15 tools/commit_trailer.py <commit message file>", file=sys.stderr)
        return 2
    merge_head = _git("rev-parse", "--git-path", "MERGE_HEAD")
    if merge_head and Path(merge_head).exists():
        return 0
    message = Path(args[0]).read_text(encoding="utf-8", errors="replace")
    problems = check(message, _git("var", "GIT_AUTHOR_IDENT"), _git("config", "--local", "user.email"))
    for problem in problems:
        print(f"[commit-msg] {problem}", file=sys.stderr)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
