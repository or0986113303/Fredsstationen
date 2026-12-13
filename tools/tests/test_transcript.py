"""Tests of tools/transcript.py."""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import transcript  # noqa: E402
from hook_fixtures import CHINESE, ENGLISH, JAPANESE, FakeTranscript  # noqa: E402


class TranscriptTest(unittest.TestCase):
    def setUp(self) -> None:
        self.t = FakeTranscript()
        self.path = str(self.t.path)

    def tearDown(self) -> None:
        self.t.cleanup()

    def test_reads_text_blocks_in_order(self) -> None:
        self.t.user("go")
        self.t.assistant_text(CHINESE)
        self.t.assistant_text(ENGLISH)
        chunk = transcript.read_transcript(self.path)
        self.assertEqual([b.text for b in chunk.blocks], [CHINESE, ENGLISH])
        self.assertEqual(chunk.end_offset, self.t.path.stat().st_size)

    def test_skips_sidechain_and_non_text_blocks(self) -> None:
        self.t.assistant_text(ENGLISH, sidechain=True)
        self.t.assistant_other_block("thinking")
        self.t.assistant_tool_use("Bash", {"command": "ls"})
        self.assertEqual(transcript.read_transcript(self.path).blocks, [])

    def test_trailing_partial_line_is_not_consumed(self) -> None:
        self.t.assistant_text(CHINESE)
        size = self.t.path.stat().st_size
        self.t.assistant_text(ENGLISH, newline=False)
        chunk = transcript.read_transcript(self.path)
        self.assertEqual([b.text for b in chunk.blocks], [CHINESE])
        self.assertEqual(chunk.end_offset, size)

    def test_reads_from_offset(self) -> None:
        self.t.assistant_text(CHINESE)
        offset = self.t.path.stat().st_size
        self.t.assistant_text(ENGLISH)
        self.assertEqual([b.text for b in transcript.read_transcript(self.path, offset).blocks], [ENGLISH])
        self.assertEqual(transcript.read_transcript(self.path, offset + 10_000).blocks, [])

    def test_current_turn_starts_after_last_real_prompt(self) -> None:
        self.t.user("first")
        self.t.assistant_text(ENGLISH)
        self.t.user("second")
        start = self.t.path.stat().st_size
        self.t.assistant_text(CHINESE)
        self.t.tool_result()  # a tool result is not a prompt
        self.t.assistant_text(CHINESE)
        self.assertEqual(transcript.current_turn_start(self.path), start)
        self.assertEqual([b.text for b in transcript.current_turn_texts(self.path)], [CHINESE, CHINESE])

    def test_no_prompt_means_turn_starts_at_zero(self) -> None:
        self.t.assistant_text(ENGLISH)
        self.assertEqual(transcript.current_turn_start(self.path), 0)

    def test_invalid_lines_are_skipped(self) -> None:
        with open(self.path, "a", encoding="utf-8") as handle:
            handle.write("not json\n")
        self.t.assistant_text(CHINESE)
        self.assertEqual(len(transcript.read_transcript(self.path).blocks), 1)

    def test_thinking_with_kana_is_counted_but_never_returned(self) -> None:
        self.t.assistant_thinking(JAPANESE)
        self.t.assistant_thinking(CHINESE)
        self.t.assistant_thinking(ENGLISH)
        self.t.assistant_thinking(JAPANESE, sidechain=True)
        chunk = transcript.read_transcript(self.path)
        self.assertEqual(chunk.japanese_thinking, 1)
        self.assertEqual(chunk.blocks, [])

    def test_current_turn_japanese_thinking(self) -> None:
        self.t.user("first")
        self.t.assistant_thinking(JAPANESE)
        self.t.user("second")
        self.assertEqual(transcript.current_turn_japanese_thinking(self.path), 0)
        self.t.assistant_thinking(JAPANESE)
        self.t.tool_result()
        self.t.assistant_thinking(JAPANESE)
        self.assertEqual(transcript.current_turn_japanese_thinking(self.path), 2)

    def test_missing_file(self) -> None:
        missing = str(self.t.path.with_name("missing.jsonl"))
        self.assertIsNone(transcript.read_transcript(missing))
        self.assertIsNone(transcript.current_turn_start(missing))
        self.assertIsNone(transcript.current_turn_texts(missing))
        self.assertIsNone(transcript.current_turn_japanese_thinking(missing))


if __name__ == "__main__":
    unittest.main()
