"""Tests of tools/publish_audit.py on throwaway repositories (never on the real one)."""

from __future__ import annotations

import io
import os
import subprocess
import sys
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import publish_audit  # noqa: E402

NOREPLY = "12345+someone@users.noreply.github.com"
# Fake secrets are assembled at run time so this file never contains them literally
# (the publish audit scans this repository too).
AT = "@"
PRIVATE_KEY_HEADER = "-----BEGIN RSA " + "PRIVATE KEY-----"
PASSWORD_LINE = "pass" + 'word = "hunter22"'
PERSON = "person" + AT + "mail.test"
SOMEONE = "someone.private" + AT + "mail.test"


def run_git(repo: Path, *args: str, email: str = NOREPLY) -> None:
    env = {
        **os.environ,
        "GIT_AUTHOR_NAME": "Test",
        "GIT_AUTHOR_EMAIL": email,
        "GIT_COMMITTER_NAME": "Test",
        "GIT_COMMITTER_EMAIL": email,
    }
    subprocess.run(["git", "-C", str(repo), *args], check=True, capture_output=True, env=env)


class AuditTestCase(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.repo = Path(self._tmp.name)
        run_git(self.repo, "init", "-q", "-b", "develop")
        run_git(self.repo, "config", "core.autocrlf", "false")
        self._cwd = Path.cwd()
        os.chdir(self.repo)

    def tearDown(self) -> None:
        os.chdir(self._cwd)
        self._tmp.cleanup()

    def write(self, path: str, content: str) -> None:
        file = self.repo / path
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(content, encoding="utf-8")

    def commit(self, message: str = "change", email: str = NOREPLY) -> None:
        run_git(self.repo, "add", "-A", email=email)
        run_git(self.repo, "commit", "-q", "-m", message, email=email)

    def audit(self, *argv: str) -> tuple[int, str]:
        out, err = io.StringIO(), io.StringIO()
        with redirect_stdout(out), redirect_stderr(err):
            code = publish_audit.main(list(argv))
        return code, out.getvalue() + err.getvalue()


class HistoryModeTest(AuditTestCase):
    def test_clean_history_passes(self) -> None:
        self.write("README.md", "# Game\nContact: see GitHub.\n")
        self.commit()
        code, output = self.audit()
        self.assertEqual(code, 0, output)
        self.assertIn("nothing found: 1 commits", output)

    def test_token_is_reported_with_four_characters_only(self) -> None:
        token = "ghp_" + "A" * 36
        self.write("config.txt", f"token {token}\n")
        self.commit()
        code, output = self.audit()
        self.assertEqual(code, 1)
        self.assertIn("GitHub token: config.txt", output)
        self.assertIn("value starts 'ghp_'", output)
        self.assertNotIn(token, output)

    def test_secret_removed_later_is_still_found_in_history(self) -> None:
        self.write("keys.pem", PRIVATE_KEY_HEADER + "\nabc\n")
        self.commit()
        (self.repo / "keys.pem").unlink()
        self.commit("remove")
        code, output = self.audit()
        self.assertEqual(code, 1)
        self.assertIn("private key: keys.pem", output)
        self.assertIn("file name: keys.pem", output)

    def test_password_assignment(self) -> None:
        self.write("settings.cfg", PASSWORD_LINE + "\n")
        self.commit()
        code, output = self.audit()
        self.assertEqual(code, 1)
        self.assertIn("password or secret assignment: settings.cfg", output)
        self.assertIn("value starts 'hunt'", output)

    def test_personal_author_address(self) -> None:
        self.write("a.txt", "a\n")
        self.commit(email=PERSON)
        code, output = self.audit()
        self.assertEqual(code, 1)
        self.assertIn("address: pers..." + AT + "mail.test (author or committer, 2 times)", output)
        self.assertNotIn(PERSON, output)

    def test_github_merge_committer_is_accepted(self) -> None:
        self.write("a.txt", "a\n")
        self.commit()
        github = "noreply" + AT + "github.com"
        self.write("b.txt", "b\n")
        run_git(self.repo, "add", "-A")
        env_commit = ["-c", f"user.email={NOREPLY}", "commit", "-q", "-m", "merge"]
        subprocess.run(
            ["git", "-C", str(self.repo), *env_commit],
            check=True,
            capture_output=True,
            env={**os.environ, "GIT_AUTHOR_NAME": "Test", "GIT_AUTHOR_EMAIL": NOREPLY,
                 "GIT_COMMITTER_NAME": "GitHub", "GIT_COMMITTER_EMAIL": github},
        )
        code, output = self.audit()
        self.assertEqual(code, 0, output)

    def test_other_github_addresses_are_still_reported(self) -> None:
        self.write("a.txt", "a\n")
        self.commit(email="someone" + AT + "github.com")
        code, output = self.audit()
        self.assertEqual(code, 1)
        self.assertIn("address: some..." + AT + "github.com", output)

    def test_email_in_content(self) -> None:
        self.write("docs/notes.md", f"Write to {SOMEONE} for access.\n")
        self.commit()
        code, output = self.audit()
        self.assertEqual(code, 1)
        self.assertIn("e-mail address in content: docs/notes.md", output)
        self.assertIn("some..." + AT + "mail.test", output)

    def test_allowed_addresses_in_content(self) -> None:
        self.write(
            "a.md",
            f"Co-Authored-By: Claude <noreply@anthropic.com>\n{NOREPLY}\nuser@example.com\n",
        )
        self.commit()
        code, output = self.audit()
        self.assertEqual(code, 0, output)

    def test_github_ssh_login_in_content_is_accepted(self) -> None:
        ssh_url = "git" + AT + "github.com:<owner>/<repo>.git"
        self.write("docs/remote.md", f"- SSH: `{ssh_url}`\n")
        self.commit()
        code, output = self.audit()
        self.assertEqual(code, 0, output)

    def test_godot_class_reference_url_is_accepted(self) -> None:
        url = "https://docs.godotengine.org/en/stable/classes/class_" + AT + "globalscope.html"
        self.write("addons/x/a.gd", f"## See {url}\n")
        self.commit()
        code, output = self.audit()
        self.assertEqual(code, 0, output)

    def test_similar_addresses_are_still_reported(self) -> None:
        self.write("a.gd", "## class_" + AT + "globalscope.htm and class" + AT + "globalscope.html\n")
        self.commit()
        code, output = self.audit()
        self.assertEqual(code, 1)
        self.assertIn("2 finding(s)", output)

    def test_other_github_addresses_in_content_are_still_reported(self) -> None:
        self.write("docs/remote.md", "Mail gitbot" + AT + "github.com or git" + AT + "github.community\n")
        self.commit()
        code, output = self.audit()
        self.assertEqual(code, 1)
        self.assertIn("gitb..." + AT + "github.com", output)
        self.assertIn("git..." + AT + "github.community", output)

    def test_github_ssh_login_as_author_is_still_reported(self) -> None:
        self.write("a.txt", "a\n")
        self.commit(email="git" + AT + "github.com")
        code, output = self.audit()
        self.assertEqual(code, 1)
        self.assertIn("(author or committer, 2 times)", output)

    def test_codex_trailer_address_in_content_is_accepted(self) -> None:
        codex = "noreply" + AT + "openai.com"
        self.write("a.md", f"Co-Authored-By: Codex <{codex}>\n")
        self.commit()
        code, output = self.audit()
        self.assertEqual(code, 0, output)

    def test_codex_trailer_address_as_author_is_still_reported(self) -> None:
        self.write("a.txt", "a\n")
        self.commit(email="noreply" + AT + "openai.com")
        code, output = self.audit()
        self.assertEqual(code, 1)
        self.assertIn("nore..." + AT + "openai.com (author or committer, 2 times)", output)

    def test_not_a_repository(self) -> None:
        with tempfile.TemporaryDirectory() as other:
            os.chdir(other)
            try:
                code, output = self.audit()
            finally:
                # Windows cannot delete the current directory: leave it before cleanup.
                os.chdir(self.repo)
        self.assertEqual(code, 2)
        self.assertIn("git failed", output)


class WorktreeModeTest(AuditTestCase):
    def test_untracked_file_is_scanned(self) -> None:
        self.write("new.txt", "AKIA" + "B" * 16 + "\n")
        code, output = self.audit("--worktree")
        self.assertEqual(code, 1)
        self.assertIn("AWS access key: new.txt (working tree)", output)

    def test_ignored_file_is_skipped(self) -> None:
        self.write(".gitignore", ".env\n")
        self.write(".env", "api_" + 'key = "abcdefgh"\n')
        code, output = self.audit("--worktree")
        self.assertEqual(code, 0, output)
        self.assertIn("nothing found: 1 files in the working tree", output)

    def test_sensitive_file_name(self) -> None:
        self.write("android/release.keystore", "binary")
        code, output = self.audit("--worktree")
        self.assertEqual(code, 1)
        self.assertIn("file name: android/release.keystore", output)


class UsageTest(AuditTestCase):
    def test_unknown_argument(self) -> None:
        code, output = self.audit("--nope")
        self.assertEqual(code, 2)
        self.assertIn("Usage:", output)


if __name__ == "__main__":
    unittest.main()
