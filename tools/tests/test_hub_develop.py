"""Check the project-specific Hub onboarding contract."""
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import hub_preflight as hub


class Develop(unittest.TestCase):
    def test_pin(self):
        self.assertEqual(hub.PIN, "ea17fdaa5aa0bc13290b90feb47ce2dcb9d8ccb7")

    def test_hook_order(self):
        text = (hub.ROOT / ".specify/extensions.yml").read_text(encoding="utf-8")
        self.assertEqual(text.count("extension: agent-hub"), 4)
        self.assertTrue(hasattr(hub, "MIGRATED_HOOKS"), "Missing approved hook fingerprint")
        original = "".join(line for line in text.splitlines(True) if "extension: agent-hub" not in line)
        preview, _ = hub.candidate(original)
        self.assertEqual(preview, text)
        self.assertTrue(preview.startswith("installed:\n- git\nsettings:\n"))
        feature = "command: speckit.git.feature"
        self.assertEqual(preview.splitlines().count("    " + feature), 1)
        self.assertLess(preview.index(feature), preview.index("checkpoints.py before specify"))
        self.assertEqual(preview.count("enabled: false"), original.count("enabled: false"))
        self.assertIn("speckit.git.initialize", preview)
        with self.assertRaises(ValueError):
            hub.candidate(text.replace("speckit.git.initialize", "custom"))

    def test_reason_codes(self):
        report = dict(version=hub.PIN, project="sample", roles="MATCH", static=False,
                      code="BLOCKED", checkpoint_reason="NOT_ENROLLED",
                      inventory_reason="INSTALL_MISMATCH", batch_reason="NOT_PROVIDED",
                      blockers=[{"code": code} for code in
                                ("CHECKPOINT_UNKNOWN", "INVENTORY_UNKNOWN", "BATCH_STOP")])
        issues = hub.native_issues(report, "sample")
        for reason in ("NOT_ENROLLED", "INSTALL_MISMATCH", "NOT_PROVIDED"):
            self.assertTrue(any(reason in issue for issue in issues))

    def test_missing_checkpoint_reason_is_explicit(self):
        report = dict(version=hub.PIN, project="sample", roles="MATCH", static=False,
                      code="BLOCKED", blockers=[{"code": "CHECKPOINT_UNKNOWN"}])
        self.assertIn("native CHECKPOINT_UNKNOWN (UNKNOWN)", hub.native_issues(report, "sample"))

    def test_native_blockers(self):
        self.assertTrue(hasattr(hub, "native_issues"), "Native onboarding report is ignored")
        report = dict(version=hub.PIN, project="sample", roles="MATCH", static=True,
                      code="STATIC_OK", blockers=[])
        self.assertEqual(hub.native_issues(report, "sample"), [])
        self.assertTrue(hub.native_issues(report, "other"))
        for field, value in (("version", "old"), ("roles", "UNKNOWN"), ("static", False),
                             ("code", "STOP"), ("blockers", [{"code": "BATCH_STOP"}])):
            self.assertTrue(hub.native_issues({**report, field: value}, "sample"))
