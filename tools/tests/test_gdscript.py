"""Tests of tools/check_gdscript.py and tools/gdscript_hook.py (throwaway repositories, tools replaced)."""

from __future__ import annotations

import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))

import check_gdscript  # noqa: E402
import gdscript_hook  # noqa: E402


class RepoTestCase(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        subprocess.run(["git", "-C", str(self.root), "init", "-q"], check=True)

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def write(self, path: str, content: str = "extends Node\n") -> Path:
        file = self.root / path
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(content, encoding="utf-8")
        return file


class GdscriptFilesTest(RepoTestCase):
    def test_project_files_without_addons_and_ignored_ones(self) -> None:
        self.write("scripts/core/a.gd")
        self.write("tests/a_test.gd")
        self.write("addons/plugin/b.gd")
        self.write("notes.txt", "x")
        self.write(".gitignore", "local/\n")
        self.write("local/c.gd")
        self.assertEqual(check_gdscript.gdscript_files(self.root), ["scripts/core/a.gd", "tests/a_test.gd"])


class HookTest(RepoTestCase):
    def hook(self, path: str, tool: str = "Edit", runs: list | None = None) -> dict | None:
        """Runs the hook with gdformat and gdlint replaced by `runs`: (status, output, new content or None)."""
        calls = iter(runs or [])

        def fake(command: list[str], cwd: Path) -> tuple[int, str]:
            status, output, content = next(calls)
            if content is not None:
                (cwd / command[-1]).write_text(content, encoding="utf-8")
            return status, output

        stdin = json.dumps({"tool_name": tool, "tool_input": {"file_path": str(self.root / path)}})
        with mock.patch.object(gdscript_hook, "_run", side_effect=fake):
            output = gdscript_hook.hook_output(stdin, self.root)
        return None if output is None else json.loads(output)

    def test_clean_file_passes_silently(self) -> None:
        self.write("scripts/a.gd")
        self.assertIsNone(self.hook("scripts/a.gd", runs=[(0, "", None), (0, "Success", None)]))

    def test_reformatted_file_is_reported_as_context(self) -> None:
        self.write("scripts/a.gd", "extends   Node\n")
        result = self.hook("scripts/a.gd", runs=[(0, "1 file reformatted", "extends Node\n"), (0, "", None)])
        self.assertIn("gdformat reformatted scripts/a.gd", result["hookSpecificOutput"]["additionalContext"])

    def test_lint_problems_block(self) -> None:
        self.write("scripts/a.gd")
        result = self.hook("scripts/a.gd", runs=[(0, "", None), (1, "scripts/a.gd:1: Error: bad-name", None)])
        self.assertEqual(result["decision"], "block")
        self.assertIn("gdlint found problems in scripts/a.gd", result["reason"])
        self.assertIn("bad-name", result["reason"])

    def test_parse_error_blocks(self) -> None:
        self.write("scripts/a.gd", "func (\n")
        result = self.hook("scripts/a.gd", runs=[(1, "Unexpected token", None)])
        self.assertIn("gdformat could not format scripts/a.gd", result["reason"])

    def test_other_files_tools_and_addons_pass(self) -> None:
        self.write("scripts/a.txt")
        self.write("addons/x/b.gd")
        self.write("scripts/c.gd")
        self.assertIsNone(self.hook("scripts/a.txt"))
        self.assertIsNone(self.hook("addons/x/b.gd"))
        self.assertIsNone(self.hook("scripts/c.gd", tool="Read"))
        self.assertIsNone(self.hook("../outside.gd"))

    def test_missing_tool_and_bad_input_pass(self) -> None:
        self.write("scripts/a.gd")
        with mock.patch.dict(os.environ, {"FREDS_GDFORMAT": str(self.root / "no-such-tool")}):
            stdin = json.dumps({"tool_name": "Edit", "tool_input": {"file_path": str(self.root / "scripts/a.gd")}})
            self.assertIsNone(gdscript_hook.hook_output(stdin, self.root))
        self.assertIsNone(gdscript_hook.hook_output("not json", self.root))


if __name__ == "__main__":
    unittest.main()
