---
title: Skill Catalog
---

# Skill Catalog

Every entry below is stored once at `skills/<category>/<name>/SKILL.md` and can be discovered by Claude Code, Codex, or Hermes through their normal skill-loading mechanisms. The category headings match the directory that groups each skill on disk.

## orchestration

- [`agent-failure-recovery`](../skills/orchestration/agent-failure-recovery/SKILL.md) — stop retry loops, re-observe world state, run one discriminating probe, and recover containably.
- [`agent-harness-design`](../skills/orchestration/agent-harness-design/SKILL.md) — design safe, diagnosable tools, schemas, observations, permissions, and recovery contracts for autonomous agents.

## skill-management

- [`harness-health-doctor`](../skills/skill-management/harness-health-doctor/SKILL.md) — diagnose a skill-improvement publishing harness read-only, end to end.
- [`skill-review`](../skills/skill-management/skill-review/SKILL.md) — review reusable lessons and promote approved changes safely.
- [`skill-promotion-queue`](../skills/skill-management/skill-promotion-queue/SKILL.md) — accumulate pre-authorized, public-safe skill improvements in a per-agent rolling draft pull request.
- [`agent-knowledge-lifecycle`](../skills/skill-management/agent-knowledge-lifecycle/SKILL.md) — share, evolve, secure, and synchronize reusable agent knowledge.
- [`shared-skill-library-maintenance`](../skills/skill-management/shared-skill-library-maintenance/SKILL.md) — maintain one portable skill library with thin runtime adapters.

## repository

- [`repository-quality-gates`](../skills/repository/repository-quality-gates/SKILL.md) — design exact-artifact validators, Git hooks, and CI gates.
- [`renovate-adoption-review`](../skills/repository/renovate-adoption-review/SKILL.md) — adopt what a dependency update brings, with cited changes in a child PR or issue.
- [`mr-description`](../skills/repository/mr-description/SKILL.md) — write or rewrite a short GitLab MR description, checked by a rubric and a cold reader, improved from the author's edits.
- [`mr-glab-review`](../skills/repository/mr-glab-review/SKILL.md) — review a GitLab MR with the reviewer item by item and publish approved, friendly comments in one batch.
- [`secure-git-checkout-operations`](../skills/repository/secure-git-checkout-operations/SKILL.md) — safely update long-lived Git checkouts consumed by automation.
- [`clean-merge-audit`](../skills/repository/clean-merge-audit/SKILL.md) — find what git merged without a conflict but got wrong when parallel branches are joined.
- [`codebase-onboarding`](../skills/repository/codebase-onboarding/SKILL.md) — map an unfamiliar repository's architecture, entry points, conventions, data flow, and safe verification commands.
- [`pull-request-authoring`](../skills/repository/pull-request-authoring/SKILL.md) — write PR titles and bodies that double as user-facing release notes.

## software-development

- [`architecture-decision-records`](../skills/software-development/architecture-decision-records/SKILL.md) — record and maintain significant architecture decisions with grounded alternatives, consequences, and revisit triggers.
- [`interaction-state-audit`](../skills/software-development/interaction-state-audit/SKILL.md) — trace UI interactions through shared state, effects, and asynchronous writers to explain incorrect final state.
- [`ai-assisted-regression-testing`](../skills/software-development/ai-assisted-regression-testing/SKILL.md) — counter shared AI author-review assumptions with executable regression oracles across important boundaries.
- [`browser-qa`](../skills/software-development/browser-qa/SKILL.md) — collect safe browser-based release evidence for runtime health, interactions, visual baselines, and accessibility.
- [`creative-asset-approval`](../skills/software-development/creative-asset-approval/SKILL.md) — make sounds, music, or pictures that a person approves, from brief to proof that the approved file shipped.
- [`feature-demo`](../skills/software-development/feature-demo/SKILL.md) — record an owner-approved, captioned demo video of a merge-request feature and publish it to a `demos` branch with a `## Demo` block.
- [`discussion-card`](../skills/software-development/discussion-card/SKILL.md) — turn a Markdown design note into an offline interactive card for screen-shared retros, reviews, and votes, with clickable Mermaid diagrams, marks, comments, and a Markdown summary export.
- [`md-to-html-page`](../skills/software-development/md-to-html-page/SKILL.md) — render a Markdown file into one offline, genre-aware HTML page with a fidelity gate.
- [`variant-shootout`](../skills/software-development/variant-shootout/SKILL.md) — prove or disprove that a code change makes tests faster or less flaky with interleaved runs against a baseline, and hand over an honest evidence block for the MR/PR.

## devops

- [`ansible-playbooks-and-roles`](../skills/devops/ansible-playbooks-and-roles/SKILL.md) — write, review, run, and debug Ansible playbooks, roles, and inventory on the pinned ansible-core line.
- [`hermes-worker-sandbox`](../skills/devops/hermes-worker-sandbox/SKILL.md) — propose a missing tool for the Hermes worker container image as a reviewed pull request.
- [`linux-storage-maintenance`](../skills/devops/linux-storage-maintenance/SKILL.md) — diagnose disk pressure and reclaim space conservatively.
- [`vps-reverse-proxy-operations`](../skills/devops/vps-reverse-proxy-operations/SKILL.md) — configure and audit public HTTPS reverse proxies on a VPS.

## games

- [`game-performance-troubleshooting`](../skills/games/game-performance-troubleshooting/SKILL.md) — diagnose FPS, stutter, latency, and packet-loss symptoms.
- [`game-source-reconnaissance`](../skills/games/game-source-reconnaissance/SKILL.md) — investigate open-source game mechanics and permitted automation seams.

## productivity

- [`office-sandbox`](../skills/productivity/office-sandbox/SKILL.md) — process untrusted office documents and PDFs in a disposable no-network container.

Provider-specific references are included only when they document public contracts or reusable failure modes. Personal, account, infrastructure, and private-project evidence is excluded.
