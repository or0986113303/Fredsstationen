"""The gdlint and gdformat check items: GDScript style of the project's own .gd files.

Third-party plugins under addons/ keep their own style and are left out. The files are the tracked ones and the
untracked ones that are not ignored. gdtoolkit is pinned in tools/versions.json (tools/check_versions.py).

Usage: py -3.15 tools/check_gdscript.py --lint       gdlint on every file
       py -3.15 tools/check_gdscript.py --format     gdformat --check on every file (nothing is changed)
Tests only: FREDS_GDLINT, FREDS_GDFORMAT (the commands).
"""

from __future__ import annotations

import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
EXCLUDED = ("addons/",)


def gdscript_files(root: Path) -> list[str]:
    listed = subprocess.run(
        ["git", "-C", str(root), "ls-files", "-z", "--cached", "--others", "--exclude-standard", "--", "*.gd"],
        capture_output=True,
        check=True,
    ).stdout.decode("utf-8", "replace")
    return sorted(
        path for path in set(listed.split("\0"))
        if path.endswith(".gd") and not path.startswith(EXCLUDED) and (root / path).is_file()
    )


def main(args: list[str]) -> int:
    if args == ["--lint"]:
        command = [os.environ.get("FREDS_GDLINT") or "gdlint"]
    elif args == ["--format"]:
        command = [os.environ.get("FREDS_GDFORMAT") or "gdformat", "--check"]
    else:
        print("Usage: py -3.15 tools/check_gdscript.py --lint | --format", file=sys.stderr)
        return 2
    files = gdscript_files(ROOT)
    if not files:
        print("[gdscript] no .gd files outside addons/")
        return 0
    try:
        status = subprocess.run([*command, *files], cwd=ROOT).returncode
    except OSError as error:
        print(f"[gdscript] {command[0]} could not be started: {error}")
        return 1
    if status != 0 and args == ["--format"]:
        print("[gdscript] run gdformat on the files above (the .gd post-edit hook does it after each edit)")
    return status


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
