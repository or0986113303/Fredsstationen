"""Tests of tools/reply_language.py."""

from __future__ import annotations

import io
import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import reply_language as rl  # noqa: E402
from transcript import has_kana  # noqa: E402
from hook_fixtures import CHINESE, ENGLISH, JAPANESE, SHORT_ENGLISH, TWO_HAN, FakeTranscript  # noqa: E402

R = rl.Reason


class VerdictTest(unittest.TestCase):
    def test_chinese_passes(self) -> None:
        verdict = rl.reply_verdict(CHINESE)
        self.assertEqual(verdict.reason, R.CHINESE)
        self.assertFalse(verdict.send_back)

    def test_english_is_sent_back(self) -> None:
        verdict = rl.reply_verdict(ENGLISH)
        self.assertEqual(verdict.reason, R.ENGLISH)
        self.assertTrue(verdict.send_back)

    def test_short_english_passes(self) -> None:
        self.assertEqual(rl.reply_verdict(SHORT_ENGLISH).reason, R.TOO_SHORT)

    def test_kana_means_japanese_even_with_kanji(self) -> None:
        verdict = rl.reply_verdict(JAPANESE)
        self.assertEqual(verdict.reason, R.JAPANESE)
        self.assertTrue(verdict.send_back)
        self.assertGreater(verdict.kana, 0)

    def test_mostly_english_with_a_few_chinese_words(self) -> None:
        verdict = rl.reply_verdict(f"{ENGLISH} The {TWO_HAN} part is fine.")
        self.assertEqual(verdict.reason, R.MOSTLY_ENGLISH)
        self.assertTrue(verdict.send_back)

    def test_chinese_naming_english_tools_passes(self) -> None:
        text = f"{CHINESE} Godot Engine VS Code GitHub Actions GdUnit4 gdlint {CHINESE}"
        self.assertEqual(rl.reply_verdict(text).reason, R.CHINESE)

    def test_code_paths_urls_and_identifiers_are_ignored(self) -> None:
        text = (
            f"{CHINESE}\n```python\nprint('this whole block is english and ignored by the judge')\n```\n"
            "`some inline code that is english` https://example.com/a/long/english/path "
            "tools/reply_language.py snake_case_name key=value obj.method"
        )
        verdict = rl.reply_verdict(text)
        self.assertEqual(verdict.reason, R.CHINESE)
        self.assertEqual(verdict.latin, 0)

    def test_unclosed_fence_runs_to_the_end(self) -> None:
        self.assertEqual(rl.reply_verdict(f"{CHINESE}\n```\n{ENGLISH}").reason, R.CHINESE)

    def test_link_text_counts_but_target_does_not(self) -> None:
        prose = rl.reply_prose("[label](https://example.com/english/words/here)")
        self.assertEqual(prose, "[label]")

    def test_description_minimum(self) -> None:
        self.assertEqual(rl.reply_verdict("List all files", rl.MIN_DESCRIPTION_LETTERS).reason, R.ENGLISH)
        self.assertEqual(rl.reply_verdict("List all files").reason, R.TOO_SHORT)


