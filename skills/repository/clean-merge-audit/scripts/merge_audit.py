#!/usr/bin/env python3
"""List what git merges without a conflict although both sides may have meant different things.

Usage: merge_audit.py <ours> <theirs> [--result <commit>]

<ours> and <theirs> are the two tips as they were before they were joined. Prints the new lines
that both sides have in common and, with --result, the new lines of each side that the joined
commit lacks. The lists are leads, not verdicts. Exit 0 = listed, 2 = usage or git error.
"""

from __future__ import annotations

import argparse
import functools
import operator
import subprocess
import sys
from collections import Counter

Lines = Counter[str]


class AuditError(RuntimeError):
    """The question cannot be answered."""


def git(*args: str, accept: tuple[int, ...] = (0,)) -> str:
    done = subprocess.run(["git", *args], capture_output=True)
    if done.returncode not in accept:
        raise AuditError(done.stderr.decode("utf-8", "replace").strip())
    return done.stdout.decode("utf-8", "surrogateescape")


def commit(revision: str) -> str:
    try:
        return git("rev-parse", "--verify", "--quiet", "--end-of-options", f"{revision}^{{commit}}").strip()
    except AuditError:
        raise AuditError(f"not a commit: {revision}") from None


def diff_tree(old: str, new: str, path: str, *options: str) -> str:
    """Plumbing, because `git diff` follows the user's configuration and would change the answer."""
    return git("diff-tree", "-r", "--ignore-submodules=none", *options, old, new, "--", path)


def changed(old: str, new: str) -> set[str]:
    return {name for name in diff_tree(old, new, ":(top)", "--name-only", "-z").split("\0") if name}


def difference(old: str, new: str, name: str) -> tuple[Lines, Lines]:
    """The lines added and removed, without indentation; blank lines and lone brackets are left out."""
    added, removed = Counter(), Counter()
    inside = False
    for line in diff_tree(old, new, f":(top,literal){name}", "-p", "-U0").split("\n"):
        if line.startswith("diff "):
            inside = False
        elif line.startswith("@@"):
            inside = True
        elif inside and line[:1] in ("+", "-") and any(sign.isalnum() for sign in line):
            (added if line[0] == "+" else removed)[line[1:].strip()] += 1
    return added, removed


def added_since(bases: list[str], side: str, name: str) -> Lines:
    return functools.reduce(operator.and_, (difference(base, side, name)[0] for base in bases))


def report(title: str, found: list[tuple[str, str]]) -> None:
    print(f"== {title}")
    for name, line in found:
        print(f"{name}: {line}")
    print()


def audit(ours: str, theirs: str, result: str | None) -> None:
    sides = [(ours, commit(ours)), (theirs, commit(theirs))]
    joined = commit(result) if result else None
    bases = git("merge-base", "--all", sides[0][1], sides[1][1], accept=(0, 1)).split()
    if not bases:
        raise AuditError("no common commit; a shallow clone needs `git fetch --unshallow` first")
    contained = [
        f"{outer} already contains {inner}" for (inner, sha), (outer, _) in (sides, sides[::-1]) if sha in bases
    ]
    if contained and joined in (None, sides[0][1], sides[1][1]):
        raise AuditError(
            f"{contained[0]}, so only one side has changes; if they were joined before, "
            "pass the tips from before that, for a merge <merge>^1 and <merge>^2"
        )

    touched = [set.intersection(*(changed(base, sha) for base in bases)) for _, sha in sides]
    if contained:
        report(f"{contained[0]}, no second side to compare", [])
    else:
        same = []
        for name in sorted(touched[0] & touched[1]):
            both = added_since(bases, sides[0][1], name) & added_since(bases, sides[1][1], name)
            same += [(name, line) for line in both]
        numbered = [pair for pair in same if any(sign.isdigit() for sign in pair[1])]
        report("same new line on both sides, with a number", numbered)
        report("same new line on both sides, without a number", sorted(set(same) - set(numbered)))
    if not joined:
        return
    for (side, sha), names in zip(sides, touched):
        lost = []
        for name in sorted(names & changed(sha, joined)):
            gained, dropped = difference(sha, joined, name)
            lost += [(name, line) for line in added_since(bases, sha, name) & (dropped - gained)]
        report(f"added by {side}, missing in the result", lost)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("ours")
    parser.add_argument("theirs")
    parser.add_argument("--result", metavar="COMMIT")
    args = parser.parse_args()
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    try:
        audit(args.ours, args.theirs, args.result)
    except AuditError as error:
        print(f"merge_audit: {error}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
