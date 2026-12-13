"""The assertion report (constitution, section "Checks", Principle III): the assertions and test cases changed or
removed on the current branch since it forked from develop, and the skips added. Information for review only: it
always exits 0 and is never part of the check's result.

Test files are GdUnit4 tests (.gd files under tests/) and the tool tests (tools/tests/*.py). The working tree is
compared with the merge base with develop (origin/develop when there is no local develop), so uncommitted changes
are included.

Usage: py -3.15 tools/assertion_report.py [--log <file>]
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ASSERTION = {
    ".gd": re.compile(r"\bassert(?:_\w+)?\s*\("),
    ".py": re.compile(r"\bself\.assert\w*\s*\(|\bassert\s"),
}
TEST_CASE = {
    ".gd": re.compile(r"^\s*func\s+(test_\w+)"),
    ".py": re.compile(r"^\s*def\s+(test_\w+)"),
}
SKIP = {
    ".gd": re.compile(r"\bdo_skip\s*:?=\s*true\b|\bskip_reason\b"),
    ".py": re.compile(r"@unittest\.skip|\.skipTest\s*\(|@skip"),
}


def _git(*args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(["git", *args], capture_output=True, text=True, encoding="utf-8", errors="replace")


def is_test_file(path: str) -> bool:
    return (path.startswith("tests/") and path.endswith(".gd")) or (
        path.startswith("tools/tests/") and path.endswith(".py")
    )


def report(diff: str) -> tuple[list[str], list[str], list[str]]:
    """(changed or removed assertions, removed test cases, added skips) from a `git diff -U0` text."""
    assertions: list[str] = []
    removed_cases: list[str] = []
    skips: list[str] = []
    path = ""
    added_cases: dict[str, set[str]] = {}
    removed: list[tuple[str, str]] = []
    for line in diff.splitlines():
        if line.startswith("--- "):
            # A new file has "--- /dev/null"; its path comes with the "+++" line.
            path = line[6:] if line.startswith("--- a/") else ""
            continue
        if line.startswith("+++ "):
            # A deleted file has "+++ /dev/null" and keeps the path of its "---" line.
            if line.startswith("+++ b/"):
                path = line[6:]
            continue
        suffix = Path(path).suffix
        if not path or not is_test_file(path) or suffix not in ASSERTION:
            continue
        if line.startswith("-"):
            text = line[1:]
            if ASSERTION[suffix].search(text):
                assertions.append(f"{path}: {text.strip()}")
            case = TEST_CASE[suffix].match(text)
            if case:
                removed.append((path, case.group(1)))
        elif line.startswith("+"):
            text = line[1:]
            if SKIP[suffix].search(text):
                skips.append(f"{path}: {text.strip()}")
            case = TEST_CASE[suffix].match(text)
            if case:
                added_cases.setdefault(path, set()).add(case.group(1))
    removed_cases = [f"{path}: {name}" for path, name in removed if name not in added_cases.get(path, set())]
    return assertions, removed_cases, skips


def build() -> list[str]:
    base = next((ref for ref in ("develop", "origin/develop")
                 if _git("rev-parse", "-q", "--verify", f"{ref}^{{commit}}").returncode == 0), None)
    if base is None:
        return ["[assertions] no develop branch: report skipped."]
    merge_base = _git("merge-base", base, "HEAD")
    if merge_base.returncode != 0:
        return [f"[assertions] no merge base with {base}: report skipped."]
    fork = merge_base.stdout.strip()
    diff = _git("diff", "-U0", "--no-color", "--no-renames", fork, "--", "tests", "tools/tests")
    # A file the diff leaves out is unchanged; untracked new test files only add, so they need no report.
    assertions, removed_cases, skips = report(diff.stdout)
    lines = [
        f"[assertions] {len(assertions)} changed or removed assertion(s), {len(removed_cases)} removed test case(s), "
        f"{len(skips)} added skip(s) since {base} ({fork[:12]})."
    ]
    for title, entries in (("Changed or removed assertions", assertions), ("Removed test cases", removed_cases),
                           ("Added skips", skips)):
        if entries:
            lines.append(f"{title}:")
            lines.extend(f"  {entry}" for entry in entries)
    return lines


def main(args: list[str]) -> int:
    try:
        lines = build()
    except Exception as error:  # noqa: BLE001 - a report never fails the check
        lines = [f"[assertions] report failed: {error}"]
    text = "\n".join(lines) + "\n"
    if len(args) == 2 and args[0] == "--log":
        try:
            Path(args[1]).parent.mkdir(parents=True, exist_ok=True)
            Path(args[1]).write_text(text, encoding="utf-8")
        except OSError:
            pass
    sys.stdout.buffer.write(text.encode("utf-8", "replace"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
