"""End-to-end tests use isolated repositories and no live agents."""
import contextlib
import importlib
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import review_call


class ToolingGate(unittest.TestCase):
    def setUp(self):
        stack = contextlib.ExitStack()
        self.addCleanup(stack.close)
        self.root = Path(stack.enter_context(tempfile.TemporaryDirectory())).resolve()
        stack.enter_context(contextlib.chdir(self.root))
        self.git("init", "-q", "-b", "develop")
        self.git("config", "core.hooksPath", ".empty")
        self.git("config", "core.autocrlf", "false")
        Path(".gitignore").write_text(".dev/\n__pycache__/\n")
        self.git("add", ".gitignore")
        self.commit()
        self.git("switch", "-qc", "setup-red-first-test-gate")
        Path("tools/tests").mkdir(parents=True)
        self.suite = Path("tools/tests/test_sample.py")
        self.suite.write_text("import unittest\nclass Sample(unittest.TestCase):\n"
                              "    def test_missing(self): self.fail('missing')\n"
                              "    def test_compat(self): pass\n")
        self.source = "scripts/core/player.gd"

    def git(self, *args):
        return subprocess.check_output(["git", *args], stderr=subprocess.PIPE, text=True).strip()

    def commit(self):
        self.git("-c", "user.name=Test", "-c", "user.email=1+test@users.noreply.github.com",
                 "-c", "commit.gpgsign=false", "commit", "-qm", "fixture")

    def gate(self, *args, status=0, data=None):
        self.assertTrue((TOOLS / "red_gate.py").is_file(), "Missing red evidence command")
        shutil.copyfile(TOOLS / "red_gate.py", "tools/red_gate.py")
        proc = subprocess.run([sys.executable, "tools/red_gate.py", *args], capture_output=True,
                              input=json.dumps(data), text=True)
        self.assertEqual(proc.returncode, status, proc.stdout + proc.stderr)
        return proc.stdout + proc.stderr

    def record(self, status=0):
        self.gate("record", str(self.suite), "--reason", "missing assertion", "--core", self.source,
                  "--green", "Sample.test_compat=existing compatibility", status=status)

    def test_setup_review(self):
        try:
            branch = review_call.revision()[0]
        except ValueError as exc:
            self.fail(str(exc))
        self.assertEqual(branch, "setup-red-first-test-gate")
        for name in ("setup-", "unsafe", "setup-foo/bar", "develop", "main"):
            self.git("branch", "-m", name) if name != "develop" else self.git("switch", "-q", name)
            with self.assertRaises(ValueError):
                review_call.revision()

    def test_hook_normalizes_and_limits_paths(self):
        data = {"tool_name": "Edit", "tool_input": {"file_path": str(self.root / "scripts/other/../core/player.gd")}}
        self.gate("hook", status=2, data=data)
        self.record()
        self.gate("hook", data=data)
        data["tool_input"]["file_path"] = "scripts/core/other.gd"
        self.gate("hook", status=2, data=data)
        data["tool_input"]["file_path"] = "tests/core/other.gd"
        self.gate("hook", data=data)
        self.git("branch", "-m", "setup-another")
        self.gate("guard", self.source, status=1)

    def test_proposed_tree_and_prior_commit(self):
        self.git("add", str(self.suite))
        tree = self.git("write-tree")
        self.assertIn("test_missing", self.gate("check", "--tree", tree, status=1))
        self.record()
        self.gate("check", "--tree", tree)
        self.commit()
        self.suite.write_text(self.suite.read_text() + "\n")
        self.gate("check", "--tree", tree)
        self.gate("guard", self.source, status=1)
        self.suite.write_text(self.suite.read_text().replace("test_missing", "test_renamed"))
        self.git("add", str(self.suite))
        self.assertIn("test_renamed", self.gate("check", "--tree", self.git("write-tree"), status=1))
        self.git("branch", "-m", "setup-different")
        self.gate("check", "--tree", tree, status=1)

    def test_unrelated_green_and_error(self):
        self.gate("record", str(self.suite), "--reason", "missing behavior")
        self.assertIn("test_compat", self.gate("check", status=1))
        for body in ("pass", "raise RuntimeError()", "self.skipTest('later')"):
            self.suite.write_text(self.suite.read_text().split("def test_missing")[0] + "def test_missing(self): " + body + "\n")
            self.gate("record", str(self.suite), "--reason", "must fail", status=1)
        self.suite.write_text("not valid python!")
        self.gate("record", str(self.suite), "--reason", "must fail", status=1)

    def test_two_suites_and_malformed_evidence(self):
        second = self.suite.with_name("test_second.py")
        second.write_bytes(self.suite.read_bytes())
        self.record()
        self.assertIn(second.name, self.gate("check", status=1))
        self.gate("record", str(second), "--reason", "assertion", "--green", "Sample.test_compat=compat")
        self.gate("check")
        for path in Path(".dev/red").glob("*.json"):
            path.write_text("{}")
        self.gate("check", status=1)

    def test_gdunit_outcomes(self):
        self.assertTrue((TOOLS / "red_gate.py").is_file(), "Missing GdUnit evidence reader")
        gate = importlib.import_module("red_gate")
        path = Path("results.xml")
        path.write_text('<testsuites><testsuite name="demo_test" package="tests/core">'
                        '<testcase name="test_problem"><failure/></testcase>'
                        '<testcase name="test_ok"/><testcase name="test_skip"><skipped/></testcase>'
                        '</testsuite></testsuites>')
        self.assertEqual(gate.gd_results(path, "tests/core/demo_test.gd"),
                         {"test_problem": "fail", "test_ok": "pass"})
        self.assertEqual(gate.gd_results(path, "tests/other/demo_test.gd"), {})
        self.assertEqual(gate.functions("a.gd", b"func test_one():\n\tpass\n\nfunc helper():\n\tpass\n").keys(),
                         {"test_one"})

    def test_hub_preflight_blocks_wrong_binding_and_missing_hooks(self):
        self.assertTrue((TOOLS / "hub_preflight.py").is_file(), "Missing Hub readiness check")
        hub = importlib.import_module("hub_preflight")
        info = {"workspace": "sample", "state": "READY", "mode": "stages", "roles": hub.ROLES,
                "assignment_scan": {"coverage": "complete", "blocked": False, "conflicts": [], "skipped": []}}
        config = {"state": "STATUS", "source": "SQLITE", "activation": "ACTIVE", "pending": [],
                  "project_id": "sample"}
        self.assertEqual(hub.problems(info, config, "sample"), [])
        self.assertTrue(hub.problems(info, config, "different"))
        info["assignment_scan"]["blocked"] = True
        self.assertTrue(hub.problems(info, config, "sample"))
        self.assertIn("spec", hub.binding_errors({"spec": "old", "mode": "spec", "runners": {}}, "new"))
        self.assertIn("runners", hub.binding_errors({"spec": "old", "mode": "spec", "runners": {}}, "new"))
        self.assertTrue(hub.binding_errors(None, "new"))
