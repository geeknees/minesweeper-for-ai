# Minesweeper over MCP — Rails 8 Spec (観戦UI + AI操作API)

## 1. 概要

- Rails 8 上で **マインスイーパー(9x9, 地雷10)** を動かす。
- ゲームの操作主体は **AIのみ**（Claude Code 等が MCP 経由で Rails の REST API を叩く）。
- Webアプリは **観戦専用**（人間がクリックして操作はしない）。
- ユーザーは Web で「操作用トークン」を発行できる（ログイン不要）。
- 発行されたトークン（Bearer）で **何度でもゲーム開始(start)** でき、開始のたびに **新しい game(public_id) を作る**。
- 各ゲームは **公開観戦URL `/games/:public_id`** を持ち、誰でも閲覧できる。
- ユーザーのゲーム一覧も公開: **`/users/:slug/games`**（token は表示しない）。
- データは **無期限保存**。

---

## 2. 画面

### 2.1 ユーザー作成（token発行）画面（Web UI）
- ログイン不要で誰でも発行可能。
- 入力: **ユーザー名のみ**  
  - デフォルト値として **面白い名前を自動生成**（例：形容詞 + 動物 / Faker活用可）
  - 変更不可（作成時確定）
- bot対策（自前簡易CAPTCHA）:
  - **ハニーポット**（隠しフィールドが埋まっていたら拒否）
  - **タイムトラップ**（ページ表示から送信まで **3秒未満なら拒否**）

#### token表示
- token(Bearer) は **1回だけ表示**（再表示不可）
- token再発行: **不可**（紛失したら終わり）
- 同画面で以下も表示（コピペ用）
  - MCP側ベースURLの案内（例: `MINESWEEPER_BASE_URL=/...`）
  - tokenのセット例（環境変数/設定ファイルなど、運用に任せる）

---

### 2.2 ユーザーのゲーム一覧（公開）
**URL**: `GET /users/:slug/games`

- 表示:
  - ゲームへのリンク一覧（新しい順）
  - 各行に **status** と **updated_at**（絶対時刻）
  - updated_at は **ブラウザローカルTZ**で表示
- リンクテキスト:
  - `Game <public_id先頭8文字>`（例：`Game a1b2c3d4`）

**JSON**: `GET /users/:slug/games.json`
- `{ games: [...] }`
- 並び順: 新しい順
- game_url は含めない（public_idから組み立て）

---

### 2.3 観戦ページ（公開）
**URL**: `GET /games/:public_id`

- 表示:
  - 盤面グリッド（Hotwire）
  - status, updated_at（ブラウザローカルTZ）
  - 所有ユーザーリンク: `/users/:slug/games`
  - 最新ログ（最新10件、定数 `LOG_DISPLAY_LIMIT = 10`）
    - 各行: `created_at + action + (x,y)`
    - 時刻はブラウザローカルTZで表示

---

## 3. データモデル

### 3.1 User（公開カラムのみ）
- `id`
- `slug`（ランダム / 推測困難、URLに使用）
- `name`（表示名、重複OK、変更不可）
- `created_at`, `updated_at`

> token は User の公開リソースに含めない（DBにも平文で保持しない）。

### 3.2 UserToken（秘匿）
- `id`
- `user_id`
- `token_digest`（Bearer token のハッシュ）
- `created_at`

- Bearer token は DBに平文保存しない（digestのみ）。
- tokenは再表示不可/再発行不可の仕様に合わせ、復元不可でOK。

### 3.3 Game（公開して問題ないカラムのみ）
- `id`
- `public_id`（ランダム / 推測困難、観戦URLに使用）
- `user_id`
- `status`（`waiting|playing|won|lost|ended`）
- `created_at`, `updated_at`

> Gameに秘匿盤面情報は持たせない（そのままJSONで返しても安全な設計）。

