from __future__ import annotations

import re
import unittest
from pathlib import Path


REPOSITORY_ROOT = Path(__file__).resolve().parents[1]
RELEASE_PLEASE_DIRECTORY = REPOSITORY_ROOT / ".github" / "release-please"
MODULE_PATH = REPOSITORY_ROOT / ".ci" / "modules" / "release.yml"
WORKFLOW_PATH = REPOSITORY_ROOT / ".github" / "workflows" / "release.yml"
ANSWERS_PATH = REPOSITORY_ROOT / ".copier-answers.release.yml"

RELEASE_TYPES = ["feat", "fix", "deps", "perf", "refactor", "revert", "chore"]
TOOLKIT_WORKFLOWS_PREFIX = "quokkify/ci-kit/.github/workflows/"
TOOLKIT_USES_MARKER = f"uses: {TOOLKIT_WORKFLOWS_PREFIX}"
TOOLKIT_REFERENCE = re.compile(rf"uses: {re.escape(TOOLKIT_WORKFLOWS_PREFIX)}(?P<name>release-[a-z-]+\.yml)@")


def toolkit_references(workflow: str) -> list[tuple[str, str, str]]:
    """Return every toolkit release-workflow reference as (workflow, pin, trailing comment)."""
    references = []
    for line in workflow.splitlines():
        stripped = line.lstrip()
        match = TOOLKIT_REFERENCE.match(stripped)
        if match:
            pin = stripped[match.end() :].split()[0]
            references.append((match.group("name"), pin, line.partition("#")[2].strip()))
    return references


def pins_toolkit_version(reference: str, comment: str, version: str) -> bool:
    """Apply the toolkit's pin contract to one reference.

    The reference names ``version`` when it is either that exact tag, or a full
    40-character digest whose trailing comment names that tag.
    """
    if reference == version:
        return True
    return re.fullmatch(r"[0-9a-f]{40}", reference) is not None and comment == version


def references_toolkit_version(workflow: str, version: str) -> bool:
    """Check every toolkit release-workflow reference in ``workflow`` against the contract.

    ``.github/workflows/validate.yml`` applies the same rule to every toolkit
    reference in every workflow and fails on any violation, so a second reference
    on a weaker pin has to fail here too rather than hide behind the first.
    """
    references = toolkit_references(workflow)
    if not references:
        return False
    return all(pins_toolkit_version(reference, comment, version) for _, reference, comment in references)


def with_toolkit_reference(workflow: str, replacement: str) -> str:
    """Rewrite the pin of every toolkit reference in place, keeping the rest of the artifact intact."""
    lines = []
    for line in workflow.splitlines():
        stripped = line.lstrip()
        match = TOOLKIT_REFERENCE.match(stripped)
        if match:
            indent = line[: len(line) - len(stripped)]
            line = f"{indent}{stripped[: match.end()]}{replacement}"
        lines.append(line)
    return "\n".join(lines) + "\n"


