"""Tests of tools/agent_setup_check.py (Spec 004 research.md R2, R44): a throwaway tree built from a valid minimum,
then broken one rule at a time. The last test runs the check on the real repository."""

from __future__ import annotations

import json
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))

import agent_setup_check as check  # noqa: E402

INCLUDE = "@" + "AGENTS.md"
CLAUDE_MD = INCLUDE + "\n\nIntro.\n\n## Claude Code hooks\n\nx\n\n## Output style\n\nx\n\n## Godot MCP server\n\nx\n"
TRAILERS = ("Co-Authored-By: Claude <model name> <noreply" + "@anthropic.com>\n"
            "Co-Authored-By: Codex <noreply" + "@openai.com>\nWriter: owner\n")
AGENTS_MD = (
    "# Guide\n\nReply in Traditional Chinese; files are English. Branches are `NNN-slug`. Run "
    "`py -3.15 tools/check.py`. Commit only when the owner asks.\n\nSee [the todo](TODO.md) and "
    "[web](https://example.com) and `[code](missing.md)`.\n\n```\n[block](missing.md)\n```\n\n"
    f"## Commits\n\n{TRAILERS}\n## Collaboration\n\nRoles, review points.\n\n"
    "## Agent specifics\n\n### Claude Code\n\nx\n\n### Codex\n\nManual fallbacks: x\n\n"
    "## Shared working rules\n\n1. a\n2. b\n3. c\n4. d\n5. e\n6. f\n"
)
ROW = "| {e} | {a} | f | {cap} | {t} | {ev} | {fb} |\n"


def guard_table(status: str = "in progress", skip: tuple[str, str] | None = None, **override: str) -> str:
    rows = ""
    for event in check.EVENTS:
        for agent in ("claude", "codex"):
            if (event, agent) == skip:
                continue
            cells = {"e": event, "a": agent, "cap": "automatic" if agent == "claude" else "manual",
                     "t": "n/a" if agent == "claude" else "no", "ev": "seen", "fb": "self-check"}
            if (event, agent) == ("Stop", "codex"):
                cells.update(override)
            rows += ROW.format(**cells)
    return (f"# Evidence\n\nStatus: {status}\n\n| Event | Agent | Function | Capability | Trusted | Evidence | "
            f"Fallback |\n| --- | --- | --- | --- | --- | --- | --- |\n{rows}")


