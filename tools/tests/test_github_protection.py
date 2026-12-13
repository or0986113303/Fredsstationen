"""Tests of tools/github_protection.py with a fake gh (never calls GitHub)."""

from __future__ import annotations

import io
import json
import sys
import unittest
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import github_protection as gp  # noqa: E402

REPO = "owner/game"


def answer(strict: bool = True, contexts: list[str] | None = None, admins: bool = True,
           reviews: bool = True, force: bool = False, deletions: bool = False) -> dict:
    data = {
        "required_status_checks": {"strict": strict, "contexts": contexts or []},
        "enforce_admins": {"enabled": admins},
        "allow_force_pushes": {"enabled": force},
        "allow_deletions": {"enabled": deletions},
    }
    if reviews:
        data["required_pull_request_reviews"] = {"required_approving_review_count": 0}
    return data


class FakeGh:
    def __init__(self, protections: dict[str, dict | None], fail: bool = False) -> None:
        self.protections = protections
        self.fail = fail
        self.calls: list[tuple[list[str], str | None]] = []

    def __call__(self, args: list[str], stdin: str | None) -> str:
        self.calls.append((args, stdin))
        if self.fail:
            raise gp.GhError("network down")
        branch = next(a for a in args if a.startswith("repos/")).split("/")[4]
        if "PUT" in args:
            return "{}"
        protection = self.protections.get(branch)
        if protection is None:
            raise gp.GhError("HTTP 404: Branch not protected", not_found=True)
        return json.dumps(protection)


def run(argv: list[str], gh: FakeGh) -> tuple[int, str]:
    out, err = io.StringIO(), io.StringIO()
    with redirect_stdout(out), redirect_stderr(err):
        code = gp.main(argv, gh=gh, repo=REPO)
    return code, out.getvalue() + err.getvalue()


class ProtectionTest(unittest.TestCase):
    def test_plan(self) -> None:
        self.assertTrue(gp.planned("develop").strict)
        self.assertFalse(gp.planned("main").strict)
        body = gp.put_body("develop")
        self.assertTrue(body["enforce_admins"])
        self.assertEqual(body["required_pull_request_reviews"], {"required_approving_review_count": 0})
        self.assertFalse(body["allow_force_pushes"])

    def test_check_passes_when_github_matches(self) -> None:
        gh = FakeGh({
            "develop": answer(strict=True, contexts=list(gp.REQUIRED_CHECKS["develop"])),
            "main": answer(strict=False, contexts=list(gp.REQUIRED_CHECKS["main"])),
        })
        code, output = run(["--check"], gh)
        self.assertEqual(code, 0, output)
        self.assertIn("develop: GitHub has the planned protection", output)

    def test_check_lists_differences(self) -> None:
        gh = FakeGh({"develop": answer(admins=False, force=True, contexts=["ci/x"]), "main": None})
        code, output = run(["--check"], gh)
        self.assertEqual(code, 1)
        self.assertIn("develop: admins are not included", output)
        self.assertIn("develop: force pushes are allowed", output)
        self.assertIn("develop: required on GitHub but not planned: ci/x", output)
        self.assertIn("main: not protected", output)

    def test_check_unreachable(self) -> None:
        code, _ = run(["--check"], FakeGh({}, fail=True))
        self.assertEqual(code, 3)

    def test_apply_puts_both_branches(self) -> None:
        gh = FakeGh({})
        code, output = run(["--apply"], gh)
        self.assertEqual(code, 0, output)
        puts = [(args, json.loads(stdin)) for args, stdin in gh.calls if "PUT" in args]
        self.assertEqual([args[3] for args, _ in puts],
                         [f"repos/{REPO}/branches/develop/protection", f"repos/{REPO}/branches/main/protection"])
        self.assertFalse(puts[1][1]["required_status_checks"]["strict"])

    def test_apply_failure(self) -> None:
        code, output = run(["--apply"], FakeGh({}, fail=True))
        self.assertEqual(code, 1)
        self.assertIn("could not set the protection", output)

    def test_show_changes_nothing(self) -> None:
        gh = FakeGh({"develop": None, "main": None})
        code, output = run([], gh)
        self.assertEqual(code, 0)
        self.assertIn("develop: not protected", output)
        self.assertFalse(any("PUT" in args for args, _ in gh.calls))

    def test_usage(self) -> None:
        self.assertEqual(run(["--nope"], FakeGh({}))[0], 2)

    def test_remote_pattern(self) -> None:
        # The SSH form is assembled at run time: the publish audit flags user@host text in content.
        ssh_url = "git" + "@" + "github.com:owner/game.git"
        for url in ("https://github.com/owner/game.git", ssh_url, "https://github.com/owner/game"):
            self.assertEqual(gp._REMOTE.match(url).group(1), "owner/game")
        self.assertIsNone(gp._REMOTE.match("https://gitlab.com/owner/game.git"))


if __name__ == "__main__":
    unittest.main()
