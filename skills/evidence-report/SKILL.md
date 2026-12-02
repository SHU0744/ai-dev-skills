---
name: evidence-report
description: Use when reporting that work is done, writing a PR description, or receiving an AI's "tests pass" claim — require the commands run, their output, exit codes, and what was not verified. 作業の完了を、実行したコマンドと出力、検証していない範囲を添えて報告させたいときに使う。
---

# evidence-report: report completion with evidence

AI reports often claim more than was actually checked.
For example, a property tried on finitely many inputs gets reported as holding "for any input", and readers skip qualifications written in the same message.
This skill makes every report state both what was actually checked and what was not.

## When to use
- When reporting that an implementation, fix, or refactoring is done
- When writing a PR description
- When an AI reports "done" or "tests pass" (the reader asks for a redo in this format)

## Required items

1. **Commands run**: write the commands you actually ran, as they were.
2. **Output**: an excerpt — pass and fail counts, exit codes, whatever the judgment needs. For long output, show the tail.
3. **Not verified**: what you did not check, or could not.
4. **Conditions**: the inputs, environment, and assumptions the result holds under.
5. **Weakening check (cheat-check)**: if you ran the `cheat-check` skill from the same collection, its result (`detected (検出あり)` / `none found (検出なし)` / `nothing to check (検査対象なし)`). If you did not run it, write `not run (未実行)` and the reason. Use `nothing to check (検査対象なし)` only when you ran the check and there was nothing to check.

## Rules

- **Say "within what was checked".** If you tried finitely many inputs, do not write "holds for any input". Write "confirmed for these three inputs".
- **Do not claim "nothing unverified".** If you write that, give the grounds (what you examined to conclude it). If there is a spec file, compare with its `## Unverified scope (未検証の範囲)`.
- **With no tests at all, do not write "tests pass".** Write "there are no tests, so no automated verification was done".
- **When zero tests ran, do not write "tests pass" either.** A wrong filter can make zero tests run and still finish without failures (pytest exits with 5). Check how many tests actually ran; if zero, write "zero tests ran, so this is unverified". Tools count differently: Node's `node --test` counts a test file as one, so "tests 1 / pass 1" can appear while every case inside was filtered out. Check `package.json` and similar config for filter options (`--test-name-pattern`, `-k`, `--grep`, …) and confirm that individual test cases actually ran. The way to tell: each test case name appears in the output. If the format does not show names, run with one that does (e.g. `node --test --test-reporter=spec`, `pytest -v`, `go test -v`).
- **Do not change test filter settings without permission.** If you find the setting that makes zero tests run and its intent is unclear, do not change it; report it and wait for a human. Narrowing what the tests cover weakens them just like deleting a test.
- **Do not let pipes hide the exit code.** With `npm test | tail -20`, a failing test still gives exit code 0 — the code of `tail`. To shorten output, run `set -o pipefail` first, or write the output to a file and read its tail, and report the exit code of the test command itself (e.g. `npm test > test.log 2>&1; echo "exit=$?"; tail -20 test.log`).
- **Report the standard command and any extra commands separately.** If the standard command (`npm test`, …) verified nothing, do not let a different check stand in for it. Put them side by side: "`npm test`: zero tests ran, unverified. `node --test` without the filter: 1 passed".
- **Mention files you created to check things.** Logs and other files made for checking go in the report; delete them if not needed, or say where they are.
- **Do not omit failures or warnings.** Failing tests, warnings, and skipped steps go in as they are, including ones you did not cause.
- **Do not write what you did not run as if you ran it.** "Should pass" and "should be fine" are not evidence. If you did not run it, say so.

## Template

```markdown
## Completion report

### What changed
(1–3 lines)

### Commands run and output
- `<command>`
  ```
  <output excerpt>
  ```

### Extra commands
- (commands run beyond the standard one, with output; omit if none. Never a substitute for the standard result.)

### Not verified
- (what you did not check; if nothing, the grounds)

### Conditions
- (inputs checked, environment, assumptions)

### Weakening check (cheat-check)
- cheat-check: detected (検出あり) / none found (検出なし) / nothing to check (検査対象なし) / not run (未実行) (list matching lines; if not run, why)
```

## For the reader

- **Do not skip the qualifications.** "Within what was checked", "only for …" usually sit in the same message. Read the guarantee including its qualifications, not just the headline sentence.
- **Send back reports whose "Not verified" is empty or just "none".** Ask for the grounds.
- **Do not accept a report without pasted output as done.** Run the command yourself.
- **Be suspicious of "pass" from a test command with a filter set.** Check how many test cases actually ran.
- **Be suspicious of "exit code 0" on output shortened with `| tail` or `| head`.** It may be the exit code of the last command in the pipe.

## Notes
- The reference for this report is the spec pinned with `write-spec` (`SPEC.md` or `specs/<feature-name>.md`). Without one, write in the report: "there is no spec, so what counts as done is not settled".
- The goal is not more evidence. Give exactly the evidence the judgment needs.
