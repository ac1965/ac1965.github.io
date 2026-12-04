# AGENTS.md

このファイルは、このリポジトリで作業する AI コーディングエージェント向けの
ガイドです。詳細な運用手順は [README.md](README.md) を正とするため、
矛盾があれば README.md を優先してください。

## プロジェクト概要

[Hugo](https://gohugo.io/) + [Blowfish](https://blowfish.page/) テーマで
構築された個人ブログ（ty07.net）。記事は Emacs の Org-mode で執筆し、
[ox-hugo](https://ox-hugo.scripter.co/) により Markdown へ変換して Hugo で
ビルド・公開する。

**公開方式(2026-09-21 に移行開始、2026-12-04 時点で切り替え済みを確認)**:
公開はローカル手動デプロイ（`deploy.sh` がビルドから `deploy` ブランチへの
push まで一括で行う旧方式）ではなく、GitHub Actions
（`.github/workflows/pages.yml`）によるビルド・公開である。Pages の Source は
「GitHub Actions」（Pages API の `build_type` が `workflow`）に切り替え済みで、
`main` への push で公開される。旧 `deploy` ブランチは公開経路ではない。

## リポジトリ構成

- `all-posts.org` — 記事の Org ソース。1 ファイルに全記事を subtree として格納
- `content/` — **ox-hugo（Emacs）または `org2hugo.py` により生成される**。
  手動編集しない。2026-09-21 以降 **Git 管理下**（`.gitignore` の除外を解除
  済み）。生成物であることに変わりはないので、`all-posts.org` 側を直さず
  ここを直接編集してコミットしないこと
- `config/_default/` — Hugo / Blowfish の設定ファイル一式（管理方針は下記
  「Config 管理方針」参照）
- `go.mod` / `go.sum` — Blowfish テーマの版の正本（**Hugo Modules**。
  **リリースタグ（`vX.Y.Z`）に固定**して運用する）。テーマ本体は
  リポジトリ内には置かず、Hugo のキャッシュに取得される（`themes/` や
  Git submodule は使わない。2026-12 に submodule から移行）。import は
  `config/_default/module.toml`。ローカル・CI とも Go が必要
- `prepare-content.sh` — `content/post/` 生成後の後処理スクリプト（zsh）。
  画像同期（`sync_post_assets`）とカバー画像の自動配置（`place_covers`）を
  行う。ビルドや git 操作は行わない
- `deploy.sh` — `prepare-content.sh` を呼ぶだけの薄いラッパー。旧版はここで
  Hugo ビルド・`deploy` ブランチへの同期・commit & push まで一括で
  行っていたが、その役割は GitHub Actions（`.github/workflows/pages.yml`）
  へ移した。`content/` の commit・push は自動化せず、意図的に手動のまま
- `.github/workflows/pages.yml` — push (`main`) をトリガーに Hugo でビルドし
  GitHub Pages へデプロイする GitHub Actions ワークフロー。動作させるには
  リポジトリの Pages Source は「GitHub Actions」に切り替え済み
- `public/` — Hugo のビルド出力（Git 管理対象外）
- `org2hugo.py` / `Makefile` — `all-posts.org` から `content/post/` を
  Python スクリプトで生成するツール。**README.md には記載がなく、正規の
  執筆ワークフロー（下記）とは別系統**。ox-hugo の出力と完全に一致する
  保証はないため、使う場合は `make org2hugo-check`（dry-run）で差分を
  確認してから使うこと

## 執筆ワークフロー(README.md 準拠)

記事は Org-mode（`all-posts.org`）で作成し、Emacs 上で ox-hugo により
`content/` へ変換するのが正規の経路。

- 保存時に `org-hugo-export-wim-to-md` が自動実行される設定であれば手動 export は不要
- 手動 export: サブツリーのみ `C-c C-e H H` / ファイル全体 `C-c C-e H A`
- 新規投稿は org-capture のテンプレート `b` から作成

AI エージェントは通常 Emacs を操作できないため、`content/` の再生成が
必要な場合は上記 `org2hugo.py`（未検証の代替経路である点に注意）を使うか、
既に生成済みの `content/` をユーザーに確認してもらうこと。

`content/` を生成・更新したら、commit する前に必ず `./prepare-content.sh`
（画像同期・カバー配置）を実行すること。

## Config 管理方針(config/_default/)

`config/_default/` は Blowfish テーマの初回セットアップ時に
テーマ（Hugo Modules）の `config/_default/` から**コピーして自サイト用にカスタマイズ
したもの**であり、テーマ更新のたびに上書きされる派生物ではない。
各ファイルの役割は以下の通り。

| ファイル              | 用途                              |
|-----------------------|-----------------------------------|
| `hugo.toml`           | サイト全体設定（`timeout = "120s"`。外部取得の遅れで CI が落ちるのを避ける） |
| `module.toml`         | Blowfish テーマの import 設定（Hugo Modules。コピー元はなく自サイト固有） |
| `params.toml`         | Blowfish テーマ設定                |
| `languages.en.toml`   | 言語・著者情報                     |
| `menus.en.toml`       | ナビゲーション                     |
| `markup.toml`         | Markdown / syntax highlight        |

**テーマが更新されても、このディレクトリの「方向性」
（サイト固有のカスタマイズ）を失わないための鉄則:**

1. **テーマの `config/_default/*` を `config/_default/` へ丸ごと
   上書きコピーしてはいけない。** ローカルのカスタマイズが失われる。
   丸ごとコピーが許されるのは初回セットアップ時のみ。
2. テーマ更新後は必ず両者を diff し、増えたキー・変更されたデフォルト値
   だけを手動でマージする。

   ```bash
   THEME_DIR=$(hugo config mounts | grep '"dir"' | grep blowfish | sed -E 's/.*"dir": "([^"]*)".*/\1/')
   diff -ru config/_default/ "$THEME_DIR/config/_default/"
   ```
   （`module.toml` は本サイト固有のテーマ import 設定なので差があって当然）
3. Hugo の min/max バージョン要件は、テーマの `config.toml` の
   `[module.hugoVersion]` で管理されている（テーマ側の
   `config/_default/module.toml` は v3 以降空ファイルで未使用。本サイトの
   `config/_default/module.toml` はテーマの import 設定で別物）。
   テーマ更新時は必ずここを確認し、ローカルの Hugo バージョンと CI
   （`.github/workflows/pages.yml` の `HUGO_VERSION`）の両方を範囲内に
   追随させる。
4. 新しい Blowfish の機能（追加ショートコード・新規 params 項目など）を
   使いたい場合は、テーマの `exampleSite/` 配下のサンプル設定を
   参照して該当キーを `params.toml` 等に追記する。

つまり「テーマの設定が正、自サイトの設定はその都度追随させる」のではなく、
**「自サイトの `config/_default/` が正、テーマ更新時は差分だけを選んで
取り込む」**という向きで運用する。エージェントがテーマ更新やトラブル対応で
`config/_default/` を触る際は、この向きを逆転させないこと（詳細は
README.md の「テーマ管理（Hugo Modules）」参照。テーマ本体の場所は
`hugo config mounts` の `dir`）。

## よく使うコマンド

```bash
hugo server --buildDrafts --disableFastRender   # ローカル開発サーバ (http://localhost:1313)
hugo --minify                                    # ローカルでのビルド確認(出力先 ./public/、Git対象外)
./deploy.sh                                      # 実体は ./prepare-content.sh(画像同期・カバー配置のみ)
git add content && git commit -m "..." && git push  # 手動。push後にGitHub Actionsが起動
```

`deploy.sh`（= `prepare-content.sh`）は `content/post` が既に生成済みで
あることを前提とするため、実行前に `all-posts.org` の変更が `content/` に
反映済みか確認すること(反映方法は上記「執筆ワークフロー」参照)。
`--dry-run` オプションは廃止した(ビルド・pushをスクリプト側で行わなくなり、
スキップする対象が無くなったため)。

Hugo ビルドと GitHub Pages への公開は、`content/` を含む push をトリガーに
GitHub Actions が行う(Pages の Source は「GitHub Actions」に切り替え済み)。`Makefile` の `make deploy` 等は
README.md 非記載の別経路であり、正規手順ではない点に注意。

## 変更時の注意事項

- **`content/` を直接編集しない**。編集元は必ず `all-posts.org` 側で行う。
  `content/` はビルド成果物であり再生成される。
- **`resources/_gen/` と `public/` を Git 管理下に置かない**。`.gitignore`
  で除外済みだが、誤ってコミットしないよう注意。
- 記事本体は2026-07-30の移行以降 `content/post/<slug>/index.md` という
  **真のPage Bundle**として出力される（それ以前の「flat file」という記述は
  古い情報なので参照しないこと）。カバー画像は `prepare-content.sh` が
  front matter の日付等を基に機械的に配置している（詳細は README.md の
  Writing Workflow / Deploy 参照）。
- 画像ファイルは拡張子と実データ形式を一致させること。不一致があると
  Hugo の `.Resize` 処理がビルド全体を失敗させる。
- **Hugo 本体を更新する前**にテーマの `config.toml` の
  `[module.hugoVersion]` の `max` を確認する。新しい Hugo が `max` を超える
  場合は上げない（範囲外でも警告なしでビルドできてしまうため、気づきにくい）。
  すでに範囲外のときは CI の `HUGO_VERSION` を範囲内に固定したまま、
  ローカルとのビルド結果の差に注意する。手順は README.md の
  「Hugo 更新時の確認」参照。版数の正本はテーマの `config.toml`
  で、README.md・`pages.yml` の記載は転記
- **ローカルの Hugo は Go でビルドした特定版**（`~/.local/bin/hugo`、
  2026-12-04 時点で 0.170.1）。Homebrew 版の hugo は uninstall 済み
  なので、`brew install hugo` で入れ直さないこと（最新版が入り、テーマの
  `max` を超えて警告が出る）。更新手順は README.md
  「Hugo 更新時の確認」参照。最新版・テーマの min/max・互換性の確認は
  `make update-check`（読み取りのみ）、更新は `make update`（Blowfish の
  最新タグ + Hugo の目標版 + 版数の転記 + ビルド確認 + テーマ設定の差分
  表示。commit はしない）。テーマ設定の差分（`make update-config`）は旧タグ対
  新タグで比べて表示するだけで、`config/_default` への反映（★＝サイトが旧
  既定値のまま）は人が判断する。自動で書き換えないこと
- **テーマはタグ固定**。更新は
  `hugo mod get github.com/nunocoracao/blowfish/v3@vX.Y.Z` で行い、
  `-u` や `@main`（未リリースに進む）は使わない。現在の版は `go.mod`
  で分かり、切り戻しは `go.mod` / `go.sum` を git で戻す。**`go.sum` の
  `checksum mismatch` は原因を確認するまで上書きしない**。手順は README.md
  「Blowfish テーマを最新に更新する手順」参照
- Blowfish テーマ更新時はテーマの `config.toml` の
  `[module.hugoVersion]`（min/max）を確認し、ローカルの Hugo バージョンと
  CI（`.github/workflows/pages.yml` の `HUGO_VERSION`）の両方を追随させる。
- リポジトリは **iCloud Drive 同期対象外**（`$HOME/Projects` 配下など）に
  置くこと。過去に iCloud の同期競合コピー生成が原因で記事画像が広範囲に
  破損した事故がある（README.md の Known Issues 参照）。
- 記事を大きく編集した後は、Hugo のビルド成功だけでは画像参照切れを
  検出できないため、実際に公開ページを目視で確認すること。
- **カスタムドメインのDNS設定（2026-09-21修正済み、詳細はREADME.mdの
  Known Issues参照）**: `www.ty07.net` は `ac1965.github.io` へのCNAME、
  apex（`ty07.net`）は GitHub Pages公式の4つのA レコード
  （`185.199.108/109/110/111.153`）で構成されており、どちらもCloudflareの
  プロキシは**意図的に無効（DNS only）**にしてある。これは以前
  「Cloudflareのプロキシが古いGitHub IPを覆い隠していた」という不具合を
  修正した結果なので、プロキシを有効化する提案・変更は行わないこと。
  また `ty07.net` ゾーンには `ac1965@ty07.net` のiCloudカスタムメール
  ドメイン（MX/SPF/DKIM/`apple-domain`確認用TXT）が生きているため、
  ネームサーバーの委任先やこれらメール関連レコードは絶対に変更しないこと。

## コミットメッセージ

既存のコミット履歴に合わせ、`fix:` / `feat:` / `docs:` / `chore:` などの
Conventional Commits 形式・日本語の説明文で記述する。
