# Step a — tasks: 前提条件・環境準備

> 順序付き作業手順 + 実行記録 + 受け入れ基準充足チェック を本ファイルに集約。
> プレースホルダ: `<PROJECT_ID>` = 実際の GCP プロジェクト ID、`<BILLING_ACCOUNT_ID>` = 請求アカウント ID、`<USER_EMAIL>` = 自分の Google アカウント。
> 確定した値（PROJECT_ID, バケット名, SA メール等）は本ファイル末尾の「実行記録」セクションに追記する。
> 各サブセクション末尾の `(→ A?)` は `spec.md` の受け入れ基準との紐付け。

## T0. 事前準備（ローカル）

- [x] **T0-1** WSL2 が起動し、`/mnt/e/alerts-automation` 配下で作業できる
- [x] **T0-2** ブラウザで Google アカウント（個人 Gmail, <COMPANY_EMAIL> / gcloud は `gu010a@gmail.com`）にログイン済み、二段階認証 ON
- [x] **T0-3** 請求カードが設定済み（コンソール上の請求アカウントが利用可能） — 姉妹プロジェクト ai-purrfect-locket で同じ請求アカウントを利用中、status=OPEN を後続 T2-1 で再確認

## T1. WSL2 ローカル環境

### gcloud CLI (→ A6, A9)

- [x] **T1-1** gcloud CLI インストール — 既存（姉妹プロジェクトで導入済み）
  ```bash
  # Debian/Ubuntu 系
  sudo apt-get update && sudo apt-get install -y apt-transport-https ca-certificates gnupg curl
  curl https://packages.cloud.google.com/apt/doc/apt-key.gpg | sudo gpg --dearmor -o /usr/share/keyrings/cloud.google.gpg
  echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" \
    | sudo tee /etc/apt/sources.list.d/google-cloud-sdk.list
  sudo apt-get update && sudo apt-get install -y google-cloud-cli
  ```
- [x] **T1-2** バージョン確認: `gcloud --version` → `Google Cloud SDK 568.0.0`（2026-05-27 確認）
- [x] **T1-3** user ログイン: 既に `gu010a@gmail.com` でアクティブ（`gcloud auth list` 確認）
- [x] **T1-4** ADC ログイン: 既に有効（`gcloud auth application-default print-access-token` がトークン返却。quota project は T2-6 で `alerts-automation` に切替予定）

### Terraform CLI (→ A7)

- [x] **T1-5** tfenv 経由でインストール（推奨）または公式バイナリ — 既存（`~/.tfenv` 配下、姉妹プロジェクトで導入済み）
  ```bash
  git clone https://github.com/tfutils/tfenv.git ~/.tfenv
  echo 'export PATH="$HOME/.tfenv/bin:$PATH"' >> ~/.bashrc
  source ~/.bashrc
  tfenv install latest
  tfenv use latest
  ```
- [x] **T1-6** バージョン確認: `terraform -version` → `Terraform v1.15.3`（2026-05-27 確認、要件 1.6 以上を満たす）

### Docker (→ A8)

- [x] **T1-7** Docker Desktop の WSL2 統合 ON — 既存（`docker --version` → `Docker version 29.4.3`）
- [x] **T1-8** 動作確認: `docker run --rm hello-world` → `Hello from Docker!` 出力（2026-05-27 確認）

## T2. GCP プロジェクト作成 (→ A1)

> ブラウザ操作と CLI 混在。基本は CLI で完結させる。

- [x] **T2-1** `gcloud beta billing accounts list` で `<BILLING_ACCOUNT_ID>` (OPEN=True) 取得（2026-05-27）
- [x] **T2-2** プロジェクト作成（`alerts-automation` は世界一意衝突のため `-001` suffix を採用）
  ```bash
  PROJECT_ID="alerts-automation-001"
  gcloud projects create "$PROJECT_ID" --name="alerts-automation"
  ```
  → `lifecycleState: ACTIVE` / `projectNumber: 774875759545` 確認
