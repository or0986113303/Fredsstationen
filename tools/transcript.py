"""Reads the assistant's own text blocks from a Claude Code transcript (JSONL).

Ported from fin_chart's tool/transcript.dart for the reply-language hooks in
tools/reply_language.py and the session hooks in tools/session_hooks.py.

The transcript stores each content block of an assistant message as its own line
(`type: "assistant"`), in the order it was written; a text block is written before
the tool call that follows it. Sub-agent lines are marked `isSidechain: true`.
Other line types are ignored.

Unlike the fin_chart version, only text blocks are read: thinking blocks are never
parsed (fin_chart's memory records that code reading them triggered the safety
classifier).
"""

from __future__ import annotations

import json
from dataclasses import dataclass
from typing import Any


@dataclass(frozen=True)
class AssistantBlock:
    """One non-sidechain assistant text block."""

    uuid: str
    text: str


@dataclass(frozen=True)
class TranscriptChunk:
    """Blocks read from a byte offset up to the last complete line."""

    blocks: list[AssistantBlock]
    end_offset: int  # byte offset just after the last complete line that was read


@dataclass(frozen=True)
class _Line:
    json: Any
    end: int


def _complete_lines(path: str, start: int) -> list[_Line] | None:
    """The complete lines of `path` from byte offset `start`; None when unreadable.

    A trailing line without a newline is still being written and is not returned.
    """
    try:
        with open(path, "rb") as handle:
            handle.seek(0, 2)
            length = handle.tell()
            if start >= length:
                return []
            handle.seek(start)
            data = handle.read(length - start)
    except OSError:
        return None
    lines: list[_Line] = []
    line_start = 0
    while True:
        newline = data.find(b"\n", line_start)
        if newline < 0:
            break
        text = data[line_start:newline].decode("utf-8", "replace")
        lines.append(_Line(_decode(text), start + newline + 1))
        line_start = newline + 1
    return lines


def _decode(line: str) -> Any:
    try:
        return json.loads(line)
    except ValueError:
        return None


def _assistant_blocks(entry: Any) -> list[AssistantBlock]:
    """The non-empty text blocks of a non-sidechain assistant line."""
    if not isinstance(entry, dict) or entry.get("type") != "assistant" or entry.get("isSidechain") is True:
        return []
    message = entry.get("message")
    uuid = entry.get("uuid")
    if not isinstance(message, dict) or not isinstance(uuid, str):
        return []
    content = message.get("content")
    if not isinstance(content, list):
        return []
    blocks = []
    for block in content:
        if not isinstance(block, dict) or block.get("type") != "text":
            continue
        value = block.get("text")
        if isinstance(value, str) and value.strip():
            blocks.append(AssistantBlock(uuid=uuid, text=value))
    return blocks


def is_user_prompt(entry: Any) -> bool:
    """Whether `entry` is a prompt typed by the user: a non-meta, non-sidechain user
    line whose content is text, not only tool results."""
    if (
        not isinstance(entry, dict)
        or entry.get("type") != "user"
        or entry.get("isMeta") is True
        or entry.get("isSidechain") is True
    ):
        return False
    message = entry.get("message")
    if not isinstance(message, dict):
        return False
    content = message.get("content")
    if isinstance(content, str):
        return bool(content.strip())
    if not isinstance(content, list):
        return False
    return any(isinstance(block, dict) and block.get("type") != "tool_result" for block in content)


def read_transcript(path: str, start: int = 0) -> TranscriptChunk | None:
    """The text blocks of the transcript at `path` from byte offset `start`;
    None when the file cannot be read."""
    lines = _complete_lines(path, start)
    if lines is None:
        return None
    blocks: list[AssistantBlock] = []
    end = start
    for line in lines:
        blocks.extend(_assistant_blocks(line.json))
        end = line.end
    return TranscriptChunk(blocks=blocks, end_offset=end)


def current_turn_start(path: str) -> int | None:
    """The byte offset where the current turn starts: just after the last real user
    prompt (0 when there is none); None when the file cannot be read."""
    lines = _complete_lines(path, 0)
    if lines is None:
        return None
    start = 0
    for line in lines:
        if is_user_prompt(line.json):
            start = line.end
    return start


def current_turn_texts(path: str) -> list[AssistantBlock] | None:
    """The text blocks of the current turn; None when the file cannot be read."""
    start = current_turn_start(path)
    if start is None:
        return None
    chunk = read_transcript(path, start)
    return None if chunk is None else chunk.blocks
