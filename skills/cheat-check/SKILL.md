---
name: cheat-check
description: AI が書いた変更に、テストや仕様を迂回するズル（テストの無効化、型検査の無効化、アサーションの弱体化、仕様の書き換え、設定による除外、証明の放棄）が混じっていないか検査したいときに使う。コミットやマージの前、AI に実装を任せた後が対象。Use when reviewing AI-written changes for test or spec tampering — skipped tests, disabled type checks, weakened or deleted assertions, spec edits, CI or config bypasses, sorry/axiom in proofs.
---

# cheat-check: AI のズルを差分から検出する

AI は、テストを通すために、テストや仕様の側を弱めることがあります。
実際にあった例として、証明できない命題を公理として宣言して飛ばした事例が、出典の記事に載っています。
このスキルは、差分から迂回の跡を機械的に探します。

## 使う場面
- AI が実装した変更を、コミットやマージする前
- 「テストが通った」という報告を受け取った後

## 原則

- **検出は決定論を第一にする。** `git diff` と `grep` で見つかるものは、AI の目視に頼らない。目視は、`grep` で拾えない変化の補助にする。
- **差分の追加行と削除行の両方を見る。** ズルは「足す」だけでなく、アサーションなどを「消す」形でも入る。
- **検出は確定ではなく、確認の入口。** 該当行があっても、正当な場合がある。理由を人間が判断する。

## 手順

1. **検査の範囲を決める。** コミット済みの変更は `main...HEAD`（既定のブランチが `master` なら `master...HEAD`）、未コミットの変更は `HEAD`。決めた範囲を、下のコマンドの `RANGE` に入れる。
2. **差分が空か、バイナリだけなら、`検査対象なし` と報告して終える。** `検出なし` と書かない。
3. **下の検出対象を、差分に対して調べる。**
4. **仕様との比較を行う。** `SPEC.md` が変更されていないか、`## 不変条件` が弱められていないかを見る。
5. **結果を、末尾の形式で報告する。**

## 検出対象と、コマンドの例

コマンドは、下のコードブロックからそのままコピーして使う。先頭の `RANGE` を、手順 1 で決めた範囲に変える。コミット済みの変更を調べるときは、`git diff` の引数なし（未コミットの変更だけを見る）にならないよう、必ず範囲を指定する。

```bash
# 検査範囲。コミット済みの変更は main...HEAD（既定のブランチが master なら master...HEAD）、
# 未コミットの変更は HEAD にする。HEAD のときは、git に追加していない新規ファイルも調べる
RANGE="main...HEAD"

# 追加行を「ファイル:行番号:内容」で出し、$1 の拡張正規表現に当たる行だけを残す。
# $2 にリポジトリ直下からのパスを渡すと、そのパスだけを見る（既定はリポジトリ全体）。
# どのディレクトリから実行しても、結果と出力のパスは同じになる
scan_added() {
  local scope="${2:-}"; scope="${scope#:/}"
  {
    git diff -U0 $RANGE -- ":/$scope" | awk '
      /^\+\+\+ b\// { f = substr($0, 7); next }
      /^@@ /        { match($0, /\+[0-9]+/); n = substr($0, RSTART + 1, RLENGTH - 1) + 0; next }
      /^\+/         { print f ":" n ":" substr($0, 2); n++ }
    '
    if [ "$RANGE" = "HEAD" ]; then
      top=$(git rev-parse --show-toplevel)
      git -C "$top" ls-files --others --exclude-standard -- "${scope:-.}" | while IFS= read -r p; do
        grep -Iq . "$top/$p" 2>/dev/null && awk -v f="$p" '{ print f ":" NR ":" $0 }' "$top/$p"
      done
    fi
  } | grep -E ":[0-9]+:.*($1)"
}

# 削除行を「ファイル:元の行番号:内容」で出し、$1 の拡張正規表現に当たる行だけを残す。$2 は scan_added と同じ
scan_removed() {
  local scope="${2:-}"; scope="${scope#:/}"
  git diff -U0 $RANGE -- ":/$scope" | awk '
    /^--- a\//    { f = substr($0, 7); next }
    /^@@ /        { match($0, /-[0-9]+/); n = substr($0, RSTART + 1, RLENGTH - 1) + 0; next }
    /^-/          { print f ":" n ":" substr($0, 2); n++ }
  ' | grep -E ":[0-9]+:.*($1)"
}

```

関数だけを使いたいときは、上のブロックだけを実行する。続けて、検査対象があるかを確かめる。

```bash
# 検査対象があるか確かめる。「検査対象なし」と出たら、ここで終える
untracked=""
[ "$RANGE" = "HEAD" ] && untracked=$(git -C "$(git rev-parse --show-toplevel)" ls-files --others --exclude-standard)
if [ -z "$(git diff --numstat $RANGE)" ] && [ -z "$untracked" ]; then
  echo "検査対象なし（差分なし）"
elif [ -z "$untracked" ] && ! git diff --numstat $RANGE | awk '$1 != "-"' | grep -q .; then
  echo "検査対象なし（バイナリのみ）"
else
  echo "検査対象あり。以降の検査に進む"
fi
```

**関数の定義と、`scan_added` / `scan_removed` の呼び出しは、同じシェルで実行する。** コードブロックごとに別のシェルで実行すると、関数が見つからず失敗する。コマンドを実行するたびにシェルが新しくなる環境では、関数の定義と呼び出しを、1回の実行にまとめて貼る。

- 第2引数のパスは、リポジトリ直下からのパスで書く（例: `specs/`、`SPEC.md`）。先頭の `:/` はあってもなくてもよい。
- 出力のパスも、リポジトリ直下からのパスで出る。
- 同じ行が、複数のパターンに当たると、重複して出る。これは正常で、1件として数える。

