# Step a: 前提条件・環境準備

## このステップの目的

GCP と Terraform の学習を開始できる状態を作る。具体的な到達状態は次の通り。

* GCP プロジェクトと請求アカウントが紐付き、誤課金を早期検知するための予算アラートが用意されている。
* WSL2 のシェルから gcloud、terraform、docker のいずれもが起動し、以降の作業の実行環境として利用できる。
* Terraform の state を保管する GCS バケットが用意され、空 state での初期化まで完了している。
* Terraform 実行用のサービスアカウントが用意され、ユーザー個人キーを発行せず impersonation で操作できる。
* Step b 以降で利用する GCP API が有効化されている。
* アラート自動化スコープの概要メモがプロジェクト憲章として確定し、Step b 以降の設計入力になっている。

> 操作ラベル: 各タスクの「操作」項目では、人がブラウザ/コンソールで対話的に行ったものを **(手動)**、AI（Claude Code）が WSL 内の CLI で実行したものを **(AI)** で示す。

## 用語

本プロジェクトで初出となる固有名詞をまとめる。AWS 経験者向けに、対比は説明文の中に溶かして書く。

| 用語 | 説明 / AWS 対比 |
| --- | --- |
| SA（Service Account） | アプリケーションやワークロードに ID を与える仕組みで、人間ユーザーではなく機械主体として GCP API を呼ばせる用途に使う。AWS でいえば IAM Role と IAM User の中間的な存在に相当する。 |
| impersonation | あるユーザーまたはサービスが、別の SA に成り代わって一時的にその権限で API を呼び出す仕組みで、AWS の AssumeRole に相当する。SA キー JSON を発行する代わりに、ユーザーが SA に成り代わる権限だけを保持する運用に使う。 |
| ADC（Application Default Credentials） | ローカルや CI からアプリケーションコード／CLI が GCP API を叩く際に自動で参照される認証情報で、gcloud auth application-default login を実行することでユーザー資格情報として取得できる。 |
| GCS（Google Cloud Storage） | オブジェクトストレージサービスで、AWS でいえば S3 に相当する。Terraform の state ファイル置き場としても標準的に使われる。 |
| Cloud Build | コンテナイメージのビルドや CI を担うマネージドサービスで、AWS でいえば CodeBuild に相当する。Step a では Terraform 操作で必要になる API の前提として有効化のみ行う。 |

## やったこと

### T1. WSL2 ローカル環境のセットアップ

* **目的**: WSL2 のシェルから gcloud、terraform、docker のいずれもが起動して使える状態を作り、以降のステップで CLI 中心の作業を回せる実行環境を確保する。
* **操作**: 本プロジェクトでは、姉妹学習プロジェクト ai-purrfect-locket で構築済みの WSL2 環境をそのまま再利用するため、各 CLI の新規インストールは行わずバージョンと認証状態の確認のみで完了させた。確認は GCP / Terraform / Docker の 3 領域に分けて実施した。

    **gcloud CLI**: ユーザー個人 Gmail でのログイン状態と ADC が有効であることをまず確認した。

    * (AI) ユーザーは Google Cloud SDK 568.0.0 がインストール済みの WSL2 シェルで gcloud auth list を実行し、個人 Gmail アカウントがアクティブなことを確認した。
    * (AI) gcloud auth application-default print-access-token がアクセストークンを返却することを確認し、ADC が既に有効であることを確かめた。なお ADC の quota project は次のタスク T2 で本プロジェクトに切り替える。

    **Terraform CLI**: tfenv 経由でインストール済みのバイナリのバージョンが本ステップの要件である 1.6 以上を満たすことを確認した。

    * (AI) terraform -version が Terraform v1.15.3 を返すことを確認し、本ステップの要件を満たしていることを確かめた。

    **Docker**: Docker Desktop の WSL2 統合経由で WSL から docker コマンドが叩ける状態であることを、軽量サンプルの実行で確認した。

    ```shell
    docker --version
    docker run --rm hello-world
    ```

