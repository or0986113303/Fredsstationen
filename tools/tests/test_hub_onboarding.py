"""Verify the optional inputs to the pinned onboarding command."""
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import hub_preflight as hub


class Onboarding(unittest.TestCase):
    def test_explicit_inventory_and_ledger(self):
        self.assertTrue(hasattr(hub, "onboarding_command"), "Cannot supply batch evidence")
        folder = Path("external hub")
        base = hub.onboarding_command(folder, None, None)
        self.assertEqual(base[-3:], [str(folder / "onboarding.py"), "preflight", str(hub.ROOT)])
        inventory, ledger = Path("local inventory.json"), Path("ledger.json")
        self.assertEqual(hub.onboarding_command(folder, inventory, ledger),
                         base + ["--inventory", str(inventory.resolve()), "--ledger", str(ledger.resolve())])
