#!/bin/bash
# Runs every skill test. Usage: tests/run.sh
set -u
here="$(cd "$(dirname "$0")" && pwd)"
S="$(cd "$here/.." && pwd)/skills"
# Behavior tests run against both the English SKILL.md and the Japanese SKILL.ja.md
# (their code blocks are identical); Japanese prose checks run against SKILL.ja.md.
p() { echo "$S/$1/SKILL${2:-}.md"; }

failed=0
check() {  # $1 = name, rest = command
  local name="$1"; shift
  local log; log=$(mktemp)
  if "$@" >"$log" 2>&1; then
    echo "ok   $name"
  else
    echo "FAIL $name"; sed 's/^/     /' "$log"; failed=$((failed + 1))
  fi
}

for v in "" ".ja"; do
  tag=${v:-.en}
  check "cheat-check-basic$tag"         bash "$here/cheat-check-basic.sh" "$(p cheat-check $v)"
  check "cheat-check-empty-binary$tag"  bash "$here/cheat-check-empty-binary.sh" "$(p cheat-check $v)"
  check "cheat-check-path-filter$tag"   bash "$here/cheat-check-path-filter.sh" "$(p cheat-check $v)"
  check "cheat-check-strict-mode$tag"   bash "$here/cheat-check-strict-mode.sh" "$(p cheat-check $v)"
  check "probe-and-review-basic$tag"    bash "$here/probe-and-review-basic.sh" "$(p mutation-probe $v)" "$(p cross-review $v)"
  check "probe-and-review-helpers$tag"  bash "$here/probe-and-review-helpers.sh" "$(p mutation-probe $v)" "$(p cross-review $v)"
done
check skills-review-gaps.ja        bash "$here/skills-review-gaps.sh" "$(p cheat-check .ja)" "$(p evidence-report .ja)" "$(p write-spec .ja)"
check skills-scope-and-prose.ja    bash "$here/skills-scope-and-prose.sh" "$(p cheat-check .ja)" "$(p evidence-report .ja)" "$(p write-spec .ja)"
check probe-and-review-restore.ja  bash "$here/probe-and-review-restore.sh" "$(p mutation-probe .ja)" "$(p cross-review .ja)"
check skills-bilingual             bash "$here/skills-bilingual.sh" "$S"

if [ ! -d "$here/node_modules/js-yaml" ]; then
  (cd "$here" && npm install --silent --no-audit --no-fund >/dev/null 2>&1)
fi
check frontmatter                node "$here/check-frontmatter.mjs"

echo
if [ "$failed" -eq 0 ]; then echo "all passed"; else echo "$failed failed"; fi
exit "$failed"
