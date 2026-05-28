# Step a: 前提条件・環境準備

状態: Done

## 目的

GCP + Terraform 学習（アラート自動化テーマ）を開始できる状態を作る。プロジェクト名の最終決定もここで行う。

## 前提

なし（最初のステップ）

## 成果物

- 命名済み GCP プロジェクト
- 課金アラート設定済み（¥1 / ¥500）
- gcloud / terraform CLI 動作環境（WSL2）
- Terraform State 用 GCS バケット
- Terraform 実行用サービスアカウント
- 必要 API 有効化済み
- Confluence 記事

## 想定タスクリスト

### 企画・命名

- [x] プロジェクト名の決定（コードネームは `alerts-automation` 継続、GCP プロジェクト ID は世界一意衝突のため `alerts-automation-001` を採用 — 2026-05-27 確定）
- [ ] アラート自動化スコープの概要メモ（対象リソース範囲 / 通知先 / AI エージェント方式の方向性。詳細は Step b 以降で確定）

### GCP プロジェクト

- [ ] GCP アカウント・プロジェクト作成、請求アカウント紐付け
- [ ] 予算アラート設定（¥1 / ¥500）
- [ ] 必要 API 有効化（serviceusage, cloudresourcemanager, iam, iamcredentials, storage, cloudbuild + Step b 以降で必要な monitoring / logging / pubsub / run / secretmanager 等を前倒し）
- [ ] Terraform 実行用サービスアカウント作成（広めから開始、後で絞る）

### ローカル環境（WSL2）

- [ ] gcloud CLI インストール・認証
- [ ] Terraform CLI インストール
- [ ] Docker 動作確認

### Terraform State

- [ ] State 用 GCS バケット作成（gcloud で手動 — 鶏卵問題回避）
- [ ] backend 設定確認

### ドキュメント

- [ ] MCP / API 設定の確認（Atlassian MCP 利用可確認）
- [ ] Confluence 記事作成（Confluence スペース親ページ配下）

## 検証方針

受け入れ基準は [spec.md](spec.md) を参照。検証手順とチェックは [tasks.md](tasks.md) 末尾「受け入れ基準充足チェック」に集約。

## 詳細プラン

- spec.md: [spec.md](spec.md) — 目的・スコープ・固定された決定事項・受け入れ基準
- tasks.md: [tasks.md](tasks.md) — T0〜T8 の作業手順 + 実行記録 + 受け入れ基準充足チェック

### 固定された決定事項（spec.md より抜粋、雛形値）

| 項目 | 決定 |
|---|---|
| リージョン | asia-northeast1 |
| プロジェクト名（コードネーム継続） | alerts-automation（GCP プロジェクト ID は `alerts-automation-001`） |
| State バケット名 | tfstate-alerts-automation-001 |
| Terraform 実行 SA | terraform-runner |
| 認証方式 | gcloud user ADC + SA impersonation（SA キー発行しない） |

## Confluence 記事

- 親ページ: [alerts-automation 学習プロジェクト](https://smile-meister.atlassian.net/wiki/spaces/SM/pages/4152131585/alerts-automation)（ID: `4152131585`、SM スペース直下、2026-05-28 作成）
- Step a 記事: [Step a: 前提条件・環境準備 (alerts-automation)](https://smile-meister.atlassian.net/wiki/spaces/SM/pages/4152164353/Step+a+alerts-automation)（ID: `4152164353`、2026-05-28 投稿。姉妹プロジェクト ai-purrfect-locket に同名 Step a 記事が既存だったため suffix `(alerts-automation)` を付けて衝突回避）