- [x] **T2-3** デフォルトプロジェクト設定
  ```bash
  gcloud config set project "alerts-automation-001"
  gcloud config set compute/region asia-northeast1
  ```
  ※ compute API 未有効化のため region は validation スキップで更新（compute は本ステップ対象外）
- [x] **T2-4** 請求アカウント紐付け
  ```bash
  gcloud beta billing projects link "alerts-automation-001" --billing-account "<BILLING_ACCOUNT_ID>"
  ```
  → `billingEnabled: true` 確認
- [x] **T2-5** 末尾「実行記録」に `PROJECT_ID=alerts-automation-001` / 請求アカウント末尾4桁=`1D83` を追記済
- [x] **T2-6** ADC quota project 設定: `gcloud auth application-default set-quota-project alerts-automation-001` → 成功（T1-4 の warning 解消、ADC quota project=`alerts-automation-001`）

## T3. 予算アラート (→ A2)

CLI で作る場合は Billing Budgets API を有効化する必要があり煩雑なため、初回はコンソール推奨。
請求アカウント通貨は **JPY**（`gcloud beta billing accounts describe` で確認）。「0 円運用」を目指すため $1/$5 ではなく **¥1 / ¥500** の 2 本立てで設定する。

- [x] **T3-1** コンソール → お支払い → 予算とアラート → 「予算を作成」
  URL: `https://console.cloud.google.com/billing/<BILLING_ACCOUNT_ID>/budgets?project=alerts-automation-001`
- [x] **T3-2** スコープ: プロジェクト = `alerts-automation-001`（projects/774875759545）のみ。姉妹 ai-purrfect-locket の予算とプロジェクト分離を確認
- [x] **T3-3** 予算 1: `alerts-automation-001 early-warning ¥1`、JPY、units=1、threshold=1.0（100%）のみ — 2026-05-27 設定
- [x] **T3-4** 予算 2: `alerts-automation-001 monthly ¥500`、JPY、units=500、threshold=0.5/0.9/1.0 — 2026-05-27 設定
- [x] **T3-5** 通知: 両予算とも `disableDefaultIamRecipients` 未設定 = デフォルト送信 ON（請求管理者・請求ユーザー = `gu010a@gmail.com` にメール）
- [x] **T3-6** 自動停止は設定なし（予算は通知のみ）。0 円運用は課金発生サービス回避で担保する方針を継続
- [x] **T3-7** CLI 確認: `billingbudgets.googleapis.com` は T4-2 で前倒し有効化済。`gcloud beta billing budgets list --billing-account=<BILLING_ACCOUNT_ID>` で 2 件取得、currencyCode=JPY / units=1, 500 / thresholdRules=1.0 と 0.5/0.9/1.0 / projects=projects/774875759545 を確認

## T4. 必要 API 有効化 (→ A3)

> 本ステップで必須なのは最小セット 6 API。Step b 以降で必要な API（monitoring / logging / pubsub / run / secretmanager 等）は前倒しで有効化してもよいが、必須ではない。

- [x] **T4-1** 最小セット 6 API 一括有効化（2026-05-27、Operation `acf.p2-774875759545-73a53fde-...` finished）
  ```bash
  gcloud services enable \
    serviceusage.googleapis.com \
    cloudresourcemanager.googleapis.com \
    iam.googleapis.com \
    iamcredentials.googleapis.com \
    storage.googleapis.com \
    cloudbuild.googleapis.com
  ```
- [x] **T4-2** 前倒し 5 API + `billingbudgets.googleapis.com`（T3-7 確認用）を併せて有効化（Operation `acf.p2-774875759545-ca0ad6a4-...` finished）
  ```bash
  gcloud services enable \
    monitoring.googleapis.com \
    logging.googleapis.com \
    pubsub.googleapis.com \
    run.googleapis.com \
    secretmanager.googleapis.com \
    billingbudgets.googleapis.com
  ```
