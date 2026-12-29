"""The check item list (constitution, section "Checks"): every check, in the order tools/check.py runs them.

tools/check.py, the GitHub workflow and the required checks of branch protection all read this list; a new check is
added here once. Ported from fin_chart's scripts/check_items.sh.

Fields of an item:
  name      kebab-case; the GitHub job is ci/<name>
  where     local | ci | both | ci-pr-develop (its own GitHub job, for pull requests into develop only)
  required  whether branch protection requires ci/<name>
  changes   documents | code | both: the kinds of change the item checks (documents are .md files, code is every
            other file). In the pre-commit hook, an item whose kinds a commit leaves unchanged carries the parent
            tree's recorded success instead of running (tools/check.py)
  command   run from the repository root; "{python}" is the Python running tools/check.py
  tools     the pinned tools the GitHub job installs before running it (tools/ci_setup.py): godot, gdtoolkit

Usage: py -3.15 tools/check_items.py --list | --ci-json | --required develop|main
  --list      the items, tab-separated: name, where, required, changes, command
  --ci-json   a JSON array of the names that run in the workflow's matrix (where ci or both)
  --required  the contexts branch protection requires on develop or main
FREDS_CHECK_ITEMS replaces the list with a JSON file of the same fields (tests only).
"""

from __future__ import annotations

import json
import os
import re
import sys
from dataclasses import dataclass

WHERE = ("local", "ci", "both", "ci-pr-develop")
CHANGES = ("documents", "code", "both")
TOOLS = ("godot", "gdtoolkit")
_NAME = re.compile(r"^[a-z][a-z0-9]*(?:-[a-z0-9]+)*$")


@dataclass(frozen=True)
class Item:
    name: str
    where: str
    required: bool
    changes: str
    command: tuple[str, ...]
    tools: tuple[str, ...] = ()

    @property
    def runs_locally(self) -> bool:
        return self.where in ("local", "both")

    @property
    def runs_in_matrix(self) -> bool:
        return self.where in ("ci", "both")


ITEMS: tuple[Item, ...] = (
    Item("red-evidence", "local", False, "both", ("{python}", "tools/red_gate.py", "check")),
    Item("tool-tests", "both", True, "code", ("{python}", "-m", "unittest", "discover", "-s", "tools/tests")),
    Item("publish-audit", "both", True, "both", ("{python}", "tools/publish_audit.py", "--worktree")),
    Item("language", "both", True, "both", ("{python}", "tools/check_language.py")),
    Item("versions", "both", True, "code", ("{python}", "tools/check_versions.py"), ("godot", "gdtoolkit")),
    Item("gdlint", "both", True, "code", ("{python}", "tools/check_gdscript.py", "--lint"), ("gdtoolkit",)),
    Item("gdformat", "both", True, "code", ("{python}", "tools/check_gdscript.py", "--format"), ("gdtoolkit",)),
    Item("gdunit", "both", True, "code", ("{python}", "tools/run_gdunit.py"), ("godot",)),
    Item("agent-setup", "both", True, "both", ("{python}", "tools/agent_setup_check.py")),
    Item("session-log", "ci-pr-develop", True, "documents", ("{python}", "tools/check_session_log.py")),
)


class ItemListError(ValueError):
    """The item list is invalid; the message names every problem."""


def validate(items: tuple[Item, ...]) -> None:
    problems = []
    seen: set[str] = set()
    for item in items:
        if not _NAME.match(item.name):
            problems.append(f"item {item.name!r}: the name must be kebab-case")
        if item.name in seen:
            problems.append(f"item {item.name}: listed twice")
        seen.add(item.name)
        if item.where not in WHERE:
            problems.append(f"item {item.name}: where must be one of {', '.join(WHERE)}, not {item.where!r}")
        if item.changes not in CHANGES:
            problems.append(f"item {item.name}: changes must be documents, code or both, not {item.changes!r}")
        if not item.command:
            problems.append(f"item {item.name}: the command is empty")
        for tool in item.tools:
            if tool not in TOOLS:
                problems.append(f"item {item.name}: unknown tool {tool!r} (one of {', '.join(TOOLS)})")
    if problems:
        raise ItemListError("; ".join(problems))


def load_items() -> tuple[Item, ...]:
    """The item list (FREDS_CHECK_ITEMS replaces it in tests); raises ItemListError when invalid."""
    path = os.environ.get("FREDS_CHECK_ITEMS")
    if not path:
        items = ITEMS
    else:
        try:
            with open(path, encoding="utf-8") as handle:
                raw = json.load(handle)
            items = tuple(
                Item(e["name"], e["where"], bool(e["required"]), e["changes"], tuple(e["command"]),
                     tuple(e.get("tools", ())))
                for e in raw
            )
        except (OSError, ValueError, KeyError, TypeError) as error:
            raise ItemListError(f"{path} cannot be read as an item list: {error}") from error
    validate(items)
    return items


def required_contexts(items: tuple[Item, ...], branch: str) -> list[str]:
    """The contexts branch protection requires on `branch` (develop or main)."""
    return [
        f"ci/{item.name}"
        for item in items
        if item.required and item.where != "local" and not (branch == "main" and item.where == "ci-pr-develop")
    ]


def main(args: list[str]) -> int:
    usage = "Usage: py -3.15 tools/check_items.py --list | --ci-json | --required develop|main"
    try:
        items = load_items()
    except ItemListError as error:
        print(f"[check_items] {error}", file=sys.stderr)
        return 1
    if args == ["--list"]:
        for item in items:
            print("\t".join((item.name, item.where, "required" if item.required else "-", item.changes,
                             " ".join(item.command))))
        return 0
    if args == ["--ci-json"]:
        print(json.dumps([item.name for item in items if item.runs_in_matrix]))
        return 0
    if len(args) == 2 and args[0] == "--required" and args[1] in ("develop", "main"):
        for context in required_contexts(items, args[1]):
            print(context)
        return 0
    print(usage, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
