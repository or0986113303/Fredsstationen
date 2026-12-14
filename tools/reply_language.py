"""Decides whether the assistant's texts to the owner are Traditional Chinese, for the
Claude Code language hooks configured in .claude/settings.json.

Ported from fin_chart's tool/reply_language.dart (rules of its features 004, 006 and
016). Differences: thinking blocks are never read; the pre-tool check also covers the
PowerShell tool's description; a `--hook prompt` mode prints the per-turn reminder.

Usage:
  py -3.15 tools/reply_language.py                 Stop hook: judges the texts of the turn
                                                   (transcript) or the final reply; prints a
                                                   block decision or nothing.
  py -3.15 tools/reply_language.py --hook prompt   UserPromptSubmit: prints the reminder.
  py -3.15 tools/reply_language.py --hook pre-tool PreToolUse: denies an English question or
                                                   command description once.
  py -3.15 tools/reply_language.py --hook post-tool
                                                   PostToolUse: reports English text written
                                                   since the last step; otherwise, after Skill,
                                                   Write, Edit or NotebookEdit, adds a one-line
                                                   language nudge to Claude's context. Hook
                                                   modes exit 0.
  py -3.15 tools/reply_language.py --file <path> [--min <letters>]
                                                   judges the file content as a reply; exit 0
                                                   pass, 1 send back, 2 usage or I/O error.
  py -3.15 tools/reply_language.py --calibrate <transcript.jsonl>...
                                                   counts per kind and reason, and the ids of
                                                   send-backs of texts with Han; never text.
"""

from __future__ import annotations

import enum
import json
import os
import re
import sys
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, TextIO

sys.path.insert(0, str(Path(__file__).resolve().parent))

from transcript import (  # noqa: E402
    KANA_RANGES,
    AssistantBlock,
    current_turn_japanese_thinking,
    current_turn_start,
    current_turn_texts,
    read_transcript,
)

# Minimum number of ASCII letters in the prose before a reply without Han ideographs is judged.
MIN_LATIN_LETTERS = 30

# Minimum number of ASCII letters for a one-line command description.
MIN_DESCRIPTION_LETTERS = 10

# Code point ranges that count as Chinese: Han ideographs only, without punctuation or
# full-width forms.
HAN_RANGES = ((0x3400, 0x4DBF), (0x4E00, 0x9FFF), (0xF900, 0xFAFF))

# English function words: prose with Han ideographs that uses several of them reads as
# English sentences, not as Chinese naming English tools.
ENGLISH_FUNCTION_WORDS = frozenset(
    """a all also an and are as at be been but by can could did do does for from had has have
    he here how i if in into is it its next no not now of on or she should so than that the
    then there these they this those to was we were what when which who why will with would
    you""".split()
)

# Prose with Han ideographs is mostly English when its Latin letters are at least this many
# times its Han ideographs, and it has at least this many function words.
MOSTLY_ENGLISH_RATIO = 5
MOSTLY_ENGLISH_MIN_WORDS = 3

# How many denied tool inputs the hook state remembers.
MAX_DENIED = 50

# Longest quoted passage in a reason, and how many passages the reasons quote.
MAX_PASSAGE_LENGTH = 120
MAX_STEP_PASSAGES = 3
MAX_TURN_PASSAGES = 5

# Tools after which replies drifted into English (a skill's English instructions, a run of English file
# writes): the post-tool hook adds a one-line nudge to Claude's context after them, before the next message.
NUDGE_TOOLS = frozenset({"Skill", "Write", "Edit", "NotebookEdit"})

NUDGE = (
    "Language check (CLAUDE.md \"Response Language\"): the next message to the owner, including a short "
    "message before the next tool call, is written in Traditional Chinese, even right after English files "
    "or skill instructions."
)

PROMPT_REMINDER = (
    'Reminder (CLAUDE.md "Response Language"): reply to the owner in Traditional Chinese, including '
    "short messages between tool calls; keep code, commands, paths and identifiers as they are; "
    "everything written to files stays English."
)

