"""The agent-setup check item (Spec 004 research.md R2, R44): the shared rule book AGENTS.md, its include in
CLAUDE.md, identical skills for both agents, a readable .codex/hooks.json and the Spec 004 guard table.

Usage: py -3.15 tools/agent_setup_check.py   (exit 1 naming each problem)
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MAX_BYTES = 32_768
CLAUDE_HEADINGS = ("Claude Code hooks", "Output style", "Godot MCP server")
SKILLS = ("speckit-analyze", "speckit-checklist", "speckit-clarify", "speckit-constitution", "speckit-converge",
          "speckit-git-commit", "speckit-git-feature", "speckit-git-initialize", "speckit-git-remote",
          "speckit-git-validate", "speckit-implement", "speckit-plan", "speckit-specify", "speckit-tasks")
# Required text of AGENTS.md: sections, the three writer trailers and the SC-001 answer-key facts.
REQUIRED = ("## Agent specifics", "### Claude Code", "### Codex", "fallbacks", "## Collaboration", "## Commits",
            "## Shared working rules", "Co-Authored-By: Claude <model name> <noreply@anthropic.com>",
            "Co-Authored-By: Codex <noreply@openai.com>", "Writer: owner", "Traditional Chinese", "English",
            "`NNN-slug`", "py -3.15 tools/check.py", "only when the owner asks")
EVIDENCE = "specs/004-codex-collaboration/evidence.md"
EVENTS = ("SessionStart", "UserPromptSubmit", "PreToolUse", "PostToolUse", "Stop", "SessionEnd")
AGENTS = ("claude", "codex")
CAPABILITIES = ("automatic", "manual", "unavailable", "unverified")
LINK = re.compile(r"\[[^\]]*\]\(([^)\s]+)\)")
FENCE = re.compile(r"^\s{0,3}(```|~~~)")


def prose_lines(text: str) -> list[tuple[int, str]]:
    """Lines outside fenced (backtick or tilde) and indented code blocks, with inline code removed."""
    lines, fence = [], None
    for number, line in enumerate(text.splitlines(), 1):
        marker = FENCE.match(line)
        if marker and (fence is None or marker.group(1) == fence):
            fence = None if fence else marker.group(1)
            continue
        if fence is None and not re.match(r"^( {4}|\t)", line):
            lines.append((number, re.sub(r"`[^`]*`", "", line)))
    return lines


def rule_book(root: Path) -> list[str]:
    problems = []
    claude = (root / "CLAUDE.md").read_text(encoding="utf-8")
    prose = prose_lines(claude)
    if not any(line.rstrip() == "@AGENTS.md" for _, line in prose):
        problems.append("CLAUDE.md has no @AGENTS.md line outside code blocks")
    for _, line in prose:
        heading = re.match(r"^#{1,6}\s+(.*\S)", line)
        if heading and heading.group(1) not in CLAUDE_HEADINGS:
            problems.append(f"CLAUDE.md: heading '{heading.group(1)}' belongs in AGENTS.md (allowed: "
                            + ", ".join(CLAUDE_HEADINGS) + ")")
    raw = (root / "AGENTS.md").read_bytes()
    if len(raw) > MAX_BYTES:
        problems.append(f"AGENTS.md has {len(raw)} bytes; the limit is {MAX_BYTES}")
    agents = raw.decode("utf-8", errors="replace")
    for number, line in prose_lines(agents):
        for target in LINK.findall(line):
            if re.match(r"^[a-z][a-z0-9+.-]*:", target, re.IGNORECASE) or target.startswith("#"):
                continue
            path = target.split("#", 1)[0]
            if not (root / path).exists():
                problems.append(f"AGENTS.md: link to {path} does not exist (line {number})")
    problems += [f"AGENTS.md lacks '{text}'" for text in REQUIRED if text not in agents]
    rules = re.search(r"^## Shared working rules\n(.*?)(?=^## |\Z)", agents, re.MULTILINE | re.DOTALL)
    if rules and len(re.findall(r"^\d+\. ", rules.group(1), re.MULTILINE)) != 6:
        problems.append("AGENTS.md lacks the six entries of 'Shared working rules'")
    return problems


def files(folder: Path) -> dict[str, bytes]:
    return {p.relative_to(folder).as_posix(): p.read_bytes() for p in sorted(folder.rglob("*")) if p.is_file()}


def skills(root: Path) -> list[str]:
    problems = []
    claude, agents = root / ".claude/skills", root / ".agents/skills"
    for folder in (claude, agents):
        present = {p.name for p in folder.iterdir() if p.is_dir()} if folder.is_dir() else set()
        name_of = folder.relative_to(root).as_posix()
        problems += [f"{name_of}: skill {name} is missing" for name in SKILLS
                     if name not in present or not (folder / name / "SKILL.md").is_file()]
        problems += [f"{name_of}: skill {name} is not in the expected inventory" for name in sorted(present)
                     if name not in SKILLS]
    left, right = files(claude) if claude.is_dir() else {}, files(agents) if agents.is_dir() else {}
    if left.keys() != right.keys():
        problems.append(".agents/skills differs from .claude/skills in files: "
                        + ", ".join(sorted(left.keys() ^ right.keys())))
    problems += [f".agents/skills differs from .claude/skills in {name}"
                 for name in sorted(left.keys() & right.keys()) if left[name] != right[name]]
    return problems


def codex_hooks(root: Path) -> list[str]:
    path = root / ".codex/hooks.json"
    if not path.exists():
        return [".codex/hooks.json is missing (the probe stays as a diagnostic, research.md R87)"]
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except ValueError as error:
        return [f".codex/hooks.json does not parse: {error}"]
    problems = []
    for groups in data.get("hooks", {}).values():
        for group in groups:
            for hook in group.get("hooks", []):
                for key in ("command", "commandWindows"):
                    for module in re.findall(r"\bimport (\w+)", hook.get(key, "")):
                        if module not in ("os", "subprocess", "sys") and not (root / f"tools/{module}.py").exists():
                            problems.append(f".codex/hooks.json names tools/{module}.py, which does not exist")
    return sorted(set(problems))


def evidence(root: Path) -> list[str]:
    path = root / EVIDENCE
    if not path.exists():
        return [f"{EVIDENCE} is missing"]
    text = path.read_text(encoding="utf-8")
    final = re.search(r"^Status:\s*final\s*$", text, re.MULTILINE) is not None
    problems, seen = [], set()
    for line in text.splitlines():
        cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
        if len(cells) != 7 or cells[0] not in EVENTS or cells[1] not in AGENTS:
            continue
        event, agent, _, capability, trusted, proof, fallback = cells
        pair = f"{event}/{agent}"
        if (event, agent) in seen:
            problems.append(f"{EVIDENCE}: {pair} is listed twice")
        seen.add((event, agent))
        if capability not in CAPABILITIES:
            problems.append(f"{EVIDENCE}: {pair} has an unknown capability '{capability}'")
        if not proof:
            problems.append(f"{EVIDENCE}: {pair} has no evidence")
        if agent == "codex" and not trusted:
            problems.append(f"{EVIDENCE}: {pair} has no trust state")
        if capability in ("manual", "unavailable") and fallback in ("", "none"):
            problems.append(f"{EVIDENCE}: {pair} has no fallback")
        if capability == "unverified" and final:
            problems.append(f"{EVIDENCE}: {pair} is unverified with Status: final")
    problems += [f"{EVIDENCE}: missing {event}/{agent}" for event in EVENTS for agent in AGENTS
                 if (event, agent) not in seen]
    return problems


def check(root: Path) -> list[str]:
    return rule_book(root) + skills(root) + codex_hooks(root) + evidence(root)


def main() -> int:
    problems = check(ROOT)
    for problem in problems:
        print(f"[agent-setup] {problem}")
    if not problems:
        print("[agent-setup] rule book, skills, Codex hooks and evidence are consistent")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
