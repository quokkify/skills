from __future__ import annotations

import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


SCRIPT = Path(__file__).parents[1] / "skills/repository/clean-merge-audit/scripts/merge_audit.py"
NUMBERS = "== same new line on both sides, with a number"
OTHERS = "== same new line on both sides, without a number"


class CleanMergeAuditTests(unittest.TestCase):
    def setUp(self) -> None:
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.repo = Path(directory.name)
        self.env = {
            **os.environ,
            "GIT_CONFIG_GLOBAL": os.devnull,
            "GIT_CONFIG_SYSTEM": os.devnull,
            "GIT_AUTHOR_NAME": "Example",
            "GIT_AUTHOR_EMAIL": "example@example.com",
            "GIT_COMMITTER_NAME": "Example",
            "GIT_COMMITTER_EMAIL": "example@example.com",
        }
        self.git("init", "-q", "-b", "main")

    def git(self, *args: str) -> str:
        done = subprocess.run(
            ["git", *args], cwd=self.repo, env=self.env, check=True, capture_output=True, text=True
        )
        return done.stdout

    def commit(self, branch: str, files: dict[str, str | None]) -> None:
        for name, text in files.items():
            path = self.repo / name
            if text is None:
                path.unlink()
                continue
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", f"change on {branch}")

    def branches(self, base: dict, ours: dict, theirs: dict) -> None:
        self.commit("main", base)
        for branch, files in (("ours", ours), ("theirs", theirs)):
            self.git("switch", "-q", "-c", branch, "main")
            self.commit(branch, files)
        self.git("switch", "-q", "ours")

    def audit(self, *args: str, folder: str = ".") -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [sys.executable, str(SCRIPT), *args],
            cwd=self.repo / folder,
            env=self.env,
            capture_output=True,
            encoding="utf-8",
        )

    def section(self, title: str, *args: str, folder: str = ".") -> list[str]:
        done = self.audit(*args, folder=folder)
        self.assertEqual(done.returncode, 0, done.stderr)
        lines = done.stdout.splitlines()
        self.assertIn(title, lines)
        rest = lines[lines.index(title) + 1 :]
        end = next((at for at, line in enumerate(rest) if line.startswith("== ")), len(rest))
        return [line for line in rest[:end] if line]

    def test_one_version_number_for_two_formats_is_found(self) -> None:
        self.branches(
            {"wire.py": "VERSION = 4\n\nFIELDS = ['a']\n"},
            {"wire.py": "VERSION = 5\n\nFIELDS = ['a']\nLEFT = 'b'\n"},
            {"wire.py": "VERSION = 5\n\nimport os\nFIELDS = ['a']\n"},
        )
        self.git("merge", "-q", "theirs", "-m", "merge")
        # Git says nothing about it, which is why the script exists.
        self.assertEqual(self.git("show", "--remerge-diff", "--format=", "HEAD"), "")
        self.assertEqual(self.section(NUMBERS, "HEAD^1", "HEAD^2"), ["wire.py: VERSION = 5"])

    def test_lines_without_a_number_stand_apart(self) -> None:
        self.branches(
            {"app.py": "first\n\nlast\n"},
            {"app.py": "first\nimport shared\n\nlast\nours\n"},
            {"app.py": "theirs\nfirst\nimport shared\n\nlast\n"},
        )
        self.assertEqual(self.section(NUMBERS, "ours", "theirs"), [])
        self.assertEqual(self.section(OTHERS, "ours", "theirs"), ["app.py: import shared"])

    def test_a_line_that_the_merge_lost_is_named_with_its_side(self) -> None:
        self.branches(
            {"rules.py": "base\n"},
            {"rules.py": "base\nlimit_ours()\n"},
            {"rules.py": "base\nlimit_theirs()\n"},
        )
        self.git("merge", "-q", "-X", "ours", "theirs", "-m", "merge")
        args = ("HEAD^1", "HEAD^2", "--result", "HEAD")
        self.assertEqual(self.section("== added by HEAD^1, missing in the result", *args), [])
        self.assertEqual(
            self.section("== added by HEAD^2, missing in the result", *args), ["rules.py: limit_theirs()"]
        )

    def test_a_file_that_the_merge_dropped_is_lost_as_a_whole(self) -> None:
        self.branches({"a.py": "base\n"}, {"a.py": "base\nours\n"}, {"a.py": "base\ntheirs\n"})
        self.git("merge", "-q", "-X", "ours", "theirs", "-m", "merge")
        self.git("rm", "-q", "a.py")
        self.git("commit", "-q", "--amend", "-m", "merge")
        args = ("HEAD^1", "HEAD^2", "--result", "HEAD")
        self.assertEqual(self.section("== added by HEAD^1, missing in the result", *args), ["a.py: ours"])

    def test_unusual_names_and_lines_are_kept_as_they_are(self) -> None:
        name = "odd | & ü name.txt"
        self.branches({name: "base\n"}, {name: "base\n++ 7\n"}, {name: "base\n++ 7\n\nmore\n"})
        self.assertEqual(self.section(NUMBERS, "ours", "theirs"), [f"{name}: ++ 7"])

    def test_a_side_that_contains_the_other_is_refused(self) -> None:
        # Regression guard: after the merge commit both lists were empty, which read as a pass.
        self.branches({"v": "1\n"}, {"v": "2\n", "a": "a\n"}, {"v": "2\n", "b": "b\n"})
        self.git("merge", "-q", "theirs", "-m", "merge")
        for args in (("ours", "theirs"), ("theirs", "ours"), ("ours", "ours"), ("ours", "HEAD")):
            with self.subTest(args=args):
                done = self.audit(*args)
                self.assertEqual(done.returncode, 2)
                self.assertEqual(done.stdout, "")
                self.assertIn("already contains", done.stderr)
        self.assertEqual(self.section(NUMBERS, "HEAD^1", "HEAD^2"), ["v: 2"])

    def test_a_rebase_that_dropped_a_repair_in_a_merge_commit_is_audited(self) -> None:
        # Regression guard: the old tip contains the base branch, and the audit was refused.
        self.branches({"v": "1\n"}, {"v": "2\n", "a": "a\n"}, {"v": "2\n", "b": "b\n"})
        self.git("merge", "-q", "--no-commit", "theirs")
        self.commit("ours", {"v": "3\n"})
        before = self.git("rev-parse", "ours").strip()
        self.git("rebase", "-q", "theirs")
        args = (before, "theirs", "--result", "ours")
        self.assertEqual(self.section(f"== added by {before}, missing in the result", *args), ["v: 3"])
        self.assertEqual(self.section(f"== {before} already contains theirs, no second side to compare", *args), [])
        self.assertEqual(self.audit(before, "theirs", "--result", before).returncode, 2)

    def test_an_unfinished_merge_can_be_audited(self) -> None:
        self.branches({"v": "1\n"}, {"v": "2\n"}, {"v": "2\n"})
        self.git("merge", "-q", "--no-commit", "theirs")
        self.assertEqual(self.section(NUMBERS, "HEAD", "MERGE_HEAD"), ["v: 2"])

    def test_a_file_of_one_side_that_the_merge_dropped_is_lost(self) -> None:
        self.branches({"a": "base\n"}, {"a": "ours\n"}, {"test_new.py": "def test_new(): pass\n"})
        self.git("merge", "-q", "-s", "ours", "theirs", "-m", "merge")
        self.assertEqual(
            self.section("== added by HEAD^2, missing in the result", "HEAD^1", "HEAD^2", "--result", "HEAD"),
            ["test_new.py: def test_new(): pass"],
        )

    def test_one_of_two_equal_lines_can_be_lost(self) -> None:
        self.branches(
            {"a": "one\n\ntwo\n"}, {"a": "one\ncheck()\n\ntwo\ncheck()\n"}, {"a": "zero\none\n\ntwo\n"}
        )
        self.git("merge", "-q", "--no-commit", "theirs")
        self.commit("ours", {"a": "zero\none\ncheck()\n\ntwo\n"})
        args = ("HEAD^1", "HEAD^2", "--result", "HEAD")
        self.assertEqual(self.section("== added by HEAD^1, missing in the result", *args), ["a: check()"])

    def test_a_line_that_only_moved_or_was_indented_is_not_lost(self) -> None:
        self.branches({"a": "one\n"}, {"a": "one\ncheck()\n"}, {"b": "b\n"})
        self.git("merge", "-q", "--no-commit", "theirs")
        self.commit("ours", {"a": "  check()\r\none\n"})
        args = ("HEAD^1", "HEAD^2", "--result", "HEAD")
        self.assertEqual(self.section("== added by HEAD^1, missing in the result", *args), [])

    def test_a_squashed_result_can_be_audited(self) -> None:
        self.branches({"a": "1\n"}, {"b": "kept\nlost\n"}, {"c": "c\n"})
        self.git("switch", "-q", "-c", "landed", "theirs")
        self.commit("landed", {"b": "kept\n"})
        self.assertEqual(
            self.section("== added by ours, missing in the result", "ours", "theirs", "--result", "landed"),
            ["b: lost"],
        )

    def test_the_configuration_of_the_user_does_not_change_the_answer(self) -> None:
        self.branches(
            {"wire.txt": "VERSION = 4\n", "sub/x": "x\n", ".gitattributes": "*.txt diff=loud\n"},
            {"wire.txt": "VERSION = 5\nours\n"},
            {"wire.txt": "VERSION = 5\n\ntheirs\n"},
        )
        self.git("merge", "-q", "-X", "ours", "theirs", "-m", "merge")
        for key, value in {
            "diff.relative": "true",
            "diff.external": "false",
            "diff.loud.textconv": "tr a-z A-Z <",
            "diff.noprefix": "true",
            "diff.renames": "copies",
            "color.ui": "always",
        }.items():
            self.git("config", key, value)
        args = ("HEAD^1", "HEAD^2", "--result", "HEAD")
        self.assertEqual(self.section(NUMBERS, *args, folder="sub"), ["wire.txt: VERSION = 5"])
        self.assertEqual(self.section("== added by HEAD^1, missing in the result", *args, folder="sub"), [])
        self.assertEqual(
            self.section("== added by HEAD^2, missing in the result", *args, folder="sub"), ["wire.txt: theirs"]
        )

    def test_a_submodule_is_compared_by_its_commit(self) -> None:
        pointers = {"main": "1" * 40, "ours": "2" * 40, "theirs": "3" * 40}
        modules = '[submodule "lib"]\n\tpath = lib\n\turl = ./lib\n\tignore = all\n'
        self.branches({".gitmodules": modules}, {"b": "b\n"}, {"c": "c\n"})
        self.git("config", "diff.submodule", "log")
        self.git("config", "diff.ignoreSubmodules", "all")
        for branch, pointer in pointers.items():
            self.git("switch", "-q", branch)
            if branch != "main":
                self.git("rebase", "-q", "main")
            self.git("update-index", "--add", "--cacheinfo", f"160000,{pointer},lib")
            self.git("commit", "-q", "-m", "pointer")
        tree = self.git("rev-parse", "ours^{tree}").strip()
        merge = self.git("commit-tree", tree, "-p", "ours", "-p", "theirs", "-m", "merge").strip()
        args = ("ours", "theirs", "--result", merge)
        self.assertEqual(self.section("== added by ours, missing in the result", *args), [])
        self.assertEqual(
            self.section("== added by theirs, missing in the result", *args),
            ["c: c", f"lib: Subproject commit {pointers['theirs']}"],
        )

    def test_names_are_not_read_as_patterns(self) -> None:
        base = {"a*b": "1\n", "aXb": "1\n", ":x": "1\n"}
        self.branches(base, {"a*b": "2\n", "aXb": "3\n", ":x": "4\n"}, {"a*b": "3\n", "aXb": "3\n", ":x": "4\n"})
        self.assertEqual(self.section(NUMBERS, "ours", "theirs"), [":x: 4", "aXb: 3"])

    def test_a_name_that_is_not_utf_8_is_compared(self) -> None:
        self.branches({"a": "1\n"}, {"b": "b\n"}, {"c": "c\n"})
        blob = self.git("hash-object", "-w", "a").strip()
        for branch in ("ours", "theirs"):
            self.git("switch", "-q", branch)
            entry = f"100644 {blob}\tcaf".encode() + b"\xe9\n"
            subprocess.run(
                ["git", "update-index", "--index-info"], cwd=self.repo, env=self.env, input=entry, check=True
            )
            self.git("commit", "-q", "-m", "name")
            self.git("reset", "-q", "--hard", "HEAD~1")
            self.git("update-ref", f"refs/heads/named-{branch}", "HEAD@{1}")
        self.assertEqual(self.section(NUMBERS, "named-ours", "named-theirs"), ["caf\\udce9: 1"])

    def test_a_file_that_became_a_link_has_no_header_in_the_list(self) -> None:
        self.branches({"a": "1\n"}, {"b": "b\n"}, {"c": "c\n"})
        for branch in ("ours", "theirs"):
            self.git("switch", "-q", branch)
            (self.repo / "a").unlink()
            (self.repo / "a").symlink_to("target2")
            self.git("commit", "-qam", "link")
        self.assertEqual(self.section(NUMBERS, "ours", "theirs"), ["a: target2"])
        self.assertEqual(self.section(OTHERS, "ours", "theirs"), [])

    def test_branches_that_merged_each_other_before(self) -> None:
        self.branches({"v": "1\n"}, {"v": "1\nours\n"}, {"w": "theirs\n"})
        ours, theirs = self.git("rev-parse", "ours", "theirs").split()
        self.git("merge", "-q", theirs, "-m", "first")
        self.git("switch", "-q", "theirs")
        self.git("merge", "-q", ours, "-m", "second")
        self.commit("theirs", {"v": "2\nours\n"})
        self.git("switch", "-q", "ours")
        self.commit("ours", {"v": "2\nours\nmore\n"})
        self.assertEqual(len(self.git("merge-base", "--all", "ours", "theirs").split()), 2)
        for args in (("ours", "theirs"), ("theirs", "ours")):
            with self.subTest(args=args):
                self.assertEqual(self.section(NUMBERS, *args), ["v: 2"])
                self.assertEqual(self.section(OTHERS, *args), [])

    def test_histories_without_a_common_commit_are_an_error(self) -> None:
        self.branches({"a": "1\n"}, {"a": "2\n"}, {"a": "3\n"})
        self.git("switch", "-q", "--orphan", "other")
        self.commit("other", {"a": "4\n"})
        done = self.audit("ours", "other")
        self.assertEqual(done.returncode, 2)
        self.assertIn("no common commit", done.stderr)

    def test_an_unknown_revision_is_an_error(self) -> None:
        self.branches({"a": "1\n"}, {"a": "2\n"}, {"a": "3\n"})
        for args in (("ours", "nowhere"), ("ours", "theirs", "--result", "nowhere")):
            with self.subTest(args=args):
                done = self.audit(*args)
                self.assertEqual(done.returncode, 2)
                self.assertIn("nowhere", done.stderr)


if __name__ == "__main__":
    unittest.main()
