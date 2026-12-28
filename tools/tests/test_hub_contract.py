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
        candidate, prior = hub.candidate(text)
        self.assertIn("speckit.git.feature", prior["before_specify"])
        self.assertIn("before_tasks:", candidate)
        for stage in ("plan", "specify"):
            for event, action in (("before", "before"), ("after", "run")):
                self.assertIn(f'  {event}_{stage}:\n    - {{extension: agent-hub, command: '
                              f'"python -B checkpoints.py {action} {stage}", optional: false}}', candidate)
        self.assertEqual(path.read_text(encoding="utf-8"), text)
        with self.assertRaises(ValueError):
            hub.candidate(text + "\n  before_specify:\n")
        with self.assertRaises(ValueError):
            hub.candidate(text.replace("enabled: false", "enabled: true"))
