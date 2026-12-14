"""Tests of the check items' scripts: tools/check_language.py, tools/check_versions.py,
tools/check_session_log.py and tools/assertion_report.py (throwaway repositories, never the real one).

CJK samples are written as escapes: repository files are English-only.
"""

from __future__ import annotations

import io
import os
import subprocess
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest import mock

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))

import assertion_report  # noqa: E402
import check_language  # noqa: E402
import check_versions  # noqa: E402

NOREPLY = "12345+someone@users.noreply.github.com"
# "OK" in Chinese, and another Chinese word.
CONFIRM = "\u78ba\u5b9a"
CANCEL = "\u53d6\u6d88"


def git(repo: Path, *args: str) -> str:
    env = {**os.environ, "GIT_AUTHOR_NAME": "Test", "GIT_AUTHOR_EMAIL": NOREPLY, "GIT_COMMITTER_NAME": "Test",
           "GIT_COMMITTER_EMAIL": NOREPLY}
    return subprocess.run(["git", "-C", str(repo), *args], check=True, capture_output=True, text=True,
                          env=env).stdout.strip()


class RepoTestCase(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.repo = Path(self._tmp.name)
        git(self.repo, "init", "-q", "-b", "develop")
        git(self.repo, "config", "core.autocrlf", "false")

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def write(self, path: str, content: str | bytes) -> None:
        file = self.repo / path
        file.parent.mkdir(parents=True, exist_ok=True)
        if isinstance(content, bytes):
            file.write_bytes(content)
        else:
            file.write_text(content, encoding="utf-8")

    def commit(self) -> None:
        git(self.repo, "add", "-A")
        git(self.repo, "commit", "-q", "-m", "change", "--allow-empty")


def csv_row(key: str, chinese: str, english: str, recorded: str | None = None) -> str:
    return f"{key},{chinese},{english},{check_language.source_hash(chinese) if recorded is None else recorded}\n"


HEADER = "keys,zh_TW,en,_source_hash\n"


class LanguageTest(RepoTestCase):
    def problems(self) -> list[str]:
        return check_language.check(self.repo)

    def test_clean_repository_passes(self) -> None:
        self.write("README.md", "English only\n")
        self.write("translations/strings.csv", HEADER + csv_row("ui.common.ok", CONFIRM, "OK"))
        self.write("scenes/main.tscn", 'text = "ui.common.ok"\n')
        self.write("scripts/a.gd", 'var t := tr("ui.common.ok")\n')
        self.assertEqual(self.problems(), [])

    def test_cjk_outside_translations_names_place_and_code_point_only(self) -> None:
        self.write("docs/a.md", f"line one\nsay {CONFIRM} here\n")
        problems = self.problems()
        self.assertEqual(len(problems), 1)
        self.assertTrue(problems[0].startswith("docs/a.md:2:5: U+78BA"))
        self.assertNotIn(CONFIRM, problems[0])

    def test_translations_drafts_binary_and_ignored_files_pass(self) -> None:
        self.write("translations/drafts/q1.md", CONFIRM)
        self.write("translations/glossary.md", CONFIRM)
        self.write("assets/font.ttf", b"\0\0" + CONFIRM.encode("utf-8"))
        self.write(".gitignore", "local/\n")
        self.write("local/notes.txt", CONFIRM)
        self.assertEqual(self.problems(), [])

    def test_translation_rows(self) -> None:
        self.write("translations/strings.csv", HEADER
                   + csv_row("ui.common.ok", CONFIRM, "OK")
                   + csv_row("ui.common.ok", CONFIRM, "OK")
                   + csv_row("ui.common.cancel", CANCEL, "")
                   + csv_row("ui.common.stale", CANCEL, "Cancel", recorded="000000000000")
                   + csv_row("BadKey", CANCEL, "Cancel"))
        text = "\n".join(self.problems())
        self.assertIn("ui.common.ok: the key is listed twice", text)
        self.assertIn("ui.common.cancel: en is missing", text)
        self.assertIn("ui.common.stale: zh_TW changed since en was translated", text)
        self.assertIn("BadKey: the key must be lowercase", text)
        self.assertNotIn(CANCEL, text)

    def test_wrong_header(self) -> None:
        self.write("translations/strings.csv", "keys,zh_TW,en\n")
        self.assertIn("the header must be", self.problems()[0])

    def test_keys_used_in_code_must_exist(self) -> None:
        self.write("translations/strings.csv", HEADER + csv_row("ui.common.ok", CONFIRM, "OK"))
        self.write("scripts/a.gd", 'func f():\n\tprint(tr("ui.common.missing"))\n')
        self.write("scenes/b.tscn", '[node]\ntext = "ui.menu.start"\ntitle = "Plain text"\n')
        problems = self.problems()
        self.assertIn("scripts/a.gd:2: the key ui.common.missing is not in any translations/*.csv", problems)
        self.assertIn("scenes/b.tscn:2: the key ui.menu.start is not in any translations/*.csv", problems)
        self.assertEqual(len(problems), 2)


class VersionsTest(unittest.TestCase):
    def test_godot_version_matches_the_release_tag(self) -> None:
        self.assertTrue(check_versions.godot_matches("4.7.2-stable", "4.7.2.stable.official.ed1daf0bf"))
        self.assertTrue(check_versions.godot_matches("4.7.2-stable", "4.7.2.stable"))
        self.assertFalse(check_versions.godot_matches("4.7.2-stable", "4.7.21.stable.official"))
        self.assertFalse(check_versions.godot_matches("4.7.2-stable", "4.7.3.stable.official.abc"))

    def test_gdtoolkit_version(self) -> None:
        self.assertEqual(check_versions.gdtoolkit_version("gdlint 4.5.0"), "4.5.0")
        self.assertIsNone(check_versions.gdtoolkit_version("something else"))

    def test_check_reports_each_mismatch(self) -> None:
        answers = {"--godot": "4.7.3.stable.official.abc", "--gdlint": "gdlint 4.5.1"}

        def fake(command: list[str]) -> str | None:
            return answers["--godot" if "gdlint" not in command[0] else "--gdlint"]

        pins = {"godot": "4.7.2-stable", "gdtoolkit": "4.5.0", "gdunit4": "6.2.3"}
        with tempfile.TemporaryDirectory() as folder:
            cfg = Path(folder) / "plugin.cfg"
            cfg.write_text('[plugin]\nname="gdUnit4"\nversion="6.2.4"\n', encoding="utf-8")
            with mock.patch.dict(os.environ, {"GODOT_BIN": "godot-x", "FREDS_GDLINT": "gdlint-x",
                                              "FREDS_GDUNIT_CFG": str(cfg)}), \
                    mock.patch.object(check_versions, "_first_line", side_effect=fake):
                problems = check_versions.check(pins)
                self.assertEqual(len(problems), 3)
                self.assertIn("Godot 4.7.3.stable.official.abc is in use", problems[0])
                self.assertIn("gdtoolkit 4.5.1 is in use", problems[1])
                self.assertIn("GdUnit4 6.2.4 is in addons/gdUnit4", problems[2])
                answers.update({"--godot": "4.7.2.stable.official.abc", "--gdlint": "gdlint 4.5.0"})
                cfg.write_text('[plugin]\nversion="6.2.3"\n', encoding="utf-8")
                with redirect_stdout(io.StringIO()) as printed:
                    self.assertEqual(check_versions.check(pins), [])
                self.assertIn("GdUnit4 6.2.3, as pinned", printed.getvalue())

    def test_missing_tool_and_missing_pin(self) -> None:
        with mock.patch.object(check_versions, "_first_line", return_value=None):
            problems = check_versions.check({})
        self.assertIn("tools/versions.json has no godot pin", problems)
        self.assertIn("tools/versions.json has no gdtoolkit pin", problems)
        self.assertIn("tools/versions.json has no gdunit4 pin", problems)
        with mock.patch.object(check_versions, "_first_line", return_value=None), \
                mock.patch.dict(os.environ, {"FREDS_GDUNIT_CFG": "no-such-plugin.cfg"}):
            problems = check_versions.check({"gdunit4": "6.2.3"})
        self.assertTrue(any("could not read the GdUnit4 version" in p for p in problems))


class SessionLogTest(RepoTestCase):
    def setUp(self) -> None:
        super().setUp()
        self.write("docs/SESSION_LOG.md", "# Log\n")
        self.commit()
        git(self.repo, "switch", "-q", "-c", "setup-x")

    def run_check(self, *args: str) -> subprocess.CompletedProcess[str]:
        env = {k: v for k, v in os.environ.items() if k != "GITHUB_BASE_REF"}
        return subprocess.run([sys.executable, str(TOOLS / "check_session_log.py"), *args], cwd=self.repo,
                              capture_output=True, text=True, env=env)

    def test_branch_without_a_handoff_note_fails(self) -> None:
        self.write("a.txt", "x")
        self.commit()
        result = self.run_check()
        self.assertEqual(result.returncode, 1)
        self.assertIn("is not changed since develop", result.stdout)

    def test_bare_handoff_note_is_refused(self) -> None:
        self.write("docs/SESSION_LOG.md", "# Log\n\n## Today\n")
        self.commit()
        result = self.run_check()
        self.assertEqual(result.returncode, 1)
        self.assertIn("## Today: missing Writer:, Reviewer:, Findings:", result.stdout)

    def test_branch_with_a_handoff_note_passes(self) -> None:
        self.write("docs/SESSION_LOG.md", "# Log\n\n## Today\n\nWriter: Claude\nReviewer: Codex\nFindings: none\n")
        self.commit()
        self.assertEqual(self.run_check().returncode, 0)
        self.assertEqual(self.run_check("--base", "develop").returncode, 0)

    def test_findings_list_is_checked(self) -> None:
        good = "Findings: A01 Accepted (renamed the flag), B02 Rejected (out of scope)\n"
        self.write("docs/SESSION_LOG.md", f"# Log\n\n## Today\n\nWriter: Claude\nReviewer: Codex\n{good}")
        self.commit()
        self.assertEqual(self.run_check().returncode, 0)
        for findings in ("Findings: A01\n", f"Findings: A01 Accepted ({'x' * 101})\n", "Findings: A01 Maybe (x)\n",
                         "Findings: A01 Accepted (   )\n", "Findings: A01 Accepted (fixed),\n"):
            with self.subTest(findings=findings):
                self.write("docs/SESSION_LOG.md", f"# Log\n\n## Today\n\nWriter: Claude\nReviewer: Codex\n{findings}")
                self.commit()
                result = self.run_check()
                self.assertEqual(result.returncode, 1)
                self.assertIn("## Today: Findings:", result.stdout)

    def test_blank_fields_unterminated_reason_and_duplicate_heading(self) -> None:
        good = "## Today\n\nWriter: Claude\nReviewer: Codex\nFindings: none\n"
        for log in ("# Log\n\n## Today\n\nWriter:\nReviewer: Codex\nFindings: none\n",
                    "# Log\n\n## Today\n\nWriter: Claude\nReviewer: Codex\nFindings: C01 Accepted (fixed\n",
                    f"# Log\n\n{good}\n## Today\n\nno fields\n"):
            with self.subTest(log=log):
                self.write("docs/SESSION_LOG.md", log)
                self.commit()
                self.assertEqual(self.run_check().returncode, 1)

    def test_old_section_edit_only_and_deleted_log_fail(self) -> None:
        self.write("docs/SESSION_LOG.md", "# Log edited\n")
        self.commit()
        self.assertIn("no new '## ' section", self.run_check().stdout)
        (self.repo / "docs/SESSION_LOG.md").unlink()
        self.commit()
        self.assertIn("is deleted on the branch", self.run_check().stdout)

    def test_only_added_sections_are_checked(self) -> None:
        git(self.repo, "switch", "-q", "develop")
        self.write("docs/SESSION_LOG.md", "# Log\n\n## Old\n\nno fields\n")
        self.commit()
        git(self.repo, "switch", "-q", "setup-x")
        git(self.repo, "merge", "-q", "develop")
        self.write("docs/SESSION_LOG.md", "# Log\n\n## Old\n\nedited\n\n## New\n\nWriter: owner\nReviewer: Claude\n"
                   "Findings: none\n")
        self.commit()
        self.assertEqual(self.run_check().returncode, 0)

    def test_unknown_base_fails(self) -> None:
        self.assertEqual(self.run_check("--base", "nope").returncode, 1)


class AssertionReportTest(unittest.TestCase):
    DIFF = (
        "diff --git a/tools/tests/test_a.py b/tools/tests/test_a.py\n"
        "--- a/tools/tests/test_a.py\n"
        "+++ b/tools/tests/test_a.py\n"
        "@@ -3,2 +3,3 @@\n"
        "-    def test_gone(self):\n"
        "-        self.assertEqual(a, 1)\n"
        "-    def test_renamed_body(self):\n"
        "+    def test_renamed_body(self):\n"
        "+    @unittest.skip('later')\n"
        "diff --git a/tests/core/test_b.gd b/tests/core/test_b.gd\n"
        "--- a/tests/core/test_b.gd\n"
        "+++ /dev/null\n"
        "@@ -1,2 +0,0 @@\n"
        "-func test_old() -> void:\n"
        "-\tassert_int(1).is_equal(1)\n"
        "diff --git a/scripts/core/c.gd b/scripts/core/c.gd\n"
        "--- a/scripts/core/c.gd\n"
        "+++ b/scripts/core/c.gd\n"
        "@@ -1 +1 @@\n"
        "-\tassert(x)\n"
        "diff --git a/tests/core/test_d.gd b/tests/core/test_d.gd\n"
        "--- /dev/null\n"
        "+++ b/tests/core/test_d.gd\n"
        "@@ -0,0 +1 @@\n"
        "+func test_new(do_skip := true) -> void:\n"
    )

    def test_report(self) -> None:
        assertions, removed, skips = assertion_report.report(self.DIFF)
        self.assertEqual(assertions, ["tools/tests/test_a.py: self.assertEqual(a, 1)",
                                      "tests/core/test_b.gd: assert_int(1).is_equal(1)"])
        self.assertEqual(removed, ["tools/tests/test_a.py: test_gone", "tests/core/test_b.gd: test_old"])
        self.assertEqual(len(skips), 2)

    def test_always_exits_zero(self) -> None:
        with tempfile.TemporaryDirectory() as empty:
            result = subprocess.run([sys.executable, str(TOOLS / "assertion_report.py")], cwd=empty,
                                    capture_output=True, text=True)
        self.assertEqual(result.returncode, 0)
        self.assertIn("[assertions]", result.stdout)


if __name__ == "__main__":
    unittest.main()
