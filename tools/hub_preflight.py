"""Inspect the external Hub without enrolling, issuing grants or dispatching tasks."""
import argparse
from contextlib import closing
import hashlib
import json
import os
import re
from pathlib import Path
import sqlite3
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
PIN = "ea17fdaa5aa0bc13290b90feb47ce2dcb9d8ccb7"
ORIGINAL_HOOKS = "bf92990caa6143c6d829b51ab25ad9c8e6c36c68ded6e5890bd63ecd4f14e080"
MIGRATED_HOOKS = "4508b5eb64b68a470bcabc71aa586daf5a8ceb28d53eef9ce54e9bdb810b1f75"
ROLES = {
    "\u67b6\u69cb\u8a2d\u8a08": "Claude",
    "\u8a2d\u8a08\u521d\u5be9": "Codex",
    "\u8a2d\u8a08\u8907\u5be9": "Antigravity",
    "\u6e2c\u8a66\u8a2d\u8a08": "Codex",
    "\u5be6\u4f5c": "Claude",
    "\u7a0b\u5f0f\u78bc\u5be9\u67e5": "Codex",
    "\u6e2c\u8a66\u9a57\u6536": "Antigravity",
    "\u4fee\u6b63": "Claude",
    "\u98a8\u96aa\u8907\u67e5": "Antigravity"
}
STAGES = set("init specify clarify plan design tasks analyze testdesign implement review accept close fix retest risk".split())


def role_conflicts(roles, native):
    return [key for key in sorted(roles.keys() | native.keys()) if roles.get(key) != native.get(key)]


def candidate(text):
    """Reproduce the approved four additions without rewriting other Spec Kit settings."""
    if hashlib.sha256(text.encode()).hexdigest() == MIGRATED_HOOKS:
        text = "".join(line for line in text.splitlines(True) if "extension: agent-hub" not in line)
    if hashlib.sha256(text.encode()).hexdigest() != ORIGINAL_HOOKS:
        raise ValueError("review changed Git hooks before generating a preview")
    prior = {}

    def insert(match):
        event, phase, stage = match.groups()
        prior[event] = match.group()
        action = "before" if phase == "before" else "run"
        return (match.group() + '  - {extension: agent-hub, command: '
                f'"python -B checkpoints.py {action} {stage}", enabled: true, optional: false, priority: 20}}\n')

    preview = re.sub(r"(?ms)^  ((before|after)_(specify|plan)):\n.*?(?=^  \w+:|\Z)", insert, text)
    if hashlib.sha256(preview.encode()).hexdigest() != MIGRATED_HOOKS:
        raise ValueError("unexpected hook migration")
    return preview, prior


def native_issues(report, expected):
    fields = {"CHECKPOINT_UNKNOWN": "checkpoint_reason", "INVENTORY_UNKNOWN": "inventory_reason",
              "BATCH_STOP": "batch_reason"}
    issues = []
    for entry in report["blockers"]:
        code = entry["code"]
        if code in fields:
            reason = report.get(fields[code])
            if not isinstance(reason, str) or not re.fullmatch("[A-Z_]{1,48}", reason):
                reason = "UNKNOWN"
            code = f"{code} ({reason})"
        issues.append(f"native {code}")
    if report.get("version") != PIN or report.get("project") != expected:
        issues.append("native version or project mismatch")
    if report.get("roles") != "MATCH":
        issues.append("native role validation")
    if report.get("pending"):
        issues.append("native work pending")
    if report.get("static") is not True or report.get("code") != "STATIC_OK":
        issues.append("native onboarding incomplete")
    return issues


def problems(info, config, expected):
    issues = []
    if info.get("workspace") != expected or config.get("project_id") != expected:
        issues.append("workspace")
    if (config.get("state") != "STATUS" or config.get("activation") != "ACTIVE"
            or config.get("source") != "SQLITE" or config.get("pending") != []):
        issues.append("workflow")
    if info.get("state") != "READY" or info.get("mode") != "stages" or role_conflicts(info.get("roles") or {}, ROLES):
        issues.append("assignments")
    scan = info.get("assignment_scan", {})
    if (scan.get("coverage") != "complete" or scan.get("blocked") is not False
            or scan.get("conflicts") != [] or scan.get("skipped") != []):
        issues.append("assignment scan")
    return issues


