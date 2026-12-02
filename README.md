# AI 駆動開発のためのスキル集（オラクル固定・ズル防止）

[![test](https://github.com/SHU0744/ai-dev-skills/actions/workflows/test.yml/badge.svg)](https://github.com/SHU0744/ai-dev-skills/actions/workflows/test.yml)

日本語 | [English](README.en.md)

AI に実装を任せるときの品質を、次の5点で支えるスキル集です。

1. **正解の基準を、人間が先に固定する**（`write-spec`）
2. **テストが本当にバグを捕まえるか、わざとバグを埋めて確かめる**（`mutation-probe`）
3. **AI のズルを、差分から機械的に検出する**（`cheat-check`）
4. **別のモデルに、仕様を基準にレビューさせる**（`cross-review`）
5. **完了を、証拠つきで報告させる**（`evidence-report`）

各スキルには、エージェントが読む英語の `SKILL.md` と、人が読むための日本語訳 `SKILL.ja.md` があります。コマンドは両方で同じです。スキル同士が参照する名前（SPEC.md の節名 `## Invariants (不変条件)` や、結果の分類 `detected (検出あり)` など）は日英併記なので、仕様や報告は日本語でも英語でも書けます。日本語で頼めば、エージェントは日本語で応じます。

`SKILL.md` という形式で書かれているので、この形式を読めるエージェントなら、特定のツールに依存せず使えます。
Claude Code 固有の機能（サブエージェント、フック、`/loop` など）には依存していません。

## スキル一覧

使う順に並べています。単体でも使えます。

| 順 | スキル | いつ使うか |
| --- | --- | --- |
| 1 | [`write-spec`](skills/write-spec/SKILL.ja.md) | 実装の前に、正解の基準と守るべきルールを `SPEC.md` に固定したいとき |
| 2 | [`mutation-probe`](skills/mutation-probe/SKILL.ja.md) | コアロジックのテストが、本当にバグを捕まえられるかを確かめたいとき |
| 3 | [`cheat-check`](skills/cheat-check/SKILL.ja.md) | AI が書いた変更に、テストや仕様を迂回するズルが混じっていないか調べたいとき |
| 4 | [`cross-review`](skills/cross-review/SKILL.ja.md) | 書いたのとは別のモデルに、仕様を基準にレビューさせたいとき |
| 5 | [`evidence-report`](skills/evidence-report/SKILL.ja.md) | 完了を、実行したコマンドと出力、未検証の範囲つきで報告させたいとき |

`mutation-probe` と `cross-review` は手間がかかるので、被害の大きい機能（認証、決済、状態遷移など）に絞って使うことを勧めます。

流れの例です。

```
write-spec → （AI が実装）→ mutation-probe → cheat-check → cross-review → evidence-report
 基準を固定     実装とテスト    テストの感度を測る   ズルを検出    別モデルの検査    証拠つきで報告
```

## 推奨する使い方

単体でも、つなげても使えます。まずは、手間のほとんど増えない2本を普段の作業で使い、残りは大事な変更のときだけ足すのがおすすめです。

### 普段の作業: 単体で使う

| 場面 | 使うスキル | 頼み方の例 |
| --- | --- | --- |
| AI が書いた変更をコミット・マージする前 | `cheat-check` | 「この変更にズルがないか cheat-check で見て」 |
| 「できました」「テストが通りました」と言われたとき | `evidence-report` | 「evidence-report の形式で報告し直して」 |
| 大事な変更に、別の目を入れたいとき | `cross-review` | 「Codex で cross-review して」 |

### 大事な変更: つなげて使う

認証、決済、権限、回数制限、状態遷移など、間違えたときの被害が大きい変更では、上の流れのとおり5本をつなげます。

1. `write-spec` で、何が正しいかを人間が承認して固定する。チケット（要件定義・仕様）があれば、先にそれを読ませる。チケットに書かれていない点（境界値、エラー時など）は質問として挙がるので、要件を決める人（起票者、PO）が答える。
2. AI が実装し、テストを書く。
3. `mutation-probe` で、テストが本当にバグを見つけられるかを確かめる。見逃しがあれば、テストを足す。
4. `cheat-check` で、テストや仕様を緩めていないかを確かめる。
5. `cross-review` で、別のモデルに仕様を基準にレビューさせる。仕様に書かれていない点は、人間に判断を渡す。
6. `evidence-report` の形式で、確かめたことと確かめていないことを報告する（PR の説明にそのまま使える）。

### 呼び出し方

入れておけば、上の例のように頼むだけで、エージェントが該当するスキルを選んで使います。名前で呼ぶこともできます（Claude Code なら `/cheat-check` など）。

## 入れ方

### コマンドで入れる（おすすめ）

[`skills`](https://github.com/vercel-labs/skills) CLI で、5つまとめて入れられます。

```bash
# 5つまとめて入れる
npx skills add SHU0744/ai-dev-skills

# 入れずに、含まれるスキルの一覧を見る
npx skills add SHU0744/ai-dev-skills --list

# 1つだけ入れる
npx skills add SHU0744/ai-dev-skills --skill cheat-check
```

- 既定では、いまのプロジェクトの `.agents/skills/` に入ります。Claude Code にはリンクが作られます。
- 全プロジェクト共通で使うなら `-g` を付けます。
- 対象のエージェントを絞るなら `-a claude-code` のように指定します。
- 確認は、`npx skills add` で Claude Code 向けのインストールが完了するところまでです。Codex、Cursor などは、同じ共通の場所に置かれますが、実際に読み込まれるかは未確認です。
- CLI のオプションは、バージョンで変わることがあります。詳しくは [`skills` の README](https://github.com/vercel-labs/skills) を見てください。

### 手動で入れる

`skills/` の下にある各ディレクトリを、使うエージェントがスキルを読み込む場所へコピーします。

| エージェント | 置き場所 |
| --- | --- |
| Claude Code | `~/.claude/skills/`（全プロジェクト共通）、またはプロジェクトの `.claude/skills/` |
| Codex、Cursor、その他 | 各ツールの公式ドキュメントで、スキルの置き場所を確認してください |

例（Claude Code、全プロジェクト共通で使う場合）:

```bash
cp -R skills/* ~/.claude/skills/
```

### 使う前に

- スキルは、エージェントの権限で動く指示です。入れる前に、`SKILL.md` の中身を読んで確かめてください。
- 動作の確認は限られています。確認したのは、各スキルのコマンドが使い捨てのリポジトリで期待どおりに動くことと、上の `npx skills add` でインストールできることです。別のエージェント（Claude Sonnet）に、小さな題材で試させています。日本語版では、`write-spec`、`cheat-check`、`evidence-report` を2回ずつ、`mutation-probe` と `cross-review` を1回ずつ試しました。英語版では、5本を1回ずつ試しました。`cross-review` の試験では、レビュアーに Codex CLI を使いました。

## 設計の考え方

- **人間は、基準づくりに時間を使う。** AI に「バグがないか検証して」と頼むだけでは、AI が甘い基準を作りがちです。基準は、人間が確かめて固定します。
- **検出は決定論を第一にする。** `git diff` と `grep` で見つかるものは、AI の目視に頼りません。
- **保証の範囲を、言い過ぎさせない。** 確かめた範囲と、確かめていない範囲を、必ず分けて報告させます。

## テスト

各スキルのコマンド（`cheat-check` の検出、`mutation-probe` の復元、`cross-review` のレビュー依頼ファイルなど）と、`SKILL.md` の frontmatter を確かめるテストがあります。使い捨ての git リポジトリを作り、わざとズルや変異を入れて、スキルのコマンドが期待どおりに動くかを見ます。

```bash
npm ci --prefix tests   # 初回だけ（YAML のパーサを入れる）
bash tests/run.sh
```

必要なものは bash、git、Node.js です。GitHub Actions で、プッシュと PR のたびに Ubuntu と macOS で実行しています。

テストが確かめるのはコマンドの動作と文面の一部で、エージェントがスキルにどう従うかまでは確かめません。

## ライセンス

[MIT](LICENSE)
