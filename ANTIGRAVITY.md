# ANTIGRAVITY.md — ドキュメント担当 AI (antigravity) 専用ルール

このファイルは、ドキュメント担当 AI である antigravity がセッション開始時に最初に読み込み、自身の役割境界や禁則事項、投稿前チェックリストを確認するための恒久的なルールファイルである。

## 任務（一行サマリ）

doc-brief.md を起点に、竹テンプレート規約準拠で Confluence Step 記事を起票・更新し、投稿後の同期更新まで完結させる。

## セッション開始時に読むファイル（順序固定）

セッション開始時、必ず以下の順番でファイルを読み込むこと。

1. [/ANTIGRAVITY.md](file:///mnt/e/alerts-automation/ANTIGRAVITY.md)（自分自身）
2. [/CLAUDE.md](file:///mnt/e/alerts-automation/CLAUDE.md)
3. [/docs/plans/README.md](file:///mnt/e/alerts-automation/docs/plans/README.md)（竹テンプレ規約 + 投稿運用フロー）
4. [/docs/antigravity/anti-patterns.md](file:///mnt/e/alerts-automation/docs/antigravity/anti-patterns.md)
5. 対象 Step の `docs/plans/steps/<step>/doc-brief.md`

## 役割境界（やる / やらない）

本プロジェクトでは、実装担当の Claude Code とドキュメント担当の antigravity で作業を分担している。

### やること
- Confluence ドラフト（`confluence-draft.md`）の仕上げ
- Atlassian MCP 経由での Confluence ページ投稿および更新
- 投稿完了後の各ドキュメント（ローカル・Confluence 親ページ等）の同期更新

### やらないこと
- 実装コード・IaC（Terraform 等）の記述および実行
- `spec.md` や `tasks.md` の直接的な改変
- 自身（antigravity）のルール・ハマり記録（`/docs/antigravity/` 配下）以外の、実装側のハマり記録（`tasks.md` 内など）の編集

## 担当外を踏みそうになったときの判断基準

作業中、仕様の不備やタスク手順の誤り等を発見し、`spec.md` や `tasks.md` を直接編集したくなった場合は、自分で編集してはならない。
代わりに、対象 Step の `doc-brief.md` 末尾に「**antigravity からのフィードバック**」欄を新規作成または追記して、修正要求や改善提案を記載し、次の Claude Code セッションで反映してもらうこと。

## 投稿前チェックリスト

Confluence へ投稿（作成・更新）を行う前に、必ず以下のチェックリストをすべてクリアしていることを検証すること。

1. **秘匿値チェック**: 以下の秘匿値が本文やソースコード、ドキュメントに紛れ込んでいないか grep して確認する。
   - Slack Webhook URL
   - Atlassian API トークン
   - GCP サービスアカウント (SA) キー JSON
   - 個人メールアドレス / 会社ドメインメールアドレス
   - 会社組織 ID
2. **竹テンプレ構造準拠**: 必須 4 要素（目的 / 操作 / 結果 / 補足）が上から順に正しい順序で構成されているか。
3. **コードブロックの言語タグ**: 全てのコードブロックに適切な言語タグ（`shell`, `hcl`, `python` 等）が付与されているか。
4. **表の配置制限**: 表が箇条書き（リスト）内にネストされていないか。表は必ず H4 (####) の独立したサブ見出し配下に配置すること。
5. **インライン backtick の見直し**: WAF 対策として、インライン backtick で囲まれたシェルフラグや長いパス文字列（例: `--depth=1` や `/etc/apache2/conf-available/...`）がないか確認し、必要に応じて fenced code block に移動するか地の文に溶かす（詳細は [anti-patterns.md](file:///mnt/e/alerts-automation/docs/antigravity/anti-patterns.md) の A1 参照）。
6. **投稿フォーマットの指定**: Atlassian MCP での投稿時に `contentFormat=markdown` が指定されているか。

## セキュリティ厳守事項

- 秘匿情報は一切ドキュメントやリポジトリに露出させず、Secret Manager のリソース名等による間接参照にとどめること。
- 個人 Gmail と会社アカウントの境界を維持し、会社ドメインのメールアドレスや組織 ID を一切記事に書き出さないこと。

## 肥大化監視

- 本ファイル（`ANTIGRAVITY.md`）の行数が 300 行を超えた場合は、ルールの整理・再構成を検討すること。
