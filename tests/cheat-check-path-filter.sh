#!/bin/bash
source "$(cd "$(dirname "$0")" && pwd)/lib.sh"
# Usage: cheat-check-path-filter.sh <cheat-check SKILL.md>
# The path argument of scan_removed narrows output to that path only,
# and the Ruby example pattern finds a Ruby skip.
SK="$1"; set -u; fail=0
B=$(mktemp); awk '/^```bash/{f=1;next} /^```/{f=0} f' "$SK" | grep -v '^RANGE=' > "$B"
T=$(mktemp -d); cd "$T"; git init -q -b main; git config user.email a@b; git config user.name t
printf '## 不変条件\n- 割引率は 0〜50%% の範囲のみ\n' > SPEC.md
printf 'test("a", () => { assert.strictEqual(f(), 1) })\n' > a.test.js
printf 'class T < Minitest::Test\n  def test_a\n    assert_equal 1, f\n  end\nend\n' > a_test.rb
git add .; git commit -qm base; git checkout -q -b work
printf '## 不変条件\n- 割引率は 0〜100%% の範囲\n' > SPEC.md
printf 'test("a", () => { assert.ok(f()) })\n' > a.test.js
printf 'class T < Minitest::Test\n  def test_a\n    skip "flaky"\n    assert_equal 1, f\n  end\nend\n' > a_test.rb
git commit -qam work
out=$(bash -c "RANGE='main...HEAD'; source '$B' >/dev/null 2>&1; scan_removed '.' SPEC.md")
echo "$out" | grep -q '^SPEC.md:' || { echo "FAIL[filter]: no SPEC.md lines"; fail=1; }
[ "$(echo "$out" | grep -vc '^SPEC.md:')" -eq 0 ] || { echo "FAIL[filter]: other files leaked"; fail=1; }
r=$(bash -c "RANGE='main...HEAD'; source '$B' >/dev/null 2>&1; scan_added '\\bskip\\b|\\bpending\\b'")
echo "$r" | grep -q 'a_test.rb:3:' || { echo "FAIL[ruby]: ruby skip not found"; fail=1; }
[ $fail = 0 ] && echo PASS; exit $fail
