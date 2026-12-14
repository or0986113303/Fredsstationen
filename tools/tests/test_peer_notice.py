"""Local notification delivery through both existing prompt hooks."""
import io
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import codex_probe
import peer_notice
import reply_language


class PeerNoticeTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        patcher = patch.dict(os.environ, FRED_HANDOFF="", FRED_BRIDGE_CHILD="")
        patcher.start()
        self.addCleanup(patcher.stop)

    def prompt(self, agent, session="one"):
        payload = json.dumps({"session_id": session, "prompt": "private prompt"})
        output = io.StringIO()
        if agent == "claude":
            with patch.object(peer_notice, "ROOT", self.root):
                reply_language.run(["--hook", "prompt"], payload, output, io.StringIO())
            self.assertIn("Traditional Chinese", output.getvalue())
            return output.getvalue()
        codex_probe.main(["--event", "UserPromptSubmit"], root=self.root,
                         stdin=io.StringIO(payload), stdout=output)
        context = json.loads(output.getvalue())["hookSpecificOutput"]["additionalContext"]
        self.assertIn(codex_probe.CONTEXT_MARKER, context)
        return context

    def test_bidirectional(self):
        for agent in ("claude", "codex"):
            code = peer_notice.send(self.root, agent, "Review complete")
            self.assertIn(code, self.prompt(agent))
            self.assertNotIn(code, self.prompt(agent))
            self.assertIn(code, self.prompt(agent, "two"))
            other = "claude" if agent == "codex" else "codex"
            self.assertNotIn(code, self.prompt(other))
            self.assertIn(peer_notice.send(self.root, agent, "Next"), self.prompt(agent))
        for path in self.root.rglob("*"):
            if path.is_file():
                self.assertNotIn("private prompt", path.read_text())

    def test_background_and_bad_input(self):
        code = peer_notice.send(self.root, "claude", "Ready")
        with patch.dict(os.environ, FRED_HANDOFF="review"):
            self.assertNotIn(code, self.prompt("claude"))
        self.assertIn(code, self.prompt("claude"))
        (self.root / ".dev/handoff/claude.json").write_text("{")
        self.assertNotIn(code, self.prompt("claude"))
