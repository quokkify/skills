# Reviewing Ansible

The procedure for a requested review or audit. The behaviour rules live in `SKILL.md`; this file only orders the work
and fixes the shape of the report. A review reads and reports. It edits nothing until the operator accepts the list.

## Scope

Pick one and name it in the first line of the report:

- **Change**: the files in a diff. State the base (`git diff --name-only <base>...HEAD`), then read each changed file
  whole, because a task is judged against its play, role, and variables.
- **Paths**: the playbooks, roles, or inventory the operator named.
- **Tree**: every playbook, role, inventory source, `ansible.cfg`, and `requirements.yml` in the project.

Read the pins before the content: the ansible-core line, the ansible-lint version and profile, and the collection
versions in `requirements.yml`. They decide which rules apply.

## Order of checks

1. **Tools first.** From the project root, with the project's own environment: `ansible-lint` under the project's
   configuration, then `ansible-playbook --syntax-check` for each playbook in scope. Report their output as it is. Do
   not restate a lint finding as a finding of your own. A tool that is missing or may not be run is a line in the
   report, not a silent skip.
2. **Module arguments.** For a module whose options you are not certain of, read `ansible-doc -t module <fqcn>` from the
   project's environment. It answers for the installed collection version, which memory does not.
3. **What the tools cannot see.** Work through the checks below, one role or playbook at a time. Where the runtime can
   run reviewers in parallel, give each one role; otherwise go in sequence.

## Checks the tools do not make

| ID | Check |
|---|---|
| `idem.claimed-change` | A `command`, `shell`, or `raw` task whose `changed_when` is `false` or missing while the command does change the target, or the reverse. |
| `idem.rewrites-every-run` | A `lineinfile` whose `regexp` does not match the line it writes; `blockinfile` blocks sharing one marker; a template that renders a timestamp or an unordered mapping. |
| `idem.check-mode-gap` | A task that `--check` skips and a later task depends on, with no `check_mode: false` on the read. |
| `handler.unreachable` | A `notify` whose name matches no handler, a handler defined inside an `include_tasks` file, or a templated handler name. |
| `handler.lost-on-failure` | A configuration change whose handler is skipped when a later task fails, with no `flush_handlers` or `force_handlers`. |
| `var.wrong-rung` | A value the caller should override placed in a role's `vars/`, or a value the role must force placed in `defaults/`. |
| `var.shadowed` | One name defined at two rungs, or in both playbook-adjacent and inventory-adjacent `group_vars`, with different values. |
| `var.undefined-path` | A variable read on a path where it is never set: a skipped task's `register`, a host outside the group that defines it. |
| `secret.in-clear` | A credential in a vars file, inventory, template, or task argument that is not encrypted at rest. |
| `secret.leaks-at-run` | A task that handles a secret without `no_log: true`, or writes one through a module whose `--diff` output shows file contents. |
| `fail.masked` | `ignore_errors` or `failed_when: false` hiding a failure the play then depends on; a `shell` pipeline without `pipefail`. |
| `deleg.wrong-host` | A delegated task that reads `ansible_host` or facts expecting the original host's values. |
| `pin.floating` | `state: latest`, an unpinned `git` checkout, or a collection without a version in `requirements.yml`. |
| `version.below-floor` | A feature used below the ansible-core line the project pins, or content that the pinned line removed. |

Add a check to this table only with a stable ID, so findings and later edits can refer to it.

## Severity

- **Blocker**: the play fails, corrupts state, exposes a secret, or reports success on a failed change.
- **Major**: the play works today and is wrong on a second run, another host, or the next ansible-core line.
- **Minor**: correct behaviour that is hard to maintain or to read.

## Report

First the scope and the pins, then the tool results, then the findings sorted by severity. One finding is:

```text
<severity> <ID> <file>:<line>
  <the offending line>
  <the corrected line>
  <one sentence: what goes wrong, and on which run or host>
```

End with what was not checked and why. Do not claim lint-clean, syntax-clean, or idempotent for anything a tool did
not run.

## After the report

Ask which findings to fix. Apply only those, then run `ansible-lint` and `--syntax-check` again and report the new
result. A run against a real target needs the operator's go-ahead even after the fixes.
