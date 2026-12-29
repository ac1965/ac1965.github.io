# No Good Father
**Author:** YAMASHITA, Takao

[Hugo](https://gohugo.io/) と [Blowfish](https://blowfish.page/) テーマで構築した個人ブログです。
記事は Emacs の [Org-mode](https://orgmode.org/) と [ox-hugo](https://ox-hugo.scripter.co/) で作成します。

# 目次
- [Requirements](#requirements)
- [Installation](#installation)
- [テーマ管理（Hugo Modules）](#テーマ管理hugo-modules)
- [Writing Workflow](#writing-workflow)
- [Local Development](#local-development)
- [Configuration](#configuration)
- [Blowfish テーマについて](#blowfish-テーマについて)
- [Deploy](#deploy)
- [Known Issues / 運用上の注意](#known-issues--運用上の注意)

# Requirements

| ツール | バージョン | 備考 |
| --- | --- | --- |
| [Hugo](https://gohugo.io/installation/) | テーマの `config.toml` の `[module.hugoVersion]`（`min`〜`max`）の範囲内の extended 版。現行は 0.167.0〜0.170.1（[Hugo 更新時の確認](#hugo-更新時の確認) 参照） | 本環境では Go でビルドした特定の版を `~/.local/bin` に置いています（Homebrew 版の hugo は uninstall 済み。[Hugo 更新時の確認](#hugo-更新時の確認) 参照） |
| [Go](https://go.dev/) | 最新 | Hugo Modules（テーマ取得）に必要。`brew install go` |
| [Git](https://git-scm.com/) | 任意 | バージョン管理 |
| [Emacs](https://www.gnu.org/software/emacs/) | ≥ 29 | 記事執筆用 |
| [ox-hugo](https://ox-hugo.scripter.co/) | 最新 | Org → Hugo Markdown |
| [mmdc](https://github.com/mermaid-js/mermaid-cli) | 任意 | Mermaid 図の生成 |
| `~/.emacs.d` | - | 記事の検証（`make verify`）で `scripts/check_emphasis.py` を使います |

# Installation

## 1. Hugo サイトの作成

```bash
hugo new site mysite
cd mysite
git init
```

**重要**: サイトのルートディレクトリは *iCloud Drive
（「デスクトップと書類フォルダ」の同期対象、すなわち `$HOME/Documents` や
`$HOME/Desktop` 配下）に置かないでください。過去にこれが原因で同期競合コピー
（例: `cover 2.jpg`）が自動生成され、`prepare-content.sh` の既存ファイル判定を
すり抜けて画像が壊れる事故が起きました（詳細は
[Known Issues](#known-issues--運用上の注意) を参照）。`$HOME/Projects/<repo>/mysite`
のような、iCloud同期対象外の場所に置いてください。

## 2. Blowfish テーマを Hugo Modules として追加

```bash
hugo mod init github.com/<user>/<repo>
hugo mod get github.com/nunocoracao/blowfish/v3@vX.Y.Z   # リリースタグを指定
```

`config/_default/module.toml` に import を書きます（`hugo.toml` の `theme`
は書かない）。

```toml
[[imports]]
  path = "github.com/nunocoracao/blowfish/v3"
```

## 3. テーマ設定ファイルのコピー

```bash
THEME_DIR=$(hugo config mounts | grep '"dir"' | grep blowfish | sed -E 's/.*"dir": "([^"]*)".*/\1/')
cp "$THEME_DIR"/config/_default/{hugo,params,languages.en,menus.en,markup}.toml config/_default/
```

（`module.toml` はコピーしない。上記の import 設定を使う。）
このコピーは初回セットアップ時のみです。テーマ更新時の設定反映は
[テーマ管理](#テーマ管理hugo-modules) を参照してください。

## 4. Emacs パッケージのインストール

`straight.el` を利用します（`orgx-export.el` で設定済みです）。

```emacs-lisp
M-x straight-pull-all
```

ox-hugo がロードされていることを確認します。

```emacs-lisp
M-: (featurep 'ox-hugo)  ; => t
```

# テーマ管理（Hugo Modules）

Blowfish テーマは **Hugo Modules（`go.mod`）** で管理されています。
テーマの版は `go.mod`（版）と `go.sum`（ハッシュ検証）で決まります。
`themes/` ディレクトリや Git submodule は使いません（2026-12 に submodule から
移行。移行前は `themes/blowfish` をリリースタグに固定した submodule でした）。
テーマ本体は Hugo が自分のキャッシュ（`hugo config` の `cachedir`）に取得します。

- `go.mod` / `go.sum` — テーマの版。**コミットします**
- `config/_default/module.toml` — テーマを import する設定
- Go が必要です（ローカル・CI とも）。`brew install go`

## 初回 clone 時

```bash
git clone https://github.com/<your-repo>.git
cd <your-repo>
hugo mod get        # go.mod に従ってテーマを取得（hugo の実行時にも自動取得）
```

## テーマ本体のファイルを見る場所

テーマの `config.toml` や `exampleSite/` を読みたいときは、Hugo が取得した
テーマのディレクトリを参照します（版ごとに別ディレクトリ）。

```bash
THEME_DIR=$(hugo config mounts | grep '"dir"' | grep blowfish | sed -E 's/.*"dir": "([^"]*)".*/\1/')
echo "$THEME_DIR"
cat "$THEME_DIR/config.toml"
```

## Blowfish テーマを最新に更新する手順

Blowfish は SemVer タグ（`vX.Y.Z`）を `main` ブランチ上のコミットに直接
打つ運用です。本リポジトリでは**リリースタグを指定して更新**します
（`@main` や `-u`（最新）は、未リリースのコミットに進むので使いません）。

### 1. 現在の版を記録（切り戻し用）

```bash
grep blowfish go.mod        # 例: github.com/nunocoracao/blowfish/v3 v3.11.0
```

### 2. 新しいタグを確認して更新

```bash
# 取得可能なタグ（新しい順）
git ls-remote --tags --refs --sort=-v:refname https://github.com/nunocoracao/blowfish.git | head -5
hugo mod get github.com/nunocoracao/blowfish/v3@v3.12.0   # 例。選んだタグ
grep blowfish go.mod                                       # 意図した版か確認
```

リリースノート（[Changelog](https://github.com/nunocoracao/blowfish/releases)）
も確認し、破壊的変更がないかを見ます。

### 3. 設定ファイルの差分を確認

テーマ側 `config/_default/` に新しいキーが増えていないか必ず diff します。
差分があれば自サイトの `config/_default/` に手動でマージしてください
（上書きコピーはしないでください。ローカルのカスタマイズが失われます）。
`module.toml` は本サイト固有（テーマの import 設定）なので、テーマ側と
差があって当然です。

```bash
THEME_DIR=$(hugo config mounts | grep '"dir"' | grep blowfish | sed -E 's/.*"dir": "([^"]*)".*/\1/')
diff -ru config/_default/ "$THEME_DIR/config/_default/"
```

### 4. Hugo バージョン要件を確認

Hugo の min/max バージョン要件は、テーマの `config.toml` の
`[module.hugoVersion]` で管理されています。`min` が上がっていないか、
ローカルの Hugo が `max` を超えていないかの両方を確認し、必要ならローカルの
Hugo と CI 側を追随させます。範囲外だと `hugo` 実行時に
`Module "github.com/nunocoracao/blowfish/v3" is not compatible with this Hugo version`
という警告が出ます。

```bash
cat "$THEME_DIR/config.toml"
hugo version
```

CI（`.github/workflows/pages.yml`）の `HUGO_VERSION` もこの値に合わせて
更新してください（[Deploy](#deploy) 参照）。ここがズレると、ローカルでは
ビルドできるのに CI だけ失敗する事態になります。

### 5. ローカルビルドで検証してからコミット

```bash
hugo server --buildDrafts --disableFastRender
```

- `failed to extract shortcode` 等のエラーが出ないこと。
- WARN の deprecated 設定キーが増えていないこと（出ていれば
  [Configuration](#configuration) のファイルを合わせて修正）
- `Resize` 関連のエラー（`image: unknown format` 等）が出ないこと。
  拡張子と実データの形式が一致しない画像が紛れ込んでいる可能性がある
  （[Known Issues](#known-issues--運用上の注意) 参照）

問題なければコミットします：

```bash
git add go.mod go.sum config/_default
git commit -m "chore: update blowfish theme"
```

問題があれば、手順 1 で控えた版に戻します（`go.mod` / `go.sum` を
コミット前の状態に戻すだけです）：

```bash
git restore go.mod go.sum          # まだコミットしていない場合
# コミット済みなら: git revert <そのコミット>
```

## Hugo 更新時の確認

Hugo 本体を**先に上げる場合**は、テーマの許容範囲を
先に確認します（テーマ更新時の確認は上記の手順 4）。Hugo はテーマの `max` を
超えても警告だけでビルドできてしまうことがあり、気づかないまま範囲外で
運用しがちです。

### make で確認・更新する

`Makefile` から `update-tools.sh` を呼べます。

| コマンド | 内容 |
| --- | --- |
| `make update-check` | Hugo・Blowfish の最新版、テーマの min/max、現在のローカル/CI の互換性、テーマ設定の差分を表示（読み取りのみ） |
| `make update-config` | テーマの `config/_default` の差分だけを確認（`FROM=3.6.0 TO=3.11.0` で版を指定。既定は現在 → 最新） |
| `make update-blowfish` | Blowfish を最新タグへ（`go.mod` / `go.sum`） |
| `make update-hugo` | Hugo を目標版へ（`~/.local/bin`。Go でビルドするので数分） |
| `make update` | 上の 2 つ + `pages.yml` / README.md の版数の転記更新 + `hugo --minify` の確認 + テーマ設定の差分表示 |

Hugo の目標版は「Hugo の最新版」と「最新テーマの `max`」の小さい方です
（最新の Hugo がテーマの `max` を超えるときは上げずに留め、警告を表示）。
目標がテーマの `min` を下回る場合は更新しません。commit・push はしません。

**テーマ設定の差分（`config/_default`）**は、「サイト対テーマ」ではなく
「旧タグ対新タグ」のテーマ設定を比べ、サイトの設定と突き合わせて表示します
（書き換えはしません。採否は人が決めます）。

| 分類 | 意味 |
| --- | --- |
| 新規 | 新タグで増えたキー（コメントアウトされた選択肢を含む）。サイトに未記載か、設定済みかも表示 |
| 既定値変更 | 旧→新で既定値が変わったキー。**★追随候補**＝サイトが旧既定値のまま、追随済み、サイト独自の値（維持）、サイト未記載（新既定が効く）に分類 |
| 削除 | 新タグで無くなったキーをサイトが使っている場合（非推奨の可能性） |
| その他の変更行 | キーとして解釈できない行（`{ ... }` の配列要素など）の変更。目視で確認 |

`make update` の後は `git diff` と、★の項目を確認し、必要なものだけ
`config/_default` に反映してから commit してください。

### 手動で行う場合

1. 上げる前にテーマの `config.toml` の `min`/`max` を確認する
2. 新しい Hugo が `max` を超える場合は、テーマ側が対応版を出すまで
   上げない。Homebrew は最新版しか入れられない（`brew install hugo` /
   `brew upgrade` は範囲外の版になりうる）ので、本サイトでは Homebrew 版を
   使わず、範囲内の特定版を Go でビルドして `~/.local/bin` に入れる
   （extended 版。ビルドに数分かかります）。`which -a hugo` が
   `~/.local/bin/hugo` だけを指すこと（Homebrew 版が残っていると
   `/opt/homebrew/bin` が優先される）

   ```bash
   CGO_ENABLED=1 GOBIN=$HOME/.local/bin go install -tags extended github.com/gohugoio/hugo@v0.170.1
   ~/.local/bin/hugo version
   ```

   **本環境の現状（2026-12-04）**: `~/.local/bin/hugo` が 0.170.1（extended）、
   Homebrew 版（0.171.0）は uninstall 済み。`which -a hugo` が
   `~/.local/bin/hugo` だけを指し、互換性の警告が出ないことを確認します。
   テーマが新しい Hugo に対応したら、`go install` で新しい版を同じ場所に
   上書きする。`~/.local/bin/hugo` を消すと `hugo` コマンド自体がなくなります
3. すでに範囲外になっている場合は、CI の `HUGO_VERSION` を範囲内に固定
   したまま、ローカルの `hugo --minify` と CI のビルド結果に差が出ないか
   確認する（`hugo version` で現状を把握）
4. 範囲内で上げた場合は、`hugo version`・`HUGO_VERSION`・Requirements の
   版数を揃える

```bash
hugo version
grep HUGO_VERSION .github/workflows/pages.yml
```

## 状態確認

```bash
hugo mod graph      # 取り込んでいるモジュールと版
grep blowfish go.mod
```

## よくあるトラブル対処

モジュールの取得に失敗する、キャッシュが壊れた場合：

```bash
hugo mod clean --all   # Hugo のモジュールキャッシュを削除
hugo mod get           # 再取得
```

`go.sum` の不一致（`checksum mismatch`）が出た場合は、テーマのタグが
付け替えられた可能性があるため、**原因を確認するまで `go.sum` を
上書きしないでください**。

# Writing Workflow

すべての記事は **Org-mode** で作成し、ox-hugo で Markdown に変換します。

## ディレクトリ構成

```text
all-posts.org（記事の元になるファイル。1 ファイルに全記事を subtree で格納）

content/ （ox-hugo で生成。Git 管理下。直接編集しない）
├── about/
│   └── index.md              ← Page Bundle
└── post/
    └── <slug>/
        ├── index.md          ← 記事本体（Page Bundle）
        ├── cover.jpg         ← prepare-content.sh が自動配置
        └── (記事内の画像等)   ← Page Resource
```

すべての記事は Page Bundle（`<slug>/index.md`）形式です（2026-07-30 に一括移行、
コミット `c71d7f32`）。本文や front matter から参照する画像は、同じディレクトリに
置けば Blowfish から Page Resource として認識されます。カバー画像は
`prepare-content.sh` が配置します（[Deploy](#deploy) 参照）。

## 記事の書き方

記事は `all-posts.org` の `* blog` の直下に、`**` の見出しで追加します。

```org
,** TODO 記事タイトル :Emacs:Ox_Hugo:
:PROPERTIES:
:EXPORT_HUGO_BUNDLE: <slug>
:EXPORT_FILE_NAME: index
:EXPORT_HUGO_CUSTOM_FRONT_MATTER: :cover ""
:EXPORT_DATE: 2026-03-15 21:00:00
:EXPORT_HUGO_CATEGORIES: tech
:EXPORT_HUGO_LASTMOD:
:END:
```

- `<slug>` は、`org-id-new` などで作り、ほかの記事と重ならないものにします。
- タグは見出し行に付けます（`EXPORT_HUGO_TAGS` は使いません）。
- `EXPORT_DATE` を空にしたまま公開すると、カバー画像が配置されません。
- 下書きを AI に作らせるときのルールは、[AGENTS.md](AGENTS.md) の
  「記事生成ルール」にまとめています。

## 検証から公開まで

| 順 | 操作 | 内容 |
| --- | --- | --- |
| 1 | `make verify` | `all-posts.org` を検査します（書き出しの前） |
| 2 | `make export` | `make verify` のあと、`content/` へ書き出します |
| 3 | `make verify-build` | `make verify`、`./deploy.sh`（画像の同期と Hugo ビルド）、画像の参照切れの順に確認します |
| 4 | `hugo server --buildDrafts --disableFastRender` | ブラウザで表示と画像を確認します |
| 5 | ステージ → commit → push → CI の確認 | `main` への push で公開されます（[手順](#commitpushci-の確認)） |

`make verify` は、次を調べます。

- 効かない Org 強調記法（`~/.emacs.d/scripts/check_emphasis.py`）
- Org の指摘（`org-lint`）
- `EXPORT_HUGO_BUNDLE` の重複
- ox-hugo の書き出しエラー（解決できないリンクなど）

最後の項目は、全記事を `.git/verify-export/` へ試しに書き出して調べます
（`make verify-export` で単独でも実行できます）。`content/` は変えないので、
公開前の書き出し（順 2）は別に必要です。

`make export` は、Emacs を画面なしで動かして全記事を書き出すので、全記事の
`lastmod` が更新されます。

古い記事には指摘が残っているため、失敗にするのは **HEAD の内容より増えた指摘**
だけです。そのため、記事はコミットする前に検証します。`.emacs.d` の場所を
変えるときは `make verify EMACS_D_ROOT=<ディレクトリ>` とします。検証はローカル
だけで行い、GitHub Actions では行いません。

## commit、push、CI の確認

記事の元原稿（`all-posts.org`）、生成物（`content/`）、素材（`assets/`）は、
同じコミットにまとめます。次の 1 行で、ビルド確認から CI の確認まで進みます。

```bash
./deploy.sh && git add all-posts.org content assets && gen-commit-msg.sh --commit && ./push-and-watch.sh
```

| コマンド | 内容 |
| --- | --- |
| `./deploy.sh` | 画像の同期とカバー画像の配置をして、`hugo --minify` でビルドできるか確認します |
| `git add all-posts.org content assets` | 記事の元原稿、生成物、画像などの素材（`assets/`）だけをステージします |
| `gen-commit-msg.sh --commit` | ステージした差分からコミットメッセージを作り、コミットします |
| `./push-and-watch.sh` | push して、GitHub Actions のビルドと公開が終わるまで見届けます |

`gen-commit-msg.sh` は、このリポジトリの外（`~/.local/bin`）にあるスクリプト
です。何も指定しないとローカルの Magnitude を使うので、先に起動しておきます。

途中で失敗すると、そこで止まります。コミットする変更がないときは、
`gen-commit-msg.sh` で止まります。CI の結果は
[Actions のページ](https://github.com/ac1965/ac1965.github.io/actions)でも確認できます。

失敗した場合は、次のコマンドで原因を確認します。

```bash
gh run view --log-failed
```

直して commit し、もう一度 push します。成功するまで、公開中のサイトは前の版の
ままです。成功したら、公開されたページを開いて表示を確認します。

## 四季のカバー画像の差し替え

Claude Code で `/seasonal-cover` を実行すると、`assets/img/cover/seasonal/` の
画像を差し替えられます。手順は
[.claude/commands/seasonal-cover.md](.claude/commands/seasonal-cover.md) に
あります。引数で、画像のフォルダや希望する内容を指定できます。

## Export コマンド

| 操作 | キーバインド | 説明 |
| --- | --- | --- |
| 新規投稿作成 | `C-c c b` 相当 | org-capture で投稿作成（テンプレート `b`） |
| サブツリー export | `C-c C-e H H` | 現在の subtree を export |
| 全体 export | `C-c C-e H A` | Org ファイル全体を export |

ターミナルからは `make export` で全体を書き出せます。

保存時（または capture 確定時）に `org-hugo-export-wim-to-md` が自動実行される
設定になっている場合は、手動の export は不要です。

# Local Development

## 開発サーバ起動（draft 含む）

```bash
hugo server --buildDrafts --disableFastRender
```

Open: <http://localhost:1313>

テーマ（Blowfish）の更新手順は [テーマ管理](#テーマ管理hugo-modules) に統一しています。

## よく使う Hugo コマンド

```bash
# 本番ビルド（CI と同じ）
hugo --minify

# バージョン確認
hugo version
```

# Configuration

設定ファイルは `config/_default/` に置きます。

| ファイル | 用途 |
| --- | --- |
| `hugo.toml` | サイト全体設定（`timeout = "120s"` を含む） |
| `module.toml` | Blowfish テーマの import 設定（Hugo Modules。[テーマ管理](#テーマ管理hugo-modules) 参照） |
| `params.toml` | Blowfish テーマ設定 |
| `languages.en.toml` | 言語・著者情報 |
| `menus.en.toml` | ナビゲーション |
| `markup.toml` | Markdown / syntax highlight |

`hugo.toml` の `timeout`（ページ描画の上限。既定 30s）は 120s にしています。
`blowfish-shortcode-reference` 記事が `codeberg` / `forgejo` / `gitea` /
`webcard` 等のショートコードでビルド時に外部サーバへ取得しに行くため、
相手の応答が遅いと CI がタイムアウトで失敗するのを避ける目的です
（取得に失敗しても警告のみでビルドは続きます）。

# Blowfish テーマについて

[Blowfish](https://blowfish.page/) は [Nuno Coração](https://nunocoracao.github.io/) が開発する
Hugo 向けの高機能テーマです。本サイトでは Hugo Modules（`go.mod`）で
取り込んでいます（導入・更新手順は [テーマ管理](#テーマ管理hugo-modules) を参照）。

## リンク

| 用途 | URL |
| --- | --- |
| 公式サイト | <https://blowfish.page/> |
| ドキュメント | <https://blowfish.page/docs/> |
| GitHub リポジトリ | <https://github.com/nunocoracao/blowfish> |
| Changelog | <https://github.com/nunocoracao/blowfish/releases> |

## バージョン運用上の注意

Blowfish は SemVer タグ（`vX.Y.Z`）を `main` ブランチ上のコミットに直接
打つ運用です。本リポジトリでは、テーマを**リリースタグに固定**して
運用します（更新は `hugo mod get github.com/nunocoracao/blowfish/v3@vX.Y.Z`）。

- 現在の版は `go.mod` で分かります。`go.mod` / `go.sum` を git で戻せば
  そのまま切り戻しになります（手順は
  [テーマ管理](#テーマ管理hugo-modules) の更新手順内に記載）
- `hugo mod get -u` や `@main` は、未リリースのコミットに進むので使いません
- Hugo の min/max バージョンは、テーマの `config.toml` の
  `[module.hugoVersion]` で管理されます（テーマ側の
  `config/_default/module.toml` は v3 以降空ファイルで未使用。本サイトの
  `config/_default/module.toml` はテーマの import 設定で、別物）。更新の都度、ローカルとCI（[Deploy](#deploy) の
  `HUGO_VERSION`）の両方を `min`〜`max` の範囲に収める必要があります。
  **版数はこの `config.toml` に書かれた値に合わせます**。他の文書・ワークフロー内の
  版数表記は転記なので、テーマ更新時に一緒に直します

## 本サイトで使用している主な機能

| 機能 | 設定/実体 |
| --- | --- |
| カラースキーム・レイアウト | `config/_default/params.toml` |
| 記事カバー画像 | 各記事ディレクトリの `cover.*`（`prepare-content.sh` が自動配置） |
| `carousel` 等の shortcode | テーマの `layouts/shortcodes/` 内蔵ショートコード |
| 多言語設定の土台 | `config/_default/languages.en.toml`（英語のみ運用） |

新しい Blowfish の機能（追加ショートコード・新規 params 項目など）を使う場合は、
テーマ更新後にテーマの `exampleSite/` 配下のサンプル設定（場所は
[テーマ管理](#テーマ管理hugo-modules) 参照）を参照すると
該当する `params.toml` のキーを確認しやすくなります。

# Deploy

> 2026-09-21 に、公開の仕組みをローカルの手動デプロイ（`deploy.sh` がビルドから
> `deploy` ブランチへの push まで行う方式）から、GitHub Actions でのビルド・公開へ
> 移行しました。2026-12-04 時点で、Pages の Source は「GitHub Actions」
> （Pages API の `build_type` が `workflow`）で、`main` への push で公開されます。

## 公開の全体像

1. Org-mode（`all-posts.org`）で執筆し、公開する見出しを `DONE` にします
2. ox-hugo で `content/post/` を生成します
3. `prepare-content.sh` で画像を同期し、カバー画像を配置します
4. `all-posts.org` と `content/` を commit して push します（手動です。
   どちらも Git 管理下のファイルです）
5. push をきっかけに GitHub Actions（`.github/workflows/pages.yml`）が Hugo で
   ビルドし、GitHub Pages へデプロイします

## GitHub Actions（`.github/workflows/pages.yml`）

`main` への push（または手動実行）で、Go と Hugo（`HUGO_VERSION`、extended 版）を
用意して `hugo --minify` を実行し、`public/` を GitHub Pages へデプロイします。
詳しい内容は、ワークフローのファイルを見てください。

`HUGO_VERSION` はテーマ更新時に変わる、テーマの `config.toml` の
`[module.hugoVersion]` の `min`〜`max` 要件に必ず追随させてください
（[テーマ管理](#テーマ管理hugo-modules) 参照）。放置すると、
ローカルビルドは通るのに CI だけ失敗する原因になります。

このワークフローが公開として機能するには、リポジトリの
Settings > Pages > Build and deployment > Source が「GitHub Actions」で
ある必要があります（切り替え済みです）。

## 手動ビルド（ローカルでの確認用）

```bash
hugo --minify
# 出力先: ./public/（Git管理対象外のまま）
```

## prepare-content.sh / deploy.sh

> 2026-09-21 に、ビルドと push まで行っていた一括スクリプトから、
> `prepare-content.sh`（画像同期・カバー配置のみ）を分離しました。`deploy.sh` は
> `prepare-content.sh` を呼んだあと、`hugo --minify` でビルドできるかを一時
> ディレクトリで確認します。commit と push は行いません（`PROJECTS_ROOT`、
> `PUBLIC_DIR`、`--dry-run` は廃止しました）。

`prepare-content.sh` は、`content/post/` が生成済みであることを前提に、画像の
同期とカバー画像の自動配置だけを行います。

### 使い方

```bash
cd ~/Projects/<repo>/mysite
./deploy.sh              # prepare-content.sh のあと、ビルドも確認する
# 画像同期とカバー配置だけなら
./prepare-content.sh
```

処理が終わったあとの commit と push は、
[commit、push、CI の確認](#commitpushci-の確認)の手順で行います。

### オプション

| オプション | 説明 |
| --- | --- |
| `--skip-cover` | カバー画像の自動配置をスキップする |
| `--force` | 同期競合ファイル（後述）を検出しても処理を続行する |
| `--help` / `-h` | 使い方を表示 |

旧版にあった `--dry-run` は廃止しました。ビルドと push がスクリプトから
無くなり、スキップする対象が無くなったためです。

### 処理の流れ

1. **Pre-flight checks** — `rsync` の存在と `content/post/` の存在を確認。
   加えて、`content/post/` 配下に `"foo 2.jpg"` のような同期競合コピー
   らしき命名のファイルがないか走査し、見つかれば `--force` 指定がない限り
   処理を中断します
2. **Syncing post-local assets** — `assets/img/post-assets/<slug>/` の
   実ファイルを `content/post/<slug>/` へ `rsync` で同期します
3. **Placing cover images** — カバー未設定の記事に、front matter の
   `date`／`publishDate` から読み取った公開月ベースでカバー画像を配置します。
   - 冪等: 既存の `cover.*` に加え、`cover 2.jpg` のようなスペース・
     ハイフン区切りの亜種も「既存扱い」として上書きしません
   - front matter の日付が解析できない記事は、実行時点の月への
     フォールバックを **行わず** スキップし、最後に警告として一覧表示します     （季節画像が記事ごとの公開日と無関係に同一化するバグの再発防止）

途中でエラーが出た場合、実行は各ステップの `abort` で即座に中断されます
（`set -euo pipefail`）。`carousel` shortcode 未検出のようなビルドエラーは
[テーマ管理](#テーマ管理hugo-modules) の「Blowfish テーマを最新に更新する手順」で
案内している設定差分確認が漏れているケースが多いので、あわせて確認してください。

# Known Issues / 運用上の注意

## iCloud 同期競合によるカバー画像破損（2026-03 発生・対策済み）

サイトを `$HOME/Documents` 配下に置いていた時期、iCloud の同期デーモンが
編集中のファイルを競合と誤判定し、`"cover 2.jpg"` のような名前のファイルを
自動生成する事象が発生しました。これが `deploy.sh`（当時）のカバー画像存在
チェック（`cover.*` のみに一致するグロブ）をすり抜け、正規の `cover.jpg`
と重複配置され、結果としてカバー画像が季節画像で無差別に上書きされる
不具合を引き起こしていました。

さらに調査の過程で、2026-03-21 の単一コミットで *46記事のうち
ほぼ全部の本文・カバー画像・記事内画像が誤って一括削除されていた*
ことが判明しました。この削除は3ヶ月半以上気づかれないまま放置されていました。
Git 履歴の直前コミットから該当ファイルを `git show <commit>:<path>`
で復元し、事なきを得ています。

**対策として実施済み**:
- サイトルートを iCloud 同期対象外の `$HOME/Projects` 配下へ移動
- `deploy.sh` の既存カバー判定を拡張し、亜種ファイル名も検出
- `deploy.sh` に同期競合ファイルの事前検査（pre-flight check）を追加
- front matter 日付解析失敗時のフォールバック挙動を「実行時月で代用」
  から「スキップ＋警告」へ変更

## `resources/_gen/`・`public/` を誤って Git 管理下に置かない

いずれも Hugo のビルド成果物・キャッシュであり、`hugo` 実行のたびに
自動再生成されます。過去に誤ってコミットされていたことがあるため、
`.gitignore` に必ず含めてください。

```gitignore
resources/_gen/
public/
```

## 画像ファイルの拡張子と実データ形式の不一致に注意

画像を手動で配置・復元する際、拡張子だけを `.jpg` に変更して中身が
PNG のまま、といった不一致があると、Hugo の `.Resize` 処理が
`image: unknown format` でビルド全体を失敗させます。復元・移動の際は
必ず `file <path>` で実データの形式を確認し、拡張子と一致させてください。

## カスタムドメインが廃止済みGitHub IPを向いていた問題（2026-09-21 発見・対策済み）

`www.ty07.net`のDNS Aレコードが、何年も前に廃止されたGitHub Pagesの旧IPアドレス
（`192.30.252.153`／`192.30.252.154`）を指したままになっていました。実際に証明書を
確認すると`**.github.io`ではなく`**.github.com`——Pagesとは無関係な、GitHub本体側
のサーバーの証明書が返ってきており、これらのIPはもうPagesを指していませんでした。
2つのAレコードのうち片方だけが`proxied: true`（Cloudflareのプロキシ有効）に
なっていたため、公開DNSからはCloudflareのIPしか見えず、Cloudflareが独自の
証明書でHTTPSを肩代わりする形で表面上は問題なく閲覧できていました。

その裏でGitHub側は`www.ty07.net`のドメイン所有権を検証できておらず、専用の
Let's Encrypt証明書を発行できていませんでした。症状としては、リポジトリの
Settings > Pagesで「Enforce HTTPS」が「your domain is not properly configured
to support HTTPS」という理由でグレーアウトし続ける、という形で現れていました。

なお、この`ty07.net`のDNSゾーンには`ac1965@ty07.net`のiCloudカスタムメール
ドメイン（MX／SPF／DKIM）が生きて動いています。そのため「Cloudflareサービス
自体（ネームサーバーの委任）を外す」という選択肢は取らず、あくまで`www`の
1レコードだけをピンポイントで修正する方針にしました。

**対策として実施済み**:
- Cloudflare公式CLI（[flarectl](https://github.com/cloudflare/cloudflare-go/tree/v0/cmd/flarectl)）を導入し、
  `ty07.net`のDNS編集のみに権限を絞った一時APIトークン（有効期限7日）を発行、
  作業完了後に失効させました
- 廃止済みのAレコード2本を削除し、GitHub公式が推奨する
  `www` → CNAME → `ac1965.github.io`（プロキシなし・DNS onlyモード）に
  張り替えました
- GitHubが`www.ty07.net`専用のLet's Encrypt証明書を自動発行したことを確認し、
  APIで「Enforce HTTPS」を有効化しました。`http://`→`https://`の301リダイレクトも
  GitHub自身が返すようになったことを確認済みです
- メール関連のレコード（MX／SPF／DKIM／Appleドメイン確認用TXT）には
  一切手を触れていません

#### 追記：apex（wwwなしの`ty07.net`）側の警告も解消（同日中に対応）

`www`側を直した直後、GitHubリポジトリのSettings > Pagesに
「`ty07.net` is improperly configured — Domain does not resolve to the
GitHub Pages server (NotServedByPagesError)」という別の警告が出ていることに
気づきました。これは`www.ty07.net`をカスタムドメインに設定すると、GitHub Pagesが
「wwwなしでアクセスされた場合に`www`へリダイレクトできるか」を確認するために
apex（`ty07.net`）側のDNSもあわせてチェックするために出ます。調べたところ、
apexには元々AレコードもAAAAレコードも一切存在せず、単純に名前解決すらできない
状態でした（これは今回の一連の修正が原因ではなく、元々そうでした）。

サイトの主機能（`www.ty07.net`でのHTTPS配信）自体には影響しない、あくまで
「wwwを付け忘れてアクセスした人がリダイレクトされない」という体験上の問題
でしたが、ついでに解消しました。

**対策として実施済み**:
- 同じくスコープを絞った一時APIトークンを再発行し、`flarectl`でapexに
  GitHub Pages公式の4つのAレコード（`185.199.108.153`／`.109.153`／
  `.110.153`／`.111.153`、いずれもプロキシなし）を追加しました
- `www`側のCNAMEやメール関連レコードには一切変更を加えていません
- GitHubが`ty07.net`宛のHTTPSリクエストを`https://www.ty07.net/`へ
  301リダイレクトするようになったこと、Settings > Pagesの警告が
  「✓ DNS check successful」に変わったことを確認済みです

**教訓**: DNSプロキシ（Cloudflare等）を経由していると、配信自体は正常に見えて
いても、その裏でオリジン（この場合GitHub Pages）が実際に何を向いているかは
別問題として腐っていくことがあります。カスタムドメインの設定変更やトラブル調査を
行う際は、プロキシを経由しない状態（直接IPへの接続や`--resolve`オプションでの
確認）でオリジン側の実体を確認してください。

## 記事内画像（本文からレファレンスされる画像）について

2026-07-30 の Page Bundle 移行（[Writing Workflow](#writing-workflow) 参照）
により、ox-hugo 経由で生成した記事では、記事本文中の `<file:foo.jpg>`
のような画像参照も Page Resource として正しく認識されるようになりました。
ただし、`hugo` のビルドは画像参照切れをエラーとして
検出しないため、*ビルドが成功したからといって画像が正しく表示されている
とは限りません*。記事を大きく触った後は、実際に公開されたページを
目視で確認してください。参照切れは `make verify-build` でも調べられます
（出力した HTML の画像が対象です）。

# License

Content © YAMASHITA, Takao. All rights reserved.
Theme: [Blowfish](https://github.com/nunocoracao/blowfish) — MIT License.
