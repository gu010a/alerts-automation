# Step a: 前提条件・環境準備 — Confluence 記事執筆素材（doc-brief）

> このファイルは Step a の Confluence 記事仕上げ・投稿時に Claude Code が参照する **執筆素材**。§5 ハイライト欄に会話メモリから明文化した気付き（代替案・却下理由・ユーザーのこだわり・設計判断の裏側）が集約されている。
>
> 2026-05-27 に役割分担方針を変更（antigravity 廃止 → Claude Code 一本化）したため、当初の「ドキュメント担当 CLI への引き継ぎ指示書」という位置付けは廃止。記事投稿完了後、本ファイルは削除する。
>
> ⚠ 本ファイルには **Slack Webhook URL / Atlassian API トークン / SA JSON 等の秘匿値を貼らない**。Secret Manager リソース名 / Secret ID のみ参照可。本 Step ではいずれの秘匿値もまだ登場しない（Step b 以降）。

## 1. このステップの一行サマリ

Step a — 個人 Gmail で GCP プロジェクト `alerts-automation-001` を作成し、予算アラート（¥1 / ¥500）・必要 API 有効化・Terraform 実行 SA（impersonation）・State 用 GCS バケット（`tfstate-alerts-automation-001`）・bootstrap `terraform init` 成功までを完了。アラート自動化スコープ概要メモ（`docs/project-concept.md`）も確定。

## 2. 読むべきファイル（このディレクトリを基点とした相対パス）

- 必須:
  - `spec.md` — 受け入れ基準 A1〜A11 と固定された決定事項
  - `tasks.md` — T0〜T8 の手順 + 実行記録 + 受け入れ基準充足チェック（A1〜A10 は前セッションで `[x]` 済、A11 は記事投稿後に `[x]` 化）+ メモ・ハマりポイント記録欄
  - `confluence-draft.md` — 竹テンプレ準拠の骨格（用語表、T1〜T7 の 4 要素コメント、補足メモ欄）まで整備済。各タスクの「目的 / 操作 / 結果 / 補足」の実コンテンツは記事仕上げセッションで `tasks.md` の実行記録 + 本ファイル §5 ハイライトを参照しながら埋める
  - [/docs/plans/README.md](../../README.md) の「Confluence 記事フォーマット規約（竹テンプレート）」セクション（書式の最終根拠。括弧補足禁止 / 英字羅列の文章化 / 結果・補足の分割規則 / 操作グルーピング規則を厳守）
  - [/CLAUDE.md](../../../../CLAUDE.md) — プロジェクト固有ルール（個人 Gmail 隔離 / SA キー禁止 / シークレット非掲載）
  - [/home/hara/.claude/anti-patterns.md](/home/hara/.claude/anti-patterns.md) の A1（WAF 対策・分割投入・インライン backtick トレードオフ）と A2（投稿前 5 項目チェックリスト）— Confluence 投稿着手前に必ず参照
- 任意（参照すると質が上がる）:
  - [/docs/project-concept.md](../../../project-concept.md) — T7 で確定したスコープ憲章。記事 T7 セクションで「何を確定したか」を地の文化するときに参照
  - [/terraform/bootstrap/main.tf](../../../../terraform/bootstrap/main.tf) — T6 で作成した bootstrap 構成。HCL コードブロックで本文に貼り込む際の正本
  - 姉妹プロジェクト ai-purrfect-locket の Step a 記事（社内 Confluence）— 竹テンプレート準拠の先行事例。auto-memory `[[project_gcp_account]]` 経由で辿れる
  - [/home/hara/.claude/anti-patterns.md](/home/hara/.claude/anti-patterns.md) の G 系（GCP/gcloud）— 本 Step で踏んだ罠（T2-2 世界一意衝突 / T5-3 SA 作成直後の IAM 伝播遅延）の隣接知見

## 3. 書くべきページ

| 項目 | 値 |
|---|---|
| タイトル | `Step a: 前提条件・環境準備` |
| 親ページ | **本 Step で新規作成する「alerts-automation 学習プロジェクト」**（仮称）。親ページが社内 Confluence スペースのどの位置に入るか（姉妹 ai-purrfect-locket と同じ親配下か、新規兄弟ノードか）は記事仕上げセッションの冒頭でユーザーに確認してから決める |
| contentFormat | `markdown`（HTML / ADF は使わない） |
| 言語 | 日本語 |

