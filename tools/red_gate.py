"""Capture red observations privately and verify changed tests against a proposed Git tree."""
import argparse
import ast
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import unittest
import uuid
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
STORE = ROOT / ".dev/red"


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, stderr=subprocess.PIPE)


def ref(*args):
    return git(*args).decode().strip()


def sha(data):
    return hashlib.sha256(data).hexdigest()


def relative(name):
    return (ROOT / name).resolve().relative_to(ROOT).as_posix()


def functions(name, data):
    """Map suite-local identities to source including decorators and GDScript annotations."""
    text = data.decode("utf-8-sig").replace("\r\n", "\n")
    lines = text.splitlines(keepends=True)
    result = {}
    if name.endswith(".gd"):
        # Mask comments and literals before looking for top-level declarations.
        literal = re.compile(r"""#[^\n]*|('{3}|"{3}|'|")(?:\\.|(?!\1).)*?\1""", re.S)
        masked = literal.sub(lambda m: re.sub(r"[^\n]", " ", m[0]), text).splitlines()
        for i, line in enumerate(masked):
            match = re.match(r"^func\s+(test_\w+)\s*\(", line)
            if match:
                start = i
                while start and lines[start - 1].startswith("@"):
                    start -= 1
                end = i + 1
                while end < len(masked) and not re.match(r"^[a-zA-Z_@]", masked[end]):
                    end += 1
                result[match[1]] = "".join(lines[start:end]).rstrip()
    else:
        for cls in ast.parse(text, filename=name).body:
            if isinstance(cls, (ast.FunctionDef, ast.AsyncFunctionDef)) and cls.name.startswith("test"):
                start = min(x.lineno for x in [cls, *cls.decorator_list]) - 1
                result[cls.name] = "".join(lines[start:cls.end_lineno])
            if not isinstance(cls, ast.ClassDef):
                continue
            for fn in cls.body:
                if isinstance(fn, (ast.FunctionDef, ast.AsyncFunctionDef)) and fn.name.startswith("test"):
                    start = min(x.lineno for x in [fn, *fn.decorator_list]) - 1
                    result[f"{cls.name}.{fn.name}"] = "".join(lines[start:fn.end_lineno])
    return result


def changed(base, tree):
    roots = ["--", "tests/", "tools/tests/"]
    args = ["diff", "--name-only", "-z", "--no-renames", "--diff-filter=AMT", base]
    paths = set(git(*args, *([tree] if tree else []), *roots).decode().split("\0"))
    if not tree:
        paths.update(git("ls-files", "--others", "--exclude-standard", "-z", *roots).decode().split("\0"))
    previous = set(git("ls-tree", "-rz", "--name-only", base, *roots).decode().split("\0"))
    result = {}
    for name in sorted(paths):
        if not ((name.startswith("tests/") and name.endswith(".gd")) or
                (name.startswith("tools/tests/") and name.endswith(".py"))):
            continue
        data = git("show", f"{tree}:{name}") if tree else (ROOT / name).read_bytes()
        old = functions(name, git("show", f"{base}:{name}")) if name in previous else {}
        required = {key for key, source in functions(name, data).items() if old.get(key) != source}
        if required:
            result[name] = sha(data.replace(b"\r\n", b"\n")), required
    return result


class Outcomes(unittest.TextTestResult):
    def __init__(self, *args):
        super().__init__(*args)
        self.outcomes = {}

    def addSuccess(self, test):
        super().addSuccess(test)
        self.outcomes[test.id().split(".", 1)[1]] = "pass"

    def addFailure(self, test, err):
        super().addFailure(test, err)
        self.outcomes[test.id().split(".", 1)[1]] = "fail"

    def addSubTest(self, test, subtest, err):
        super().addSubTest(test, subtest, err)
        if err and issubclass(err[0], test.failureException):
            self.outcomes[test.id().split(".", 1)[1]] = "fail"


def gd_results(path, suite):
    root = ET.parse(path).getroot()
    results = {}
    seen = set()
    for group in root.iter("testsuite"):
        if f"{group.get('package')}/{group.get('name')}.gd" != suite:
            continue
        for case in group.findall("testcase"):
            name = case.attrib["name"]
            if name in seen:
                raise ValueError(f"{suite}: ambiguous test identity {name}")
            seen.add(name)
            if case.find("error") is not None:
                raise ValueError(f"{suite}: fix test errors before recording")
            if case.find("skipped") is None:
                results[case.attrib["name"]] = "fail" if case.find("failure") is not None else "pass"
    return results


def observe(suite):
    if suite.endswith(".py"):
        tests = unittest.defaultTestLoader.discover(str(Path(suite).parent), pattern=Path(suite).name)
        run = unittest.TextTestRunner(resultclass=Outcomes, verbosity=2).run(tests)
        if run.errors or run.unexpectedSuccesses:
            raise ValueError(f"{suite}: fix test errors first")
        return run.outcomes
    reports = ROOT / ".dev/reports/gdunit"
    before = {p: p.stat().st_mtime_ns for p in reports.glob("*/results.xml")}
    proc = subprocess.run([sys.executable, "tools/run_gdunit.py"])
    fresh = [p for p in reports.glob("*/results.xml") if before.get(p) != p.stat().st_mtime_ns]
    if proc.returncode == 0 or len(fresh) != 1:
        raise ValueError(f"{suite}: need one fresh failing GdUnit report")
    return gd_results(fresh[0], suite)


