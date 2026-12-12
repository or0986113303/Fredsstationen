"""Shared fixtures for the hook tests: sample texts and fake transcripts.

CJK samples are written as escapes: repository files are English-only (constitution 3.1).
"""

from __future__ import annotations

import json
import tempfile
from pathlib import Path
from typing import Any

# "This is a Chinese reply, the tests passed."
CHINESE = "這是中文回覆，測試都通過了。"
# "Chinese"
TWO_HAN = "中文"
# Japanese with kanji and kana: "The real device test passed."
JAPANESE = "実機テストは通過しました。"
ENGLISH = "The tests passed and the build is ready for the next step of the plan."
SHORT_ENGLISH = "Done here."


class FakeTranscript:
    """A JSONL transcript in a temporary directory."""

    def __init__(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.path = Path(self._tmp.name) / "session.jsonl"
        self.path.write_text("", encoding="utf-8")
        self._count = 0

    def cleanup(self) -> None:
        self._tmp.cleanup()

    def _append(self, entry: dict[str, Any], newline: bool = True) -> None:
        with open(self.path, "a", encoding="utf-8") as handle:
            handle.write(json.dumps(entry, ensure_ascii=False) + ("\n" if newline else ""))

    def _uuid(self) -> str:
        self._count += 1
        return f"uuid-{self._count}"

    def user(self, text: str) -> None:
        self._append({"type": "user", "uuid": self._uuid(), "message": {"role": "user", "content": text}})

    def tool_result(self) -> None:
        self._append(
            {
                "type": "user",
                "uuid": self._uuid(),
                "message": {"role": "user", "content": [{"type": "tool_result", "content": "ok"}]},
            }
        )

    def assistant_text(self, text: str, sidechain: bool = False, newline: bool = True) -> None:
        self._append(
            {
                "type": "assistant",
                "uuid": self._uuid(),
                "isSidechain": sidechain,
                "message": {"role": "assistant", "content": [{"type": "text", "text": text}]},
            },
            newline,
        )

    def assistant_tool_use(self, name: str, tool_input: dict[str, Any]) -> None:
        self._append(
            {
                "type": "assistant",
                "uuid": self._uuid(),
                "message": {
                    "role": "assistant",
                    "content": [{"type": "tool_use", "id": f"tool-{self._count}", "name": name, "input": tool_input}],
                },
            }
        )

    def assistant_other_block(self, block_type: str) -> None:
        """A non-text block (for example thinking), which the readers must skip."""
        self._append(
            {
                "type": "assistant",
                "uuid": self._uuid(),
                "message": {"role": "assistant", "content": [{"type": block_type, block_type: ENGLISH}]},
            }
        )