- [x] **T4-3** 有効化状況確認: `gcloud services list --enabled` で A3 記載 6 API + 前倒し 5 API + billingbudgets を含む 32 API が ENABLED（GCP デフォルトで自動有効化される bigquery / artifactregistry / datastore 等を含む）

## T5. Terraform 実行用サービスアカウント (→ A4, A9)

- [x] **T5-1** SA 作成（2026-05-27）
  ```bash
  gcloud iam service-accounts create terraform-runner \
    --description="Terraform execution SA for alerts-automation" \
    --display-name="terraform-runner"
  ```
  → `Created service account [terraform-runner]`
- [x] **T5-2** SA の email 変数化 → `terraform-runner@alerts-automation-001.iam.gserviceaccount.com`
- [x] **T5-3** プロジェクトレベルで必要ロール付与（学習用に広めから開始、後で絞る）
  ```bash
  for ROLE in roles/editor roles/iam.securityAdmin roles/storage.admin; do
    gcloud projects add-iam-policy-binding "alerts-automation-001" \
      --member="serviceAccount:terraform-runner@alerts-automation-001.iam.gserviceaccount.com" \
      --role="$ROLE" --condition=None
  done
  ```
  → 注: SA 作成直後（数秒以内）に `roles/editor` を付与しようとして `Service account ... does not exist` で失敗（IAM 伝播遅延）。`securityAdmin` / `storage.admin` は成功。`roles/editor` のみリトライして全 3 ロール付与完了
- [x] **T5-4** 自分の user に impersonation 権限
  ```bash
  gcloud iam service-accounts add-iam-policy-binding \
    "terraform-runner@alerts-automation-001.iam.gserviceaccount.com" \
    --member="user:gu010a@gmail.com" \
    --role="roles/iam.serviceAccountTokenCreator"
  ```
- [x] **T5-5** impersonation 動作確認 → 1 回目で成功（`createTime: 2026-05-27T05:16:37.987Z` 等が SA 経由で表示）

## T6. Terraform State 用 GCS バケット (→ A5, A7)

- [x] **T6-1** バケット名決定（世界一意）: `TFSTATE_BUCKET="tfstate-alerts-automation-001"`
- [x] **T6-2** バケット作成（2026-05-27、`gs://tfstate-alerts-automation-001/` 作成成功）
  ```bash
  gcloud storage buckets create "gs://tfstate-alerts-automation-001" \
    --project="alerts-automation-001" \
    --location=asia-northeast1 \
    --uniform-bucket-level-access
  ```
- [x] **T6-3** バージョニング有効化 → `versioning_enabled: True` 確認
- [x] **T6-4** SA にバケットアクセス権付与 → `serviceAccount:terraform-runner@... = roles/storage.objectAdmin` 付与確認
- [x] **T6-5** `terraform/bootstrap/main.tf` 作成（PROJECT_ID / バケット / SA を実値で記載）
  ```hcl
  terraform {
    required_version = ">= 1.6"
    required_providers {
      google = { source = "hashicorp/google", version = "~> 5.0" }
    }
    backend "gcs" {
      bucket = "tfstate-alerts-automation-001"
      prefix = "bootstrap"
    }
  }

  provider "google" {
    project                     = "alerts-automation-001"
    region                      = "asia-northeast1"
    impersonate_service_account = "terraform-runner@alerts-automation-001.iam.gserviceaccount.com"
  }
  ```
- [x] **T6-6** `terraform init` 成功確認 → `Terraform has been successfully initialized!` で終了（2026-05-27、google provider v5.45.2 インストール、GCS backend 設定成功、plan/apply は本ステップでは実施しない）

## T7. アラート自動化スコープ概要メモ確定 (→ A10)