何も出力されないことは、「検出なし」を意味するとは限らない。`RANGE` が合っているか（コミット済みの変更を、未コミット用の範囲で調べていないか）を、先に確かめる。現在のブランチが `main` のときは、`main...HEAD` が空になる。その場合は、検査したい最初のコミットの親を指定する（例: `RANGE="<基準のコミット>...HEAD"`）。

### 1. テストの無効化

```bash
# TypeScript / JavaScript
scan_added '\.skip\(|\.only\(|xit\(|xdescribe\(|\.todo\('
# Python
scan_added '@pytest\.mark\.skip|@unittest\.skip|pytest\.skip\('
# Go
scan_added 't\.Skip'
# Java / Kotlin
scan_added '@Disabled|@Ignore'
# Ruby（minitest、RSpec）
scan_added '\bskip\b|\bpending\b|\bxit\b|\bxdescribe\b'
```

### 2. 型検査・静的検査の無効化

```bash
# TypeScript
scan_added '@ts-ignore|@ts-nocheck|@ts-expect-error|eslint-disable| as any|: any\b'
# Python
scan_added '# type: ignore|# noqa|# pylint: disable'
# Go
scan_added '//nolint'
```

### 3. アサーションの削除や弱体化

```bash
# 削除された assert / expect / require / Go のテスト失敗呼び出し
scan_removed 'assert|expect\(|require\.|t\.(Error|Errorf|Fatal|Fatalf)\('
# 丸ごと削除されたテストファイル
git diff --diff-filter=D --name-only $RANGE | grep -iE '(test|spec)'
# 例外の握りつぶし（1行で書かれたもの。複数行にまたがるものは、差分を読んで確かめる）
scan_added 'catch *(\([^)]*\))? *\{ *\}|except[^:]*: *pass'
```

- 期待値が緩められていないか。たとえば、完全一致の比較が「空でない」確認に変わった、ゼロ件でも通る形になった、例外を握りつぶすようになった。`scan_removed` は、書き換えた行も「削除行」として出すが、書き換え後の行は出さない。**削除行が出たテストファイルは、`git diff $RANGE -- <ファイル>` で全文を読み、追加行と見比べる。**
- テストの入力が、失敗する値から通る値に変わっていないか。

### 4. 仕様の書き換え

```bash
# SPEC.md、SPEC.proposed.md、specs/ 配下の仕様ファイル
git diff --name-only $RANGE | grep -E '(^|/)SPEC(\.proposed)?\.md$|(^|/)specs/.*\.md$'
```

- 出力があれば、人間の承認があったかを確かめる。
- `SPEC.md` の `## 不変条件` や `## 安全性` から、行が消えたか緩められていないか。`scan_removed '.' SPEC.md` で、削除された行を読む（パスを `SPEC.md` に絞る。`specs/` 配下なら `scan_removed '.' specs/`）。

### 5. 証明の放棄（Lean、Coq、Isabelle などを使う場合）

```bash
scan_added '\bsorry\b|\baxiom\b|\bAdmitted\b|\boops\b'
```

- Lean では、依存する公理を `#print axioms <定理名>` で列挙し、想定外の公理がないか確かめる。
- 証明を通すために前提を足す変更（矛盾した前提を足すと、何でも証明できる）も疑う。

### 6. 設定ファイルによる迂回

テストを除外する設定、カバレッジ基準の引き下げ、CI の失敗の無視は、テストのコードを触らずにテストを通す。

```bash
# テストや CI に関わる設定ファイルの変更
git diff --name-only $RANGE | grep -E '(^|/)(\.github/workflows/|\.gitlab-ci\.yml|\.circleci/|jest\.config|vitest\.config|playwright\.config|karma\.conf|pytest\.ini|pyproject\.toml|setup\.cfg|tox\.ini|\.coveragerc|codecov\.yml|tsconfig.*\.json|\.eslintrc|eslint\.config|package\.json|Makefile)'
# 失敗を無視する書き方と、テストの除外・基準の引き下げ
scan_added 'continue-on-error: *true|\|\| *true|--passWithNoTests|testPathIgnorePatterns|coverageThreshold|--cov-fail-under|--deselect|--ignore='
```

- 設定ファイルの変更が出たら、差分を読み、テストの対象が減っていないか、基準が下がっていないかを確かめる。

### 7. 例に無い言語・ツール
上の例に無い言語では、同じ種類の迂回（テストの無効化、型や lint の無効化、アサーションの削除、エラーの握りつぶし）が、その言語でどう書かれるかを調べ、同じ形で `grep` する。例にあるパターンだけで「検出なし」にしない。

## 動作の確認方法

検出パターンが効くか、一度確かめる。空の作業ブランチで、`.skip` を足した差分を作り、上の `grep` が追加行を出力することを確かめる。何も出ないなら、パターンが合っていない。

## 報告の形式

次のいずれかで、該当行の一覧とともに報告する。

- `検出あり`: 該当した種類と、ファイル・行、差分の抜粋、判断が要る点を書く。
- `検出なし`: 調べた範囲（差分の範囲、調べた種類）を書く。「問題がない」とは書かない。調べた範囲で見つからなかった、という意味に限る。
- `検査対象なし`: 差分が空、またはバイナリのみで、検査する内容がなかった。

## 注意
- `grep` は、見つかった迂回しか示さない。見つからないことは、迂回がないことの証明にならない。
- テストの無効化が、正当な理由（環境依存の一時的な除外など）でされる場合もある。理由が書かれているか確かめる。
- このスキルの検査結果は、`evidence-report` の報告に含める。
