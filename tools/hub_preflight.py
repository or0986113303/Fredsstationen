"""Inspect the external Hub without enrolling, issuing grants or dispatching tasks."""
import argparse
import ast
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
PIN = "94a45b4378768f6ae3d373ce84af94177caf8711"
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
    """Return an in-memory proposal and every displaced entry. Never activate the proposal."""
    prior = {}
    for stage in ("specify", "plan"):
        for event, action in (("before", "before"), ("after", "run")):
            key = f"{event}_{stage}"
            matches = list(re.finditer(rf"(?m)^  {key}:\n.*?(?=^  \w+:|\Z)", text, re.S))
            if len(matches) != 1:
                raise ValueError(f"ambiguous hook {key}")
            match = matches[0]
            entry = match.group()
            feature = key == "before_specify"
            command = "speckit.git.feature" if feature else "speckit.git.commit"
            if (entry.count("- extension:") != 1 or "  - extension: git\n" not in entry
                    or f"    command: {command}\n" not in entry
                    or f"    enabled: {str(feature).lower()}\n" not in entry):
                raise ValueError(f"custom hook {key} needs manual review")
            prior[key] = entry
            replacement = (f'  {key}:\n    - {{extension: agent-hub, command: '
                           f'"python -B checkpoints.py {action} {stage}", optional: false}}\n')
            text = text[:match.start()] + replacement + text[match.end():]
    return text, prior


def problems(info, config, expected):
    issues = []
    if info.get("workspace") != expected or config.get("project_id") != expected:
        issues.append("workspace")
    if (config.get("state") != "STATUS" or config.get("activation") != "ACTIVE"
            or config.get("source") != "SQLITE" or config.get("pending") != []):
        issues.append("workflow")
    if info.get("state") != "READY" or info.get("mode") != "stages" or info.get("roles") != ROLES:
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


def inspect(hub, caller):
    def git(root, *args):
        return subprocess.check_output(["git", *args], cwd=root, timeout=20).decode().strip()

    if os.getenv("FRED_HANDOFF") or os.getenv("FRED_BRIDGE_CHILD"):
        raise ValueError("nested review")
    if (hub.is_relative_to(ROOT) or git(hub, "rev-parse", "HEAD") != PIN
            or git(hub, "status", "--porcelain", "--untracked-files=all")):
        raise ValueError("use a clean external v2026.12.28 checkout")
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
    module = ast.parse((hub / "role_workflow.py").read_text(encoding="utf-8"))
    native, = [ast.literal_eval(node.value) for node in module.body if isinstance(node, ast.Assign)
               and any(isinstance(t, ast.Name) and t.id == "STAGES" for t in node.targets)]
    labels = dict(zip(ROLES, ("architecture", "first review", "second review", "test design",
                              "implementation", "code review", "acceptance", "fix", "risk"), strict=True))
    for key in role_conflicts(info["roles"], native):
        issues.append(f"native {labels.get(key, 'unknown')} requires {native.get(key)}, project has {info['roles'].get(key)}")
    stat = ROOT.stat()
    identity = digest([stat.st_dev, stat.st_ino])
    uri = (hub / "local/dispatch.db").as_uri() + "?mode=ro"
    with closing(sqlite3.connect(uri, uri=True)) as db:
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
        preview, displaced = candidate(text)
        if validate(preview):
            issues.append("candidate rejected by native hook parser")
        else:
            print("In-memory hook proposal parsed. Preserve Git feature creation before activation.")
            print("Displaced entries:", ", ".join(displaced))
    issues.extend("research hooks " + stage for stage in hooks.decode().splitlines())
    for issue in issues:
        print("BLOCKED:", issue)
    if not issues:
        print("Static checks passed. Native checkpoint, review and quota approval still required.")
    return int(bool(issues))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--hub", type=Path, required=True)
    parser.add_argument("--caller", choices=sorted(set(ROLES.values())), required=True)
    args = parser.parse_args()
    try:
        sys.exit(inspect(args.hub.resolve(strict=True), args.caller))
    except (OSError, ValueError, TypeError, KeyError, sqlite3.Error, subprocess.SubprocessError) as error:
        sys.exit(f"Hub inspection stopped ({type(error).__name__}). Check version, paths, project and workflow.")
