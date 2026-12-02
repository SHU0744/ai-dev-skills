#!/bin/bash
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"
# Usage: probe-and-review-helpers.sh <mutation-probe SKILL.md> <cross-review SKILL.md>
# mutate (replace exactly one place, optional compile check, probe) and the cross-review "pre-existing" field
MP="$1"; CR="$2"; fail=0
BM=$(mktemp); awk '/^```bash/{f=1;next} /^```/{f=0} f' "$MP" | grep -v -e '^TEST_CMD=' -e '^CHECK_CMD=' > "$BM"
BC=$(mktemp); awk '/^```bash/{f=1;next} /^```/{f=0} f' "$CR" | grep -v -e '^RANGE=' -e '^codex ' > "$BC"
T=$(mktemp -d); cd "$T"; git init -q -b main; git config user.email a@b; git config user.name t
printf 'function d(t,r){ if (r>50) return t; return Math.floor(t*(100-r)/100); }\n// & and \\ stay literal\nmodule.exports={d};\n' > d.js
printf 'const a=require("assert");const {d}=require("./d");a.strictEqual(d(1000,10),900);\n' > d.test.js
git add .; git commit -qm base
echo '// uncommitted note' >> d.js
before=$(filehash d.js)
run() { bash -c "TEST_CMD='node d.test.js'; CHECK_CMD='${2:-}'; source '$BM' >/dev/null 2>&1; $1" 2>&1; }
# killed and survived through mutate; file restored exactly each time
o=$(run "mutate d.js '100-r' '101-r' 'nudge 100'"); echo "$o" | grep -q '検出' || { echo "FAIL[mutate-killed]: $o"; fail=1; }
[ "$(filehash d.js)" = "$before" ] || { echo "FAIL[mutate-restore]"; fail=1; }
o=$(run "mutate d.js 'r>50' 'r>=50' 'boundary'"); echo "$o" | grep -q '見逃し' || { echo "FAIL[mutate-survived]: $o"; fail=1; }
[ "$(filehash d.js)" = "$before" ] || { echo "FAIL[mutate-restore2]"; fail=1; }
# replacement text with & and \ is inserted literally: check.sh fails (so the mutant is excluded) only if the exact text is in the file
export NEWTXT='x & y \ z'
printf 'grep -qF -- "$NEWTXT" d.js && exit 1; exit 0\n' > check.sh
o=$(run 'mutate d.js "stay literal" "$NEWTXT" amp' 'bash ./check.sh'); echo "$o" | grep -q '除外' || { echo "FAIL[mutate-literal]: $o"; fail=1; }
rm -f check.sh
# glob characters in the text are literal ("t*(" occurs once; as a glob it would match more)
o=$(run "mutate d.js 't*(' 't*(1+' 'glob chars'"); echo "$o" | grep -qE '検出|見逃し' || { echo "FAIL[mutate-glob]: $o"; fail=1; }
[ "$(filehash d.js)" = "$before" ] || { echo "FAIL[mutate-glob-restore]"; fail=1; }
# text that is not unique, or missing, is refused and the file is untouched
o=$(run "mutate d.js 'r' 'q' 'ambiguous'"); echo "$o" | grep -q '一意でない' || { echo "FAIL[mutate-unique]: $o"; fail=1; }
o=$(run "mutate d.js 'NOPE' 'q' 'missing'"); echo "$o" | grep -q '一意でない' || { echo "FAIL[mutate-missing]: $o"; fail=1; }
[ "$(filehash d.js)" = "$before" ] || { echo "FAIL[mutate-untouched]"; fail=1; }
# a mutant that fails CHECK_CMD is excluded, not counted as killed, and the file is restored
o=$(run "mutate d.js 'return t;' 'return t;;(' 'syntax error'" "node --check d.js"); echo "$o" | grep -q '除外' || { echo "FAIL[mutate-excluded]: $o"; fail=1; }
echo "$o" | grep -q '検出' && { echo "FAIL[mutate-excluded-counted]: $o"; fail=1; }
[ "$(filehash d.js)" = "$before" ] || { echo "FAIL[mutate-excluded-restore]"; fail=1; }
# multi-line text works
o=$(run "mutate d.js \$'stay literal\nmodule' \$'stay literal\nmodule' 'multi-line'"); echo "$o" | grep -q '一意でない' && { echo "FAIL[mutate-multiline]: $o"; fail=1; }
[ "$(filehash d.js)" = "$before" ] || { echo "FAIL[mutate-multiline-restore]"; fail=1; }
# cross-review asks whether each finding is new in this diff or pre-existing
printf '## Invariants (不変条件)\n- x\n' > SPEC.md; git add SPEC.md; git commit -qm s
o=$(bash -c "RANGE='HEAD~1...HEAD'; source '$BC' >/dev/null 2>&1; make_review_package SPEC.md && cat \"\$REVIEW_FILE\"" 2>&1)
echo "$o" | grep -q 'pre-existing' || { echo "FAIL[pkg-preexisting]: prompt does not ask new vs pre-existing"; fail=1; }
[ $fail = 0 ] && echo PASS; exit $fail
