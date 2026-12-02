# Agent skills for AI-driven development: pin the oracle, catch the cheats

[![test](https://github.com/SHU0744/ai-dev-skills/actions/workflows/test.yml/badge.svg)](https://github.com/SHU0744/ai-dev-skills/actions/workflows/test.yml)

[日本語](README.md) | English

A set of agent skills that keep quality up when you hand implementation to an AI:

1. **A human pins down what "correct" means before any code is written** (`write-spec`)
2. **Check whether the tests actually catch bugs, by planting bugs on purpose** (`mutation-probe`)
3. **Detect test and spec tampering in the diff, mechanically** (`cheat-check`)
4. **Have a different model review the change against the spec** (`cross-review`)
5. **Report completion with evidence, not a claim** (`evidence-report`)

Each skill has an English `SKILL.md` (what agents load) and a Japanese translation, `SKILL.ja.md`, for human readers. The commands are identical in both, and the names other skills rely on — spec headings such as `## Invariants (不変条件)` and result labels such as `detected (検出あり)` — are bilingual, so specs and reports work in either language.

The skills use the `SKILL.md` format, so any agent that reads that format can use them. They do not depend on Claude Code-specific features (subagents, hooks, `/loop`, and so on).

## Skills

Listed in the order you would use them. Each also works on its own.

| # | Skill | Use when |
| --- | --- | --- |
| 1 | [`write-spec`](skills/write-spec/SKILL.md) | Before implementation, to fix the end state, safety and liveness properties, invariants, and unverified scope in `SPEC.md` with human approval |
| 2 | [`mutation-probe`](skills/mutation-probe/SKILL.md) | To check whether the tests for core logic really catch bugs |
| 3 | [`cheat-check`](skills/cheat-check/SKILL.md) | To find skipped tests, disabled type checks, weakened or deleted assertions, spec edits, CI/config bypasses, and `sorry`/`axiom` in AI-written changes |
| 4 | [`cross-review`](skills/cross-review/SKILL.md) | To get a spec-based review from a model other than the one that wrote the change |
| 5 | [`evidence-report`](skills/evidence-report/SKILL.md) | To report completion with the commands run, their output and exit codes, and what was not verified |

`mutation-probe` and `cross-review` take effort, so use them on code where mistakes are costly (auth, payments, state machines).

```
write-spec → (AI implements) → mutation-probe → cheat-check → cross-review → evidence-report
pin the oracle   code + tests    test sensitivity   find cheats   other-model review   evidence report
```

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
- Verification is limited. What has been checked: the commands in each skill behave as expected in throwaway git repositories, and `npx skills add` installs them. A separate agent (Claude Sonnet) has tried `write-spec`, `cheat-check`, and `evidence-report` twice each, and `mutation-probe` and `cross-review` once each, on small examples. The `cross-review` trial used Codex CLI as the reviewer.

## Design principles

- **Humans spend their time on the criteria.** Asking an AI to "verify there are no bugs" lets it invent lenient criteria. A human checks and pins the criteria instead.
- **Detection is deterministic first.** Whatever `git diff` and `grep` can find is not left to an AI's eyes.
- **Do not overstate guarantees.** Reports always separate what was checked from what was not.

## Sources and caveats

The skills build on two Japanese articles:

- [Pitfalls of "vibe formal methods" (Kuniwak)](https://blog.kuniwak.com/entry/vibe-fm)
- [Making AI agents follow business rules with Lean theorem-proving guardrails (freee Developers Hub)](https://developers.freee.co.jp/entry/lean-formal-verification-ai-agent-guardrails)

Please note:

- The experiments in those articles are small (Kuniwak: one repository, one model, about three runs per condition; freee: evaluation still in progress). These skills come with no guarantee of effect.
- The concrete detection patterns and commands in the skills were written by this repository's author based on the articles' ideas; they are not taken from the articles.
- The quality of the criteria is bounded by what a human actually checked.

## Tests

Tests check the commands in each skill (`cheat-check` detection, `mutation-probe` restore, the `cross-review` review package, and more) and the `SKILL.md` frontmatter. They build throwaway git repositories, plant cheats or mutants, and check that the skill commands behave as expected.

```bash
npm ci --prefix tests   # first time only (installs the YAML parser)
bash tests/run.sh
```

Requires bash, git, and Node.js. GitHub Actions runs them on Ubuntu and macOS for every push and pull request.

The tests cover command behavior and parts of the text; they do not check how an agent follows the skills.

## License

[MIT](LICENSE)