def binding_errors(config, spec):
    if not config:
        return ["missing checkpoint enrollment"]
    issues = []
    if config.get("spec") != spec or config.get("mode") != "spec":
        issues.append("spec")
    pins = config.get("runners", {})
    if not STAGES.issubset(pins):
        issues.append("runners")
    for stage, (name, fingerprint) in pins.items():
        path = Path(name)
        if (not path.is_absolute() or path.resolve().is_relative_to(ROOT) or not path.is_file()
                or hashlib.sha256(path.read_bytes()).hexdigest() != fingerprint):
            issues.append("runner pin " + stage)
    return issues


def digest(value):
    return hashlib.sha256(json.dumps(value, sort_keys=True).encode()).hexdigest()


def checkpoint_issues(hub, branch, location):
    if not (hub / "local/dispatch.db").is_file():
        return ["missing checkpoint database"]
    issues = []
    stat = ROOT.stat()
    identity = digest([stat.st_dev, stat.st_ino])
    uri = (hub / "local/dispatch.db").as_uri() + "?mode=ro"
    with closing(sqlite3.connect(uri, uri=True)) as db:
        if not db.execute("SELECT 1 FROM sqlite_master WHERE type='table' AND name='cp_root'").fetchone():
            return ["missing checkpoint enrollment"]
        rows = db.execute("SELECT identity,location,config FROM cp_root WHERE identity=? OR location=?",
                          (identity, digest(location))).fetchall()
        if rows and (len(rows) != 1 or rows[0][:2] != (identity, digest(location))):
            raise ValueError("checkpoint root mismatch")
        binding = json.loads(rows[0][2]) if rows else None
        issues.extend(binding_errors(binding, branch))
        if binding:
            key = digest([binding["id"], branch, binding["spec"], 1])
            row = db.execute("SELECT data FROM cp_state WHERE partition=?", (key,)).fetchone()
            state = json.loads(row[0]) if row else {"next": "init"}
            print("Next checkpoint:", state.get("next"))
            if state.get("active") or state.get("hold") or state.get("next") not in STAGES:
                issues.append("inspect checkpoint state")
            if not (Path.home() / ".agent-hub/research" / key / "policy.json").is_file():
                issues.append("missing research policy")
    return issues


def onboarding_command(hub, inventory, ledger):
    """Use the formal batch validator when a ledger is explicitly requested."""
    command = [sys.executable, "-X", "utf8", "-B", str(hub / "onboarding.py"), "preflight", str(ROOT)]
    for flag, path in (("--inventory", inventory), ("--ledger", ledger)):
        if path is not None:
            command.extend([flag, str(path.resolve())])
    return command


def project_command(hub, branch, inventory):
    command = [sys.executable, "-E", "-s", "-B", "-X", "utf8", str(hub / "hub_operator.py"),
               "doctor", str(ROOT), "--spec", branch]
    if inventory is not None:
        command.extend(["--inventory", str(inventory.resolve())])
    return command