class HashAndStateTest(unittest.TestCase):
    def test_hash_ignores_key_order(self) -> None:
        self.assertEqual(rl.input_hash("Bash", {"a": 1, "b": 2}), rl.input_hash("Bash", {"b": 2, "a": 1}))
        self.assertNotEqual(rl.input_hash("Bash", {"a": 1}), rl.input_hash("PowerShell", {"a": 1}))
        self.assertRegex(rl.input_hash("Bash", {}), r"^[0-9a-f]{16}$")

    def test_state_round_trip_and_limit(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            state = rl.HookState(offset=12)
            for i in range(rl.MAX_DENIED + 5):
                state = state.with_denied(f"h{i}")
            rl.save_hook_state(directory, "session-1", state)
            loaded = rl.load_hook_state(directory, "session-1")
            self.assertEqual(loaded.offset, 12)
            self.assertEqual(len(loaded.denied), rl.MAX_DENIED)
            self.assertEqual(loaded.denied[-1], f"h{rl.MAX_DENIED + 4}")

    def test_unsafe_session_id_is_never_a_path(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            rl.save_hook_state(directory, "../escape", rl.HookState(offset=1))
            self.assertEqual(list(Path(directory).iterdir()), [])
            self.assertIsNone(rl.load_hook_state(directory, "../escape").offset)

    def test_invalid_state_is_empty(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            (Path(directory) / "s.json").write_text("[1, 2]", encoding="utf-8")
            self.assertEqual(rl.load_hook_state(directory, "s"), rl.HookState())


class PreToolTest(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.state_dir = self._tmp.name

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def run_hook(self, tool_name: str, tool_input: dict) -> dict | None:
        stdin = json.dumps({"session_id": "s1", "tool_name": tool_name, "tool_input": tool_input})
        output = rl.pre_tool_output(stdin, self.state_dir)
        return None if output is None else json.loads(output)

    def test_english_bash_description_is_denied_once(self) -> None:
        tool_input = {"command": "ls", "description": "List the files in the folder"}
        first = self.run_hook("Bash", tool_input)
        self.assertEqual(first["hookSpecificOutput"]["permissionDecision"], "deny")
        self.assertIn("List the files in the folder", first["hookSpecificOutput"]["permissionDecisionReason"])
        self.assertIsNone(self.run_hook("Bash", tool_input))

    def test_powershell_description_is_checked(self) -> None:
        self.assertIsNotNone(self.run_hook("PowerShell", {"command": "dir", "description": "Show the directory"}))

    def test_chinese_description_passes(self) -> None:
        self.assertIsNone(self.run_hook("Bash", {"command": "ls", "description": CHINESE}))

    def test_japanese_description_names_the_cause(self) -> None:
        result = self.run_hook("Bash", {"command": "ls", "description": JAPANESE})
        self.assertIn("Japanese", result["hookSpecificOutput"]["permissionDecisionReason"])

    def test_english_question_is_denied(self) -> None:
        tool_input = {
            "questions": [
                {
                    "question": "Which option should we use for the save system?",
                    "header": "Saves",
                    "options": [{"label": "JSON", "description": "Plain files that are easy to read"}],
                }
            ]
        }
        result = self.run_hook("AskUserQuestion", tool_input)
        self.assertIn("question", result["hookSpecificOutput"]["permissionDecisionReason"])

    def test_other_tools_and_bad_input_pass(self) -> None:
        self.assertIsNone(self.run_hook("Read", {"description": ENGLISH}))
        self.assertIsNone(rl.pre_tool_output("not json", self.state_dir))
        self.assertIsNone(rl.pre_tool_output(json.dumps({"tool_name": "Bash"}), self.state_dir))


class PostToolTest(unittest.TestCase):
    def setUp(self) -> None:
        self.t = FakeTranscript()
        self._tmp = tempfile.TemporaryDirectory()
        self.state_dir = self._tmp.name

    def tearDown(self) -> None:
        self.t.cleanup()
        self._tmp.cleanup()

    def run_hook(self, tool_name: str = "Bash") -> dict | None:
        stdin = json.dumps({"session_id": "s1", "transcript_path": str(self.t.path), "tool_name": tool_name})
        output = rl.post_tool_output(stdin, self.state_dir)
        return None if output is None else json.loads(output)

    def test_skill_and_file_tools_get_the_language_nudge(self) -> None:
        self.t.user("go")
        self.t.assistant_text(CHINESE)
        for tool in ("Skill", "Write", "Edit"):
            with self.subTest(tool=tool):
                result = self.run_hook(tool)
                self.assertNotIn("decision", result)
                context = result["hookSpecificOutput"]
                self.assertEqual(context["hookEventName"], "PostToolUse")
                self.assertIn("Traditional Chinese", context["additionalContext"])

    def test_other_tools_get_no_nudge(self) -> None:
        self.t.user("go")
        self.t.assistant_text(CHINESE)
        for tool in ("Bash", "Read", "Grep"):
            with self.subTest(tool=tool):
                self.assertIsNone(self.run_hook(tool))

    def test_english_message_is_reported_before_the_nudge(self) -> None:
        self.t.user("go")
        self.t.assistant_text(ENGLISH)
        result = self.run_hook("Write")
        self.assertEqual(result["decision"], "block")
        self.assertIn(ENGLISH[:40], result["reason"])

    def test_nudge_without_a_readable_transcript(self) -> None:
        stdin = json.dumps({"session_id": "s1", "transcript_path": str(self.t.path.with_name("none.jsonl")),
                            "tool_name": "Skill"})
        result = json.loads(rl.post_tool_output(stdin, self.state_dir))
        self.assertIn("Traditional Chinese", result["hookSpecificOutput"]["additionalContext"])

    def test_english_message_between_tool_calls_is_reported_once(self) -> None:
        self.t.user("go")
        self.t.assistant_text(ENGLISH)
        result = self.run_hook()
        self.assertEqual(result["decision"], "block")
        self.assertIn(ENGLISH[:40], result["reason"])
        self.assertIsNone(self.run_hook())

    def test_chinese_messages_pass(self) -> None:
        self.t.user("go")
        self.t.assistant_text(CHINESE)
        self.assertIsNone(self.run_hook())

    def test_first_run_judges_the_current_turn_only(self) -> None:
        self.t.user("old")
        self.t.assistant_text(ENGLISH)
        self.t.user("new")
        self.t.assistant_text(CHINESE)
        self.assertIsNone(self.run_hook())

    def test_shorter_transcript_resets_the_offset(self) -> None:
        rl.save_hook_state(self.state_dir, "s1", rl.HookState(offset=10_000_000))
        self.t.user("go")
        self.t.assistant_text(ENGLISH)
        self.assertIsNotNone(self.run_hook())

    def test_sidechain_is_not_checked(self) -> None:
        self.t.user("go")
        self.t.assistant_text(ENGLISH, sidechain=True)
        self.assertIsNone(self.run_hook())

    def test_missing_transcript_passes(self) -> None:
        stdin = json.dumps({"session_id": "s1", "transcript_path": str(self.t.path.with_name("none.jsonl"))})
        self.assertIsNone(rl.post_tool_output(stdin, self.state_dir))

    def test_japanese_thinking_is_counted_once_and_never_quoted(self) -> None:
        self.t.user("go")
        self.t.assistant_thinking(JAPANESE)
        self.t.assistant_thinking(JAPANESE)
        self.t.assistant_text(CHINESE)
        result = self.run_hook()
        self.assertEqual(result["decision"], "block")
        self.assertIn("2 thinking block(s)", result["reason"])
        self.assertNotIn(JAPANESE, result["reason"])
        self.assertFalse(has_kana(result["reason"]))
        self.assertIsNone(self.run_hook())

    def test_chinese_and_english_thinking_pass(self) -> None:
        self.t.user("go")
        self.t.assistant_thinking(CHINESE)
        self.t.assistant_thinking(ENGLISH)
        self.t.assistant_text(CHINESE)
        self.assertIsNone(self.run_hook())

    def test_english_message_and_japanese_thinking_are_reported_together(self) -> None:
        self.t.user("go")
        self.t.assistant_thinking(JAPANESE)
        self.t.assistant_text(ENGLISH)
        reason = self.run_hook()["reason"]
        self.assertIn(ENGLISH[:40], reason)
        self.assertIn("1 thinking block(s)", reason)
        self.assertNotIn(JAPANESE, reason)

    def test_sidechain_thinking_is_not_checked(self) -> None:
        self.t.user("go")
        self.t.assistant_thinking(JAPANESE, sidechain=True)
        self.assertIsNone(self.run_hook())


class StopTest(unittest.TestCase):
    def setUp(self) -> None:
        self.t = FakeTranscript()

    def tearDown(self) -> None:
        self.t.cleanup()

    def stop(self, final: str, active: bool = False, transcript: bool = True) -> dict | None:
        data = {"last_assistant_message": final, "stop_hook_active": active}
        if transcript:
            data["transcript_path"] = str(self.t.path)
        output = rl.stop_hook_output(json.dumps(data))
        return None if output is None else json.loads(output)

    def test_chinese_turn_passes(self) -> None:
        self.t.user("go")
        self.t.assistant_text(CHINESE)
        self.assertIsNone(self.stop(CHINESE))

    def test_english_final_reply_is_sent_back(self) -> None:
        self.t.user("go")
        self.t.assistant_text(ENGLISH)
        result = self.stop(ENGLISH)
        self.assertEqual(result["reason"], rl.SEND_BACK_REASON)

    def test_japanese_final_reply_names_japanese(self) -> None:
        self.t.user("go")
        self.t.assistant_text(JAPANESE)
        self.assertIn("Japanese", self.stop(JAPANESE)["reason"])

    def test_earlier_english_message_in_turn_is_quoted(self) -> None:
        self.t.user("go")
        self.t.assistant_text(ENGLISH)
        self.t.tool_result()
        self.t.assistant_text(CHINESE)
        result = self.stop(CHINESE)
        self.assertIn("Some of your messages in this turn", result["reason"])
        self.assertIn(ENGLISH[:40], result["reason"])

    def test_already_sent_back_passes(self) -> None:
        self.t.user("go")
        self.t.assistant_text(ENGLISH)
        self.assertIsNone(self.stop(ENGLISH, active=True))

    def test_without_transcript_judges_final_reply(self) -> None:
        self.assertIsNotNone(self.stop(ENGLISH, transcript=False))
        self.assertIsNone(self.stop(CHINESE, transcript=False))

    def test_japanese_thinking_in_turn_is_sent_back_without_quotes(self) -> None:
        self.t.user("go")
        self.t.assistant_thinking(JAPANESE)
        self.t.assistant_text(CHINESE)
        reason = self.stop(CHINESE)["reason"]
        self.assertIn("1 thinking block(s)", reason)
        self.assertNotIn(JAPANESE, reason)
        self.assertFalse(has_kana(reason))

    def test_japanese_thinking_in_an_earlier_turn_passes(self) -> None:
        self.t.user("old")
        self.t.assistant_thinking(JAPANESE)
        self.t.user("new")
        self.t.assistant_text(CHINESE)
        self.assertIsNone(self.stop(CHINESE))

    def test_english_reply_and_japanese_thinking_are_sent_back_together(self) -> None:
        self.t.user("go")
        self.t.assistant_thinking(JAPANESE)
        self.t.assistant_text(ENGLISH)
        reason = self.stop(ENGLISH)["reason"]
        self.assertIn(rl.SEND_BACK_REASON, reason)
        self.assertIn("1 thinking block(s)", reason)

    def test_invalid_input_passes(self) -> None:
        self.assertIsNone(rl.stop_hook_output("not json"))
        self.assertIsNone(rl.stop_hook_output("[]"))


class CommandLineTest(unittest.TestCase):
    def run_cli(self, args: list[str], stdin: str = "") -> tuple[int, str, str]:
        out, err = io.StringIO(), io.StringIO()
        code = rl.run(args, stdin, out, err, state_dir=tempfile.gettempdir())
        return code, out.getvalue(), err.getvalue()

    def test_file_mode(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            chinese = Path(directory) / "zh.txt"
            chinese.write_text(CHINESE, encoding="utf-8")
            english = Path(directory) / "en.txt"
            english.write_text(ENGLISH, encoding="utf-8")
            code, out, _ = self.run_cli(["--file", str(chinese)])
            self.assertEqual((code, out.split(" ")[0]), (0, "pass"))
            code, out, _ = self.run_cli(["--file", str(english)])
            self.assertEqual(code, 1)
            self.assertTrue(out.startswith("send back (english)"))
            code, _, _ = self.run_cli(["--file", str(english), "--min", "500"])
            self.assertEqual(code, 0)

    def test_usage_and_missing_file(self) -> None:
        self.assertEqual(self.run_cli(["--bogus"])[0], 2)
        self.assertEqual(self.run_cli(["--file", "x", "--min", "-1"])[0], 2)
        self.assertEqual(self.run_cli(["--file", str(Path(tempfile.gettempdir()) / "no-such-file.txt")])[0], 2)
        self.assertEqual(self.run_cli(["--calibrate"])[0], 2)

    def test_prompt_reminder(self) -> None:
        code, out, _ = self.run_cli(["--hook", "prompt"])
        self.assertEqual(code, 0)
        self.assertIn("Traditional Chinese", out)

    def test_calibrate_prints_counts_and_ids_only(self) -> None:
        t = FakeTranscript()
        try:
            t.user("go")
            t.assistant_text(CHINESE)
            t.assistant_text(f"{ENGLISH} The {TWO_HAN} part is fine.")
            t.assistant_tool_use("Bash", {"command": "ls", "description": "List the files here"})
            code, out, _ = self.run_cli(["--calibrate", str(t.path)])
        finally:
            t.cleanup()
        self.assertEqual(code, 0)
        self.assertIn("text: chinese=1 tooShort=0 english=0 japanese=0 mostlyEnglish=1", out)
        self.assertIn("description: chinese=0 tooShort=0 english=1", out)
        self.assertIn("text mostlyEnglish session.jsonl uuid-3", out)
        self.assertNotIn("part is fine", out)


if __name__ == "__main__":
    unittest.main()
