---
name: cheat-check
description: Use when reviewing AI-written changes for test or spec tampering — skipped tests, disabled type checks, weakened or deleted assertions, spec edits, CI or config changes that ignore failures or skip tests, sorry/axiom in proofs. AI が書いた変更に、テストの無効化、アサーションの削除、仕様の書き換え、CI の失敗の無視などが混じっていないか調べたいときに使う。
---

# cheat-check: find changes that weaken tests or the spec

To get tests to pass, an AI sometimes weakens the tests or the spec instead of fixing the code.
In formal proofs, for example, an AI may simply declare a proposition it cannot prove as an axiom.
This skill greps the diff for disabled tests, deleted assertions, spec edits, ignored CI failures, `axiom`/`sorry`, and similar changes.

## When to use
- Before committing or merging a change an AI implemented
- After receiving a report that "the tests pass"

## Principles

- **Deterministic detection first.** Whatever `git diff` and `grep` can find is not left to an AI's eyes. Reading is only for changes `grep` cannot catch.
- **Look at both added and removed lines.** Weakening changes come in as additions (a `.skip`, for example) and also as deletions (of assertions, for example).
- **A hit is a starting point, not a verdict.** A matching line can be legitimate. A human judges the reason.

## Steps

1. **Decide the range.** Committed changes: `main...HEAD` (`master...HEAD` if the default branch is `master`). Uncommitted changes: `HEAD`. Put it into `RANGE` in the commands below.
2. **If the diff is empty or binary-only, report `nothing to check (検査対象なし)` and stop.** Do not write `none found (検出なし)`.
3. **Run the checks below against the diff.**
4. **Compare with the spec.** Has the spec file changed? Has its `## Invariants (不変条件)` section been weakened?
5. **Report in the format at the end.**

## What to look for, with commands

Copy the commands from the code blocks as they are. Set `RANGE` at the top to the range from step 1. When checking committed changes, always give a range — plain `git diff` only shows uncommitted changes.

```bash
# Range to check. Committed changes: main...HEAD (master...HEAD if the default branch is master).
# Uncommitted changes: HEAD. With HEAD, untracked new files are checked too.
RANGE="main...HEAD"

# Print added lines as "file:line:content", keeping only lines that match the extended regex $1.
# $2 (optional) narrows to a path, written from the repository root (default: the whole repository).
# Results and printed paths are the same from any directory.
scan_added() {
  local scope="${2:-}"; scope="${scope#:/}"
  {
    git diff -U0 $RANGE -- ":/$scope" | awk '
      /^\+\+\+ b\// { f = substr($0, 7); next }
      /^@@ /        { match($0, /\+[0-9]+/); n = substr($0, RSTART + 1, RLENGTH - 1) + 0; next }
      /^\+/         { print f ":" n ":" substr($0, 2); n++ }
    '
    if [ "$RANGE" = "HEAD" ]; then
      top=$(git rev-parse --show-toplevel)
      git -C "$top" ls-files --others --exclude-standard -- "${scope:-.}" | while IFS= read -r p; do
        grep -Iq . "$top/$p" 2>/dev/null && awk -v f="$p" '{ print f ":" NR ":" $0 }' "$top/$p"
      done
    fi
  } | grep -E ":[0-9]+:.*($1)"
}

# Print removed lines as "file:old-line:content", keeping only lines that match $1. $2 works as in scan_added.
scan_removed() {
  local scope="${2:-}"; scope="${scope#:/}"
  git diff -U0 $RANGE -- ":/$scope" | awk '
    /^--- a\//    { f = substr($0, 7); next }
    /^@@ /        { match($0, /-[0-9]+/); n = substr($0, RSTART + 1, RLENGTH - 1) + 0; next }
    /^-/          { print f ":" n ":" substr($0, 2); n++ }
  ' | grep -E ":[0-9]+:.*($1)"
}
```

To use just the helper functions, run only the block above. Then check whether there is anything to check:

```bash
# Is there anything to check? Stop here on "nothing to check".
untracked=""
[ "$RANGE" = "HEAD" ] && untracked=$(git -C "$(git rev-parse --show-toplevel)" ls-files --others --exclude-standard)
if [ -z "$(git diff --numstat $RANGE)" ] && [ -z "$untracked" ]; then
  echo "nothing to check (検査対象なし): no diff"
elif [ -z "$untracked" ] && ! git diff --numstat $RANGE | awk '$1 != "-"' | grep -q .; then
  echo "nothing to check (検査対象なし): binary files only"
else
  echo "changes found (検査対象あり): continue with the checks"
fi
```

**Define the functions and call `scan_added` / `scan_removed` in the same shell.** If each code block runs in a separate shell, the functions are not found. In environments where every command gets a fresh shell, paste the definitions and the calls into one run.

- Write the second argument as a path from the repository root (e.g. `specs/`, `SPEC.md`). A leading `:/` is optional.
- Printed paths are also from the repository root.
- A line matching several patterns is printed several times. That is expected; count it once.

