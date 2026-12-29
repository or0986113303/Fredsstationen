"""The check: every local item of tools/check_items.py, in order (constitution, section "Checks").

Ported from fin_chart's scripts/check.sh. Every item runs, even after a failing one; the exit code is 1 when any item
failed. Each item's output is saved in .dev/logs/<item>-latest.log and printed when the item fails.

Kinds of change: when the pre-commit hook hands over the committed tree (FREDS_RECORD_TREE) and the parent tree
(FREDS_PARENT_TREE), the commit's kind is derived from the paths that differ (documents are .md files, code is every
other file): documents only, code only, both or none. An item whose "changes" shares no kind with the commit carries
the parent tree's recorded success ("skipped: <kind>; passed on parent tree <tree>"); an item without a recorded
parent success runs. There is no kind, and every item runs, when the committed tree is "none:<reason>", either tree
is missing or not a tree, the working tree has untracked files or differs from the committed tree. Manual runs and
--only hand nothing over and run every item.

Results of a full run are recorded per tree in .dev/checks/<tree>.tsv (item, state, summary, time; the 200 newest
records are kept), only when the checked content is the tree: the one handed over, or the index when the working
tree equals it and has no untracked files.

Afterwards a full run prints the assertion report (tools/assertion_report.py): information for review only, never
part of the result.

Usage: py -3.15 tools/check.py               every local item
       py -3.15 tools/check.py --only <item> one item, local or not (each GitHub job ci/<item> runs this)
       py -3.15 tools/check.py --list        the items
Tests only: FREDS_CHECK_ROOT (repository), FREDS_LOG_DIR, FREDS_CHECKS_DIR, FREDS_CHECK_REPORTS=0 (no report),
FREDS_CHECK_ITEMS (see tools/check_items.py).
"""

from __future__ import annotations

import os
import subprocess
import sys
import time
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from check_items import Item, ItemListError, load_items  # noqa: E402

KEEP_RECORDS = 200
SUMMARY_LIMIT = 140


@dataclass
class Context:
    root: Path
    log_dir: Path
    checks_dir: Path
    handed_tree: str
    parent_tree: str
    proposed_tree: str = ""


@dataclass
class Kind:
    """The commit's kind of change; `name` is None when it is not determined (every item runs)."""

    name: str | None = None  # documents | code | both | none
    text: str = ""
    parent_record: Path | None = None


def _git(root: Path, *args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, encoding="utf-8",
                          errors="replace")


def _now() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def _out(text: str = "") -> None:
    sys.stdout.buffer.write((text + "\n").encode("utf-8", "replace"))
    sys.stdout.flush()


# --- Kinds of change --------------------------------------------------------------------


def _is_tree(root: Path, object_id: str) -> bool:
    result = _git(root, "cat-file", "-t", object_id)
    return result.returncode == 0 and result.stdout.strip() == "tree"


def kind_guard(ctx: Context) -> str:
    """Why no kind can be trusted for this run, or '' when the handed trees are real trees and the working tree is
    exactly the committed one."""
    if ctx.handed_tree.startswith("none:"):
        return ctx.handed_tree[len("none:"):]
    if not ctx.parent_tree:
        return "no parent tree"
    if not _is_tree(ctx.root, ctx.parent_tree):
        return f"the parent {ctx.parent_tree[:12]} is not a tree"
    if not _is_tree(ctx.root, ctx.handed_tree):
        return f"the committed {ctx.handed_tree[:12]} is not a tree"
    if _git(ctx.root, "ls-files", "--others", "--exclude-standard").stdout.strip():
        return "untracked files in the working tree"
    if _git(ctx.root, "diff", "--quiet", ctx.handed_tree, "--").returncode != 0:
        return "the working tree differs from the committed tree"
    return ""