## 4. 記事の構成（竹テンプレート準拠）

[/docs/plans/README.md](../../README.md) の「必須セクション」を上から順に踏襲する。`confluence-draft.md` に既に骨格があるので、それを上書きする形で埋める。

1. `## このステップの目的` — 既に 6 個の `*` 箇条書きで完結済
2. 操作ラベル callout — 既に挿入済
3. `## 用語` — 既に 5 行（SA / impersonation / ADC / GCS / Cloud Build）。Step b 以降の用語（Cloud Monitoring / Pub/Sub / Secret Manager 等）は載せない方針で既に整理済
4. `## やったこと` — `### T1.` 〜 `### T7.` の骨格コメントあり。各タスクの本文を `tasks.md` の実行記録 + 本 doc-brief の §5 ハイライトを使って埋める
5. 修正履歴は各タスクの `**補足**` 内に統合し、独立 H2 の「後追い」セクションは作らない
6. `## 補足メモ・ハマりポイント` — `tasks.md` 末尾「メモ・ハマりポイント記録欄」から **ユーザー操作起因のみ** 転記する。本 Step では `tasks.md` に 2 件記録あるが、いずれも `(AI)` 側の事象なので **記事には載せない**。代わりに「本ステップではユーザー操作起因のハマりは特になし。」と 1 行明記（既に `confluence-draft.md` に記載済）

### 4.1. 記事に書かないこと（実装側からの明示）

- `gu010a@gmail.com` という具体的なメールアドレス文字列は記事本文に出さない。**「個人 Gmail アカウント」** と地の文で表現する（記事を社内 Confluence に置く際の個人情報配慮）
- `<COMPANY_EMAIL>`（Claude Code 上の主アドレス）は記事に一切出さない
- 請求アカウント ID `<BILLING_ACCOUNT_ID>` のフル文字列は記事に出さない。**末尾 4 桁 `1D83`** を「請求アカウント末尾 `1D83`」のように表記
- 姉妹プロジェクト ai-purrfect-locket の名前は記事に出してよい（同一ユーザーが学習目的で並行運用していることは公開可）。具体的な内部リソース名や予算金額の比較等もユーザーが読み返すために残してよい

## 5. ハイライト欄（会話メモリにしか無かった気付き）

> `/clear` 前のチェック（S-3）として、tasks.md / spec.md に書ききれなかった判断ニュアンスをここに明文化する。

### 5.1. 代替案・却下理由

- **GCP プロジェクト ID**: 本来 `alerts-automation`（接尾辞なし）を希望したが世界一意衝突で失敗。`alerts-automation-001` を採用。**理由**: 学習プロジェクトで一般語の ID は他者既得である可能性が高い。コードネームを造語にする（姉妹 `ai-purrfect-locket` 方式）か接尾辞を付けるかの 2 択で、コードネーム継続性を優先して `-001` 採用。本ハマりは anti-patterns G3 に記録済
- **認証方式**: SA キー JSON 発行 vs impersonation の 2 択で **impersonation 採用**。**理由**: SA キーは盗難・誤コミットリスクが大きい。個人学習プロジェクトでもセキュリティの型を最初から正しく身につける狙い。spec.md / CLAUDE.md で「SA キー（USER_MANAGED）発行禁止」と明文化済
- **予算アラート自動停止**: 予算超過時に自動で Cloud Billing を切断する Cloud Function（D2 安全弁）は **採用せず**、課金発生サービスを使わない運用ルールで担保。**理由**: D2 は実装コスト + 誤発火リスクがあり、学習プロジェクト規模では過剰。`docs/project-concept.md` §4 に「学習プロジェクト完了後にユーザー指示で実施」と明記
- **AI エージェント方式**: Vertex AI Agent Builder（マネージドエージェント）は **不採用**、当面 **Gemini API（Flash 系既定）+ 将来 Claude API 比較検討**。**理由**: Agent Builder は無料枠外の課金リスクがあり、AI 主導実装の試行という本プロジェクトの目的（プロンプト設計・ループ防止を自分で設計する）と合わない
- **Jira / Confluence 自動起票**: 初期コンセプトに含まれていたが **L1: 読み取り + Slack 通知のみ** に絞り、自動起票はスコープ外。**理由**: 外部書き込み権限を最小化する方針（無限ループ防止 / 誤投稿リスク低減）。`docs/project-concept.md` §2 で明示
- **¥1 予算の閾値設定**: `0.5` / `0.9` を付けず `1.0` のみ。**理由**: 0 円ベースで毎月即発火するため、50% / 90% 通知は情報量がゼロ。`¥500` 予算で段階的通知（0.5 / 0.9 / 1.0）を担保

