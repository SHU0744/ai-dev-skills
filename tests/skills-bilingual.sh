#!/bin/bash
# Usage: skills-bilingual.sh <skills dir>
# Every skill has an English SKILL.md and a Japanese SKILL.ja.md whose code blocks are identical,
# the shared bilingual names are present, and the English text carries the key rules.
D="$1"; fail=0
for dir in "$D"/*/; do
  s=$(basename "$dir"); en="$dir/SKILL.md"; ja="$dir/SKILL.ja.md"
  [ -f "$ja" ] || { echo "FAIL[$s]: SKILL.ja.md missing"; fail=1; continue; }
  a=$(awk '/^```bash/{f=1;next} /^```/{f=0} f' "$en" | git hash-object --stdin)
  b=$(awk '/^```bash/{f=1;next} /^```/{f=0} f' "$ja" | git hash-object --stdin)
  [ "$a" = "$b" ] || { echo "FAIL[$s]: code blocks differ between SKILL.md and SKILL.ja.md"; fail=1; }
  head -1 "$ja" | grep -q '^---' && { echo "FAIL[$s]: SKILL.ja.md must not have frontmatter"; fail=1; }
  grep -q 'SKILL.md' "$ja" || { echo "FAIL[$s]: SKILL.ja.md lacks the pointer to SKILL.md"; fail=1; }
done
need() { grep -qF -- "$2" "$D/$1/SKILL.md" || { echo "FAIL[$1 en]: missing: $2"; fail=1; }; }
for h in 'Final state (最終状態)' 'Safety (安全性)' 'Liveness (活性)' 'Invariants (不変条件)' 'Environment assumptions (環境仮定)' 'Unverified scope (未検証の範囲)' 'Questions for the human (人間への質問)' 'SPEC.proposed.md' 'specs/<feature-name>.proposed.md' 'skip the asking, go to step 3' 'Approved (承認):' '【提案 / PROPOSAL】'; do need write-spec "$h"; done
for h in 'detected (検出あり)' 'none found (検出なし)' 'nothing to check (検査対象なし)' 'same shell' 'from the repository root' 'printed several times' 'master...HEAD'; do need cheat-check "$h"; done
for h in 'not run (未実行)' 'pipefail' 'test-reporter=spec' 'without permission' 'files you created' 'separately'; do need evidence-report "$h"; done
for h in 'killed (検出)' 'survived (見逃し)' "sed -i ''" 'Count by the first result' 'verify_restored' 'equivalent'; do need mutation-probe "$h"; done
for h in 'codex exec -s read-only' 'The first review counts as round 1' 'spec issue (仕様の課題)' 'business decision' 'not re-reviewed' 'fix (対応)' 'reject (却下)'; do need cross-review "$h"; done
# Rules added after the English-version trials (checked in both languages)
needja() { grep -qF -- "$2" "$D/$1/SKILL.ja.md" || { echo "FAIL[$1 ja]: missing: $2"; fail=1; }; }
need mutation-probe 'node --check'; needja mutation-probe 'node --check'
need mutation-probe 'take a new snapshot'; needja mutation-probe 'snapshot` を取り直す'
need cross-review 'body text'
need cross-review 'only minor findings'; needja cross-review '軽微な指摘だけ'
need cross-review 'fresh shell'; needja cross-review '別々のシェル'
need evidence-report '### Extra commands'; needja evidence-report '### 追加で実行したコマンド'
need cheat-check "scan_added '.' SPEC.md"; needja cheat-check "scan_added '.' SPEC.md"
need write-spec 'Do not commit the draft'; needja write-spec '下書きはコミットしない'
# Rules added after the real-project trial
need mutation-probe 'CHECK_CMD'; needja mutation-probe 'CHECK_CMD'
need mutation-probe 'excluded (除外)'; needja mutation-probe 'excluded (除外)'
need cross-review 'pre-existing (既存)'; needja cross-review 'pre-existing (既存)'
# Tickets as the source of the spec
need write-spec 'Source (出典):'; needja write-spec 'Source (出典):'
need write-spec 'ticket'; needja write-spec 'チケット'
need write-spec 'whoever owns the requirements'; needja write-spec '要件を決める人'
need write-spec 'contradicts the ticket'; needja write-spec '食い違'
[ $fail = 0 ] && echo PASS; exit $fail