_REWRITE_REPLY = (
    "CLAUDE.md requires every reply to the user in Traditional Chinese. Rewrite the same reply in "
    "Traditional Chinese now, keeping code, commands, paths and identifiers as they are; do not "
    "repeat tool calls."
)

SEND_BACK_REASON = f"The final reply has no Traditional Chinese prose. {_REWRITE_REPLY}"

ASK_USER_QUESTION_REASON = (
    "The question is not in Traditional Chinese. CLAUDE.md requires every question to the user in "
    "Traditional Chinese, including the header, the option labels and descriptions. Ask the same "
    "question again in Traditional Chinese now, keeping code, commands, paths and identifiers as "
    "they are."
)

# Tools whose `description` is shown to the owner.
DESCRIBED_TOOLS = ("Bash", "PowerShell")


class Reason(enum.Enum):
    CHINESE = "chinese"
    TOO_SHORT = "tooShort"
    ENGLISH = "english"
    JAPANESE = "japanese"
    MOSTLY_ENGLISH = "mostlyEnglish"
    ALREADY_SENT_BACK = "alreadySentBack"
    UNREADABLE = "unreadable"


SEND_BACK_REASONS = (Reason.ENGLISH, Reason.JAPANESE, Reason.MOSTLY_ENGLISH)


@dataclass(frozen=True)
class Verdict:
    reason: Reason
    han: int = 0
    latin: int = 0
    kana: int = 0
    function_words: int = 0

    @property
    def send_back(self) -> bool:
        return self.reason in SEND_BACK_REASONS


def final_reply_reason(reason: Reason) -> str:
    if reason is Reason.JAPANESE:
        return f"The final reply is in Japanese (it contains kana). {_REWRITE_REPLY}"
    if reason is Reason.MOSTLY_ENGLISH:
        return f"The final reply is mostly English with only a few Chinese words. {_REWRITE_REPLY}"
    return SEND_BACK_REASON


def _cause_sentence(reason: Reason) -> str:
    if reason is Reason.JAPANESE:
        return "It is in Japanese (it contains kana). "
    if reason is Reason.MOSTLY_ENGLISH:
        return "It is mostly English with only a few Chinese words. "
    return ""


def _passage_prefix(reason: Reason) -> str:
    if reason is Reason.JAPANESE:
        return "[Japanese] "
    if reason is Reason.MOSTLY_ENGLISH:
        return "[mostly English] "
    return ""


# --- Prose extraction -------------------------------------------------------------------

_FENCE = re.compile(r"^\s*(`{3,}|~{3,})")
_INLINE_CODE = re.compile(r"(`+)(.+?)\1")
_LINK_TARGET = re.compile(r"\]\([^)]*\)")
_URL = re.compile(r"[A-Za-z][A-Za-z0-9+.-]*://\S+")
_WHITESPACE = re.compile(r"\s+")
_DOTTED_WORD = re.compile(r"\w\.\w", re.ASCII)
_ASCII_WORD = re.compile(r"[A-Za-z]+")


def _without_fenced_blocks(text: str) -> str:
    """Removes fenced code blocks; an unclosed fence runs to the end."""
    kept = []
    open_fence: str | None = None
    for line in text.split("\n"):
        match = _FENCE.match(line)
        if open_fence is None:
            if match:
                open_fence = match.group(1)
            else:
                kept.append(line)
        elif match and match.group(1)[0] == open_fence[0] and len(match.group(1)) >= len(open_fence):
            open_fence = None
    return "\n".join(kept)


def _looks_like_code(token: str) -> bool:
    """Paths, file names and identifiers."""
    return (
        "/" in token
        or "\\" in token
        or "_" in token
        or "=" in token
        or "@" in token
        or "::" in token
        or bool(_DOTTED_WORD.search(token))
    )


