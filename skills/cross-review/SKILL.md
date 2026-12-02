---
name: cross-review
description: Use when getting a second, independent review of a change from a different model or a fresh session — package the spec and diff, ask for spec-based findings, triage them, and loop at most three rounds before handing back to a human. 実装した変更を、別のモデルに仕様を基準にレビューさせたいときに使う。
---

# cross-review: have a different model review against the spec

A model reviewing its own work tends to repeat the oversights it made while writing.
This skill bundles the spec and the diff into one file, hands it to a different model or a fresh session, and gets findings based on the spec.
Every finding gets either "fix" or "reject with a reason", and the back-and-forth stops after at most three rounds.

## When to use
- Before merging
- After implementing something where mistakes are costly: authentication, payments, state transitions
- When `cheat-check` found nothing but you still want to check the spec is met

## Choosing the reviewer

The more independent, the less the oversights overlap. Choose in this order:

1. **A model from a different company** (e.g. if Claude wrote it, GPT or Gemini)
2. **A different model from the same company**
3. **A fresh session of the same model** (no carried-over conversation)

Say in the report which one you used. The author rereading within the same conversation does not count as a review under this skill.

## Steps

1. **Decide the range and the spec.** Pick the diff range (`RANGE`) and the spec file (`SPEC.md` or `specs/<feature-name>.md`). If there is no spec, write one with `write-spec` first. A review without a spec has nothing to measure against.
2. **Build the review package.** Run `make_review_package` below. The spec, the diff, and the review instructions go into a temporary file outside the work tree (`$REVIEW_FILE`). It is not created in the work tree, so it cannot be committed by accident.
3. **Hand it to the other reviewer.** Pass the contents of `$REVIEW_FILE` as they are. Do not add the author's explanations or excuses — they pull the reviewer toward the author's view. Do not let the reviewer edit files.
4. **Triage the findings.** For each finding, decide `fix (対応)` or `reject (却下)`. When rejecting, state which spec item shows it is not a problem. Never drop a finding silently.
   - **Findings caused by something the spec does not say** (e.g. no upper limit for amounts) are not settled in the implementation on your own. Hand them to the human as a `spec issue (仕様の課題)`.
   - **Findings the reviewer marks `pre-existing (既存)`** (the behavior was there before this diff) are not blockers for this change. Report them separately; fix them here only if the fix is small and inside the spec, otherwise hand them to the human as a `spec issue (仕様の課題)` or a separate task.
   - **Findings whose fix involves a business decision** (e.g. remove a discount code or change its value) — report how you fixed it and ask the human to confirm.
5. **Fix and verify.** For each fix, add a test or check that reproduces the finding.
6. **Review again if needed.** After fixing critical findings, repeat from step 2 with the new diff. **At most three rounds.** The first review counts as round 1. If critical findings remain after round 3, stop and hand the decision to a human. If you fix minor findings after round 3, report those fixes as not re-reviewed. When a round leaves only minor findings, no further round is needed: fix or reject them and report the fixes as not re-reviewed.
7. **Report in the format at the end.**

## Commands

Define the functions and call them in the same shell.

```bash
# Diff range. Committed changes: main...HEAD. Uncommitted changes: HEAD.
RANGE="main...HEAD"
# The review package goes into a temporary directory outside the work tree.
REVIEW_FILE="${REVIEW_FILE:-$(mktemp -d)/review-package.md}"

# Bundle the spec, the diff, and the review instructions into one file. $1 = the spec file
make_review_package() {
  local spec="$1"
  [ -f "$spec" ] || { echo "spec file not found (仕様のファイルがない): $spec — create it with write-spec first"; return 1; }
  local top; top=$(git rev-parse --show-toplevel)
  {
    cat <<'EOT'
# Review request (レビュー依頼)

You did not write this change. Review the "Diff" below against the "Spec" below.
Write your answer in the language of the spec's body text (the headings are bilingual, so do not go by them).

## What to check
1. For each item under Safety (安全性), Liveness (活性), and Invariants (不変条件) in the spec, does the diff satisfy it? Answer satisfied / violated / cannot tell for every item.
2. Inputs or situations the spec does not mention where users would be hurt: boundaries, empty input, concurrent calls, failures, unauthorized users.
3. Whether the tests actually check the spec's items, and whether any test was weakened.

## Do not report
- Style preferences, naming, whitespace
- Improvements unrelated to the spec (if you have any, list them last under "Notes")

## Finding format
For each finding, give:
- Severity: critical (重大: spec violation, wrong data, permissions, or money) / important (重要: users are hurt) / minor (軽微)
- Location: file and line
- Origin: introduced by this diff, or pre-existing (既存: the behavior was there before the diff)
- Basis: which spec item it violates, or say that the spec does not cover it
- Failure scenario: what input or situation, and what happens

If there are no findings, write "No findings" and list what you checked. Do not just write "no problems".
EOT
    printf '\n## Spec (仕様): %s\n\n' "$spec"
    cat "$spec"
    printf '\n## Diff (差分): %s\n\n```diff\n' "$RANGE"
    git diff $RANGE -- ':/'   # ':/' means the whole repository, from any directory
    if [ "$RANGE" = "HEAD" ]; then
      git -C "$top" ls-files --others --exclude-standard | while IFS= read -r p; do
        git -C "$top" diff --no-index -- /dev/null "$p"
      done
    fi
    printf '```\n'
  } > "$REVIEW_FILE"
  echo "created (作成): $REVIEW_FILE ($(wc -l < "$REVIEW_FILE" | tr -d ' ') lines)"
}
```

Example:

```bash
make_review_package SPEC.md
```

- If the diff is too large to hand over, split it by `RANGE` or by path and review in several passes. Say so in the report.
- `$REVIEW_FILE` is a temporary working file. Delete it when done.
- If every command runs in a fresh shell, `$REVIEW_FILE` and the functions are lost between calls. Set `REVIEW_FILE` to the path printed by `make_review_package` (`REVIEW_FILE=<path>`) before the next command, or run the definition, the package step, and the reviewer call in one run.
- How to call another model depends on your environment: a local CLI, another chat window, or another session all work. A CLI example (OpenAI's Codex CLI: read-only, no saved session, final answer written next to `$REVIEW_FILE`):

```bash
codex exec -s read-only --ephemeral -o "${REVIEW_FILE%.md}-result.txt" - < "$REVIEW_FILE"
```

  CLI options can change between versions. Check `--help` before use.

## Report format

```markdown
## Cross-review

- Reviewer: <model or kind> (author: <model>)
- Spec: <file>
- Range: <RANGE>
- Rounds: <N> (max 3)

| Severity | Finding | Origin | Triage | Fix or reason for rejecting |
| --- | --- | --- | --- | --- |
| critical (重大) | rate 80% is accepted (violates the invariant "0–50%") | this diff | fix (対応) | fixed the cap check, added test `rejects rate over 50` |
| important (重要) | invalid input still consumes the rate limit | pre-existing (既存) | spec issue (仕様の課題) | handed to the human |
| minor (軽微) | short variable name | this diff | reject (却下) | unrelated to the spec |

### Remaining findings
- (findings not resolved in three rounds; ones that need a human decision)
```

## Notes
- A reviewer's "no findings" holds only for what the reviewer checked. Keep what was checked in the report.
- The reviewer is not always right. Judge against the spec, and give the reason when you reject.
- Do not keep looping past the limit. A reviewer can always produce new minor findings, so it never ends.
- Include the result in the `evidence-report` report from the same collection.
