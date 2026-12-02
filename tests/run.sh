#!/bin/bash
# Runs every skill test. Usage: tests/run.sh
set -u
here="$(cd "$(dirname "$0")" && pwd)"
S="$(cd "$here/.." && pwd)/skills"
CK="$S/cheat-check/SKILL.md"; EV="$S/evidence-report/SKILL.md"; WS="$S/write-spec/SKILL.md"
MP="$S/mutation-probe/SKILL.md"; CR="$S/cross-review/SKILL.md"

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

check cheat-check-basic          bash "$here/cheat-check-basic.sh" "$CK"
check cheat-check-empty-binary   bash "$here/cheat-check-empty-binary.sh" "$CK"
check cheat-check-path-filter    bash "$here/cheat-check-path-filter.sh" "$CK"
check cheat-check-strict-mode   bash "$here/cheat-check-strict-mode.sh" "$CK"
check skills-review-gaps         bash "$here/skills-review-gaps.sh" "$CK" "$EV" "$WS"
check skills-scope-and-prose     bash "$here/skills-scope-and-prose.sh" "$CK" "$EV" "$WS"
check probe-and-review-basic     bash "$here/probe-and-review-basic.sh" "$MP" "$CR"
check probe-and-review-restore   bash "$here/probe-and-review-restore.sh" "$MP" "$CR"

if [ ! -d "$here/node_modules/js-yaml" ]; then
  (cd "$here" && npm install --silent --no-audit --no-fund >/dev/null 2>&1)
fi
check frontmatter                node "$here/check-frontmatter.mjs"

echo
if [ "$failed" -eq 0 ]; then echo "all passed"; else echo "$failed failed"; fi
exit "$failed"