- [x] **T7-1** `docs/project-concept.md` を新規作成（2026-05-27、71 行、5955 bytes）
- [x] **T7-2** 以下を埋める（2026-05-27 確定）:
  - 監視対象リソースの範囲 → **自プロジェクト `alerts-automation-001` 内のみ**（クロスプロジェクト監視はスコープ外）
  - 通知先と自動化レベル → **L1: 読み取り + Slack 通知のみ**。Jira / Confluence 自動起票はスコープ外。Slack Webhook URL は Secret Manager に格納
  - AI エージェント方式 → 当面 **Gemini API（Flash 系既定）**、今後 Claude API も比較検討。Vertex AI Agent Builder は不採用
  - コスト上限の方針 → 8 個の安全弁採用（A1/A2/A3/B1/B2/C1/C2/D1）、B3 は将来検討、**D2（自動停止 Function）は学習プロジェクト完了後にユーザー指示で実施**

## T8. ドキュメント・記事化 (→ A11)

- [x] **T8-1** Confluence (SM スペース) 親ページを新規作成 — 「alerts-automation 学習プロジェクト」(ID: `4152131585`) を SM スペース直下に作成。姉妹「GCP + Terraform 学習プロジェクト」(ID: 4146823170) と並列配置（2026-05-28）
- [x] **T8-2** Step a 記事を作成（2026-05-28、5 分割の累積 updateConfluencePage で投入完了、版数 5、最終本文約 38 KB）
  - 親ページ: 「alerts-automation 学習プロジェクト」(ID: `4152131585`)
  - Step a 記事: 「Step a: 前提条件・環境準備 (alerts-automation)」(ID: `4152164353`) — 姉妹プロジェクトに同名ページが既存だったため suffix `(alerts-automation)` を付けて衝突回避
  - 記事内容: 目的 / 用語 / T1〜T7 ごとの 目的・操作・結果・補足 / 補足メモ・ハマりポイント（「ユーザー操作起因のハマりは特になし」と明記）
  - 投稿後 `getConfluencePage` で目視検証: 表 2 個（用語表 5 行 + API 用途表 12 行）、コードブロック 16 個（shell 15 + hcl 1）すべて残存
- [x] **T8-3** 記事 URL を本ファイル「実行記録」と Step a `README.md` 末尾「Confluence 記事」欄に記入済
- [x] **T8-4** マスター `docs/plans/README.md` の Step a 行を `NotStarted` → `Done` に変更済
- [x] **T8-5** Step a の `README.md` 冒頭の `状態:` を `Done` に変更済

---

## 実行記録

> 作業の進行に合わせて随時埋める。Confluence 記事化のときに参照する。

| 項目 | 値 |
|---|---|
| GCP ログインユーザー | `gu010a@gmail.com`（個人 Gmail / Claude Code 上の主アドレスは <COMPANY_EMAIL>、GCP 操作は gu010a を使用） |
| GCP プロジェクト ID | `alerts-automation-001`（`alerts-automation` は世界一意衝突のため `-001` 採用、projectNumber=`774875759545`、createTime=2026-05-27） |
| 請求アカウント（末尾4桁） | `1D83`（フル ID: `<BILLING_ACCOUNT_ID>`、currency=JPY、status=OPEN） |
| State 用 GCS バケット名 | `tfstate-alerts-automation-001`（asia-northeast1, UBLA, versioning ON, PAP=inherited, storage_class=STANDARD、2026-05-27 作成） |
| SA email | `terraform-runner@alerts-automation-001.iam.gserviceaccount.com`（2026-05-27、roles: editor / iam.securityAdmin / storage.admin。user `gu010a@gmail.com` に serviceAccountTokenCreator） |
| 予算アラート（¥1 / ¥500） | 設定済 / 設定済（2026-05-27、currency=JPY、threshold=1.0 と 0.5/0.9/1.0、デフォルト IAM 受信者 ON、スコープ=projects/774875759545） |
| 通知メール | `gu010a@gmail.com`（請求管理者・請求ユーザーアドレス） |
| Step a 完了日 | 2026-05-28（T8 投稿完了） |
| Confluence 親ページ | 「alerts-automation 学習プロジェクト」 / ID `4152131585` / https://smile-meister.atlassian.net/wiki/spaces/SM/pages/4152131585/alerts-automation |
| Confluence Step a 記事 URL | 「Step a: 前提条件・環境準備 (alerts-automation)」 / ID `4152164353` / https://smile-meister.atlassian.net/wiki/spaces/SM/pages/4152164353/Step+a+alerts-automation |

