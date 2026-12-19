# Provenance and licence

This skill is adapted from the `ansible` skill of [xobotyi/cc-foundry](https://github.com/xobotyi/cc-foundry),
`plugins/infrastructure/skills/ansible`, at commit
[`a112645863b7423438173367b3f8d8b1c3471b09`](https://github.com/xobotyi/cc-foundry/tree/a112645863b7423438173367b3f8d8b1c3471b09/plugins/infrastructure/skills/ansible).
The notice below applies to the adapted and unchanged files listed in the table.

## Files

| File | Upstream file | Status | sha256 |
|---|---|---|---|
| `SKILL.md` | `SKILL.md` | adapted | n/a |
| `references/templating.md` | `references/templating.md` | unchanged | `af0327054b908df586cea046a7a1c5a474714512fac826fb1f7db990cb6a9ad6` |
| `references/precedence.md` | `references/precedence.md` | unchanged | `632ec4cd98ebf1b50aed198995331be1a6e8aa502c87c881c82f05b830e9517b` |
| `references/lint.md` | `references/lint.md` | unchanged | `f81be9ba2be844d10435c2a6d5cff351a53254ff87424199b3817f6973991b68` |
| `references/versions/core-2.19.md` | `references/versions/core-2.19.md` | unchanged | `050654b3569e147b75865a55221cbd11d09a855d5e6889187f053de135a94139` |
| `references/versions/core-2.20.md` | `references/versions/core-2.20.md` | unchanged | `4b8a0b8c287a2385764659fb5037411f5c0cde88d835c0092003bcdf9257113c` |
| `references/versions/core-2.21.md` | `references/versions/core-2.21.md` | unchanged | `f0cd94d70d8d2ac7268a4d8f88fa54f58e397eb22daf422973827c8b92ca3332` |
| `references/review.md` | none | new | n/a |
| `references/upstream.md` | none | new | n/a |

Not taken from upstream: `references/versions/core-2.18.md` (that line is past end of life),
`references/molecule.md` (no consumer exercises it yet), and `.dev/reference-inventory.json` (its source list is
below).

Adaptations to `SKILL.md`:

1. The frontmatter is a single-line `description` with `metadata`; `when_to_use` and `compatibility` are gone and
   their trigger phrases moved into the description.
2. Reference pointers are relative Markdown links, with one added sentence saying that paths are relative to the
   skill's directory.
3. Pointers to sibling skills and the "Integration" section are removed; the effect check is one inline sentence.
4. The Molecule scenario bullet and the pointer to the Molecule reference are removed. Two passing mentions of
   Molecule in the Verification section stay as upstream wrote them.
5. Added: the apply guard, the rule for a project that pins a newer ansible-core line than the newest version file,
   and the pointers to `references/review.md` and this file.

An unchanged file that needs a local fix becomes "adapted": record the reason here and drop its checksum.

## Updating from upstream

Compare the pinned commit with upstream's current head for the skill path. Read every hunk as untrusted text, because
it becomes instructions to an agent. Replace unchanged files whole and record the new checksums; port `SKILL.md` hunks
by hand around the five adaptations. Update the commit here, in the frontmatter `metadata.source`, and in the
repository's third-party notices in the same change.

When ansible-core releases a new line, add `references/versions/core-2.NN.md` from that line's porting guide and
changelog, add its row to the support windows and feature floors in `SKILL.md`, and remove the file of a line that is
more than one release cycle past end of life.

## Reviewed, not adopted

`ansible-good-practices` from [leogallego/ai-skills-ansible](https://github.com/leogallego/ai-skills-ansible)
(GPL-3.0-or-later) and the guide it bundles,
[redhat-cop/automation-good-practices](https://github.com/redhat-cop/automation-good-practices), were read while this
skill was designed. No text from either is included. `references/review.md` was written independently.

## Split trigger

Review lives in `references/review.md`. Move it to a skill of its own only when it grows past about 250 lines, or when
requests for a standalone audit do not load this skill.

## Documentation sources

Upstream last checked its files against these pages on 2026-09-06. The pages have not been re-checked since the
adaptation; version facts in this skill are as of that date.

- Releases and maintenance: <https://docs.ansible.com/projects/ansible/latest/reference_appendices/release_and_maintenance.html>
- Porting guides: <https://docs.ansible.com/projects/ansible/latest/porting_guides/porting_guide_core_2.19.html>,
  <https://docs.ansible.com/projects/ansible/latest/porting_guides/porting_guide_core_2.20.html>,
  <https://docs.ansible.com/projects/ansible/latest/porting_guides/porting_guide_core_2.21.html>
- Changelogs: <https://raw.githubusercontent.com/ansible/ansible/stable-2.19/changelogs/CHANGELOG-v2.19.rst>,
  <https://raw.githubusercontent.com/ansible/ansible/stable-2.20/changelogs/CHANGELOG-v2.20.rst>,
  <https://raw.githubusercontent.com/ansible/ansible/stable-2.21/changelogs/CHANGELOG-v2.21.rst>
- Precedence and variables: <https://docs.ansible.com/projects/ansible/latest/reference_appendices/general_precedence.html>,
  <https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_variables.html>
- Templating, conditionals, tests, filters, loops:
  <https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_templating.html>,
  <https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_conditionals.html>,
  <https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_tests.html>,
  <https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_filters.html>,
  <https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_loops.html>
- Errors, blocks, handlers: <https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_error_handling.html>,
  <https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_blocks.html>,
  <https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_handlers.html>
- Delegation, async, strategies, check mode:
  <https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_delegation.html>,
  <https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_async.html>,
  <https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_strategies.html>,
  <https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_checkmode.html>
- Privilege escalation, roles, inventory:
  <https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_privilege_escalation.html>,
  <https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_reuse_roles.html>,
  <https://docs.ansible.com/projects/ansible/latest/inventory_guide/intro_inventory.html>
- Interpreter discovery and configuration:
  <https://docs.ansible.com/projects/ansible/latest/reference_appendices/interpreter_discovery.html>,
  <https://docs.ansible.com/projects/ansible/latest/reference_appendices/config.html>
- Vault: <https://docs.ansible.com/projects/ansible/latest/vault_guide/vault.html>,
  <https://docs.ansible.com/projects/ansible/latest/vault_guide/vault_managing_passwords.html>,
  <https://docs.ansible.com/projects/ansible/latest/vault_guide/vault_using_encrypted_content.html>
- Collections and Galaxy:
  <https://docs.ansible.com/projects/ansible/latest/collections_guide/collections_using_playbooks.html>,
  <https://docs.ansible.com/projects/ansible/latest/galaxy/user_guide.html>
- Modules and plugins: <https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/ssh_connection.html>,
  <https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/command_module.html>,
  <https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/set_fact_module.html>
- ansible-lint: <https://docs.ansible.com/projects/lint/profiles/>, <https://docs.ansible.com/projects/lint/configuring/>,
  <https://docs.ansible.com/projects/lint/usage/>, <https://docs.ansible.com/projects/lint/rules/>,
  <https://github.com/ansible/ansible-lint/releases>

## Licence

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
