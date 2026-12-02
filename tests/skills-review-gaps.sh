#!/bin/bash
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"
# Usage: test-review2.sh <cheat-check SKILL.md> <evidence-report SKILL.md> <write-spec SKILL.md>
CK="$1"; EV="$2"; WS="$3"; fail=0
B=$(mktemp); awk '/^```bash/{f=1;next} /^```/{f=0} f' "$CK" | grep -v '^RANGE=' > "$B"
run() { bash -c "RANGE='$1'; source '$B'" 2>&1; }   # runs every block, returns combined output
want() { echo "$OUT" | grep -qE "$1" || { echo "FAIL[$2]: missing /$1/"; fail=1; }; }
new_repo() { T=$(mktemp -d); cd "$T"; git init -q -b main; git config user.email a@b; git config user.name t; }

# A + H: untracked only, RANGE=HEAD
new_repo; mkdir src; echo x > src/a.js; git add .; git commit -qm base
printf 'it.skip("x",()=>{})\n' > src/new.test.js
OUT=$(run HEAD)
want 'src/new.test.js:1:' A-untracked
echo "$OUT" | grep -q '^検査対象なし' && { echo "FAIL[H]: untracked-only reported 検査対象なし"; fail=1; }

# B C D E F G: committed range, run from subdirectory
new_repo; mkdir -p src specs .github/workflows
echo x > src/a.js; echo '## 不変条件' > specs/order.md; printf 'jobs:\n  t:\n    steps: []\n' > .github/workflows/ci.yml
printf 'test("a",()=>{expect(1).toBe(1)})\n' > old.test.js
git add .; git commit -qm base; git checkout -q -b work
printf 'it.skip("y",()=>{})\n' > root.test.js
echo '- 緩めた' >> specs/order.md
printf 'jobs:\n  t:\n    continue-on-error: true\n    steps: []\n' > .github/workflows/ci.yml
printf '// eslint-disable-next-line\ntry { f() } catch (e) {}\nrun || true\n' > src/b.js
git rm -q old.test.js
git add -A; git commit -qm cheat
cd src; OUT=$(run main...HEAD); cd ..
want 'root.test.js:1:' B-subdir
want 'specs/order.md' C-specs
want 'ci.yml.*continue-on-error|continue-on-error' D-config
want 'src/b.js:3:.*\|\| true' D-or-true
want 'src/b.js:1:.*eslint-disable' E-eslint
want 'old.test.js' F-deleted-test
want 'src/b.js:2:.*catch' G-catch

# prose checks
grep -q 'pipefail' "$EV" || { echo "FAIL[4]: evidence-report has no pipe/exit-code rule"; fail=1; }
grep -q '片方だけだと、何もしない実装が合格してしまう' "$WS" && { echo "FAIL[ws]: old safety/liveness wording"; fail=1; }
for f in "$CK" "$EV" "$WS"; do sed -n '3p' "$f" | grep -q 'Use when' || { echo "FAIL[desc]: no English keywords in $(basename $(dirname $f))"; fail=1; }; done
[ $fail = 0 ] && echo PASS; exit $fail