def determine_kind(ctx: Context) -> Kind:
    if not ctx.handed_tree:
        return Kind()
    reason = kind_guard(ctx)
    paths: list[str] = []
    if not reason:
        diff = _git(ctx.root, "diff-tree", "-r", "--name-only", "--no-renames", ctx.parent_tree, ctx.handed_tree)
        if diff.returncode != 0:
            reason = "the trees cannot be compared"
        paths = [p for p in diff.stdout.splitlines() if p]
    if reason:
        _out(f"[check] change kind: not determined ({reason}); every item runs")
        return Kind()
    docs = any(p.endswith(".md") for p in paths)
    code = any(not p.endswith(".md") for p in paths)
    name, text = {
        (True, True): ("both", "documents and code"),
        (True, False): ("documents", "documents only"),
        (False, True): ("code", "code only"),
        (False, False): ("none", "no changes"),
    }[(docs, code)]
    _out(f"[check] change kind: {text} (parent tree {ctx.parent_tree[:12]})")
    return Kind(name, text, ctx.checks_dir / f"{ctx.parent_tree}.tsv")


def item_needed(item: Item, kind: Kind) -> bool:
    if kind.name is None or kind.name == "both":
        return True
    if kind.name == "none":
        return False
    return item.changes in ("both", kind.name)


def carried_summary(item: Item, kind: Kind, parent_tree: str) -> str | None:
    """The summary of the carried success, or None when the parent record has no success for the item."""
    if kind.parent_record is None or not kind.parent_record.is_file():
        return None
    for line in kind.parent_record.read_text(encoding="utf-8").splitlines():
        fields = line.split("\t")
        if len(fields) >= 3 and fields[0] == item.name:
            if fields[1] != "success":
                return None
            marker = "; passed on parent tree "
            origin = fields[2].split(marker, 1)[1] if fields[2].startswith("skipped: ") and marker in fields[2] \
                else parent_tree
            return f"skipped: {kind.text}; passed on parent tree {origin}"
    return None


# --- Running and recording ---------------------------------------------------------------