def reply_prose(reply: str) -> str:
    """The reply without code blocks, inline code, link targets, URLs and path-like or
    identifier-like tokens."""
    text = _without_fenced_blocks(reply)
    text = _INLINE_CODE.sub(" ", text)
    text = _LINK_TARGET.sub("]", text)
    text = _URL.sub(" ", text)
    return " ".join(token for token in _WHITESPACE.split(text) if token and not _looks_like_code(token))


def _in_ranges(code_point: int, ranges: tuple[tuple[int, int], ...]) -> bool:
    return any(low <= code_point <= high for low, high in ranges)


def reply_verdict(reply: str, min_latin: int = MIN_LATIN_LETTERS) -> Verdict:
    """Judges `reply` as prose; English needs at least `min_latin` letters."""
    han = latin = kana = 0
    prose = reply_prose(reply)
    for char in prose:
        code_point = ord(char)
        if _in_ranges(code_point, HAN_RANGES):
            han += 1
        elif _in_ranges(code_point, KANA_RANGES):
            kana += 1
        elif "A" <= char <= "Z" or "a" <= char <= "z":
            latin += 1
    words = sum(1 for match in _ASCII_WORD.finditer(prose) if match.group(0).lower() in ENGLISH_FUNCTION_WORDS)
    # Rules in order: kana first; then mostly English prose told apart from Chinese.
    if kana > 0:
        reason = Reason.JAPANESE
    elif han > 0:
        mostly_english = (
            latin >= min_latin and latin >= MOSTLY_ENGLISH_RATIO * han and words >= MOSTLY_ENGLISH_MIN_WORDS
        )
        reason = Reason.MOSTLY_ENGLISH if mostly_english else Reason.CHINESE
    elif latin < min_latin:
        reason = Reason.TOO_SHORT
    else:
        reason = Reason.ENGLISH
    return Verdict(reason, han=han, latin=latin, kana=kana, function_words=words)


# --- Hook state -------------------------------------------------------------------------

_SESSION_ID = re.compile(r"^[A-Za-z0-9_-]+$")


@dataclass(frozen=True)
class HookState:
    """What the language hooks remember per session in `.dev/hooks/<session_id>.json`."""

    offset: int | None = None  # transcript bytes already judged; None = reset rule applies
    denied: tuple[str, ...] = field(default_factory=tuple)  # hashes of inputs denied once

    def with_denied(self, digest: str) -> HookState:
        return HookState(self.offset, (*self.denied, digest)[-MAX_DENIED:])

    def with_offset(self, offset: int) -> HookState:
        return HookState(offset, self.denied)


def _state_file(state_dir: str, session_id: str) -> Path | None:
    return Path(state_dir) / f"{session_id}.json" if _SESSION_ID.match(session_id) else None


def load_hook_state(state_dir: str, session_id: str) -> HookState:
    try:
        file = _state_file(state_dir, session_id)
        if file is None or not file.exists():
            return HookState()
        data = json.loads(file.read_text(encoding="utf-8"))
        if not isinstance(data, dict):
            return HookState()
        offset = data.get("offset")
        denied = data.get("denied")
        return HookState(
            offset if isinstance(offset, int) and not isinstance(offset, bool) and offset >= 0 else None,
            tuple(d for d in denied if isinstance(d, str)) if isinstance(denied, list) else (),
        )
    except Exception:  # noqa: BLE001 - an unreadable state is an empty one
        return HookState()


def save_hook_state(state_dir: str, session_id: str, state: HookState) -> None:
    try:
        file = _state_file(state_dir, session_id)
        if file is None:
            return
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(json.dumps({"offset": state.offset, "denied": list(state.denied)}), encoding="utf-8")
    except Exception:  # noqa: BLE001 - a state that cannot be written only means a text is judged again
        pass


