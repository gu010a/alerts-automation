# alerts-automation

GCP + Terraform 学習プロジェクト。**GCP 上で発生したアラートを契機に、AI（Gemini / Claude）が自動で初動調査・関連リソース確認・Slack 通知までを行う仕組み** を、**仕様駆動開発 × AI 主導実装** で構築する個人学習リポジトリ。

> `alerts-automation` は Claude Code による自動生成のコードネーム。GCP プロジェクト ID は世界一意衝突のため `alerts-automation-001` を採用。

## 概要

| | |
|---|---|
| 目的 | GCP 観測・通知系（Cloud Monitoring / Logging / Pub/Sub / Cloud Run / Secret Manager）と Terraform の学習 |
| 試行 | 仕様駆動開発（spec.md / tasks.md）× AI 主導実装（Claude Code）× ナレッジの記事化 |
| 制約 | GCP 無料枠内、手動操作最小化（IaC 化）、ローカルは Windows + WSL2 |
| 言語 / FW | PHP（FuelPHP 1.9 想定 — Step b 以降）、Terraform、Docker |
| 進行状況 | Step a ✅ / Step b 以降未着手 |

姉妹学習プロジェクト [ai-purrfect-locket](https://github.com/gu010a/ai-purrfect-locket) の運用知見をベースに、題材だけアラート自動化に差し替えている。

## アーキテクチャ概要

```mermaid
flowchart LR
    Resources[GCP リソース]
    Mon[Cloud Monitoring<br/>Alert Policies]
    PS[(Pub/Sub<br/>alerts topic)]
    Worker[Cloud Run<br/>AI Agent runner]
    GenAI{Gemini / Claude}
    Slack[Slack]
    SM[(Secret Manager)]

    Resources --> Mon
    Mon -->|notification channel| PS
    PS --> Worker
    Worker --> GenAI
    GenAI --> Worker
    Worker --> Slack
    SM -.read.-> Worker
```

詳細は [docs/plans/README.md](docs/plans/README.md) と [docs/project-concept.md](docs/project-concept.md) を参照。

## ディレクトリ構成

```
.
├── CLAUDE.md                       # Claude Code 用プロジェクト指示書（6 観点完了基準）
├── README.md                       # 本ファイル
├── docs/
│   ├── project-concept.md          # プロジェクトスコープ憲章（L1 自動化 / Gemini Flash / 安全弁）
│   ├── plans/
│   │   ├── README.md               # 学習計画マスター（Step 一覧 / 竹テンプレ規約）
│   │   └── steps/
│   │       └── a-prerequisites/    # Step a: 前提条件・環境準備（spec / tasks / 記事ドラフト）
│   └── antigravity/                # antigravity AI 用アンチパターン集
└── terraform/
    └── bootstrap/                  # Terraform State バケット動作確認用の最小構成
```

## ステップ進行

| ステップ | 目的 | 状態 |
|---|---|---|
| [a](docs/plans/steps/a-prerequisites/README.md) | 前提条件・環境準備（GCP プロジェクト / Terraform SA / State バケット / 予算アラート） | ✅ Done |
| b〜 | アラート発火元のダミーリソース / アラートパイプライン / AI エージェント | NotStarted |

## 機微情報の取り扱い

本リポジトリは Public。以下の値は本文に出さず、プレースホルダ化または auto-memory（ローカル）にのみ保持する:

- 請求アカウント ID フル文字列 → `<BILLING_ACCOUNT_ID>` プレースホルダ
- 会社メールアドレス → `<COMPANY_EMAIL>` プレースホルダ
- Slack Webhook URL / Atlassian API トークン → Secret Manager 格納（Step b 以降）

公開してよい値:

- GCP プロジェクト ID（`alerts-automation-001`）/ projectNumber
- 個人 GitHub と紐付く Gmail（`gu010a@gmail.com`）
- Confluence ページ URL / Page ID（社内 SaaS の URL 構造）
