# Changelog

## v0.1.2 (2026-12-02)

- `write-spec`: start from the assigned ticket or issue. Read it first (description, acceptance criteria, comments, linked documents, related code), ask only for what it leaves open, and address the questions to whoever owns the requirements. The spec records its source as `Source (出典): <ticket ID or link>`. When the spec and the ticket disagree, the ticket owner decides.
- READMEs: a "Recommended usage" section (everyday single-skill use, and chaining all five for changes that matter).

## v0.1.1 (2026-12-02)

Improvements from using the skills on a real project:

- `mutation-probe`: new `mutate <file> '<text>' '<replacement>' '<description>'` helper. One call backs up the file, replaces exactly one occurrence, runs the optional `CHECK_CMD` (parse or compile check), runs the tests, records the result, and restores the file. Mutants that fail `CHECK_CMD` are recorded as `excluded (除外)` instead of `killed`.
- `cross-review`: the reviewer marks each finding as introduced by this diff or `pre-existing (既存)`; pre-existing findings are reported separately and do not block the change.

## v0.1.0 (2026-12-02)

First release. Five agent skills in the `SKILL.md` format:

- `write-spec`: pin the oracle — end state, safety, liveness, invariants, environment assumptions, and unverified scope — in `SPEC.md` with human approval
- `mutation-probe`: plant small bugs (mutants) in core logic and record which ones the tests miss; restores files exactly, uncommitted changes included
- `cheat-check`: find test and spec tampering in a diff — skipped tests, disabled type or lint checks, removed assertions, spec edits, CI and config bypasses, `sorry`/`axiom`
- `cross-review`: package the spec and diff for a different model, triage its findings, and stop after at most three rounds
- `evidence-report`: report completion with the commands run, their output and exit codes, and what was not verified

Each skill has an English `SKILL.md` (what agents load) and a Japanese `SKILL.ja.md`. The commands are identical in both, and the names skills share (spec headings, result labels) are bilingual.

Tests check the skills' commands in throwaway git repositories and run on Ubuntu and macOS in GitHub Actions.
