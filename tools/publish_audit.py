"""Audit a repository before publishing it (ported from fin_chart's scripts/publish_audit.sh).

Scans what must not become public:
  - private key headers, GitHub / AWS / Slack / OpenAI-style tokens, and password / secret /
    token / api key assignments with a literal value (only the first 4 characters are shown);
  - e-mail addresses in file content that are not GitHub noreply or example addresses (the GitHub
    SSH login git@github.com and Godot's class_@globalscope.html page are accepted in content);
  - files named .env, .env.*, *.jks, *.keystore, *.pem, *.p12, key.properties,
    google-services.json, credentials.json;
  - author and committer addresses that are not GitHub noreply addresses (history modes only);
    GitHub's own noreply@github.com, the committer of merge commits made on GitHub, is accepted.

Nothing is changed and nothing is sent anywhere.

Usage:
  py -3.15 tools/publish_audit.py                  every blob reachable from any ref, every author / committer
  py -3.15 tools/publish_audit.py --worktree       the files that would be committed (tracked and untracked,
                                                   not ignored), as they are on disk
  py -3.15 tools/publish_audit.py --repo <path|URL>  a fresh mirror clone of another repository

Exit codes: 0 nothing found, 1 findings (listed), 2 usage error or git failure.
"""

from __future__ import annotations

import os
import re
import subprocess
import sys
import tempfile
from dataclasses import dataclass, field
from pathlib import Path

MAX_BLOB_SIZE = 1024 * 1024

VALUE_RULES: list[tuple[str, re.Pattern[str]]] = [
    ("private key", re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----")),
    ("GitHub token", re.compile(r"gh[pousr]_[A-Za-z0-9]{36,}|github_pat_[A-Za-z0-9_]{22,}")),
    ("AWS access key", re.compile(r"AKIA[0-9A-Z]{16}")),
    ("Slack token", re.compile(r"xox[abprs]-[A-Za-z0-9-]{10,}")),
    ("API key (sk-)", re.compile(r"sk-[A-Za-z0-9_-]{20,}")),
]

ASSIGNMENT = re.compile(
    r"""(password|passwd|secret|api[_-]?key|access[_-]?token)["']?\s*[:=]\s*["']([^"'\s]{6,})["']""",
    re.IGNORECASE,
)

EMAIL = re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}")
ALLOWED_EMAIL_SUFFIXES = (
    "@users.noreply.github.com",
    "@example.com",
    "@example.org",
    "@example.net",
)
ALLOWED_EMAILS = {
    "noreply@anthropic.com",  # Co-Authored-By trailer address of Claude
    "noreply@openai.com",  # Co-Authored-By trailer address of Codex (owner decision 2026-12-14)
    "noreply@github.com",
    # The fixed login of GitHub SSH remotes (git@github.com:owner/repo.git), not a person; it appears in
    # Spec Kit's git extension documents (owner decision, 2026-12-13). Content only, never as a commit address.
    "git@github.com",
    # The class reference page of Godot's global scope (docs.godotengine.org/.../class_@globalscope.html), not an
    # address; it appears in GdUnit4 (owner decision, 2026-12-13). Content only.
    "class_@globalscope.html",
}

# Author / committer addresses accepted besides personal GitHub noreply addresses: GitHub's own
# address, the committer of merge commits made on GitHub (owner decision, 2026-12-12).
ALLOWED_COMMIT_ADDRESSES = {"noreply@github.com"}

SENSITIVE_NAMES = re.compile(
    r"^(\.env|\.env\..+|.+\.jks|.+\.keystore|.+\.pem|.+\.p12|key\.properties|google-services\.json|credentials\.json)$"
)


def first4(text: str) -> str:
    """The first 4 characters of a matched value, never more."""
    return text[:4]


def is_allowed_email(address: str) -> bool:
    lower = address.lower()
    return lower in ALLOWED_EMAILS or lower.endswith(ALLOWED_EMAIL_SUFFIXES)


def mask_email(address: str) -> str:
    local, _, domain = address.partition("@")
    return f"{first4(local)}...@{domain}"


@dataclass
class Audit:
    findings: list[str] = field(default_factory=list)

    def add(self, message: str) -> None:
        self.findings.append(message)
        print(f"[audit] {message}")

    def scan_name(self, path: str, where: str) -> None:
        if SENSITIVE_NAMES.match(path.rsplit("/", 1)[-1]):
            self.add(f"file name: {path} ({where})")

    def scan_content(self, path: str, where: str, content: str) -> None:
        for label, pattern in VALUE_RULES:
            match = pattern.search(content)
            if match:
                self.add(f"{label}: {path} ({where}), value starts '{first4(match.group(0))}'")
        match = ASSIGNMENT.search(content)
        if match:
            self.add(
                f"password or secret assignment: {path} ({where}), value starts '{first4(match.group(2))}'"
            )
        for address in sorted(set(EMAIL.findall(content))):
            if not is_allowed_email(address):
                self.add(f"e-mail address in content: {path} ({where}): {mask_email(address)}")


