# antigravity アンチパターン・ハマり知見集

このファイルは、ドキュメント担当 AI である antigravity が、過去に Atlassian MCP 経由の投稿・更新等において遭遇したハマりポイントやアンチパターンを蓄積し、再発を防止するための知見集である。

## カテゴリ目次

- [Atlassian (Confluence / Jira)](#atlassian-confluence--jira)
- [その他（将来追加用）](#その他将来追加用)

---

## Atlassian (Confluence / Jira)

### A1. Confluence ページ作成・更新時の body サイズ超過および WAF ブロック

- **トリガー**: `mcp__claude_ai_Atlassian__createConfluencePage` / `updateConfluencePage` を呼ぶ場面全般（特に長文・コードブロック・表・画像が多いページ）
- **NG**:
  - 長文を 1 回の API 呼び出しで一括投入する
  - HTML/ADF 形式で書いてから後で Markdown に変換し直す（変換中にエラーで巻き戻る原因となる）
- **必ずやること**:
  1. **最初から Markdown 形式** で書く（API は Markdown を受け付ける。後変換しない）
  2. **段落・セクション単位で分割投入**: 初回は最小構成で `createConfluencePage` → 続きは `updateConfluencePage` で **追記** する
  3. 1 回の投入サイズの目安: コードブロック・表を含む場合は **数 KB 以下**、純テキスト中心なら 10 KB 程度まで
  4. 分割投入時は「投入済みセクション + 新規セクション」を都度送る（updateConfluencePage は全文置換のため）
  5. **インライン backtick で囲んだシェルフラグや長いパス文字列（例: `--depth=1 --branch 1.9.0`、`/etc/apache2/conf-available/zz-security-hardening.conf`）は Cloudflare WAF を踏みやすい**。同等内容を fenced code block （```shell ... ```）に入れると通る。地の文ではフラグや長いパスは backtick で囲まず、空白区切りや文章に溶かす書き方にする
  6. **インライン backtick を外す副作用**: backtick を外すと、ドット付き識別子（API ホスト名、spec.md / tasks.md など）が Confluence で自動リンク化され `http://spec.md` のような偽 URL になる。WAF 回避（backtick を外す）と自動リンク抑止（backtick で囲む）はトレードオフ。WAF 回避を優先しつつ偽リンクも消したい箇所は、**トークン自体を文に溶かして除去する**（外部読者に無意味な repo 内ファイル参照は地の文から外す）。backtick で抑止する手は WAF を踏むので使わない
- **根拠**:
  - 長文一括投入で body サイズ上限エラーが発生した事例。Claude Code での失敗履歴だが、antigravity でも別セッションで同じ罠を踏む可能性が高いため、常に注意すること。自動メモリー（auto-memory）のフィードバックのみに頼る再発防止は不十分である。
  - 2026-05-19: Step b 記事再構成時の実例。ヘッダ+T0+T1（約 7KB）の投入は通ったが、T2 を加えた投入（約 10KB）で WAF にブロックされた。同じ T2 のインライン backtick を外して空白区切り or 地の文化したら通った（fenced code block は維持）。サイズだけでなく、インライン backtick で囲んだコマンドオプション・長いパスが具体的に WAF heuristic を踏んでいる可能性が高い。antigravity でも、記事再構成やドラフト仕上げの段階でインライン backtick を不用意に増やすと同様にブロックされる。
  - 2026-05-21: Step a 記事を 4 分割の累積 `updateConfluencePage`（全文置換）で再投稿した実例。インライン backtick を全廃した本文（約 22KB、表 2 個・コードブロック 5 個）は WAF を踏まず 4 回とも通り、`getConfluencePage` 再取得で表・全セクションの欠落なしを確認した。一方でドット付き識別子（API 名・spec.md 等）はすべて自動リンク化された（item 6 のトレードオフの実例）。antigravity が投稿・更新処理を行う際も、このインライン backtick のトレードオフを意識して処理すること。

---

## その他（将来追加用）

*(随時、新たなハマり知見を追記する)*

---

## 追記運用ルール

- あなた（antigravity）がドキュメント起票・更新中に新しいハマりや WAF ブロックなどの問題を発見し、それを解決した場合は、必ずこのファイルに 1 ブロック追加して知見を恒久化すること。
- エントリはカテゴリごとに整理し、`A2`, `A3` ... や、新カテゴリの場合は `O1`, `O2` ... などの連番を付与して追加する。
- 記述の際は必ず「トリガー」「NG」「必ずやること」「根拠」の 4 要素を満たすこと。