class ReleaseConfigurationTests(unittest.TestCase):
    def test_release_settings_are_the_decided_ones(self) -> None:
        answers = ANSWERS_PATH.read_text(encoding="utf-8")
        module = MODULE_PATH.read_text(encoding="utf-8")
        listed_types = "".join(f"  - {name}\n" for name in RELEASE_TYPES)
        quoted_types = "".join(f'  - "{name}"\n' for name in RELEASE_TYPES)

        # ci-kit 5 has one release flow and no longer records the answer; an older template records "branch".
        self.assertNotRegex(answers, r"(?m)^release_(?:flow|mode):(?! branch$)")
        self.assertRegex(answers, r"(?m)^release_bump_minor_pre_major: false$")
        self.assertIn(f"release_types:\n{listed_types}release_version_files: []\n", answers)
        self.assertRegex(module, r"(?m)^flow: branch$")
        self.assertRegex(module, r"(?m)^bump_minor_pre_major: false$")
        self.assertIn(f"release_types:\n{quoted_types}version_files: []\n", module)

    def test_release_please_configuration_is_absent(self) -> None:
        self.assertFalse(RELEASE_PLEASE_DIRECTORY.exists())

    def toolkit_version(self) -> str:
        answers = ANSWERS_PATH.read_text(encoding="utf-8")
        version_match = re.search(r"^toolkit_version: (v\d+\.\d+\.\d+)$", answers, re.MULTILINE)
        self.assertRegex(answers, r"(?m)^module: release$")
        self.assertIsNotNone(version_match)
        assert version_match is not None
        return version_match.group(1)

    def test_release_workflow_calls_the_toolkit_at_the_answered_version(self) -> None:
        workflow = WORKFLOW_PATH.read_text(encoding="utf-8")
        version = self.toolkit_version()

        self.assertEqual(
            sorted(name for name, _, _ in toolkit_references(workflow)),
            [
                "release-back-merge.yml",
                "release-branch.yml",
                "release-branch.yml",
                "release-guard.yml",
                "release-tag.yml",
            ],
            "release.yml must call exactly the toolkit branch-flow release workflows",
        )
        self.assertTrue(
            references_toolkit_version(workflow, version),
            f"release.yml must reference the toolkit at {version}, as that tag or as a "
            "digest whose comment names it",
        )

    def test_pin_contract_accepts_both_forms_the_toolkit_emits(self) -> None:
        # The probes are the committed artifact with only its pin rewritten, so they
        # cannot drift from the file they mirror.
        workflow = WORKFLOW_PATH.read_text(encoding="utf-8")
        version = self.toolkit_version()
        digest = "0" * 40
        other_digest = "1" * 40

        accepted = {
            "exact tag": version,
            "digest carrying the version": f"{digest} # {version}",
            "bumped digest carrying the version": f"{other_digest} # {version}",
        }
        for label, replacement in accepted.items():
            with self.subTest(accepted=label):
                self.assertTrue(
                    references_toolkit_version(with_toolkit_reference(workflow, replacement), version)
                )

        rejected = {
            "mutable branch": "main",
            "another tag": "v0.0.1",
            "truncated digest": f"{digest[:-1]} # {version}",
            "digest without a version comment": digest,
            "digest naming another version": f"{digest} # v0.0.1",
        }
        for label, replacement in rejected.items():
            with self.subTest(rejected=label):
                self.assertFalse(
                    references_toolkit_version(with_toolkit_reference(workflow, replacement), version)
                )

    def test_pin_contract_requires_the_toolkit_release_workflow(self) -> None:
        workflow = WORKFLOW_PATH.read_text(encoding="utf-8")
        version = self.toolkit_version()
        unrelated = workflow.replace(TOOLKIT_WORKFLOWS_PREFIX, "quokkify/other/.github/workflows/")

        self.assertEqual(toolkit_references(unrelated), [])
        self.assertFalse(references_toolkit_version(unrelated, version))

    def test_pin_contract_rejects_a_second_reference_on_a_weaker_pin(self) -> None:
        workflow = WORKFLOW_PATH.read_text(encoding="utf-8")
        version = self.toolkit_version()
        smuggled = f"{workflow}  second:\n    {TOOLKIT_USES_MARKER}release-tag.yml@main\n"

        self.assertTrue(references_toolkit_version(workflow, version))
        self.assertFalse(references_toolkit_version(smuggled, version))

    def test_legacy_release_files_are_absent(self) -> None:
        legacy_paths = (
            REPOSITORY_ROOT / "release-please-config.json",
            REPOSITORY_ROOT / ".release-please-manifest.json",
            REPOSITORY_ROOT / ".github" / "workflows" / "release-please.yml",
        )
        for path in legacy_paths:
            with self.subTest(path=path):
                self.assertFalse(path.exists())


if __name__ == "__main__":
    unittest.main()
