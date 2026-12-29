"""Compatibility tests for the versioned Hub contract without loading a live Hub."""
from pathlib import Path
import sys
import unittest

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import hub_preflight as hub


class Contract(unittest.TestCase):
    def test_fixed_validator_assignments(self):
        self.assertTrue(hasattr(hub, "role_conflicts"), "Cannot detect incompatible native assignments")
        self.assertEqual(hub.role_conflicts(hub.ROLES, hub.ROLES), [])
        proposal = dict(hub.ROLES)
        for key in list(proposal)[:2]:
            proposal[key] = "different"
        self.assertEqual(len(hub.role_conflicts(hub.ROLES, proposal)), 2)
        self.assertTrue(hub.role_conflicts(hub.ROLES, {}))

    def test_candidate_is_isolated_and_retains_git_prerequisite(self):
        self.assertTrue(hasattr(hub, "candidate"), "Missing non-destructive hook migration preview")
        path = TOOLS.parent / ".specify/extensions.yml"
        text = path.read_text(encoding="utf-8")
        self.assertTrue(hasattr(hub, "MIGRATED_HOOKS"), "Missing approved hook fingerprint")
        candidate, prior = hub.candidate(text)
        self.assertEqual(candidate, text)
        self.assertIn("speckit.git.feature", prior["before_specify"])
        self.assertIn("before_tasks:", candidate)
        for stage in ("plan", "specify"):
            for event, action in (("before", "before"), ("after", "run")):
                block = prior[f"{event}_{stage}"]
                self.assertNotIn("agent-hub", block)
                self.assertIn(f'{block}  - {{extension: agent-hub, command: '
                              f'"python -B checkpoints.py {action} {stage}", enabled: true, '
                              'optional: false, priority: 20}', candidate)
        self.assertEqual(path.read_text(encoding="utf-8"), text)
        with self.assertRaises(ValueError):
            hub.candidate(text + "\n  before_specify:\n")
        with self.assertRaises(ValueError):
            hub.candidate(text.replace("enabled: false", "enabled: true"))

    def test_native_pending_cannot_be_hidden_by_static_success(self):
        report = dict(version=hub.PIN, project="sample", roles="MATCH", static=True,
                      code="STATIC_OK", blockers=[], pending=True)
        self.assertTrue(hub.native_issues(report, "sample"))