---

## 受け入れ基準充足チェック

> `spec.md` の A1〜A11 を満たしたかの最終チェック。検証コマンドと期待出力を併記。
> 作業手順（T0〜T8）の実行中にすでに確認したものは、最終的にここで一括チェックする。

### A1. GCP プロジェクトとアクティブ化

```bash
gcloud config list                          # project = <PROJECT_ID>
gcloud projects describe <PROJECT_ID>       # lifecycleState: ACTIVE
gcloud beta billing projects describe <PROJECT_ID>  # billingEnabled: true
```

- [x] 3 コマンドすべてが期待通り（2026-05-27 再検証: `project=alerts-automation-001` / `lifecycleState=ACTIVE` / `projectNumber=774875759545` / `billingEnabled=True` / `billingAccountName=billingAccounts/<BILLING_ACCOUNT_ID>`）

### A2. 予算アラート

- [x] コンソール「お支払い → 予算とアラート」に ¥1 / ¥500 の予算が存在（2026-05-27 再検証: `gcloud beta billing budgets list` で `alerts-automation-001 early-warning ¥1` (JPY, units=1, threshold=1.0) と `alerts-automation-001 monthly ¥500` (JPY, units=500, threshold=0.5/0.9/1.0) を確認、両方とも `projects/774875759545` スコープ）
- [x] 各予算の通知ルールにメール送信先が登録済み（`gu010a@gmail.com`、`disableDefaultIamRecipients` 未設定 = 請求管理者・請求ユーザーへのデフォルト送信 ON）

### A3. API 有効化

```bash
gcloud services list --enabled --format="value(config.name)" | sort
```

期待: 最小セット 6 API が含まれる

- `cloudbuild.googleapis.com`
- `cloudresourcemanager.googleapis.com`
- `iam.googleapis.com`
- `iamcredentials.googleapis.com`
- `serviceusage.googleapis.com`
- `storage.googleapis.com`

- [x] 上記 6 API（および前倒し有効化した分）が全て表示される（2026-05-27 再検証: 必須 6 API + 前倒し `monitoring` / `logging` / `pubsub` / `run` / `secretmanager` / `billingbudgets` の計 12 API が ENABLED）

### A4. Terraform 実行用 SA

```bash
gcloud iam service-accounts list --filter="email:terraform-runner@*"
gcloud projects get-iam-policy <PROJECT_ID> --flatten="bindings[].members" \
  --filter="bindings.members:serviceAccount:terraform-runner@alerts-automation-001.iam.gserviceaccount.com" \
  --format="value(bindings.role)"
gcloud iam service-accounts get-iam-policy \
  "terraform-runner@alerts-automation-001.iam.gserviceaccount.com"
```

- [x] SA が 1 件出力される（2026-05-27 再検証: `terraform-runner@alerts-automation-001.iam.gserviceaccount.com`）
- [x] プロジェクト IAM に `roles/editor`, `roles/iam.securityAdmin`, `roles/storage.admin` が付与（3 件すべて確認）
- [x] SA リソース側のポリシーで自分の user に `roles/iam.serviceAccountTokenCreator` が付与（`user:gu010a@gmail.com`）

### A5. Terraform State 用 GCS バケット

```bash
gcloud storage buckets describe gs://tfstate-alerts-automation-001
```