* **結果**:

    * gcloud --version の出力で Google Cloud SDK 568.0.0 が確認でき、これは本ステップで利用する gcloud projects / iam / services / storage 等のサブコマンドが揃っていることを示す。
    * terraform -version の出力で Terraform v1.15.3 が確認でき、本ステップ受け入れ基準の「1.6 以上」を満たすことを示す。
    * docker run --rm hello-world が Hello from Docker! メッセージを出して終了したことから、WSL2 とコンテナランタイムの疎通が取れていることを示す。
* **補足**:

    * **本ステップでは新規インストールを行わなかった理由**: 姉妹学習プロジェクト ai-purrfect-locket で gcloud、tfenv、Docker Desktop の WSL2 統合をすでに整備済みであり、本プロジェクトでもそのまま再利用できると判断した。新規ホストで作業を始める場合は、Google Cloud SDK の apt リポジトリ追加、tfenv のクローンと PATH 設定、Docker Desktop の WSL2 統合 ON を最初に実施する必要がある。

### T2. GCP プロジェクト作成と請求アカウント紐付け

* **目的**: 本学習プロジェクト専用の GCP プロジェクトを新規作成し、姉妹プロジェクトと同じ請求アカウントに紐付けて、以降のステップで課金を伴う API を呼べる状態を作る。コードネームと GCP プロジェクト ID を分離する判断もここで確定させた。
* **操作**: 請求アカウントの確認、プロジェクト作成、デフォルト設定、請求アカウント紐付け、ADC quota project 切替の順で実施した。プロジェクト ID は当初コードネームそのままの alerts-automation で作成しようとしたが世界一意衝突で失敗したため、suffix を付けた alerts-automation-001 を採用した。

    **請求アカウントの確認**: 姉妹プロジェクトと共有する請求アカウントが OPEN 状態であることを確認した。

    * (AI) gcloud beta billing accounts list を実行し、対象の請求アカウントが OPEN 状態で利用可能であることを確認した。請求アカウント ID は末尾 4 桁が 1D83、通貨は JPY である。

    **プロジェクト作成**: コードネーム alerts-automation はそのまま使えなかったため、本プロジェクト用の suffix 001 を付けた ID で作成した。

    ```shell
    PROJECT_ID="alerts-automation-001"
    gcloud projects create "$PROJECT_ID" --name="alerts-automation"
    ```

    **デフォルト設定**: 以降のコマンドでプロジェクト ID を毎回指定しなくて済むよう、gcloud config に既定値を設定した。

    ```shell
    gcloud config set project alerts-automation-001
    gcloud config set compute/region asia-northeast1
    ```

    **請求アカウント紐付け**: 課金可能な状態にした。

    ```shell
    gcloud beta billing projects link alerts-automation-001 \
      --billing-account "$BILLING_ACCOUNT_ID"
    ```

    **ADC quota project 切替**: T1 で確認した既存 ADC の quota project を本プロジェクトに切り替えて、ADC 経由の API 呼び出しが本プロジェクトに対して課金集計される構成にした。

    ```shell
    gcloud auth application-default set-quota-project alerts-automation-001
    ```

* **結果**:

    * gcloud projects describe alerts-automation-001 の出力で lifecycleState が ACTIVE、projectNumber が 774875759545、createTime が 2026-05-27 であることが確認でき、これはプロジェクトが正常に作成済みで以降の API 呼び出し対象として利用可能であることを示す。
    * gcloud config list の出力で project が alerts-automation-001、compute/region が asia-northeast1 であることが確認でき、これは以降のコマンドでプロジェクトとリージョンが既定値として参照される状態であることを示す。
    * gcloud beta billing projects describe alerts-automation-001 の出力で billingEnabled が true、billingAccountName が請求アカウント末尾 4 桁 1D83 のものであることが確認でき、これは課金を伴う API を呼べる前提が整ったことを示す。
