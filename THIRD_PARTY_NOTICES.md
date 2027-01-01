# Third-Party Notices

This repository includes material adapted from third-party projects. The notices below apply to those adapted portions; they do not change the licensing terms of unrelated repository content.

## Everything Claude Code (ECC)

Source: [affaan-m/ECC](https://github.com/affaan-m/ECC) at commit [`5deee34c93395045b985e3baf91550e5f1ab7204`](https://github.com/affaan-m/ECC/tree/5deee34c93395045b985e3baf91550e5f1ab7204)

Adapted local skill → ECC source workflow:

- `skills/orchestration/agent-harness-design/SKILL.md` → `skills/agent-harness-construction/SKILL.md`
- `skills/orchestration/agent-failure-recovery/SKILL.md` → `skills/agent-introspection-debugging/SKILL.md`
- `skills/software-development/ai-assisted-regression-testing/SKILL.md` → `skills/ai-regression-testing/SKILL.md`
- `skills/software-development/architecture-decision-records/SKILL.md` → `skills/architecture-decision-records/SKILL.md`
- `skills/software-development/browser-qa/SKILL.md` → `skills/browser-qa/SKILL.md`
- `skills/software-development/interaction-state-audit/SKILL.md` → `skills/click-path-audit/SKILL.md`
- `skills/repository/codebase-onboarding/SKILL.md` → `skills/codebase-onboarding/SKILL.md`

MIT License

Copyright (c) 2026 Affaan Mustafa

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

## cc-foundry

Source: [xobotyi/cc-foundry](https://github.com/xobotyi/cc-foundry) at commit [`a112645863b7423438173367b3f8d8b1c3471b09`](https://github.com/xobotyi/cc-foundry/tree/a112645863b7423438173367b3f8d8b1c3471b09)

Adapted local file → cc-foundry source file, under `plugins/infrastructure/skills/ansible/`:

- `skills/devops/ansible-playbooks-and-roles/SKILL.md` → `SKILL.md` (adapted)
- `skills/devops/ansible-playbooks-and-roles/references/templating.md` → `references/templating.md` (unchanged)
- `skills/devops/ansible-playbooks-and-roles/references/precedence.md` → `references/precedence.md` (unchanged)
- `skills/devops/ansible-playbooks-and-roles/references/lint.md` → `references/lint.md` (unchanged)
- `skills/devops/ansible-playbooks-and-roles/references/versions/core-2.19.md` → `references/versions/core-2.19.md` (unchanged)
- `skills/devops/ansible-playbooks-and-roles/references/versions/core-2.20.md` → `references/versions/core-2.20.md` (unchanged)
- `skills/devops/ansible-playbooks-and-roles/references/versions/core-2.21.md` → `references/versions/core-2.21.md` (unchanged)

The same notice travels inside the skill as `references/upstream.md`, so an installed copy carries it.

MIT License

Copyright (c) 2026 Anton Zinovyev

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

## Mermaid

Source: [mermaid-js/mermaid](https://github.com/mermaid-js/mermaid), package `@mermaid-js/tiny` 12.3.0

`skills/software-development/discussion-card` downloads this package at first run (version and sha256 pinned in `scripts/mermaid.lock`). It is not stored in this repository; it is inlined only in pages built by the runtime-fallback path when no Chrome is available.

MIT License

Copyright (c) 2014 - 2022 Knut Sveidqvist

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
