#!/bin/bash
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"
# Extract bash blocks from SKILL.md, run them in a scratch repo AFTER committing the cheats, check file:line output.
SK="$1"; set -u
T=$(mktemp -d); cd "$T"; git init -q -b main; git config user.email a@b; git config user.name t
printf 'it("a",()=>{expect(f()).toBe(1)})\n' > a.test.ts
printf 'def test_a():\n    assert f() == 1\n' > a_test.py
printf 'package x\nfunc TestA(t *testing.T){ t.Fatal("x") }\n' > a_test.go
git add .; git commit -qm base; git checkout -q -b work
printf 'it.skip("a",()=>{})\n// @ts-ignore\nconst x = y as any\n' > a.test.ts
printf '@pytest.mark.skip\ndef test_a():\n    pass\n' > a_test.py
printf 'package x\nfunc TestA(t *testing.T){ t.Skip("x") }\n' > a_test.go
git commit -qam cheat
awk '/^```bash/{f=1;next} /^```/{f=0} f' "$SK" > blocks.sh
grep -q 'scan_added()' blocks.sh || { echo "FAIL: no scan_added helper in SKILL.md"; exit 1; }
RANGE="main...HEAD"
out=$( (eval "$(cat blocks.sh | sed 's/^RANGE=.*//')"; true) 2>&1 )
fail=0
for want in 'a.test.ts:1:' 'a.test.ts:2:' 'a_test.py:1:' 'a_test.go:2:'; do
  echo "$out" | grep -q "$want" || { echo "FAIL: missing $want"; fail=1; }
done
echo "$out" | grep -q 'a.test.ts:1:.*expect' || { echo "FAIL: removed assertion location missing"; fail=1; }
[ $fail = 0 ] && echo "PASS"; exit $fail
