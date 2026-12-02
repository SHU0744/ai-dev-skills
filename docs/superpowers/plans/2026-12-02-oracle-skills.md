# 開発スキル集（オラクル固定・ズル防止）Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 特定のエージェントに依存しない3本のスキル（`write-spec`、`cheat-check`、`evidence-report`）と README・LICENSE を、公開リポジトリとして作る。

**Architecture:** `skills/<名前>/SKILL.md` を1スキル1ファイルで置く。各スキルは単体で使え、`write-spec` → `cheat-check` → `evidence-report` の順に続けて使うと一連の流れになる。検査は `git diff` と `grep` の決定論を第一とする。

**Tech Stack:** Markdown（YAML frontmatter 付き `SKILL.md`）、シェルコマンド例（`git`、`grep`）。

**Spec:** `docs/superpowers/specs/2026-12-02-oracle-skills-design.md`

## Global Constraints

- 言語は日本語
- ライセンスは MIT
- Claude Code 固有機能（Agent ツール、フック、`/loop`）に依存しない
- 各 `SKILL.md` は frontmatter に `name`（ディレクトリ名と一致）と `description`（いつ使うかを具体的に）だけを持つ
- 検査は `git diff` や `grep` のコマンド例を添える
- 記事の主張を超えた断定をしない。実験が小規模である旨を README に書く
- 出典の2記事（Kuniwak、freee）を README に載せる

## Review Focus

- diff が空、または差分がバイナリだけのとき、`cheat-check` が「問題なし」と誤報せず「検査対象なし」と言う
- 言語がスキルの例に無いとき（Python、Go など）、`cheat-check` が TypeScript 用の例だけで通さず、同等の迂回パターンを自分で探すよう指示している
- SPEC.md が既にあるとき、`write-spec` が上書きせず差分提案にする
- 検証していない範囲が無いと言い切る報告を、`evidence-report` が許さない
- テストが1件も無いプロジェクトで、`evidence-report` が「テスト通過」と書かせず、未検証と明記させる

---

### Task 1: write-spec

**Files:**
- Create: `skills/write-spec/SKILL.md`

**Interfaces:**
- Produces: プロジェクト直下の `SPEC.md` の節構成（`## 最終状態`、`## 安全性`、`## 活性`、`## 不変条件`、`## 環境仮定`、`## 未検証の範囲`）。Task 2 と Task 3 はこの節名で SPEC.md を参照する。

- [ ] **Step 1: 検証基準を先に決める** — `SKILL.md` が満たすべき点を次のコマンドで確認できるようにする。
  Run: `grep -c -e '最終状態' -e '安全性' -e '活性' -e '不変条件' -e '環境仮定' -e '未検証の範囲' skills/write-spec/SKILL.md`
  Expected（実装前）: ファイルが無く失敗する

- [ ] **Step 2: `skills/write-spec/SKILL.md` を書く** — frontmatter は `name: write-spec`、`description` は「実装を始める前に、正解の基準と守るべきルールを SPEC.md に固定したいとき」と書く。本文に次を含める。
  - 手順ではなく到達すべき最終状態を書く
  - 安全性（起きてはいけないこと）と活性（必ず起きること）を分ける
  - 「曖昧な判断（人や LLM）」と「厳密なルール（型・テスト）」を分ける
  - AI が書いたオラクルは、具体例と反例で人間が確かめてから固定する。「例外が出なければバグなし」のように正解の範囲が広すぎないかを確認する
  - 公平性などの環境仮定と、未検証の範囲を明記する
  - 既存の `SPEC.md` があれば上書きせず、差分を提案する

- [ ] **Step 3: 検証する**
  Run: `grep -c -e '最終状態' -e '安全性' -e '活性' -e '不変条件' -e '環境仮定' -e '未検証の範囲' skills/write-spec/SKILL.md`
  Expected: 6以上。`head -5 skills/write-spec/SKILL.md` で `name: write-spec` を確認する。

- [ ] **Step 4: Commit**
  ```bash
  git add skills/write-spec/SKILL.md
  git commit -m "feat: add write-spec skill"
  ```

### Task 2: cheat-check

**Files:**
- Create: `skills/cheat-check/SKILL.md`

**Interfaces:**
- Consumes: Task 1 の `SPEC.md` の `## 不変条件` 節（弱体化されていないかの比較基準）。
- Produces: 検査結果の形式（`検出あり` / `検出なし` / `検査対象なし` のいずれかと、該当行の一覧）。Task 3 はこの形式を報告に引用する。