def inspect(hub, caller, inventory=None, ledger=None):
    def git(root, *args):
        return subprocess.check_output(["git", *args], cwd=root, timeout=20).decode().strip()

    if os.getenv("FRED_HANDOFF") or os.getenv("FRED_BRIDGE_CHILD"):
        raise ValueError("nested review")
    if (hub.is_relative_to(ROOT) or git(hub, "rev-parse", "HEAD") != PIN
            or git(hub, "status", "--porcelain", "--untracked-files=all")):
        raise ValueError(f"use a clean external checkout at {PIN}")
    branch = git(ROOT, "symbolic-ref", "--short", "HEAD")
    if branch in ("main", "develop") or not (ROOT / "specs" / branch / "spec.md").is_file():
        raise ValueError("expected the current work branch and matching draft")
    command = [sys.executable, "-B", str(hub / "start_hub.py"), "--caller", caller, "--project", str(ROOT)]

    def read(*args):
        return json.loads(subprocess.check_output([*command, *args], cwd=ROOT, timeout=60))

    info = read("--private-output")
    config = read("--workflow-config", "status")
    location = os.path.normcase(str(ROOT))
    expected = "project-" + hashlib.sha256(location.encode()).hexdigest()[:16]
    issues = problems(info, config, expected)
    print("Workflow:", config.get("activation"), config.get("source"), "mode:", info.get("mode"))
    print("Assignment checks:", issues or "OK")
    single = ledger is None
    command = (project_command(hub, branch, inventory) if single
               else onboarding_command(hub, inventory, ledger))
    result = subprocess.run(command, cwd=ROOT, stdout=subprocess.PIPE, timeout=60)
    report = json.loads(result.stdout)
    if not isinstance(report, dict):
        raise ValueError("invalid Hub report")
    blocked_exit = 1 if single else 2
    if result.returncode and not (result.returncode == blocked_exit and report.get("code") == "BLOCKED"):
        result.check_returncode()
    if single:
        print("Project installation:", report.get("direct"), "shared entries:", report.get("shared_inventory_reason"))
        print("Enrollment:", report.get("checkpoint_reason"), "stage:", report.get("stage"))
        if report.get("scope") != "PROJECT" or report.get("batch") != "NOT_REQUESTED":
            issues.append("expected single project report")
        if report.get("direct") != "MATCH":
            issues.append("direct installation not verified")
        if (report.get("checkpoint_reason") != "BOUND"
                or report.get("enrollment", {}).get("state") != "ENROLLED"):
            issues.append("project enrollment not verified")
    else:
        print("Formal batch validation")
    issues.extend(native_issues(report, expected))
    print("Native roles:", report.get("roles"))
    issues.extend(checkpoint_issues(hub, branch, location))
    # Use the pinned release's parser in isolation. Never run the hooks here.
    probe = """import sys,pathlib
sys.path.insert(0,sys.argv[1])
import research_client as client
text=sys.stdin.buffer.read().decode('utf-8-sig')
for stage in ('specify','plan'):
    try: client._hook_commands(text,stage)
    except client.ResearchError: print(stage)
"""
    def validate(text):
        return subprocess.check_output([sys.executable, "-I", "-B", "-c", probe, str(hub)],
                                       input=text.encode(), cwd=ROOT, timeout=20)

    text = (ROOT / ".specify/extensions.yml").read_text(encoding="utf-8-sig")
    hooks = validate(text)
    if hooks:
        try:
            preview, preserved = candidate(text)
        except ValueError:
            issues.append("hook drift: review .specify/extensions.yml before migration")
        else:
            if validate(preview):
                issues.append("candidate rejected by native hook parser")
            else:
                print("In-memory hook proposal parsed. Preserve Git feature creation before activation.")
                print("Preserved Git entries:", ", ".join(preserved))
    issues.extend("research hooks " + stage for stage in hooks.decode().splitlines())
    for issue in issues:
        print("BLOCKED:", issue)
    if not issues:
        print("Static checks passed. Native checkpoint, review and quota approval still required.")
    return int(bool(issues))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--hub", type=Path, required=True)
    parser.add_argument("--inventory", type=Path)
    parser.add_argument("--ledger", type=Path, help="Require formal batch validation instead of project mode")
    parser.add_argument("--caller", choices=sorted(set(ROLES.values())), required=True)
    args = parser.parse_args()
    try:
        sys.exit(inspect(args.hub.resolve(strict=True), args.caller, args.inventory, args.ledger))
    except (OSError, ValueError, TypeError, KeyError, sqlite3.Error, subprocess.SubprocessError) as error:
        sys.exit(f"Hub inspection stopped ({type(error).__name__}). Check clean Hub at {PIN}, paths and workflow.")