def record(args, branch, base, required):
    suite = relative(args.suite)
    if suite not in required or not args.reason.strip():
        raise ValueError(f"{suite}: supply a changed test suite and explain the intended failure")
    fingerprint, names = required[suite]
    core = sorted({relative(p) for p in args.core})
    if any(not p.startswith("scripts/core/") for p in core):
        raise ValueError("Use --core scripts/core/<file>")
    head = ref("rev-parse", "HEAD")
    outcomes = observe(suite)
    failed = sorted(k for k in names if outcomes.get(k) == "fail")
    if not failed:
        raise ValueError(f"{suite}: no changed test failed an assertion. Reproduce the missing behavior first")
    green = {}
    for item in args.green:
        name, _, reason = item.partition("=")
        if name not in names or outcomes.get(name) != "pass" or not reason.strip():
            raise ValueError(f"{name}: use --green TEST=reason only for a passing changed test")
        green[name] = reason.strip()
    if (ref("rev-parse", "HEAD") != head or ref("branch", "--show-current") != branch
            or changed(base, None).get(suite) != (fingerprint, names)):
        raise ValueError("Revision changed during run. Repeat the observation")
    data = dict(branch=branch, head=head, time=datetime.now(timezone.utc).isoformat(),
                suite=suite, sha256=fingerprint, core=core, reason=args.reason.strip(), failed=failed, green=green)
    STORE.mkdir(parents=True, exist_ok=True)
    dest = STORE / (uuid.uuid4().hex + ".json")
    with dest.open("x", encoding="utf-8") as output:
        json.dump(data, output, indent=2)
    print(f"Recorded {dest.relative_to(ROOT)}: {failed}")


def coverage(branch, required, path):
    missing = {name: tests.copy() for name, (_, tests) in required.items()}
    for file in STORE.glob("*.json") if required else ():
        try:
            data = json.loads(file.read_bytes())
            if data["branch"] != branch or data["suite"] not in required:
                continue
            suite = data["suite"]
            fingerprint, tests = required[suite]
            if data["sha256"] != fingerprint:
                continue
            failed, green = data["failed"], data["green"]
            datetime.fromisoformat(data["time"])
            if (not isinstance(failed, list) or not failed or not set(failed).issubset(tests)
                    or not isinstance(green, dict) or set(green).intersection(failed)
                    or not isinstance(data["core"], list) or not data["reason"].strip()
                    or any(not text.strip() for text in green.values())
                    or not re.fullmatch("[0-9a-f]{40,64}", data["head"])):
                raise ValueError("invalid record")
            if subprocess.run(["git", "merge-base", "--is-ancestor", data["head"], "HEAD"],
                              capture_output=True).returncode:
                continue
            if path and path in data["core"]:
                return
            missing[suite].difference_update(failed, green)
        except (ValueError, KeyError, TypeError, AttributeError, OSError):
            raise ValueError(f"{file.name}: invalid record. Restore your red evidence backup") from None
    if path:
        raise ValueError(f"{path}: no matching red run. Use tools/red_gate.py record SUITE --core {path} --reason WHY")
    uncovered = [f"{suite}: {test}" for suite, tests in missing.items() for test in sorted(tests)]
    if uncovered:
        raise ValueError("Missing evidence. Run tools/red_gate.py record SUITE --reason WHY before implementation\n"
                         + "\n".join(uncovered))
    print("Red evidence complete")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(required=True, dest="action")
    sub.add_parser("hook")
    sub.add_parser("guard").add_argument("path")
    sub.add_parser("check").add_argument("--tree")
    capture = sub.add_parser("record")
    capture.add_argument("suite")
    capture.add_argument("--reason", required=True)
    capture.add_argument("--core", action="append", default=[])
    capture.add_argument("--green", action="append", default=[])
    args = parser.parse_args()
    try:
        path = None
        if args.action == "hook":
            data = json.load(sys.stdin)
            if data["tool_name"] not in ("Write", "Edit", "MultiEdit"):
                return 0
            target = (Path(data.get("cwd") or ROOT) / data["tool_input"]["file_path"]).resolve()
            if not target.is_relative_to(ROOT / "scripts/core"):
                return 0
            path = relative(target)
        if args.action == "guard":
            path = relative(args.path)
        os.chdir(ROOT)
        branch = ref("symbolic-ref", "--short", "HEAD")
        parents = ["HEAD"]
        merge = Path(ref("rev-parse", "--git-path", "MERGE_HEAD"))
        if merge.exists():
            for parent in merge.read_text(encoding="ascii").splitlines():
                if not re.fullmatch("[a-f0-9]{40,64}", parent):
                    raise ValueError("Invalid merge parent")
                parents.append(parent)
        # Git compares develop with the hypothetical merge of all proposed parents.
        base = ref("merge-base", "develop", *parents)
        tree = getattr(args, "tree", None)
        if tree and (not re.fullmatch("[a-f0-9]{40,64}", tree) or ref("cat-file", "-t", tree) != "tree"):
            raise ValueError("Invalid proposed tree. Refresh the index")
        required = changed(base, tree)
        if args.action == "record":
            record(args, branch, base, required)
        else:
            coverage(branch, required, path)
        return 0
    except (OSError, ValueError, KeyError, TypeError, SyntaxError, ET.ParseError, subprocess.SubprocessError) as exc:
        print(f"[red-evidence] {exc}. Check the branch, develop base and suite files.", file=sys.stderr)
        return 2 if args.action == "hook" else 1


if __name__ == "__main__":
    sys.exit(main())
