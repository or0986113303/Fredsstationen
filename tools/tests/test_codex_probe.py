"""Tests of tools/codex_probe.py, the diagnostic Codex hook (research.md R3, R31, R43, R69, R74)."""

from __future__ import annotations

import io
import json
import os
import sys
import tempfile
import unittest
import unittest.mock
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import codex_probe  # noqa: E402

# Non-ASCII samples are built at run time (the repository holds no CJK outside translations/).
NON_ASCII_DIR = "Map" + chr(0xE5) + "r " + chr(0x7E7C) + chr(0x7E8C)
SECRET_VALUE = "value-that-must-never-be-logged"
PROMPT_TEXT = "please read the secret plan"


def patch_text(folder: str) -> str:
    return "\n".join(
        [
            "*** Begin Patch",
            f"*** Add File: {folder}/new file.gd",
            "+extends Node  # body line that must never be logged",
            f"*** Update File: {folder}/old.gd",
            f"*** Move to: {folder}/moved.gd",
            "@@",
            "-var a = 1",
            "+var a = 2",
            f"*** Delete File: {folder}/gone.gd",
            "*** End Patch",
        ]
    )


class ProbeTestCase(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def run_probe(self, event: str, payload: object | str, *extra: str) -> tuple[int, str]:
        stdin = payload if isinstance(payload, str) else json.dumps(payload)
        out = io.StringIO()
        argv = ["--agent", "codex", "--event", event, *extra]
        code = codex_probe.main(argv, root=self.root, stdin=io.StringIO(stdin), stdout=out)
        return code, out.getvalue()

    def records(self) -> list[dict]:
        log = self.root / ".dev" / "hooks" / "codex" / "probe.jsonl"
        return [json.loads(line) for line in log.read_text(encoding="utf-8").splitlines()]

    def all_written(self) -> str:
        texts = []
        for file in self.root.rglob("*"):
            if file.is_file():
                texts.append(file.read_text(encoding="utf-8"))
        return "\n".join(texts)


class RecordTest(ProbeTestCase):
    def test_main_returns_zero_and_records_event_and_variant(self) -> None:
        code, _ = self.run_probe("SessionStart", {"session_id": "s1", "cwd": str(self.root)}, "--variant", "windows")
        self.assertEqual(code, 0)
        record = self.records()[0]
        self.assertEqual(record["event"], "SessionStart")
        self.assertEqual(record["variant"], "windows")
        self.assertEqual(record["stdin"], "json")

    def test_variant_absent_is_recorded_as_none(self) -> None:
        self.run_probe("Stop", {"stop_hook_active": False})
        self.assertIsNone(self.records()[0]["variant"])

    def test_field_names_and_types_without_values(self) -> None:
        payload = {
            "session_id": SECRET_VALUE,
            "turn": 3,
            "stop_hook_active": True,
            "transcript_path": None,
            "tool_input": {"command": ["git", SECRET_VALUE]},
        }
        self.run_probe("PostToolUse", payload)
        fields = self.records()[0]["fields"]
        self.assertEqual(fields["session_id"], "str")
        self.assertEqual(fields["turn"], "int")
        self.assertEqual(fields["stop_hook_active"], "bool")
        self.assertEqual(fields["transcript_path"], "null")
        self.assertEqual(fields["tool_input"], "dict")
        self.assertEqual(fields["tool_input.command"], "list")
        self.assertNotIn(SECRET_VALUE, self.all_written())

    def test_conversation_text_is_never_written(self) -> None:
        self.run_probe("UserPromptSubmit", {"prompt": PROMPT_TEXT})
        self.run_probe("Stop", {"last_assistant_message": PROMPT_TEXT})
        self.assertNotIn(PROMPT_TEXT, self.all_written())
        self.assertNotIn("secret plan", self.all_written())

    def test_patch_headers_are_sanitized(self) -> None:
        folder = f"{self.root}/{NON_ASCII_DIR}".replace("\\", "/")
        self.run_probe("PostToolUse", {"tool_name": "apply_patch", "tool_input": {"command": patch_text(folder)}})
        headers = self.records()[0]["patch_headers"]
        kinds = [header["kind"] for header in headers]
        self.assertEqual(kinds, ["Begin Patch", "Add File", "Update File", "Move to", "Delete File", "End Patch"])
        add = headers[1]
        self.assertEqual(add["path"], "<path1>")
        self.assertTrue(add["shape"]["absolute"])
        self.assertTrue(add["shape"]["spaces"])
        self.assertTrue(add["shape"]["non_ascii"])
        self.assertEqual(add["shape"]["separator"], "/")
        written = self.all_written()
        self.assertNotIn(NON_ASCII_DIR, written)
        self.assertNotIn("new file.gd", written)
        self.assertNotIn("body line", written)
        self.assertNotIn("var a", written)

    def test_relative_patch_path_shape(self) -> None:
        self.run_probe("PostToolUse", {"tool_input": {"command": "*** Add File: scripts\\core\\a.gd"}})
        header = self.records()[0]["patch_headers"][0]
        self.assertFalse(header["shape"]["absolute"])
        self.assertEqual(header["shape"]["separator"], "\\")
        self.assertEqual(header["shape"]["segments"], 3)

    def test_cwd_is_recorded_as_shape_only(self) -> None:
        nested = self.root / NON_ASCII_DIR
        self.run_probe("SessionStart", {"cwd": str(nested)})
        cwd = self.records()[0]["cwd"]
        self.assertEqual(cwd["relation"], "nested")
        self.assertTrue(cwd["spaces"])
        self.assertTrue(cwd["non_ascii"])
        self.assertNotIn(NON_ASCII_DIR, self.all_written())

    def test_shell_hints_are_basenames_only(self) -> None:
        env = {"ComSpec": "C:\\Users\\privateuser\\cmd.exe", "SHELL": "/home/privateuser/bin/bash", "MSYSTEM": "MINGW64"}
        with unittest.mock.patch.dict(os.environ, env, clear=False):
            self.run_probe("SessionStart", {})
        hints = self.records()[0]["shell"]
        self.assertEqual(hints["ComSpec"], "cmd.exe")
        self.assertEqual(hints["SHELL"], "bash")
        self.assertEqual(hints["MSYSTEM"], "MINGW64")
        self.assertNotIn("privateuser", self.all_written())

    def test_malformed_and_empty_stdin(self) -> None:
        code_bad, _ = self.run_probe("Stop", "{not json")
        code_empty, _ = self.run_probe("Stop", "")
        self.assertEqual((code_bad, code_empty), (0, 0))
        self.assertEqual([r["stdin"] for r in self.records()], ["malformed", "empty"])
        self.assertNotIn("not json", self.all_written())

    def test_writes_only_under_dev_hooks_codex(self) -> None:
        for event in ("SessionStart", "UserPromptSubmit", "PostToolUse", "Stop", "SessionEnd"):
            self.run_probe(event, {"cwd": str(self.root)})
        allowed = self.root / ".dev" / "hooks" / "codex"
        files = [p for p in self.root.rglob("*") if p.is_file()]
        self.assertTrue(files)
        for file in files:
            self.assertTrue(file.is_relative_to(allowed), file)


class OutputTest(ProbeTestCase):
    def test_user_prompt_submit_returns_full_envelope_with_marker(self) -> None:
        _, out = self.run_probe("UserPromptSubmit", {"prompt": PROMPT_TEXT})
        envelope = json.loads(out)
        specific = envelope["hookSpecificOutput"]
        self.assertEqual(specific["hookEventName"], "UserPromptSubmit")
        self.assertEqual(specific["additionalContext"], codex_probe.CONTEXT_MARKER)

    def test_other_events_print_nothing(self) -> None:
        for event in ("SessionStart", "PostToolUse", "Stop", "SessionEnd"):
            _, out = self.run_probe(event, {})
            self.assertEqual(out, "", event)


if __name__ == "__main__":
    unittest.main()
