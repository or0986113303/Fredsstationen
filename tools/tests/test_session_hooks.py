"""Tests of tools/session_hooks.py."""

from __future__ import annotations

import io
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import session_hooks  # noqa: E402
from hook_fixtures import CHINESE, ENGLISH, FakeTranscript  # noqa: E402


class SessionHooksTest(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.project = Path(self._tmp.name)
        self.env = mock.patch.dict(os.environ, {"CLAUDE_PROJECT_DIR": str(self.project)})
        self.env.start()
        self.t = FakeTranscript()

    def tearDown(self) -> None:
        self.env.stop()
        self.t.cleanup()
        self._tmp.cleanup()

    def test_end_saves_the_last_messages(self) -> None:
        self.t.user("first request")
        self.t.assistant_text(CHINESE)
        self.t.tool_result()
        self.t.assistant_text(ENGLISH, sidechain=True)
        session_hooks.end(json.dumps({"session_id": "abc", "transcript_path": str(self.t.path), "reason": "exit"}))
        excerpt = (self.project / ".dev" / "session" / "last_session.md").read_text(encoding="utf-8")
        self.assertIn("Session ID: abc", excerpt)
        self.assertIn("Reason: exit", excerpt)
        self.assertIn("[Owner]\nfirst request", excerpt)
        self.assertIn(f"[Claude]\n{CHINESE}", excerpt)
        self.assertNotIn(ENGLISH, excerpt)
        self.assertIn("Last 2 interactions:", excerpt)
        self.assertTrue((self.project / ".dev" / "session" / "history.log").is_file())

    def test_end_truncates_long_messages_and_keeps_the_last_ones(self) -> None:
        for i in range(session_hooks.MAX_MESSAGES + 4):
            self.t.user(f"request {i} " + "x" * (session_hooks.MAX_CHARS + 50))
        messages = session_hooks.read_messages(str(self.t.path))
        self.assertEqual(len(messages), session_hooks.MAX_MESSAGES)
        self.assertTrue(messages[-1][1].endswith("... (truncated)"))
        self.assertTrue(messages[0][1].startswith("request 4 "))

    def test_end_with_invalid_input_still_writes(self) -> None:
        session_hooks.end("not json")
        excerpt = (self.project / ".dev" / "session" / "last_session.md").read_text(encoding="utf-8")
        self.assertIn("(no text messages to extract)", excerpt)

    def test_show_prints_handoff_note_and_excerpt(self) -> None:
        docs = self.project / "docs"
        docs.mkdir()
        lines = [f"line {i}" for i in range(session_hooks.LOG_TAIL_LINES + 10)]
        (docs / "SESSION_LOG.md").write_text("\n".join(lines), encoding="utf-8")
        session = self.project / ".dev" / "session"
        session.mkdir(parents=True)
        (session / "last_session.md").write_text("Ended: earlier\n", encoding="utf-8")
        out = io.StringIO()
        session_hooks.show(self.project, out)
        text = out.getvalue()
        self.assertIn("line 69", text)
        self.assertNotIn("line 9\n", text)
        self.assertIn("Ended: earlier", text)

    def test_show_without_records(self) -> None:
        out = io.StringIO()
        session_hooks.show(self.project, out)
        self.assertIn("No saved interaction excerpt yet", out.getvalue())

    def test_unknown_mode(self) -> None:
        with mock.patch("sys.stderr", new=io.StringIO()):
            self.assertEqual(session_hooks.main(["nope"]), 2)


if __name__ == "__main__":
    unittest.main()
