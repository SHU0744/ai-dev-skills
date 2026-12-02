---
name: write-spec
description: Use when writing a spec, acceptance criteria, or invariants before an AI implements a feature — fix the end state, safety and liveness properties, invariants, and unverified scope in SPEC.md with human approval. 実装の前に、正解の基準（オラクル）と守るべきルールを SPEC.md に固定したいときに使う。
---

# write-spec: pin the oracle in SPEC.md

If you just ask an AI to "verify there are no bugs", it tends to invent lenient pass criteria that suit itself.
This skill makes a human check and pin those criteria (the oracle) before implementation starts.

## When to use
- Before handing a new feature or change to an AI
- Before changing existing behavior, when what must be preserved is not written down

## Steps

1. **Check for an existing spec and decide where the draft goes.** Never overwrite an existing file. Decide in this order:
   - No spec file: write `SPEC.md` at the repository root.
   - `SPEC.md` exists for the same feature: write `SPEC.proposed.md` next to it and show the difference with `diff -u SPEC.md SPEC.proposed.md`.
   - `SPEC.md` exists for a different feature: do not append; write `specs/<feature-name>.md`. Add "is this split OK?" to the questions for the human.
   - `specs/<feature-name>.md` already exists: write `specs/<feature-name>.proposed.md` and show the difference.
2. **Ask for the purpose.** What is it for, who uses it, what counts as success — in the requester's own words. Do not fill this in by guessing. If you cannot ask the human right now, skip step 2, go to step 3, and write your questions into the draft.
3. **Write the draft.** Follow "SPEC.md structure" below. Prefix every line the AI filled in with `【提案 / PROPOSAL】`. **Do not change the headings** — later skills look sections up by these names. If you cannot ask the human right now, put the questions at the top under `## Questions for the human (人間への質問)` and mark guessed lines with `【提案 / PROPOSAL】`. Once approved, delete that section and the markers. Do not commit the draft before it is approved.
4. **The human verifies.** Do the "Verification" below; pin only what the human approved. Concrete examples may go into the draft before approval, marked `【提案 / PROPOSAL】`. Once approved, keep them under `## Invariants (不変条件)` as "Examples".
5. **Pin it.** Pinning means recording the approval. After removing the questions section and the markers, write `Approved (承認): <who>, <date>` at the top of the file and commit that state. If you wrote a `.proposed.md`, apply the approved content to the original file and delete the `.proposed.md`. Once pinned, the implementation side does not edit it. To change it, propose the change to the human with the reason.

## SPEC.md structure

The headings are bilingual on purpose: the same names work whether the rest of the spec is in English or Japanese. Keep them exactly as written.

```markdown
## Final state (最終状態)
(The result to reach, not the procedure. "X can …", "the system is in state …")

## Safety (安全性)
(What must never happen: crossing permission boundaries, a negative balance, …)

## Liveness (活性)
(What must eventually happen: no infinite loop, always reaches a completed state, …)

## Invariants (不変条件)
(Business rules that hold at every point. Include concrete values and boundaries.)

## Environment assumptions (環境仮定)
(Conditions taken as given: input ranges, external service behavior, fairness of scheduling, …)

## Unverified scope (未検証の範囲)
(What is not checked this time, or cannot be. If you write "none", give the grounds.)
```

## Writing guidelines

- **Write the end state, not the procedure.** Not "call A then B" but "the order is confirmed and stock has decreased".
- **Separate safety from liveness.** Safety: "nothing bad happens". Liveness: "something good eventually happens". With safety alone, an implementation that does nothing passes. With liveness alone, an implementation that does something bad on the way passes. Write both.
- **Separate fuzzy judgment from strict rules.** Fuzzy judgments (tone of a message) belong to people or an LLM. Strict rules (money, permissions) are written so types and tests can check them mechanically.
- **Use concrete values.** Not "not too many" but "at most 1000 items".
- **Check that the assumptions do not contradict each other.** Contradictory assumptions make anything provable.

## Verification (before pinning an AI-written oracle)

An AI tends to guess the oracle, and the range it accepts as correct ends up wider than intended. Before pinning, check:

1. **Concrete examples.** List at least three "this input gives this result" cases and have the human judge each. Include boundary values.
2. **Look for counterexamples.** Think of "an implementation that satisfies this spec but is still wrong". For example, "no bug if no exception is thrown" misses deadlocks and wrong results. Make sure such implementations do not pass.
3. **Make the AI say what it treats as a bug.** Have it explain, and fix what differs from the intent.
4. **Fill in the unverified scope.** Whatever cannot be written down goes, openly, under "Unverified scope".

## Notes

- Natural-language specs are read in different ways. Settle disputed points with concrete examples.
- The spec file (`SPEC.md` or `specs/<feature-name>.md`) is the reference for later skills (`cheat-check`, `evidence-report`). Do not rename its sections.
- When using formal methods (Lean, TLA+, Alloy, …), still pin the criteria with this skill first. The tools then check the pinned criteria mechanically.
