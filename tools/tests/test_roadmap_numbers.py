"""Roadmap numbering (Spec 004 FR-015, research.md R18, R30, R44): the topics renumbered by Spec 004 keep their new
numbers in the five roadmap documents, and one number never names two topics. Dated history files are not read."""

from __future__ import annotations

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DOCUMENTS = ("TODO.md", "AGENTS.md", "docs/ENV-CHECK.md", "docs/TOOLS.md", "specs/architecture.md")
# Topic -> (new number, aliases as they appear next to "Spec NNN").
TOPICS = {
    "codex collaboration": ("004", ("codex collaboration",)),
    "field of view": ("005", ("field of view",)),
    "enemy ai": ("006", ("enemy ai", "pathfinding")),
    "data layer": ("007", ("data layer",)),
    "inventory": ("008", ("inventory",)),
    "respawn": ("009", ("respawn",)),
    "procedural maps": ("010", ("procedural maps",)),
    "survival": ("011", ("survival",)),
    "base building": ("012", ("base building",)),
    "quests": ("013", ("quests", "dialogue")),
    "save and load": ("014", ("save and load", "save layers", "three-layer saves")),
    "ui / hud": ("015", ("ui / hud", "game-ui-ux")),
}
MENTION = re.compile(r"Spec (\d{3})")


def topics_near(line: str, start: int) -> set[str]:
    window = line[max(0, start - 60):start + 90].lower()
    return {topic for topic, (_, aliases) in TOPICS.items() if any(re.search(rf"\b{re.escape(alias)}\b", window) for alias in aliases)}


def problems(texts: dict[str, str]) -> list[str]:
    found = []
    todo = texts.get("TODO.md", "").lower()
    for topic, (number, _) in TOPICS.items():
        if not re.search(rf"spec {number}\b[^\n]*{re.escape(topic)}", todo):
            found.append(f"TODO.md: Spec {number} {topic} is missing from the roadmap")
    for name, text in texts.items():
        for number_line, line in enumerate(text.splitlines(), 1):
            for match in MENTION.finditer(line):
                near = topics_near(line, match.start())
                if len(near) == 1:
                    topic = near.pop()
                    expected = TOPICS[topic][0]
                    if match.group(1) != expected and int(match.group(1)) >= 4:
                        found.append(f"{name}:{number_line}: Spec {match.group(1)} names {topic}, which is "
                                     f"Spec {expected}")
    return found


class RoadmapNumbersTest(unittest.TestCase):
    def test_repository_documents(self) -> None:
        texts = {name: (ROOT / name).read_text(encoding="utf-8") for name in DOCUMENTS}
        self.assertEqual(problems(texts), [])

    def test_missing_topic_and_old_number_fail(self) -> None:
        todo = "\n".join(f"- Spec {n} {t}" for t, (n, _) in TOPICS.items())
        self.assertEqual(problems({"TODO.md": todo}), [])
        without = todo.replace("- Spec 008 inventory", "")
        self.assertIn("TODO.md: Spec 008 inventory is missing from the roadmap", problems({"TODO.md": without}))
        old = problems({"TODO.md": todo, "docs/TOOLS.md": "chosen in Spec 012 by dialogue support"})
        self.assertEqual(old, ["docs/TOOLS.md:1: Spec 012 names quests, which is Spec 013"])

    def test_one_number_for_two_topics_fails(self) -> None:
        todo = "\n".join(f"- Spec {n} {t}" for t, (n, _) in TOPICS.items())
        found = problems({"TODO.md": todo, "AGENTS.md": "Spec 006 inventory"})
        self.assertEqual(found, ["AGENTS.md:1: Spec 006 names inventory, which is Spec 008"])


if __name__ == "__main__":
    unittest.main()