### 5.2. ユーザーがこだわった点

- **個人 Gmail 完全隔離**: 会社アカウント・会社ドメインのリソースに一切触れない構成（auto-memory `[[project_gcp_account]]` 参照）。GCP ログインは `gu010a@gmail.com`、Claude Code 上の主アドレス `<COMPANY_EMAIL>` は GCP 操作に使わない。記事では具体的なメアド文字列を出さず「個人 Gmail」と地の文化する
- **0 円運用**: 無料枠を厳密に守る方針。課金発生サービス（Cloud SQL / 静的 IP / Cloud NAT 等）は使わない、Cloud Run min-instances=0、Pub/Sub 滞留回避、Cloud Logging 取り込み量制御
- **8 個の安全弁採用 (A1/A2/A3/B1/B2/C1/C2/D1)**: T7 の `docs/project-concept.md` §4 で確定。B3（Cloud Run 同時実行数上限）は将来検討、D2（自動停止 Function）は学習完了後の宿題
- **仕様駆動開発 × AI 主導実装の試行**: spec.md → tasks.md → 実装 → 6 観点検証 → Confluence 記事化 のサイクルを姉妹 ai-purrfect-locket からそのまま移植。記事の竹テンプレートも姉妹で確立した規約を逸脱しない

### 5.3. 設計判断の裏側（spec.md / tasks.md に書ききれなかったニュアンス）

- **`asia-northeast1` は GCS 無料枠対象外**: GCS の Always Free は US マルチリージョン（us-east1/us-west1/us-central1）のみ。本プロジェクトは asia-northeast1 統一を優先（レイテンシ / 一貫性）し、tfstate バケットの月額数円は許容。記事 T6 補足で「無料枠対象外だが学習規模では実害なし」と地の文化する
- **3 ロール（editor / iam.securityAdmin / storage.admin）は広めから開始**: spec.md で「学習用に広めから始める、後で絞る」を承認済。`editor` は IAM 系を含まないため `iam.securityAdmin` を別途付与、State バケット操作のため `storage.admin` を別途付与する構成。記事 T5 補足で「最小権限化は Step b 以降の宿題」と明記する
- **SA 作成直後の IAM 伝播遅延**: T5-3 で `roles/editor` 付与が `does not exist` で失敗 → 数秒置いて成功。anti-patterns G3 に追記済。記事 T5 補足で「SA 作成 → ロール付与にも IAM 伝播ラグがあり、リトライ前提で投入する」と地の文化
- **`bootstrap/main.tf` で plan/apply は実施しない**: Step a では `terraform init` までを成功条件とし、空 tfstate が GCS に作成されることだけ確認。実 plan/apply は Step b 以降。記事 T6 補足で明示
- **予算アラート通知先**: `disableDefaultIamRecipients` 未設定 = 請求管理者・請求ユーザー（= `gu010a@gmail.com`）にデフォルト送信。記事では「個人 Gmail アドレスにメール通知が届く構成」と地の文化、具体メアドは出さない

### 5.4. 次 Step（Step b 以降）への申し送り

- **採番済の確定値**（Step b 以降で使用）:
  - GCP プロジェクト ID: `alerts-automation-001` / projectNumber: `774875759545`
  - 既定リージョン: `asia-northeast1`
  - Terraform 実行 SA: `terraform-runner@alerts-automation-001.iam.gserviceaccount.com`
  - State バケット: `tfstate-alerts-automation-001`（prefix=`bootstrap` で Step a 用、Step b 以降は別 prefix を切る）
  - 請求アカウント末尾 4 桁: `1D83`
