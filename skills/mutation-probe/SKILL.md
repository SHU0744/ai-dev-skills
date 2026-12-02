---
name: mutation-probe
description: Use when checking whether tests actually catch bugs — inject small deliberate bugs (mutants) into core logic, run the tests, and report which mutants survived. テストが本当にバグを捕まえられるかを、わざとバグ（変異）を埋めて確かめたいときに使う。
---

# mutation-probe: plant bugs on purpose to measure test sensitivity

Passing tests do not prove that the tests can catch bugs.
One way to check is a sensitivity analysis: build variants with deliberate bugs and see whether verification detects them.
This skill plants small bugs in core logic one at a time and records whether the tests fail.

## When to use
- After implementing logic where mistakes are costly: authentication, payments, permissions, state transitions
- When "the tests pass" but you do not know whether those tests are enough

Running it everywhere takes a long time. Limit it to the high-stakes logic.

## Steps

1. **Pick the target and a limit.** Choose the file and function. Set a number of mutants (about 5–10) or a time limit. When you hit the limit, stop and leave the rest untried.
2. **Save the current state and check the baseline passes.** Run `snapshot` and `baseline` below. If the baseline fails, every mutant looks "killed". Fix it before trying mutants.
3. **Try mutants one at a time.** Change exactly one place each time. The easiest way is `mutate <file> '<exact text>' '<replacement>' '<description>'`: it backs up the file, makes the replacement, runs `CHECK_CMD`, runs the tests, records the result, and restores the file. Set `CHECK_CMD` to a parse or compile check (e.g. `node --check file.js`, `npx tsc --noEmit`, `python -m py_compile file.py`); mutants that fail it are recorded as `excluded (除外)`, because a test run cannot tell a syntax error from a real failure. For edits `mutate` cannot express, back up with `begin`, edit, then run `probe` — check that the mutant compiles first, and if unsure read `$PROBE_DIR/last.out` after a `killed (検出)` result. When done, check with `verify_restored`.
4. **Deal with survivors.** Either add a test that kills the mutant, or report it as unverified scope. Record which you did. Adding tests changes the working tree, so take a new snapshot (`snapshot`) after adding them and before probing the survivors again.
5. **Report in the format at the end.**

## Making mutants

Prioritize code tied to the spec's `## Safety (安全性)` and `## Invariants (不変条件)` (in `SPEC.md` or `specs/<feature-name>.md`).

| Kind | Examples |
| --- | --- |
| Shift a boundary by one | `>` to `>=`, `<= 50` to `< 50` |
| Flip a comparison or logic | `==` to `!=`, `&&` to `\|\|`, drop a `!` |
| Nudge a value | `100` to `101`, `0` to `1`, floor to round |
| Remove a step | remove a permission check's `return`, remove a validation call |
| Change a return value | always return `true`, return an empty list |

- **Mutants that break compilation or syntax do not count.** The tests fail trivially, which says nothing about their sensitivity.
- **Exclude mutants that do not change behavior.** If the behavior is the same (an equivalent mutant), surviving is not a problem. When a mutant survives, first check whether it is equivalent.
- If a language-specific tool is available (Stryker for JavaScript/TypeScript, mutmut for Python, PIT for Java, …), you may use it. Still limit the target, and report in the same format.

## Commands

Define the functions and call them in the same shell.