- [x] `location: ASIA-NORTHEAST1`（2026-05-27 再検証）
- [x] `iamConfiguration.uniformBucketLevelAccess.enabled: true`（`gcloud storage buckets describe` 出力では `uniform_bucket_level_access: true`）
- [x] `versioning.enabled: true`（同出力では `versioning_enabled: true`、加えて `public_access_prevention: inherited` / `default_storage_class: STANDARD` も確認）

### A6. gcloud 動作

```bash
gcloud auth list
gcloud config list
```

- [x] アクティブなアカウントが自分の Google アカウント（`gu010a@gmail.com`、2026-05-27 再検証）
- [x] `project` が対象プロジェクト（`alerts-automation-001`、`compute/region=asia-northeast1`）

### A7. terraform 動作

```bash
terraform -version
cd terraform/bootstrap && terraform init
```

- [x] バージョンが 1.6 以上（2026-05-27 再検証: `Terraform v1.15.3`）
- [x] `terraform init` が `Terraform has been successfully initialized!` で終わる（backend = GCS）（T6-6 で確認済、`terraform/bootstrap/` 配下に `.terraform/` と `.terraform.lock.hcl` が存在することで再現性も確認）

### A8. docker 動作

```bash
docker run --rm hello-world
```

- [x] `Hello from Docker!` メッセージが出る（2026-05-27 再検証）

### A9. ADC + impersonation

```bash
gcloud auth application-default print-access-token >/dev/null && echo "ADC OK"
gcloud projects describe <PROJECT_ID> \
  --impersonate-service-account="terraform-runner@alerts-automation-001.iam.gserviceaccount.com" \
  >/dev/null && echo "Impersonation OK"
```

- [x] 両方とも `OK` 行が出る（2026-05-27 再検証: `ADC OK` / `Impersonation OK`）

### A10. アラート自動化スコープ概要メモ

- [x] `docs/project-concept.md` が存在（2026-05-27、`wc -l` で 71 行確認）
- [x] 含まれる項目: 監視対象範囲 / 通知先と自動化レベル / AI エージェント方式の候補 / コスト上限の方針（§1〜§4 で網羅、§5 で改訂ルールも明記）

### A11. Confluence 記事

- [x] Confluence SM スペースに親ページ「alerts-automation 学習プロジェクト」(ID: `4152131585`) を新規作成し、その配下に Step a 記事「Step a: 前提条件・環境準備 (alerts-automation)」(ID: `4152164353`) を作成済（2026-05-28、`getConfluencePage` 再取得で表 2 個・コードブロック 16 個の欠落なし確認）
- [x] URL を本ファイル「実行記録」と Step a `README.md` の「Confluence 記事」欄に転記済

---

## メモ・ハマりポイント記録欄

> 実行中に詰まったら、該当タスク ID と事象を 1 件 1 ブロックで追記する。Confluence 記事の素材になる。
> 軽い気づき・次回への申し送りも自由に。下のテンプレに沿って書くと記事化が早い。

### テンプレート

```
#### YYYY-MM-DD T?-? <一行サマリ>
- **事象**: 何が起きたか / どこで止まったか
- **原因**: なぜそうなったか（推定でも可）
- **解決**: どう対処したか
- **教訓**: 次回への申し送り（任意）
```

### 記録

#### 2026-05-27 T2-2 GCP プロジェクト ID `alerts-automation` が世界一意衝突
- **事象**: `gcloud projects create alerts-automation --name="alerts-automation"` が `Project creation failed. The project ID you specified is already in use by another project` で失敗
- **原因**: GCP のプロジェクト ID はグローバルで世界一意。`alerts-automation` のような一般語は既に他者に取られている可能性が高い
- **解決**: spec.md / CLAUDE.md の方針通り `-001` suffix を採用し `alerts-automation-001` で作成成功。CLAUDE.md / spec.md / README.md / プラン README の固定値もすべて `-001` 入りに一括更新
- **教訓**: 学習プロジェクトで一般語の ID を採番する場合、最初から `-001` 等の suffix を付けるか、コードネームを造語にする（姉妹 `ai-purrfect-locket` は造語のため衝突なしで通った）。本ハマりは [[../../../memory/project_gcp_account.md]] と anti-patterns G3 の隣接事例として記録

