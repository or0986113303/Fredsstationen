"""Tests of the check framework (tools/check_items.py, tools/check.py, tools/githooks/pre-commit) on throwaway
repositories (never on the real one)."""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))

import check_items  # noqa: E402
from check_items import Item, ItemListError  # noqa: E402

NOREPLY = "12345+someone@users.noreply.github.com"


def git(repo: Path, *args: str) -> str:
    env = {**os.environ, "GIT_AUTHOR_NAME": "Test", "GIT_AUTHOR_EMAIL": NOREPLY, "GIT_COMMITTER_NAME": "Test",
           "GIT_COMMITTER_EMAIL": NOREPLY}
    return subprocess.run(["git", "-C", str(repo), *args], check=True, capture_output=True, text=True,
                          env=env).stdout.strip()


def item(name: str, changes: str = "code", where: str = "both", code: int = 0, marker: Path | None = None) -> dict:
    script = f"import sys; sys.exit({code})"
    if marker is not None:
        script = f"open({str(marker)!r}, 'a').write({name!r} + '\\n'); " + script
    return {"name": name, "where": where, "required": True, "changes": changes,
            "command": ["{python}", "-c", script]}


class ItemListTest(unittest.TestCase):
    def test_the_real_list_is_valid_and_its_scripts_exist(self) -> None:
        check_items.validate(check_items.ITEMS)
        for entry in check_items.ITEMS:
            scripts = [part for part in entry.command if part.startswith("tools/")]
            for script in scripts:
                self.assertTrue((TOOLS.parent / script).exists(), script)

    def test_agent_setup_runs_on_every_change(self) -> None:
        entry = next(e for e in check_items.ITEMS if e.name == "agent-setup")
        self.assertEqual((entry.where, entry.required, entry.changes), ("both", True, "both"))
        self.assertEqual(entry.tools, ())

    def test_invalid_fields_are_named(self) -> None:
        bad = (
            Item("Bad_Name", "both", True, "code", ("x",)),
            Item("dup", "nowhere", True, "code", ("x",)),
            Item("dup", "both", True, "docs", ("x",)),
            Item("empty", "both", True, "code", ()),
        )
        with self.assertRaises(ItemListError) as raised:
            check_items.validate(bad)
        message = str(raised.exception)
        for part in ("kebab-case", "listed twice", "where must be", "changes must be", "command is empty"):
            self.assertIn(part, message)

    def test_required_contexts(self) -> None:
        items = (
            Item("a", "both", True, "code", ("x",)),
            Item("b", "local", True, "code", ("x",)),
            Item("c", "ci", False, "code", ("x",)),
            Item("d", "ci-pr-develop", True, "documents", ("x",)),
        )
        self.assertEqual(check_items.required_contexts(items, "develop"), ["ci/a", "ci/d"])
        self.assertEqual(check_items.required_contexts(items, "main"), ["ci/a"])


