#!/usr/bin/env zsh
# update-tools.sh — Hugo と Blowfish テーマの最新版確認・更新。
#
# 方針（README.md「テーマ管理（Hugo Modules）」「Hugo 更新時の確認」と同じ）:
#   - Blowfish はリリースタグ（vX.Y.Z）に固定する。最新タグへ上げる。
#   - Hugo はテーマの config.toml の [module.hugoVersion] の min〜max の
#     範囲内に収める。目標は「Hugo の最新版」と「テーマの max」の小さい方
#     （Homebrew は使わず、Go でビルドして ~/.local/bin に入れる）。
#   - 範囲内の Hugo が存在しない（最新 Hugo < テーマの min）場合は中止する。
#
# Usage: ./update-tools.sh check    # 読み取りのみ。最新版・min/max・互換性・設定差分を表示
#        ./update-tools.sh config [旧版 [新版]] # テーマの config/_default の差分確認のみ
#        ./update-tools.sh blowfish # テーマを最新タグへ（go.mod / go.sum を更新）
#        ./update-tools.sh hugo     # Hugo を目標版へ（go install）
#        ./update-tools.sh all      # blowfish → hugo → 版数の転記更新 → ビルド確認
#
# 変更するファイル: go.mod, go.sum, ~/.local/bin/hugo（一時ビルド→検証→置換。旧版は hugo.bak）,
#   .github/workflows/pages.yml（HUGO_VERSION と min/max の転記）,
#   README.md（版数の転記）。commit・push は行わない（差分を確認して手動で）。
#
# 通信: GitHub 上の公開情報（タグ一覧・config.toml）の読み取りと、
#   hugo mod get / go install による取得のみ。個人情報は送らない。
set -euo pipefail

readonly ROOT="${0:A:h}"
readonly BLOWFISH_REPO="https://github.com/nunocoracao/blowfish.git"
readonly BLOWFISH_MOD="github.com/nunocoracao/blowfish/v3"
readonly BLOWFISH_RAW="https://raw.githubusercontent.com/nunocoracao/blowfish"
readonly HUGO_REPO="https://github.com/gohugoio/hugo.git"
readonly HUGO_BIN_DIR="${HUGO_BIN_DIR:-$HOME/.local/bin}"
readonly WORKFLOW="${ROOT}/.github/workflows/pages.yml"
readonly README="${ROOT}/README.md"

info()  { print -P "%F{cyan}>>>%f $*"; }
warn()  { print -P "%F{yellow}!!!%f $*" >&2; }
abort() { print -P "%F{red}ERROR%f $*" >&2; exit 1; }