def input_hash(tool_name: str, tool_input: Any) -> str:
    """64-bit FNV-1a (hex) of the tool name and the canonical JSON of the input."""
    canonical = json.dumps(tool_input, sort_keys=True, ensure_ascii=False, separators=(",", ":"))
    value = 0xCBF29CE484222325
    for byte in f"{tool_name}\n{canonical}".encode("utf-8"):
        value ^= byte
        value = (value * 0x100000001B3) & 0xFFFFFFFFFFFFFFFF
    return f"{value:016x}"


def default_state_dir() -> str:
    """`FREDS_HOOK_STATE_DIR` (tests), else `<project>/.dev/hooks`."""
    override = os.environ.get("FREDS_HOOK_STATE_DIR")
    if override:
        return override
    project = os.environ.get("CLAUDE_PROJECT_DIR") or str(Path(__file__).resolve().parents[1])
    return str(Path(project) / ".dev" / "hooks")


# --- Reasons ----------------------------------------------------------------------------


def description_reason(description: str, reason: Reason = Reason.ENGLISH) -> str:
    return (
        f'The command description "{description}" is not in Traditional Chinese. '
        f"{_cause_sentence(reason)}"
        "Run the same command again with the description in Traditional Chinese, keeping code, "
        "commands, paths and identifiers as they are."
    )


def question_reason(reason: Reason) -> str:
    return ASK_USER_QUESTION_REASON.replace(
        "Traditional Chinese. ", f"Traditional Chinese. {_cause_sentence(reason)}", 1
    )


def quote_passage(text: str) -> str:
    flat = re.sub(r"\r?\n", " ", text.strip())
    return flat[:MAX_PASSAGE_LENGTH] + "…" if len(flat) > MAX_PASSAGE_LENGTH else flat


def _quoted(passages: list[str]) -> str:
    return " / ".join(f'"{p}"' for p in passages)


def _prefixed(text: str) -> str:
    return _passage_prefix(reply_verdict(text).reason) + quote_passage(text)


def step_reason(blocks: list[AssistantBlock]) -> str:
    shown = [_prefixed(block.text) for block in blocks[:MAX_STEP_PASSAGES]]
    return (
        f"These messages to the user were not in Traditional Chinese: {_quoted(shown)}. CLAUDE.md "
        "requires every message to the user, including messages between tool calls, in Traditional "
        "Chinese. Write your next messages in Traditional Chinese, keeping code, commands, paths and "
        "identifiers as they are."
    )


def thinking_sentence(count: int) -> str:
    """The sentence for thinking blocks with kana: a count only, never their text."""
    return (
        f"{count} thinking block(s) contained kana (Japanese). CLAUDE.md requires visible thinking in "
        "Traditional Chinese as well; write your next thinking in Traditional Chinese."
    )


def thinking_turn_reason(count: int) -> str:
    return (
        thinking_sentence(count) + " Reply once more with one short sentence in Traditional Chinese "
        "that you noticed it; do not repeat tool calls."
    )


def turn_reason(texts: list[str]) -> str:
    shown = [_prefixed(text) for text in texts[:MAX_TURN_PASSAGES]]
    return (
        f"Some of your messages in this turn were not in Traditional Chinese: {_quoted(shown)}. "
        "CLAUDE.md requires every message to the user in Traditional Chinese. Reply once more in "
        "Traditional Chinese: restate briefly what those messages said, keeping code, commands, "
        "paths and identifiers as they are; do not repeat tool calls."
    )


# --- Hook modes -------------------------------------------------------------------------


def question_text(tool_input: dict[str, Any]) -> str | None:
    """The texts of an AskUserQuestion input (question, header, option labels and
    descriptions) joined by newlines; None when there are none."""
    questions = tool_input.get("questions")
    if not isinstance(questions, list):
        return None
    texts: list[str] = []
    for question in questions:
        if not isinstance(question, dict):
            continue
        texts.extend(v for v in (question.get("question"), question.get("header")) if isinstance(v, str))
        options = question.get("options")
        if not isinstance(options, list):
            continue
        for option in options:
            if isinstance(option, dict):
                texts.extend(v for v in (option.get("label"), option.get("description")) if isinstance(v, str))
    return "\n".join(texts) if texts else None