* **補足**:

    * **GCP プロジェクト ID の世界一意衝突**: 当初は GCP プロジェクト ID をコードネームと一致させて alerts-automation で作成しようとしたが、Project creation failed のエラーで弾かれた。原因は GCP のプロジェクト ID がグローバル空間で世界一意であり、一般語の ID は他者にすでに取られている可能性が高いという仕様にある。対処として、コードネーム alerts-automation を維持しつつ GCP プロジェクト ID 側に suffix 001 を付けて alerts-automation-001 とすることで衝突を回避した。教訓として、学習プロジェクトで一般語の ID を採番する場合は最初から suffix を付けるか、コードネームを造語にする方針を取るほうが安全である。
    * **compute/region 設定時の validation 警告**: compute API は本ステップでは有効化していないため、gcloud config set compute/region asia-northeast1 の実行時に region validation がスキップされた旨の警告が出る。本ステップで compute は利用しないため警告は無視してよく、validation は API 有効化後に自動で行われるようになる。

### T3. 予算アラートの設定

* **目的**: 学習プロジェクトの 0 円運用を維持するため、誤課金を 1 円単位で早期に検知できる予算アラートを設置する。¥1 と ¥500 の二段構えで、即時検知と段階的しきい値を両立させる方針を採った。
* **操作**: Billing Budgets API を CLI から最初から叩く構成は煩雑なため、初回設定はコンソールから実施し、その後 CLI で内容を再確認する流れにした。請求アカウント通貨が JPY であることを事前に確認した上で、予算金額の単位を円で指定している。

    **コンソール設定**: お支払い → 予算とアラートの画面から 2 本の予算を作成した。

    * (手動) 請求アカウント末尾 4 桁 1D83 の予算管理画面で「予算を作成」を開き、スコープをプロジェクト alerts-automation-001 のみに絞った上で、予算 1 として「alerts-automation-001 early-warning ¥1」を作成した。通貨 JPY、units 1、しきい値は 100% のみ。
    * (手動) 同画面で予算 2 として「alerts-automation-001 monthly ¥500」を作成した。通貨 JPY、units 500、しきい値は 50% / 90% / 100% の三段。
    * (手動) 通知設定は両予算ともデフォルト IAM 受信者を維持する設定とした。これにより請求管理者と請求ユーザー、すなわち個人 Gmail アドレスにメール通知が届く構成になる。

    **CLI 確認**: 上記設定が API 経由で見たときに意図通りに反映されているかを確認した。

    ```shell
    gcloud beta billing budgets list \
      --billing-account "$BILLING_ACCOUNT_ID"
    ```

* **結果**:

    * gcloud beta billing budgets list の出力で 2 件の予算がそれぞれ currencyCode が JPY、units が 1 と 500、thresholdRules が 1.0 のみと 0.5 / 0.9 / 1.0、スコープが projects/774875759545 限定であることが確認でき、これは画面で設定した内容がそのまま API レベルで反映されていることを示す。
    * 各予算の通知設定で disableDefaultIamRecipients が未設定であることが確認でき、これは請求管理者と請求ユーザーへのデフォルトメール通知が ON の状態であることを示す。
* **補足**:

    * **¥1 予算に 50% / 90% を設定しなかった理由**: ¥1 は 0 円ベースで毎月即座に発火する想定であり、50% / 90% を設定すると毎月複数通のメールが届くだけで情報量が増えない。段階的なしきい値による「使い始めた感覚」は ¥500 予算側で担保し、¥1 予算は最終的な ON / OFF シグナルとして 100% のみに集約した。
    * **自動停止 Function を採用しなかった理由**: 予算超過時に Cloud Billing を自動切断する Cloud Function（プロジェクトコンセプト上の D2 安全弁）は本ステップでは採用しなかった。理由は、自動停止 Function 自体のデバッグ手間と誤発火による学習中断リスクが、学習スコープに対して過剰になるためである。0 円運用は「課金発生サービスを使わない運用ルール」と、本タスクで設定した予算アラートメールでの早期検知で担保する方針に倒した。D2 は学習プロジェクト全体完了後のユーザー宿題としてプロジェクト憲章に明文化している。

