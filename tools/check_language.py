"""The language check (CLAUDE.md "Response Language", constitution Principle VI).

1. Repository files: no CJK character in any text file outside translations/ (tracked files and untracked files that
   are not ignored). Problems name the file, line, column and code point, never the text.
2. Translation files (translations/*.csv): the header is keys, zh_TW, en, _source_hash; every key is well formed and
   unique, has Chinese text, has English text, and its _source_hash is the first 12 hexadecimal digits of the SHA-256
   of its zh_TW text (otherwise the English is out of date).
3. Keys used in code (tr() and tr_n() in .gd files; text, tooltip_text, placeholder_text and title in .tscn and .tres
   files when the value looks like a key) exist in a translation file.

Usage: py -3.15 tools/check_language.py [--root <repository>]
Exit code 0 when nothing is found, 1 otherwise.
"""

from __future__ import annotations

import csv
import hashlib
import io
import re
import subprocess
import sys
from pathlib import Path

TRANSLATIONS = "translations/"
HEADER = ["keys", "zh_TW", "en", "_source_hash"]
HASH_DIGITS = 12

# CJK symbols and punctuation, kana, bopomofo, Hangul, Han ideographs, full-width forms.
CJK_RANGES = (
    (0x2E80, 0x2FDF),
    (0x3000, 0x31FF),
    (0x3400, 0x4DBF),
    (0x4E00, 0x9FFF),
    (0xA960, 0xA97F),
    (0xAC00, 0xD7FF),
    (0xF900, 0xFAFF),
    (0xFE30, 0xFE4F),
    (0xFF00, 0xFFEF),
    (0x20000, 0x323AF),
)

KEY = re.compile(r"^[a-z][a-z0-9_]*(?:\.[a-z0-9_]+)+$")
GD_KEY = re.compile(r"\btr(?:_n)?\(\s*&?\"([^\"\\]*)\"")
SCENE_KEY = re.compile(r"^(?:text|tooltip_text|placeholder_text|title) = \"([^\"\\]*)\"\r?$", re.MULTILINE)


def is_cjk(code_point: int) -> bool:
    return any(low <= code_point <= high for low, high in CJK_RANGES)


def source_hash(text: str) -> str:
    return hashlib.sha256(text.encode("utf-8")).hexdigest()[:HASH_DIGITS]


def repository_files(root: Path) -> list[str]:
    """Tracked files and untracked files that are not ignored, as repository paths."""
    listed = subprocess.run(
        ["git", "-C", str(root), "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
        capture_output=True,
        check=True,
    ).stdout.decode("utf-8", "replace")
    return sorted({path for path in listed.split("\0") if path})


def scan_text(path: str, text: str) -> list[str]:
    """One problem per line with CJK: the first such character's column and code point."""
    problems = []
    for number, line in enumerate(text.splitlines(), start=1):
        for column, char in enumerate(line, start=1):
            if is_cjk(ord(char)):
                problems.append(f"{path}:{number}:{column}: U+{ord(char):04X} is a CJK character outside "
                                f"{TRANSLATIONS} (write it as a \\u escape in tests, or move the text to a key)")
                break
    return problems


def check_translation_file(path: str, text: str) -> tuple[list[str], set[str]]:
    """The problems of one translation CSV and the keys it defines."""
    problems: list[str] = []
    keys: set[str] = set()
    rows = list(csv.reader(io.StringIO(text)))
    if not rows or rows[0] != HEADER:
        return [f"{path}: the header must be {','.join(HEADER)}"], keys
    for number, row in enumerate(rows[1:], start=2):
        if not any(cell.strip() for cell in row):
            continue
        if len(row) != len(HEADER):
            problems.append(f"{path}:{number}: {len(row)} columns instead of {len(HEADER)}")
            continue
        key, chinese, english, recorded = row
        where = f"{path}:{number}: {key}"
        if not KEY.match(key):
            problems.append(f"{where}: the key must be lowercase and dot-separated (<area>.<screen>.<name>)")
        if key in keys:
            problems.append(f"{where}: the key is listed twice")
        keys.add(key)
        if not chinese.strip():
            problems.append(f"{where}: zh_TW is empty")
        if not english.strip():
            problems.append(f"{where}: en is missing")
        elif recorded != source_hash(chinese):
            problems.append(f"{where}: zh_TW changed since en was translated (_source_hash {recorded or 'empty'}, "
                            f"current {source_hash(chinese)}); update en and the hash")
    return problems, keys


def used_keys(path: str, text: str) -> list[tuple[str, int]]:
    """The keys used in a .gd, .tscn or .tres file, with their line numbers."""
    if path.endswith(".gd"):
        pattern, wanted = GD_KEY, lambda value: True
    elif path.endswith((".tscn", ".tres")):
        pattern, wanted = SCENE_KEY, lambda value: bool(KEY.match(value))
    else:
        return []
    return [(m.group(1), text.count("\n", 0, m.start()) + 1) for m in pattern.finditer(text) if wanted(m.group(1))]


def check(root: Path) -> list[str]:
    problems: list[str] = []
    defined: set[str] = set()
    uses: list[tuple[str, str, int]] = []
    for path in repository_files(root):
        file = root / path
        if not file.is_file():
            continue
        data = file.read_bytes()
        if b"\0" in data[:8192]:
            continue
        text = data.decode("utf-8", "replace")
        if path.startswith(TRANSLATIONS):
            if path.count("/") == 1 and path.endswith(".csv"):
                file_problems, keys = check_translation_file(path, text)
                problems.extend(file_problems)
                defined |= keys
            continue
        problems.extend(scan_text(path, text))
        uses.extend((path, line, key) for key, line in used_keys(path, text))
    for path, line, key in uses:
        if key not in defined:
            problems.append(f"{path}:{line}: the key {key} is not in any {TRANSLATIONS}*.csv")
    return problems


def main(args: list[str]) -> int:
    if args and (len(args) != 2 or args[0] != "--root"):
        print("Usage: py -3.15 tools/check_language.py [--root <repository>]", file=sys.stderr)
        return 2
    root = Path(args[1]) if args else Path(__file__).resolve().parents[1]
    problems = check(root)
    for problem in problems:
        print(problem)
    print(f"[language] {len(problems)} problem(s)" if problems else "[language] nothing found")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
