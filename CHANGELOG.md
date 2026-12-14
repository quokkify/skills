# Changelog

## [0.18.0](https://github.com/quokkify/skills/compare/v0.17.0...v0.18.0) (2026-12-14)

<!-- project-toolkit:release-notes v2 source=b787b70f5841d82ee3f7849b51231be86f9b9bf0 -->
**At a glance:** 7 new · 4 fixed · 22 internal

### ✨ New

- **mr-glab-review:** open review comments with status and one action — Review comments drafted by `mr-glab-review` now start with the merge status and the gist, put the one requested action on the second line (`👉`), keep visible text within 60 words, and use one-click suggestion blocks for fixes inside the diff hunk. ([#184](https://github.com/quokkify/skills/pull/184))
- **mr-glab-review:** verify each finding with a subagent before the summary — A reviewer profile can set `brainstorm: auto`: before the summary, every non-mechanical finding is checked by its own subagent for a reusable fix pattern and for whether it is stronger or weaker than drafted, so comments arrive verified instead of one Brainstorm at a time. ([#185](https://github.com/quokkify/skills/pull/185))
- **office-sandbox:** open improvement PRs with a short-lived agent token — The improvement step now also takes its token from a file (`OFFICE_SANDBOX_GH_TOKEN_FILE`, default `~/.secrets/office-sandbox-gh.env`), so a machine can keep a one-hour GitHub App token fresh on a timer. Without a token it never falls back to another login: it reports the proposal as skipped and gives the diff. ([#190](https://github.com/quokkify/skills/pull/190))
- **office-sandbox:** process untrusted office documents in an isolated container — New skill `office-sandbox`: agents process docx, xlsx, pptx and PDF files that came from outside inside a disposable container with no network, through the launcher `office-run`. When the image lacks a package, `office-extend` builds a local derived image from named Debian or PyPI packages. ([#188](https://github.com/quokkify/skills/pull/188))
- **skills:** add a skill that writes short GitLab MR descriptions — New `mr-description` skill: drafts or rewrites a GitLab merge request description a reviewer can read in a minute. Each draft passes a rubric and a cold reader first; it logs how you edit its drafts, and `retro` turns your most frequent edit into one new style rule. ([#183](https://github.com/quokkify/skills/pull/183))
- **skills:** add mr-glab-review ([#167](https://github.com/quokkify/skills/pull/167))
- **skills:** add variant-shootout — New `variant-shootout` skill settles "is this change faster or less flaky than what we have?" with numbers. It runs variants against the baseline in interleaved repeated runs (locally or in CI, across environments), then writes an evidence block for a pull request that never presents unsupported findings as proof. ([#175](https://github.com/quokkify/skills/pull/175))

### 🐛 Fixed

- **bootstrap:** keep repository git hooks running and pin the skills CLI — Installing the shared git hooks no longer silences a repository's own `.git/hooks`: the shared `pre-commit` and `pre-push` now run them after their own checks. `--install-skills` installs the validated local checkout with a pinned `skills` CLI instead of the remote default branch. ([#177](https://github.com/quokkify/skills/pull/177))
- **mr-description:** fail the rubric when a rewrite drops a kept line — Rewriting a merge request description could silently drop a tracker link or closing keyword listed in `keep_lines`. With `--original`, the rubric now fails with `kept_line_dropped` and names the missing line. ([#186](https://github.com/quokkify/skills/pull/186))
- **office-sandbox:** keep the machine's git identity out of proposals — Improvement pull requests from `office-sandbox` used to carry the machine's own git identity, often a person's name and e-mail, into the public repository. Commits now use `OFFICE_SANDBOX_GIT_NAME`/`OFFICE_SANDBOX_GIT_EMAIL` (environment or token file) or a neutral identity. ([#191](https://github.com/quokkify/skills/pull/191))
- **skills:** guard against injected text and keep code out of the queue — Skills that read release notes, comments, MR descriptions, CI logs or page text now treat that text as data: no quoted commands, only cited edits, and a stop on requests outside the task. The skill-promotion queue now refuses `scripts/`, `adapters/` and `.github/` changes. ([#178](https://github.com/quokkify/skills/pull/178))

<details><summary>Internal changes (22 PRs)</summary>

**Dependencies**

- actions/setup-node 8207627 → 8fccf15 ([#118](https://github.com/quokkify/skills/pull/118))
- actions/setup-python 5fda3b9 → 6d4fd22 ([#148](https://github.com/quokkify/skills/pull/148))
- markdown-it-py → v4.3.0 ([#169](https://github.com/quokkify/skills/pull/169))
- mdit-py-plugins → v0.7.0 ([#171](https://github.com/quokkify/skills/pull/171))
- playwright 1.65.0 → 1.66.0 ([#170](https://github.com/quokkify/skills/pull/170), [#176](https://github.com/quokkify/skills/pull/176), [#189](https://github.com/quokkify/skills/pull/189), [#199](https://github.com/quokkify/skills/pull/199))
- pyyaml → v6.0.4 ([#182](https://github.com/quokkify/skills/pull/182))

**Maintenance**

- **release:** release through the dev to main branch flow ([#203](https://github.com/quokkify/skills/pull/203))
- **renovate:** adopt the supply-chain hardening and stack grouping presets ([#180](https://github.com/quokkify/skills/pull/180))
- **repository-quality-gates:** add diff-scoped CI gate guidance ([#172](https://github.com/quokkify/skills/pull/172))
- **template:** update shared project template (7 PRs, [#174](https://github.com/quokkify/skills/pull/174)–[#202](https://github.com/quokkify/skills/pull/202))
- **workflows:** run pull request checks for dev as well as main ([#196](https://github.com/quokkify/skills/pull/196))
- compare discussion-card playwright pin with feature-demo — Not user-facing. ([#173](https://github.com/quokkify/skills/pull/173))
- **storage:** protect on-demand Docker images from emergency prunes — `linux-storage-maintenance` now covers protecting on-demand container images, such as CI runners and agent sandboxes, from emergency disk cleanups. ([#197](https://github.com/quokkify/skills/pull/197))

</details>

## [0.17.0](https://github.com/quokkify/skills/compare/v0.16.0...v0.17.0) (2026-11-10)

<!-- project-toolkit:release-notes v2 -->
**At a glance:** 2 new

### ✨ New

- **discussion-card:** add interactive discussion card skill ([#166](https://github.com/quokkify/skills/pull/166))
- **md-to-html-page:** render Markdown into an offline, genre-aware HTML page ([#164](https://github.com/quokkify/skills/pull/164))

## [0.16.0](https://github.com/quokkify/skills/compare/v0.15.0...v0.16.0) (2026-11-08)

<!-- project-toolkit:release-notes v2 -->
**At a glance:** 2 new · 6 internal

### ✨ New

- **skills:** add feature-demo skill for recorded MR demos ([#155](https://github.com/quokkify/skills/pull/155))
- **skills:** adopt what dependency updates bring with renovate-adoption-review — Agents can now load `renovate-adoption-review` to find what a dependency update lets a repository simplify or modernize, not just whether the update is safe. For an open major Renovate PR, the skill applies cited changes in a child PR stacked on the Renovate branch. For a batch of already-merged updates, it files one "Adoption review" issue and, with `--apply`, opens a PR that closes it. ([#156](https://github.com/quokkify/skills/pull/156))

<details><summary>Internal changes (6 PRs)</summary>

**Dependencies**

- playwright 1.64.0 → 1.65.0 ([#159](https://github.com/quokkify/skills/pull/159), [#160](https://github.com/quokkify/skills/pull/160))

**Maintenance**

- **template:** update shared project template ([#157](https://github.com/quokkify/skills/pull/157), [#161](https://github.com/quokkify/skills/pull/161)–[#163](https://github.com/quokkify/skills/pull/163))

</details>

## [0.15.0](https://github.com/quokkify/skills/compare/v0.14.0...v0.15.0) (2026-11-07)

<!-- project-toolkit:release-notes v2 -->
**At a glance:** 1 new · 1 fixed · 24 internal

### ✨ New

- **skills:** write PR titles and bodies as release notes — Agents can now load `pull-request-authoring` before opening a PR to write a user-facing title and a short `## Release note` paragraph, so release notes read as what changed for users instead of which files moved. ([#153](https://github.com/quokkify/skills/pull/153))

### 🐛 Fixed

- **release:** show dependency updates in release notes ([#128](https://github.com/quokkify/skills/pull/128))

<details><summary>Internal changes (24 PRs)</summary>

**Maintenance**

- **adapters:** let superpowers own the process on Claude Code ([#131](https://github.com/quokkify/skills/pull/131))
- **ci-kit:** hand off base, security, release, allure, renovate to modules ([#143](https://github.com/quokkify/skills/pull/143))
- **ci-kit:** hand off validate to core module ([#135](https://github.com/quokkify/skills/pull/135))
- **repository-quality-gates:** add merge-on-green, bot PR and CI-only environment rules ([#138](https://github.com/quokkify/skills/pull/138))
- **repository-quality-gates:** add reusable-workflow input and CI migration equivalence gates ([#136](https://github.com/quokkify/skills/pull/136))
- **repository-quality-gates:** classify forge read failures and triage red bot PRs ([#152](https://github.com/quokkify/skills/pull/152))
- **storage:** preserve disk cleanup and recovery lessons ([#149](https://github.com/quokkify/skills/pull/149))
- **template:** update shared project template (17 PRs, [#127](https://github.com/quokkify/skills/pull/127)–[#154](https://github.com/quokkify/skills/pull/154))

</details>

## [0.14.0](https://github.com/quokkify/skills/compare/v0.13.0...v0.14.0) (2026-10-20)


### Features

* **adapters:** require oh-my-claudecode and superpowers, drop ECC coupling ([#124](https://github.com/quokkify/skills/issues/124)) ([ad8014d](https://github.com/quokkify/skills/commit/ad8014d65e6c20671473216709be38f26f37d9e4))
* **repository-quality-gates:** runbook, staged-diff and CI-migration gates ([#122](https://github.com/quokkify/skills/issues/122)) ([2adfc3b](https://github.com/quokkify/skills/commit/2adfc3bd52fe116ae2cb1b6751479af100c1cb82))


### Bug Fixes

* **orchestrator-workflow:** act in the same response after a plan for scoped work ([#121](https://github.com/quokkify/skills/issues/121)) ([9a8e60f](https://github.com/quokkify/skills/commit/9a8e60f88547187ca0f06d97bef5f43b808d75dc))

## [0.13.0](https://github.com/quokkify/skills/compare/v0.12.0...v0.13.0) (2026-10-06)


### Features

* **skills:** queue reusable skill improvements ([#112](https://github.com/quokkify/skills/issues/112)) ([fb5eea3](https://github.com/quokkify/skills/commit/fb5eea3a0fe9498ade0be656a1611061e004fab3))


### Bug Fixes

* **skill-promotion-queue:** stop staging divergence against a stale hub checkout ([#113](https://github.com/quokkify/skills/issues/113)) ([7fcb8fd](https://github.com/quokkify/skills/commit/7fcb8fd0fa6f996fd39f152071962d8ba62ad4c1))

## [0.12.0](https://github.com/quokkify/skills/compare/v0.11.1...v0.12.0) (2026-10-06)


### Features

* **skills:** queue reusable skill improvements ([#106](https://github.com/quokkify/skills/issues/106)) ([cf9388e](https://github.com/quokkify/skills/commit/cf9388e0f84c232ec5913319e97dad45baf62a83))


### Bug Fixes

* **git-hooks:** avoid remote ref scan for new branches ([#103](https://github.com/quokkify/skills/issues/103)) ([2efb4cb](https://github.com/quokkify/skills/commit/2efb4cbcc52604459839898a829ff6ba6feebcc1))

## [0.11.1](https://github.com/quokkify/skills/compare/v0.11.0...v0.11.1) (2026-09-28)


### Bug Fixes

* **git-hooks:** avoid full remote ref scan on pre-push ([#98](https://github.com/quokkify/skills/issues/98)) ([971fbdb](https://github.com/quokkify/skills/commit/971fbdbea7012032adc8078538fedeef64e7d963))

## [0.11.0](https://github.com/quokkify/skills/compare/v0.10.0...v0.11.0) (2026-09-10)


### Features

* **skills:** queue reusable skill improvements ([#85](https://github.com/quokkify/skills/issues/85)) ([89b8a5d](https://github.com/quokkify/skills/commit/89b8a5dd344cd7abf3b5385fb689be1bc46fca4d))


### Bug Fixes

* **tests:** isolate hook fixtures from a global core.hooksPath ([#90](https://github.com/quokkify/skills/issues/90)) ([3e11e78](https://github.com/quokkify/skills/commit/3e11e78bc07ee2f22b4626acf735869c79e962a4))

## [0.10.0](https://github.com/quokkify/skills/compare/v0.9.3...v0.10.0) (2026-09-03)


### Features

* **skill-promotion-queue:** make the automated intake see whole skills ([#84](https://github.com/quokkify/skills/issues/84)) ([052fae9](https://github.com/quokkify/skills/commit/052fae94e948553c705894922a54187349dee792))
* **skills:** queue reusable skill improvements ([#83](https://github.com/quokkify/skills/issues/83)) ([4774040](https://github.com/quokkify/skills/commit/47740402fe6313e71ca4260907939a1f86097b20))


### Bug Fixes

* **hooks:** clear the inherited Git environment before pre-push validation ([#82](https://github.com/quokkify/skills/issues/82)) ([36a6617](https://github.com/quokkify/skills/commit/36a6617b1469fbe4bca12d454475ef8a4364a540))
* **release:** accept the toolkit release tag as a valid pin ([#75](https://github.com/quokkify/skills/issues/75)) ([ffda5a1](https://github.com/quokkify/skills/commit/ffda5a1f87d6774f33b9b8da7ef197887628af4d))

## [0.9.3](https://github.com/quokkify/skills/compare/v0.9.2...v0.9.3) (2026-08-24)


### Bug Fixes

* ignore dependency directories in completion gate ([#67](https://github.com/quokkify/skills/issues/67)) ([6714a27](https://github.com/quokkify/skills/commit/6714a275b529633584b707cb32a81d5c647683c5))

## [0.9.2](https://github.com/quokkify/skills/compare/v0.9.1...v0.9.2) (2026-08-19)


### Bug Fixes

* replace pytest-allure with allure-pytest (correct PyPI package name) ([#66](https://github.com/quokkify/skills/issues/66)) ([b3b710f](https://github.com/quokkify/skills/commit/b3b710fcc444737388bcd9fda78cc8792ae0dedd))

## [0.9.1](https://github.com/quokkify/skills/compare/v0.9.0...v0.9.1) (2026-08-18)


### Bug Fixes

* **bootstrap:** reject TOML merge when existing section has unrecognized keys ([#58](https://github.com/quokkify/skills/issues/58)) ([d73b3a7](https://github.com/quokkify/skills/commit/d73b3a77bf5be5d04f6645b5372c05a0c834e083))

## [0.9.0](https://github.com/quokkify/skills/compare/v0.8.1...v0.9.0) (2026-08-18)


### Features

* **adapters:** publish genericized global Claude and Codex adapters ([#52](https://github.com/quokkify/skills/issues/52)) ([5dddbbe](https://github.com/quokkify/skills/commit/5dddbbe9191ae1dfc7c441b09a072fa69eca8763))
* add safe global adapter bootstrap installer ([#53](https://github.com/quokkify/skills/issues/53)) ([741c930](https://github.com/quokkify/skills/commit/741c930a7379498fea47a040035497e832666063))


### Bug Fixes

* **template:** reconcile Copier v2.12.1 update ([#50](https://github.com/quokkify/skills/issues/50)) ([7298ccb](https://github.com/quokkify/skills/commit/7298ccb1cea3cc16004b56ee992b3a1b6caa9d3f))

## [0.8.1](https://github.com/quokkify/skills/compare/v0.8.0...v0.8.1) (2026-08-13)


### Bug Fixes

* **template:** resolve Copier v2.10.1 conflicts ([#48](https://github.com/quokkify/skills/issues/48)) ([31a0ecd](https://github.com/quokkify/skills/commit/31a0ecd5ce96d9c28c6865570f36f0ab5b302198))

## [0.8.0](https://github.com/quokkify/skills/compare/v0.7.3...v0.8.0) (2026-08-04)


### Features

* **skill-promotion-queue:** ship upgrade, prune, and cycle harness scripts ([#44](https://github.com/quokkify/skills/issues/44)) ([048c89a](https://github.com/quokkify/skills/commit/048c89a152bb2e83e31acf53ea9ab670ec7e901f))

## [0.7.3](https://github.com/quokkify/skills/compare/v0.7.2...v0.7.3) (2026-08-03)


### Bug Fixes

* **ci:** align Copier template baseline ([#42](https://github.com/quokkify/skills/issues/42)) ([2b7f5df](https://github.com/quokkify/skills/commit/2b7f5df0746997548b333b7dd8fc6d9b141f71b9))

## [0.7.2](https://github.com/quokkify/skills/compare/v0.7.1...v0.7.2) (2026-08-03)


### Bug Fixes

* use Renovate-compatible Copier source URL ([#40](https://github.com/quokkify/skills/issues/40)) ([1ecd833](https://github.com/quokkify/skills/commit/1ecd833ba15a0009a63083175f64f77e8c0f8822))

## [0.7.1](https://github.com/quokkify/skills/compare/skills-v0.7.0...skills-v0.7.1) (2026-08-03)


### ⚙️ CI

* adopt project-toolkit and Copier updates ([#36](https://github.com/quokkify/skills/issues/36)) ([b94231f](https://github.com/quokkify/skills/commit/b94231f4cc843315b3410b168593d83de7f2e642))

## [0.7.0](https://github.com/ylazakovich/skills/compare/skills-v0.6.1...skills-v0.7.0) (2026-07-23)


### ✨ Features

* **skill-promotion-queue:** add reference Claude Code harness and installer ([#34](https://github.com/ylazakovich/skills/issues/34)) ([47eada4](https://github.com/ylazakovich/skills/commit/47eada4accaff6395f4df122262be3f762c2ccc1))

## [0.6.1](https://github.com/ylazakovich/skills/compare/skills-v0.6.0...skills-v0.6.1) (2026-07-22)


### 📚 Documentation

* present the agent skills ecosystem ([#32](https://github.com/ylazakovich/skills/issues/32)) ([535bcc4](https://github.com/ylazakovich/skills/commit/535bcc42e5e64a9ae0b874fb18ad84a6152b0dcf))

## [0.6.0](https://github.com/ylazakovich/skills/compare/skills-v0.5.0...skills-v0.6.0) (2026-07-21)


### ✨ Features

* **skills:** queue reusable skill improvements ([#30](https://github.com/ylazakovich/skills/issues/30)) ([5d6c023](https://github.com/ylazakovich/skills/commit/5d6c02381cdbf2663df629860e1ad6e1ccce8d44))

## [0.5.0](https://github.com/ylazakovich/skills/compare/skills-v0.4.0...skills-v0.5.0) (2026-07-21)


### ✨ Features

* **skills:** add curated ECC workflows ([#28](https://github.com/ylazakovich/skills/issues/28)) ([ca33e1f](https://github.com/ylazakovich/skills/commit/ca33e1fc3eee1e3521041917f3b4141f8d8f5909))
* **skills:** organize skills into category directories ([#27](https://github.com/ylazakovich/skills/issues/27)) ([7ab7ebc](https://github.com/ylazakovich/skills/commit/7ab7ebc6959bba31de8f458a11f4355c97135380))


### 📚 Documentation

* **shared-skill-library-maintenance:** add usage-signal selection and consolidation cadence ([#25](https://github.com/ylazakovich/skills/issues/25)) ([0478555](https://github.com/ylazakovich/skills/commit/047855582b23e3482bbb1a8bed66fca0ca1899b2))


### 🧹 Chores

* **deps:** update peaceiris/actions-gh-pages digest to 84c30a8 ([#29](https://github.com/ylazakovich/skills/issues/29)) ([bba8763](https://github.com/ylazakovich/skills/commit/bba87632c727ddab22aebbe0dd99a23cff87e9e9))

## [0.4.0](https://github.com/ylazakovich/skills/compare/skills-v0.3.0...skills-v0.4.0) (2026-07-21)


### ✨ Features

* **layout:** centralize shared skills ([a2b81d0](https://github.com/ylazakovich/skills/commit/a2b81d04dad7bda7b41921ef19c585bd24993479))
* **skills:** add curated portable operations set ([#24](https://github.com/ylazakovich/skills/issues/24)) ([8ac3c40](https://github.com/ylazakovich/skills/commit/8ac3c40a8ab9234e55c226a4fbe6f346837e7068))

## [0.3.0](https://github.com/ylazakovich/skills/compare/skills-v0.2.2...skills-v0.3.0) (2026-07-21)


### ✨ Features

* **sync:** add safe shared-skill sync ([#20](https://github.com/ylazakovich/skills/pull/20)) ([3ae5653](https://github.com/ylazakovich/skills/commit/3ae565355c2dfa921031b8c97fa74f8fc4f0efeb))

## [0.2.2](https://github.com/ylazakovich/skills/compare/skills-v0.2.1...skills-v0.2.2) (2026-07-21)


### ⚙️ CI

* **validation:** add local skill validation gates ([#18](https://github.com/ylazakovich/skills/pull/18)) ([7f11c5e](https://github.com/ylazakovich/skills/commit/7f11c5ed64a01c3856c5c20a4a5979c0daed86e5))

## [0.2.1](https://github.com/ylazakovich/skills/compare/skills-v0.2.0...skills-v0.2.1) (2026-07-21)


### 🐛 Bug Fixes

* **skill-review:** avoid Hermes guide name collision ([#16](https://github.com/ylazakovich/skills/pull/16)) ([1ddb8ac](https://github.com/ylazakovich/skills/commit/1ddb8acda449b61f9045faf23ed382b1cb369eb7))

## [0.2.0](https://github.com/ylazakovich/skills/compare/skills-v0.1.0...skills-v0.2.0) (2026-07-21)


### ✨ Features

* **skill-review:** add controlled promotion workflow ([#15](https://github.com/ylazakovich/skills/issues/15)) ([2e538dc](https://github.com/ylazakovich/skills/commit/2e538dcf947e3c17a0ce84b3d925378c5b15aac9))


### 🧹 Chores

* **deps:** update GitHub Actions to v7 ([#12](https://github.com/ylazakovich/skills/pull/12))
* **deps:** update Gitleaks action to v3 ([#13](https://github.com/ylazakovich/skills/pull/13))

## 0.1.0 (2026-07-21)


### 🐛 Bug Fixes

* **release:** start pre-1.0 versioning at 0.1.0 ([c8ab89f](https://github.com/ylazakovich/skills/commit/c8ab89f2bce8d5751d8b234941b6f363a9c07874))


### 📚 Documentation

* **release:** explain simple release strategy ([dcbf93b](https://github.com/ylazakovich/skills/commit/dcbf93bf8ecd98b0810b0b5a6ade32d4a80dd55b))


### ⚙️ CI

* **release:** add release and dependency automation ([e12d272](https://github.com/ylazakovich/skills/commit/e12d27228769f644d111daef06107516575be0d4))
* **release:** align release and Renovate conventions ([6eb8d9b](https://github.com/ylazakovich/skills/commit/6eb8d9b94faaab9b499cbae7e65596bbdd0c1ae6))