# 先頭に v のない SemVer 同士の比較。a >= b なら真。
ver_ge() { [[ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | head -1)" == "$2" ]]; }
ver_min() { printf '%s\n%s\n' "$1" "$2" | sort -V | head -1; }

latest_tag() {  # $1 = repo URL → 最新の vX.Y.Z（v なし）
  git ls-remote --tags --refs "$1" 2>/dev/null \
    | awk -F/ '{print $3}' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' \
    | sort -V | tail -1 | sed 's/^v//'
}

theme_req() {  # $1 = blowfish 版（v なし）$2 = min|max
  curl -fsS --max-time 20 "${BLOWFISH_RAW}/v$1/config.toml" \
    | sed -n "s/^$2 *= *\"\(.*\)\"/\1/p"
}

current_blowfish() { sed -n "s|^.*${BLOWFISH_MOD} v\([0-9.]*\).*|\1|p" "${ROOT}/go.mod" | head -1; }
current_hugo()     { hugo version 2>/dev/null | sed -n 's/^hugo v\([0-9.]*\).*/\1/p'; }
workflow_hugo()    { sed -n 's/^ *HUGO_VERSION: "\(.*\)"/\1/p' "${WORKFLOW}"; }

# ---- 状況の収集（グローバルに格納）------------------------------------
collect() {
  command -v git  >/dev/null || abort "git が必要です"
  command -v curl >/dev/null || abort "curl が必要です"
  CUR_BF="$(current_blowfish)"
  CUR_HUGO="$(current_hugo)"
  CI_HUGO="$(workflow_hugo)"
  LATEST_BF="$(latest_tag "${BLOWFISH_REPO}")"
  LATEST_HUGO="$(latest_tag "${HUGO_REPO}")"
  [[ -n "${LATEST_BF}" && -n "${LATEST_HUGO}" ]] || abort "最新タグを取得できませんでした（ネットワークを確認）"
  CUR_MIN="$(theme_req "${CUR_BF}" min)";    CUR_MAX="$(theme_req "${CUR_BF}" max)"
  NEW_MIN="$(theme_req "${LATEST_BF}" min)"; NEW_MAX="$(theme_req "${LATEST_BF}" max)"
  [[ -n "${CUR_MIN}${NEW_MIN}" && -n "${NEW_MAX}" ]] || abort "テーマの min/max を取得できませんでした"
  # 目標の Hugo: 最新テーマの max と Hugo 最新版の小さい方
  TARGET_HUGO="$(ver_min "${LATEST_HUGO}" "${NEW_MAX}")"
}

in_range() { ver_ge "$1" "$2" && ver_ge "$3" "$1"; }  # 版 min max

mark() { if in_range "$1" "$2" "$3"; then print -P "%F{green}範囲内%f"; else print -P "%F{red}範囲外%f"; fi; }

show() {
  print "== Blowfish"
  printf '  現在    : v%s   (Hugo %s〜%s)\n' "${CUR_BF}" "${CUR_MIN}" "${CUR_MAX}"
  printf '  最新    : v%s   (Hugo %s〜%s)%s\n' "${LATEST_BF}" "${NEW_MIN}" "${NEW_MAX}" \
    "$([[ "${CUR_BF}" == "${LATEST_BF}" ]] && echo '  ← 更新なし' || echo '  ← 更新あり')"
  print "== Hugo"
  printf '  ローカル: %s  → 現在のテーマに対して %s\n' "${CUR_HUGO:-なし}" "$(mark "${CUR_HUGO:-0}" "${CUR_MIN}" "${CUR_MAX}")"
  printf '  CI      : %s  → 現在のテーマに対して %s\n' "${CI_HUGO}" "$(mark "${CI_HUGO}" "${CUR_MIN}" "${CUR_MAX}")"
  printf '  最新    : %s\n' "${LATEST_HUGO}"
  print "== 更新後の目標"
  printf '  Blowfish: v%s\n' "${LATEST_BF}"
  if ver_ge "${TARGET_HUGO}" "${NEW_MIN}"; then
    printf '  Hugo    : %s  （最新 %s と最新テーマの max %s の小さい方）\n' "${TARGET_HUGO}" "${LATEST_HUGO}" "${NEW_MAX}"
  else
    printf '  Hugo    : 目標 %s は最新テーマの min %s を下回る → 更新不可（テーマ側の対応待ち）\n' "${TARGET_HUGO}" "${NEW_MIN}"
  fi
  if ver_ge "${LATEST_HUGO}" "${NEW_MAX}" && [[ "${LATEST_HUGO}" != "${NEW_MAX}" ]]; then
    warn "最新の Hugo ${LATEST_HUGO} は最新テーマの max ${NEW_MAX} を超えています（上げずに ${TARGET_HUGO} に留める）"
  fi
}

do_blowfish() {
  if [[ "${CUR_BF}" == "${LATEST_BF}" ]]; then info "Blowfish は最新です（v${CUR_BF}）"; return; fi
  info "Blowfish を v${CUR_BF} → v${LATEST_BF} に更新します"
  (cd "${ROOT}" && hugo mod get "${BLOWFISH_MOD}@v${LATEST_BF}" && hugo mod tidy)
  [[ "$(current_blowfish)" == "${LATEST_BF}" ]] || abort "go.mod が v${LATEST_BF} になっていません"
  warn "config/_default との差分は手動で確認してください（README.md「テーマ管理」手順 3）"
}

do_hugo() {
  ver_ge "${TARGET_HUGO}" "${NEW_MIN}" || abort "目標の Hugo ${TARGET_HUGO} が最新テーマの min ${NEW_MIN} を下回るため更新しません"
  if [[ "${CUR_HUGO}" == "${TARGET_HUGO}" && "$(command -v hugo)" == "${HUGO_BIN_DIR}/hugo" ]]; then
    info "Hugo は目標版です（${CUR_HUGO}）"; return
  fi
  command -v go >/dev/null || abort "Go が必要です（brew install go）"
  info "Hugo ${TARGET_HUGO}（extended）をビルドします（数分かかります）"
  mkdir -p "${HUGO_BIN_DIR}"
  # 既存の hugo を壊さないため、一時ディレクトリへビルドし、版を検証してから置き換える。
  # 途中で失敗しても ${HUGO_BIN_DIR}/hugo は無傷。置き換えは同一ファイルシステム上の
  # mv（原子的）で行い、旧版は hugo.bak に残す（戻すには mv hugo.bak hugo）。
  local stage built_ver dest="${HUGO_BIN_DIR}/hugo"
  stage="$(mktemp -d "${HUGO_BIN_DIR}/.hugo-stage.XXXXXX")"
  if ! (cd "${TMPDIR:-/tmp}" && CGO_ENABLED=1 GOBIN="${stage}" go install -tags extended "github.com/gohugoio/hugo@v${TARGET_HUGO}"); then
    rm -rf -- "${stage:?}"; abort "Hugo のビルドに失敗しました（${dest} は変更していません）"
  fi
  built_ver="$("${stage}/hugo" version 2>/dev/null | sed -n 's/^hugo v\([0-9.]*\).*/\1/p')"
  if [[ "${built_ver}" != "${TARGET_HUGO}" ]] || ! "${stage}/hugo" version | grep -q extended; then
    rm -rf -- "${stage:?}"; abort "ビルドした版が ${TARGET_HUGO}（extended）ではありません（${dest} は変更していません）"
  fi
  if [[ -e "${dest}" || -L "${dest}" ]]; then
    cp -p "${dest}" "${dest}.bak" 2>/dev/null || mv -f "${dest}" "${dest}.bak"
    info "旧版を ${dest}.bak に退避しました"
  fi
  mv -f "${stage}/hugo" "${dest}"
  rm -rf -- "${stage:?}"
  info "${dest} を ${built_ver} に更新しました"
  [[ "$(command -v hugo)" == "${HUGO_BIN_DIR}/hugo" ]] || warn "which hugo が ${HUGO_BIN_DIR}/hugo ではありません（PATH の順、または他の hugo を確認）"
}

# 版数の転記（正本はテーマの config.toml）を現在の値へ更新する。
sync_docs() {
  local old_hugo="${CI_HUGO}"
  info "pages.yml / README.md の版数の転記を更新します"
  # pages.yml: HUGO_VERSION とコメントの min/max・固定版
  sed -i '' -E "s/^( *HUGO_VERSION: )\"[0-9.]+\"/\1\"${TARGET_HUGO}\"/" "${WORKFLOW}"
  sed -i '' -E "s/min [0-9.]+ \/ max [0-9.]+/min ${NEW_MIN} \/ max ${NEW_MAX}/" "${WORKFLOW}"
  sed -i '' -E "s/^# [0-9.]+ に固定する/# ${TARGET_HUGO} に固定する/" "${WORKFLOW}"
  # README.md: 範囲・HUGO_VERSION の例・go install の例・現状の版
  sed -i '' -E "s/現行は [0-9.]+〜[0-9.]+/現行は ${NEW_MIN}〜${NEW_MAX}/" "${README}"
  sed -i '' -E "s/(HUGO_VERSION: )\"[0-9.]+\"/\1\"${TARGET_HUGO}\"/" "${README}"
  sed -i '' -E "s/(gohugoio\/hugo@v)[0-9.]+/\1${TARGET_HUGO}/" "${README}"
  sed -i '' -E "s/(\`~\/\.local\/bin\/hugo\` が )[0-9.]+（extended）/\1${TARGET_HUGO}（extended）/" "${README}"
  [[ "${old_hugo}" == "${TARGET_HUGO}" ]] || info "CI の HUGO_VERSION: ${old_hugo} → ${TARGET_HUGO}"
}

# ---- テーマ設定（config/_default）の差分確認 ---------------------------
# 「サイトの設定 vs テーマの設定」ではなく「旧タグ vs 新タグのテーマ設定」を
# 比べ、テーマが変えたキーだけを取り出す。さらにサイトの設定と突き合わせて
# 分類する。書き換えは行わない（マージの採否は人が決める）。
#   新規     : 新タグで増えたキー（コメントアウトされた選択肢を含む）
#   既定値変更: 旧→新で既定値が変わったキー。サイトが旧既定値のままなら
#              「追随候補」、サイト独自の値なら「維持」
#   削除     : 新タグで無くなったキー。サイトが使っていれば要確認
readonly CONFIG_FILES=(hugo.toml params.toml languages.en.toml menus.en.toml markup.toml)

# TOML を「セクション.キー<TAB>コメントアウト(0/1)<TAB>値」に正規化する。
# [[配列テーブル]] 配下は対象外。値の末尾コメントは落とす。
parse_toml() {
  awk '
  function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
  {
    line = $0; c = 0
    if (match(line, /^[ \t]*#[ \t]*/)) { c = 1; line = substr(line, RLENGTH + 1) } else { sub(/^[ \t]+/, "", line) }
    if (line ~ /^\[\[/) { sec = "@array"; next }
    if (line ~ /^\[[A-Za-z0-9_."-]+\][ \t]*(#.*)?$/) { sec = line; sub(/\].*/, "", sec); sub(/^\[/, "", sec); next }
    if (match(line, /^[A-Za-z0-9_.-]+[ \t]*=/)) {
      key = trim(substr(line, 1, RLENGTH - 1)); val = trim(substr(line, RLENGTH + 1))
      if (substr(val, 1, 1) == "\"") { rest = substr(val, 2); i = index(rest, "\""); val = "\"" substr(rest, 1, i) }
      else { sub(/[ \t]+#.*$/, "", val) }
      if (sec == "@array") next
      printf "%s\t%d\t%s\n", (sec != "" ? sec "." key : key), c, val
    }
  }'
}

config_report() {  # $1 = 旧版  $2 = 新版（v なし）
  local old="$1" new="$2" tmp f site rep others
  if [[ "${old}" == "${new}" ]]; then info "テーマの版が同じ（v${old}）のため、設定の差分はありません"; return; fi
  tmp="$(mktemp -d)"
  info "テーマ設定の差分確認: v${old} → v${new}（config/_default と突き合わせ）"
  for f in "${CONFIG_FILES[@]}"; do
    curl -fsS --max-time 20 "${BLOWFISH_RAW}/v${old}/config/_default/${f}" -o "${tmp}/old.${f}" 2>/dev/null || : > "${tmp}/old.${f}"
    curl -fsS --max-time 20 "${BLOWFISH_RAW}/v${new}/config/_default/${f}" -o "${tmp}/new.${f}" 2>/dev/null || : > "${tmp}/new.${f}"
    site="${ROOT}/config/_default/${f}"
    if [[ -f "${site}" ]]; then cp "${site}" "${tmp}/site.${f}"; else : > "${tmp}/site.${f}"; fi
    rep="$({
      parse_toml < "${tmp}/old.${f}"  | sed 's/^/O\t/'
      parse_toml < "${tmp}/new.${f}"  | sed 's/^/N\t/'
      parse_toml < "${tmp}/site.${f}" | sed 's/^/S\t/'
    } | awk -F'\t' '
      function put(role, k, c, v) {
        if (role == "O") { if (!(k in ov) || (oc[k] == 1 && c == 0)) { ov[k] = v; oc[k] = c } }
        else if (role == "N") { if (!(k in nv) || (nc[k] == 1 && c == 0)) { nv[k] = v; nc[k] = c } }
        else { if (!(k in sv) || (sc[k] == 1 && c == 0)) { sv[k] = v; sc[k] = c } }
      }
      { put($1, $2, $3, $4) }
      function site(k) {
        if (k in sv && sc[k] == 0) return "サイトで設定済み " sv[k]
        if (k in sv) return "サイトにコメントで記載"
        return "サイト未記載"
      }
      END {
        for (k in nv) {
          if (!(k in ov)) printf "1新規\t%s\t既定 %s\t%s\n", k, nv[k], site(k)
          else if (ov[k] != nv[k] && oc[k] == nc[k]) {
            if (k in sv && sc[k] == 0) {
              if (sv[k] == ov[k]) s = "★追随候補（サイトは旧既定値 " sv[k] " のまま）"
              else if (sv[k] == nv[k]) s = "追随済み"
              else s = "サイト独自の値 " sv[k] "（維持）"
            } else s = "サイト未記載（新しい既定値が効く）"
            printf "2既定値変更\t%s\t%s → %s\t%s\n", k, ov[k], nv[k], s
          }
        }
        for (k in ov) if (!(k in nv) && (k in sv) && sc[k] == 0)
          printf "3削除\t%s\t旧既定 %s\tサイトで使用中 %s（非推奨の可能性）\n", k, ov[k], sv[k]
      }' | sort)"
    others="$(diff "${tmp}/old.${f}" "${tmp}/new.${f}" | grep -E '^[<>]' \
      | grep -Ev '^[<>][ \t]*#?[ \t]*[A-Za-z0-9_.-]+[ \t]*=' | grep -Ev '^[<>][ \t]*(#[ \t]*)?$' | head -12 || true)"
    if [[ -n "${rep}" || -n "${others}" ]]; then
      print -P "\n%F{blue}■ ${f}%f"
      [[ -z "${rep}" ]] || print -r -- "${rep}" | awk -F'\t' '{printf "  [%s] %-42s %s  →  %s\n", substr($1,2), $2, $3, $4}'
      [[ -z "${others}" ]] || { print "  [その他の変更行]"; print -r -- "${others}" | sed 's/^/    /'; }
    fi
  done
  rm -rf -- "${tmp:?}"
  print "\n（★ = サイトが旧既定値のまま。追随するかは人が判断。キー単位の検出なので、"
  print " 配列や { 〜 } の中身の変更は『その他の変更行』で確認する）"
}

build_check() {
  local out; out="$(mktemp -d)"
  info "ビルド確認: hugo --minify"
  (cd "${ROOT}" && hugo --minify --destination "${out}") 2>&1 | grep -E 'WARN|ERROR|Pages ' || true
  rm -rf -- "${out:?}"
}

main() {
  local cmd="${1:-check}"
  case "${cmd}" in
    check)    collect; show; config_report "${CUR_BF}" "${LATEST_BF}" ;;
    config)   # config [旧版 [新版]]  既定は 現在 → 最新。例: config 3.6.0 3.11.0
              collect; config_report "${2:-${CUR_BF}}" "${3:-${LATEST_BF}}" ;;
    blowfish) collect; show; do_blowfish ;;
    hugo)     collect; show; do_hugo ;;
    all)      collect; show; local old_bf="${CUR_BF}"
              do_blowfish; do_hugo
              CUR_BF="$(current_blowfish)"; CUR_HUGO="$(current_hugo)"; CI_HUGO="$(workflow_hugo)"
              sync_docs; build_check; config_report "${old_bf}" "${CUR_BF}"
              info "完了。git diff と上の設定差分（★）を確認し、必要なら config/_default に反映してから commit してください" ;;
    *) abort "使い方: $0 {check|config [旧版 [新版]]|blowfish|hugo|all}" ;;
  esac
}
main "$@"
