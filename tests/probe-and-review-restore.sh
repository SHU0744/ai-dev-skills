#!/bin/bash
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"
MP="$1"; CR="$2"; fail=0
BM=$(mktemp); awk '/^```bash/{f=1;next} /^```/{f=0} f' "$MP" | grep -v '^TEST_CMD=' > "$BM"
BC=$(mktemp); awk '/^```bash/{f=1;next} /^```/{f=0} f' "$CR" | grep -v -e '^RANGE=' -e '^codex ' > "$BC"
T=$(mktemp -d); cd "$T"; git init -q -b main; git config user.email a@b; git config user.name t
mkdir a; printf 'module.exports=1;\n' > a/b.js; printf 'module.exports=2;\n' > a_b.js
printf 'const a=require("assert");a.strictEqual(require("./a/b.js"),1);a.strictEqual(require("./a_b.js"),2);\n' > t.js
git add .; git commit -qm base; echo '// wip' >> a/b.js
run() { bash -c "TEST_CMD='node t.js'; source '$BM' >/dev/null 2>&1; $1" 2>&1; }
# collision: both files mutated & restored independently
run "begin a/b.js && begin a_b.js && sedi 's/1/9/' a/b.js && probe a/b.js m1 && sedi 's/2/8/' a_b.js && probe a_b.js m2" >/dev/null
o=$(run "snapshot && begin a/b.js && sedi 's/1/9/' a/b.js && probe a/b.js m3 && verify_restored")
grep -q '^module.exports=1;' a/b.js && grep -q '// wip' a/b.js || { echo "FAIL[collision-a/b]"; fail=1; }
grep -q '^module.exports=2;' a_b.js || { echo "FAIL[collision-a_b]"; fail=1; }
echo "$o" | grep -q '元のまま' || { echo "FAIL[verify-ok]: $o"; fail=1; }
o=$(run "snapshot && echo '// left' >> a_b.js && verify_restored"); git checkout -q -- a_b.js
echo "$o" | grep -q '元に戻っていない' || { echo "FAIL[verify-ng]: $o"; fail=1; }
# cross-review: package outside worktree
git add -A; git commit -qm c; git checkout -q -b work; printf '## 不変条件\n- x\n' > SPEC.md; git add .; git commit -qm s
o=$(bash -c "RANGE='main...HEAD'; source '$BC' >/dev/null 2>&1; make_review_package SPEC.md; echo \"FILE=\$REVIEW_FILE\"" 2>&1)
f=$(echo "$o" | LC_ALL=C sed -n 's/^FILE=//p'); [ -s "$f" ] || { echo "FAIL[pkg-file]: $o"; fail=1; }
[ -z "$(git status --porcelain)" ] || { echo "FAIL[pkg-in-worktree]: $(git status --porcelain)"; fail=1; }
# prose
grep -q 'codex exec -s read-only' "$CR" || { echo "FAIL[cr-codex-example]"; fail=1; }
grep -q '初回のレビューを 1 回目' "$CR" || { echo "FAIL[cr-round-count]"; fail=1; }
grep -q '仕様の課題' "$CR" || { echo "FAIL[cr-spec-gap]"; fail=1; }
grep -q '事業上の判断' "$CR" || { echo "FAIL[cr-business]"; fail=1; }
grep -q '再レビューしていない' "$CR" || { echo "FAIL[cr-after-last]"; fail=1; }
grep -q "sed -i ''" "$MP" || { echo "FAIL[mp-sed]"; fail=1; }
grep -q '最初の判定で数える' "$MP" || { echo "FAIL[mp-count]"; fail=1; }
[ $fail = 0 ] && echo PASS; exit $fail