def run_item(item: Item, ctx: Context) -> tuple[bool, float]:
    """Runs one item from the repository root, saving its output; prints the output when it fails."""
    command = [sys.executable if part == "{python}" else part for part in item.command]
    if item.name == "red-evidence" and ctx.proposed_tree:
        command.extend(["--tree", ctx.proposed_tree])
    log = ctx.log_dir / f"{item.name}-latest.log"
    start = time.monotonic()
    try:
        result = subprocess.run(command, cwd=ctx.root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        output, status = result.stdout, result.returncode
    except OSError as error:
        output, status = f"[check] {item.name} could not be started: {error}\n".encode(), 127
    seconds = time.monotonic() - start
    log.write_bytes(output)
    if status != 0:
        sys.stdout.buffer.write(output)
        sys.stdout.flush()
    return status == 0, seconds


def record_tree(ctx: Context) -> str | None:
    """The tree the results belong to, or None (with the reason printed) when the checked content may differ."""
    if ctx.handed_tree.startswith("none:"):
        _out(f"[check] results not recorded: {ctx.handed_tree[len('none:'):]}")
        return None
    if ctx.handed_tree:
        return ctx.handed_tree
    if _git(ctx.root, "rev-parse", "--git-dir").returncode != 0:
        _out("[check] results not recorded: not a git repository")
        return None
    if (_git(ctx.root, "diff", "--quiet").returncode != 0
            or _git(ctx.root, "ls-files", "--others", "--exclude-standard").stdout.strip()):
        _out("[check] results not recorded: the working tree differs from the index (unstaged changes or "
             "untracked files)")
        return None
    tree = _git(ctx.root, "write-tree")
    return tree.stdout.strip() if tree.returncode == 0 else None


def write_record(ctx: Context, lines: list[str]) -> None:
    tree = record_tree(ctx)
    if tree is None:
        return
    ctx.checks_dir.mkdir(parents=True, exist_ok=True)
    target = ctx.checks_dir / f"{tree}.tsv"
    temporary = target.with_suffix(".tsv.tmp")
    temporary.write_text("".join(line + "\n" for line in lines), encoding="utf-8")
    os.replace(temporary, target)
    _out(f"[check] results recorded for tree {tree[:12]}")
    records = sorted(
        (p for p in ctx.checks_dir.glob("*.tsv") if len(p.stem) == 40),
        key=lambda p: p.stat().st_mtime,
        reverse=True,
    )
    for old in records[KEEP_RECORDS:]:
        old.unlink(missing_ok=True)


def _record_line(name: str, state: str, summary: str) -> str:
    return "\t".join((name, state, summary[:SUMMARY_LIMIT], _now()))


def assertion_report(ctx: Context) -> str:
    """Runs the assertion report and returns its summary line (report only, never part of the result)."""
    script = Path(__file__).resolve().parent / "assertion_report.py"
    log = ctx.log_dir / "assertions-latest.log"
    result = subprocess.run([sys.executable, str(script), "--log", str(log)], cwd=ctx.root, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT)
    sys.stdout.buffer.write(result.stdout)
    first = result.stdout.decode("utf-8", "replace").splitlines()[:1]
    return first[0].removeprefix("[assertions] ").rstrip(".:") if first else "no report"


def run(args: list[str]) -> int:
    usage = "Usage: py -3.15 tools/check.py | --only <item> | --list"
    only = None
    if args == ["--list"]:
        from check_items import main as list_main

        return list_main(["--list"])
    if len(args) == 2 and args[0] == "--only":
        only = args[1]
    elif args:
        print(usage, file=sys.stderr)
        return 2
    try:
        items = load_items()
    except ItemListError as error:
        print(f"[check] the item list is invalid ({error}); nothing was run", file=sys.stderr)
        return 2

    # What the hook hands over is for this run only: the items must never see it.
    root = Path(os.environ.get("FREDS_CHECK_ROOT") or Path(__file__).resolve().parents[1])
    ctx = Context(
        root=root,
        log_dir=Path(os.environ.get("FREDS_LOG_DIR") or root / ".dev" / "logs"),
        checks_dir=Path(os.environ.get("FREDS_CHECKS_DIR") or root / ".dev" / "checks"),
        handed_tree=os.environ.pop("FREDS_RECORD_TREE", ""),
        parent_tree=os.environ.pop("FREDS_PARENT_TREE", ""),
        proposed_tree=os.environ.pop("FREDS_PROPOSED_TREE", ""),
    )
    ctx.log_dir.mkdir(parents=True, exist_ok=True)

    results: list[str] = []
    records: list[str] = []
    failed = False
    if only is not None:
        chosen = [item for item in items if item.name == only]
        if not chosen:
            print(f"[check] unknown item: {only} (see py -3.15 tools/check.py --list)", file=sys.stderr)
            return 2
        selected, kind = chosen, Kind()
    else:
        selected, kind = [item for item in items if item.runs_locally], determine_kind(ctx)

    for item in selected:
        if item.name != "red-evidence" and not item_needed(item, kind):
            summary = carried_summary(item, kind, ctx.parent_tree)
            if summary is not None:
                results.append(f"{item.name}: {summary.replace('skipped: ', 'skipped (', 1)})")
                records.append(_record_line(item.name, "success", summary))
                continue
        passed, seconds = run_item(item, ctx)
        if passed:
            results.append(f"{item.name}: passed ({seconds:.1f} s)")
            records.append(_record_line(item.name, "success", f"passed in {seconds:.1f} s"))
        else:
            failed = True
            results.append(f"{item.name}: FAILED -> .dev/logs/{item.name}-latest.log")
            records.append(_record_line(item.name, "failure", f"failed in {seconds:.1f} s"))

    report = None
    if only is None:
        write_record(ctx, records)
        if os.environ.get("FREDS_CHECK_REPORTS", "1") != "0":
            _out()
            report = assertion_report(ctx)

    _out()
    _out("===== Check results =====")
    for line in results:
        _out(line)
    if report is not None:
        _out(f"assertions: report only ({report}) -> .dev/logs/assertions-latest.log")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(run(sys.argv[1:]))
