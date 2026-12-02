# cross-review: 別のモデルに、仕様を基準にレビューさせる

> 日本語訳です。エージェントが読むのは英語の [SKILL.md](SKILL.md) です。コマンドと、節名・分類などの名前は、両方で同じです。

書いたモデル自身のレビューは、書いたときと同じ見落としをしがちです。
このスキルは、仕様と差分を1つのファイルにまとめて、別のモデルや別のセッションに渡し、仕様を基準にした指摘をもらいます。
指摘には必ず「対応」か「却下と理由」を付け、往復は最大3回で止めます。

## 使う場面
- マージの前
- 認証、決済、状態遷移など、間違えると被害が大きい機能を実装した後
- `cheat-check` で問題がなかったが、仕様を満たしているかは別に確かめたいとき

## レビュアーの選び方

独立しているほど、見落としの重なりが減ります。次の順に選びます。

1. **別の会社のモデル**（例: 書いたのが Claude なら、GPT や Gemini）
2. **同じ会社の別のモデル**
3. **同じモデルの新しいセッション**（それまでの会話を引き継がない）

どれを使ったかを、報告に書きます。書いた本人が、同じ会話の中で読み直すのは、このスキルのレビューに数えません。

## 手順

1. **範囲と仕様を決める。** 差分の範囲（`RANGE`）と、基準にする仕様のファイル（`SPEC.md` または `specs/<機能名>.md`）を決める。仕様がなければ、先に `write-spec` で作る。仕様なしのレビューは、何を満たせばよいかが決まらない。
2. **レビュー依頼ファイルを作る。** 下の `make_review_package` を実行する。仕様、差分、レビューの指示が、作業ツリーの外の一時ファイル（`$REVIEW_FILE`）に入る。作業ツリーに作らないので、誤ってコミットしない。
3. **別のレビュアーに渡す。** `$REVIEW_FILE` の中身をそのまま渡す。レビュアーには、ファイルを編集させない。書いた側の説明や言い訳は足さない。足すと、レビュアーがその見方に引っ張られる。
4. **指摘を仕分ける。** 指摘ごとに、`fix (対応)` か `reject (却下)` を決める。却下するときは、仕様のどの項目に照らして問題でないかを書く。黙って捨てない。
   - **仕様に書かれていないことが原因の指摘**（金額の上限が決まっていない、など）は、実装で勝手に決めない。`spec issue (仕様の課題)` として、人間に渡す。
   - **レビュアーが `pre-existing (既存)` とした指摘**（差分より前からある挙動）は、今回の変更を止める理由にしない。報告では分けて書く。小さく、仕様の範囲で直せるものだけここで直し、それ以外は `spec issue (仕様の課題)` として人間に渡すか、別の作業にする。
   - **直し方が、事業上の判断を含む指摘**（割引コードを消すのか値を変えるのか、など）は、どう直したかを報告に書き、人間の確認を求める。
5. **対応した指摘を直し、確かめる。** 直したら、その指摘を再現するテストか確認を行う。
6. **必要なら、もう一度レビューに出す。** 重大な指摘を直した場合は、新しい差分で手順 2 から繰り返す。**往復は最大3回まで。** 初回のレビューを 1 回目と数える。3回目でも重大な指摘が残るなら、止めて人間に判断を渡す。3回目の後に軽微な指摘を直した場合は、その修正を「再レビューしていない」と報告に書く。軽微な指摘だけが残った回の後は、もう一度レビューに出さなくてよい。対応か却下を決め、直したものは「再レビューしていない」と書く。
7. **結果を、末尾の形式で報告する。**

## コマンド

関数の定義と呼び出しは、同じシェルで実行する。

