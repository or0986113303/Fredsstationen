"""Review relay tests use disposable repositories and simulated CLI processes."""
import contextlib
import io
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import review_call as call

HEADER = "| ID | Severity | Location | Scenario | Expected | Observed | Suggested test | Status |"
TABLE = HEADER + "\n" + "| --- " * 8 + "|"
ROW = "| C01 | High | spec | input | yes | no | check | Open |"


class ReviewTest(unittest.TestCase):
    def setUp(self):
        stack = contextlib.ExitStack()
        self.addCleanup(stack.close)
        self.root = Path(stack.enter_context(tempfile.TemporaryDirectory())).resolve()
        stack.enter_context(contextlib.chdir(self.root))
        stack.enter_context(patch.dict(os.environ, FRED_HANDOFF="", FRED_BRIDGE_CHILD="",
                                       FRED_CODEX_CLI=sys.executable, FRED_CLAUDE_CLI=sys.executable))
        self.git("init", "-q", "-b", "004-test")
        Path(".gitignore").write_text(".dev/\n")
        self.git("add", ".gitignore")
        self.git("-c", "user.name=Test", "-c", "user.email=1+test@users.noreply.github.com",
                 "-c", "commit.gpgsign=false", "-c", "core.hooksPath=.empty", "commit", "-qm", "init")
        self.folder = self.root / ".dev/reviews"
        self.reply = "Reviewed\n```text\n" + TABLE + "\n" + ROW + "\n```"
        self.effect = None
        self.calls = []
        stack.enter_context(patch.object(call, "invoke", side_effect=self.fake))

    def git(self, *args):
        return subprocess.check_output(["git", *args], text=True).strip()

    def fake(self, args, **kwargs):
        self.calls.append((args, kwargs))
        if self.effect:
            self.effect()
        if "-o" in args:
            Path(args[args.index("-o") + 1]).write_text(self.reply, encoding="utf-8")
            return ""
        import json
        return json.dumps({"result": self.reply})

    def run_call(self, agent="codex"):
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
            result = call.main(["--reviewer", agent, "--stage", "expectations",
                                "--ask", "Inspect coverage", "--scope", "spec.md"])
        self.output = out.getvalue()
        return result

    def test_profiles_and_history(self):
        for agent in ("codex", "claude", "codex"):
            self.assertEqual(self.run_call(agent), 0, self.output)
            notice = self.root / ".dev/handoff" / f"{agent}.json"
            self.assertIn(f"expectations-{len(self.calls)}.md", notice.read_text())
            args, kwargs = self.calls[-1]
            self.assertEqual(kwargs["env"]["FRED_HANDOFF"], "review")
            self.assertEqual(kwargs["cwd"], self.root)
            self.assertIn("Inspect coverage", str(args))
            self.assertIn("spec.md", str(args))
            if agent == "codex":
                self.assertEqual(args[1:12], ["exec", "-C", str(self.root), "-s", "read-only",
                    "--ephemeral", "-c", "mcp_servers={}", "-c", 'web_search="disabled"', "-o"])
            else:
                self.assertEqual(args[1], "-p")
                self.assertEqual(args[3:], ["--output-format", "json", "--permission-mode", "dontAsk",
                    "--tools", "Read,Grep,Glob", "--setting-sources", "", "--strict-mcp-config"])
                self.assertIn("expectations-1.md", args[2])
                self.assertIn("expectations-1-response.md", args[2])
            if len(self.calls) == 1:
                (self.folder / "004-test-expectations-1-response.md").write_text("Accepted")
                self.reply = self.reply.replace(ROW, ROW + "\n" + ROW.replace("C01", "C02"))
            else:
                self.reply = self.reply.split("\n| C02")[0] + "\n```"
        self.assertIn("Escalate: C01", self.output)
        self.assertNotIn("C02", self.output)
        report = (self.folder / "004-test-expectations-3.md").read_text()
        self.assertIn("Round 3 | expectations review by codex", report)
        self.assertIn(self.git("rev-parse", "HEAD"), report)
        self.assertRegex(report, "worktree [0-9a-f]{64}")

    def test_changed_untracked_content_and_branch(self):
        Path("spec.md").write_text("old")
        self.effect = lambda: Path("spec.md").write_text("new")
        self.assertEqual(self.run_call(), 3)
        self.effect = lambda: self.git("branch", "-m", "004-other")
        self.assertEqual(self.run_call(), 3)
        self.assertFalse(list(self.folder.glob("*.md")))

    def test_clean_review_is_recorded(self):
        self.reply = "clean\n```text\n" + TABLE + "\n```"
        self.assertEqual(self.run_call(), 0, self.output)
        self.assertIn("Open: none", self.output)
        self.assertTrue((self.folder / "004-test-expectations-1.md").exists())

    def test_index_only_change_is_detected(self):
        Path("spec.md").write_text("staged")
        self.git("add", "spec.md")
        Path("spec.md").write_text("working")

        def restage():
            Path("spec.md").write_text("other")
            self.git("add", "spec.md")
            Path("spec.md").write_text("working")

        self.effect = restage
        self.assertEqual(self.run_call(), 3)

    def test_empty_invalid_and_errors(self):
        for self.reply in ("missing", "ok\n```text\n" + TABLE.splitlines()[0] + "\n| bad |\n```"):
            self.assertEqual(self.run_call(), 4)
        for error in (FileNotFoundError(), subprocess.TimeoutExpired("fake", 1),
                      subprocess.CalledProcessError(1, "fake")):
            self.effect = lambda: (_ for _ in ()).throw(error)
            self.assertEqual(self.run_call(), 2)
        self.assertEqual(len(self.calls), 5)
        self.assertFalse(list(self.folder.glob("*.md")))

    def test_refusals(self):
        with patch.dict(os.environ, FRED_HANDOFF="review"):
            self.assertEqual(self.run_call(), 2)
        for name in ("develop", "main"):
            self.git("branch", "-m", name)
            self.assertEqual(self.run_call(), 2)
        with contextlib.chdir(self.root.parent):
            self.assertEqual(self.run_call(), 2)
        self.assertFalse(self.calls)

    def test_exclusive(self):
        self.folder.mkdir(parents=True)
        dest = self.folder / "004-test-expectations-1.md"
        self.effect = lambda: dest.write_text("first")
        self.assertEqual(self.run_call(), 2)
        self.assertEqual(dest.read_text(), "first")

    def test_spec_kit_review_points(self):
        root = Path(call.__file__).resolve().parents[1]
        for skill, stage in zip(("specify", "analyze", "implement"), call.STAGES, strict=True):
            path = Path("skills") / f"speckit-{skill}" / "SKILL.md"
            content = (root / ".claude" / path).read_text(encoding="utf-8")
            self.assertEqual(content.count(f"tools/review_call.py --reviewer REVIEWER --stage {stage} "), 1)
            self.assertIn("Skip under FRED_HANDOFF", content)
            self.assertEqual(content, (root / ".agents" / path).read_text(encoding="utf-8"))
