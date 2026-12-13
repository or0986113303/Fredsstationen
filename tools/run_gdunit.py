"""The gdunit check item: GdUnit4 tests under tests/, headless (constitution Principle II).

Imports the project first (a fresh clone has no .godot/ class cache and no .translation files), then runs GdUnit4's
command line tool the way addons/gdUnit4/runtest.cmd and runtest.sh do, without their shell wrappers. The HTML and
JUnit reports go to .dev/reports/gdunit/.

Godot is `$GODOT_BIN` (or `godot` on PATH).

Usage: py -3.15 tools/run_gdunit.py [<extra GdUnit4 arguments>]
Exit code: GdUnit4's (0 when every test passes).
"""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REPORTS = ".dev/reports/gdunit"
TESTS = "res://tests"


def godot() -> str | None:
    configured = os.environ.get("GODOT_BIN")
    if configured:
        return configured if Path(configured).is_file() else None
    return shutil.which("godot")


def main(args: list[str]) -> int:
    binary = godot()
    if binary is None:
        print("[gdunit] Godot not found: set GODOT_BIN to the Godot executable (the console one on Windows)")
        return 1
    if not any((ROOT / "tests").rglob("*.gd")):
        print("[gdunit] no tests under tests/")
        return 1
    imported = subprocess.run([binary, "--headless", "--path", str(ROOT), "--import"], stdout=subprocess.PIPE,
                              stderr=subprocess.STDOUT)
    if imported.returncode != 0:
        sys.stdout.buffer.write(imported.stdout)
        print(f"[gdunit] the project import failed ({imported.returncode})")
        return 1
    (ROOT / REPORTS).mkdir(parents=True, exist_ok=True)
    # --remote-debug to a port that is never bound keeps Godot out of its interactive debugger on script errors
    # (see addons/gdUnit4/runtest.sh).
    command = [binary, "--headless", "--path", str(ROOT), "-s", "-d", "--remote-debug", "tcp://127.0.0.1:0",
               "res://addons/gdUnit4/bin/GdUnitCmdTool.gd", "--ignoreHeadlessMode", "-a", TESTS, "-rd", REPORTS,
               "-c", *args]
    status = subprocess.run(command, cwd=ROOT).returncode
    print(f"[gdunit] GdUnit4 exited with {status}; reports in {REPORTS}/")
    return status


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
