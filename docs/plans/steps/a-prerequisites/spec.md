# Step a — spec: 前提条件・環境準備

## 1. 目的

GCP + Terraform 学習（アラート自動化テーマ）を開始できる状態を作る。具体的には:

- GCP プロジェクトと請求/予算アラートが用意され、誤課金リスクが低い
- WSL2 ローカルから gcloud / terraform / docker が動作する
- Terraform の State を GCS に保管する初期準備が完了している
- Terraform 実行用のサービスアカウントが存在し、impersonation で動かせる
- 以降ステップで利用する GCP API が有効化されている

詳細手順と検証は `tasks.md` を参照（作業手順 + 実行記録 + 受け入れ基準充足チェックを統合）。

## 2. スコープ

### 含む

- GCP プロジェクト作成・命名
- 請求アカウント紐付け
- 予算アラート設定（¥1 / ¥500 の二段、請求アカウント通貨 JPY）
- 必要 API 有効化
- Terraform 実行用サービスアカウント（最小権限想定、本ステップでは「広めだが ProjectLevel」で開始してもよい）
- Terraform State 用 GCS バケット作成（gcloud で手動・鶏卵問題回避）
- WSL2 への gcloud / terraform / docker 動作確認
- ADC（Application Default Credentials）の設定
- アラート自動化スコープの概要メモ（対象リソース範囲 / 通知先 / AI エージェント方式の方向性）
- Step 完了の Confluence 記事化（Confluence スペース親ページ配下）

### 含まない

- 監視対象リソースの実構築・アラートポリシーの作成（Step b 以降）
- Pub/Sub / Cloud Run / Cloud Functions / Secret Manager 等の実リソース作成（Step b 以降）
- AI エージェント実装（Step b 以降）
- Slack / Jira / Confluence の外部連携実装（Step b 以降）
- Terraform モジュール構造の最終形（Step b 以降で詰める）

## 3. 前提・固定された決定事項

| 項目 | 決定 | 備考 |
|---|---|---|
| GCP リージョン | `asia-northeast1`（東京） | 無料枠は地域非依存、レイテンシ優先 |
| プロジェクト名（コードネーム） | `alerts-automation` | 必要なら本ステップで再検討 |
| GCP プロジェクト ID | `alerts-automation-001`（`alerts-automation` は世界一意衝突、2026-05-27 確定） | 世界一意 |
| State バケット名 | `tfstate-alerts-automation-001` | 世界一意・asia-northeast1 |
| SA 名 | `terraform-runner` | `terraform-runner@<project>.iam.gserviceaccount.com` |
| 認証方式 | gcloud user ADC + SA impersonation | キー JSON はダウンロードしない |
| ローカル OS | Windows + WSL2 | |

## 4. 成果物（受け入れ基準）

| # | 成果物 | 受け入れ条件 |
|---|---|---|
| A1 | GCP プロジェクト | 作成済み、請求アカウント紐付け済み、`gcloud config` でアクティブ |
| A2 | 予算アラート | ¥1（100% のみ）と ¥500（50/90/100%）の二段、メール通知が設定済み |
| A3 | 有効化済み API | 最小セット: `serviceusage, cloudresourcemanager, iam, iamcredentials, storage, cloudbuild` が ENABLED。Step b 以降の前倒し有効化（monitoring / logging / pubsub / run / secretmanager 等）は任意 |
| A4 | Terraform 実行用 SA | `terraform-runner@<project>.iam.gserviceaccount.com` 存在、必要ロール付与済み |
| A5 | Terraform State 用 GCS バケット | `tfstate-<project>` 相当が存在、uniform bucket-level access、バージョニング有効、`asia-northeast1` |
| A6 | gcloud 動作 | `gcloud auth list` / `gcloud config list` で対象プロジェクトが選択されている |
| A7 | terraform 動作 | `terraform -version` が出力、空 backend で `terraform init` 成功 |
| A8 | docker 動作 | `docker run hello-world` 成功（WSL2） |
| A9 | ADC + impersonation | `gcloud auth application-default login` 完了、`gcloud --impersonate-service-account=...` で SA としてプロジェクト読み取り成功 |
| A10 | アラート自動化スコープ概要メモ | `docs/project-concept.md` に: 監視対象リソースの範囲（学習用なら自プロジェクト内のみ等） / 通知先（Slack / Jira / Confluence のどこまで自動化するか） / AI エージェント方式の方向性（Gemini API / Claude API / Vertex AI 等の候補と当面の傾き） / コスト上限の方針 |
| A11 | Confluence 記事 | Confluence スペース親ページ配下に記事作成、URL を `README.md` の "Confluence 記事" に記載 |

## 5. 非機能・運用方針

- **コスト**: 本ステップ完了直後のコストは原則 $0。GCS バケットのストレージは無料枠 5GB 内に収める（ただし asia-northeast1 は GCS 無料枠の対象外なので、tfstate は数 KB レンジで実害なしを許容する方針）。
- **秘密情報**: SA キーは発行しない。`gcloud auth` の user ADC で operate し、SA は impersonation で利用。
- **再現性**: 手動操作は本ステップの鶏卵問題部分のみ（プロジェクト作成、State バケット作成、初期 SA）。それ以外はあとで Terraform 化することを許容しつつ、本ステップ自体では Terraform 化は必須としない。
- **記録**: 手動コマンドは `tasks.md` の通り順序を守って実行し、結果スナップショット（ID やバケット名など）を `tasks.md` 末尾の「実行記録」セクションに追記する。

## 6. アラート自動化スコープ概要メモの扱い

- 「概要」だけを Step a で確定する。具体的なアラートポリシー / Pub/Sub トポロジ / AI エージェント実装は Step b 以降で詰める。
- 出力先: `docs/project-concept.md`（プロジェクトルート直下の `docs/`、本プランディレクトリとは別）

求める粒度:

- 監視対象リソースの範囲（自プロジェクト内のみ等）
- 通知先と自動化レベル（読み取り通知のみ / Jira 起票まで / コメント追記まで など）
- AI エージェント方式の候補（Gemini API / Claude API / Vertex AI Agent Builder 等）と当面の傾き
- コスト上限の方針（無料枠を超えそうな時の停止条件）

## 7. 完了の定義

- `tasks.md` の作業チェックリスト（T0〜T8）と末尾の「受け入れ基準充足チェック」（A1〜A11）が全て埋まっている
- マスター `docs/plans/README.md` の Step a 状態列が `Done` に更新されている
- Step a README の `状態:` も `Done`、`Confluence 記事 URL` が記載されている