class GitError(Exception):
    pass


def git(repo: Path, *args: str, binary: bool = False) -> str | bytes:
    result = subprocess.run(
        ["git", "-C", str(repo), *args],
        capture_output=True,
        check=False,
    )
    if result.returncode != 0:
        raise GitError(result.stderr.decode("utf-8", "replace").strip() or f"git {args[0]} failed")
    return result.stdout if binary else result.stdout.decode("utf-8", "replace")


def decode(data: bytes) -> str:
    return data.replace(b"\0", b"").decode("utf-8", "replace")


def audit_history(repo: Path, audit: Audit) -> str:
    objects = git(repo, "rev-list", "--objects", "--all")
    batch = subprocess.run(
        ["git", "-C", str(repo), "cat-file", "--batch-check=%(objecttype) %(objectname) %(objectsize) %(rest)"],
        input=objects.encode("utf-8"),
        capture_output=True,
        check=False,
    )
    if batch.returncode != 0:
        raise GitError(batch.stderr.decode("utf-8", "replace").strip())
    seen: set[str] = set()
    for line in batch.stdout.decode("utf-8", "replace").splitlines():
        parts = line.split(" ", 3)
        if len(parts) < 4 or parts[0] != "blob" or not parts[3]:
            continue
        _, obj, size, path = parts
        where = f"object {obj[:12]}"
        audit.scan_name(path, where)
        if obj in seen:
            continue
        seen.add(obj)
        if int(size) > MAX_BLOB_SIZE:
            continue
        audit.scan_content(path, where, decode(git(repo, "cat-file", "-p", obj, binary=True)))

    addresses = git(repo, "log", "--all", "--format=%ae%n%ce").splitlines()
    for address in sorted(set(filter(None, addresses))):
        if not address.endswith("@users.noreply.github.com") and address.lower() not in ALLOWED_COMMIT_ADDRESSES:
            count = addresses.count(address)
            audit.add(f"address: {mask_email(address)} (author or committer, {count} times)")

    commits = len(git(repo, "rev-list", "--all").splitlines())
    return f"{commits} commits, {len(seen)} blobs"


def audit_worktree(repo: Path, audit: Audit) -> str:
    listed = git(repo, "ls-files", "-z", "--cached", "--others", "--exclude-standard")
    paths = sorted({p for p in listed.split("\0") if p})
    scanned = 0
    for path in paths:
        audit.scan_name(path, "working tree")
        file = repo / path
        if not file.is_file() or file.stat().st_size > MAX_BLOB_SIZE:
            continue
        audit.scan_content(path, "working tree", decode(file.read_bytes()))
        scanned += 1
    return f"{scanned} files in the working tree"


USAGE = "Usage: py -3.15 tools/publish_audit.py [--worktree | --repo <path|URL>]"


def main(argv: list[str]) -> int:
    audit = Audit()
    try:
        if not argv:
            repo = Path.cwd()
            git(repo, "rev-parse", "--git-dir")
            summary = audit_history(repo, audit)
        elif argv == ["--worktree"]:
            repo = Path(git(Path.cwd(), "rev-parse", "--show-toplevel").strip())
            summary = audit_worktree(repo, audit)
        elif len(argv) == 2 and argv[0] == "--repo":
            with tempfile.TemporaryDirectory() as work:
                mirror = Path(work) / "mirror.git"
                result = subprocess.run(
                    ["git", "clone", "-q", "--mirror", argv[1], str(mirror)],
                    capture_output=True,
                    check=False,
                )
                if result.returncode != 0:
                    first = result.stderr.decode("utf-8", "replace").strip().splitlines()[:1]
                    print(f"[audit] could not clone {argv[1]}: {' '.join(first)}", file=sys.stderr)
                    return 2
                summary = audit_history(mirror, audit)
        else:
            print(USAGE, file=sys.stderr)
            return 2
    except GitError as error:
        print(f"[audit] git failed: {error}", file=sys.stderr)
        return 2

    if not audit.findings:
        print(f"[audit] nothing found: {summary}")
        return 0
    print(f"[audit] {len(audit.findings)} finding(s); resolve them with the owner before publishing")
    return 1


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    os.environ.setdefault("GIT_TERMINAL_PROMPT", "0")
    sys.exit(main(sys.argv[1:]))
