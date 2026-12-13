"""Tests of the GitHub side of the checks: tools/ci_setup.py, the workflows and the required checks (no network)."""

from __future__ import annotations

import hashlib
import json
import os
import re
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path
from unittest import mock

TOOLS = Path(__file__).resolve().parents[1]
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))

import check_items  # noqa: E402
import ci_setup  # noqa: E402
import github_protection  # noqa: E402

WORKFLOWS = ROOT / ".github" / "workflows"


class CiSetupTest(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.folder = Path(self._tmp.name)
        self.zip = self.folder / "release.zip"
        with zipfile.ZipFile(self.zip, "w") as zipped:
            zipped.writestr("Godot_v9.9-stable_linux.x86_64", "#!/bin/sh\necho 9.9.stable\n")
        self.hash = hashlib.sha512(self.zip.read_bytes()).hexdigest()
        self.url = self.zip.resolve().as_uri()

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def test_godot_is_verified_unpacked_and_executable(self) -> None:
        with mock.patch.dict(os.environ, {"FREDS_GODOT_URL": self.url}):
            binary = ci_setup.install_godot({"godot": "9.9-stable", "godot_linux_sha512": self.hash},
                                            self.folder / "out")
        self.assertEqual(binary.name, "Godot_v9.9-stable_linux.x86_64")
        self.assertTrue(binary.is_file())
        if os.name != "nt":
            self.assertTrue(os.access(binary, os.X_OK))

    def test_a_different_download_is_refused(self) -> None:
        with mock.patch.dict(os.environ, {"FREDS_GODOT_URL": self.url}), \
                self.assertRaises(ci_setup.SetupError) as raised:
            ci_setup.install_godot({"godot": "9.9-stable", "godot_linux_sha512": "0" * 128}, self.folder / "out")
        self.assertIn("does not match", str(raised.exception))
        self.assertFalse((self.folder / "out" / "Godot_v9.9-stable_linux.x86_64").exists())

    def test_missing_pins_are_refused(self) -> None:
        with self.assertRaises(ci_setup.SetupError):
            ci_setup.install_godot({"godot": "9.9-stable"}, self.folder / "out")
        with self.assertRaises(ci_setup.SetupError):
            ci_setup.install_gdtoolkit({})

    def test_setup_installs_only_the_item_tools_and_writes_godot_bin(self) -> None:
        env_file = self.folder / "github_env"
        pins = {"godot": "9.9-stable", "godot_linux_sha512": self.hash, "gdtoolkit": "1.2.3"}
        pip_calls = []
        with mock.patch.object(ci_setup, "PIN_FILE", self.folder / "versions.json"), \
                mock.patch.dict(os.environ, {"FREDS_GODOT_URL": self.url}), \
                mock.patch.object(ci_setup, "install_gdtoolkit", side_effect=lambda p: pip_calls.append(p)):
            (self.folder / "versions.json").write_text(json.dumps(pins), encoding="utf-8")
            done = ci_setup.setup("gdunit", self.folder / "tools", env_file)
            self.assertEqual(len(done), 1)
            self.assertIn("GODOT_BIN=", env_file.read_text(encoding="utf-8"))
            self.assertEqual(pip_calls, [])
            ci_setup.setup("gdlint", self.folder / "tools", env_file)
            self.assertEqual(len(pip_calls), 1)
            self.assertEqual(ci_setup.setup("tool-tests", self.folder / "tools", env_file), [])
        with self.assertRaises(ci_setup.SetupError):
            ci_setup.setup("nope", self.folder / "tools", env_file)

    def test_the_real_pins_have_what_ci_needs(self) -> None:
        pins = json.loads((TOOLS / "versions.json").read_text(encoding="utf-8"))
        self.assertRegex(pins["godot_linux_sha512"], r"^[0-9a-f]{128}$")
        for item in check_items.ITEMS:
            for tool in item.tools:
                self.assertIn(tool, pins, item.name)


class WorkflowTest(unittest.TestCase):
    def read(self, name: str) -> str:
        return (WORKFLOWS / name).read_text(encoding="utf-8")

    def test_every_action_is_pinned_by_sha(self) -> None:
        for workflow in WORKFLOWS.glob("*.yml"):
            for line in workflow.read_text(encoding="utf-8").splitlines():
                if "uses:" in line:
                    self.assertRegex(line, r"uses: [\w.-]+/[\w.-]+@[0-9a-f]{40} # v\S+$", f"{workflow.name}: {line}")

    def test_workflows_are_read_only(self) -> None:
        for workflow in WORKFLOWS.glob("*.yml"):
            text = workflow.read_text(encoding="utf-8")
            self.assertIn("permissions:\n  contents: read\n", text, workflow.name)
            self.assertNotIn("write", re.sub(r"#.*", "", text).replace("GITHUB_OUTPUT", ""), workflow.name)

    def test_checks_run_the_local_command_per_item(self) -> None:
        text = self.read("checks.yml")
        self.assertIn("name: ci/${{ matrix.item }}", text)
        self.assertIn("python tools/check_items.py --ci-json", text)
        self.assertIn('python tools/check.py --only "$ITEM"', text)
        self.assertIn('python tools/ci_setup.py --item "$ITEM"', text)
        self.assertNotIn("${{ matrix.item }}\"", text)  # the item reaches the shell through env, never inline

    def test_session_log_job_matches_its_item(self) -> None:
        items = {item.name: item for item in check_items.ITEMS}
        self.assertEqual(items["session-log"].where, "ci-pr-develop")
        text = self.read("session-log.yml")
        self.assertIn("name: ci/session-log", text)
        self.assertIn("branches: [develop]", text)
        self.assertIn("fetch-depth: 0", text)
        self.assertIn("python tools/check.py --only session-log", text)


class RequiredChecksTest(unittest.TestCase):
    def test_required_checks_come_from_the_item_list(self) -> None:
        for branch in ("develop", "main"):
            self.assertEqual(github_protection.REQUIRED_CHECKS[branch],
                             tuple(check_items.required_contexts(check_items.ITEMS, branch)))
        self.assertIn("ci/session-log", github_protection.REQUIRED_CHECKS["develop"])
        self.assertNotIn("ci/session-log", github_protection.REQUIRED_CHECKS["main"])
        self.assertIn("ci/gdunit", github_protection.REQUIRED_CHECKS["main"])


if __name__ == "__main__":
    unittest.main()