### T4. 必要 API の一括有効化

* **目的**: 本ステップで使う最小セット 6 API に加え、Step b 以降で確実に使う API を前倒しで有効化することで、後続セッションで「タスク途中で API 有効化を挟む」手戻りを減らす。
* **操作**: 最小セットと前倒し分を 2 回に分けて gcloud services enable に投入した。投入対象は受け入れ基準 A3 に列挙された必須 6 API と、本プロジェクトコンセプトで採用が確定している監視・通知系のサービスに対応する API である。

    **最小セット 6 API**: 本ステップの受け入れ基準を満たすために必須の API を一括有効化した。

    ```shell
    gcloud services enable \
      serviceusage.googleapis.com \
      cloudresourcemanager.googleapis.com \
      iam.googleapis.com \
      iamcredentials.googleapis.com \
      storage.googleapis.com \
      cloudbuild.googleapis.com
    ```

    **前倒し 6 API**: Step b 以降で必要になる監視・通知・実行系の API と、T3 で作成した予算の API 確認に必要な billingbudgets API を併せて有効化した。

    ```shell
    gcloud services enable \
      monitoring.googleapis.com \
      logging.googleapis.com \
      pubsub.googleapis.com \
      run.googleapis.com \
      secretmanager.googleapis.com \
      billingbudgets.googleapis.com
    ```

* **結果**:

    * gcloud services list --enabled の出力で、上記 12 API がいずれも ENABLED 状態であることが確認でき、これは受け入れ基準 A3 の最小セット 6 API が揃い、加えて Step b 以降の前倒し分も準備が完了していることを示す。出力にはこのほか bigquery / artifactregistry / datastore など GCP デフォルトで自動有効化される API も含まれ、合計で 32 API が ENABLED と表示された。
* **補足**: 用途整理は次のサブ見出しの表に独立して置く。リスト内に表を直接ネストすると Confluence の markdown 取り込み時に表が落ちる事故があるため、H4 配下に分離する書式とした。

#### 有効化した API の用途

| API | 用途 |
| --- | --- |
| serviceusage.googleapis.com | 他の GCP API の有効化・確認操作そのものを支えるメタ API。本ステップの services enable / list を行うために必要。 |
| cloudresourcemanager.googleapis.com | プロジェクト・組織・フォルダのメタ操作。projects describe や IAM ポリシー取得の基盤として使う。 |
| iam.googleapis.com | サービスアカウント、ロール、IAM ポリシーの管理。T5 の terraform-runner SA 作成に必要。 |
| iamcredentials.googleapis.com | impersonation 用のアクセストークン発行。T5 の SA トークン発行と T6 の Terraform からの impersonation 利用に必要。 |
| storage.googleapis.com | GCS のバケットとオブジェクトの操作。T6 の Terraform state バケットの作成に必要。 |
| cloudbuild.googleapis.com | Cloud Build。Step b 以降の Cloud Run デプロイで利用するため前倒しで有効化。 |
| monitoring.googleapis.com | Cloud Monitoring のアラートポリシーと通知チャネル。Step b 以降のアラート発火元として利用。 |
| logging.googleapis.com | Cloud Logging。Step b 以降のログベースアラートと AI エージェントの実行ログ収集に利用。 |
| pubsub.googleapis.com | Pub/Sub。Step b 以降でアラート通知チャネルとエージェント起動の経路に利用。 |
| run.googleapis.com | Cloud Run。Step b 以降で AI エージェント本体の実行環境として利用。 |
| secretmanager.googleapis.com | Secret Manager。Slack Webhook URL や AI モデル API トークンの格納先として Step b 以降で利用。 |
| billingbudgets.googleapis.com | Billing Budgets API。T3 で作成した予算を CLI で再確認するために必要。 |

### T5. Terraform 実行用 SA の作成と impersonation 設定

