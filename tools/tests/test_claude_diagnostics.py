"""Exercise Claude failures without starting a reviewer."""
import json
from pathlib import Path
import subprocess
import sys
from types import SimpleNamespace
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import review_call


class ClaudeDiagnostics(unittest.TestCase):
    def failure(self, payload, code=0):
        reply = subprocess.CompletedProcess([], code, json.dumps(payload).encode(), b"private stderr")
        options = SimpleNamespace(reviewer="claude", timeout=10)
        with patch.object(review_call, "executable", return_value="fake"), \
                patch.object(subprocess, "run", return_value=reply) as run, \
                self.assertRaises(ValueError) as caught:
            review_call.review(Path(__file__).resolve().parent, options, "inspect")
        run.assert_called_once()
        message = str(caught.exception)
        self.assertNotIn("private", message)
        return message

    def test_denied_tools(self):
        message = self.failure({"permission_denials": [{"tool_name": "Read", "tool_input": "private"},
                                                       {"tool_name": "Grep"}], "result": "private"})
        self.assertIn("permission denied", message)
        self.assertIn("Read", message)
        self.assertIn("Grep", message)
        self.assertNotIn("execution error", message)

    def test_execution_error(self):
        message = self.failure({"is_error": True, "api_error_status": 429, "result": "private"})
        self.assertIn("execution error", message)
        self.assertIn("429", message)
        self.assertNotIn("permission", message)

    def test_both_on_nonzero_exit(self):
        message = self.failure({"is_error": True, "result": "OAuth session expired private",
                                "permission_denials": [{"tool_name": "private"}]}, 1)
        for field in ("exit 1", "execution error", "OAuth session expired", "permission denied"):
            self.assertIn(field, message)

    def test_invalid_payload(self):
        for payload in ([], {"result": {"private": True}}, {"permission_denials": "private"}):
            self.assertIn("invalid response", self.failure(payload))
