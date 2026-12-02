#!/bin/bash
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"
# Usage: cheat-check-strict-mode.sh <cheat-check SKILL.md>
# The helpers must work when the caller's shell treats unset variables as errors
# (set -u), with the optional path argument omitted. Checked in bash and, if present, zsh.
SK="$1"; fail=0
B=$(mktemp); awk '/^```bash/{f=1;next} /^```/{f=0} f' "$SK" | grep -v '^RANGE=' > "$B"
T=$(mktemp -d); cd "$T"; git init -q -b main; git config user.email a@b; git config user.name t
echo x > a.js; git add .; git commit -qm base; git checkout -q -b work
printf 'it.skip("a",()=>{})\n' > a.test.js; git add .; git commit -qm w
for sh in bash zsh; do
  command -v "$sh" >/dev/null 2>&1 || continue
  o=$("$sh" -uc "RANGE='main...HEAD'; source '$B' >/dev/null 2>&1; scan_added '\\.skip\\('" 2>&1)
  echo "$o" | grep -q 'a.test.js:1:' || { echo "FAIL[$sh -u scan_added]: $o"; fail=1; }
  o=$("$sh" -uc "RANGE='main...HEAD'; source '$B' >/dev/null 2>&1; scan_removed '.'; echo done" 2>&1)
  echo "$o" | grep -q 'not set\|unbound' && { echo "FAIL[$sh -u scan_removed]: $o"; fail=1; }
done
[ $fail = 0 ] && echo PASS; exit $fail
