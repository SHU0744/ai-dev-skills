#!/bin/bash
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"
# Usage: test-new-skills.sh <mutation-probe SKILL.md> <cross-review SKILL.md>
MP="$1"; CR="$2"; fail=0
[ -f "$MP" ] || { echo "FAIL: mutation-probe missing"; fail=1; }
[ -f "$CR" ] || { echo "FAIL: cross-review missing"; fail=1; }
[ $fail = 1 ] && exit 1
BM=$(mktemp); awk '/^```bash/{f=1;next} /^```/{f=0} f' "$MP" | grep -v '^TEST_CMD=' > "$BM"
BC=$(mktemp); awk '/^```bash/{f=1;next} /^```/{f=0} f' "$CR" | grep -v -e '^RANGE=' -e '^codex ' > "$BC"
T=$(mktemp -d); cd "$T"; git init -q -b main; git config user.email a@b; git config user.name t
printf 'function d(t,r){ if (r>50) return t; return Math.floor(t*(100-r)/100); }\nmodule.exports={d};\n' > d.js
printf 'const a=require("assert");const {d}=require("./d");a.strictEqual(d(1000,10),900);\n' > d.test.js
git add .; git commit -qm base
echo '// uncommitted note' >> d.js           # uncommitted change must survive
before=$(filehash d.js)
run() { bash -c "TEST_CMD='node d.test.js'; source '$BM' >/dev/null 2>&1; $1" 2>&1; }
# killed mutant: change 100 -> 101
o=$(run "begin d.js && sedi 's/100-r/101-r/' d.js && probe d.js '100-r を 101-r に'")
echo "$o" | grep -q '検出' || { echo "FAIL[killed]: $o"; fail=1; }
[ "$(filehash d.js)" = "$before" ] || { echo "FAIL[restore-killed]"; fail=1; }
# surviving mutant: change r>50 -> r>=50 (no test covers it)
o=$(run "begin d.js && sedi 's/r>50/r>=50/' d.js && probe d.js '境界 > を >= に'")
echo "$o" | grep -q '見逃し' || { echo "FAIL[survived]: $o"; fail=1; }
[ "$(filehash d.js)" = "$before" ] || { echo "FAIL[restore-survived]"; fail=1; }
grep -q 'uncommitted note' d.js || { echo "FAIL[uncommitted-lost]"; fail=1; }
# baseline failing must be refused
o=$(bash -c "TEST_CMD='false'; source '$BM' >/dev/null 2>&1; baseline" 2>&1); echo "$o" | grep -q '基準のテストが失敗' || { echo "FAIL[baseline]: $o"; fail=1; }
# probe without edit must refuse
o=$(run "begin d.js && probe d.js 'なにもしない'"); echo "$o" | grep -q '書き換えていない' || { echo "FAIL[noedit]: $o"; fail=1; }
# cross-review package: committed diff + untracked + spec
git checkout -q -- d.js 2>/dev/null; git checkout -q -b work
printf '## 不変条件\n- 割引率は 0〜50%%\n' > SPEC.md; sedi 's/r>50/r>80/' d.js; git add .; git commit -qm w
printf 'new file content\n' > extra.js
o=$(cd "$T" && bash -c "RANGE='HEAD'; source '$BC' >/dev/null 2>&1; make_review_package SPEC.md && cat \"\$REVIEW_FILE\"")
for w in '割引率は 0〜50%' 'extra.js' 'Spec (仕様)' 'Diff (差分)' 'Severity'; do echo "$o" | grep -q "$w" || { echo "FAIL[pkg-head]: missing $w"; fail=1; }; done
o=$(cd "$T" && bash -c "RANGE='main...HEAD'; source '$BC' >/dev/null 2>&1; make_review_package SPEC.md && cat \"\$REVIEW_FILE\"")
echo "$o" | grep -q 'r>80' || { echo "FAIL[pkg-range]: committed diff missing"; fail=1; }
o=$(cd "$T" && bash -c "RANGE='main...HEAD'; source '$BC' >/dev/null 2>&1; make_review_package NOPE.md" 2>&1); echo "$o" | grep -q '仕様のファイルがない' || { echo "FAIL[pkg-nospec]: $o"; fail=1; }
[ $fail = 0 ] && echo PASS; exit $fail
