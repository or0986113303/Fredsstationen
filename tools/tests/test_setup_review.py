"""Regression tests for review scope and project onboarding checks."""
from contextlib import redirect_stdout
import hashlib
import io
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import hub_preflight as hub
import review_call


class SetupReview(unittest.TestCase):
    def test_repeated_scope(self):
        with patch.object(review_call, "run", return_value=0) as run:
            review_call.main(["--reviewer", "claude", "--stage", "final-review", "--ask", "Inspect",
                              "--scope", "one", "two", "--scope", "three"])
        self.assertEqual(run.call_args.args[0].scope, ["one", "two", "three"])

    def inspect(self, exit_code, code, *, missing_db=False, rejected_hooks=b"", single=False, direct="MATCH"):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp).resolve() / "project"
            external = root.parent / "hub"
            external.mkdir()
            draft = root / "specs/setup-test/spec.md"
            draft.parent.mkdir(parents=True)
            draft.touch()
            (root / ".specify").mkdir()
            (root / ".specify/extensions.yml").write_text("hooks:\n")
            project = "project-" + hashlib.sha256(os.path.normcase(str(root)).encode()).hexdigest()[:16]
            info = dict(workspace=project, state="READY", mode="stages", roles=hub.ROLES,
                        assignment_scan=dict(coverage="complete", blocked=False, conflicts=[], skipped=[]))
            config = dict(project_id=project, state="STATUS", activation="ACTIVE", source="SQLITE", pending=[])
            outputs = [hub.PIN.encode(), b"", b"setup-test", json.dumps(info).encode(),
                       json.dumps(config).encode(), rejected_hooks]
            report = dict(version=hub.PIN, project=project, roles="MATCH", static=code == "STATIC_OK",
                          code=code, blockers=[{"code": "BATCH_STOP"}] if code == "BLOCKED" else [])
            if single:
                report.update(scope="PROJECT", direct=direct, batch="NOT_REQUESTED",
                              shared_inventory_reason="INSTALL_MISMATCH",
                              enrollment={"state": "ENROLLED"}, checkpoint_reason="BOUND")
                if code == "BLOCKED":
                    report["blockers"] = [{"code": "POLICY_SPECIFY"}]
            ledger = None if single else root / "ledger.json"
            result = subprocess.CompletedProcess([], exit_code, json.dumps(report).encode())
            output = io.StringIO()
            with (patch.object(hub, "ROOT", root),
                  patch.dict(os.environ, FRED_HANDOFF="", FRED_BRIDGE_CHILD=""),
                  patch.object(subprocess, "check_output", side_effect=outputs),
                  patch.object(subprocess, "run", return_value=result) as run,
                  redirect_stdout(output)):
                if missing_db:
                    status = hub.inspect(external, "Codex", ledger=ledger)
                    self.assertFalse((external / "local/dispatch.db").exists())
                else:
                    with patch.object(hub, "checkpoint_issues", return_value=[]):
                        status = hub.inspect(external, "Codex", ledger=ledger)
                args = run.call_args.args[0]
                if single:
                    self.assertIn(str(external / "hub_operator.py"), args)
                    self.assertEqual(args[-4:], ["doctor", str(root), "--spec", "setup-test"])
                    self.assertNotIn("--approval", args)
                else:
                    self.assertIn("--ledger", args)
                    self.assertIn(str(external / "onboarding.py"), args)
            return status, output.getvalue()

    def test_project_mode_preserves_custom_routes(self):
        self.assertEqual(self.inspect(0, "STATIC_OK", single=True)[0], 0)
        self.assertEqual(self.inspect(0, "STATIC_OK", single=True, direct="INVALID")[0], 1)

    def test_project_mode_reports_policy(self):
        try:
            status, message = self.inspect(1, "BLOCKED", single=True)
        except subprocess.CalledProcessError:
            self.fail("The doctor BLOCKED response was treated as a process failure")
        self.assertEqual(status, 1)
        self.assertIn("BLOCKED: native POLICY_SPECIFY", message)

    def test_native_blocker(self):
        self.assertEqual(self.inspect(0, "STATIC_OK")[0], 0)
        status, message = self.inspect(2, "BLOCKED")
        self.assertEqual(status, 1)
        self.assertIn("BLOCKED: native BATCH_STOP", message)

    def test_unexpected_exit(self):
        for exit_code, code in ((1, "BLOCKED"), (2, "STOP"), (2, "STATIC_OK")):
            with self.subTest(exit_code=exit_code, code=code), self.assertRaises(subprocess.CalledProcessError):
                self.inspect(exit_code, code)

    def test_missing_database(self):
        status, message = self.inspect(0, "STATIC_OK", missing_db=True)
        self.assertEqual(status, 1)
        self.assertIn("BLOCKED: missing checkpoint database", message)

    def test_hook_drift_keeps_other_blockers(self):
        try:
            status, message = self.inspect(2, "BLOCKED", missing_db=True, rejected_hooks=b"specify\n")
        except ValueError:
            self.fail("Unrecognized hooks suppressed the collected preflight blockers")
        self.assertEqual(status, 1)
        for blocker in ("native BATCH_STOP", "missing checkpoint database", "hook drift", "research hooks specify"):
            self.assertIn("BLOCKED: " + blocker, message)