def _deny_reason(tool_name: str, tool_input: dict[str, Any]) -> str | None:
    if tool_name == "AskUserQuestion":
        text = question_text(tool_input)
        if text is None:
            return None
        verdict = reply_verdict(text)
        return question_reason(verdict.reason) if verdict.send_back else None
    if tool_name in DESCRIBED_TOOLS:
        description = tool_input.get("description")
        if not isinstance(description, str) or not description.strip():
            return None
        verdict = reply_verdict(description, MIN_DESCRIPTION_LETTERS)
        return description_reason(description, verdict.reason) if verdict.send_back else None
    return None


def pre_tool_output(stdin: str, state_dir: str) -> str | None:
    """The PreToolUse deny JSON, or None to let the tool run. Never raises."""
    try:
        data = json.loads(stdin)
        if not isinstance(data, dict):
            return None
        session_id, tool_name, tool_input = data.get("session_id"), data.get("tool_name"), data.get("tool_input")
        if not isinstance(session_id, str) or not isinstance(tool_name, str) or not isinstance(tool_input, dict):
            return None
        reason = _deny_reason(tool_name, tool_input)
        if reason is None:
            return None
        digest = input_hash(tool_name, tool_input)
        state = load_hook_state(state_dir, session_id)
        if digest in state.denied:
            return None
        save_hook_state(state_dir, session_id, state.with_denied(digest))
        return json.dumps(
            {
                "hookSpecificOutput": {
                    "hookEventName": "PreToolUse",
                    "permissionDecision": "deny",
                    "permissionDecisionReason": reason,
                }
            },
            ensure_ascii=False,
        )
    except Exception:  # noqa: BLE001 - the hook never blocks on its own failure
        return None


def nudge_output(tool_name: Any) -> str | None:
    """The PostToolUse JSON that adds the language nudge to Claude's context after a tool of
    NUDGE_TOOLS (no decision, nothing blocked), or None for other tools."""
    if tool_name not in NUDGE_TOOLS:
        return None
    return json.dumps(
        {"hookSpecificOutput": {"hookEventName": "PostToolUse", "additionalContext": NUDGE}}, ensure_ascii=False
    )


def post_tool_output(stdin: str, state_dir: str) -> str | None:
    """The PostToolUse block JSON when a new message fails, else the language nudge after a tool
    of NUDGE_TOOLS, else None. Never raises."""
    try:
        data = json.loads(stdin)
    except Exception:  # noqa: BLE001
        return None
    if not isinstance(data, dict):
        return None
    reported = _post_tool_report(data, state_dir)
    if reported is not None:
        return reported
    return nudge_output(data.get("tool_name"))


def _post_tool_report(data: dict[str, Any], state_dir: str) -> str | None:
    """The block JSON for English text written since the last step, or None. Never raises."""
    try:
        session_id, path = data.get("session_id"), data.get("transcript_path")
        if not isinstance(session_id, str) or not isinstance(path, str):
            return None
        state = load_hook_state(state_dir, session_id)
        length = os.path.getsize(path)
        if state.offset is None or length < state.offset:
            # Reset rule: judge the current turn only.
            start = current_turn_start(path)
            if start is None:
                return None
            state = HookState()
        else:
            start = state.offset
        chunk = read_transcript(path, start)
        if chunk is None:
            return None
        save_hook_state(state_dir, session_id, state.with_offset(chunk.end_offset))
        failing = [block for block in chunk.blocks if reply_verdict(block.text).send_back]
        parts = []
        if failing:
            parts.append(step_reason(failing))
        if chunk.japanese_thinking:
            parts.append(thinking_sentence(chunk.japanese_thinking))
        if not parts:
            return None
        return json.dumps({"decision": "block", "reason": " ".join(parts)}, ensure_ascii=False)
    except Exception:  # noqa: BLE001
        return None