### 3.4 GameState（秘匿 / 最新1件のみ）
- `id`
- `game_id`
- `mines`（JSON: `[[x,y], ...]`）
- `opened_cells`（JSON: `[[x,y], ...]`）
- `flagged_cells`（JSON: `[[x,y], ...]`）
- `triggered_mine`（JSON or nullable: `[x,y]` ※lostで踏んだ地雷）
- `created_at`, `updated_at`

- **数字（隣接地雷数）は保存しない**（都度計算）
- start時に mines を確定（初手保証なし）

### 3.5 GameActionLog（操作履歴）
- `id`
- `game_id`
- `action`（`start|open|flag|chord|end`）
- `x`（nullable: start/endはnull）
- `y`（nullable）
- `created_at`

- ログ表示は最新10件（定数化）

---

## 4. API

### 4.1 認証
- 操作系のみ Bearer 必須:
  - `Authorization: Bearer <token>`
- 公開取得は認証不要:
  - `GET /games/:public_id/state`
  - `GET /users/:slug/games(.json)`
- 認証エラー:
  - 401 `{ error: "message" }`

### 4.2 座標系 / 盤面表現
- 座標: **0-index** `x:0..8, y:0..8`
- 原点: **左上が (0,0)**
- 盤面配列: `board[y][x]`

#### セル表現（文字列）
- `"#"` 未開
- `"F"` 旗
- `"0".."8"` 開いたセルの数字（0含む）
- `"X"` 踏んだ地雷（lostのみ）
- `"M"` 地雷（lostで踏んでない地雷 / endedで全地雷）
- `"!"` 誤フラグ（地雷でないのにFだった）

### 4.3 状態別 board 表現の確定仕様
- `waiting / playing / won`: `# / F / 0-8`
- `lost`: `# / F / 0-8 / X / M / !`
  - 踏んだ地雷: `"X"`
  - 他の地雷: `"M"`
  - 誤フラグ: `"!"`
- `ended`: `# / F / 0-8 / M / !`
  - `"X"`は使わない（地雷はすべて `"M"`）

### 4.4 エラー形式
- すべて `{ error: "message" }`

### 4.5 エンドポイント一覧

#### (1) 公開: ゲーム状態取得
`GET /games/:public_id/state`

**200**
```json
{
  "game": {
    "status": "playing",
    "updated_at": "2026-01-25T03:12:34Z",
    "board": [
      ["#","#","#","#","#","#","#","#","#"],
      ["#","#","#","#","#","#","#","#","#"],
      ["#","#","#","#","#","#","#","#","#"],
      ["#","#","#","#","#","#","#","#","#"],
      ["#","#","#","#","#","#","#","#","#"],
      ["#","#","#","#","#","#","#","#","#"],
      ["#","#","#","#","#","#","#","#","#"],
      ["#","#","#","#","#","#","#","#","#"],
      ["#","#","#","#","#","#","#","#","#"]
    ]
  }
}
````

#### (2) 認証: ユーザーからゲーム開始（新規ゲーム作成 + start）

`POST /users/:slug/start`

* Bearer必須
* 成功時、毎回 **新しい Game(public_id)** を作る

**200**

```json
{ "public_id": "a1b2c3d4e5f6...", "game_url": "/games/a1b2c3d4e5f6..." }
```

**409**（すでに開始済み、等はこのAPIでは通常起きない想定だが、必要なら）

```json
{ "error": "conflict" }
```

#### (3) 認証: open

`POST /games/:public_id/open` body: `{ "x": 3, "y": 4 }`

**200**

```json
{
  "game": { "status": "playing", "updated_at": "2026-01-25T03:12:34Z", "board": [[...]] }
}
```

* 0連鎖展開: **あり**
* 既に開いているセルへの open: **冪等**（200、変化なし）
* 旗セルへの open: **422**
* waiting / won / lost / ended での open: **422**

#### (4) 認証: flag（トグル）

`POST /games/:public_id/flag` body: `{ "x": 3, "y": 4 }`

* 未開セルのみ対象
* フラグは **最大10個**（超える操作は422）
* 開いているセルへのflag: **422**
* waiting / won / lost / ended での flag: **422**

**200**

```json
{
  "game": { "status": "playing", "updated_at": "2026-01-25T03:12:34Z", "board": [[...]] }
}
```

#### (5) 認証: chord

`POST /games/:public_id/chord` body: `{ "x": 3, "y": 4 }`

仕様:

* 対象セルは **開いている数字セル**であること
* 周囲8マスの旗数が **数字と一致**したときのみ、周囲の未開を一括open
* 不一致/未開セル/数字でない等: **422**
* waiting / won / lost / ended での chord: **422**

**200**

```json
{
  "game": { "status": "playing", "updated_at": "2026-01-25T03:12:34Z", "board": [[...]] }
}
```

#### (6) 認証: end（即終了・以後操作不可）

`POST /games/:public_id/end`

* status を `ended` にし、以後の操作は422
* end時は地雷を開示（`"M"` / `"!"`）

**200**

```json
{
  "game": { "status": "ended", "updated_at": "2026-01-25T03:12:34Z", "board": [[...]] }
}
```

---

## 5. 状態遷移

```mermaid
stateDiagram-v2
  [*] --> waiting
  waiting --> playing: start (via POST /users/:slug/start creates a new Game)
  playing --> won: win condition met
  playing --> lost: opened a mine
  playing --> ended: end
  won --> ended: end (optional)
  lost --> ended: end (optional)
