"""Checks for the mr-description helper scripts and the skill's public boundary."""

from __future__ import annotations

import importlib.util
import json
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SKILL_DIR = ROOT / "skills" / "repository" / "mr-description"
RUBRIC = SKILL_DIR / "scripts" / "rubric.py"
MR_LOG = SKILL_DIR / "scripts" / "mr_log.py"
FIXTURES = ROOT / "tests" / "fixtures" / "mr_description"
SKILL_MD = SKILL_DIR / "SKILL.md"
CATALOG = ROOT / "docs" / "skill-catalog.md"
SKILL_DESCRIPTION = (
    "Write or rewrite a GitLab merge request description that a reviewer can read in a minute — "
    "compact, outcome first, checked by a rubric and a cold reader, and improved over time from "
    "the author's own edits."
)
MACHINE_PATHS = ("/Users/", "/home/")
EMAIL_RE = re.compile(
    r"(?<![A-Za-z0-9._%+:/@-])[A-Za-z0-9._%+-]+@([A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+)(?![A-Za-z0-9:-]|\.[A-Za-z0-9])"
)
ALLOWED_EMAIL_DOMAIN = "example.com"


def load_module(name: str, path: Path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    sys.modules[name] = module
    spec.loader.exec_module(module)
    return module


def fixture(name: str) -> str:
    return (FIXTURES / name).read_text(encoding="utf-8")


def codes(items: list[dict]) -> set[str]:
    return {item["code"] for item in items}


class RubricTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.m = load_module("mr_description_rubric", RUBRIC)
        cls.profile = json.loads(fixture("profile.json"))

    def run_cli(self, profile_text: str, text: str) -> subprocess.CompletedProcess:
        with tempfile.TemporaryDirectory() as tmp:
            profile = Path(tmp) / "profile.json"
            draft = Path(tmp) / "draft.md"
            profile.write_text(profile_text, encoding="utf-8")
            draft.write_text(text, encoding="utf-8")
            return subprocess.run(
                [sys.executable, str(RUBRIC), "--profile", str(profile), "--text", str(draft)],
                capture_output=True,
                text=True,
                check=False,
            )

    def test_good_fixture_passes(self) -> None:
        result = self.m.check(fixture("good.md"), self.profile)
        self.assertTrue(result["ok"], result)
        self.assertEqual(result["failures"], [])

    def test_over_word_budget_fails(self) -> None:
        text = "Summary line.\n\n## What changed\n- " + " ".join(["word"] * 130) + "\n"
        result = self.m.check(text, self.profile)
        self.assertFalse(result["ok"])
        self.assertIn("over_budget_words", codes(result["failures"]))

    def test_over_line_budget_fails(self) -> None:
        text = "Summary.\n\n## What changed\n" + "".join(f"- fact {i}\n" for i in range(12))
        result = self.m.check(text, self.profile)
        self.assertIn("over_budget_lines", codes(result["failures"]))

    def test_keep_lines_and_details_not_counted(self) -> None:
        hidden = " ".join(["detail"] * 200)
        text = (
            "Summary line.\n\n## Verification\n- `make test`: green\n\n"
            f"<details><summary>More</summary>\n\n{hidden}\n\n</details>\n\n"
            "Tracker: [CASE-1](https://tracker.example.com/cases/1)\nCloses SHOP-1\n"
        )
        result = self.m.check(text, self.profile)
        self.assertTrue(result["ok"], result)
        self.assertEqual(result["stats"]["visible_lines"], 3)

    def test_headings_count_lines_not_words(self) -> None:
        result = self.m.check("One two three.\n\n## What changed\n- four five\n", self.profile)
        self.assertEqual(result["stats"]["visible_words"], 5)
        self.assertEqual(result["stats"]["visible_lines"], 3)

    def test_dense_bullet_warns_not_fails(self) -> None:
        result = self.m.check(fixture("dense.md"), self.profile)
        self.assertTrue(result["ok"], result)
        self.assertTrue(
            {"bullet_too_long", "bullet_identifiers", "bullet_parenthetical"} <= codes(result["warnings"]),
            result["warnings"],
        )

    def test_too_many_bullets_warns(self) -> None:
        text = "Summary.\n\n## What changed\n" + "".join(f"- fact {i}\n" for i in range(8))
        profile = dict(self.profile, word_budget={"words": 120, "lines": 20})
        self.assertIn("too_many_bullets", codes(self.m.check(text, profile)["warnings"]))

    def test_too_many_bullets_counts_only_first_heading_section(self) -> None:
        text = ("Summary.\n\n## What changed\n" + "".join(f"- fact {i}\n" for i in range(5))
                + "\n## Verification\n" + "".join(f"- check {i}\n" for i in range(3)))
        profile = dict(self.profile, word_budget={"words": 120, "lines": 20})
        self.assertNotIn("too_many_bullets", codes(self.m.check(text, profile)["warnings"]))

    def test_empty_and_duplicate_sections_warn(self) -> None:
        text = "Summary.\n\n## What changed\n\n## Verification\n- ok\n\n## Verification\n- again\n"
        warnings = codes(self.m.check(text, self.profile)["warnings"])
        self.assertIn("empty_section", warnings)
        self.assertIn("duplicate_section", warnings)

    def test_demo_block_dropped_fails(self) -> None:
        result = self.m.check("New short description.\n\nCloses SHOP-42\n", self.profile, fixture("with_demo.md"))
        self.assertIn("marker_block_changed", codes(result["failures"]))

    def test_demo_block_edited_fails(self) -> None:
        result = self.m.check(fixture("demo_edited.md"), self.profile, fixture("with_demo.md"))
        self.assertIn("marker_block_changed", codes(result["failures"]))

    def test_demo_block_moved_passes(self) -> None:
        original = fixture("with_demo.md")
        block = original[original.index("<!-- demo:start -->") : original.index("<!-- demo:end -->") + len("<!-- demo:end -->")]
        text = f"New short description.\n\n## Verification\n- `make test`: green\n\nCloses SHOP-42\n\n{block}\n"
        result = self.m.check(text, self.profile, original)
        self.assertTrue(result["ok"], result)

    def test_kept_line_dropped_fails(self) -> None:
        original = "Old text.\n\nTracker: [CASE-1](https://tracker.example.com/cases/1)\nCloses SHOP-42\n"
        result = self.m.check("New short description.\n\nCloses SHOP-42\n", self.profile, original)
        self.assertFalse(result["ok"])
        self.assertIn("kept_line_dropped", codes(result["failures"]))
        self.assertIn("Tracker: [CASE-1]", " ".join(item["detail"] for item in result["failures"]))

    def test_kept_line_moved_passes(self) -> None:
        original = "Old text.\n\nCloses SHOP-42\n/label ~docs\n"
        result = self.m.check("New short description.\n\n/label ~docs\nCloses SHOP-42\n", self.profile, original)
        self.assertTrue(result["ok"], result)

    def test_kept_line_edited_fails(self) -> None:
        original = "Old text.\n\nCloses SHOP-42\n"
        result = self.m.check("New short description.\n\nCloses SHOP-43\n", self.profile, original)
        self.assertIn("kept_line_dropped", codes(result["failures"]))

    def test_demo_block_not_counted_in_budget(self) -> None:
        result = self.m.check(fixture("with_demo.md"), self.profile)
        self.assertEqual(result["stats"]["visible_lines"], 1)

    def test_unbalanced_marker_fails(self) -> None:
        text = "Summary.\n\n<!-- demo:start -->\nVideo: x\n"
        self.assertIn("marker_block_unbalanced", codes(self.m.check(text, self.profile)["failures"]))

    def test_stop_list_case_insensitive(self) -> None:
        result = self.m.check("Rotated the Internal-Token for the job.\n", self.profile)
        self.assertIn("stop_list_hit", codes(result["failures"]))

    def test_empty_description_fails(self) -> None:
        self.assertIn("empty_description", codes(self.m.check("  \n", self.profile)["failures"]))

    def test_missing_profile_keys_use_defaults(self) -> None:
        result = self.m.check(fixture("good.md"), {})
        self.assertIn("visible_words", result["stats"])

    def test_profile_scalar_keep_lines_rejected(self) -> None:
        for profile in ({"keep_lines": "^Tracker:"}, {"keep_lines": {"a": 1}}):
            with self.assertRaises(self.m.ProfileError):
                self.m.check("Summary.\n", profile)

    def test_profile_bad_stop_list_rejected(self) -> None:
        for profile in ({"stop_list": "xyz"}, {"stop_list": [None, 0]}):
            with self.assertRaises(self.m.ProfileError):
                self.m.check("Summary.\n", profile)

    def test_profile_bad_word_budget_rejected(self) -> None:
        for profile in ({"word_budget": {"words": True}}, {"word_budget": []}):
            with self.assertRaises(self.m.ProfileError):
                self.m.check("Summary.\n", profile)

    def test_only_keep_lines_and_blocks_is_empty(self) -> None:
        text = "Closes SHOP-1\n\n<!-- demo:start -->\nVideo: x\n<!-- demo:end -->\n"
        self.assertIn("empty_description", codes(self.m.check(text, self.profile)["failures"]))

    def test_cli_ok_exit_0_and_json(self) -> None:
        proc = self.run_cli(fixture("profile.json"), fixture("good.md"))
        self.assertEqual(proc.returncode, 0, proc.stderr)
        self.assertTrue(json.loads(proc.stdout)["ok"])

    def test_cli_failure_exit_1(self) -> None:
        proc = self.run_cli(fixture("profile.json"), "   ")
        self.assertEqual(proc.returncode, 1)
        self.assertFalse(json.loads(proc.stdout)["ok"])

    def test_bad_regex_exit_2(self) -> None:
        proc = self.run_cli(json.dumps({"keep_lines": ["("]}), fixture("good.md"))
        self.assertEqual(proc.returncode, 2)
        self.assertTrue(proc.stderr.strip())
        self.assertNotIn("Traceback", proc.stderr)

    def test_bad_profile_json_exit_2(self) -> None:
        proc = self.run_cli("{", fixture("good.md"))
        self.assertEqual(proc.returncode, 2)
        self.assertNotIn("Traceback", proc.stderr)


class LogTests(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.state = self.root / "state"
        self.draft = self.root / "draft.md"
        self.final = self.root / "final.md"
        self.draft.write_text("one two three four\n", encoding="utf-8")
        self.final.write_text("one two\n", encoding="utf-8")

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def log(self, *args: str) -> subprocess.CompletedProcess:
        return subprocess.run(
            [sys.executable, str(MR_LOG), args[0], "--state-dir", str(self.state), *args[1:]],
            capture_output=True,
            text=True,
            check=False,
        )

    def record(self, branch: str, *, final: Path | None = None, tags: str = "length", mr: str | None = None) -> subprocess.CompletedProcess:
        args = ["record", "--branch", branch, "--size", "medium", "--draft", str(self.draft),
                "--final", str(final or self.final), "--tags", tags, "--rubric", "ok", "--cold-reader", "ok"]
        if mr:
            args += ["--mr", mr]
        return self.log(*args)

    def test_record_then_find_by_branch(self) -> None:
        self.assertEqual(self.record("feat/a").returncode, 0)
        proc = self.log("find", "--branch", "feat/a")
        self.assertEqual(proc.returncode, 0, proc.stderr)
        entry = json.loads(proc.stdout)
        self.assertEqual(entry["branch"], "feat/a")
        self.assertIsNone(entry["mr"])

    def test_attach_then_find_by_mr(self) -> None:
        self.record("feat/a")
        attach = self.log("attach", "--branch", "feat/a", "--mr", "group/app!7")
        self.assertEqual(json.loads(attach.stdout)["attached"], 1)
        entry = json.loads(self.log("find", "--mr", "group/app!7").stdout)
        self.assertEqual(entry["branch"], "feat/a")

    def test_unknown_tag_rejected(self) -> None:
        proc = self.record("feat/a", tags="vibes")
        self.assertEqual(proc.returncode, 2)
        self.assertNotIn("Traceback", proc.stderr)

    def test_edited_flag_and_words(self) -> None:
        self.record("feat/a")
        entry = json.loads(self.log("find", "--branch", "feat/a").stdout)
        self.assertTrue(entry["edited"])
        self.assertEqual(entry["draft_words"], 4)
        self.assertEqual(entry["final_words"], 2)

    def test_unedited_record_has_no_tags(self) -> None:
        self.assertEqual(self.record("feat/a", final=self.draft, tags="").returncode, 0)
        entry = json.loads(self.log("find", "--branch", "feat/a").stdout)
        self.assertFalse(entry["edited"])
        self.assertEqual(entry["tags"], [])

    def test_stats_share_and_tag_counts(self) -> None:
        self.record("feat/a", tags="density")
        self.record("feat/b", tags="length")
        self.record("feat/c", final=self.draft, tags="")
        stats = json.loads(self.log("stats").stdout)
        self.assertEqual(stats["count"], 3)
        self.assertAlmostEqual(stats["accepted_unedited_share"], 1 / 3)
        self.assertEqual(stats["tag_counts"]["density"], 1)
        self.assertEqual(stats["tag_counts"]["length"], 1)

    def test_since_last_retro(self) -> None:
        self.record("feat/a")
        self.record("feat/b")
        self.assertEqual(self.log("mark-retro").returncode, 0)
        self.record("feat/c")
        stats = json.loads(self.log("stats").stdout)
        self.assertEqual(stats["since_last_retro"], 1)
        self.assertEqual(stats["count"], 3)

    def test_slug_stays_inside_state_dir(self) -> None:
        self.assertEqual(self.record("../../etc", mr="group/proj!12").returncode, 0)
        state = self.state.resolve()
        written = [path.resolve() for path in self.root.rglob("*") if path.is_file()]
        outside = [path for path in written if state not in path.parents and path.parent != self.root.resolve()]
        self.assertEqual(outside, [])
        self.assertTrue(any(state / "texts" in path.parents for path in written))

    def test_find_returns_existing_texts_path(self) -> None:
        self.record("feat/a")
        self.log("attach", "--branch", "feat/a", "--mr", "group/app!7")
        entry = json.loads(self.log("find", "--mr", "group/app!7").stdout)
        final = self.state / entry["texts"] / "final.md"
        self.assertEqual(final.read_text(encoding="utf-8"), "one two\n")

    def test_repeated_records_keep_their_own_texts(self) -> None:
        self.record("feat/a")
        second = self.root / "second.md"
        second.write_text("second final\n", encoding="utf-8")
        self.record("feat/a", final=second)
        entries = [json.loads(line) for line in (self.state / "log.jsonl").read_text(encoding="utf-8").splitlines()]
        self.assertNotEqual(entries[0]["texts"], entries[1]["texts"])
        self.assertEqual((self.state / entries[0]["texts"] / "final.md").read_text(encoding="utf-8"), "one two\n")

    def test_colliding_slugs_do_not_share_texts(self) -> None:
        self.record("feat/x")
        other = self.root / "other.md"
        other.write_text("other\n", encoding="utf-8")
        self.record("feat_x", final=other)
        first = json.loads(self.log("find", "--branch", "feat/x").stdout)
        self.assertEqual((self.state / first["texts"] / "final.md").read_text(encoding="utf-8"), "one two\n")

    def test_corrupt_log_lines_are_skipped(self) -> None:
        self.state.mkdir(parents=True)
        (self.state / "log.jsonl").write_text('{"broken\n[1]\n{"branch": "q"}\n', encoding="utf-8")
        self.record("feat/a")
        proc = self.log("stats")
        self.assertEqual(proc.returncode, 0, proc.stderr)
        self.assertNotIn("Traceback", proc.stderr)
        self.assertIn("log.jsonl:1", proc.stderr)
        self.assertEqual(json.loads(proc.stdout)["count"], 2)

    def test_post_edit_records_stay_out_of_success_metrics(self) -> None:
        self.record("feat/a", final=self.draft, tags="")
        proc = self.log("record", "--kind", "post-edit", "--branch", "feat/a", "--draft", str(self.draft),
                        "--final", str(self.final), "--tags", "jargon")
        self.assertEqual(proc.returncode, 0, proc.stderr)
        stats = json.loads(self.log("stats").stdout)
        self.assertEqual(stats["count"], 1)
        self.assertEqual(stats["accepted_unedited_share"], 1.0)
        self.assertEqual(stats["since_last_retro"], 1)
        self.assertEqual(stats["tag_counts"], {"jargon": 1})

    def test_draft_record_still_requires_size(self) -> None:
        proc = self.log("record", "--branch", "feat/a", "--draft", str(self.draft), "--final", str(self.final),
                        "--rubric", "ok", "--cold-reader", "ok")
        self.assertEqual(proc.returncode, 2)

    def test_find_missing_exit_3(self) -> None:
        self.assertEqual(self.log("find", "--branch", "nope").returncode, 3)


class BoundaryTests(unittest.TestCase):
    def public_files(self) -> list[Path]:
        files = [path for path in SKILL_DIR.rglob("*") if path.is_file() and "__pycache__" not in path.parts]
        files += [path for path in FIXTURES.rglob("*") if path.is_file()]
        return files

    def test_frontmatter_description_exact(self) -> None:
        text = SKILL_MD.read_text(encoding="utf-8")
        match = re.match(r"^---\nname: mr-description\ndescription: (.+)\n---\n", text)
        self.assertIsNotNone(match, "frontmatter must declare name and description")
        self.assertEqual(match.group(1), SKILL_DESCRIPTION)

    def test_no_machine_paths_or_real_emails(self) -> None:
        for path in self.public_files():
            text = path.read_text(encoding="utf-8")
            rel = path.relative_to(ROOT)
            for machine_path in MACHINE_PATHS:
                self.assertNotIn(machine_path, text, f"{rel} contains {machine_path}")
            for match in EMAIL_RE.finditer(text):
                self.assertEqual(match.group(1), ALLOWED_EMAIL_DOMAIN, f"{rel}: {match.group(0)}")

    def test_skill_md_references_exist(self) -> None:
        text = SKILL_MD.read_text(encoding="utf-8")
        named = set(re.findall(r"(references/[\w.-]+\.md|scripts/[\w.-]+\.py)", text))
        self.assertTrue({"scripts/rubric.py", "scripts/mr_log.py", "references/description-shape.md",
                         "references/gitlab-api.md", "references/retro.md"} <= named, named)
        for rel in named:
            self.assertTrue((SKILL_DIR / rel).is_file(), rel)

    def test_retro_reference_lists_every_tag(self) -> None:
        log = load_module("mr_description_log", MR_LOG)
        retro = (SKILL_DIR / "references" / "retro.md").read_text(encoding="utf-8")
        for tag in log.TAGS:
            self.assertIn(f"`{tag}`", retro)

    def test_catalog_lists_skill(self) -> None:
        self.assertIn("(../skills/repository/mr-description/SKILL.md)", CATALOG.read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
