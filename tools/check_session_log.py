"""The session-log check item (constitution, section "Checks", "Handoff note"): a pull request into develop must
change docs/SESSION_LOG.md (CLAUDE.md "Write a handoff note before the merge").

It compares HEAD with its merge base with the base branch: origin/$GITHUB_BASE_REF on GitHub, otherwise
origin/develop, or develop when there is no remote branch.

Usage: py -3.15 tools/check_session_log.py [--base <ref>]
"""

from __future__ import annotations

import os
import subprocess
import sys

SESSION_LOG = "docs/SESSION_LOG.md"


def _git(*args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(["git", *args], capture_output=True, text=True, encoding="utf-8", errors="replace")


def _exists(ref: str) -> bool:
    return _git("rev-parse", "-q", "--verify", f"{ref}^{{commit}}").returncode == 0


def base_ref(args: list[str]) -> str | None:
    if len(args) == 2 and args[0] == "--base":
        return args[1]
    github_base = os.environ.get("GITHUB_BASE_REF")
    candidates = [f"origin/{github_base}"] if github_base else ["origin/develop", "develop"]
    return next((ref for ref in candidates if _exists(ref)), None)


def main(args: list[str]) -> int:
    if args and (len(args) != 2 or args[0] != "--base"):
        print("Usage: py -3.15 tools/check_session_log.py [--base <ref>]", file=sys.stderr)
        return 2
    base = base_ref(args)
    if base is None or not _exists(base):
        print("[session-log] the base branch cannot be found (fetch it first)")
        return 1
    merge_base = _git("merge-base", base, "HEAD")
    if merge_base.returncode != 0:
        print(f"[session-log] HEAD has no merge base with {base}")
        return 1
    changed = _git("diff", "--name-only", merge_base.stdout.strip(), "HEAD").stdout.splitlines()
    if SESSION_LOG in changed:
        print(f"[session-log] {SESSION_LOG} is changed since {base}")
        return 0
    print(f"[session-log] {SESSION_LOG} is not changed since {base}: add a section (Done, Status, Next) on the "
          "branch before the merge (CLAUDE.md, \"Write a handoff note before the merge\")")
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
