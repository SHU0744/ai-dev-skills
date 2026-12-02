# 開発スキル集（オラクル固定・ズル防止）設計メモ

承認済み（2026-12-02、会話内で承認）。

## 意図と理由
AI 駆動開発で、人間が「正解の基準（オラクル）」を固定し、AI のズルを機械的に検出し、完了を証拠で示させるためのスキル集を、特定のエージェントに依存しない形で公開リポジトリとして配る。
根拠は次の2記事。
- https://blog.kuniwak.com/entry/vibe-fm （オラクルの言語化、感度分析、忠実さ、公理化によるズル）
- https://developers.freee.co.jp/entry/lean-formal-verification-ai-agent-guardrails （`sorry` と `axiom` の機械的検出、判断は LLM・保証は決定論）

## ゴール
- 初回公開は3本: `write-spec`、`cheat-check`、`evidence-report`
- Claude Code、Codex、Cursor など `SKILL.md` を読める環境で動く
- 各スキルが単体で使え、3本を続けて使うと一連の流れになる

## 非ゴール
- Claude Code 固有機能（Agent ツール、フック、`/loop`）への依存
- 形式手法（Lean 等）の導入そのもの。ただし言及と、使う場合の注意は書く
- `mutation-probe` と `cross-review`（2回目以降）

## アンチゴール
- 見た目だけ整っていて、実際には検査できないスキル
- AI の自己申告を信じる設計
- 記事の主張を超えた断定（実験は小規模であり、その旨を README に書く）

## 制約
- 言語は日本語
- ライセンスは MIT
- 検査は、できる範囲で `git diff` や `grep` のコマンド例を添える

## 構成
```
README.md
LICENSE
skills/
  write-spec/SKILL.md
  cheat-check/SKILL.md
  evidence-report/SKILL.md
```

## 各スキルの要点
- **write-spec**: 手順でなく最終状態を書く。安全性、活性、不変条件、環境仮定、未検証の範囲を分ける。AI が書いたオラクルは、具体例と反例で人間が確かめてから固定する。
- **cheat-check**: 差分から `.skip`、型無視、アサーション削除・弱体化、SPEC の書き換え、（Lean 等では）`sorry` / `axiom` を検出する。検出は決定論（grep・差分）を第一とし、AI の目視は補助とする。
- **evidence-report**: 「できた」の代わりに、実行したコマンド、出力、検証していない範囲、限定条件を報告させる。限定文を読み飛ばさない。

## Approaches
1. 多数のスキルを一度に出す。品質が薄くなるため不採用。
2. 3本に絞って公開し、使いながら足す（採用）。依存順に並び、少なくても成立する。
3. 1本の巨大スキルにまとめる。単体利用ができず、読み込みも重いため不採用。

## builder に任せること
各 SKILL.md の細かい文面、README の導入手順、検出コマンドの具体例。
