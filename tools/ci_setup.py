"""Installs the pinned tools an item needs, in a GitHub job (constitution, section "Checks", "Pinned tool versions").

The tools come from the item's `tools` field (tools/check_items.py) and the versions from tools/versions.json:
  godot      the Linux x86_64 release zip of the pinned tag, checked against `godot_linux_sha512` before use;
             GODOT_BIN is written to $GITHUB_ENV
  gdtoolkit  `pip install gdtoolkit==<pin>`

For the GitHub workflow only (Linux runners); locally the tools are installed by hand (docs/ENV-CHECK.md) and the
versions item compares them with the pins.

Usage: python tools/ci_setup.py --item <name>
Tests only: FREDS_GODOT_URL (replaces the download URL), FREDS_PIP (replaces the pip command, split on spaces).
"""

from __future__ import annotations

import hashlib
import json
import os
import stat
import subprocess
import sys
import urllib.request
import zipfile
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS_DIR))

from check_items import ItemListError, load_items  # noqa: E402

PIN_FILE = TOOLS_DIR / "versions.json"
GODOT_URL = "https://github.com/godotengine/godot/releases/download/{tag}/Godot_v{tag}_linux.x86_64.zip"


class SetupError(RuntimeError):
    pass


def sha512(path: Path) -> str:
    digest = hashlib.sha512()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def install_godot(pins: dict[str, str], folder: Path) -> Path:
    """Downloads, verifies and unpacks the pinned Godot; returns the executable."""
    tag, expected = pins.get("godot"), pins.get("godot_linux_sha512")
    if not tag or not expected:
        raise SetupError("tools/versions.json needs godot and godot_linux_sha512")
    url = os.environ.get("FREDS_GODOT_URL") or GODOT_URL.format(tag=tag)
    folder.mkdir(parents=True, exist_ok=True)
    archive = folder / "godot.zip"
    with urllib.request.urlopen(url, timeout=300) as response, open(archive, "wb") as handle:
        while block := response.read(1 << 20):
            handle.write(block)
    actual = sha512(archive)
    if actual != expected:
        raise SetupError(f"the Godot download does not match godot_linux_sha512 (got {actual[:16]}...)")
    with zipfile.ZipFile(archive) as zipped:
        names = [n for n in zipped.namelist() if not n.endswith("/")]
        if len(names) != 1:
            raise SetupError(f"the Godot zip holds {len(names)} files, expected 1")
        zipped.extract(names[0], folder)
    binary = folder / names[0]
    binary.chmod(binary.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
    return binary


def install_gdtoolkit(pins: dict[str, str]) -> None:
    version = pins.get("gdtoolkit")
    if not version:
        raise SetupError("tools/versions.json has no gdtoolkit pin")
    pip = os.environ.get("FREDS_PIP", f"{sys.executable} -m pip").split()
    subprocess.run([*pip, "install", "--disable-pip-version-check", f"gdtoolkit=={version}"], check=True)


def setup(item_name: str, folder: Path, env_file: Path | None) -> list[str]:
    """Installs the item's tools; returns what was installed."""
    items = {item.name: item for item in load_items()}
    if item_name not in items:
        raise SetupError(f"unknown item: {item_name}")
    pins = json.loads(PIN_FILE.read_text(encoding="utf-8"))
    done = []
    for tool in items[item_name].tools:
        if tool == "godot":
            binary = install_godot(pins, folder / "godot")
            if env_file is not None:
                with open(env_file, "a", encoding="utf-8") as handle:
                    handle.write(f"GODOT_BIN={binary}\n")
            done.append(f"godot {pins['godot']} -> {binary}")
        elif tool == "gdtoolkit":
            install_gdtoolkit(pins)
            done.append(f"gdtoolkit {pins['gdtoolkit']}")
    return done


def main(args: list[str]) -> int:
    if len(args) != 2 or args[0] != "--item":
        print("Usage: python tools/ci_setup.py --item <name>", file=sys.stderr)
        return 2
    folder = Path(os.environ.get("RUNNER_TEMP") or ".dev") / "freds-tools"
    env_file = Path(os.environ["GITHUB_ENV"]) if os.environ.get("GITHUB_ENV") else None
    try:
        done = setup(args[1], folder, env_file)
    except (SetupError, ItemListError, OSError, subprocess.CalledProcessError, ValueError) as error:
        print(f"[ci-setup] {error}")
        return 1
    for line in done or ["nothing to install"]:
        print(f"[ci-setup] {line}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