def _turn_send_back(data: dict[str, Any]) -> str | None:
    """The reason to send the turn back, judged on the texts of the turn; None when the
    transcript cannot be read (the final-reply rule applies then), '' when it passes."""
    path = data.get("transcript_path")
    if not isinstance(path, str):
        return None
    texts = current_turn_texts(path)
    if texts is None:
        return None
    last = data.get("last_assistant_message")
    final_reply = last if isinstance(last, str) and last.strip() else None
    # Blocks that belong to the final reply are judged as part of it.
    earlier = [b.text for b in texts if final_reply is None or b.text.strip() not in final_reply]
    failing = [text for text in earlier if reply_verdict(text).send_back]
    final_verdict = reply_verdict(final_reply) if final_reply is not None else None
    final_fails = final_verdict is not None and final_verdict.send_back
    if not failing:
        reason = final_reply_reason(final_verdict.reason) if final_fails else ""
    else:
        reason = turn_reason(failing + ([final_reply] if final_fails and final_reply is not None else []))
    thinking = current_turn_japanese_thinking(path) or 0
    if thinking:
        reason = f"{reason} {thinking_sentence(thinking)}" if reason else thinking_turn_reason(thinking)
    return reason


def stop_hook_output(stdin: str) -> str | None:
    """The block decision JSON for the Stop hook, or None to let the turn end. Never raises."""
    try:
        data = json.loads(stdin)
    except ValueError:
        return None
    if not isinstance(data, dict) or data.get("stop_hook_active") is True:
        return None
    try:
        reason = _turn_send_back(data)
    except Exception:  # noqa: BLE001 - fall back to the final-reply rule
        reason = None
    if reason is None:
        message = data.get("last_assistant_message")
        if not isinstance(message, str) or not message:
            return None
        verdict = reply_verdict(message)
        reason = final_reply_reason(verdict.reason) if verdict.send_back else ""
    return json.dumps({"decision": "block", "reason": reason}, ensure_ascii=False) if reason else None


# --- Calibration ------------------------------------------------------------------------


def _tool_texts(entry: Any) -> list[tuple[str, str, int, Any]]:
    """(kind, text, minimum letters, tool_use id) of the tool texts the pre-tool hook judges."""
    if not isinstance(entry, dict) or entry.get("isSidechain") is True:
        return []
    message = entry.get("message")
    content = message.get("content") if isinstance(message, dict) else None
    if not isinstance(content, list):
        return []
    texts = []
    for item in content:
        if not isinstance(item, dict) or item.get("type") != "tool_use":
            continue
        tool_input = item.get("input")
        if not isinstance(tool_input, dict):
            continue
        description = tool_input.get("description")
        if item.get("name") in DESCRIBED_TOOLS and isinstance(description, str) and description.strip():
            texts.append(("description", description, MIN_DESCRIPTION_LETTERS, item.get("id")))
        question = question_text(tool_input) if item.get("name") == "AskUserQuestion" else None
        if question is not None:
            texts.append(("question", question, MIN_LATIN_LETTERS, item.get("id")))
    return texts


