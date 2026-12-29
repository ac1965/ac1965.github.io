# Makefile — org2hugo.py によるエクスポートと prepare-content.sh の実行をまとめる。
#
# 前提: org2hugo.py, deploy.sh, prepare-content.sh, all-posts.org と
# 同じディレクトリ（mysite/）に置く。
#
# 公開の仕組みが変わった点に注意:
#   旧: deploy.sh が preflight → sync_post_assets → place_covers →
#       build_site(hugo --minify) → sync_deploy_dir → commit_and_push まで
#       一括で行い、deploy ブランチへの push が公開そのものだった。
#   新: content/post/ は .gitignore 対象から外れ、Git 管理下に置く。
#       ローカルでは prepare-content.sh（sync_post_assets → place_covers）
#       までしか行わず、Hugo ビルドと GitHub Pages への公開は push を
#       トリガーに GitHub Actions（.github/workflows/pages.yml）が行う。
#       deploy.sh は prepare-content.sh を呼ぶだけの薄いラッパーになり、
#       --dry-run オプションは廃止した（build/push を分岐する対象が
#       もう無いため）。
# deploy.sh 自体は org2hugo.py を呼ばない（content/post が既に存在している
# 前提で動く）ため、Makefile 側で必ず org2hugo を先に実行する。

ORG_FILE     ?= all-posts.org
OUTDIR       ?= content/post
ASSET_DIR    ?= assets/img/post-assets
TZ_OFFSET    ?= +09:00
PYTHON       ?= python3
DEPLOY_FLAGS ?=

.PHONY: verify verify-build help deps update-check update-config update-blowfish update-hugo update org2hugo-check org2hugo deploy-check deploy check clean-content

.DEFAULT_GOAL := help

help:
	@echo "利用可能なターゲット:"
	@echo "  make verify          - $(ORG_FILE) を検査し、HEAD より増えた指摘があれば失敗する（ox-hugo の前）"
	@echo "  make verify-build    - ox-hugo の後に prepare-content.sh と Hugo ビルドで確認する"
	@echo "  make deps            - hugo/go/git/rsync/zsh/pandoc の有無を確認する"
	@echo "  make update-check    - Hugo/Blowfishの最新版とテーマのmin/max・互換性を確認する（読み取りのみ）"
	@echo "  make update-config   - テーマのconfig/_defaultの差分を確認する（FROM=旧版 TO=新版、既定は現在→最新）"
	@echo "  make update-blowfish - Blowfishを最新タグへ更新する（go.mod/go.sum）"
	@echo "  make update-hugo     - Hugoを目標版（最新とテーマmaxの小さい方）へ更新する（~/.local/bin）"
	@echo "  make update          - 上記2つ + pages.yml/README.mdの版数転記 + ビルド確認（commitはしない）"
	@echo "  make org2hugo-check  - org2hugo.py を --dry-run で実行（書き込みなし）"
	@echo "  make org2hugo        - org2hugo.py を実行して $(OUTDIR) を生成"
	@echo "  make deploy-check    - org2hugo実行後、prepare-content.sh を実行し、"
	@echo "                         さらにローカルで hugo --minify を試し、"
	@echo "                         push後にGitHub Actionsのビルドが通るかを事前確認する"
	@echo "  make deploy          - org2hugo実行後、deploy.sh(=prepare-content.sh)を実行する"
	@echo "                         （commit・pushは行わない。手動で行うこと）"
	@echo "  make check           - org2hugo-check + deploy.sh/prepare-content.shの構文チェックのみ"
	@echo "                         （hugoビルドは行わない、最速の確認）"
	@echo "  make clean-content   - $(OUTDIR) を削除する（要再生成。Git管理下のため誤って"
	@echo "                         commit・pushしないよう git status で確認してから使うこと）"
	@echo ""
	@echo "deploy.sh/prepare-content.sh へフラグを渡す場合: make deploy DEPLOY_FLAGS=--skip-cover"
	@echo ""
	@echo "公開は make deploy の後、git add content && git commit && git push で行う。"
	@echo "push後の実際のビルド・公開は GitHub Actions が行う(要: Pages Source切替)。"

