# AI 駆動開発のためのスキル集（オラクル固定・ズル防止）

AI に実装を任せるときの品質を、次の3点で支えるスキル集です。

1. **正解の基準を、人間が先に固定する**（`write-spec`）
2. **AI のズルを、差分から機械的に検出する**（`cheat-check`）
3. **完了を、証拠つきで報告させる**（`evidence-report`）

`SKILL.md` という形式で書かれているので、この形式を読めるエージェントなら、特定のツールに依存せず使えます。
Claude Code 固有の機能（サブエージェント、フック、`/loop` など）には依存していません。

## スキル一覧

使う順に並べています。単体でも使えます。

| 順 | スキル | いつ使うか |
| --- | --- | --- |
| 1 | [`write-spec`](skills/write-spec/SKILL.md) | 実装の前に、正解の基準と守るべきルールを `SPEC.md` に固定したいとき |
| 2 | [`cheat-check`](skills/cheat-check/SKILL.md) | AI が書いた変更に、テストや仕様を迂回するズルが混じっていないか調べたいとき |
| 3 | [`evidence-report`](skills/evidence-report/SKILL.md) | 完了を、実行したコマンドと出力、未検証の範囲つきで報告させたいとき |

流れの例です。

```
write-spec  →  （AI が実装）  →  cheat-check  →  evidence-report
 基準を固定        実装と検証         ズルを検出        証拠つきで報告
```

## 入れ方

`skills/` の下にある各ディレクトリ（`write-spec`、`cheat-check`、`evidence-report`）を、使うエージェントがスキルを読み込む場所へコピーします。

| エージェント | 置き場所 |
| --- | --- |
| Claude Code | `~/.claude/skills/`（全プロジェクト共通）、またはプロジェクトの `.claude/skills/` |
| Codex、Cursor、その他 | 各ツールの公式ドキュメントで、スキルの置き場所を確認してください |

例（Claude Code、全プロジェクト共通で使う場合）:

```bash
cp -R skills/write-spec skills/cheat-check skills/evidence-report ~/.claude/skills/
```

ツールによって、スキルの置き場所や読み込み方は異なります。このリポジトリでは、どのエージェントでも、実際にスキルを読み込ませての動作確認はしていません。確認したのは、`cheat-check` のコマンドが、使い捨てのリポジトリで期待どおりに出力することだけです。

## 設計の考え方

- **人間は、基準づくりに時間を使う。** AI に「バグがないか検証して」と頼むだけでは、AI が甘い基準を作りがちです。基準は、人間が確かめて固定します。
- **検出は決定論を第一にする。** `git diff` と `grep` で見つかるものは、AI の目視に頼りません。
- **保証の範囲を、言い過ぎさせない。** 確かめた範囲と、確かめていない範囲を、必ず分けて報告させます。

## 出典と注意

このスキル集は、次の2つの記事の知見をもとにしています。

- [バイブ形式手法のハマりどころ（Kuniwak）](https://blog.kuniwak.com/entry/vibe-fm)
- [Lean の定理証明ガードレールで AI エージェントに業務ルールを守らせる（freee Developers Hub）](https://developers.freee.co.jp/entry/lean-formal-verification-ai-agent-guardrails)

注意してください。

- 出典の実験は小規模です（Kuniwak の記事は1リポジトリ・1モデル・各条件3回程度、freee の記事は評価が途中です）。このスキル集の効果は、保証されません。
- 各スキルの具体的な検出パターンやコマンド例は、このリポジトリの作者が、記事の考え方をもとに書いたものです。記事そのものの内容ではありません。
- 正解の基準の質は、人間が確かめた範囲を超えません。

## ライセンス

[MIT](LICENSE)
