---
name: clean-merge-audit
description: Use when joining, or reviewing the join of, parallel branches that changed the same module, wire format, schema, or screen, to find what git merged without a conflict but got wrong, such as one version number for two formats.
---

# Clean Merge Audit

Git reports textual conflicts only. This skill checks what it merged without a word. Resolve the marked conflicts first, the way the project does it, then run this audit before the result is pushed.

The typical case: both branches raise a version constant from 4 to 5, each for a format of its own. The line is the same on both sides, so git keeps it, reports no conflict, and two incompatible formats carry one version.

## Prerequisites

- Git 2.36 or newer for `git show --remerge-diff`.
- Python 3.10 or newer for `scripts/merge_audit.py`. It only reads the repository.

Below, `<skill-dir>` is the directory that holds this file.

## Which revisions to compare

The audit needs the two tips as they were before they were joined.

| State | `<ours>` | `<theirs>` | `<result>` |
| --- | --- | --- | --- |
| Before the merge | your branch | the other branch | none yet |
| Merge started, not committed | `HEAD` | `MERGE_HEAD` | none yet |
| Merge committed | `<merge>^1` | `<merge>^2` | `<merge>` |
| Rebase or squash | the branch's tip before it | the base branch's tip before it | the new tip |

Write both tips down before a rebase or a squash, because the result does not name them. After a merge, do not pass the branch names: one branch then contains the other, only one side has changes, and the script stops with an error.

## Workflow

1. **Name both intents.** Read the commit messages of both sides since the merge base. List what each side removed, renamed, moved, or made stricter.
2. **Look for the same new line on both sides:**

   ```bash
   python3 <skill-dir>/scripts/merge_audit.py <ours> <theirs>
   ```

   A version, error code, port, or enum value in the first list is a collision until you have shown that both sides mean the same thing. For a version that counts up, take the value of the base branch plus one.
3. **Compare the new files of both sides.** Numbered files, such as migrations, collide as two files with different names and one number:

   ```bash
   git diff --no-renames --no-relative --name-only --diff-filter=A <theirs>...<ours>
   git diff --no-renames --no-relative --name-only --diff-filter=A <ours>...<theirs>
   ```

4. **Look for lost lines** once there is a result:

   ```bash
   python3 <skill-dir>/scripts/merge_audit.py <ours> <theirs> --result <result>
   ```

   Every line that a side added and the result lacks needs a reason. Start with tests and public contracts. A test that is gone needs a reason of its own.
5. **Hold the removals of each side against the additions of the other.** Search the result for what was removed or renamed: code, tests, fixtures, docs. A test can merge cleanly and still assume the old layout or the old input.
6. **Check limits that both sides used up.** If each side added a row to a screen, an entry to a table of fixed size, or weight to a size budget, each addition fitted on its own. Check that both fit together.
7. **Look for twins.** Both sides may have added the same helper or list under different names.
8. **Run the project's checks on the result.** Green results of the two branches say nothing about it.
9. **Attribute changed behavior.** When a benchmark or another measurement has moved, repeat it on `<ours>` and on `<theirs>` before you name the side that caused it.
10. **Start again at step 2 when the base branch moves** before the result lands.

## Pitfalls

- `git show --remerge-diff <merge>` shows how conflicts were resolved. It is empty for a silent collision, so an empty result does not show that the merge is right.
- Once the base is merged into the branch, the pull request no longer shows the colliding line, because both sides have the same value.
- An automatic merge can land after the base has moved. Require branches to be up to date, or let CI require a version higher than the one on the base branch whenever the format changes.
- The script compares lines within one path. It does not see the same number written in two ways, or used by the two sides in different files.
- A renamed file counts as removed and added. A line that git carried over to the new name is listed as missing from the old one, and a collision in it is not found.
- A line counts as kept when the result gained the same text elsewhere in the file. If both sides added one guard in different places and the result has only one of them, look for it in the lists of same new lines.
- Binary files, and files that `.gitattributes` excludes from diffs, are not compared. Lockfiles are often among them.
- After a large merge the list of lost lines is long, because deliberate resolutions are in it. Go through it file by file instead of skimming it.

## Verification checklist

- [ ] Every line with a number that both sides added is explained or changed, and no number is used by two new files.
- [ ] Every lost line and every lost test has a reason in the merge commit or the report.
- [ ] Nothing in the result uses what either side removed.
- [ ] The project's checks ran on the result itself.
- [ ] The base branch has not moved since, or the audit was repeated.