## --- 記事の検証パイプライン（AGENTS.md「記事生成から公開まで」） --------
# 検査は既存の道具だけを使う: .emacs.d の check_emphasis.py と、Org 標準の org-lint。
# 古い記事の指摘が残っているため、HEAD の内容より「増えた」指摘だけを失敗にする。
EMACS_D_ROOT ?= $(HOME)/.emacs.d
VERIFY_BASE  := .git/verify-base.org
# 標準入力の Org 文書を org-lint にかけ、指摘の文面だけを出す（行番号は出さない）。
ORG_LINT     := emacs -Q --batch --eval "(progn (require 'org-lint) (with-temp-buffer (insert-file-contents (getenv \"LINT_FILE\")) (setq default-directory (file-name-as-directory (getenv \"PWD\"))) (org-mode) (dolist (r (org-lint)) (princ (concat (aref (cadr r) 2) \"\n\")))))"

verify: SHELL := /bin/bash
verify:
	@test -f "$(EMACS_D_ROOT)/scripts/check_emphasis.py" || { echo "check_emphasis.py がありません: $(EMACS_D_ROOT)" >&2; exit 2; }
	@git show HEAD:$(ORG_FILE) > $(VERIFY_BASE)
	@set -o pipefail; fail=0; \
	emphasis() { out=$$($(PYTHON) "$(EMACS_D_ROOT)/scripts/check_emphasis.py" "$$1" 2>/dev/null); test $$? -le 1 || return 2; printf '%s\n' "$$out" | sed -n -E 's/^  .*:[0-9]+: //p' | sort; }; \
	lint() { LINT_FILE="$$1" $(ORG_LINT) 2>/dev/null | sort; }; \
	for check in emphasis lint; do \
		old=$$($$check $(VERIFY_BASE)) || { echo "$$check を実行できません" >&2; exit 2; }; \
		new=$$($$check $(ORG_FILE)) || { echo "$$check を実行できません" >&2; exit 2; }; \
		added=$$(comm -13 <(printf '%s\n' "$$old") <(printf '%s\n' "$$new")); \
		if [ -n "$$added" ]; then echo "[$$check] 増えた指摘:"; printf '%s\n' "$$added"; fail=1; fi; \
	done; \
	dup=$$(grep '^:EXPORT_HUGO_BUNDLE:' $(ORG_FILE) | sort | uniq -d); \
	if [ -n "$$dup" ]; then echo "[bundle] 重複:"; printf '%s\n' "$$dup"; fail=1; fi; \
	test $$fail -eq 0 && echo "verify: ok"

# ox-hugo で書き出した後の検証。prepare-content.sh は content/ を更新する。
# Hugo の出力はメモリ上に作り、public/ は書き換えない。
verify-build: verify
	@test -z "$$(git status --porcelain -- $(ORG_FILE))" -o -n "$$(find $(OUTDIR) -name index.md -newer $(ORG_FILE) | head -1)" \
		|| { echo "$(ORG_FILE) を直したあと、書き出されていません。ox-hugo で書き出してください" >&2; exit 1; }
	./prepare-content.sh $(DEPLOY_FLAGS)
	hugo --minify --renderToMemory

## --- 依存ツールの確認 -------------------------------------------------
# hugo/git/rsync は deploy.sh の require_cmd でも見ているが、
# 失敗してからではなく事前に気づけるようここでも確認する。