class CheckTestCase(unittest.TestCase):
    """A throwaway repository with its own item list, log and record folders."""

    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        base = Path(self._tmp.name)
        self.repo = base / "repo"
        self.repo.mkdir()
        self.outside = base / "outside"
        self.outside.mkdir()
        self.marker = self.outside / "ran.txt"
        git(self.repo, "init", "-q", "-b", "develop")
        git(self.repo, "config", "core.autocrlf", "false")
        self.items_file = self.outside / "items.json"
        self.env = {
            **os.environ,
            "FREDS_CHECK_ROOT": str(self.repo),
            "FREDS_LOG_DIR": str(self.outside / "logs"),
            "FREDS_CHECKS_DIR": str(self.outside / "checks"),
            "FREDS_CHECK_ITEMS": str(self.items_file),
            "FREDS_CHECK_REPORTS": "0",
        }
        for key in ("FREDS_RECORD_TREE", "FREDS_PARENT_TREE"):
            self.env.pop(key, None)

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def items(self, *entries: dict) -> None:
        self.items_file.write_text(json.dumps(list(entries)), encoding="utf-8")

    def write(self, path: str, content: str = "x\n") -> None:
        file = self.repo / path
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(content, encoding="utf-8")

    def commit(self) -> str:
        git(self.repo, "add", "-A")
        git(self.repo, "commit", "-q", "-m", "change")
        return git(self.repo, "rev-parse", "HEAD^{tree}")

    def check(self, *args: str, **env: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run([sys.executable, str(TOOLS / "check.py"), *args], capture_output=True, text=True,
                              encoding="utf-8", env={**self.env, **env})

    def ran(self) -> list[str]:
        if not self.marker.exists():
            return []
        names = self.marker.read_text(encoding="utf-8").split()
        self.marker.unlink()
        return names

    def record(self, tree: str) -> dict[str, list[str]]:
        file = self.outside / "checks" / f"{tree}.tsv"
        return {line.split("\t")[0]: line.split("\t") for line in file.read_text(encoding="utf-8").splitlines()}


class CheckRunTest(CheckTestCase):
    def test_every_item_runs_and_a_clean_tree_is_recorded(self) -> None:
        self.items(item("one", marker=self.marker), item("two", "documents", marker=self.marker),
                   item("ci-only", where="ci", marker=self.marker))
        self.write("a.txt")
        tree = self.commit()
        result = self.check()
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertEqual(self.ran(), ["one", "two"])
        self.assertIn("===== Check results =====", result.stdout)
        self.assertEqual(self.record(tree)["one"][1], "success")

    def test_a_failure_runs_the_rest_prints_the_output_and_fails(self) -> None:
        failing = item("bad", code=1)
        failing["command"] = ["{python}", "-c", "print('BAD OUTPUT'); raise SystemExit(1)"]
        self.items(failing, item("after", marker=self.marker))
        self.write("a.txt")
        tree = self.commit()
        result = self.check()
        self.assertEqual(result.returncode, 1)
        self.assertIn("BAD OUTPUT", result.stdout)
        self.assertIn("bad: FAILED -> .dev/logs/bad-latest.log", result.stdout)
        self.assertEqual(self.ran(), ["after"])
        self.assertIn("BAD OUTPUT", (self.outside / "logs" / "bad-latest.log").read_text(encoding="utf-8"))
        self.assertEqual(self.record(tree)["bad"][1], "failure")

    def test_untracked_files_mean_no_record(self) -> None:
        self.items(item("one"))
        self.write("a.txt")
        tree = self.commit()
        self.write("new.txt")
        result = self.check()
        self.assertIn("results not recorded", result.stdout)
        self.assertFalse((self.outside / "checks" / f"{tree}.tsv").exists())

    def test_only_runs_one_item_even_a_ci_one_and_records_nothing(self) -> None:
        self.items(item("one", marker=self.marker), item("ci-only", where="ci-pr-develop", marker=self.marker))
        self.write("a.txt")
        self.commit()
        result = self.check("--only", "ci-only")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertEqual(self.ran(), ["ci-only"])
        self.assertFalse((self.outside / "checks").exists())

    def test_unknown_item_and_invalid_list_and_usage(self) -> None:
        self.items(item("one"))
        self.assertEqual(self.check("--only", "nope").returncode, 2)
        self.assertEqual(self.check("--bogus").returncode, 2)
        self.items(item("one", changes="docs"))
        result = self.check()
        self.assertEqual(result.returncode, 2)
        self.assertIn("nothing was run", result.stderr)


class ChangeKindTest(CheckTestCase):
    def setUp(self) -> None:
        super().setUp()
        self.items(item("code-item", "code", marker=self.marker), item("doc-item", "documents", marker=self.marker),
                   item("both-item", "both", marker=self.marker))
        self.write("a.txt")
        self.write("README.md")
        self.parent = self.commit()

    def hand_over(self, committed: str) -> subprocess.CompletedProcess[str]:
        return self.check(FREDS_RECORD_TREE=committed, FREDS_PARENT_TREE=self.parent)

    def test_documents_only_carries_the_code_item(self) -> None:
        self.check()  # records the parent tree
        self.ran()
        self.write("README.md", "changed\n")
        committed = self.commit()
        result = self.hand_over(committed)
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertIn("change kind: documents only", result.stdout)
        self.assertEqual(self.ran(), ["doc-item", "both-item"])
        self.assertIn(f"skipped: documents only; passed on parent tree {self.parent}",
                      self.record(committed)["code-item"][2])

    def test_carried_success_keeps_the_tree_where_it_ran(self) -> None:
        self.check()
        self.write("README.md", "one\n")
        first = self.commit()
        self.hand_over(first)
        self.write("README.md", "two\n")
        second = self.commit()
        result = self.check(FREDS_RECORD_TREE=second, FREDS_PARENT_TREE=first)
        self.assertIn(f"passed on parent tree {self.parent}", self.record(second)["code-item"][2])
        self.assertEqual(result.returncode, 0)

    def test_without_a_parent_record_the_item_runs(self) -> None:
        self.write("README.md", "changed\n")
        committed = self.commit()
        self.hand_over(committed)
        self.assertEqual(sorted(self.ran()), ["both-item", "code-item", "doc-item"])

    def test_a_failed_parent_item_is_not_carried(self) -> None:
        self.items(item("code-item", "code", code=1), item("doc-item", "documents"))
        self.check()
        self.items(item("code-item", "code", marker=self.marker), item("doc-item", "documents"))
        self.write("README.md", "changed\n")
        committed = self.commit()
        self.hand_over(committed)
        self.assertIn("code-item", self.ran())

    def test_untracked_files_mean_no_kind(self) -> None:
        self.check()
        self.ran()
        self.write("README.md", "changed\n")
        committed = self.commit()
        self.write("stray.txt")
        result = self.hand_over(committed)
        self.assertIn("change kind: not determined (untracked files in the working tree)", result.stdout)
        self.assertEqual(sorted(self.ran()), ["both-item", "code-item", "doc-item"])

    def test_handed_none_means_no_kind_and_no_record(self) -> None:
        self.check()
        self.ran()
        result = self.check(FREDS_RECORD_TREE="none:left out", FREDS_PARENT_TREE=self.parent)
        self.assertIn("not determined (left out)", result.stdout)
        self.assertIn("results not recorded: left out", result.stdout)
        self.assertEqual(len(self.ran()), 3)

    def test_items_never_see_the_handed_trees(self) -> None:
        probe = item("probe")
        probe["command"] = ["{python}", "-c",
                            "import os, sys; sys.exit(1 if 'FREDS_RECORD_TREE' in os.environ else 0)"]
        self.items(probe)
        self.write("a.txt", "changed\n")
        committed = self.commit()
        self.assertEqual(self.hand_over(committed).returncode, 0)


def find_sh() -> str | None:
    """sh on PATH, else the sh that ships with git (Git for Windows: bin/sh.exe or usr/bin/sh.exe above
    `git --exec-path`). Git runs hooks with its own sh even when PATH has none, for example in PowerShell."""
    found = shutil.which("sh")
    if found:
        return found
    try:
        exec_path = subprocess.run(["git", "--exec-path"], capture_output=True, text=True).stdout.strip()
    except OSError:
        return None
    if not exec_path:
        return None
    for parent in Path(exec_path).parents:
        for candidate in (parent / "bin", parent / "usr" / "bin"):
            for name in ("sh.exe", "sh"):
                if (candidate / name).is_file():
                    return str(candidate / name)
    return None


def sh_runs() -> bool:
    sh = find_sh()
    return sh is not None and subprocess.run([sh, "-c", "exit 0"], capture_output=True).returncode == 0


class FindShTest(unittest.TestCase):
    def test_finds_the_sh_of_git_without_sh_on_path(self) -> None:
        with mock.patch.object(shutil, "which", return_value=None):
            found = find_sh()
        self.assertIsNotNone(found, "git is installed for these tests, so its sh must be found")
        self.assertEqual(subprocess.run([found, "-c", "exit 3"], capture_output=True).returncode, 3)

    def test_prefers_sh_on_path(self) -> None:
        with mock.patch.object(shutil, "which", return_value="/somewhere/sh"):
            self.assertEqual(find_sh(), "/somewhere/sh")


@unittest.skipUnless(sh_runs(), "needs sh")
class PreCommitHookTest(CheckTestCase):
    def setUp(self) -> None:
        super().setUp()
        hooks = self.repo / "hooks"
        hooks.mkdir()
        source = (TOOLS / "githooks" / "pre-commit").read_bytes().replace(b"\r\n", b"\n")
        (hooks / "pre-commit").write_bytes(source)
        # Git on Linux and macOS skips a hook without the executable bit (Windows does not look at it).
        (hooks / "pre-commit").chmod(0o755)
        git(self.repo, "config", "core.hooksPath", str(hooks))
        git(self.repo, "config", "core.autocrlf", "false")
        (self.repo / ".gitignore").write_text("hooks/\n", encoding="utf-8")
        self.seen = self.outside / "seen.json"
        self.fake = self.outside / "fake_check.py"

    def fake_check(self, code: int) -> None:
        self.fake.write_text(
            "import json, os, sys\n"
            f"json.dump({{k: os.environ.get(k) for k in ('FREDS_RECORD_TREE', 'FREDS_PARENT_TREE', "
            f"'GIT_INDEX_FILE')}}, open({str(self.seen)!r}, 'w'))\n"
            f"sys.exit({code})\n",
            encoding="utf-8",
        )

    def try_commit(self) -> subprocess.CompletedProcess[str]:
        git(self.repo, "add", "-A")
        env = {**os.environ, "FREDS_CHECK_SCRIPT": str(self.fake), "GIT_AUTHOR_NAME": "Test",
               "GIT_AUTHOR_EMAIL": NOREPLY, "GIT_COMMITTER_NAME": "Test", "GIT_COMMITTER_EMAIL": NOREPLY}
        return subprocess.run(["git", "-C", str(self.repo), "commit", "-q", "-m", "change"], capture_output=True,
                              text=True, env=env)

    def test_hands_over_the_committed_and_parent_trees(self) -> None:
        self.fake_check(0)
        self.write("a.txt")
        self.assertEqual(self.try_commit().returncode, 0)
        first = git(self.repo, "rev-parse", "HEAD^{tree}")
        self.write("a.txt", "changed\n")
        self.assertEqual(self.try_commit().returncode, 0)
        seen = json.loads(self.seen.read_text(encoding="utf-8"))
        self.assertEqual(seen["FREDS_RECORD_TREE"], git(self.repo, "rev-parse", "HEAD^{tree}"))
        self.assertEqual(seen["FREDS_PARENT_TREE"], first)
        self.assertIsNone(seen["GIT_INDEX_FILE"])

    def test_a_failing_check_cancels_the_commit(self) -> None:
        self.fake_check(1)
        self.write("a.txt")
        result = self.try_commit()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("commit was cancelled", result.stderr)
        self.assertNotEqual(subprocess.run(["git", "-C", str(self.repo), "rev-parse", "-q", "--verify", "HEAD"],
                                           capture_output=True).returncode, 0)

    def test_changes_left_out_are_handed_over_as_none(self) -> None:
        self.fake_check(0)
        self.write("a.txt")
        git(self.repo, "add", "-A")
        self.write("left-out.txt")
        env = {**os.environ, "FREDS_CHECK_SCRIPT": str(self.fake), "GIT_AUTHOR_NAME": "Test",
               "GIT_AUTHOR_EMAIL": NOREPLY, "GIT_COMMITTER_NAME": "Test", "GIT_COMMITTER_EMAIL": NOREPLY}
        subprocess.run(["git", "-C", str(self.repo), "commit", "-q", "-m", "x"], capture_output=True, env=env)
        seen = json.loads(self.seen.read_text(encoding="utf-8"))
        self.assertTrue(seen["FREDS_RECORD_TREE"].startswith("none:"))


if __name__ == "__main__":
    unittest.main()