class AgentSetupCheckTest(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.write("CLAUDE.md", CLAUDE_MD)
        self.write("AGENTS.md", AGENTS_MD)
        self.write("TODO.md", "x")
        for name in check.SKILLS:
            for folder in (".claude/skills", ".agents/skills"):
                self.write(f"{folder}/{name}/SKILL.md", f"skill {name}\n")
        self.write("tools/codex_probe.py", "")
        self.write(".codex/hooks.json", json.dumps({"hooks": {"Stop": [{"hooks": [
            {"type": "command", "command": "py -3.15 -c \"import codex_probe\""}]}]}}))
        self.write(check.EVIDENCE, guard_table())

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def write(self, path: str, text: str | bytes) -> None:
        file = self.root / path
        file.parent.mkdir(parents=True, exist_ok=True)
        if isinstance(text, bytes):
            file.write_bytes(text)
        else:
            file.write_text(text, encoding="utf-8", newline="\n")

    def problems(self) -> str:
        return "\n".join(check.check(self.root))

    def test_valid_tree_passes(self) -> None:
        self.assertEqual(self.problems(), "")

    def test_include_line(self) -> None:
        self.write("CLAUDE.md", CLAUDE_MD.replace(INCLUDE, "Nothing"))
        self.assertIn("CLAUDE.md has no @AGENTS.md line", self.problems())
        self.write("CLAUDE.md", "```\n" + INCLUDE + "\n```\n")
        self.assertIn("CLAUDE.md has no @AGENTS.md line", self.problems())

    def test_include_inside_tilde_or_indented_code(self) -> None:
        body = CLAUDE_MD.replace(INCLUDE + "\n", "")
        for wrapped in ("~~~\n" + INCLUDE + "\n~~~\n", "    " + INCLUDE + "\n"):
            with self.subTest(wrapped=wrapped):
                self.write("CLAUDE.md", wrapped + body)
                self.assertIn("CLAUDE.md has no @AGENTS.md line", self.problems())

    def test_missing_skill_file_and_unexpected_skill(self) -> None:
        for folder in (".claude/skills", ".agents/skills"):
            (self.root / folder / "speckit-plan/SKILL.md").unlink()
            self.write(f"{folder}/speckit-plan/notes.md", "x")
            self.write(f"{folder}/extra-skill/SKILL.md", "x")
        text = self.problems()
        self.assertIn("speckit-plan is missing", text)
        self.assertIn("extra-skill is not in the expected inventory", text)

    def test_missing_evidence_or_codex_hooks(self) -> None:
        (self.root / check.EVIDENCE).unlink()
        (self.root / ".codex/hooks.json").unlink()
        text = self.problems()
        self.assertIn(f"{check.EVIDENCE} is missing", text)
        self.assertIn(".codex/hooks.json is missing", text)

    def test_heading_outside_the_allowed_list(self) -> None:
        self.write("CLAUDE.md", CLAUDE_MD + "\n## Git Branches\n\nx\n")
        self.assertIn("CLAUDE.md: heading 'Git Branches' belongs in AGENTS.md", self.problems())

    def test_links(self) -> None:
        self.write("AGENTS.md", AGENTS_MD + "\n[gone](docs/gone.md) [anchor](docs/gone.md#part) [ok](TODO.md#x)\n")
        text = self.problems()
        self.assertIn("AGENTS.md: link to docs/gone.md does not exist", text)
        self.assertEqual(text.count("docs/gone.md"), 2)
        self.assertNotIn("missing.md", text)
        self.assertNotIn("example.com", text)

    def test_size_limit_counts_bytes(self) -> None:
        letter = chr(0x78BA).encode("utf-8")
        base = AGENTS_MD.encode("utf-8")
        fill = check.MAX_BYTES - len(base)
        self.write("AGENTS.md", base + letter * (fill // 3) + b"x" * (fill % 3))
        self.assertNotIn("bytes", self.problems())
        self.write("AGENTS.md", base + letter * (fill // 3) + b"x" * (fill % 3 + 1))
        self.assertIn(f"AGENTS.md has {check.MAX_BYTES + 1} bytes", self.problems())

    def test_required_sections_and_facts(self) -> None:
        for removed in ("## Collaboration", "### Codex", "Writer: owner", "6. f", "py -3.15 tools/check.py"):
            with self.subTest(removed=removed):
                self.write("AGENTS.md", AGENTS_MD.replace(removed, ""))
                self.assertIn("AGENTS.md lacks", self.problems())

    def test_skills(self) -> None:
        shutil.rmtree(self.root / ".claude/skills/speckit-plan")
        shutil.rmtree(self.root / ".agents/skills/speckit-plan")
        self.assertIn("speckit-plan is missing", self.problems())
        self.tearDown()
        self.setUp()
        (self.root / ".agents/skills/speckit-plan").rename(self.root / ".agents/skills/speckit-plans")
        self.assertIn(".agents/skills differs from .claude/skills", self.problems())
        self.tearDown()
        self.setUp()
        self.write(".agents/skills/speckit-tasks/SKILL.md", "skill speckit-tasks!\n")
        self.assertIn("speckit-tasks/SKILL.md", self.problems())

    def test_codex_hooks(self) -> None:
        self.write(".codex/hooks.json", "{not json")
        self.assertIn(".codex/hooks.json does not parse", self.problems())
        self.write(".codex/hooks.json", json.dumps({"hooks": {"Stop": [{"hooks": [
            {"type": "command", "command": "py -c \"import gone_module\""}]}]}}))
        self.assertIn("names tools/gone_module.py, which does not exist", self.problems())

    def test_evidence_table(self) -> None:
        cases = {
            "missing Stop/codex": guard_table(skip=("Stop", "codex")),
            "unknown capability": guard_table(cap="sometimes"),
            "no evidence": guard_table(ev=" "),
            "no trust state": guard_table(t=" "),
            "no fallback": guard_table(fb=" "),
        }
        for expected, text in cases.items():
            with self.subTest(expected=expected):
                self.write(check.EVIDENCE, text)
                self.assertIn(expected, self.problems())
        duplicate = guard_table() + ROW.format(e="Stop", a="codex", cap="manual", t="no", ev="x", fb="x")
        self.write(check.EVIDENCE, duplicate)
        self.assertIn("Stop/codex is listed twice", self.problems())
        self.write(check.EVIDENCE, guard_table(cap="unverified"))
        self.assertEqual(self.problems(), "")
        self.write(check.EVIDENCE, guard_table(status="final", cap="unverified"))
        self.assertIn("unverified with Status: final", self.problems())

    def test_real_repository(self) -> None:
        self.assertEqual(check.check(TOOLS.parent), [])


if __name__ == "__main__":
    unittest.main()