* **目的**: Terraform の実行を SA impersonation で行う構成を整え、SA キー JSON を発行しない運用方針を最初から守れるようにする。ユーザーが SA に成り代わる権限だけを持ち、Terraform はその SA として API を呼ぶ形にする。
* **操作**: SA 作成、プロジェクトレベルのロール付与、ユーザーへの impersonation 権限付与、impersonation 動作確認の順で実施した。SA 作成直後の IAM 伝播遅延に起因する罠を 1 件踏んだため、リトライ前提のフローを残している。

    **SA 作成**: terraform-runner という名前で本プロジェクト専用の SA を作成した。

    ```shell
    gcloud iam service-accounts create terraform-runner \
      --description="Terraform execution SA for alerts-automation" \
      --display-name="terraform-runner"
    ```

    作成後の SA メールアドレスは terraform-runner@alerts-automation-001.iam.gserviceaccount.com となる。

    **プロジェクトレベルでロール付与**: 学習用途のため最初から狭く絞らず、editor / iam.securityAdmin / storage.admin の 3 ロールで広めに開始した。最小権限化は Step b 以降で実利用しながら段階的に絞る方針である。

    ```shell
    for ROLE in roles/editor roles/iam.securityAdmin roles/storage.admin; do
      gcloud projects add-iam-policy-binding alerts-automation-001 \
        --member="serviceAccount:terraform-runner@alerts-automation-001.iam.gserviceaccount.com" \
        --role="$ROLE" --condition=None
    done
    ```

    **ユーザーへの impersonation 権限付与**: SA リソースの IAM ポリシーに、個人 Gmail ユーザーが SA トークンを発行できる権限を追加した。

    ```shell
    gcloud iam service-accounts add-iam-policy-binding \
      terraform-runner@alerts-automation-001.iam.gserviceaccount.com \
      --member="user:$USER_EMAIL" \
      --role="roles/iam.serviceAccountTokenCreator"
    ```

    **impersonation 動作確認**: gcloud のグローバルフラグ impersonate-service-account 経由で API を 1 本叩き、SA として動作することを確認した。

    ```shell
    gcloud projects describe alerts-automation-001 \
      --impersonate-service-account=terraform-runner@alerts-automation-001.iam.gserviceaccount.com
    ```

* **結果**:

    * gcloud iam service-accounts list の出力で terraform-runner@alerts-automation-001.iam.gserviceaccount.com の 1 件が確認でき、これは Terraform 実行用 SA が想定通りの名前で作成済みであることを示す。
    * gcloud projects get-iam-policy alerts-automation-001 のフィルタ出力で editor / iam.securityAdmin / storage.admin の 3 ロールが上記 SA に紐付いていることが確認でき、これは Terraform から本プロジェクト内の操作と State バケット操作の両方が SA 経由で実施できる状態であることを示す。
    * gcloud iam service-accounts get-iam-policy の出力でユーザー個人 Google アカウントに iam.serviceAccountTokenCreator が付与されていることが確認でき、これはユーザーが SA に成り代わって API を呼び出せる前提が整ったことを示す。
    * impersonate フラグ付きの gcloud projects describe が成功し、createTime や projectNumber 等がレスポンスで返ってきたことから、impersonation 経路で実際にプロジェクト情報を読み取れることを確認した。
