"""The versions check item (constitution, section "Checks", "Pinned tool versions").

The tools in use must be the versions pinned in tools/versions.json, which the GitHub workflow installs, so an upgrade
on one side only is noticed. Godot is read from `$GODOT_BIN --version` (or `godot`), gdtoolkit from `gdlint --version`,
GdUnit4 from the version of addons/gdUnit4/plugin.cfg (the plugin is committed, so the pin is checked against it).

Usage: py -3.15 tools/check_versions.py
Tests only: FREDS_VERSIONS (the pin file), FREDS_GDLINT (the gdlint command), FREDS_GDUNIT_CFG (the plugin.cfg).
"""

from __future__ import annotations

import json
import os
import re
import subprocess
import sys
from pathlib import Path

PIN_FILE = Path(__file__).resolve().parent / "versions.json"
GDUNIT_CFG = Path(__file__).resolve().parents[1] / "addons" / "gdUnit4" / "plugin.cfg"


def _first_line(command: list[str]) -> str | None:
    try:
        result = subprocess.run(command, capture_output=True, text=True, encoding="utf-8", errors="replace",
                                timeout=60)
    except (OSError, subprocess.TimeoutExpired):
        return None
    lines = (result.stdout or result.stderr).strip().splitlines()
    return lines[-1].strip() if result.returncode == 0 and lines else None


def godot_matches(pinned: str, reported: str) -> bool:
    """Whether `godot --version` output (4.7.2.stable.official.<hash>) is the pinned release tag (4.7.2-stable)."""
    expected = pinned.replace("-", ".")
    return reported == expected or reported.startswith(expected + ".")


def gdtoolkit_version(reported: str) -> str | None:
    match = re.match(r"^gdlint\s+(\S+)$", reported)
    return match.group(1) if match else None


def plugin_version(cfg: Path) -> str | None:
    """The version="..." of a Godot plugin.cfg, or None when the file or the line is missing."""
    try:
        text = cfg.read_text(encoding="utf-8")
    except OSError:
        return None
    match = re.search(r'^version="([^"]+)"', text, re.MULTILINE)
    return match.group(1) if match else None


def check(pins: dict[str, str]) -> list[str]:
    problems = []
    godot = os.environ.get("GODOT_BIN") or "godot"
    reported = _first_line([godot, "--version"])
    if "godot" not in pins:
        problems.append("tools/versions.json has no godot pin")
    elif reported is None:
        problems.append(f"could not read the version from '{godot} --version'")
    elif not godot_matches(pins["godot"], reported):
        problems.append(f"Godot {reported} is in use, but tools/versions.json pins {pins['godot']}")
    else:
        print(f"[versions] Godot {reported}, as pinned ({pins['godot']})")

    gdlint = os.environ.get("FREDS_GDLINT") or "gdlint"
    reported = _first_line([gdlint, "--version"])
    actual = gdtoolkit_version(reported) if reported else None
    if "gdtoolkit" not in pins:
        problems.append("tools/versions.json has no gdtoolkit pin")
    elif actual is None:
        problems.append(f"could not read the version from '{gdlint} --version'")
    elif actual != pins["gdtoolkit"]:
        problems.append(f"gdtoolkit {actual} is in use, but tools/versions.json pins {pins['gdtoolkit']}")
    else:
        print(f"[versions] gdtoolkit {actual}, as pinned")

    cfg = Path(os.environ.get("FREDS_GDUNIT_CFG") or GDUNIT_CFG)
    actual = plugin_version(cfg)
    if "gdunit4" not in pins:
        problems.append("tools/versions.json has no gdunit4 pin")
    elif actual is None:
        problems.append(f"could not read the GdUnit4 version from {cfg}")
    elif actual != pins["gdunit4"]:
        problems.append(f"GdUnit4 {actual} is in addons/gdUnit4, but tools/versions.json pins {pins['gdunit4']}")
    else:
        print(f"[versions] GdUnit4 {actual}, as pinned")
    return problems


def main() -> int:
    pin_file = Path(os.environ.get("FREDS_VERSIONS") or PIN_FILE)
    try:
        pins = json.loads(pin_file.read_text(encoding="utf-8"))
        if not isinstance(pins, dict):
            raise ValueError("not an object")
    except (OSError, ValueError) as error:
        print(f"[versions] {pin_file} cannot be read: {error}")
        return 1
    problems = check(pins)
    for problem in problems:
        print(f"[versions] {problem}")
    if problems:
        print("Use the pinned versions, or update tools/versions.json in the same change as the upgrade.")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
