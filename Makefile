# Makefile — 記事の検証と、Hugo・テーマの更新をまとめる。
#
# 記事の書き出し（all-posts.org → content/post/）は Emacs の ox-hugo で行う。
# Hugo ビルドと GitHub Pages への公開は、main への push をトリガーに
# GitHub Actions（.github/workflows/pages.yml）が行う。

ORG_FILE     ?= all-posts.org
OUTDIR       ?= content/post
PYTHON       ?= python3
DEPLOY_FLAGS ?=

.PHONY: verify verify-export export verify-build help deps update-check update-config update-blowfish update-hugo update check clean-content

.DEFAULT_GOAL := help

help:
	@echo "利用可能なターゲット:"
	@echo "  make verify          - $(ORG_FILE) を検査し、HEAD より増えた指摘があれば失敗する（ox-hugo の前）"
	@echo "  make export          - verify のあと、ox-hugo を batch で実行して $(OUTDIR) へ書き出す"
	@echo "  make verify-export   - .git/ の中へ試しに書き出し、ox-hugo のエラーを調べる（verify に含む）"
	@echo "  make verify-build    - ox-hugo の後に Hugo ビルドと画像の参照切れを確認する"
	@echo "  make deps            - hugo/go/git/rsync/zsh の有無を確認する"
	@echo "  make update-check    - Hugo/Blowfishの最新版とテーマのmin/max・互換性を確認する（読み取りのみ）"
	@echo "  make update-config   - テーマのconfig/_defaultの差分を確認する（FROM=旧版 TO=新版、既定は現在→最新）"
	@echo "  make update-blowfish - Blowfishを最新タグへ更新する（go.mod/go.sum）"
	@echo "  make update-hugo     - Hugoを目標版（最新とテーマmaxの小さい方）へ更新する（~/.local/bin）"
	@echo "  make update          - 上記2つ + pages.yml/README.mdの版数転記 + ビルド確認（commitはしない）"
	@echo "  make check           - deploy.sh/prepare-content.sh の構文チェックのみ"
	@echo "  make clean-content   - $(OUTDIR) を削除する（要再生成。Git管理下のため誤って"
	@echo "                         commit・pushしないよう git status で確認してから使うこと）"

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
	$(MAKE) -s verify-export || fail=1; \
	test $$fail -eq 0 && echo "verify: ok"

# ox-hugo を Emacs の batch モードで実行する。
# LANG は en_US.UTF-8 にする。ja_JP だと ox-hugo が日本語の行をつなげて
# 1 行にするため、Emacs の画面で書き出した結果と変わる。
# 普段の Emacs の設定は読み込まないので、書き出しに影響する設定を加えたときは
# ここにも反映する。
STRAIGHT_BUILD ?= $(patsubst %/ox-hugo,%,$(lastword $(sort $(wildcard $(HOME)/.cache/emacs/straight/build-*/ox-hugo))))
OX_HUGO_EMACS  := env -u LANGUAGE LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 emacs -Q --batch \
	-L "$(STRAIGHT_BUILD)/ox-hugo" -L "$(STRAIGHT_BUILD)/tomelr" -l ox-hugo
ox_hugo_export  = $(OX_HUGO_EMACS) --eval '(progn (prefer-coding-system (quote utf-8)) (setq org-id-locations-file (expand-file-name "$(1)")) (find-file "$(2)") (org-hugo-export-wim-to-md :all-subtrees))'
CHECK_OX_HUGO   = for lib in ox-hugo tomelr; do \
	test -d "$(STRAIGHT_BUILD)/$$lib" || { echo "$$lib がありません: $(STRAIGHT_BUILD)" >&2; exit 2; }; \
	done

# ox-hugo にチェック専用の機能はないので、$(VERIFY_EXPORT) へ全記事を書き出して
# エラー（解決できないリンクなど）が出ないかを調べる。content/ は変えない。
# 書き出し先は使い回し、次の実行で上書きする。
VERIFY_EXPORT  := .git/verify-export
EXPORT_LOG     := .git/export.log

verify-export:
	@$(CHECK_OX_HUGO)
	@mkdir -p $(VERIFY_EXPORT) && cp $(ORG_FILE) $(VERIFY_EXPORT)/all-posts.org && cp -R assets static $(VERIFY_EXPORT)/
	@cd $(VERIFY_EXPORT) && $(call ox_hugo_export,org-id-locations,all-posts.org) >log 2>&1 \
		|| { echo "[export] 書き出しに失敗しました（全文: $(VERIFY_EXPORT)/log）:"; grep -m1 '^Error:' log | cut -c1-300; exit 1; }

# 検証してから、全記事を $(OUTDIR) へ書き出す。全記事の lastmod が更新される。
export: verify
	@$(call ox_hugo_export,.git/org-id-locations,$(ORG_FILE)) >$(EXPORT_LOG) 2>&1 \
		|| { echo "[export] 書き出しに失敗しました（全文: $(EXPORT_LOG)）:"; grep -m1 '^Error:' $(EXPORT_LOG) | cut -c1-300; exit 1; }
	@grep -m1 'Exported' $(EXPORT_LOG)

# ox-hugo で書き出した後の検証。deploy.sh の中の prepare-content.sh は content/ を
# 更新する。Hugo の出力は一時ディレクトリに作り、public/ は書き換えない。
# CHECK_IMAGES=1 で、出力した HTML の画像の参照切れも調べる。
verify-build: verify
	@test -z "$$(git status --porcelain -- $(ORG_FILE))" -o -n "$$(find $(OUTDIR) -name index.md -newer $(ORG_FILE) | head -1)" \
		|| { echo "$(ORG_FILE) を直したあと、書き出されていません。make export を実行してください" >&2; exit 1; }
	CHECK_IMAGES=1 ./deploy.sh $(DEPLOY_FLAGS)

## --- 依存ツールの確認 -------------------------------------------------
# hugo/git/rsync は deploy.sh の require_cmd でも見ているが、
# 失敗してからではなく事前に気づけるようここでも確認する。

deps:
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

## --- 軽量チェック（hugoビルドは行わない） --------------------------------

check:
	@zsh -n deploy.sh && echo "deploy.sh: 構文OK" || echo "deploy.sh: 構文エラーあり（上記参照）"
	@zsh -n prepare-content.sh && echo "prepare-content.sh: 構文OK" || echo "prepare-content.sh: 構文エラーあり（上記参照）"

## --- 掃除 ------------------------------------------------------------

# content/post は Git 管理下にあるため、削除後は ox-hugo で
# 再生成しないと git 上は「削除」として差分に乗ってしまう点に注意。
clean-content:
	rm -rf $(OUTDIR)