#### 2026-05-27 T5-3 SA 作成直後のロール付与で先頭 1 件だけ `does not exist` 失敗
- **事象**: `gcloud iam service-accounts create terraform-runner` の直後に `for ROLE in roles/editor roles/iam.securityAdmin roles/storage.admin` でロール付与 → 先頭の `roles/editor` だけ `INVALID_ARGUMENT: Service account ... does not exist` で失敗。後続 2 ロールは（5 秒程度の間隔があったため）成功
- **原因**: SA 作成 → ロール付与の間に IAM 伝播遅延がある（数秒〜十数秒）。anti-patterns G1 は「ロール付与 → リソース作成」の伝播の話だが、その前段（SA 作成 → ロール付与）でも同じ遅延が起きる
- **解決**: `roles/editor` のみリトライ → 1 回で成功。3 ロール付与完了
- **教訓**: SA 作成直後のロール付与は `sleep 10` を挟むか、エラー時リトライ付きで投入する。`gcloud projects get-iam-policy ... --filter=...` で実付与結果を必ず後検証する。詳細は anti-patterns G3 に追記済

#### 2026-05-28 T8-2 Confluence ページタイトルが姉妹プロジェクトと衝突
- **事象**: Step a 記事を「Step a: 前提条件・環境準備」のタイトルで `createConfluencePage` 投入 → `400 BAD_REQUEST: A page already exists with the same TITLE in this space` で失敗
- **原因**: SM スペースに姉妹プロジェクト ai-purrfect-locket 用の同名ページ「Step a: 前提条件・環境準備」(ID: 4146954242) が既存。Confluence の page title は space 内で一意性が要求される仕様。姉妹プロジェクトと同じ命名規約「Step <id>: <subject>」を踏襲した結果、subject まで完全一致してしまった
- **解決**: タイトルを「Step a: 前提条件・環境準備 (alerts-automation)」に変更して再投入 → 1 回で成功（ID: 4152164353）
- **教訓**: 同一 space 内で複数プロジェクトを並列運用する場合、Step タイトルのみではぶつかる。`Step <id>: <subject> (<project-codename>)` のように project 名 suffix を最初から付ける運用に変えるのが安全。竹テンプレ規約「タイトルは Step <id>: <subject> の形式」はプロジェクト単独運用前提だったため、本プロジェクトでは並列運用に合わせて拡張する。詳細は [[~/.claude/anti-patterns.md]] A3 に追記

#### 2026-05-28 T8-2 約 38 KB の最終投入が WAF を踏まずに通った
- **事象**: Step a 記事の本文を 5 分割の累積 `updateConfluencePage`（全文置換）で投入。最終投入が約 38 KB（表 2 個 + コードブロック 16 個）に達したが WAF にブロックされず成功
- **原因**: anti-patterns A1 で知見化された通り、本文中のインライン backtick を全廃し、シェルフラグ・パス・コマンド名・SA メールアドレス等はすべて fenced code block または地の文に溶かしていたため、WAF heuristic を踏まなかった
- **解決**: 分割数を増やす必要はなかった。`getConfluencePage` 再取得で表とコードブロックの欠落なしを確認
- **教訓**: A1 既知の事例（2026-05-21 ai-purrfect-locket Step a 22 KB）よりさらに大きい 38 KB でも、書式さえ守れば 1 投入で通る。ただしドット付き識別子（API ホスト名・SA メールアドレス）が自動リンク化される副作用は健在（A1 item 6 のトレードオフ）。本記事ではそれを許容
