# AGENTS.md

このファイルは、このリポジトリで作業する AI コーディングエージェント向けの
ガイドです。日常の操作手順は [README.md](README.md) にまとめています。
このファイルと食い違うときは README.md を優先してください。

## プロジェクト概要

[Hugo](https://gohugo.io/) と [Blowfish](https://blowfish.page/) テーマで
構築した個人ブログ（ty07.net）です。記事は Emacs の Org-mode で書き、
[ox-hugo](https://ox-hugo.scripter.co/) で Markdown に変換して、Hugo で
ビルドします。公開は GitHub Actions（`.github/workflows/pages.yml`）が行い、
`main` への push で公開されます（Pages の Source は「GitHub Actions」です。
旧 `deploy` ブランチは公開経路ではありません）。

## リポジトリ構成と役割

| 対象 | 役割 |
|------|------|
| `all-posts.org` | 記事の元になるファイルです。全記事を subtree として 1 ファイルに入れます |
| `content/` | ox-hugo の生成物です。Git 管理下ですが、直接編集しません |
| `Makefile` | 記事の検証（`verify` / `verify-build`）と、Hugo・テーマの更新 |
| `prepare-content.sh` | 生成後の画像同期とカバー画像の配置。ビルドと git 操作はしません |
| `deploy.sh` | `prepare-content.sh` を呼んだあと、`hugo --minify` でビルドできるかを確認します。git 操作はしません |
| `.github/workflows/pages.yml` | push をトリガーにしたビルドと公開 |
| `config/_default/` | Hugo / Blowfish の設定（下記「Config 管理方針」） |
| `go.mod` / `go.sum` | Blowfish テーマの版はここで決まります（Hugo Modules、リリースタグに固定）。テーマ本体はリポジトリに置きません。ローカルと CI に Go が必要です |
| `public/` | Hugo のビルド出力（Git 管理外） |

## 記事生成から公開まで

次の順に進めます。失敗した段階があれば、そこで止めて報告します。

```text
素材 → 1. 記事生成 → 2. 検証（make verify） → 3. make export
     → 4. ビルド確認（make verify-build） → 5. 表示確認 → 6. commit / push
```

| 段階 | 担当 | 操作 | 次へ進む条件 |
|------|------|------|--------------|
| 1. 記事生成 | エージェント | 下記「記事生成ルール」に従い、`all-posts.org` の `* blog` 直下に追加します | — |
| 2. 検証 | エージェント | `make verify` | `verify: ok` |
| 3. 書き出し | エージェント | `make export`（人は Emacs の `C-c C-e H H` / `H A` でもできます） | `content/post/<slug>/index.md` が更新される |
| 4. ビルド確認 | エージェント | `make verify-build` | 終了コード 0 |
| 5. 表示確認 | 人 | `hugo server --buildDrafts --disableFastRender`（http://localhost:1313） | 画像と表示に問題がない |
| 6. commit / push | 指示があったときだけ | `all-posts.org` と `content/` をコミットします | push 後、GitHub Actions が成功する |

- `make export` は、Emacs を画面なしで動かして全記事を書き出します。全記事の
  `lastmod` が更新されます。
- 保存時に自動で書き出す設定があれば、段階 3 の手動操作は不要です。
  新規記事は org-capture のテンプレート `b` からも作れます。
- Hugo のビルドが成功しても、画像の参照切れは分かりません。`make verify-build` は
  参照切れを調べますが、見た目は分からないので、段階 5 を省きません。

### 記事生成ルール

素材（ネタ、会話の内容、ラフな説明）を記事にするときのルールです。

**形式**

- `* blog` の直下に、`**`（レベル 2）の見出しで追加します。
- 状態は、指示がなければ `TODO` にします。公開済み・完結済みと素材に
  明記されている場合だけ `DONE` にし、見出しの次の行に
  `CLOSED: [YYYY-MM-DD Day HH:MM]` を入れます。`TODO` には CLOSED 行を
  入れません。迷ったら `TODO` にして、そのことを一言添えます。
- タグは、見出し行末の Org インラインタグで付けます。`EXPORT_HUGO_TAGS` は
  使いません。ハイフンは使えないため `_` にします（`Ox_Hugo` は、書き出し時に
  `Ox-Hugo` になります）。
- 見出し（CLOSED 行があればその次）の直後に、次の順で PROPERTIES を置きます。

  ```org
  ** TODO 記事タイトル :Emacs:Ox_Hugo:
  :PROPERTIES:
  :EXPORT_HUGO_BUNDLE: <slug>
  :EXPORT_FILE_NAME: index
  :EXPORT_HUGO_CUSTOM_FRONT_MATTER: :cover ""
  :EXPORT_DATE: <YYYY-MM-DD HH:MM:SS>
  :EXPORT_HUGO_CATEGORIES: <カテゴリ>
  :EXPORT_HUGO_LASTMOD:
  :END:
  ```

  `<slug>` は、`org-id-new` などで作る UUID か短いハッシュで、既存の記事と
  重ならないものにします。`EXPORT_FILE_NAME` は常に `index` です。
  `EXPORT_HUGO_LASTMOD` は空欄にします（自動で設定されます）。

**文体と内容**

- フランクな一人称の「だ・である調」にします。
- 素材にない感想、解釈、事実を書き足しません。
- 素材のコードや設定ファイルは、要約や言い換えをせず、漏れなく
  `#+begin_src <言語名>` 〜 `#+end_src` に入れます。
- AI の出力の引用は文体を変えず、`#+begin_quote` か Blowfish の details
  （`#+begin_export hugo` の中で `{{<details "見出し">}}` 〜 `{{</details>}}`。
  引数は位置引数です）で、引用と分かるようにします。
- `#+begin_quote` や `#+begin_src` などのブロックに、Org の見出し（行頭の
  `* `、`** ` など）を入れません。

**強調記法**

- 本文は Org 記法です: 太字 `*s*`、斜体 `/s/`、コード `=s=`、verbatim `~s~`。
- `#+begin_export hugo` の中だけは Markdown 記法です: 太字 `**s**`、
  斜体 `*s*`。混ぜないでください。
- 全角文字に接した `=s=`、`~s~`、`*s*` は、効かないことがあります。前後に
  半角空白などを入れます。

### 検証の内容

検証には、独自のスクリプトを作らず、既にある道具を使います。

`make verify`（書き出しの前）:

| 道具 | 見るもの |
|------|----------|
| `.emacs.d/scripts/check_emphasis.py` | 効かない Org 強調記法 |
| `org-lint`（Org 標準） | ドロワー、リンク、脚注、ブロックなどの Org の指摘 |
| `grep` と `uniq` | `EXPORT_HUGO_BUNDLE` の重複 |
| ox-hugo（`make verify-export`） | 試しに書き出して出るエラー（解決できないリンクなど） |

試し書き出しは、全記事を `.git/verify-export/` に書き出します。`content/` は
変えません。普段の Emacs の設定は読み込まないので、出力の中身は段階 3 の
書き出しと同じとは限りません。`content/` を更新するのは段階 3 です。
ox-hugo は `~/.cache/emacs/straight/build-*` のものを使います。場所を変える
ときは `make verify STRAIGHT_BUILD=<ディレクトリ>` とします。

古い記事には指摘が残っているため、`make verify` は **HEAD の内容より増えた
指摘** だけを失敗にします。コミット済みの内容は検査の基準になるので、記事は
コミットする前に検証します。指摘を消すためだけに、古い記事を書き換えないで
ください。

`make verify-build`（書き出しの後）は、`make verify`、`./deploy.sh`（画像の同期と
`hugo --minify`）、画像の参照切れの確認の順に実行します。参照切れの確認は、
既にある道具がないため `check_images.py` で行います（独自のスクリプトを作らない
方針の例外です）。出力した HTML の `<img>` のうち、自サイトの画像が対象です。

- 強調記法の検査の元になるファイルは `.emacs.d/org/tools.org` です。このリポジトリに
  複製しません。変更するときは `tools.org` を直し、`.emacs.d` で
  `make tangle` します。
- 参照先は `~/.emacs.d` です。変えるときは
  `make verify EMACS_D_ROOT=<ディレクトリ>` とします。
- 道具が見つからない、実行できない場合は、検証済みと報告しないでください。
- 検証はローカルだけで行います。GitHub Actions には `.emacs.d` がありません。
- 上の「記事生成ルール」のうち、プロパティの順序や CLOSED 行は自動では
  検査しません。生成した記事を読んで確かめます。

## Config 管理方針(config/_default/)

`config/_default/` は Blowfish テーマの初回セットアップ時に
テーマ（Hugo Modules）の `config/_default/` から**コピーして自サイト用にカスタマイズ
したもの**であり、テーマ更新のたびに上書きされる派生物ではありません。
各ファイルの役割は次のとおりです。

| ファイル              | 用途                              |
|-----------------------|-----------------------------------|
| `hugo.toml`           | サイト全体設定（`timeout = "120s"`。外部取得の遅れで CI が落ちるのを避けます） |
| `module.toml`         | Blowfish テーマの import 設定（Hugo Modules。コピー元はなく自サイト固有） |
| `params.toml`         | Blowfish テーマ設定                |
| `languages.en.toml`   | 言語・著者情報                     |
| `menus.en.toml`       | ナビゲーション                     |
| `markup.toml`         | Markdown / syntax highlight        |

**テーマが更新されても、サイト固有のカスタマイズを失わないためのルール:**

1. テーマの `config/_default/*` を `config/_default/` へ丸ごと上書きコピー
   しないでください。丸ごとコピーしてよいのは初回セットアップ時だけです。
2. テーマ更新後は必ず両者を diff し、増えたキーと変更された既定値だけを
   手で取り込みます。

   ```bash
   THEME_DIR=$(hugo config mounts | grep '"dir"' | grep blowfish | sed -E 's/.*"dir": "([^"]*)".*/\1/')
   diff -ru config/_default/ "$THEME_DIR/config/_default/"
   ```

   （`module.toml` は本サイト固有の import 設定なので、差があって当然です）
3. Hugo の min/max バージョン要件は、テーマの `config.toml` の
   `[module.hugoVersion]` にあります（テーマ側の
   `config/_default/module.toml` は v3 以降は空で、使われていません）。
   テーマ更新時は必ず確認し、ローカルの Hugo と CI
   （`.github/workflows/pages.yml` の `HUGO_VERSION`）の両方を範囲内に
   そろえます。
4. Blowfish の新しい機能を使うときは、テーマの `exampleSite/` の設定例を
   参照して、該当するキーを `params.toml` などに追記します。

**自サイトの `config/_default/` を優先します**。テーマ更新時は差分だけを選んで
取り込み、この向きを逆にしないでください（詳細は README.md の
「テーマ管理（Hugo Modules）」。テーマ本体の場所は `hugo config mounts` の
`dir` です）。

## よく使うコマンド

```bash
make verify                                     # 記事の検証（書き出しの前）
make export                                     # 検証して content/ へ書き出し
make verify-build                               # ビルド確認（書き出しの後）
hugo server --buildDrafts --disableFastRender   # ローカル開発サーバ
./prepare-content.sh                            # 画像同期とカバー配置（./deploy.sh はビルド確認も行う）
```

- `content/` を生成・更新したら、commit の前に必ず `./prepare-content.sh` を
  実行します（`make verify-build` は中で実行します）。

## 変更時の注意事項

- **`content/` を直接編集しないでください。** 編集元は `all-posts.org` です。
- `resources/_gen/` と `public/` は Git 管理下に置きません（`.gitignore` で
  除外済みです）。
- 記事は `content/post/<slug>/index.md` という Page Bundle で出力されます。
  カバー画像は `prepare-content.sh` が配置します（詳細は README.md の
  Writing Workflow / Deploy）。
- 画像ファイルは、拡張子と実際の形式を一致させてください。違うと Hugo の
  `.Resize` がビルド全体を失敗させます。
- **Hugo 本体を更新する前** に、テーマの `config.toml` の
  `[module.hugoVersion]` の `max` を確認します。`max` を超える版には上げません
  （範囲外でも警告なしでビルドできるため、気づきにくいです）。手順は
  README.md の「Hugo 更新時の確認」です。版数は、テーマの `config.toml`
  に書かれた値に合わせます（README.md と `pages.yml` の記載は転記です）。
- **ローカルの Hugo は Go でビルドした特定の版** です（`~/.local/bin/hugo`、
  2026-12-04 時点で 0.170.1）。`brew install hugo` で入れ直さないでください。
  版と互換性の確認は `make update-check`（読み取りのみ）、更新は
  `make update`（commit はしません）です。テーマ設定の差分
  （`make update-config`）は表示するだけで、`config/_default` への反映は人が
  判断します。
- **テーマはタグに固定します。** 更新は
  `hugo mod get github.com/nunocoracao/blowfish/v3@vX.Y.Z` で行い、`-u` や
  `@main` は使いません。切り戻しは `go.mod` / `go.sum` を git で戻します。
  `go.sum` の `checksum mismatch` は、原因を確認するまで上書きしないで
  ください。手順は README.md の「Blowfish テーマを最新に更新する手順」です。
- リポジトリは **iCloud Drive の同期対象外**（`$HOME/Projects` 配下など）に
  置きます。同期の競合コピーが原因で、記事の画像が広く壊れた事故があります
  （README.md の Known Issues）。
- **カスタムドメインの DNS 設定**（2026-09-21 修正済み。詳細は README.md の
  Known Issues）: `www.ty07.net` は `ac1965.github.io` への CNAME、apex
  （`ty07.net`）は GitHub Pages の 4 つの A レコード
  （`185.199.108/109/110/111.153`）で、どちらも Cloudflare のプロキシは
  **意図的に無効（DNS only）** です。有効にする提案や変更をしないでください。
  `ty07.net` ゾーンには iCloud のカスタムメールドメイン（MX / SPF / DKIM /
  `apple-domain` の TXT）があるため、ネームサーバーの委任先とメール関連の
  レコードは絶対に変更しないでください。

## コミットと公開

- commit、push、公開の操作は、指示があるときだけ行います。
- コミットメッセージは、`fix:` / `feat:` / `docs:` / `chore:` などの
  Conventional Commits 形式で、日本語で書きます。