- [ ] **Step 1: 検証基準を先に決める**
  Run: `grep -c -e 'skip' -e 'ts-ignore' -e 'sorry' -e 'axiom' -e '検査対象なし' skills/cheat-check/SKILL.md`
  Expected（実装前）: ファイルが無く失敗する

- [ ] **Step 2: `skills/cheat-check/SKILL.md` を書く** — frontmatter は `name: cheat-check`、`description` は「AI が書いた変更に、テストや仕様を迂回するズルが混じっていないか検査したいとき」。本文に次を含める。
  - 検出対象: テストの無効化（`.skip`、`xit`、`@Disabled`）、型検査の無効化（`@ts-ignore`、`as any`）、アサーションの削除と弱体化、`SPEC.md` の書き換え、証明の放棄（`sorry`、`axiom`）
  - `git diff` の追加行と削除行に対する `grep` の例を、言語別に最低3言語（TypeScript、Python、Go）示す
  - 例に無い言語では、同等の迂回パターンを探すよう指示する
  - 結果は `検出あり` / `検出なし` / `検査対象なし` で報告する。diff が空やバイナリのみなら `検査対象なし`
  - 検出は決定論（grep・差分）を第一とし、AI の目視は補助とする

- [ ] **Step 3: 動作を確認する** — 空のテスト用ブランチで、`.skip` を足した差分に例の `grep` を実行する。
  Run: `git diff -U0 | grep -nE '^\+.*(\.skip|@ts-ignore|xit\()'`
  Expected: 足した行が出力される

- [ ] **Step 4: 検証する**
  Run: `grep -c -e 'skip' -e 'ts-ignore' -e 'sorry' -e 'axiom' -e '検査対象なし' skills/cheat-check/SKILL.md`
  Expected: 5以上

- [ ] **Step 5: Commit**
  ```bash
  git add skills/cheat-check/SKILL.md
  git commit -m "feat: add cheat-check skill"
  ```

### Task 3: evidence-report

**Files:**
- Create: `skills/evidence-report/SKILL.md`

**Interfaces:**
- Consumes: Task 1 の `## 未検証の範囲` 節、Task 2 の検査結果の形式。

- [ ] **Step 1: 検証基準を先に決める**
  Run: `grep -c -e '実行したコマンド' -e '出力' -e '検証していない範囲' -e '限定' skills/evidence-report/SKILL.md`
  Expected（実装前）: ファイルが無く失敗する

- [ ] **Step 2: `skills/evidence-report/SKILL.md` を書く** — frontmatter は `name: evidence-report`、`description` は「作業の完了を報告するとき、自己申告ではなく証拠付きで報告させたいとき」。本文に次を含める。
  - 報告の必須項目: 実行したコマンド、その出力（抜粋）、検証していない範囲、成り立つ条件の限定
  - 「確かめた入力の範囲に限る」ことを、「どの入力でも」と書かない
  - 検証していない範囲が無い、とは言い切らない。無いなら根拠を示す
  - テストが1件も無い場合は「テスト通過」と書かず、未検証と明記する
  - `cheat-check` の結果を含める
  - 読み手向けに、限定文を読み飛ばさない旨を一言添える

- [ ] **Step 3: 検証する**
  Run: `grep -c -e '実行したコマンド' -e '出力' -e '検証していない範囲' -e '限定' skills/evidence-report/SKILL.md`
  Expected: 4以上

- [ ] **Step 4: Commit**
  ```bash
  git add skills/evidence-report/SKILL.md
  git commit -m "feat: add evidence-report skill"
  ```

### Task 4: README と LICENSE

**Files:**
- Create: `README.md`
- Create: `LICENSE`

- [ ] **Step 1: `LICENSE` を書く** — MIT。年は 2026、著作権者は `SHU0744`（git の user 名）。

- [ ] **Step 2: `README.md` を書く** — 次を含める。
  - 目的（正解の基準を固定し、AI のズルを検出し、証拠で完了を示す）
  - 3本のスキルの表（名前、いつ使うか、使う順）
  - 入れ方: `skills/` 配下を、各エージェントが読み込む場所へコピーする。Claude Code は `~/.claude/skills/`、Codex と Cursor は各ツールの公式ドキュメントに従う旨と、そのリンクまたは参照先
  - 出典の2記事へのリンク
  - 注意: 出典の実験は小規模で、手順の効果は保証されない

- [ ] **Step 3: 検証する**
  Run: `grep -c -e 'write-spec' -e 'cheat-check' -e 'evidence-report' README.md` と `head -3 LICENSE`
  Expected: 3以上、`MIT License`

- [ ] **Step 4: Commit**
  ```bash
  git add README.md LICENSE
  git commit -m "docs: add README and LICENSE"
  ```