```bash
# Test command. It must actually run the tests that cover the target logic.
TEST_CMD="npm test"
# Optional. A command that checks the code still parses or compiles (e.g. "node --check src/discount.js",
# "npx tsc --noEmit", "python -m py_compile app.py"). mutate excludes mutants that fail it. Empty = no check.
CHECK_CMD=""
PROBE_LOG="mutation-probe.log"
PROBE_DIR="${PROBE_DIR:-$(mktemp -d)}"

# Save the current state (including uncommitted changes). verify_restored compares against it at the end.
snapshot() {
  git diff > "$PROBE_DIR/before.diff"
  echo "snapshot saved (今の状態を控えた)"
}

# Check that the working tree is back to the snapshot state.
verify_restored() {
  if git diff | cmp -s - "$PROBE_DIR/before.diff"; then
    echo "restored (元のまま): same as at snapshot"
  else
    echo "NOT restored (元に戻っていない): compare git diff with the snapshot ($PROBE_DIR/before.diff)"
    return 1
  fi
}

# Backup file name, derived from a checksum of the path so different files never collide.
_probe_orig() {
  printf '%s/%s.orig' "$PROBE_DIR" "$(printf '%s' "$1" | cksum | tr ' ' '_')"
}

# Check that the tests pass before any mutation.
baseline() {
  if bash -c "$TEST_CMD" > "$PROBE_DIR/baseline.out" 2>&1; then
    echo "baseline passed (基準のテストは通過): mutants can be tried"
  else
    echo "baseline FAILED (基準のテストが失敗): fix it before trying mutants (output: $PROBE_DIR/baseline.out)"
    return 1
  fi
}

# Call before editing. Backs up the file as it is now, uncommitted changes included.
begin() {
  cp -p "$1" "$(_probe_orig "$1")"
}

# Call after editing. Runs the tests, records the result, and restores the backed-up file.
# $1 = the edited file, $2 = a description of the mutant
probe() {
  local orig; orig=$(_probe_orig "$1")
  [ -f "$orig" ] || { echo "no backup (控えがない): run begin $1 first"; return 2; }
  if cmp -s "$orig" "$1"; then
    echo "file unchanged (書き換えていない): put a mutant in before calling probe"
    rm -f "$orig"; return 2
  fi
  local result
  if bash -c "$TEST_CMD" > "$PROBE_DIR/last.out" 2>&1; then result="survived (見逃し)"; else result="killed (検出)"; fi
  cp -p "$orig" "$1" && rm -f "$orig"
  printf '%s\t%s\t%s\n' "$result" "$1" "$2" | tee -a "$PROBE_LOG"
}

# Put one mutant in, check it with CHECK_CMD, and probe it, in one call.
# Replaces the exact text $2 (it must occur exactly once in the file) with $3. $1 = file, $4 = description
mutate() {
  local content before after
  content=$(cat "$1"; printf x); content=${content%x}
  before=${content%%"$2"*}; after=${content#*"$2"}
  case $content in *"$2"*) ;; *) echo "not unique (一意でない): the text is not in $1"; return 2 ;; esac
  case $after in *"$2"*) echo "not unique (一意でない): the text occurs more than once in $1"; return 2 ;; esac
  [ -n "$2" ] || { echo "not unique (一意でない): empty text"; return 2; }
  begin "$1"
  printf '%s%s%s' "$before" "$3" "$after" > "$1"
  if [ -n "$CHECK_CMD" ] && ! bash -c "$CHECK_CMD" > "$PROBE_DIR/check.out" 2>&1; then
    cp -p "$(_probe_orig "$1")" "$1" && rm -f "$(_probe_orig "$1")"
    printf '%s\t%s\t%s\n' "excluded (除外)" "$1" "$4 — does not compile" | tee -a "$PROBE_LOG"
    return 0
  fi
  probe "$1" "$4"
}
```

Example:

```bash
CHECK_CMD="node --check src/discount.js"
snapshot
baseline
# One call per mutant: replace the text, check it compiles, run the tests, restore
mutate src/discount.js 'r > 50' 'r >= 50' 'rate cap boundary: > to >='
mutate src/discount.js 'Math.floor(' 'Math.round(' 'floor to round'
# Or edit by hand: begin, edit exactly one place, probe
begin src/discount.js
# (edit src/discount.js here)
probe src/discount.js 'removed the negative-total clamp'
# After trying all mutants
verify_restored
```

- `probe` records `killed (検出)` if the tests fail and `survived (見逃し)` if they pass. `mutate` also records `excluded (除外)` when `CHECK_CMD` fails.
- `mutate` refuses text that occurs zero times or more than once (`not unique (一意でない)`); include more surrounding text until it is unique. Multi-line text works (e.g. `$'line1\nline2'` in bash).
- Editing is most reliable with your agent's file-editing feature. With `sed`, macOS needs `sed -i '' 's/before/after/' file` and GNU (Linux) needs `sed -i 's/before/after/' file`.
- If you stop midway, restore from the `.orig` files in `$PROBE_DIR`. At the end, `verify_restored` checks the state matches the `snapshot`, even with uncommitted changes.
- `mutation-probe.log` is a working file. Delete it once the results are in your report.

## Report format

```markdown
## Sensitivity analysis

- Target: <file and function>
- Test command: <TEST_CMD>
- Mutants tried: <N> (killed <A>, survived <B>, excluded <C>). Count by the first result, before adding tests. Mutants killed after adding a test go in the "Action" column.
- Limit: <count or time>. Say so if you stopped at the limit.

| Result | Mutant | Action |
| --- | --- | --- |
| killed (検出) | rate cap `>` to `>=` | none |
| survived (見逃し) | floor to round | added test `rounds down fractions`, confirmed killed |
| survived (見逃し) | removed a log line | excluded as equivalent (no behavior change) |

### Not verified
- (mutants left surviving and why; places not tried)
```

## Notes
- The mutants you tried are a tiny fraction of all possible bugs. "All killed" holds only for the mutants you tried.
- After adding a test for a survivor, `probe` the same mutant again and confirm it is now `killed (検出)`.
- Carry the result into the "Not verified" part of `evidence-report` from the same collection.
