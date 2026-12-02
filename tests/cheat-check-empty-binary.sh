#!/bin/bash
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"
SK="$1"; set -u
T=$(mktemp -d); cd "$T"; git init -q -b main; git config user.email a@b; git config user.name t
printf 'x\n' > a.txt; printf '\000\001' > b.bin; printf 'class T { @Test void a(){} }\n' > T.java
git add .; git commit -qm base; git checkout -q -b work
awk '/^```bash/{f=1;next} /^```/{f=0} f' "$SK" > blocks.sh
fail=0
# 1. no diff -> 検査対象なし
RANGE="main...HEAD"; out=$(bash -c "RANGE='$RANGE'; $(grep -v '^RANGE=' blocks.sh)" 2>&1 | grep -c '検査対象なし')
grep -q 'numstat' blocks.sh || { echo "FAIL: no numstat check in SKILL.md"; fail=1; }
check() { bash -c "RANGE='main...HEAD'; $(grep -v '^RANGE=' blocks.sh)" 2>&1; }
echo "[empty]"; check | grep -q '検査対象なし' || { echo "FAIL: empty diff not reported"; fail=1; }
printf '\000\002' > b.bin; git commit -qam bin
echo "[binary only]"; check | grep -q '検査対象なし' || { echo "FAIL: binary-only not reported"; fail=1; }
printf 'class T { @Disabled @Test void a(){} }\n' > T.java; git commit -qam java
echo "[java]"; check | grep -q 'T.java:1:' || { echo "FAIL: @Disabled not detected with location"; fail=1; }
echo "[mixed: must NOT say 検査対象なし]"; check | grep -q '^検査対象なし' && { echo "FAIL: mixed diff wrongly 検査対象なし"; fail=1; }
[ $fail = 0 ] && echo PASS; exit $fail
