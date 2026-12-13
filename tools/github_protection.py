"""Branch protection of develop and main on GitHub (ported from fin_chart's
scripts/github_protection.sh).

Planned protection: changes only through pull requests (0 approvals: one maintainer), merged
only when every required check of the newest commit is green, admins included, no force pushes,
no deletions. develop requires the branch to be up to date (strict); main does not (it only
receives develop).

Usage:
  py -3.15 tools/github_protection.py [--show]  print the planned protection and how GitHub differs
  py -3.15 tools/github_protection.py --apply   set the planned protection (PUT)
  py -3.15 tools/github_protection.py --check   exit 0 when GitHub has the planned protection,
                                                1 when it differs, 3 when GitHub cannot be reached
Exit code 2: usage error, or origin is not a GitHub repository.
"""

from __future__ import annotations

import json
import re
import subprocess
import sys
from collections.abc import Callable
from dataclasses import dataclass
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from check_items import ITEMS, required_contexts  # noqa: E402

BRANCHES = ("develop", "main")

# Required status checks per branch, derived from the check item list (constitution, section "Checks"): the jobs
# ci/<item> of .github/workflows/checks.yml and ci/session-log of .github/workflows/session-log.yml.
REQUIRED_CHECKS: dict[str, tuple[str, ...]] = {
    branch: tuple(required_contexts(ITEMS, branch)) for branch in BRANCHES
}

ROOT = Path(__file__).resolve().parents[1]
_REMOTE = re.compile(r"^(?:https://github\.com/|git@github\.com:|ssh://git@github\.com/)([^/]+/[^/]+?)(?:\.git)?/?$")


@dataclass(frozen=True)
class Protection:
    """The compared form of a branch protection."""

    strict: bool
    contexts: tuple[str, ...]
    enforce_admins: bool
    pull_requests: bool
    force_pushes: bool
    deletions: bool


class GhError(Exception):
    def __init__(self, message: str, not_found: bool = False) -> None:
        super().__init__(message)
        self.not_found = not_found


# gh runner: (arguments, stdin) -> stdout; raises GhError. Replaced in tests.
GhRunner = Callable[[list[str], str | None], str]


def run_gh(args: list[str], stdin: str | None = None) -> str:
    try:
        result = subprocess.run(
            ["gh", *args], input=stdin.encode("utf-8") if stdin else None, capture_output=True, check=False
        )
    except OSError as error:
        raise GhError(str(error)) from error
    if result.returncode != 0:
        err = result.stderr.decode("utf-8", "replace")
        raise GhError(err.strip(), not_found=bool(re.search(r"not found|not protected|HTTP 404", err, re.I)))
    return result.stdout.decode("utf-8", "replace")


def repository() -> str | None:
    result = subprocess.run(
        ["git", "-C", str(ROOT), "remote", "get-url", "origin"], capture_output=True, check=False
    )
    match = _REMOTE.match(result.stdout.decode("utf-8", "replace").strip())
    return match.group(1) if match else None


def planned(branch: str) -> Protection:
    return Protection(
        strict=branch == "develop",
        contexts=tuple(sorted(REQUIRED_CHECKS[branch])),
        enforce_admins=True,
        pull_requests=True,
        force_pushes=False,
        deletions=False,
    )


def put_body(branch: str) -> dict:
    plan = planned(branch)
    return {
        "required_status_checks": {"strict": plan.strict, "contexts": list(plan.contexts)},
        "enforce_admins": True,
        "required_pull_request_reviews": {"required_approving_review_count": 0},
        "restrictions": None,
        "allow_force_pushes": False,
        "allow_deletions": False,
    }


def normalize(answer: dict) -> Protection:
    """GitHub's protection answer in the compared form."""
    checks = answer.get("required_status_checks") or {}
    return Protection(
        strict=bool(checks.get("strict", False)),
        contexts=tuple(sorted(checks.get("contexts") or [])),
        enforce_admins=bool((answer.get("enforce_admins") or {}).get("enabled", False)),
        pull_requests=answer.get("required_pull_request_reviews") is not None,
        force_pushes=bool((answer.get("allow_force_pushes") or {}).get("enabled", False)),
        deletions=bool((answer.get("allow_deletions") or {}).get("enabled", False)),
    )


def current(repo: str, branch: str, gh: GhRunner) -> Protection | None:
    """GitHub's protection of `branch`; None when it is not protected. Raises GhError when
    GitHub cannot be asked."""
    try:
        return normalize(json.loads(gh(["api", f"repos/{repo}/branches/{branch}/protection"], None)))
    except GhError as error:
        if error.not_found:
            return None
        raise


def describe(branch: str, have: Protection | None) -> list[str]:
    """The differences between GitHub's protection and the plan, one per line."""
    if have is None:
        return [f"{branch}: not protected"]
    want = planned(branch)
    lines = []
    if have.strict != want.strict:
        lines.append(f"{branch}: strict is {str(have.strict).lower()}, planned {str(want.strict).lower()}")
    missing = sorted(set(want.contexts) - set(have.contexts))
    extra = sorted(set(have.contexts) - set(want.contexts))
    if missing:
        lines.append(f"{branch}: required checks missing on GitHub: {' '.join(missing)}")
    if extra:
        lines.append(f"{branch}: required on GitHub but not planned: {' '.join(extra)}")
    if not have.enforce_admins:
        lines.append(f"{branch}: admins are not included")
    if not have.pull_requests:
        lines.append(f"{branch}: pull requests are not required")
    if have.force_pushes:
        lines.append(f"{branch}: force pushes are allowed")
    if have.deletions:
        lines.append(f"{branch}: deletions are allowed")
    return lines


def main(argv: list[str], gh: GhRunner = run_gh, repo: str | None = None) -> int:
    mode = argv[0] if argv else "--show"
    if len(argv) > 1 or mode not in ("--show", "--apply", "--check"):
        print("Usage: py -3.15 tools/github_protection.py [--show | --apply | --check]", file=sys.stderr)
        return 2
    repo = repo or repository()
    if not repo:
        print("[protection] origin is not a GitHub repository", file=sys.stderr)
        return 2
    status = 0
    for branch in BRANCHES:
        if mode == "--apply":
            try:
                gh(["api", "-X", "PUT", f"repos/{repo}/branches/{branch}/protection", "--input", "-"],
                   json.dumps(put_body(branch)))
                print(f"[protection] {branch}: protection set")
            except GhError as error:
                print(f"[protection] {branch}: could not set the protection: {error}", file=sys.stderr)
                status = 1
            continue
        try:
            have = current(repo, branch, gh)
        except GhError:
            if mode == "--check":
                print(f"[protection] GitHub could not be asked for the protection of {branch}")
                return 3
            print(f"{branch}: GitHub could not be asked for its protection")
            continue
        differences = describe(branch, have)
        if mode == "--show":
            print(f"{branch}: {json.dumps(put_body(branch))}")
            print("\n".join(differences) if differences else f"{branch}: GitHub has the planned protection")
        else:
            for line in differences:
                print(f"[protection] {line}")
            if differences:
                status = 1
            else:
                print(f"[protection] {branch}: GitHub has the planned protection")
    return status


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main(sys.argv[1:]))
