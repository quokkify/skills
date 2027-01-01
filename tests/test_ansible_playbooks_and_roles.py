from __future__ import annotations

import hashlib
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SKILL_DIR = ROOT / "skills" / "devops" / "ansible-playbooks-and-roles"
SKILL = SKILL_DIR / "SKILL.md"
UPSTREAM = SKILL_DIR / "references" / "upstream.md"
NOTICES = ROOT / "THIRD_PARTY_NOTICES.md"

MAX_SKILL_LINES = 330
RUNTIME_SPECIFIC = ("CLAUDE_SKILL_DIR", "when_to_use", "$ARGUMENTS", "uvx ", "npx ")
ROW = re.compile(r"^\| `([^`]+)` \| (?:`[^`]+`|none) \| (adapted|unchanged|new) \| (?:`([0-9a-f]{64})`|n/a) \|$")


def frontmatter(text: str) -> dict[str, str]:
    block = text.split("---\n", 2)[1]
    return dict(line.strip().split(": ", 1) for line in block.splitlines() if ": " in line)


class AnsiblePlaybooksAndRolesTests(unittest.TestCase):
    def setUp(self) -> None:
        self.skill = SKILL.read_text(encoding="utf-8")
        self.upstream = UPSTREAM.read_text(encoding="utf-8")
        self.files = sorted(
            path.relative_to(SKILL_DIR).as_posix() for path in SKILL_DIR.rglob("*") if path.is_file()
        )
        self.rows = {
            match.group(1): (match.group(2), match.group(3))
            for line in self.upstream.splitlines()
            if (match := ROW.match(line))
        }

    def test_description_is_a_real_single_line(self) -> None:
        description = frontmatter(self.skill)["description"].strip('"')

        self.assertGreater(len(description), 200)
        self.assertLessEqual(len(description), 1024)
        self.assertTrue(description.startswith("Use when "))

    def test_skill_carries_no_runtime_specific_constructs(self) -> None:
        for path in SKILL_DIR.rglob("*.md"):
            if path == UPSTREAM:
                continue  # it names the removed constructs in its list of adaptations
            text = path.read_text(encoding="utf-8")
            for token in RUNTIME_SPECIFIC:
                self.assertNotIn(token, text, f"{path.relative_to(ROOT)} contains {token!r}")

    def test_skill_names_no_sibling_skill(self) -> None:
        self.assertNotRegex(self.skill, r"\*\*(devops|coding|containers)\*\* skill")
        self.assertNotIn("## Integration", self.skill)

    def test_skill_stays_within_the_line_budget(self) -> None:
        self.assertLessEqual(len(self.skill.splitlines()), MAX_SKILL_LINES)

    def test_every_reference_is_linked_from_the_skill(self) -> None:
        for name in self.files:
            if name == "SKILL.md":
                continue
            self.assertIn(f"]({name})", self.skill, f"{name} is not linked from SKILL.md")

    def test_every_file_has_a_provenance_row(self) -> None:
        self.assertEqual(sorted(self.rows), self.files)

    def test_unchanged_files_match_their_recorded_checksum(self) -> None:
        # Guards against silent drift from the recorded state; it cannot prove equality with upstream itself.
        unchanged = {name: digest for name, (status, digest) in self.rows.items() if status == "unchanged"}

        self.assertEqual(len(unchanged), 6)
        for name, digest in unchanged.items():
            actual = hashlib.sha256((SKILL_DIR / name).read_bytes()).hexdigest()
            self.assertEqual(actual, digest, f"{name} differs from upstream; mark it adapted in upstream.md")

    def test_notice_and_pinned_commit_agree_everywhere(self) -> None:
        source = frontmatter(self.skill)["source"]
        commit = re.search(r"/tree/([0-9a-f]{40})/", source)
        notices = NOTICES.read_text(encoding="utf-8")

        self.assertIsNotNone(commit)
        self.assertEqual(frontmatter(self.skill)["license"], "MIT")
        for text in (self.upstream, notices):
            self.assertIn(commit.group(1), text)
            self.assertIn("Copyright (c) 2026 Anton Zinovyev", text)
            self.assertIn("The above copyright notice and this permission notice shall be included", text)
        for name, (status, _) in self.rows.items():
            if status != "new":
                self.assertIn(f"skills/devops/ansible-playbooks-and-roles/{name}", notices)


if __name__ == "__main__":
    unittest.main()