```

### 5.1 勝利条件

* **AまたはB**で勝利:

  * A) 地雷以外の全セルをopen
  * B) 全地雷にflag（かつ旗上限10のため、10個すべてが地雷に置かれた状態）
* wonになっても自動で全開示はしない（通常表示のまま）

### 5.2 敗北条件

* 地雷をopenした瞬間に `lost`
* lost時は地雷開示:

  * 踏んだ地雷: `"X"`
  * 他地雷: `"M"`
  * 誤フラグ: `"!"`

---

## 6. 表示ルール（Hotwire）

### 6.1 配信方式

* ActionCable + Turbo Streams（adapter: **async**）
* **毎アクションごと**に push
* **セル単位差し替え**（変更セルのみ Turbo Streamで更新）

### 6.2 クライアント実装

* Hotwire純正（JS最小）
* UI表現:

  * table か CSS Grid のどちらでもよい（実装少＋再現度重視）
  * セルはボタン or div。観戦専用なのでクリック操作は無効（cursor/hoverなどは任意）

---

## 7. 非機能 / 実装方針

### 7.1 競合制御

* 要件: 操作は排他、state取得は自由
* 実装: 書き込み操作（start/open/flag/chord/end）で **`GameState#with_lock`** を使用

  * 将来 Postgres でもそのまま機能（SQLiteは粒度粗いがOK）
* ロック競合時:

  * 仕様上は「排他で弾く」なので、必要に応じて 409 を返す設計余地あり（ただし現時点は未確定。最初はシンプルに422/500回避で実装）

### 7.2 トランザクション

* **GameState更新 + GameActionLog作成**は **同一トランザクション**

  * どちらか失敗したらロールバック

### 7.3 DB

* まず **SQLite**（WAL推奨）
* 将来 Postgres を視野に、ロック/設計はDB非依存寄せ

### 7.4 保存期間

* 無期限保存

### 7.5 バックグラウンドジョブ

* **使わない**（Solid Queue不要）

---

## 8. MCP側（別リポジトリ）との接続（参考）

* MCPは別実装・別リポジトリ
* そのREADMEはMCP向けに手厚く
* Web側作成画面で以下を表示:

  * `BASE_URL`（相対でなくホストを含む形が必要なら注意書き）
  * Bearer token（1回のみ）
* MCP側は環境変数でも設定可（例: `MINESWEEPER_BASE_URL`）

---

## 9. docs/api.md 方針

* READMEから `docs/api.md` へリンク
* `docs/api.md` はユースケース中心:

  * ユーザー作成(トークン入手は1行) → start → state → open/flag/chord → end
  * 最後にエンドポイント一覧


