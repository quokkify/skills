# Releases and dependency updates

This repository releases through the branch flow of the `quokkify/ci-kit` toolkit and uses Renovate for pinned GitHub Actions updates. The workflows rendered by the toolkit's Copier template are the exception to Renovate's ownership: the toolkit owns the versions inside them and delivers them through `copier update`.

## Release flow

`dev` is the default branch and `main` always holds the last release.

1. Open pull requests against `dev` with a Conventional Commit title. The scope is optional:

   ```text
   type(optional-scope): short summary
   ```

2. Squash-merge the pull request into `dev`. The squash commit title must remain conventional.
3. To cut a release, run the `Release` workflow on `dev`; it supports a dry run. It creates `release/X.Y.Z` with a `chore(release): X.Y.Z` commit that writes `CHANGELOG.md`, and opens the `Release X.Y.Z` pull request into `main`.
4. Review the release pull request and merge it into `main` with a merge commit, not a squash.
5. The merge tags `vX.Y.Z`, creates the GitHub Release and opens a `back-merge/vX.Y.Z` pull request into `dev`, which merges by itself.

The details of each step and the recovery procedures are in the "Releasing" chapter of the [toolkit reference](../ci-kit.md); they are not repeated here.

A `Release` run finds something to release when there is at least one commit of type `feat`, `fix`, `deps`, `perf`, `refactor`, `revert`, or `chore` since the last tag, or a breaking change. The version follows Conventional Commits, with `bump_minor_pre_major` set to `false`:

- a breaking change (`!` after the type, or a `BREAKING CHANGE:` footer) produces a major release, including below `1.0.0`;
- `feat(scope): ...` produces a minor release;
- every other releasable type produces a patch release;
- `docs`, `ci`, `build`, `test`, and `style` do not create a release by themselves.

The `PR Title` workflow enforces the title format before merge; it skips release and back-merge pull requests opened from this repository. When squash merging, verify the final commit title in GitHub: the release reads the squash commit's title for the version bump, and the pull request's title and body for the notes.

`scripts/sync-shared-skills.sh` installs from `main`, so a merged change reaches installed copies with the next release.

## Renovate flow

`.github/renovate.json` was generated from the Copier answers and is owned by this repository from then on; the template does not rewrite it. It extends the shared public base and GitHub Actions presets, which is how toolkit-owned Renovate policy reaches this repository. Renovate opens its pull requests against `dev` and keeps immutable action SHAs current while preserving readable version comments.

Renovate is disabled for the workflow paths the template owns, including `.github/workflows/release.yml`. Without that exclusion the same pin has two owners: Renovate moves it, the next `copier update` lands on the moved pin, and the update conflicts in a file this repository never edited. Versions inside those files change only when the template is updated.

The `Renovate Config` workflow runs:

- when `.github/renovate.json` or its validation workflow changes;
- weekly, to detect incompatibility with newer Renovate versions;
- manually through `workflow_dispatch`.

It executes `renovate-config-validator --strict .github/renovate.json`. Renovate pull requests must pass the normal repository checks before merge. Major dependency updates still require explicit review; do not bypass branch protection or security review for an automated update.

## Toolkit references

Every workflow that calls `quokkify/ci-kit` references it at the version recorded as `toolkit_version` in `.copier-answers.release.yml`, in one of two accepted forms:

- the exact release tag, for example `@v3.2.1` — what the template renders, and what every consumer that calls the toolkit's release workflow uses;
- a full 40-character commit digest carrying that tag as a comment, for example `@7bc13e13… # v3.2.1`.

The template-owned check in `.github/workflows/validate.yml` enforces this across every workflow, and `tests/test_release_configuration.py` asserts it for the release caller. A tag is mutable and a digest is not, so the digest form remains available for a deliberate, hand-maintained pin. It is not the default here: [ADR-0002](../adr/0002-reference-project-toolkit-by-release-tag.md) records why this repository references the toolkit by tag and what that trades away.

## Configuration files

- `.copier-answers.release.yml` — release flow, bump policy, and releasable commit types, answered once and rendered by the template;
- `.ci/modules/release.yml` — the same release settings in the form the toolkit's tooling reads;
- `.github/workflows/release.yml` — template-owned caller for the toolkit's reusable release workflows;
- `.github/workflows/pr-title.yml` — Conventional Commit title validation;
- `.github/renovate.json` — project-owned Renovate configuration extending the shared presets;
- `.github/workflows/renovate-config.yml` — strict Renovate configuration validation.
