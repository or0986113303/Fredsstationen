"""Tests of tools/commit_trailer.py and the commit-msg hook (Spec 004 research.md R9, R30; data-model.md
WriterTrailer). Throwaway repositories only."""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))

import commit_trailer  # noqa: E402

AT = "@"
NOREPLY = "12345+someone" + AT + "users.noreply.github.com"
PERSONAL = "someone" + AT + "example.com"
CLAUDE = "Co-Authored-By: Claude Opus 5.5 <noreply" + AT + "anthropic.com>"
CODEX = "Co-Authored-By: Codex <noreply" + AT + "openai.com>"
OWNER = "Writer: owner"
AUTHOR = f"Someone <{NOREPLY}> 1700000000 +0000"


def message(*trailers: str) -> str:
    return "Add a thing\n\nBody text.\n\n" + "\n".join(trailers) + "\n"


class CheckTest(unittest.TestCase):
    def test_each_valid_trailer_is_accepted(self) -> None:
        for trailer in (CLAUDE, CODEX, OWNER):
            with self.subTest(trailer=trailer):
                self.assertEqual(commit_trailer.check(message(trailer), AUTHOR), [])

    def test_missing_trailer_names_the_lines_to_add(self) -> None:
        problems = commit_trailer.check(message(), AUTHOR)
        self.assertEqual(len(problems), 1)
        self.assertIn("Writer: owner", problems[0])
        self.assertIn("Co-Authored-By: Codex", problems[0])

    def test_malformed_trailers(self) -> None:
        for bad in ("Co-Authored-By: Claude <noreply" + AT + "anthropic.com>",
                    "Co-Authored-By: Claude Opus <noreply" + AT + "example.com>",
                    "Co-Authored-By: Codex <codex" + AT + "openai.com>",
                    "Writer: someone"):
            with self.subTest(bad=bad):
                problems = commit_trailer.check(message(bad), AUTHOR)
                self.assertTrue(any("malformed" in p for p in problems), problems)

    def test_two_writers_and_duplicates_are_refused(self) -> None:
        self.assertTrue(any("one writer" in p for p in commit_trailer.check(message(CLAUDE, CODEX), AUTHOR)))
        self.assertTrue(any("twice" in p for p in commit_trailer.check(message(CODEX, CODEX), AUTHOR)))

    def test_two_claude_models_are_refused(self) -> None:
        other = CLAUDE.replace("Opus 5.5", "Sonnet 5.5")
        self.assertTrue(any("one writer" in p for p in commit_trailer.check(message(CLAUDE, other), AUTHOR)))

    def test_writer_line_in_the_body_is_not_a_trailer(self) -> None:
        body = "Add a thing\n\n" + OWNER + "\n\nMore prose at the end.\n"
        self.assertTrue(any("no writer trailer" in p for p in commit_trailer.check(body, AUTHOR)))

    def test_writer_example_followed_by_prose_is_not_a_trailer(self) -> None:
        body = "Add a thing\n\n" + OWNER + "\nThis line is prose.\n"
        self.assertTrue(any("no writer trailer" in p for p in commit_trailer.check(body, AUTHOR)))

    def test_missing_local_email_refuses(self) -> None:
        problems = commit_trailer.check(message(OWNER), AUTHOR, "")
        self.assertTrue(any("differs from the repository's user.email" in p for p in problems))

    def test_another_noreply_account_is_refused(self) -> None:
        other = "999+other" + AT + "users.noreply.github.com"
        problems = commit_trailer.check(message(OWNER), f"X <{other}> 1 +0000", NOREPLY)
        self.assertEqual(len(problems), 1)
        self.assertIn("differs from the repository's user.email", problems[0])
        self.assertEqual(commit_trailer.check(message(OWNER), AUTHOR, NOREPLY), [])

    def test_comment_lines_are_ignored(self) -> None:
        self.assertEqual(commit_trailer.check(message(OWNER) + "# " + CODEX + "\n", AUTHOR), [])

    def test_non_noreply_author_is_refused(self) -> None:
        problems = commit_trailer.check(message(OWNER), f"Someone <{PERSONAL}> 1700000000 +0000")
        self.assertEqual(len(problems), 1)
        self.assertIn("noreply", problems[0])
        self.assertNotIn(PERSONAL, problems[0])


@unittest.skipUnless(shutil.which("sh") or shutil.which("bash"), "needs a POSIX shell for git hooks")
class HookTest(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.repo = Path(self._tmp.name)
        self.env = {**os.environ, "GIT_AUTHOR_NAME": "T", "GIT_AUTHOR_EMAIL": NOREPLY, "GIT_COMMITTER_NAME": "T",
                    "GIT_COMMITTER_EMAIL": NOREPLY, "FREDS_PYTHON": sys.executable}
        self.git("init", "-q", "-b", "work")
        hooks = self.repo / "hooks"
        hooks.mkdir()
        shutil.copy(TOOLS / "githooks" / "commit-msg", hooks / "commit-msg")
        (self.repo / "tools").mkdir()
        shutil.copy(TOOLS / "commit_trailer.py", self.repo / "tools" / "commit_trailer.py")
        self.git("config", "core.hooksPath", "hooks")
        self.git("config", "user.email", NOREPLY)

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def git(self, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(["git", "-C", str(self.repo), *args], capture_output=True, text=True, env=self.env)

    def test_hook_refuses_and_accepts(self) -> None:
        refused = self.git("commit", "-q", "--allow-empty", "-m", "No trailer")
        self.assertNotEqual(refused.returncode, 0)
        self.assertIn("Writer: owner", refused.stderr + refused.stdout)
        accepted = self.git("commit", "-q", "--allow-empty", "-m", message(OWNER))
        self.assertEqual(accepted.returncode, 0, accepted.stderr)

    def test_merge_is_exempt(self) -> None:
        self.git("commit", "-q", "--allow-empty", "-m", message(OWNER))
        self.git("switch", "-q", "-c", "side")
        self.git("commit", "-q", "--allow-empty", "-m", message(OWNER))
        self.git("switch", "-q", "work")
        self.git("commit", "-q", "--allow-empty", "-m", message(OWNER))
        merged = self.git("merge", "--no-ff", "--no-edit", "side")
        self.assertEqual(merged.returncode, 0, merged.stderr)


if __name__ == "__main__":
    unittest.main()