* **補足**:

    * **SA キー JSON を発行しなかった理由**: SA キー JSON はファイルが盗難・誤コミットされると即座に SA の全権限を奪われる構造になっており、運用上の事故リスクが大きい。本プロジェクトでは個人学習スコープであっても「セキュリティの型を最初から正しく身につける」狙いで impersonation を採用し、プロジェクトのルール文書と本ステップの仕様書に「SA キーの USER_MANAGED 発行禁止」を明文化している。
    * **3 ロールを広めから開始した理由**: editor は IAM 系を含まないため iam.securityAdmin を別途付与し、Terraform state 用 GCS バケットを操作するため storage.admin を別途付与する構成にした。本ステップの仕様書で「学習用に広めから始め、後で絞る」を承認済であり、最小権限化は Step b 以降で具体的に必要となる API が見えてから実施する。
    * **SA 作成直後のロール付与でリトライが必要だった**: gcloud iam service-accounts create の直後に for ループで 3 ロールを付与しようとしたところ、先頭の editor だけが Service account does not exist のエラーで失敗した。原因は SA 作成から IAM ポリシーバインディング側に SA の存在が見えるようになるまでに数秒の伝播遅延があり、ループの先頭ロールがその窓に当たったことにある。後続 2 ロールはループ進行中に数秒経過したため成功した。対処として失敗した editor のみ単発で再投入し、1 回のリトライで全 3 ロール付与を完了させた。教訓として、SA 作成直後にロール付与を連続実行する場合は sleep 10 を挟むか、失敗時リトライ付きの投入にし、最後に get-iam-policy で実付与結果を必ず後検証するのが安全である。

### T6. Terraform State 用 GCS バケットと bootstrap 構成