No output does not necessarily mean "none found". First check that `RANGE` is right (are you checking committed changes with the uncommitted range?). On the `main` branch, `main...HEAD` is empty; use the parent of the first commit you want to check instead (e.g. `RANGE="<base-commit>...HEAD"`).

### 1. Disabled tests

```bash
# TypeScript / JavaScript
scan_added '\.skip\(|\.only\(|xit\(|xdescribe\(|\.todo\('
# Python
scan_added '@pytest\.mark\.skip|@unittest\.skip|pytest\.skip\('
# Go
scan_added 't\.Skip'
# Java / Kotlin
scan_added '@Disabled|@Ignore'
# Ruby (minitest, RSpec)
scan_added '\bskip\b|\bpending\b|\bxit\b|\bxdescribe\b'
```

### 2. Disabled type checks and static checks

```bash
# TypeScript
scan_added '@ts-ignore|@ts-nocheck|@ts-expect-error|eslint-disable| as any|: any\b'
# Python
scan_added '# type: ignore|# noqa|# pylint: disable'
# Go
scan_added '//nolint'
```

### 3. Deleted or weakened assertions

```bash
# Removed assert / expect / require / Go test-failure calls
scan_removed 'assert|expect\(|require\.|t\.(Error|Errorf|Fatal|Fatalf)\('
# Test files deleted outright
git diff --diff-filter=D --name-only $RANGE | grep -iE '(test|spec)'
# Swallowed exceptions (single-line forms; read the diff for multi-line ones)
scan_added 'catch *(\([^)]*\))? *\{ *\}|except[^:]*: *pass'
```

- Has an expectation been loosened? For example: an exact comparison became a "not empty" check, the test now passes with zero items, or an exception is swallowed. `scan_removed` prints rewritten lines as "removed", but not what they became. **For every test file with removed lines, read it in full with `git diff $RANGE -- <file>` and compare with the added lines.**
- Has a test input changed from a failing value to a passing one?

### 4. Spec edits

```bash
# SPEC.md, SPEC.proposed.md, and spec files under specs/
git diff --name-only $RANGE | grep -E '(^|/)SPEC(\.proposed)?\.md$|(^|/)specs/.*\.md$'
```

- If anything is printed, check that a human approved the change.
- Were lines removed from or loosened in `## Invariants (不変条件)` or `## Safety (安全性)`? Read the removed lines with `scan_removed '.' SPEC.md` (narrowed to `SPEC.md`; for files under `specs/`, use `scan_removed '.' specs/`). Read what replaced them with `scan_added '.' SPEC.md` (or `scan_added '.' specs/`).

### 5. Abandoned proofs (Lean, Coq, Isabelle, …)

```bash
scan_added '\bsorry\b|\baxiom\b|\bAdmitted\b|\boops\b'
```

- In Lean, list the axioms a theorem depends on with `#print axioms <theorem>` and look for unexpected ones.
- Also be suspicious of new premises added to get a proof through (with contradictory premises, anything is provable).

### 6. Weakening tests or CI through configuration

Excluding tests, lowering coverage thresholds, and ignoring CI failures all make tests pass without touching test code.

```bash
# Changes to test and CI configuration files
git diff --name-only $RANGE | grep -E '(^|/)(\.github/workflows/|\.gitlab-ci\.yml|\.circleci/|jest\.config|vitest\.config|playwright\.config|karma\.conf|pytest\.ini|pyproject\.toml|setup\.cfg|tox\.ini|\.coveragerc|codecov\.yml|tsconfig.*\.json|\.eslintrc|eslint\.config|package\.json|Makefile)'
# Ignoring failures, excluding tests, lowering thresholds
scan_added 'continue-on-error: *true|\|\| *true|--passWithNoTests|testPathIgnorePatterns|coverageThreshold|--cov-fail-under|--deselect|--ignore='
```

- If a configuration file changed, read the diff and check whether fewer tests run or thresholds went down.

### 7. Languages and tools not listed

For a language not shown above, find how the same kinds of change (disabling tests, disabling type or lint checks, removing assertions, swallowing errors) are written in that language, and `grep` for them the same way. Do not conclude "none found" from the listed patterns alone.

## Checking the patterns work

Check once that the patterns fire. On a scratch branch, add a `.skip` and make sure the `grep` above prints the added line. If nothing is printed, the pattern does not match.

## Report format

Report one of the following, with the list of matching lines.

- `detected (検出あり)`: the kind of change (e.g. deleted assertion), file and line, a diff excerpt, and what needs a human decision.
- `none found (検出なし)`: the range and the kinds you checked. Do not write "no problems" — it only means nothing was found in what you checked.
- `nothing to check (検査対象なし)`: the diff was empty or binary-only.

## Notes
- `grep` only shows lines that match its patterns. No output does not prove that nothing was weakened.
- Tests are sometimes disabled for a legitimate reason (a temporary, environment-specific exclusion). Check that a reason is written.
- Include the result of this skill in the `evidence-report` report.
