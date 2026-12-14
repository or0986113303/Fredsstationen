"""The session-log check item (constitution, section "Checks", "Handoff note"): a pull request into develop must
change docs/SESSION_LOG.md (CLAUDE.md "Write a handoff note before the merge").

It compares HEAD with its merge base with the base branch: origin/$GITHUB_BASE_REF on GitHub, otherwise
origin/develop, or develop when there is no remote branch.

Usage: py -3.15 tools/check_session_log.py [--base <ref>]
"""

from __future__ import annotations

import os
import re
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


FIELDS = ("Writer:", "Reviewer:", "Findings:")


def findings_problem(value: str) -> str | None:
    """None when a Findings: value is `none` or a comma-separated list of
    `<id> <disposition> (<reason of at most 100 characters>)`."""
    if value == "none":
        return None
    rest = value
    while rest:
        match = re.match(r"([A-Za-z0-9-]+ (?:Accepted|Rejected|Disputed|Withdrawn|Escalated) \(([^()]*\S[^()]*)\))"
                         r"(?:, *(?=\S)|$)", rest)
        if not match:
            return (f"'{rest[:60]}' is not '<id> <Accepted|Rejected|Disputed|Withdrawn|Escalated> "
                    "(<reason of at most 100 characters>)'")
        if len(match.group(2)) > 100:
            return f"the reason of '{match.group(1)[:30]}' is longer than 100 characters"
        rest = rest[match.end():]
    return None


def added_heading_lines(merge_base: str) -> list[int]:
    """0-based line numbers, in HEAD's session log, of `## ` headings the branch added."""
    numbers = []
    new_line = 0
    for line in _git("diff", "-U0", merge_base, "HEAD", "--", SESSION_LOG).stdout.splitlines():
        hunk = re.match(r"^@@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? @@", line)
        if hunk:
            new_line = int(hunk.group(1)) - 1
        elif line.startswith("+") and not line.startswith("+++"):
            if line.startswith("+## "):
                numbers.append(new_line)
            new_line += 1
    return numbers


def section_problems(merge_base: str) -> list[str]:
    """Each `## ` section the branch adds (Spec 004 research.md R30, R42) needs Writer:, Reviewer: and Findings:
    with values; a branch that adds no section, or deletes the log, has no handoff note."""
    shown = _git("show", f"HEAD:{SESSION_LOG}")
    if shown.returncode != 0:
        return [f"{SESSION_LOG} is deleted on the branch"]
    text = shown.stdout.splitlines()
    starts = added_heading_lines(merge_base)
    if not starts:
        return [f"{SESSION_LOG} has no new '## ' section: add the handoff note (Done, Status, Next, Writer:, "
                "Reviewer:, Findings:)"]
    problems = []
    for start in starts:
        heading = text[start].strip()
        end = next((i for i in range(start + 1, len(text)) if text[i].startswith("## ")), len(text))
        body = [line.strip() for line in text[start + 1:end]]
        values = {field: next((line[len(field):].strip() for line in body if line.startswith(field)), None)
                  for field in FIELDS}
        missing = [field for field, value in values.items() if not value]
        if missing:
            problems.append(f"{heading}: missing {', '.join(missing)} (Spec 004 handoff note fields)")
            continue
        problem = findings_problem(values["Findings:"])
        if problem:
            problems.append(f"{heading}: Findings: {problem}")
    return problems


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
        problems = section_problems(merge_base.stdout.strip())
        for problem in problems:
            print(f"[session-log] {problem}")
        if problems:
            return 1
        print(f"[session-log] {SESSION_LOG} is changed since {base}")
        return 0
    print(f"[session-log] {SESSION_LOG} is not changed since {base}: add a section (Done, Status, Next) on the "
          "branch before the merge (CLAUDE.md, \"Write a handoff note before the merge\")")
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
