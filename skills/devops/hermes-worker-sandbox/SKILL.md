---
name: hermes-worker-sandbox
description: "Use when a command or library is missing inside a Hermes worker container (image ghcr.io/quokkify/hermes-worker-sandbox): `command not found`, a failed import, or the same tool installed by hand in task after task."
---

# Hermes Worker Sandbox

Worker containers are thrown away after each task, so a tool installed by hand is gone for the next worker. The image is public and built from `quokkify/hermes-worker-sandbox`; a missing tool is fixed there, by a pull request that a person reviews. Requirements: a POSIX shell, `git` and `gh`.

## When to Use

- A command or library the task needs is not in the container.
- You installed the same tool by hand before, or expect other tasks to need it.

Not for a tool only this one project needs: that belongs in the project's own dependencies.

## Order of Work

1. Finish the task first. Install what is missing for this task only, without root, inside the container: `uv tool install`, `pip install --user`, `npm install`, or a project virtual environment. Never delay the task for the proposal.
2. After the task succeeded, propose the tool for the image (next section).
3. In your report, say that the proposal is open and that the tool reaches containers only after a person merges it and the image is rebuilt.

## Proposing the Tool

1. Search open pull requests and issues in `quokkify/hermes-worker-sandbox` for the same tool. Open nothing new when one exists:
   - an open pull request that lacks one of the two changes of step 2: add a commit with the missing change to its branch (see the note under the subshell);
   - an open pull request that has both, or whose branch refuses your push: add a comment saying the tool was needed again;
   - an issue: comment there.
2. Otherwise open a pull request from branch `agent/<package>` with exactly two changes:
   - the package: a Debian package in the `apt-get install` list of `Dockerfile` when Debian ships the tool, otherwise `name==version` in `requirements.txt`;
   - a line `check <command> --version` in `rootfs/usr/local/bin/sandbox-selftest` that fails without it.
3. Packages come only from Debian and PyPI: no other repositories, URLs, downloaded binaries or build commands.
4. The public repository learns only the capability. Branch names, commit messages, the pull request title and body never contain names of projects, repositories, people, customers, files, tickets, chats or servers, and never the task's wording.
5. Never merge it, never enable auto-merge, never push to `main`.
6. Take the token from `HERMES_WORKER_SANDBOX_GH_TOKEN`. When that variable is not set, take it from the line `HERMES_WORKER_SANDBOX_GH_TOKEN=<token>` of the file `${HERMES_WORKER_SANDBOX_GH_TOKEN_FILE:-$HOME/.secrets/hermes-worker-sandbox-gh/token.env}`, which the machine refreshes with a short-lived token. Read only the named lines; never `source` the file and never print the token. Every command of the proposal runs inside the one subshell below, so the token and the commit identity apply to all of them and to nothing else: your own `GH_TOKEN` stays untouched outside it and is never used for this repository.

   ```sh
   (
     set -e
     f="${HERMES_WORKER_SANDBOX_GH_TOKEN_FILE:-$HOME/.secrets/hermes-worker-sandbox-gh/token.env}"
     : "${HERMES_WORKER_SANDBOX_GH_TOKEN:=$(sed -n 's/^HERMES_WORKER_SANDBOX_GH_TOKEN=//p' "$f" 2>/dev/null)}"
     : "${HERMES_WORKER_SANDBOX_GIT_NAME:=$(sed -n 's/^HERMES_WORKER_SANDBOX_GIT_NAME=//p' "$f" 2>/dev/null)}"
     : "${HERMES_WORKER_SANDBOX_GIT_EMAIL:=$(sed -n 's/^HERMES_WORKER_SANDBOX_GIT_EMAIL=//p' "$f" 2>/dev/null)}"
     test -n "$HERMES_WORKER_SANDBOX_GH_TOKEN"
     export GH_TOKEN="$HERMES_WORKER_SANDBOX_GH_TOKEN"
     cd "$(mktemp -d)"
     gh repo clone quokkify/hermes-worker-sandbox proposal
     cd proposal
     n="${HERMES_WORKER_SANDBOX_GIT_NAME:-hermes-worker-sandbox agent}"
     e="${HERMES_WORKER_SANDBOX_GIT_EMAIL:-hermes-worker-sandbox-agent@example.invalid}"
     export GIT_AUTHOR_NAME="$n" GIT_AUTHOR_EMAIL="$e" GIT_COMMITTER_NAME="$n" GIT_COMMITTER_EMAIL="$e"
     git switch -c agent/<package>
     # edit, git add, git commit: here, in this subshell
     test -z "$(git log --format='%an <%ae>%n%cn <%ce>' origin/main..HEAD | grep -vxF "$n <$e>")"
     git -c credential.helper= -c credential.helper='!gh auth git-credential' push origin agent/<package>
     gh pr create --repo quokkify/hermes-worker-sandbox --head agent/<package> --title "feat: add <package>" --body "..."
   )
   ```

   The clone lives outside the task's repository. The check before the push stops it when any commit carries another author or committer.

   To add to an open pull request, replace `git switch -c agent/<package>` with `git switch agent/<package>`, compare the identity over `origin/agent/<package>..HEAD` (your commits only), and replace `gh pr create` with `gh pr comment <number> --repo quokkify/hermes-worker-sandbox --body "..."`.

   Put the `check` line next to the other `check` lines of `sandbox-selftest`, before its final `echo`.

7. When there is no token, do not open a pull request with any other GitHub login: report that the proposal was skipped and put the ready diff in your report. When `gh` or `git push` fails authentication with the token, it has expired or been revoked: report that and give the diff; never retry with another login.

## Common Mistakes

| Mistake | Instead |
|---------|---------|
| `. token.env` or `set -a` on the token file | Read the three lines with `sed`, inside the subshell |
| `git config user.name` in the clone | Export the four `GIT_AUTHOR_*` / `GIT_COMMITTER_*` variables; they override every configuration |
| Branch `feat/...` or `fix/...` | `agent/<package>` |
| A pip wrapper for a tool Debian ships | The Debian package in `Dockerfile` |
| A second pull request for the same tool | Add to the open one |
| Naming the task, project or person in the pull request | Describe only what the tool does for a worker |
| Proposing before the task is done | Finish the task, then propose |
