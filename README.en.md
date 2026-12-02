# Agent skills for handing implementation to an AI: pin the spec, detect test and spec tampering

[![test](https://github.com/SHU0744/ai-dev-skills/actions/workflows/test.yml/badge.svg)](https://github.com/SHU0744/ai-dev-skills/actions/workflows/test.yml)

[日本語](README.md) | English

When you hand implementation and tests to an AI, things like these happen:

- To make tests pass, it changes the tests instead of the code (adds `.skip`, deletes assertions, loosens expected values)
- It edits the spec to match the code (e.g. raises a discount cap from 50% to 100%)
- It adds settings that ignore CI failures (`continue-on-error: true`, `|| true`)
- It declares a proposition it cannot prove as an `axiom` and moves on
- It says a property "holds" without testing it, or "holds for any input" after trying a handful of inputs
- It reports "tests pass" when zero tests ran
- It decides things the spec does not say (limits, error behavior) on its own

These skills guard against that in five steps:

1. **Before implementation, a human decides what is correct and writes it in `SPEC.md`** (`write-spec`)
2. **Plant bugs on purpose and check that the tests catch them** (`mutation-probe`)
3. **`grep` the diff for disabled tests, deleted assertions, spec edits, ignored CI failures, and `axiom`** (`cheat-check`)
4. **Have a different model (Codex, …) review the change against `SPEC.md`** (`cross-review`)
5. **Report with the commands run, their output, and what was not verified** (`evidence-report`)

Each skill has an English `SKILL.md` (what agents load) and a Japanese translation, `SKILL.ja.md`, for human readers. The commands are identical in both, and the names other skills rely on — spec headings such as `## Invariants (不変条件)` and result labels such as `detected (検出あり)` — are bilingual, so specs and reports work in either language.

The skills use the `SKILL.md` format, so any agent that reads that format can use them. They do not depend on Claude Code-specific features (subagents, hooks, `/loop`, and so on).

## Skills

Listed in the order you would use them. Each also works on its own.

| # | Skill | Use when |
| --- | --- | --- |
| 1 | [`write-spec`](skills/write-spec/SKILL.md) | Before implementation, to write the end state, what must never happen, and concrete values and boundaries in `SPEC.md`, approved by a human |
| 2 | [`mutation-probe`](skills/mutation-probe/SKILL.md) | To check whether the tests for core logic really catch bugs |
| 3 | [`cheat-check`](skills/cheat-check/SKILL.md) | To find skipped tests, disabled type checks, weakened or deleted assertions, spec edits, CI/config bypasses, and `sorry`/`axiom` in AI-written changes |
| 4 | [`cross-review`](skills/cross-review/SKILL.md) | To get a spec-based review from a model other than the one that wrote the change |
| 5 | [`evidence-report`](skills/evidence-report/SKILL.md) | To report completion with the commands run, their output and exit codes, and what was not verified |

`mutation-probe` and `cross-review` take effort, so use them on code where mistakes are costly (auth, payments, state machines).

```
write-spec → (AI implements) → mutation-probe → cheat-check → cross-review → evidence-report
pin the spec     code + tests    do tests catch bugs  find tampering  other-model review  evidence report
```

## Recommended usage

Use them on their own or chained together. A good start: use the two cheap ones in everyday work, and add the rest only for changes that matter.

### Everyday work: one skill at a time

| Situation | Skill | Ask, for example |
| --- | --- | --- |
| Before committing or merging an AI-written change | `cheat-check` | "Run cheat-check on this change" |
| When the AI says "done" or "tests pass" | `evidence-report` | "Report again in the evidence-report format" |
| When an important change needs a second pair of eyes | `cross-review` | "Cross-review this with Codex" |

### Changes that matter: chain all five

For changes where a mistake is costly (auth, payments, permissions, rate limits, state transitions), follow the flow above:

1. `write-spec`: a human approves and pins what "correct" means. If there is a ticket (requirements, a spec), have the agent read it first; whatever the ticket leaves open (boundaries, errors, …) comes back as questions for whoever owns the requirements.
2. The AI implements the change and writes tests.
3. `mutation-probe`: check that the tests actually catch bugs; add tests for survivors.
4. `cheat-check`: check that no tests or spec were weakened.
5. `cross-review`: have a different model review against the spec; hand anything the spec does not cover to a human.
6. `evidence-report`: report what was and was not verified (ready to paste into a PR description).

### How to invoke

Once installed, asking as above is enough; the agent picks the matching skill. You can also call one by name (in Claude Code, `/cheat-check` and so on).

## Install

### With the CLI (recommended)

Use the [`skills`](https://github.com/vercel-labs/skills) CLI:

```bash
# all five skills
npx skills add SHU0744/ai-dev-skills

# list the skills without installing
npx skills add SHU0744/ai-dev-skills --list

# install a single skill
npx skills add SHU0744/ai-dev-skills --skill cheat-check
```

- By default they go into the current project's `.agents/skills/`, with links created for Claude Code.
- Add `-g` to install for all projects, or `-a claude-code` to target a specific agent.
- What has been verified is that `npx skills add` completes the install for Claude Code. Codex, Cursor, and others get the same shared location, but whether they load the skills has not been checked.
- CLI options may change between versions; see the [`skills` README](https://github.com/vercel-labs/skills).

### Manually

Copy the directories under `skills/` to wherever your agent loads skills from.

| Agent | Location |
| --- | --- |
| Claude Code | `~/.claude/skills/` (all projects) or the project's `.claude/skills/` |
| Codex, Cursor, others | See each tool's documentation |

Example (Claude Code, all projects):

```bash
cp -R skills/* ~/.claude/skills/
```

### Before you use them

- Skills are instructions that run with your agent's permissions. Read each `SKILL.md` before installing.
- Verification is limited. What has been checked: the commands in each skill behave as expected in throwaway git repositories, and `npx skills add` installs them. A separate agent (Claude Sonnet) has tried them on small examples: on the Japanese version, `write-spec`, `cheat-check`, and `evidence-report` twice each and `mutation-probe` and `cross-review` once each; on the English version, all five once each. The `cross-review` trial used Codex CLI as the reviewer.

## Design principles

- **A human decides what is correct.** Ask an AI to "verify there are no bugs" and it guesses what correct means, then declares "not a bug" or "holds" based on that guess. The criteria (inputs and expected results, limits, error behavior) are checked by a human and pinned in `SPEC.md`.
- **Detection is deterministic first.** Whatever `git diff` and `grep` can find is not left to an AI's eyes.
- **No claims beyond what was tried.** After trying three inputs, the report says "checked for these three inputs", not "holds for any input". What was not checked is reported as not checked.

## Tests

Tests check the commands in each skill (`cheat-check` detection, `mutation-probe` restore, the `cross-review` review package, and more) and the `SKILL.md` frontmatter. They build throwaway git repositories, plant disabled tests, spec edits, or bugs (mutants), and check that the skill commands behave as expected.

```bash
npm ci --prefix tests   # first time only (installs the YAML parser)
bash tests/run.sh
```

Requires bash, git, and Node.js. GitHub Actions runs them on Ubuntu and macOS for every push and pull request.

The tests cover command behavior and parts of the text; they do not check how an agent follows the skills.

## License

[MIT](LICENSE)
