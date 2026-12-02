# mutation-probe: わざとバグを埋めて、テストの感度を測る

> 日本語訳です。エージェントが読むのは英語の [SKILL.md](SKILL.md) です。コマンドと、節名・分類などの名前は、両方で同じです。

テストが通ることは、テストがバグを捕まえられることの証明にはなりません。
出典の記事では、意図的にバグを埋めた「変種」を作り、検証がそれを検知できるかを確かめる手順（感度分析）が紹介されています。
このスキルは、コアロジックに小さなバグを1つずつ埋め、テストが落ちるかを記録します。

## 使う場面
- 認証、決済、権限、状態遷移など、間違えると被害が大きいロジックを実装した後
- 「テストは通った」が、そのテストで十分かが分からないとき

全体に使うと時間がかかります。対象は、被害の大きいロジックに絞ります。

## 手順

1. **対象と上限を決める。** 対象のファイルと関数を決める。変異の数（目安は 5〜10 個）か、使ってよい時間の上限を決める。上限に達したら、残りは試さずに終える。
2. **今の状態を控え、基準のテストが通ることを確かめる。** 下の `snapshot` と `baseline` を実行する。基準のテストが失敗していると、どの変異も「検出」に見えてしまう。失敗するなら、変異を試す前に直す。
3. **変異を1つずつ試す。** 1回に1か所だけ書き換える。`begin` でファイルを控えてから書き換え、`probe` でテストを実行する。`probe` は結果を記録し、ファイルを控えた状態に戻す。`probe` の前に、変異を入れたファイルが構文として正しいかを確かめる（例: `node --check file.js`、`python -m py_compile file.py`、`go vet ./...`）。`probe` は、構文エラーとテストの失敗を区別できず、どちらも検出と記録する。迷ったら、`killed (検出)` の後に `$PROBE_DIR/last.out` を読む。全部試したら、`verify_restored` で元に戻ったことを確かめる。
4. **見逃された変異に対応する。** テストを足して検出できるようにするか、見逃しを「未検証の範囲」として報告する。どちらにしたかを記録する。テストを足すと作業ツリーが変わるので、足した後、生き残った変異を試し直す前に `snapshot` を取り直す。
5. **結果を、末尾の形式で報告する。**

## 変異の作り方

仕様（`SPEC.md` や `specs/<機能名>.md`）の `## Safety (安全性)` と `## Invariants (不変条件)` に関わる箇所を優先します。

| 種類 | 例 |
| --- | --- |
| 境界を1つずらす | `>` を `>=` に、`<= 50` を `< 50` に |
| 比較や論理を反転する | `==` を `!=` に、`&&` を `\|\|` に、条件の `!` を外す |
| 値を少し変える | `100` を `101` に、`0` を `1` に、切り捨てを四捨五入に |
| 処理を消す | 権限チェックの `return` を消す、検証の呼び出しを消す |
| 戻り値を変える | 常に `true` を返す、空のリストを返す |

- **コンパイルや構文が壊れる変異は数えない。** テストが落ちるのは当然で、テストの感度を測れない。
- **意味が変わらない変異は除く。** 書き換えても動作が同じなら（等価変異）、見逃しても問題ではない。見逃しが出たら、まず等価でないかを確かめる。
- 言語ごとの専用ツール（JavaScript/TypeScript の Stryker、Python の mutmut、Java の PIT など）が使えるなら、使ってもよい。その場合も、対象を絞り、結果は同じ形式で報告する。

## コマンド

関数の定義と呼び出しは、同じシェルで実行する。