def calibrate(paths: list[str], out: TextIO) -> None:
    kinds = ("text", "description", "question")
    reasons = (Reason.CHINESE, Reason.TOO_SHORT, Reason.ENGLISH, Reason.JAPANESE, Reason.MOSTLY_ENGLISH)
    counts: dict[str, dict[Reason, int]] = {kind: {} for kind in kinds}
    locations: list[str] = []
    unreadable_files = unreadable_lines = 0

    def count(kind: str, text: str, min_latin: int, file: str, ident: Any) -> None:
        verdict = reply_verdict(text, min_latin)
        counts[kind][verdict.reason] = counts[kind].get(verdict.reason, 0) + 1
        if verdict.send_back and verdict.han > 0:
            locations.append(f"{kind} {verdict.reason.value} {file} {ident}")

    for path in paths:
        chunk = read_transcript(path)
        if chunk is None:
            unreadable_files += 1
            continue
        file = os.path.basename(path)
        for block in chunk.blocks:
            count("text", block.text, MIN_LATIN_LETTERS, file, block.uuid)
        with open(path, encoding="utf-8", errors="replace") as handle:
            for line in handle:
                if not line.strip():
                    continue
                try:
                    entry = json.loads(line)
                except ValueError:
                    unreadable_lines += 1
                    continue
                for kind, text, min_latin, ident in _tool_texts(entry):
                    count(kind, text, min_latin, file, ident)
    out.write(
        f"[calibrate] {len(paths)} transcripts ({unreadable_files} unreadable), "
        f"{unreadable_lines} unreadable lines skipped\n"
    )
    for kind in kinds:
        out.write(f"{kind}: " + " ".join(f"{r.value}={counts[kind].get(r, 0)}" for r in reasons) + "\n")
    for location in locations:
        out.write(location + "\n")


# --- Command line -----------------------------------------------------------------------

USAGE = (
    "Usage: py -3.15 tools/reply_language.py [--file <path> [--min <letters>] | --hook prompt |\n"
    "  --hook pre-tool | --hook post-tool | --calibrate <transcript.jsonl>...]\n"
    "Without arguments: Stop hook mode (hook JSON on stdin)."
)


def run(args: list[str], stdin: str, out: TextIO, err: TextIO, state_dir: str | None = None) -> int:
    if args[:1] == ["--calibrate"]:
        if len(args) < 2:
            err.write(USAGE + "\n")
            return 2
        calibrate(args[1:], out)
        return 0
    if not args:
        output = stop_hook_output(stdin)
        if output is not None:
            out.write(output + "\n")
        return 0
    if args == ["--hook", "prompt"]:
        out.write(PROMPT_REMINDER + "\n")
        from peer_notice import receive
        notice = receive("claude", stdin)
        if notice:
            out.write(notice + "\n")
        return 0
    if len(args) == 2 and args[0] == "--hook" and args[1] in ("pre-tool", "post-tool"):
        directory = state_dir or default_state_dir()
        hook = pre_tool_output if args[1] == "pre-tool" else post_tool_output
        output = hook(stdin, directory)
        if output is not None:
            out.write(output + "\n")
        return 0
    min_latin: int | None = None
    if len(args) == 2 and args[0] == "--file":
        min_latin = MIN_LATIN_LETTERS
    elif len(args) == 4 and args[0] == "--file" and args[2] == "--min" and args[3].isdigit():
        min_latin = int(args[3])
    if min_latin is None:
        err.write(USAGE + "\n")
        return 2
    try:
        reply = Path(args[1]).read_text(encoding="utf-8")
    except OSError as error:
        err.write(f"Cannot read {args[1]}: {error}\n")
        return 2
    verdict = reply_verdict(reply, min_latin)
    label = "send back" if verdict.send_back else "pass"
    extra = ""
    if verdict.reason is Reason.JAPANESE:
        extra = f" kana={verdict.kana}"
    elif verdict.reason is Reason.MOSTLY_ENGLISH:
        extra = f" words={verdict.function_words}"
    out.write(f"{label} ({verdict.reason.value}): han={verdict.han} latin={verdict.latin}{extra}\n")
    return 1 if verdict.send_back else 0


def main() -> int:
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8")
    args = sys.argv[1:]
    stdin = ""
    if not args or args[0] == "--hook":
        try:
            stdin = sys.stdin.buffer.read().decode("utf-8", "replace")
        except Exception:  # noqa: BLE001
            stdin = ""
    return run(args, stdin, sys.stdout, sys.stderr)


if __name__ == "__main__":
    sys.exit(main())