- **D2 安全弁（自動停止 Function）**: 学習プロジェクト全体完了後にユーザー指示があれば実施。Step b 以降では実装しない
- **Step b スコープ**: 未確定（`docs/plans/README.md` のステップ一覧表で TBD）。Step a 完了報告後にユーザーと別セッションで決める
- **記事化フロー検証**: 当初は「Claude Code（実装）→ antigravity（Confluence）」の 2 CLI 分担を試行したが、antigravity の使用容量制約により 2026-05-27 に Claude Code 一本化に変更。Step b 以降は `confluence-draft.md` を仕上げて投稿まで Claude Code で完結させる。doc-brief.md 自体は Step a で「会話メモリにしか無い気付きの明文化」用途として価値があったが、Step b 以降では作成しない（執筆素材は `confluence-draft.md` の各タスク補足コメントに直接書く運用に統合）

## 6. 注意事項（本 Step 固有の禁則・配慮）

- **秘匿値の取り扱い**: 本 Step では Secret Manager にまだ何も格納していない（Step b 以降）。記事には Slack Webhook URL / Atlassian API トークン / SA JSON 等が一切出ない想定
- **個人 Gmail / 会社アカウントの境界**:
  - `gu010a@gmail.com` / `<COMPANY_EMAIL>` の具体メアド文字列は記事本文に出さない（§4.1 参照）
  - 請求アカウント ID フル文字列も出さない（末尾 4 桁のみ）
  - 会社ドメイン `smile-meister.jp` は記事のどこにも出ない構成
- **コマンド出力の整形**: `gcloud projects describe` / `services list --enabled` 等の生出力をそのまま貼ると個人情報・課金 ID が漏れる可能性。`format="value(...)"` で必要列だけ抽出する形で記事のコードブロックに残す（`tasks.md` 実行記録も同じ方針）
- **修正履歴**: 本 Step では現時点で `v0.0.1` 相当（投稿後の修正が発生していない）。竹テンプレ規約「修正履歴は補足内に統合」を厳守し、独立 H2 の「後追い」セクションは作らない

## 7. 投稿運用

[/docs/plans/README.md](../../README.md) の「投稿運用フロー」（1〜6 番）に従う。本 Step は親ページごと新規作成するので、フロー 0 として「親ページ作成」を先頭に追加する想定。

1. Confluence スペースの位置をユーザーに確認（姉妹 ai-purrfect-locket と同じ親配下か新規兄弟か） → 親ページ「alerts-automation 学習プロジェクト」を `createConfluencePage`（`contentFormat=markdown`、骨格のみ）で作成、ページ ID 取得
2. `createConfluencePage`（`contentFormat=markdown`）で Step a 記事の骨格を作成、ページ ID 取得
3. `updateConfluencePage` でセクション単位に本文を流し込む（Cloudflare WAF 対策で 1 回投入を分割、毎回「既存セクション + 新規セクション」で全文置換）
4. **`getConfluencePage` で再取得して表・コードブロック・セクションが残っているか目視検証**（markdown → ADF 変換で本文が落ちる事故への対策）
5. 親ページ「alerts-automation 学習プロジェクト」の「子ページ」セクションを `updateConfluencePage` で更新し、Step a 記事へのリンクを追加
6. 同親ページの「ステップ一覧」表（無ければ作成）で Step a を `**Done**` に更新

## 8. 完了後の同期更新

投稿後、以下を Claude Code で同期更新する。

- ローカル `docs/plans/README.md` の「ステップ一覧」表の Step a 状態列を `NotStarted` → `Done` に、リンク列に Confluence URL を追記
- 本 Step ディレクトリの `README.md` 冒頭 `状態: NotStarted` → `状態: Done` に変更、末尾「Confluence 記事」欄に親ページ URL + Step a 記事 URL を記入
- 本 Step ディレクトリの `tasks.md` 末尾「実行記録」表の `Step a 完了日` と `Confluence 記事 URL` を確定値で記入、「受け入れ基準充足チェック」の A11 を `[x]` に
- 親ページ「alerts-automation 学習プロジェクト」の子ページ一覧と「ステップ一覧」表
- auto-memory `[[project_gcp_account]]` に Confluence 親ページ URL を追記（既存メモリに「親ページ URL は Step a で確定予定」と書いてあれば差し替え）