deps:
	@command -v pandoc >/dev/null 2>&1 \
		&& echo "pandoc: OK ($$(pandoc --version | head -1))" \
		|| echo "pandoc: NOT FOUND"
	@command -v hugo >/dev/null 2>&1 \
		&& echo "hugo:   OK ($$(hugo version))" \
		|| echo "hugo: NOT FOUND"
	@command -v go >/dev/null 2>&1 \
		&& echo "go:     OK ($$(go version))" \
		|| echo "go: NOT FOUND（Hugo Modules でテーマを取得するため必須）"
	@command -v git >/dev/null 2>&1 \
		&& echo "git:    OK" \
		|| echo "git: NOT FOUND"
	@command -v rsync >/dev/null 2>&1 \
		&& echo "rsync:  OK" \
		|| echo "rsync: NOT FOUND"
	@command -v zsh >/dev/null 2>&1 \
		&& echo "zsh:    OK ($$(zsh --version))" \
		|| echo "zsh: NOT FOUND（deploy.shはzshスクリプトのため必須）"

## --- Hugo / Blowfish の更新 ------------------------------------------------

# 実体は update-tools.sh。方針: Blowfish は最新リリースタグへ、Hugo はテーマの
# [module.hugoVersion] の範囲内（最新とテーマ max の小さい方）へ。
# いずれも commit・push はしない（git diff で確認し、config/_default の差分確認も
# 手動で行ってから commit する）。

# 読み取りのみ。最新版・テーマの min/max・現在の互換性を表示する。
update-check:
	./update-tools.sh check

# テーマの config/_default の差分確認のみ（旧タグ vs 新タグ。サイトの設定と突き合わせる）。
# 例: make update-config FROM=3.6.0 TO=3.11.0（既定は 現在 → 最新）
update-config:
	./update-tools.sh config $(FROM) $(TO)

update-blowfish:
	./update-tools.sh blowfish

update-hugo:
	./update-tools.sh hugo

# blowfish → hugo → pages.yml/README.md の版数転記 → hugo --minify の確認。
update:
	./update-tools.sh all

## --- org2hugo.py -------------------------------------------------------

# 書き込みを一切せず、警告だけを見る。
org2hugo-check:
	$(PYTHON) org2hugo.py $(ORG_FILE) \
		--outdir $(OUTDIR) \
		--asset-dir $(ASSET_DIR) \
		--tz $(TZ_OFFSET) \
		--dry-run --verbose

# 実際に $(OUTDIR) へ書き出す（content/post は Git 管理下に置くようになった
# ため、書き込みは実際のリポジトリの変更になる点に注意。git status で
# 差分を確認してから add・commit すること）。
org2hugo:
	$(PYTHON) org2hugo.py $(ORG_FILE) \
		--outdir $(OUTDIR) \
		--asset-dir $(ASSET_DIR) \
		--tz $(TZ_OFFSET)

## --- deploy.sh / prepare-content.sh --------------------------------------

# org2hugoで実ファイルを生成したうえで prepare-content.sh を実行し、
# さらにローカルで hugo --minify を試す。ここまで通れば、push後に
# GitHub Actions側のビルドもまず失敗しない、という事前確認になる
# （public/ は .gitignore 対象のままなのでコミットされない）。
deploy-check: org2hugo
	./prepare-content.sh $(DEPLOY_FLAGS)
	hugo --minify

# ローカルでの準備（org2hugo + prepare-content.sh）まで。
# commit・push は行わない（意図的に手動 — レビューを挟むため）。
# push後の実際のビルド・公開は GitHub Actions が行う。
deploy: org2hugo
	./deploy.sh $(DEPLOY_FLAGS)

## --- 軽量チェック（hugoビルドは行わない） --------------------------------

# org2hugoのdry-run + deploy.sh/prepare-content.shの構文チェック（zsh -n）
# だけを行う、一番速い確認。CIやコミット前のさっと確認用。
check: org2hugo-check
	@zsh -n deploy.sh && echo "deploy.sh: 構文OK" || echo "deploy.sh: 構文エラーあり（上記参照）"
	@zsh -n prepare-content.sh && echo "prepare-content.sh: 構文OK" || echo "prepare-content.sh: 構文エラーあり（上記参照）"

## --- 掃除 ------------------------------------------------------------

# content/post は Git 管理下にあるため、削除後は org2hugo/ox-hugoで
# 再生成しないと git 上は「削除」として差分に乗ってしまう点に注意。
clean-content:
	rm -rf $(OUTDIR)