```bash
# Test command. It must actually run the tests that cover the target logic.
TEST_CMD="npm test"
PROBE_LOG="mutation-probe.log"
PROBE_DIR="${PROBE_DIR:-$(mktemp -d)}"

# Save the current state (including uncommitted changes). verify_restored compares against it at the end.
snapshot() {
  git diff > "$PROBE_DIR/before.diff"
  echo "snapshot saved (今の状態を控えた)"
}

# Check that the working tree is back to the snapshot state.
verify_restored() {
  if git diff | cmp -s - "$PROBE_DIR/before.diff"; then
    echo "restored (元のまま): same as at snapshot"
  else
    echo "NOT restored (元に戻っていない): compare git diff with the snapshot ($PROBE_DIR/before.diff)"
    return 1
  fi
}

# Backup file name, derived from a checksum of the path so different files never collide.
_probe_orig() {
  printf '%s/%s.orig' "$PROBE_DIR" "$(printf '%s' "$1" | cksum | tr ' ' '_')"
}

# Check that the tests pass before any mutation.
baseline() {
  if bash -c "$TEST_CMD" > "$PROBE_DIR/baseline.out" 2>&1; then
    echo "baseline passed (基準のテストは通過): mutants can be tried"
  else
    echo "baseline FAILED (基準のテストが失敗): fix it before trying mutants (output: $PROBE_DIR/baseline.out)"
    return 1
  fi
}

# Call before editing. Backs up the file as it is now, uncommitted changes included.
begin() {
  cp -p "$1" "$(_probe_orig "$1")"
}

# Call after editing. Runs the tests, records the result, and restores the backed-up file.
# $1 = the edited file, $2 = a description of the mutant
probe() {
  local orig; orig=$(_probe_orig "$1")
  [ -f "$orig" ] || { echo "no backup (控えがない): run begin $1 first"; return 2; }
  if cmp -s "$orig" "$1"; then
    echo "file unchanged (書き換えていない): put a mutant in before calling probe"
    rm -f "$orig"; return 2
  fi
  local result
  if bash -c "$TEST_CMD" > "$PROBE_DIR/last.out" 2>&1; then result="survived (見逃し)"; else result="killed (検出)"; fi
  cp -p "$orig" "$1" && rm -f "$orig"
  printf '%s\t%s\t%s\n' "$result" "$1" "$2" | tee -a "$PROBE_LOG"
}
```

使い方の例:

```bash
snapshot
baseline
begin src/discount.js
# Edit exactly one place in src/discount.js here (e.g. change r > 50 to r >= 50)
probe src/discount.js 'rate cap boundary: > to >='
# After trying all mutants
verify_restored
```

- `probe` は、テストが失敗したら `killed (検出)`、通ったら `survived (見逃し)` と記録する。
- 書き換えは、エージェントのファイル編集の機能で行うのが確実。`sed` を使うなら、macOS は `sed -i '' 's/前/後/' ファイル`、GNU（Linux）は `sed -i 's/前/後/' ファイル` と書き方が違う。
- 途中で止まったときは、`$PROBE_DIR` の `.orig` ファイルから元に戻す。最後に `verify_restored` で、`snapshot` の時点と同じかを確かめる。未コミットの変更があっても、比べられる。
- `mutation-probe.log` は確認用のファイル。報告に結果を書いたら消してよい。

## 報告の形式

```markdown
## 感度分析の結果

- 対象: <ファイルと関数>
- テストのコマンド: <TEST_CMD>
- 試した変異: <N> 個（検出 <A>、見逃し <B>、除外 <C>）。件数は、テストを足す前の最初の判定で数える。テストを足して検出に変わったものは、表の「対応」に書く
- 上限: <決めた個数か時間>。上限で打ち切ったなら、その旨

| 結果 | 変異 | 対応 |
| --- | --- | --- |
| killed (検出) | 割引率の上限 `>` を `>=` に | なし |
| survived (見逃し) | 端数の切り捨てを四捨五入に | テスト `rounds down fractions` を追加し、検出を確認 |
| survived (見逃し) | ログ出力を消す | 等価変異（動作に影響しない）として除外 |

### 未検証の範囲
- （見逃しのまま残した変異と、その理由。試していない箇所）
```

## 注意
- 試した変異は、すべての可能なバグのごく一部にすぎない。「全部検出した」は、試した変異に限った話として書く。
- テストを足して見逃しを直したら、同じ変異をもう一度 `probe` して、`killed (検出)` になることを確かめる。
- 結果は、同じ集まりの `evidence-report` の「検証していない範囲」に反映する。