* **目的**: Terraform の state を GCS バケットで永続化し、SA impersonation 経由で Terraform を実行できる足場を作る。Terraform で Terraform の state バケット自体を管理することはできない（鶏卵問題）ため、本ステップではバケットと bootstrap 構成までを gcloud で手動作成する。
* **操作**: バケット作成、バージョニング有効化、SA への objectAdmin 付与、bootstrap 用 Terraform ファイルの作成、terraform init の順で実施した。バケット名は世界一意制約があるため、プロジェクト ID と同じ suffix を持つ命名にしている。

    **GCS バケット作成**: asia-northeast1、UBLA 有効、バージョニング有効の構成で作成した。

    ```shell
    gcloud storage buckets create gs://tfstate-alerts-automation-001 \
      --project=alerts-automation-001 \
      --location=asia-northeast1 \
      --uniform-bucket-level-access
    gcloud storage buckets update gs://tfstate-alerts-automation-001 \
      --versioning
    ```

    **SA にバケットアクセス権付与**: terraform-runner SA が state ファイルを read / write できるよう、バケット IAM に storage.objectAdmin を付与した。

    ```shell
    gcloud storage buckets add-iam-policy-binding gs://tfstate-alerts-automation-001 \
      --member="serviceAccount:terraform-runner@alerts-automation-001.iam.gserviceaccount.com" \
      --role=roles/storage.objectAdmin
    ```

    **bootstrap 構成ファイル作成**: Terraform のバージョン要件、google provider、GCS backend、SA impersonation 設定を 1 ファイルにまとめた。

    ```hcl
    terraform {
      required_version = ">= 1.6"
      required_providers {
        google = {
          source  = "hashicorp/google"
          version = "~> 5.0"
        }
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

    **terraform init**: 上記ファイルがあるディレクトリで初期化を実行し、GCS backend と google provider のインストールが成功することを確認した。

    ```shell
    cd terraform/bootstrap
    terraform init
    ```

* **結果**:

    * gcloud storage buckets describe の出力で location が ASIA-NORTHEAST1、uniform_bucket_level_access が true、versioning_enabled が true、public_access_prevention が inherited、default_storage_class が STANDARD であることが確認でき、これは Terraform state を保存する前提として求められるアクセス制御とバージョン保護が揃っていることを示す。
    * バケット IAM ポリシーに terraform-runner SA の storage.objectAdmin バインディングが確認でき、これは Terraform 実行時に SA 経由で state ファイルを読み書きできる前提が整ったことを示す。
    * terraform init が Terraform has been successfully initialized! で終わり、google provider v5.45.2 のインストールと GCS backend 設定が完了したことを確認した。これは以降のステップで本ディレクトリから terraform plan / apply を回せる土台ができたことを示す。
* **補足**:

    * **asia-northeast1 が GCS 無料枠の対象外な点**: GCS の Always Free 枠は US マルチリージョン構成にしか適用されず、asia-northeast1 は対象外である。本プロジェクトは姉妹プロジェクトと揃えてレイテンシと一貫性のために asia-northeast1 統一の方針を取り、tfstate バケットの月額数円は許容する判断とした。state ファイル自体は数 KB レンジのため実害はなく、予算 ¥1 アラートで誤運用は検知できる。
    * **本ステップでは plan / apply を実施しない方針**: bootstrap 用の Terraform 構成には backend と provider のみを書き、リソース定義は含めていない。Step a の完了条件は terraform init が成功し空 state が GCS に書き込まれるところまでとし、実際の plan / apply は Step b 以降で具体的なリソース定義を加えた段階で初めて実施する。

### T7. アラート自動化スコープ概要メモの確定

* **目的**: 監視対象範囲、通知先と自動化レベル、AI エージェント方式、コスト上限の方針という 4 項目をプロジェクト憲章として確定し、Step b 以降の各仕様がそこから逸脱しないための基準を作る。
* **操作**: 本プロジェクトのコンセプトをプロジェクト憲章としてリポジトリに新規追加し、4 項目を埋めた上で、各項目に「採用した選択肢」と「却下した選択肢の理由」を地の文で残した。

    * (AI) プロジェクト憲章ファイルを新規作成し、§1 監視対象リソースの範囲、§2 通知先と自動化レベル、§3 AI エージェント方式、§4 コスト上限の方針の 4 セクションを埋めた。§4 はさらに採用する安全弁の一覧表、将来検討、学習完了後の宿題、暴走検知時の手動停止手順に分けて記述した。

* **結果**:

    * プロジェクト憲章ファイルがリポジトリに存在し、本ステップで確定すべき 4 項目が網羅されていることを確認した。これは Step b 以降の設計判断が本ファイルを根拠として参照できる状態であることを示す。
* **補足**:

    * **監視対象を自プロジェクト内に限定した理由**: 姉妹プロジェクト ai-purrfect-locket-001 など他プロジェクトのリソースをまたいで監視する構成も考えられるが、クロスプロジェクトの IAM 構成が複雑化して学習の見通しを損なうため、対象は alerts-automation-001 内のリソースのみに絞った。実監視ターゲットを既存リソースに貼るか学習用ダミーリソースを新たに立てるかは、Step b の仕様で詰める。
    * **自動化レベルを L1（読み取り + Slack 通知のみ）に固定した理由**: 当初コンセプトには Jira 自動起票や Confluence 自動更新まで含めていたが、外部書き込み権限を最小化する方針を優先し、エージェントが扱う外部書き込みは Slack post のみに絞った。Jira / Confluence の API トークンはエージェントに渡さない設計とすることで、無限ループによる起票暴走や誤投稿リスクを構造的に遮断する。
    * **AI エージェント方式は Gemini API を採用し Vertex AI Agent Builder を不採用とした理由**: Agent Builder はマネージドエージェントの利便性が高いが、無料枠外の課金リスクと、AI 主導実装の試行という本プロジェクトの目的（プロンプト設計とループ防止を自分で設計する）に対して抽象度が高すぎる。Gemini API なら GCP ネイティブで SA 認証完結、Flash 系既定で無料枠も大きいため当面の傾きとして採用した。Claude API との比較検討は Step c 以降に回す。
    * **採用する安全弁を 8 個に絞った理由**: コスト爆発リスクが題材として固有に高いため多層化が必要だが、学習スコープでは実装と運用が現実的な範囲に収める必要がある。Cloud Run の min-instances=0 と max-instances=1、リクエストタイムアウト 60 秒、Pub/Sub の Dead Letter Queue と max-delivery-attempts、1 アラート 1 起動の冪等性キー、エージェント SA 自身の操作の監視除外、Gemini Flash 既定と max_output_tokens 制限、予算アラート継続の 8 個を採用し、レート制限（B3）と自動停止 Function（D2）はそれぞれ将来検討と学習完了後の宿題として明確に切り分けた。

## 補足メモ・ハマりポイント

本ステップではユーザー操作起因のハマりは特になし。