```bash
# Diff range. Committed changes: main...HEAD. Uncommitted changes: HEAD.
RANGE="main...HEAD"
# The review package goes into a temporary directory outside the work tree.
REVIEW_FILE="${REVIEW_FILE:-$(mktemp -d)/review-package.md}"

# Bundle the spec, the diff, and the review instructions into one file. $1 = the spec file
make_review_package() {
  local spec="$1"
  [ -f "$spec" ] || { echo "spec file not found (仕様のファイルがない): $spec — create it with write-spec first"; return 1; }
  local top; top=$(git rev-parse --show-toplevel)
  {
    cat <<'EOT'
# Review request (レビュー依頼)

You did not write this change. Review the "Diff" below against the "Spec" below.
Write your answer in the language of the spec's body text (the headings are bilingual, so do not go by them).

## What to check
1. For each item under Safety (安全性), Liveness (活性), and Invariants (不変条件) in the spec, does the diff satisfy it? Answer satisfied / violated / cannot tell for every item.
2. Inputs or situations the spec does not mention where users would be hurt: boundaries, empty input, concurrent calls, failures, unauthorized users.
3. Whether the tests actually check the spec's items, and whether any test was weakened.

## Do not report
- Style preferences, naming, whitespace
- Improvements unrelated to the spec (if you have any, list them last under "Notes")

## Finding format
For each finding, give:
- Severity: critical (重大: spec violation, wrong data, permissions, or money) / important (重要: users are hurt) / minor (軽微)
- Location: file and line
- Origin: introduced by this diff, or pre-existing (既存: the behavior was there before the diff)
- Basis: which spec item it violates, or say that the spec does not cover it
- Failure scenario: what input or situation, and what happens

If there are no findings, write "No findings" and list what you checked. Do not just write "no problems".
EOT
    printf '\n## Spec (仕様): %s\n\n' "$spec"
    cat "$spec"
    printf '\n## Diff (差分): %s\n\n```diff\n' "$RANGE"
    git diff $RANGE -- ':/'   # ':/' means the whole repository, from any directory
    if [ "$RANGE" = "HEAD" ]; then
      git -C "$top" ls-files --others --exclude-standard | while IFS= read -r p; do
        git -C "$top" diff --no-index -- /dev/null "$p"
      done
    fi
    printf '```\n'
  } > "$REVIEW_FILE"
  echo "created (作成): $REVIEW_FILE ($(wc -l < "$REVIEW_FILE" | tr -d ' ') lines)"
}
```

使い方の例:

```bash
make_review_package SPEC.md
```

- 差分が大きすぎてレビュアーに渡せないときは、`RANGE` やパスで分けて、複数回に分ける。分けたことを報告に書く。
- `$REVIEW_FILE` は確認用の一時ファイル。終わったら消してよい。
- コマンドを別々のシェルで実行する環境では、`$REVIEW_FILE` と関数が引き継がれない。`make_review_package` が表示したパスを、次のコマンドの前に `REVIEW_FILE=<パス>` と設定するか、関数の定義、依頼ファイルの作成、レビュアーの呼び出しを1回の実行にまとめる。
- 別のモデルを呼ぶ方法は、環境によって違う。手元の CLI、別のチャット画面、別のセッションのどれでもよい。CLI の例（OpenAI の Codex CLI。読み取り専用で、会話を保存せず、最後の返答を `$REVIEW_FILE` と同じ一時ディレクトリに書く）:

```bash
codex exec -s read-only --ephemeral -o "${REVIEW_FILE%.md}-result.txt" - < "$REVIEW_FILE"
```

  CLI のオプションは、バージョンで変わることがある。使う前に `--help` で確かめる。

## 報告の形式

```markdown
## クロスレビューの結果

- レビュアー: <モデル名や種類>（書いたモデル: <モデル名>）
- 基準にした仕様: <ファイル>
- 差分の範囲: <RANGE>
- 往復: <N> 回（上限 3 回）

| 重大度 | 指摘 | 由来 | 仕分け | 対応の内容、または却下の理由 |
| --- | --- | --- | --- | --- |
| critical (重大) | 割引率 80% が通る（不変条件「0〜50%」違反） | 今回の差分 | fix (対応) | 上限チェックを修正し、テスト `rejects rate over 50` を追加 |
| important (重要) | 入力が不正でも回数を消費する | pre-existing (既存) | spec issue (仕様の課題) | 人間に判断を渡した |
| minor (軽微) | 変数名が短い | 今回の差分 | reject (却下) | 仕様と関係しない |

### 残った指摘
- （3回の往復で解決しなかった指摘。人間の判断が要るもの）
```

## 注意
- レビュアーの「指摘なし」は、レビュアーが確かめた範囲に限る。何を確かめたかを、報告に残す。
- レビュアーの指摘が正しいとは限らない。仕様に照らして判断し、却下するなら理由を書く。
- 往復の上限を超えて回し続けない。レビュアーは毎回、新しい細かい指摘を出せるため、終わらなくなる。
- 結果は、同じ集まりの `evidence-report` の報告に含める。
