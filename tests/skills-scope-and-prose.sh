#!/bin/bash
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"
CK="$1"; EV="$2"; WS="$3"; fail=0
B=$(mktemp); awk '/^```bash/{f=1;next} /^```/{f=0} f' "$CK" | grep -v '^RANGE=' > "$B"
T=$(mktemp -d); cd "$T"; git init -q -b main; git config user.email a@b; git config user.name t
mkdir -p src specs; echo x > src/a.js; printf '## 不変条件\n- 50%%まで\n' > specs/d.md; printf '## 安全性\n- 負にならない\n' > SPEC.md
git add .; git commit -qm base; git checkout -q -b work
printf '## 不変条件\n- 100%%まで\n' > specs/d.md; printf '## 安全性\n' > SPEC.md; git commit -qam w
printf 'it.skip("u",()=>{})\n' > src/u.test.js   # untracked
cd src
o=$(bash -c "RANGE='main...HEAD'; source '$B' >/dev/null 2>&1; scan_removed '.' specs/")
echo "$o" | grep -q 'specs/d.md:2:' || { echo "FAIL[scope-specs]: '$o'"; fail=1; }
o=$(bash -c "RANGE='main...HEAD'; source '$B' >/dev/null 2>&1; scan_removed '.' SPEC.md")
echo "$o" | grep -q 'SPEC.md:2:' || { echo "FAIL[scope-SPEC]: '$o'"; fail=1; }
o=$(bash -c "RANGE='main...HEAD'; source '$B' >/dev/null 2>&1; scan_removed '.' :/specs/")
echo "$o" | grep -q 'specs/d.md:2:' || { echo "FAIL[scope-colon]: '$o'"; fail=1; }
o=$(bash -c "RANGE='HEAD'; source '$B' >/dev/null 2>&1; scan_added 'skip' src/")
echo "$o" | grep -q 'src/u.test.js:1:' || { echo "FAIL[scope-untracked]: '$o'"; fail=1; }
# prose
grep -q '重複' "$CK" || { echo "FAIL[ck-dup]"; fail=1; }
grep -q 'リポジトリ直下からのパス' "$CK" || { echo "FAIL[ck-scope-doc]"; fail=1; }
grep -q 'test-reporter=spec' "$EV" || { echo "FAIL[ev-howto-count]"; fail=1; }
grep -q '確認用に作ったファイル' "$EV" || { echo "FAIL[ev-tmpfiles]"; fail=1; }
grep -q '絞り込みの設定を、許可なく' "$EV" || { echo "FAIL[ev-nofix]"; fail=1; }
grep -q 'specs/<機能名>.proposed.md' "$WS" || { echo "FAIL[ws-priority]"; fail=1; }
grep -q '質問を飛ばして手順 3 に進み' "$WS" || { echo "FAIL[ws-noask]"; fail=1; }
[ $fail = 0 ] && echo PASS; exit $fail
