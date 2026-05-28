# alerts-automation — プロジェクトコンセプト

> Step a の T7（受け入れ基準 A10）で確定した、本学習プロジェクトのスコープ憲章。
> Step b 以降の各 `spec.md` / `tasks.md` は本ファイルの方針を逸脱しない範囲で詰める。
> 確定日: 2026-05-27。

## 1. 監視対象リソースの範囲

- 対象は **`alerts-automation-001` プロジェクト内のリソースのみ**。
- クロスプロジェクト監視（姉妹 `ai-purrfect-locket-001` 等）は **スコープ外**。理由: IAM 構成の複雑化を避け、学習の見通しを良くするため。
- 監視ターゲットは Step b 以降で確定（既存リソースに貼るか、学習用ダミーリソースを新規に立てるかは Step b の `spec.md` で判断）。

## 2. 通知先と自動化レベル

- 自動化レベルは **L1: 読み取り + Slack 通知のみ** で固定する。
- Slack Webhook URL は **Secret Manager** に格納し、リポジトリには値を置かない。
- 以下は **本学習プロジェクトのスコープ外**:
  - Jira 自動起票（新規 issue 作成）
  - Jira 既存 issue へのコメント追記
  - Confluence 自動起票・更新
- 安全弁として、AI エージェントの外部書き込み権限は **Slack post のみ** に制限する（Jira / Confluence の API トークンはエージェントに渡さない）。

## 3. AI エージェント方式

- **当面の傾き**: **Gemini API** を採用する。理由: GCP ネイティブで無料枠が大きく、Cloud Run からの認証も SA で完結する。
- 既定モデルは **Gemini Flash 系**。Pro / Ultra は手動切替（コストインパクト大のため自動切替しない）。
- **今後検討**: **Claude API**。Step c〜d 以降で Gemini との応答品質・コストを比較検討する。導入時は別途 Anthropic アカウントと Secret Manager 経由のトークン管理を追加する。
- **Vertex AI Agent Builder** はマネージドコストが学習スコープに対して過剰なため採用しない。

## 4. コスト上限の方針

「アラートを契機に AI が動く」仕組みは**ループしたら課金が爆発する**題材であるため、多層の安全弁を設ける。

### 4.1 採用する安全弁（Step b 着手時から実装）

| ID | 安全弁 | 実装場所 |
|---|---|---|
| A1 | Cloud Run の `min-instances=0` / `max-instances=1` — アイドル課金ゼロ + 並行起動禁止 | Step b 以降の Cloud Run / Functions リソース定義（Terraform） |
| A2 | Cloud Run リクエストタイムアウト **60 秒** — 1 起動あたりの上限を物理的に縛る | 同上 |
| A3 | Pub/Sub サブスクリプションに **Dead Letter Queue** + `max-delivery-attempts=5` — 失敗メッセージの無限再配信を防ぐ | Step b 以降の Pub/Sub リソース定義（Terraform） |
| B1 | **1 アラート 1 起動の冪等性キー** — `incident.incident_id` をキーに、2 回目以降は no-op で返す | エージェント実装（Cloud Run コード） |
| B2 | **エージェント SA のアクションを監視対象から除外** — エージェントの操作ログが新アラートを発火させるループを遮断 | Cloud Monitoring アラートポリシーのフィルタ（`protoPayload.authenticationInfo.principalEmail` で除外） |
| C1 | **Gemini モデルは Flash 系を既定** — Pro / Ultra は手動切替のみ | エージェント実装（モデル ID 定数） |
| C2 | **`max_output_tokens=1024`** — 長文応答の暴走を防ぐ | エージェント実装（生成リクエストのパラメータ） |
| D1 | **予算アラート ¥1 / ¥500 の継続** — 最後の砦としてメール通知 | Step a で設定済（`tasks.md` T3 参照） |

### 4.2 将来検討（Step c 以降で要否判断）

- **B3. レート制限**（1 時間あたり N 回まで実行）。Firestore カウンタで実装する想定。アラート定義ミスによる短時間の大量発火に備える追加の安全弁。Step c で実運用感が見えた段階で要否を判断する。

### 4.3 学習プロジェクト完了後にユーザー指示で実施

- **D2. 予算 Pub/Sub 連携による自動停止 Cloud Function**。¥500 予算到達時に自動で `gcloud services disable run.googleapis.com pubsub.googleapis.com` 相当を実行して全停止する仕組み。
  - 学習中に導入しない理由: 自動停止 Function 自体のデバッグ手間と、誤発火による学習中断リスク。寝てる間の暴走対策としては D1 のメール通知で十分と判断。
  - 導入タイミング: **学習プロジェクト完了後、ユーザーが明示的に指示したタイミング** で追加する。

### 4.4 暴走検知時の手動停止手順

最後の砦として、D1 の予算アラートメールを受信したら以下を即実行する手順を Step b 以降の `tasks.md` に整備する。

- 候補コマンド（Step b 以降の対象サービス確定後に具体化）:
  ```bash
  gcloud services disable run.googleapis.com pubsub.googleapis.com cloudfunctions.googleapis.com --force
  ```
- 上記は API 全停止のため、エージェントは即時停止する。リソース自体は残るため、原因調査後に `gcloud services enable` で再開できる。

## 5. 本コンセプトの変更ルール

- §1〜§3 の方針変更（監視範囲拡大 / 自動化レベル昇格 / AI エージェント切替）は、**本ファイルの該当節を改訂してから** 当該 Step の `spec.md` を起票する。
- §4 の安全弁追加は、追加時点で本ファイルの §4.1 に行追加し、対応する Step の `tasks.md` に実装タスクを追加する。
- 本ファイルの改訂履歴は Git のコミットログで追跡する（独立した CHANGELOG は持たない）。
