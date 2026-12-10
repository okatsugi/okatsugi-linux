#!/usr/bin/env bash
# =============================================================================
#  Okatsugi Linux  ISO ビルドスクリプト（Windows WSL2 用）
#  「お陰様を継ぎながら」
#
#  使い方（PowerShell で、このファイルを置いたフォルダに移動してから）:
#      cd $HOME\Downloads
#      wsl -d Ubuntu bash ./build-okatsugi.sh
#
#  対応する WSL ディストリビューション: Ubuntu 24.04 以降 / Debian 12 以降
#  完成すると Windows の「ダウンロード\okatsugi」に ISO ができます。
#
#  構成は 3 つの区分から選べます（個別に指定した項目は、区分の既定より優先されます）:
#
#    既定（何も指定しない）= 自分で ISO を作って使う
#        インストーラーあり、非フリーのファームウェア（Wi-Fi など）あり、VSCodium 日本語化あり、
#        LibreOffice なし、ソースの収集なし、ISO の分割なし
#          wsl -d Ubuntu bash ./build-okatsugi.sh
#
#    DISTRIBUTOR=1 = ISO を公開・配布する（GPL などのソースも添えて配る）
#        インストーラーなし、ファームウェアなし、VSCodium 日本語化なし、LibreOffice なし、
#        ソースの収集あり、ISO の分割あり（GitHub Releases 用）
#          wsl -d Ubuntu env DISTRIBUTOR=1 bash ./build-okatsugi.sh
#
#    FULL=1 = できるだけ全部入り（既定の内容に、LibreOffice・ソースの収集・ISO の分割を加えたもの）
#        インストーラーあり、ファームウェアあり、VSCodium 日本語化あり、LibreOffice あり、
#        ソースの収集あり、ISO の分割あり
#          wsl -d Ubuntu env FULL=1 bash ./build-okatsugi.sh
#
#    （DISTRIBUTOR=1 と FULL=1 は同時に指定できません。例: DISTRIBUTOR=1 INCLUDE_FIRMWARE=1）
#
#  設定の変更例（0 = 入れない / 1 = 入れる）:
#      wsl -d Ubuntu env INCLUDE_LIBREOFFICE=1 bash ./build-okatsugi.sh
#      wsl -d Ubuntu env INCLUDE_CRAFT=0 INCLUDE_MAILCRAFT=0 bash ./build-okatsugi.sh
#      wsl -d Ubuntu env CRAFT_APPS="wordcraft gridcraft" bash ./build-okatsugi.sh
#      wsl -d Ubuntu env DISTRIBUTOR=1 INCLUDE_INSTALLER=1 bash ./build-okatsugi.sh
#      wsl -d Ubuntu env LOCALE=en_US.UTF-8 KEYBOARD=us bash ./build-okatsugi.sh
#
#  ISO を公開する場合は DISTRIBUTOR=1 でビルドします（GPL などのソースコードを、ISO と同じ場所で配るため）。
#  出力先の source-<版> フォルダに、対応するソース一式と一覧ができます。
#    ソースの取得だけをやり直す場合（ISO は作り直さない。VERSION は同じものを指定）:
#      wsl -d Ubuntu env SOURCE_ONLY=1 VERSION=<同じ版> bash ./build-okatsugi.sh
#
#  起動時の待ちは、1 つの処理あたり最大 60 秒で打ち切ります（BOOT_TIMEOUT=0 で systemd の既定の 90 秒に戻せます）。
#
#  ISO の言語・タイムゾーン・キーボードは、指定がなければビルドした環境に合わせます。
#
#  SPDX-License-Identifier: MIT OR Apache-2.0
# =============================================================================
set -Eeuo pipefail
umask 022

# ---- 設定（環境変数で上書きできます） ---------------------------------------
export VERSION="${VERSION:-$(date +%Y%m%d)}"
export MIRROR="${MIRROR:-http://deb.debian.org/debian}"
export WORK="${WORK:-/var/lib/okatsugi-build}"     # 必ず Linux 側のディスク
export OUT_DIR="${OUT_DIR:-}"                      # 空なら Windows のダウンロード
export LOCALE="${LOCALE:-}"                        # 空なら自動（Windows の表示言語）。例: en_US.UTF-8
export TIMEZONE="${TIMEZONE:-}"                    # 空なら自動。例: Asia/Tokyo
export KEYBOARD="${KEYBOARD:-}"                    # 空なら言語から自動。例: jp us de
export FULL="${FULL:-0}"                           # 1 = できるだけ全部入り
export DISTRIBUTOR="${DISTRIBUTOR:-0}"             # 1 = ISO を配る構成（インストーラー・ファームウェア・日本語化なし、ソースと分割あり）
# 区分ごとの既定値（個別の指定が優先）。D_ は「その区分の既定」
if [[ $FULL == 1 && $DISTRIBUTOR == 1 ]]; then
    printf '\033[1;31m[エラー] FULL=1 と DISTRIBUTOR=1 は同時に指定できません。\033[0m\n' >&2; exit 1
fi
if [[ $DISTRIBUTOR == 1 ]]; then
    D_INSTALLER=0 D_FIRMWARE=0 D_L10N=0 D_OFFICE=0 D_SOURCE=1 D_SPLIT=1; MODE_NAME="配布用（DISTRIBUTOR=1）"
elif [[ $FULL == 1 ]]; then
    D_INSTALLER=1 D_FIRMWARE=1 D_L10N=1 D_OFFICE=1 D_SOURCE=1 D_SPLIT=1; MODE_NAME="全部入り（FULL=1）"
else
    D_INSTALLER=1 D_FIRMWARE=1 D_L10N=1 D_OFFICE=0 D_SOURCE=0 D_SPLIT=0; MODE_NAME="既定（自分で使う）"
fi
export INCLUDE_FIRMWARE="${INCLUDE_FIRMWARE:-$D_FIRMWARE}" # Wi-Fi/GPU 等の非フリーファームウェア
export INCLUDE_CRAFT="${INCLUDE_CRAFT:-1}"         # Craft シリーズ
export CRAFT_APPS="${CRAFT_APPS:-photocraft vectorcraft filmcraft lightcraft pdfcraft effectcraft designcraft figcraft texturecraft materialcraft anicraft wordcraft soundcraft deckcraft cadcraft gridcraft}"
export INCLUDE_MAILCRAFT="${INCLUDE_MAILCRAFT:-1}" # MailCraft（ArtCraft とは別チーム）
export MAILCRAFT_REPO="${MAILCRAFT_REPO:-UCSLabs/mailcraft}"
export INCLUDE_SOLIDCRAFT="${INCLUDE_SOLIDCRAFT:-1}" # SolidCraft（ArtCraft とは別チーム）
export SOLIDCRAFT_REPO="${SOLIDCRAFT_REPO:-tangency-labs/solidcraft}"
export INCLUDE_LIBREOFFICE="${INCLUDE_LIBREOFFICE:-$D_OFFICE}"
export INCLUDE_CODIUM_L10N="${INCLUDE_CODIUM_L10N:-${INCLUDE_CODIUM_JA:-$D_L10N}}" # VSCodium の表示言語パック
export GITHUB_SPLIT="${GITHUB_SPLIT:-$D_SPLIT}"      # 1 = 2GiB 以上の ISO は GitHub 用に分割
export BOOT_TIMEOUT="${BOOT_TIMEOUT:-60}"          # 起動時の 1 つの処理が待つ最大の秒数（0 = systemd の既定の 90 秒）
export AUTOLOGIN="${AUTOLOGIN:-1}"                 # Live 起動時の自動ログイン
export LIVE_PASSWORD="${LIVE_PASSWORD:-okatsugi}"  # Live ユーザーのパスワード
export GFX_MODE="${GFX_MODE:-compat}"              # 描画の既定: compat / software / native
export RTC_LOCAL="${RTC_LOCAL:-1}"                 # 1 = PC の時計を地域の時刻として扱う（Windows 併用向け）
export INCLUDE_VSCODIUM="${INCLUDE_VSCODIUM:-1}"
export INCLUDE_VIRT="${INCLUDE_VIRT:-1}"           # virt-manager
export INCLUDE_INSTALLER="${INCLUDE_INSTALLER:-$D_INSTALLER}" # ディスクへのインストーラー
export INCLUDE_SOURCE="${INCLUDE_SOURCE:-$D_SOURCE}" # 1 = ISO に対応する Debian のソースも集める（ISO を公開するのに必要）
export SOURCE_ONLY="${SOURCE_ONLY:-0}"             # 1 = ISO は作り直さず、ソースの収集だけを行う
export SOURCE_LIMIT="${SOURCE_LIMIT:-1992294400}"  # ソースの 1 ファイルの上限（GitHub Releases は 2GiB 未満）

readonly DIST=trixie
readonly ARCH=amd64
readonly MIN_FREE_GB=30
SELF="$(readlink -f "${BASH_SOURCE[0]}")"
readonly SELF

log()  { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m[注意] %s\033[0m\n' "$*" >&2; }
die()  { printf '\033[1;31m[エラー] %s\033[0m\n' "$*" >&2; exit 1; }

# ---- 事前チェック ------------------------------------------------------------
is_wsl() { grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null; }

preflight() {
    [[ $(uname -m) == x86_64 ]] || die "x86_64 の PC でのみビルドできます。"
    if [[ $(uname -r) == *-Microsoft ]]; then
        die "WSL1 では動きません。PowerShell で 'wsl --set-version <名前> 2' を実行してください。"
    fi
    command -v apt-get >/dev/null ||
        die "apt が使えません。'wsl --install -d Ubuntu' の後、'wsl -d Ubuntu ...' で実行してください。"

    local id ver
    id=$(. /etc/os-release && echo "${ID:-}")
    ver=$(. /etc/os-release && echo "${VERSION_ID:-99}")
    case "$id" in
        ubuntu) dpkg --compare-versions "$ver" ge 24.04 || die "Ubuntu 24.04 以降が必要です（現在 $ver）。" ;;
        debian) dpkg --compare-versions "$ver" ge 12 || die "Debian 12 以降が必要です（現在 $ver）。" ;;
        *) warn "動作を想定していないディストリビューションです: $id" ;;
    esac

    [[ $VERSION =~ ^[A-Za-z0-9._-]+$ ]] || die "VERSION に使えない文字があります。"
    [[ $LIVE_PASSWORD =~ ^[A-Za-z0-9._@-]+$ ]] || die "LIVE_PASSWORD は英数字と . _ @ - だけにしてください。"
    [[ $MAILCRAFT_REPO =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]] || die "MAILCRAFT_REPO は 所有者/リポジトリ名 で指定してください。"
    [[ $GFX_MODE == compat || $GFX_MODE == software || $GFX_MODE == native ]] ||
        die "GFX_MODE は compat / software / native のいずれかです。"
    [[ $SOLIDCRAFT_REPO =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]] || die "SOLIDCRAFT_REPO は 所有者/リポジトリ名 で指定してください。"
    local v
    for v in FULL DISTRIBUTOR INCLUDE_SOLIDCRAFT INCLUDE_CODIUM_L10N GITHUB_SPLIT INCLUDE_FIRMWARE INCLUDE_CRAFT INCLUDE_MAILCRAFT INCLUDE_LIBREOFFICE \
             INCLUDE_VSCODIUM INCLUDE_VIRT INCLUDE_INSTALLER AUTOLOGIN RTC_LOCAL INCLUDE_SOURCE SOURCE_ONLY; do
        [[ ${!v} == [01] ]] || die "$v は 0 か 1 を指定してください。"
    done
    [[ $SOURCE_LIMIT =~ ^[0-9]+$ ]] && (( SOURCE_LIMIT >= 1048576 && SOURCE_LIMIT < 2147483648 )) ||
        die "SOURCE_LIMIT は 1048576 以上 2147483648 未満のバイト数にしてください。"
    [[ $BOOT_TIMEOUT =~ ^[0-9]+$ ]] && (( BOOT_TIMEOUT == 0 || (BOOT_TIMEOUT >= 10 && BOOT_TIMEOUT <= 600) )) ||
        die "BOOT_TIMEOUT は 0（systemd の既定）か、10〜600 の秒数にしてください。"
    if [[ $SOURCE_ONLY == 1 ]]; then INCLUDE_SOURCE=1; fi
}

show_settings() {
    cat <<EOF
構成: $MODE_NAME（1 = あり / 0 = なし）
  自動ログイン=$AUTOLOGIN  非フリーファームウェア=$INCLUDE_FIRMWARE  インストーラー=$INCLUDE_INSTALLER
  Craft=$INCLUDE_CRAFT  MailCraft=$INCLUDE_MAILCRAFT  LibreOffice=$INCLUDE_LIBREOFFICE
  SolidCraft=$INCLUDE_SOLIDCRAFT  VSCodium言語パック=$INCLUDE_CODIUM_L10N  GitHub用分割=$GITHUB_SPLIT
  VSCodium=$INCLUDE_VSCODIUM  virt-manager=$INCLUDE_VIRT  描画=$GFX_MODE  Windows併用の時計=$RTC_LOCAL
  言語=$LOCALE（$REGION_FROM）  タイムゾーン=$TIMEZONE  キーボード=$KEYBOARD
  ソースの収集=$INCLUDE_SOURCE$([[ $SOURCE_ONLY == 1 ]] && echo '（ISO は作り直さない）')  起動の待ちの上限=${BOOT_TIMEOUT}秒
EOF
    if [[ $SOURCE_ONLY != 1 ]]; then
        if [[ $INCLUDE_SOURCE != 1 ]]; then
            echo "  ※ ソースを集めない設定です（自分で使う ISO）。公開・配布するときは DISTRIBUTOR=1 で作り直してください。"
        elif [[ $INCLUDE_INSTALLER == 1 || $INCLUDE_FIRMWARE == 1 || $INCLUDE_CODIUM_L10N == 1 ]]; then
            echo "  ※ インストーラー／非フリーファームウェア／VSCodium 言語パックのいずれかを含みます。公開する前に THIRD-PARTY.md を確認してください。"
        fi
    fi
}

clock_help() {
    cat <<'EOF'
直し方:
  1. Windows の「設定 → 時刻と言語 → 日付と時刻」で「今すぐ同期」
  2. PowerShell で  wsl --shutdown  （起動中の WSL はすべて止まります）
  3. このスクリプトをもう一度実行
EOF
}

# 時計がずれていると apt がリポジトリを拒否するので、最初に確認する
check_clock() {
    command -v curl >/dev/null || return 0
    local header server diff
    header=$(curl -sSI --max-time 15 https://github.com/ 2>/dev/null | tr -d '\r' |
        sed -n 's/^[Dd]ate: *//p') || return 0
    [[ -n $header ]] || return 0
    server=$(date -d "$header" +%s 2>/dev/null) || return 0
    diff=$(( $(date +%s) - server ))
    if (( diff > 600 || diff < -600 )); then
        local word=進んで
        if (( diff < 0 )); then word=遅れて; fi
        clock_help >&2
        die "WSL の時計が約 $(( ${diff#-} / 60 )) 分${word}います。"
    fi
}

# WSL 側の apt 更新。無関係な追加リポジトリの失敗では止めない
update_host_apt() {
    local out failed=0
    out=$(mktemp)
    LC_ALL=C apt-get update 2>&1 | tee "$out" || failed=1
    if grep 'is not valid yet' "$out" >/dev/null; then
        rm -f "$out"
        clock_help >&2
        die "WSL の時計が遅れているため、リポジトリを更新できません。"
    fi
    rm -f "$out"
    if (( failed )); then warn "一部のリポジトリを更新できませんでしたが、続行します。"; fi
}

windows_downloads() {
    is_wsl || return 1
    local ps p
    ps=$(command -v powershell.exe || echo /mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe)
    [[ -x $ps ]] || return 1
    p=$(cd /mnt/c && "$ps" -NoProfile -NonInteractive -Command \
        "[Console]::OutputEncoding=[Text.Encoding]::UTF8; (New-Object -ComObject Shell.Application).NameSpace('shell:Downloads').Self.Path" \
        </dev/null 2>/dev/null | tr -d '\r') || return 1
    [[ -n $p ]] || return 1
    wslpath -u "$p"
}

check_disk() {
    local parent fstype free
    parent=$WORK
    while [[ ! -d $parent ]]; do parent=$(dirname "$parent"); done
    fstype=$(findmnt -no FSTYPE -T "$parent")
    case "$fstype" in
        9p|drvfs|v9fs|fuseblk|vfat|ntfs*) die "WORK は Windows 側ではなく Linux 側のディスクにしてください（現在: $fstype）。" ;;
    esac
    local need=$MIN_FREE_GB
    # ソースの収集には、さらに 20GB ほど使う（集めた分と、出力先へのコピー）
    if [[ $INCLUDE_SOURCE == 1 ]]; then need=$((MIN_FREE_GB + 20)); fi
    free=$(df -Pk "$parent" | awk 'NR==2 {print int($4/1024/1024)}')
    (( free >= need )) || die "空き容量が足りません（${free}GB / ${need}GB 以上必要）。"
    if is_wsl && [[ -d /mnt/c ]]; then
        free=$(df -Pk /mnt/c | awk 'NR==2 {print int($4/1024/1024)}')
        (( free >= need )) || warn "C ドライブの空きが ${free}GB です。途中で容量不足になる可能性があります。"
    fi
}

# ---- 言語・地域 --------------------------------------------------------------
# 対応するロケール。言語ごとに最初に並ぶものが、その言語の既定
readonly KNOWN_LOCALES="ja_JP en_US en_GB en_AU en_CA en_IE en_IN en_NZ en_SG en_ZA
zh_CN zh_TW zh_HK zh_SG ko_KR de_DE de_AT de_CH fr_FR fr_BE fr_CA fr_CH
es_ES es_AR es_CL es_CO es_MX es_US it_IT pt_BR pt_PT ru_RU uk_UA pl_PL cs_CZ sk_SK
nl_NL nl_BE sv_SE nb_NO da_DK fi_FI hu_HU ro_RO bg_BG hr_HR sl_SI el_GR et_EE lt_LT lv_LV
tr_TR he_IL ar_EG hi_IN th_TH vi_VN id_ID ca_ES"
REGION_FROM=''

# ja-JP / zh-Hant-TW / en_US.UTF-8 などを、対応するロケール名にする
resolve_locale() {
    local s=${1%%.*} lang region c
    s=${s%%@*}
    s=${s//_/-}
    lang=${s%%-*}
    lang=${lang,,}
    region=${s##*-}
    region=${region^^}
    case $lang in no|nn) lang=nb ;; esac
    if [[ $s == *-Hant* && $region != HK ]]; then region=TW; fi
    for c in $KNOWN_LOCALES; do
        if [[ $c == "${lang}_$region" ]]; then echo "$c.UTF-8"; return 0; fi
    done
    for c in $KNOWN_LOCALES; do
        if [[ $c == "${lang}_"* ]]; then echo "$c.UTF-8"; return 0; fi
    done
    return 1
}

# WSL では Windows の表示言語を使う（WSL 内の LANG は Windows と一致しないため）
windows_language() {
    local ps name
    ps=$(command -v powershell.exe || echo /mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe)
    [[ -x $ps ]] || return 1
    name=$(cd /mnt/c && "$ps" -NoProfile -NonInteractive -Command '(Get-UICulture).Name' \
        </dev/null 2>/dev/null | tr -d '\r\n') || return 1
    [[ -n $name ]] || return 1
    echo "$name"
}

host_timezone() {
    local t
    t=$(readlink -f /etc/localtime 2>/dev/null) || t=''
    if [[ $t == */zoneinfo/* ]]; then
        t=${t#*/zoneinfo/}
    else
        t=$(head -n1 /etc/timezone 2>/dev/null) || t=''
    fi
    echo "$t"
}

keyboard_for() {  # <ロケール>
    case ${1%%.*} in
        ja_JP) echo jp ;;  en_GB) echo gb ;;  en_IE) echo ie ;;
        de_DE) echo de ;;  de_AT) echo at ;;  de_CH|fr_CH) echo ch ;;
        fr_FR) echo fr ;;  fr_BE|nl_BE) echo be ;;  fr_CA) echo ca ;;
        es_ES|ca_ES) echo es ;;  es_US) echo us ;;  es_*) echo latam ;;
        pt_BR) echo br ;;  pt_PT) echo pt ;;  it_IT) echo it ;;  ko_KR) echo kr ;;
        pl_PL) echo pl ;;  cs_CZ) echo cz ;;  sk_SK) echo sk ;;  sv_SE) echo se ;;
        nb_NO) echo no ;;  da_DK) echo dk ;;  fi_FI) echo fi ;;  hu_HU) echo hu ;;
        ro_RO) echo ro ;;  hr_HR) echo hr ;;  sl_SI) echo si ;;  tr_TR) echo tr ;;
        et_EE) echo ee ;;  lt_LT) echo lt ;;  lv_LV) echo lv ;;
        *) echo us ;;  # 英字を打てる配列を既定にする
    esac
}

# ISO の言語・タイムゾーン・キーボードを決める
detect_region() {
    local found=''
    if [[ -n $LOCALE ]]; then
        found=$(resolve_locale "$LOCALE") ||
            die "LOCALE=$LOCALE には対応していません。例: ja_JP.UTF-8 en_US.UTF-8"
        REGION_FROM=指定
    else
        if is_wsl; then
            REGION_FROM="Windows の表示言語"
            found=$(windows_language) || found=''
        else
            REGION_FROM="この PC の設定"
            found=${LANG:-}
        fi
        if [[ -z $found || $found == C || $found == C.* || $found == POSIX ]]; then
            found=ja_JP.UTF-8
            REGION_FROM=既定
        elif ! found=$(resolve_locale "$found"); then
            warn "ビルド環境の言語には対応していないため、英語 (en_US) にします。"
            found=en_US.UTF-8
        fi
    fi
    LOCALE=$found
    if [[ -z $TIMEZONE ]]; then
        TIMEZONE=$(host_timezone)
        case $TIMEZONE in
            ''|UTC|Etc/UTC)
                if [[ $LOCALE == ja_JP.* ]]; then TIMEZONE=Asia/Tokyo; else TIMEZONE=Etc/UTC; fi ;;
        esac
    fi
    [[ $TIMEZONE =~ ^[A-Za-z0-9_+/-]+$ && -f /usr/share/zoneinfo/$TIMEZONE ]] ||
        die "TIMEZONE=$TIMEZONE は使えません。例: Asia/Tokyo"
    [[ -n $KEYBOARD ]] || KEYBOARD=$(keyboard_for "$LOCALE")
    [[ $KEYBOARD =~ ^[a-z]{2,8}$ ]] || die "KEYBOARD=$KEYBOARD は使えません。例: jp us de"
}

# VSCodium の表示言語パック名（英語などは不要なので空）
codium_pack() {
    case ${LOCALE%%.*} in
        ja_JP) echo ja ;;  zh_CN|zh_SG) echo zh-hans ;;  zh_TW|zh_HK) echo zh-hant ;;
        pt_BR) echo pt-BR ;;  ko_KR) echo ko ;;
        de_*|fr_*|es_*|it_*|ru_*|pl_*|cs_*|tr_*) echo "${LOCALE%%_*}" ;;
    esac
}

libreoffice_lang() {
    case ${LOCALE%%.*} in
        pt_BR) echo pt-br ;;  pt_PT) echo pt ;;  zh_CN|zh_SG) echo zh-cn ;;  zh_TW|zh_HK) echo zh-tw ;;
        en_GB) echo en-gb ;;
        ja_*|de_*|fr_*|es_*|it_*|ru_*|ko_*|nl_*|pl_*) echo "${LOCALE%%_*}" ;;
    esac
}

# ---- GitHub から .deb を取得（SHA256 を検証） --------------------------------
download() { curl -fL --retry 3 --retry-delay 5 --connect-timeout 30 -sS -o "$2" "$1"; }

verify_sha256() {
    local file=$1 expected=$2 actual
    actual=$(sha256sum "$file" | cut -d' ' -f1)
    [[ -n $expected && ${expected,,} == "$actual" ]] ||
        die "チェックサムが一致しません: $(basename "$file")"
}

asset_field() {  # <リリースJSON> <asset名> <項目名>
    jq -r --arg n "$2" --arg k "$3" '.assets[] | select(.name == $n) | .[$k] // empty' <<<"$1"
}

# 任意のアプリは理由を記録して飛ばし、必須のものは中止する
missing() {  # <required|optional> <理由>
    [[ $1 == optional ]] || die "$2"
    warn "$2 → 今回は入れずに続けます。"
    echo "$2" >> "$WORK/skipped.txt"
}

# fetch_release_deb <required|optional> <owner/repo> <asset名の正規表現> <SHA256ファイル名。{}は.deb名>
# SHA256 ファイルが無い場合は、GitHub API の digest 項目で検証します。
fetch_release_deb() {
    local need=$1 repo=$2 regex=$3 sumsname=$4
    local json code name url sumsurl digest tmp file expected=''
    tmp=$(mktemp)
    code=$(curl -sSL --retry 3 -H 'Accept: application/vnd.github+json' -o "$tmp" -w '%{http_code}' \
        "https://api.github.com/repos/$repo/releases/latest") || code=000
    json=$(cat "$tmp")
    rm -f "$tmp"
    case $code in
        200) ;;
        404) missing "$need" "$repo に公開リリースがありません"; return 0 ;;
        *) die "GitHub から $repo の情報を取得できません（HTTP $code。403/429 は回数制限なので 1 時間後に再実行）。" ;;
    esac
    name=$(jq -r --arg re "$regex" 'first(.assets[] | select(.name | test($re)) | .name) // empty' <<<"$json")
    if [[ -z $name ]]; then
        missing "$need" "$repo の最新リリースに amd64 の .deb がありません"
        return 0
    fi
    sumsname=${sumsname//\{\}/$name}
    url=$(asset_field "$json" "$name" browser_download_url)
    sumsurl=$(asset_field "$json" "$sumsname" browser_download_url)

    if [[ -n $sumsurl ]]; then
        tmp=$(mktemp)
        download "$sumsurl" "$tmp"
        expected=$(tr -d '\r' < "$tmp" | awk -v f="$name" '
            NF == 1 { only = $1 }
            { n = $2; sub(/^\*/, "", n); sub(/^\.\//, "", n); if (n == f) hit = $1 }
            END { if (hit != "") print hit; else if (NR == 1) print only }')
        rm -f "$tmp"
    fi
    if [[ -z $expected ]]; then
        digest=$(asset_field "$json" "$name" digest)
        if [[ $digest == sha256:* ]]; then expected=${digest#sha256:}; fi
    fi
    [[ -n $expected ]] || die "$name の SHA256 が公開されていないため中止します。"

    echo "    $name"
    file=$WORK/debs/$name
    if [[ ! -f $file ]] || [[ $(sha256sum "$file" | cut -d' ' -f1) != "${expected,,}" ]]; then
        download "$url" "$file.part"
        mv "$file.part" "$file"
    fi
    verify_sha256 "$file" "$expected"
    cp "$file" "$LB/config/includes.chroot/opt/okatsugi-debs/"
}

# VSCodium の表示言語パックを Open VSX から取得（失敗しても ISO は作る）
fetch_codium_l10n() {
    local pack json url sumurl expected tmp
    pack=$(codium_pack)
    [[ -n $pack ]] || return 0
    log "VSCodium の表示言語パックを取得します（$pack）"
    json=$(curl -fsSL --retry 3 "https://open-vsx.org/api/MS-CEINTL/vscode-language-pack-$pack") || json=''
    url=$(jq -r '.files.download // empty' <<<"$json" 2>/dev/null) || url=''
    sumurl=$(jq -r '.files.sha256 // empty' <<<"$json" 2>/dev/null) || sumurl=''
    if [[ -z $url || -z $sumurl ]]; then
        missing optional "VSCodium の言語パック ($pack) の情報を取得できません"
        return 0
    fi
    tmp=$(mktemp -d)
    if ! download "$url" "$tmp/pack.vsix" || ! download "$sumurl" "$tmp/pack.sha256"; then
        rm -rf "$tmp"
        missing optional "VSCodium の言語パック ($pack) をダウンロードできません"
        return 0
    fi
    expected=$(awk 'NR==1 {print $1}' "$tmp/pack.sha256" | tr -d '\r')
    verify_sha256 "$tmp/pack.vsix" "$expected"
    mkdir -p "$LB/config/includes.chroot/usr/share/okatsugi"
    install -m 644 "$tmp/pack.vsix" "$LB/config/includes.chroot/usr/share/okatsugi/codium-lang.vsix"
    rm -rf "$tmp"
}

fetch_extra_packages() {
    mkdir -p "$WORK/debs" "$LB/config/includes.chroot/opt/okatsugi-debs"
    if [[ $INCLUDE_CRAFT == 1 ]]; then
        log "Craft シリーズを取得します"
        local app
        for app in $CRAFT_APPS; do
            fetch_release_deb optional "storytold/$app" "^${app}-[0-9].*-linux-x86_64[.]deb$" "SHA256SUMS.txt"
        done
    fi
    if [[ $INCLUDE_MAILCRAFT == 1 ]]; then
        log "MailCraft を取得します（$MAILCRAFT_REPO）"
        fetch_release_deb optional "$MAILCRAFT_REPO" "^mailcraft-[0-9].*-linux-x86_64[.]deb$" "SHA256SUMS.txt"
    fi
    if [[ $INCLUDE_SOLIDCRAFT == 1 ]]; then
        log "SolidCraft を取得します（$SOLIDCRAFT_REPO）"
        fetch_release_deb optional "$SOLIDCRAFT_REPO" "^solidcraft-[0-9].*-linux-x86_64[.]deb$" "SHA256SUMS.txt"
    fi
    if [[ $INCLUDE_VSCODIUM == 1 && $INCLUDE_CODIUM_L10N == 1 ]]; then
        fetch_codium_l10n
    fi
    if [[ $INCLUDE_VSCODIUM == 1 ]]; then
        log "VSCodium を取得します"
        fetch_release_deb required "VSCodium/vscodium" "^codium_[0-9.]+_amd64[.]deb$" "{}.sha256"
        mkdir -p "$LB/config/includes.chroot/usr/share/keyrings"
        curl -fsSL --retry 3 https://gitlab.com/paulcarroty/vscodium-deb-rpm-repo/raw/master/pub.gpg |
            gpg --dearmor > "$LB/config/includes.chroot/usr/share/keyrings/vscodium-archive-keyring.gpg"
    fi
}

# ---- live-build の設定ファイル生成 -------------------------------------------
write_package_list() {
    local list=$LB/config/package-lists/okatsugi.list.chroot
    mkdir -p "$(dirname "$list")"
    cat > "$list" <<'EOF'
# Live システム
live-boot
live-config
live-config-systemd
sudo
user-setup
# デスクトップ
xserver-xorg
xinit
lightdm
cinnamon-core
cinnamon-l10n
nemo
nemo-fileroller
gnome-terminal
gnome-system-monitor
gnome-disk-utility
gparted
file-roller
eog
evince
dconf-cli
papirus-icon-theme
librsvg2-bin
python3
pipewire-audio
network-manager
network-manager-gnome
blueman
gvfs-backends
ntfs-3g
exfatprogs
dosfstools
cups
system-config-printer
ipp-usb
# 日本語
locales
im-config
fcitx5
fcitx5-mozc
fcitx5-config-qt
fcitx5-frontend-gtk3
fcitx5-frontend-gtk4
fcitx5-frontend-qt5
fcitx5-frontend-qt6
mozc-utils-gui
fonts-noto-cjk
fonts-noto-cjk-extra
fonts-noto-color-emoji
# 描画（Craft シリーズ・VSCodium 用）と診断
libgl1-mesa-dri
libegl1
libvulkan1
mesa-vulkan-drivers
mesa-utils
vulkan-tools
pciutils
xdg-desktop-portal
xdg-desktop-portal-gtk
xdg-desktop-portal-xapp
xdg-user-dirs
gnome-keyring
# アプリ
l3afpad
chromium
chromium-l10n
remmina
git
curl
ca-certificates
gpg
podman
podman-compose
uidmap
passt
slirp4netns
fuse-overlayfs
EOF
    # 言語ごとの入力方式とフォント
    case ${LOCALE%%.*} in
        ja_JP) echo manpages-ja >> "$list" ;;
        zh_CN|zh_SG) echo fcitx5-chinese-addons >> "$list" ;;
        zh_TW|zh_HK) printf '%s\n' fcitx5-chewing fcitx5-chinese-addons >> "$list" ;;
        ko_KR) echo fcitx5-hangul >> "$list" ;;
        vi_VN) echo fcitx5-unikey >> "$list" ;;
    esac
    if [[ $LOCALE != ja_JP.* ]]; then echo fonts-noto-core >> "$list"; fi
    if [[ $INCLUDE_LIBREOFFICE == 1 ]]; then
        printf '%s\n' libreoffice libreoffice-gtk3 >> "$list"
        local lo
        lo=$(libreoffice_lang)
        if [[ -n $lo ]]; then printf '%s\n' "libreoffice-l10n-$lo" "libreoffice-help-$lo" >> "$list"; fi
    fi
    if [[ $INCLUDE_VIRT == 1 ]]; then
        printf '%s\n' virt-manager qemu-system-x86 libvirt-daemon-system >> "$list"
    fi
    if [[ $INCLUDE_INSTALLER == 1 ]]; then
        printf '%s\n' calamares calamares-settings-debian >> "$list"
    fi
}

write_desktop_settings() {
    local root=$LB/config/includes.chroot
    mkdir -p "$root/etc/dconf/profile" "$root/etc/dconf/db/local.d" \
             "$root/etc/xdg" "$root/etc/skel/.config/fcitx5"

    local cjk='' ui='' doc='' mono='' title='' desk='' monitor='System Monitor'
    case ${LOCALE%%.*} in
        ja_JP) cjk=JP ;;  zh_CN|zh_SG) cjk=SC ;;  zh_TW) cjk=TC ;;  zh_HK) cjk=HK ;;  ko_KR) cjk=KR ;;
    esac
    if [[ -n $cjk ]]; then
        ui="font-name='Noto Sans CJK $cjk 10'"
        doc="document-font-name='Noto Sans CJK $cjk 10'"
        mono="monospace-font-name='Noto Sans Mono CJK $cjk 10'"
        title="titlebar-font='Noto Sans CJK $cjk Bold 10'"
        desk="font='Noto Sans CJK $cjk 10'"
    fi
    if [[ $LOCALE == ja_JP.* ]]; then monitor='システムモニター'; fi

    mkdir -p "$root/usr/share/okatsugi"
    printf 'OKATSUGI_LOCALE=%s\nOKATSUGI_TIMEZONE=%s\n' "$LOCALE" "$TIMEZONE" > "$root/usr/share/okatsugi/locale.env"

    # システム既定値（ユーザーは後から自由に変更できる）
    printf 'user-db:user\nsystem-db:local\n' > "$root/etc/dconf/profile/user"
    cat > "$root/etc/dconf/db/local.d/00-okatsugi" <<EOF
[org/cinnamon]
panels-enabled=['1:0:bottom']
panels-height=['1:40']

[org/cinnamon/desktop/interface]
icon-theme='Papirus'
$ui

[org/gnome/desktop/interface]
$doc
$mono

[org/cinnamon/desktop/wm/preferences]
$title

[org/cinnamon/desktop/background]
picture-options='none'
color-shading-type='solid'
primary-color='#35586c'

[org/nemo/desktop]
$desk

[org/nemo/preferences]
default-folder-viewer='icon-view'
default-sort-order='name'
show-hidden-files=false
confirm-trash=true

[org/cinnamon/desktop/keybindings]
custom-list=['custom0']

[org/cinnamon/desktop/keybindings/media-keys]
logout=@as []

[org/cinnamon/desktop/keybindings/custom-keybindings/custom0]
name='$monitor'
command='gnome-system-monitor'
binding=['<Control><Alt>Delete']
EOF

    cat > "$root/etc/xdg/mimeapps.list" <<'EOF'
[Default Applications]
text/plain=l3afpad.desktop
inode/directory=nemo.desktop
text/html=chromium.desktop
x-scheme-handler/http=chromium.desktop
x-scheme-handler/https=chromium.desktop
EOF

    # 文字入力（fcitx5）。入力方式は言語に合わせる
    local im=''
    case ${LOCALE%%.*} in
        ja_JP) im=mozc ;;  zh_CN|zh_SG) im=pinyin ;;  zh_TW|zh_HK) im=chewing ;;
        ko_KR) im=hangul ;;  vi_VN) im=unikey ;;
    esac
    {
        printf '[Groups/0]\nName=Default\nDefault Layout=%s\nDefaultIM=%s\n\n' "$KEYBOARD" "${im:-keyboard-$KEYBOARD}"
        printf '[Groups/0/Items/0]\nName=keyboard-%s\nLayout=\n\n' "$KEYBOARD"
        if [[ -n $im ]]; then printf '[Groups/0/Items/1]\nName=%s\nLayout=\n\n' "$im"; fi
        printf '[GroupOrder]\n0=Default\n'
    } > "$root/etc/skel/.config/fcitx5/profile"
    {
        printf '[Hotkey]\nEnumerateWithTriggerKeys=True\n\n[Hotkey/TriggerKeys]\n'
        case $im in
            mozc) printf '0=Zenkaku_Hankaku\n1=Control+space\n' ;;
            hangul) printf '0=Hangul\n1=Control+space\n' ;;
            *) printf '0=Control+space\n' ;;
        esac
    } > "$root/etc/skel/.config/fcitx5/config"
}

# Live 起動専用の設定（インストール後のシステムには適用されない）
write_live_session() {
    local root=$LB/config/includes.chroot
    mkdir -p "$root/etc/okatsugi" "$root/etc/systemd/system" "$root/usr/local/sbin"
    cat > "$root/etc/okatsugi/live.conf" <<EOF
LIVE_USER=okatsugi
LIVE_PASSWORD='$LIVE_PASSWORD'
AUTOLOGIN=$AUTOLOGIN
EOF
    # 起動時に 1 つの処理が待つ最大の時間（systemd の既定は 90 秒。oneshot の処理には影響しない）
    if (( BOOT_TIMEOUT > 0 )); then
        mkdir -p "$root/etc/systemd/system.conf.d" "$root/etc/systemd/user.conf.d"
        printf '[Manager]\nDefaultTimeoutStartSec=%ss\nDefaultDeviceTimeoutSec=%ss\n' "$BOOT_TIMEOUT" "$BOOT_TIMEOUT" \
            > "$root/etc/systemd/system.conf.d/90-okatsugi-timeout.conf"
        printf '[Manager]\nDefaultTimeoutStartSec=%ss\n' "$BOOT_TIMEOUT" > "$root/etc/systemd/user.conf.d/90-okatsugi-timeout.conf"
    fi
    cat > "$root/usr/local/sbin/okatsugi-live-setup" <<'EOF'
#!/bin/sh
# Live 起動のときだけ実行する初期設定
set -e
grep -qw boot=live /proc/cmdline || exit 0
. /etc/okatsugi/live.conf

echo "$LIVE_USER:$LIVE_PASSWORD" | chpasswd

# ログイン画面の暗転を止め、必要なら自動ログインする
mkdir -p /etc/lightdm/lightdm.conf.d
{
    echo '[Seat:*]'
    echo 'xserver-command=X -s 0 -dpms'
    if [ "$AUTOLOGIN" = 1 ]; then
        echo "autologin-user=$LIVE_USER"
        echo 'autologin-user-timeout=0'
        echo 'autologin-session=cinnamon'
    fi
} > /etc/lightdm/lightdm.conf.d/60-okatsugi-live.conf

# ログイン後の暗転・自動ロック・自動サスペンドを止める
cat > /etc/dconf/db/local.d/10-okatsugi-live <<'DCONF'
[org/cinnamon/desktop/session]
idle-delay=uint32 0

[org/cinnamon/desktop/screensaver]
lock-enabled=false

[org/cinnamon/settings-daemon/plugins/power]
sleep-display-ac=0
sleep-display-battery=0
sleep-inactive-ac-timeout=0
sleep-inactive-battery-timeout=0
idle-dim-ac=false
idle-dim-battery=false
lock-on-suspend=false
DCONF
dconf update
EOF
    chmod 755 "$root/usr/local/sbin/okatsugi-live-setup"
    cat > "$root/etc/systemd/system/okatsugi-live.service" <<'EOF'
[Unit]
Description=Okatsugi Linux live session setup
ConditionKernelCommandLine=boot=live
After=live-config.service
Before=display-manager.service lightdm.service

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/okatsugi-live-setup

[Install]
WantedBy=multi-user.target
EOF
}

# Windows と同じ PC で使っても時計がずれないようにする
write_clock_settings() {
    [[ $RTC_LOCAL == 1 ]] || return 0
    mkdir -p "$LB/config/includes.chroot/etc"
    printf '0.0 0 0.0\n0\nLOCAL\n' > "$LB/config/includes.chroot/etc/adjtime"
}

# 起動補助（描画モード）と診断コマンド
write_tools() {
    local bin=$LB/config/includes.chroot/usr/local/bin
    mkdir -p "$bin" "$LB/config/includes.chroot/etc/okatsugi"
    echo "$GFX_MODE" > "$LB/config/includes.chroot/etc/okatsugi/graphics"
    cat > "$bin/okatsugi-run" <<'EOF'
#!/bin/sh
# 使い方: okatsugi-run <craft|codium> コマンド [引数...]
# 描画モード: compat（既定）/ software / native … okatsugi-gfx で切り替え
kind=$1
cmd=$2
shift 2
conf=${XDG_CONFIG_HOME:-$HOME/.config}/okatsugi/graphics
mode=${OKATSUGI_GFX:-$(cat "$conf" 2>/dev/null || cat /etc/okatsugi/graphics 2>/dev/null)}
mode=${mode:-compat}
flags=
case $kind in
    craft)
        case $mode in
            compat)   export WGPU_BACKEND=gl ;;
            software) export WGPU_BACKEND=gl LIBGL_ALWAYS_SOFTWARE=1 ;;
        esac ;;
    codium)
        case $mode in
            compat)   flags=--disable-gpu ;;
            software) flags=--disable-gpu; export LIBGL_ALWAYS_SOFTWARE=1 ;;
        esac
        # Live 起動中はキーリングの入力待ちを避ける（保存した認証情報の保護は弱い）
        if grep -qw boot=live /proc/cmdline; then flags="$flags --password-store=basic"; fi ;;
esac
logdir=${XDG_CACHE_HOME:-$HOME/.cache}/okatsugi
if mkdir -p "$logdir"; then
    exec >"$logdir/${cmd##*/}.log" 2>&1
    echo "okatsugi-run: mode=$mode flags=$flags cmd=$cmd"
fi
exec "$cmd" $flags "$@"
EOF
    cat > "$bin/okatsugi-gfx" <<'EOF'
#!/bin/sh
conf=${XDG_CONFIG_HOME:-$HOME/.config}/okatsugi/graphics
case ${1:-} in
    compat|software|native)
        mkdir -p "${conf%/*}"
        echo "$1" > "$conf"
        echo "描画モードを $1 にしました。"
        echo "画面が出ないまま残っているアプリは、次のコマンドで終了してから起動してください。"
        echo "  pkill -if craft ; pkill codium"
        echo "※ Live 起動では、再起動するとこの設定は元に戻ります。" ;;
    "")
        echo "現在: $(cat "$conf" 2>/dev/null || cat /etc/okatsugi/graphics 2>/dev/null || echo compat)"
        echo "切り替え: okatsugi-gfx compat | software | native" ;;
    *)
        echo "compat, software, native のいずれかを指定してください。" >&2
        exit 1 ;;
esac
EOF
    cat > "$bin/okatsugi-diag" <<'EOF'
#!/bin/sh
# 不具合調査用の情報を 1 つのファイルにまとめる（MailCraft のログは含めない）
out=${1:-$HOME/okatsugi-diag.txt}
run() { echo; echo "### $*"; timeout 20 "$@" 2>&1 | tail -n 200; }
{
    echo "Okatsugi 診断 $(date)"
    run cat /usr/share/okatsugi/skipped.txt
    run uname -r
    run cat /proc/cmdline
    run cat /sys/kernel/security/lsm
    run systemd-analyze time
    run sh -c "systemd-analyze blame --no-pager | head -n 30"
    run systemd-analyze critical-chain --no-pager
    run systemctl --failed --no-pager
    # インストーラー（Calamares）: 起動に必要な画像があるか、起動時のログ
    run python3 -I /usr/local/lib/okatsugi/brand.py calamares-check /
    run sh -c 'grep -E "^branding:" /etc/calamares/settings.conf; ls -l /etc/calamares/branding/*/'
    run sh -c 'tail -n 40 "$HOME/.cache/calamares/session.log"'
    run sudo -n tail -n 40 /root/.cache/calamares/session.log
    run free -h
    run findmnt -no SOURCE,FSTYPE,OPTIONS /run/live/medium
    run sh -c 'for d in /sys/bus/usb/devices/*; do [ -f "$d/speed" ] && echo "$(cat "$d/speed") Mbps $(cat "$d/product" 2>/dev/null)"; done'
    # live-config の各処理が終わった時刻（間隔が長いところが時間のかかった処理）
    run sudo -n ls -ltr --time-style=full-iso /var/lib/live/config
    run sh -c "sudo -n journalctl -b --no-pager -o short-monotonic -u live-config.service -u ldconfig.service"
    run sudo -n cat /var/log/live/config.log
    run sh -c "sudo -n journalctl -b --no-pager -o short-monotonic -u udisks2.service -u NetworkManager.service -u ModemManager.service -u virtlogd.service -u virtlockd.service -u blueman-mechanism.service"
    run sh -c "sudo -n dmesg | grep -iE 'usb [0-9]|I/O error|squashfs' | grep -vi serialnumber"
    run lspci -nnk
    run ls -l /dev/dri
    run glxinfo -B
    run vulkaninfo --summary
    run sh -c "sudo -n dmesg | grep -iE 'firmware|drm|gpu'"
    run sh -c "ps -eo pid,stat,etime,comm | grep -iE 'craft|codium' | grep -vi mailcraft"
    run systemctl --user --no-pager status xdg-desktop-portal
    run journalctl --user -b --no-pager -p warning -n 80 -u 'xdg-desktop-portal*'
    for f in "$HOME"/.cache/okatsugi/*.log "$HOME"/.config/*craft/logs/*.log \
             $(find "$HOME/.config/VSCodium/logs" -name main.log 2>/dev/null | sort | tail -n 1); do
        case $f in *[Mm]ail[Cc]raft*) continue ;; esac
        [ -f "$f" ] && run tail -n 60 "$f"
    done
} > "$out"
echo "保存しました: $out"
echo "他の人に送る前に、中身に個人情報がないか確認してください。"
EOF
    cat > "$bin/okatsugi-brandcheck" <<'EOF'
#!/bin/sh
# Debian のロゴ画像がこの Live システムと ISO の中に残っていないかを調べる
# 使い方: okatsugi-brandcheck [報告の保存先]
out=${1:-$HOME/okatsugi-brandcheck.txt}
medium=
[ -d /usr/lib/live/mount/medium ] && medium="--medium /usr/lib/live/mount/medium"
[ -z "$medium" ] && [ -d /run/live/medium ] && medium="--medium /run/live/medium"
echo "調べています（1〜2 分かかります）…"
# shellcheck disable=SC2086
python3 -I /usr/local/lib/okatsugi/brand.py audit / $medium --report "$out"
rc=$?
echo "報告を保存しました: $out"
[ "$rc" -eq 0 ] && echo "Debian のロゴ画像は見つかりませんでした。" || echo "見つかったものがあります。報告を確認してください。"
# インストーラー（Calamares）が起動に必要な画像が揃っているか
if [ -f /etc/calamares/settings.conf ]; then
    cal=$(python3 -I /usr/local/lib/okatsugi/brand.py calamares-check /)
    crc=$?
    echo "$cal" | tee -a "$out"
    [ "$crc" -eq 0 ] || rc=1
fi
exit "$rc"
EOF
    chmod 755 "$bin/okatsugi-run" "$bin/okatsugi-gfx" "$bin/okatsugi-diag" "$bin/okatsugi-brandcheck"
}

# ムササビの起動画面、アイコン、ISO 作成中に使う補助プログラム
write_extras() {
    local share=$LB/config/includes.chroot/usr/share/okatsugi
    local lib=$LB/config/includes.chroot/usr/local/lib/okatsugi
    mkdir -p "$share" "$lib"
    cat > "$share/splash.svg" <<'SVG'
<?xml version="1.0" encoding="UTF-8"?>
<!-- Okatsugi Linux 起動画面（独自に描いたムササビ） SPDX-License-Identifier: MIT OR Apache-2.0 -->
<svg xmlns="http://www.w3.org/2000/svg" width="640" height="480" viewBox="0 0 640 480">
  <defs>
    <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#0a1430"/>
      <stop offset="1" stop-color="#16283f"/>
    </linearGradient>
  </defs>
  <rect width="640" height="480" fill="url(#sky)"/>
  <g fill="#ffffff" opacity="0.55">
    <circle cx="52" cy="150" r="1.4"/><circle cx="138" cy="24" r="1.2"/><circle cx="232" cy="140" r="1"/>
    <circle cx="330" cy="36" r="1.5"/><circle cx="378" cy="128" r="1"/><circle cx="612" cy="196" r="1.3"/>
    <circle cx="28" cy="318" r="1"/><circle cx="604" cy="352" r="1.2"/><circle cx="352" cy="82" r="0.9"/>
    <circle cx="623" cy="30" r="1.4"/><circle cx="190" cy="170" r="0.9"/>
  </g>
  <circle cx="510" cy="104" r="78" fill="#f6e6ac"/>
  <circle cx="536" cy="80" r="13" fill="#ecd993"/>
  <circle cx="482" cy="142" r="8" fill="#ecd993"/>
  <!-- ムササビ -->
  <g transform="translate(500 108) rotate(-24) scale(0.86)">
    <path d="M6 48 C 20 92, 52 112, 96 104" fill="none" stroke="#5a3825" stroke-width="27" stroke-linecap="round"/>
    <path d="M8 52 C 22 90, 52 106, 92 100" fill="none" stroke="#7a5037" stroke-width="13" stroke-linecap="round"/>
    <path d="M-92 -52 Q -50 -30 -20 -44 L 20 -44 Q 50 -30 92 -52 Q 68 4 80 60 Q 42 42 18 58 L -18 58 Q -42 42 -80 60 Q -68 4 -92 -52 Z"
          fill="#8d5c3c" stroke="#4e3020" stroke-width="3.5" stroke-linejoin="round"/>
    <path d="M0 -36 C 30 -30, 34 36, 0 56 C -34 36, -30 -30, 0 -36 Z" fill="#f3e1c4"/>
    <g fill="#e2b49b" stroke="#4e3020" stroke-width="2">
      <circle cx="-92" cy="-52" r="8"/><circle cx="92" cy="-52" r="8"/>
      <circle cx="-80" cy="60" r="8"/><circle cx="80" cy="60" r="8"/>
    </g>
    <path d="M-27 -80 Q -34 -112 -9 -92 Z M27 -80 Q 34 -112 9 -92 Z" fill="#8d5c3c" stroke="#4e3020" stroke-width="3" stroke-linejoin="round"/>
    <ellipse cx="0" cy="-64" rx="33" ry="29" fill="#8d5c3c" stroke="#4e3020" stroke-width="3"/>
    <path d="M-26 -74 Q -33 -54 -18 -42 Q -6 -35 0 -44 Q 6 -35 18 -42 Q 33 -54 26 -74 Q 24 -55 10 -52 Q 0 -57 -10 -52 Q -24 -55 -26 -74 Z" fill="#f3e1c4"/>
    <circle cx="-13" cy="-66" r="9" fill="#1d1411"/><circle cx="13" cy="-66" r="9" fill="#1d1411"/>
    <circle cx="-10" cy="-69" r="3" fill="#ffffff"/><circle cx="16" cy="-69" r="3" fill="#ffffff"/>
    <ellipse cx="0" cy="-51" rx="4.5" ry="3.2" fill="#d9808a"/>
    <path d="M-6 -44 Q -3 -40 0 -45 Q 3 -40 6 -44" fill="none" stroke="#4e3020" stroke-width="1.8" stroke-linecap="round"/>
  </g>
  <g stroke="#cfe0ff" stroke-width="2.5" stroke-linecap="round" opacity="0.45">
    <path d="M596 138 L 628 124"/><path d="M588 164 L 616 152"/><path d="M570 188 L 590 180"/>
  </g>
  <text x="34" y="70" font-family="Noto Sans CJK JP, sans-serif" font-size="42" font-weight="bold" fill="#ffffff">Okatsugi Linux</text>
</svg>
SVG
    cat > "$share/memo.svg" <<'SVG'
<?xml version="1.0" encoding="UTF-8"?>
<!-- メモ帳アイコン（独自作成） SPDX-License-Identifier: MIT OR Apache-2.0 -->
<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
  <rect x="18" y="12" width="86" height="108" rx="8" fill="#fffdf4" stroke="#44546a" stroke-width="5"/>
  <path d="M18 20 a8 8 0 0 1 8-8 h70 a8 8 0 0 1 8 8 v14 h-86 z" fill="#f2b13c" stroke="#44546a" stroke-width="5" stroke-linejoin="round"/>
  <g stroke="#6d7f99" stroke-width="6" stroke-linecap="round">
    <path d="M33 52 h56"/><path d="M33 70 h56"/><path d="M33 88 h36"/>
  </g>
  <g transform="translate(88 92) rotate(45)">
    <rect x="-9" y="-46" width="18" height="62" rx="3" fill="#2f80d1" stroke="#1d3b5c" stroke-width="4"/>
    <path d="M-9 16 L 0 34 L 9 16 Z" fill="#f3d2a4" stroke="#1d3b5c" stroke-width="4" stroke-linejoin="round"/>
    <rect x="-9" y="-46" width="18" height="12" rx="3" fill="#e8707c" stroke="#1d3b5c" stroke-width="4"/>
  </g>
</svg>
SVG
    cat > "$lib/desktop-setup.py" <<'PY'
# アプリ名に機能名を付け、下部のバーに固定する
# 使い方: desktop-setup.py <ロケール>
import collections, glob, json, os, re, sys

TAG = (sys.argv[1] if len(sys.argv) > 1 else 'ja_JP.UTF-8').split('.')[0]
LANG = TAG.split('_')[0]

APPS = {
    'photocraft': '写真編集 (PhotoCraft)',
    'vectorcraft': 'イラスト作成 (VectorCraft)',
    'filmcraft': '動画編集 (FilmCraft)',
    'lightcraft': '写真の現像と管理 (LightCraft)',
    'pdfcraft': 'PDF 編集 (PDFCraft)',
    'effectcraft': '映像効果 (EffectCraft)',
    'designcraft': '冊子・紙面レイアウト (DesignCraft)',
    'figcraft': '画面デザイン (FigCraft)',
    'texturecraft': '3D の塗装 (TextureCraft)',
    'materialcraft': '3D の素材作成 (MaterialCraft)',
    'stencilcraft': '切り抜き・レーザー加工 (StencilCraft)',
    'anicraft': 'アニメ作成 (AniCraft)',
    'wordcraft': '文書作成 (WordCraft)',
    'soundcraft': '音声・音楽編集 (SoundCraft)',
    'deckcraft': 'スライド作成 (DeckCraft)',
    'cadcraft': '2D・3D 製図 (CADCraft)',
    'gridcraft': '表計算 (GridCraft)',
    'solidcraft': '3D CAD (SolidCraft)',
    'mailcraft': 'メール・予定表 (MailCraft)',
    'chromium': 'ウェブ閲覧 (Chromium)',
    'l3afpad': 'メモ帳 (L3afpad)',
    'codium': 'コード編集 (VSCodium)',
    'remmina': 'リモート接続 (Remmina)',
    'virtmanager': '仮想マシン (virt-manager)',
}
# 日本語以外では、名前だけでは用途が分からないアプリにだけ英語の機能名を付ける
APPS_EN = {
    'photocraft': 'Photo Editor (PhotoCraft)',
    'vectorcraft': 'Vector Drawing (VectorCraft)',
    'filmcraft': 'Video Editor (FilmCraft)',
    'lightcraft': 'Photo Library (LightCraft)',
    'pdfcraft': 'PDF Editor (PDFCraft)',
    'effectcraft': 'Motion Graphics (EffectCraft)',
    'designcraft': 'Page Layout (DesignCraft)',
    'figcraft': 'UI Design (FigCraft)',
    'texturecraft': '3D Painting (TextureCraft)',
    'materialcraft': '3D Materials (MaterialCraft)',
    'stencilcraft': 'Stencil Cutting (StencilCraft)',
    'anicraft': '2D Animation (AniCraft)',
    'wordcraft': 'Word Processor (WordCraft)',
    'soundcraft': 'Audio Editor (SoundCraft)',
    'deckcraft': 'Presentations (DeckCraft)',
    'cadcraft': 'CAD Drafting (CADCraft)',
    'gridcraft': 'Spreadsheet (GridCraft)',
    'solidcraft': '3D CAD (SolidCraft)',
    'mailcraft': 'Mail and Calendar (MailCraft)',
}
ICONS = {'l3afpad': '/usr/share/okatsugi/memo.svg'}
LOCAL = '/usr/local/share/applications'

def norm(s):
    return re.sub('[^a-z0-9]', '', s.lower())

def entry(path):
    values, main = {}, False
    for line in open(path, encoding='utf-8', errors='replace'):
        line = line.rstrip('\n')
        if line.startswith('['):
            main = line.strip() == '[Desktop Entry]'
        elif main and '=' in line:
            k, v = line.split('=', 1)
            values.setdefault(k.strip(), v.strip())
    return values

def rename(src, dst, name, icon):
    add, drop = [], None
    if name and LANG == 'ja':
        add, drop = ['Name[ja]=' + name], r'Name\[ja(_JP)?\]\s*='
    elif name:
        add, drop = ['Name=' + name], r'Name(\[(%s|%s)\])?\s*=' % (LANG, TAG)
    if icon:
        add.append('Icon=' + icon)
    out, main = [], False
    for line in open(src, encoding='utf-8', errors='replace').read().split('\n'):
        if line.startswith('['):
            main = line.strip() == '[Desktop Entry]'
            out.append(line)
            if main:
                out += add
            continue
        if main and ((drop and re.match(drop, line)) or (icon and re.match(r'Icon(\[[^]]*\])?\s*=', line))):
            continue
        out.append(line)
    open(dst, 'w', encoding='utf-8').write('\n'.join(out))
    os.chmod(dst, 0o644)

files = {}
for d in ('/usr/share/applications', LOCAL):
    for p in glob.glob(d + '/*.desktop'):
        files[os.path.basename(p)] = p

found = {}
for base, path in sorted(files.items()):
    e = entry(path)
    if e.get('NoDisplay', '').lower() == 'true':
        continue
    stem, shown = norm(base[:-len('.desktop')]), norm(e.get('Name', ''))
    for key in APPS:
        if key not in found and (stem == key or shown == key or (key.endswith('craft') and stem.endswith(key))):
            found[key] = base
            break

os.makedirs(LOCAL, exist_ok=True)
for key, base in found.items():
    name = (APPS if LANG == 'ja' else APPS_EN).get(key)
    icon = ICONS.get(key)
    if name or icon:
        rename(files[base], os.path.join(LOCAL, base), name, icon)
        print('okatsugi: %s -> %s' % (base, name or icon))

# 下部のバーに固定するアプリ（左から順。最初に見つかったものを使う）
PINS = [
    ['nemo.desktop'], ['chromium.desktop'], ['l3afpad.desktop'],
    ['@wordcraft', 'libreoffice-writer.desktop'], ['@gridcraft', 'libreoffice-calc.desktop'],
    ['@deckcraft', 'libreoffice-impress.desktop'], ['@pdfcraft'], ['@photocraft'],
    ['@vectorcraft'], ['@filmcraft'], ['codium.desktop'], ['org.gnome.Terminal.desktop'],
]
pins = []
for choices in PINS:
    for c in choices:
        base = found.get(c[1:]) if c.startswith('@') else c
        if base and (base in files or os.path.exists(os.path.join(LOCAL, base))):
            pins.append(base)
            break

schemas = glob.glob('/usr/share/cinnamon/applets/grouped-window-list@cinnamon.org/**/settings-schema.json', recursive=True)
if not schemas:
    raise SystemExit('下部バーの設定ファイルが見つかりません')
for s in schemas:
    with open(s, encoding='utf-8') as f:
        data = json.load(f, object_pairs_hook=collections.OrderedDict)
    data['pinned-apps']['default'] = pins
    with open(s, 'w', encoding='utf-8') as f:
        json.dump(data, f, indent=4, ensure_ascii=False)
print('okatsugi: pinned ' + ' '.join(pins))
PY
    cat > "$lib/codium-lang-setup.py" <<'PY'
# 表示言語パックを、新しいユーザーの初期状態に組み込む（初回起動からその言語にする）
# 使い方: codium-lang-setup.py <言語パック.vsix> <ホームの雛形>
import hashlib, json, os, shutil, sys, zipfile

vsix, home = sys.argv[1], os.path.abspath(sys.argv[2])
ext_root = os.path.join(home, '.vscode-oss', 'extensions')

with zipfile.ZipFile(vsix) as z:
    pkg = json.loads(z.read('extension/package.json').decode('utf-8-sig'))
    ext_id = ('%s.%s' % (pkg['publisher'], pkg['name'])).lower()
    version = pkg['version']
    dirname = '%s-%s' % (ext_id, version)
    if os.path.basename(dirname) != dirname:
        raise SystemExit('言語パックの名前が不正です')
    dest = os.path.join(ext_root, dirname)
    shutil.rmtree(dest, ignore_errors=True)
    for info in z.infolist():
        if info.is_dir() or not info.filename.startswith('extension/'):
            continue
        target = os.path.normpath(os.path.join(dest, info.filename[len('extension/'):]))
        if not target.startswith(dest + os.sep):
            raise SystemExit('言語パックに不正なパスがあります')
        os.makedirs(os.path.dirname(target), exist_ok=True)
        with z.open(info) as src, open(target, 'wb') as out:
            shutil.copyfileobj(src, out)

loc = pkg['contributes']['localizations'][0]
lang = loc['languageId'].lower()
translations = {t['id']: os.path.normpath(os.path.join(dest, t['path'])) for t in loc['translations']}
if not os.path.isfile(translations.get('vscode', '')):
    shutil.rmtree(dest, ignore_errors=True)
    raise SystemExit('言語パックに本体の翻訳がありません')

def save(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False)

save(os.path.join(ext_root, 'extensions.json'), [{
    'identifier': {'id': ext_id}, 'version': version,
    'location': {'$mid': 1, 'path': dest, 'scheme': 'file'},
    'relativeLocation': dirname,
}])
# VS Code は起動時にこのファイルを読んで表示言語を決める
save(os.path.join(home, '.config', 'VSCodium', 'languagepacks.json'), {lang: {
    'hash': hashlib.md5((ext_id + version).encode()).hexdigest(),
    'label': loc.get('localizedLanguageName') or loc.get('languageName'),
    'extensions': [{'extensionIdentifier': {'id': ext_id}, 'version': version}],
    'translations': translations,
}})
save(os.path.join(home, '.vscode-oss', 'argv.json'), {'locale': lang})
print('okatsugi: VSCodium の言語パック %s %s を組み込みました' % (lang, version))
PY
    cat > "$lib/installer-setup.py" <<'PY'
# インストーラー (Calamares) を地域に合わせ、アプリメニューからだけ起動するようにする
# 使い方: installer-setup.py <ロケール> <タイムゾーン>
import glob, os, re, sys

LOCALE, TIMEZONE = sys.argv[1], sys.argv[2]
JA = LOCALE.startswith('ja_')

def read(p):
    return open(p, encoding='utf-8').read()

def write(p, s):
    open(p, 'w', encoding='utf-8').write(s)

# PC の時計を日本時間のまま使う指定なら、インストーラーに UTC へ書き換えさせない
settings = '/etc/calamares/settings.conf'
if os.path.exists('/etc/adjtime') and 'LOCAL' in read('/etc/adjtime'):
    write(settings, re.sub(r'(?m)^[ \t]*-[ \t]*hwclock[ \t]*\n', '', read(settings)))

# 場所の初期値をビルド環境のタイムゾーンにする
region, _, zone = TIMEZONE.partition('/')
if zone and region != 'Etc':
    conf = '/etc/calamares/modules/locale.conf'
    base = next((p for p in (conf, '/usr/share/calamares/modules/locale.conf') if os.path.exists(p)), None)
    text = read(base) if base else '---\n'
    for key, value in (('region', region), ('zone', zone)):
        line = '%s: "%s"' % (key, value)
        if re.search(r'(?m)^%s:' % key, text):
            text = re.sub(r'(?m)^%s:.*$' % key, line, text)
        else:
            text = text.rstrip('\n') + '\n' + line + '\n'
    os.makedirs(os.path.dirname(conf), exist_ok=True)
    write(conf, text)

# 表示名
NAME = 'Okatsugi Linux をインストール' if JA else 'Install Okatsugi Linux'
renamed = 0
for p in glob.glob('/usr/share/applications/*.desktop'):
    s = read(p)
    if not re.search(r'(?m)^Exec=.*install-debian', s):
        continue
    out, main = [], False
    for line in s.split('\n'):
        if line.startswith('['):
            main = line.strip() == '[Desktop Entry]'
            out.append(line)
            if main:
                out += ['Name=' + NAME] + (['Name[ja]=' + NAME] if JA else [])
            continue
        if main and re.match(r'(Name(\[[^]]*\])?|NoDisplay)\s*=', line):
            continue
        out.append(line)
    write(p, '\n'.join(out))
    renamed += 1
for p in glob.glob('/etc/calamares/branding/*/branding.desc'):
    s = read(p)
    s = re.sub(r'(?m)^([ \t]+(?:productName|versionedName):).*$', r'\1 "Okatsugi Linux"', s)
    s = re.sub(r'(?m)^([ \t]+(?:shortProductName|shortVersionedName):).*$', r'\1 "Okatsugi"', s)
    write(p, s)
if not renamed:
    print('OKATSUGI-WARN: インストーラーのメニュー項目が見つかりません')

# ログイン時にデスクトップへアイコンを置く設定を外す
removed = 0
for p in glob.glob('/etc/xdg/autostart/*.desktop'):
    with open(p, encoding='utf-8', errors='replace') as f:
        found = re.search(r'(?m)^Exec=.*add-calamares-desktop-icon', f.read())
    if found:
        os.remove(p)
        removed += 1
if not removed:
    print('OKATSUGI-WARN: デスクトップにインストーラーを置く設定が見つかりません（アイコンが残る可能性があります）')
PY
}

# ISO にまとめる直前に、起動メニューを調整する
write_binary_hook() {
    local hook=$LB/config/hooks/normal/0900-okatsugi.hook.binary
    mkdir -p "${hook%/*}"
    {
        echo '#!/usr/bin/python3'
        echo "INSTALLER = $INCLUDE_INSTALLER"
        cat <<'PY'
# 起動メニュー: 数秒で Live を自動起動し、背景をムササビにする
import glob, os, re, shutil

def read(p):
    return open(p, encoding='utf-8', errors='surrogateescape').read()

def write(p, s):
    open(p, 'w', encoding='utf-8', errors='surrogateescape').write(s)

def warn(m):
    print('OKATSUGI-WARN: ' + m, flush=True)

# Debian インストーラーのカーネルを起動する行
INST = re.compile(r'(?mi)^[ \t]*(?:linux|linuxefi|linux16|kernel)[ \t]+\S*/(?:install(?:\.[\w-]+)?|d-i)/\S*(?:vmlinuz|linux)')
LIVE = re.compile(r'(?mi)^[ \t]*(?:linux|linuxefi|linux16|kernel)[ \t]+\S*/live/')
OPEN = re.compile(r'^\s*(menuentry|submenu)\b.*\{\s*$')
LABEL = re.compile(r'(?i)^\s*label\b')
BOUND = re.compile(r'(?i)^\s*(label\b|menu\s+(begin|end|separator)\b|include\b)')
BOOTS = re.compile(r'(?mi)^\s*(linux|kernel|com32|localboot|config)\b')

def block_end(lines, i):
    depth = 0
    for j in range(i, len(lines)):
        s = lines[j].strip()
        if s.endswith('{') and not s.startswith('#'):
            depth += 1
        elif s == '}':
            depth -= 1
        if depth == 0:
            return j
    return None

def clean_grub(lines, gone):
    out, changed, i = [], False, 0
    while i < len(lines):
        words = lines[i].split()
        if words[:1] == ['source'] and len(words) > 1 and os.path.basename(words[1].strip('"\'')) in gone:
            out.append('true'); changed = True; i += 1; continue
        m = OPEN.match(lines[i])
        j = block_end(lines, i) if m else None
        if j is None:
            out.append(lines[i]); i += 1; continue
        if m.group(1) == 'menuentry':
            if INST.search('\n'.join(lines[i:j + 1])):
                out.append('true'); changed = True
            else:
                out += lines[i:j + 1]
        else:
            inner, c = clean_grub(lines[i + 1:j], gone)
            if c and not any(OPEN.match(x) or x.split()[:1] in (['source'], ['configfile']) for x in inner):
                out.append('true')
            else:
                out += [lines[i]] + inner + [lines[j]]
            changed = changed or c
        i = j + 1
    return out, changed

def remove_grub_installer(files):
    gone = set()
    while True:
        result, before = {}, len(gone)
        for f in files:
            lines, changed = clean_grub(read(f).split('\n'), gone)
            if changed:
                result[f] = lines
                if not any(OPEN.match(x) or x.split()[:1] == ['source'] for x in lines):
                    gone.add(os.path.basename(f))
        if len(gone) == before:
            return {f: '\n'.join(v) for f, v in result.items()}

def drop_labels(lines):
    out, changed, i = [], False, 0
    while i < len(lines):
        if not LABEL.match(lines[i]):
            out.append(lines[i]); i += 1; continue
        j = i + 1
        while j < len(lines) and not BOUND.match(lines[j]):
            j += 1
        if INST.search('\n'.join(lines[i:j])):
            changed = True
        else:
            out += lines[i:j]
        i = j
    return out, changed

def included(line):
    w = line.split()
    return os.path.basename(w[1]) if len(w) > 1 and w[0].lower() == 'include' else None

def drop_dead_menus(lines):
    stack, out = [], []
    for line in lines:
        w = line.lower().split()
        if w[:2] == ['menu', 'begin']:
            stack.append(out); out = [line]
        elif w[:2] == ['menu', 'end'] and stack:
            out.append(line)
            block, out = out, stack.pop()
            body = '\n'.join(block[1:-1])
            if BOOTS.search(body) or any(included(x) for x in block):
                out += block
        else:
            out.append(line)
    while stack:
        block, out = out, stack.pop()
        out += block
    return out

def remove_syslinux_installer(files):
    data, changed = {}, set()
    for f in files:
        data[f], c = drop_labels(read(f).split('\n'))
        if c:
            data[f] = drop_dead_menus(data[f])
            changed.add(f)
    gone = set()
    while True:
        new = {os.path.basename(f) for f in changed
               if not any(LABEL.match(x) or included(x) for x in data[f])} - gone
        if not new:
            break
        gone |= new
        for f in files:
            kept = [x for x in data[f] if included(x) not in gone]
            if kept != data[f]:
                data[f] = kept
                changed.add(f)
    return {f: '\n'.join(drop_dead_menus(data[f])) for f in changed}

def apply_if_live_remains(files, result, label):
    text = '\n'.join(result.get(f, read(f)) for f in files)
    if not LIVE.search(text):
        warn(label + ' の起動項目を読み取れないため、インストーラー項目は残しました')
        return
    for f, s in result.items():
        write(f, s)

def main():
    root = None
    for c in ('.', 'binary', 'chroot/binary', '/binary'):
        if os.path.isfile(os.path.join(c, 'boot/grub/grub.cfg')) or os.path.isfile(os.path.join(c, 'isolinux/isolinux.cfg')):
            root = os.path.abspath(c)
            break
    if root is None:
        warn('起動メニューの場所が見つからず、自動起動を設定できませんでした')
        return
    top = os.path.dirname(root)
    grub = sorted(glob.glob(os.path.join(root, 'boot/grub/*.cfg')))
    iso = sorted(glob.glob(os.path.join(root, 'isolinux/*.cfg')))

    # 起動メニューの Debian インストーラーは日本語にならないので外し、
    # アプリメニューのインストーラーを使う
    if INSTALLER:
        apply_if_live_remains(grub, remove_grub_installer(grub), 'GRUB (UEFI)')
        apply_if_live_remains(iso, remove_syslinux_installer(iso), 'ISOLINUX (BIOS)')

    # 5 秒で Live を起動する
    main_grub = os.path.join(root, 'boot/grub/grub.cfg')
    if os.path.isfile(main_grub):
        write(main_grub, read(main_grub).rstrip('\n') +
              '\n\n# okatsugi-autoboot\nset default=0\nset timeout_style=menu\nset timeout=5\n')
    else:
        warn('grub.cfg がないため、UEFI の自動起動を設定できませんでした')
    main_iso = os.path.join(root, 'isolinux/isolinux.cfg')
    if os.path.isfile(main_iso):
        for f in iso:
            s = read(f)
            t = re.sub(r'(?mi)^([ \t]*)timeout[ \t]+\d+[ \t]*$', r'\g<1>timeout 50', s)
            if t != s:
                write(f, t)
        s = read(main_iso)
        if not re.search(r'(?m)^[ \t]*timeout 50$', s):
            write(main_iso, s.rstrip('\n') + '\ntimeout 50\n')
    else:
        warn('isolinux.cfg がないため、BIOS の自動起動を設定できませんでした')

    # 背景画像
    share = next((d for d in (os.path.join(top, 'chroot/usr/share/okatsugi'), '/usr/share/okatsugi')
                  if os.path.isfile(os.path.join(d, 'boot-640.png'))), None)
    replaced = []
    if share:
        small, large = os.path.join(share, 'boot-640.png'), os.path.join(share, 'boot-1024.png')
        if not os.path.isfile(large):
            large = small
        targets = set(glob.glob(os.path.join(root, 'isolinux/splash*.png')))
        for f in iso:
            for name in re.findall(r'(?mi)^[ \t]*menu[ \t]+background[ \t]+(\S+\.png)', read(f)):
                targets.add(os.path.join(root, 'isolinux', os.path.basename(name)))
        for t in targets:
            shutil.copyfile(small, t); replaced.append(t)
        targets = set(glob.glob(os.path.join(root, 'boot/grub/**/splash*.png'), recursive=True))
        for theme in glob.glob(os.path.join(root, 'boot/grub/**/theme.txt'), recursive=True):
            for name in re.findall(r'(?m)^[ \t]*desktop-image[ \t]*:[ \t]*"([^"]+\.png)"', read(theme)):
                base = root if name.startswith('/') else os.path.dirname(theme)
                p = os.path.normpath(os.path.join(base, name.lstrip('/')))
                if p.startswith(root + os.sep) and os.path.isdir(os.path.dirname(p)):
                    targets.add(p)
        for t in targets:
            shutil.copyfile(large, t); replaced.append(t)
    if not replaced:
        warn('起動画面の背景を差し替えられませんでした（標準の画面になります）')

    pool = []
    if INSTALLER:
        for pkg in ('grub-pc', 'grub-efi-amd64'):
            found = glob.glob(os.path.join(root, 'pool', '**', pkg + '_*.deb'), recursive=True)
            pool += found
            if not found:
                warn('インストールに使う ' + pkg + ' が ISO 内に見つかりません（インストールに失敗する可能性）')

    with open(os.path.join(top, 'okatsugi-bootmenu.txt'), 'w', encoding='utf-8', errors='surrogateescape') as r:
        for f in sorted(glob.glob(os.path.join(root, 'boot/grub/*.cfg')) + iso +
                        glob.glob(os.path.join(root, 'boot/grub/**/theme.txt'), recursive=True)):
            r.write('===== %s\n%s\n' % (os.path.relpath(f, root), read(f)))
        r.write('===== 差し替えた画像\n' + ''.join(os.path.relpath(p, root) + '\n' for p in replaced))
        r.write('===== GRUB パッケージ\n' + ''.join(os.path.relpath(p, root) + '\n' for p in pool))
    print('okatsugi: 起動メニューを調整しました')

try:
    main()
except Exception as e:
    warn('起動メニューの調整中にエラー: %r' % (e,))
PY
    } > "$hook"
    chmod 755 "$hook"
}

write_hooks() {
    local dir=$LB/config/hooks/normal
    mkdir -p "$dir"
    cat > "$dir/0500-okatsugi.hook.chroot" <<'EOF'
#!/bin/sh
set -e
export DEBIAN_FRONTEND=noninteractive

# 追加の .deb（Craft シリーズ、MailCraft、VSCodium）
mkdir -p /usr/share/okatsugi /usr/local/share/applications
: > /usr/share/okatsugi/skipped.txt

# メニューやダブルクリックからの起動を okatsugi-run 経由にする
wrap_desktop() {  # <パッケージ名> <craft|codium>
    for f in $(dpkg -L "$1" | grep '^/usr/share/applications/.*\.desktop$' || true); do
        sed -e '/^DBusActivatable=/d' \
            -e "s|^Exec=|Exec=/usr/local/bin/okatsugi-run $2 |" \
            "$f" > "/usr/local/share/applications/${f##*/}"
    done
}

if ls /opt/okatsugi-debs/*.deb >/dev/null 2>&1; then
    apt-get update
    for deb in /opt/okatsugi-debs/*.deb; do
        pkg=$(dpkg-deb -f "$deb" Package)
        if apt-get install -y "$deb"; then
            if [ "$pkg" = codium ]; then wrap_desktop "$pkg" codium; else wrap_desktop "$pkg" craft; fi
        else
            echo "OKATSUGI-SKIP: ${deb##*/} をインストールできませんでした"
            echo "${deb##*/}" >> /usr/share/okatsugi/skipped.txt
            dpkg --purge --force-remove-reinstreq "$pkg" || true
            apt-get -f install -y
        fi
    done
fi
rm -rf /opt/okatsugi-debs

# Live 起動専用の初期設定を有効にする
systemctl enable okatsugi-live.service

# ネットワークがつながるまで待つ処理は、Live でも普通のデスクトップでも不要で、
# 回線がないと最大 1 分起動を止めるだけなので、止めておく
systemctl mask NetworkManager-wait-online.service systemd-networkd-wait-online.service || true

# VSCodium の更新用リポジトリ（署名検証に通らない場合は登録しない）
if [ -f /usr/share/keyrings/vscodium-archive-keyring.gpg ]; then
    cat > /etc/apt/sources.list.d/vscodium.sources <<'REPO'
Types: deb
URIs: https://download.vscodium.com/debs
Suites: vscodium
Components: main
Architectures: amd64
Signed-By: /usr/share/keyrings/vscodium-archive-keyring.gpg
REPO
    if ! apt-get update -o APT::Update::Error-Mode=any; then
        echo "W: VSCodium repository was not added (apt update failed)"
        rm -f /etc/apt/sources.list.d/vscodium.sources
        apt-get update
    fi
fi

# 言語とタイムゾーン（ビルドした環境に合わせる）
. /usr/share/okatsugi/locale.env
sed -i -e "s/^# *\($OKATSUGI_LOCALE UTF-8\)/\1/" -e 's/^# *\(en_US.UTF-8 UTF-8\)/\1/' /etc/locale.gen
grep "^$OKATSUGI_LOCALE UTF-8" /etc/locale.gen >/dev/null || echo "$OKATSUGI_LOCALE UTF-8" >> /etc/locale.gen
locale-gen
update-locale LANG="$OKATSUGI_LOCALE"
ln -sf "/usr/share/zoneinfo/$OKATSUGI_TIMEZONE" /etc/localtime
echo "$OKATSUGI_TIMEZONE" > /etc/timezone

# 文字入力
im-config -n fcitx5
mkdir -p /etc/skel/.config/autostart
cp /usr/share/applications/org.fcitx.Fcitx5.desktop /etc/skel/.config/autostart/

# デスクトップ既定値
dconf update

# 表示名（base-files の更新で戻らないように divert する）
dpkg-divert --local --rename --add /usr/lib/os-release
sed -e 's/^PRETTY_NAME=.*/PRETTY_NAME="Okatsugi Linux (Debian 13 based)"/' \
    -e 's/^NAME=.*/NAME="Okatsugi Linux"/' \
    /usr/lib/os-release.distrib > /usr/lib/os-release

# ムササビの起動画面（ISO 作成の最後に起動メニューへ入れる）
for size in "640 480" "1024 768"; do
    set -- $size
    rsvg-convert -w "$1" -h "$2" -o "/usr/share/okatsugi/boot-$1.png" /usr/share/okatsugi/splash.svg ||
        echo "OKATSUGI-WARN: 起動画面の画像を作れませんでした"
done

# アプリ名に機能名を付け、下部のバーに固定する
python3 -I /usr/local/lib/okatsugi/desktop-setup.py "$OKATSUGI_LOCALE" ||
    echo "OKATSUGI-WARN: アプリの機能名と下部バーの設定ができませんでした"

# VSCodium の表示言語パックを、新しいユーザーの初期状態に組み込む
vsix=/usr/share/okatsugi/codium-lang.vsix
if [ -f "$vsix" ] && [ -x /usr/share/codium/bin/codium ]; then
    python3 -I /usr/local/lib/okatsugi/codium-lang-setup.py "$vsix" /etc/skel ||
        echo "OKATSUGI-WARN: VSCodium の言語パックを組み込めませんでした"
    rm -f "$vsix"
fi

# インストーラー
if [ -f /etc/calamares/settings.conf ]; then
    python3 -I /usr/local/lib/okatsugi/installer-setup.py "$OKATSUGI_LOCALE" "$OKATSUGI_TIMEZONE" ||
        echo "OKATSUGI-WARN: インストーラーの調整ができませんでした"
fi

# Debian のロゴ画像を取り除く（Cinnamon の本体が desktop-base に必須で依存するため、パッケージではなく画像を消す）
python3 -I /usr/local/lib/okatsugi/brand.py setup ||
    echo "OKATSUGI-WARN: Debian のロゴ画像を取り除けませんでした"

# 起動時の ldconfig を省くので、共有ライブラリの一覧はここで作り直しておく
ldconfig

# インストール後の / が 0750 になる live-build の不具合への対策
chmod 755 /
EOF
    chmod 755 "$dir/0500-okatsugi.hook.chroot"
}

# Debian のロゴ画像を取り除き、残っていないかを検査する道具（ISO にも入れる。ISO では okatsugi-brandcheck で使う）
write_brand_tool() {
    local lib=$LB/config/includes.chroot/usr/local/lib/okatsugi
    mkdir -p "$lib"
    cat > "$lib/brand.py" <<'BRANDEOF'
#!/usr/bin/python3
# Okatsugi Linux: Debian のロゴ・ブランド画像を取り除き（setup）、残っていないかを検査する（audit）。
#
#   brand.py setup
#       ISO を作る途中（chroot の中）で実行する。desktop-base が持つ Debian のロゴ入りの画像と、
#       Calamares の Debian 用の画像（インストーラーを入れた構成のみ）を、取り除くか Okatsugi の画像に差し替える。
#   brand.py calamares-check [<ルート>]
#       インストーラー（Calamares）が起動に必要とする画像が全部あるかを調べる（0 = ある / 1 = 欠けている / 3 = 設定なし）
#   brand.py audit <ルート> [--medium <ISO の中身のフォルダ>]... [--report <出力ファイル>]
#       ルート（ISO の元になる chroot、または起動中の Live の「/」）と ISO の中身を調べ、結果を書く。
#       終了コード: 0 = 見つからない / 1 = 見つかった / 2 = 使い方の誤り
#
# 検査は「ファイルの名前」「持ち主のパッケージ」「差し替えの記録」で調べます。画像の中身（絵）は見ていません。
# SPDX-License-Identifier: MIT OR Apache-2.0
import hashlib
import os
import re
import shutil
import struct
import subprocess
import sys
import zlib

IMAGE_EXT = ('.png', '.svg', '.svgz', '.jpg', '.jpeg', '.xpm', '.ico', '.icon', '.webp', '.gif', '.bmp')
# 名前に Debian のロゴを思わせる語がある画像。.deb ファイルの種類を表すアイコンなどは除く
BRAND_NAME = re.compile(r'(?i)(debian|openlogo|swirl)')
NOT_BRAND = re.compile(r'(?i)(vnd\.debian|binary-package|x-deb\b|x-debian|debian-?package|\bdebconf)')
# Debian のロゴ入りの画像を持つパッケージ（Cinnamon の本体が必須で依存している）
BRAND_PACKAGES = ('desktop-base',)
KEEP_PREFIX = ('/usr/share/doc/', '/usr/share/lintian/', '/usr/share/glib-2.0/schemas/', '/usr/share/man/')
# 走査しない場所
SKIP_DIRS = ('/proc', '/sys', '/dev', '/run', '/tmp', '/var/cache', '/var/lib/apt', '/var/log', '/media', '/mnt',
             '/usr/lib/live/mount', '/usr/share/doc', '/usr/share/man', '/usr/share/info', '/usr/share/locale',
             '/usr/share/okatsugi', '/opt/okatsugi-debs')
STATE = '/usr/share/okatsugi/brand-setup.txt'
LOGO_SVG = '/usr/share/okatsugi/logo.svg'
# Calamares（インストーラー）の見た目の設定。ここにある画像は「消さずに」差し替える
# （branding.desc が参照する画像が 1 枚でも無いと、Calamares は何も表示せずに終了するため）
CAL_BASES = ('/etc/calamares/branding', '/usr/share/calamares/branding')
CAL_SIZES = {'productWelcome': (640, 320)}      # 補うときの大きさ（それ以外は 256×256）


def is_image(name):
    return name.lower().endswith(IMAGE_EXT)


def is_brand_name(name):
    return is_image(name) and bool(BRAND_NAME.search(name)) and not NOT_BRAND.search(name)


def dpkg_files(root, pkg):
    p = os.path.join(root, 'var/lib/dpkg/info', pkg + '.list')
    try:
        with open(p, encoding='utf-8', errors='replace') as f:
            return [l.rstrip('\n') for l in f if l.startswith('/')]
    except OSError:
        return []


def keep(path):
    return path.startswith(KEEP_PREFIX)


# ---- setup ---------------------------------------------------------------------------------------
# 試験のために、ルートを環境変数で変えられるようにしてある（通常は「/」）
R = os.environ.get('OKATSUGI_BRAND_ROOT', '/')


def real(p):
    return os.path.join(R, p.lstrip('/'))


def under(p, dirs):
    return any(p == d or p.startswith(d + '/') for d in dirs)


def make_logo_svg():
    """起動画面（splash.svg）のムササビだけを取り出して、背景のないロゴ（logo.svg）を作る。"""
    try:
        s = open(real('/usr/share/okatsugi/splash.svg'), encoding='utf-8').read()
    except OSError:
        return False
    a = s.find('<!-- ムササビ -->')
    if a < 0:
        return False
    b = s.find('\n  </g>\n', a)
    if b < 0:
        return False
    group = s[a:b + len('\n  </g>')]
    group = re.sub(r'<g transform="[^"]*">', '<g transform="rotate(-24)">', group, count=1)
    svg = ('<?xml version="1.0" encoding="UTF-8"?>\n'
           '<!-- Okatsugi Linux ロゴ（独自に描いたムササビ） SPDX-License-Identifier: MIT OR Apache-2.0 -->\n'
           '<svg xmlns="http://www.w3.org/2000/svg" width="320" height="320" viewBox="-160 -160 320 320">\n'
           + group + '\n</svg>\n')
    with open(real(LOGO_SVG), 'w', encoding='utf-8') as f:
        f.write(svg)
    return True


def png_size(path):
    with open(path, 'rb') as f:
        head = f.read(24)
    if head[:8] != b'\x89PNG\r\n\x1a\n' or head[12:16] != b'IHDR':
        return None
    return struct.unpack('>II', head[16:24])


def blank_png(path, w, h):
    """rsvg-convert が使えないときの代わり: 透明な PNG"""
    raw = (b'\x00' + b'\x00\x00\x00\x00' * w) * h

    def chunk(t, d):
        c = struct.pack('>I', len(d)) + t + d
        return c + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
    data = (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0))
            + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))
    with open(path, 'wb') as f:
        f.write(data)


def render_png(path, w, h):
    """ロゴを w×h の透明な画像の中央に置いて PNG にする（大きさは元の画像と同じにする）"""
    w, h = max(1, min(w, 4096)), max(1, min(h, 4096))
    logo = real(LOGO_SVG)
    if shutil.which('rsvg-convert') and os.path.exists(logo):
        tmp = path + '.tmp.svg'
        try:
            svg = open(logo, encoding='utf-8').read()
            svg = svg.replace('width="320" height="320"', 'width="%d" height="%d"' % (w, h), 1)
            with open(tmp, 'w', encoding='utf-8') as f:
                f.write(svg)
            r = subprocess.run(['rsvg-convert', '-o', path + '.new', tmp],
                               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            if r.returncode == 0 and os.path.exists(path + '.new') and png_size(path + '.new') == (w, h):
                os.replace(path + '.new', path)
                return
        except OSError:
            pass
        finally:
            for t in (tmp, path + '.new'):
                try:
                    os.remove(t)
                except OSError:
                    pass
    blank_png(path, w, h)


def in_cal_branding(rel):
    return under(rel, CAL_BASES)


def cal_active_name(root):
    """Calamares が使う branding の名前（settings.conf の branding:）"""
    try:
        with open(os.path.join(root, 'etc/calamares/settings.conf'), encoding='utf-8', errors='replace') as f:
            for l in f:
                m = re.match(r'''^branding:\s*["']?([^"'#\s]+)''', l)
                if m:
                    return m.group(1)
    except OSError:
        pass
    return 'default'


def cal_desc_dir(root):
    name = cal_active_name(root)
    for base in CAL_BASES:
        d = os.path.join(root, base.lstrip('/'), name)
        if os.path.isfile(os.path.join(d, 'branding.desc')):
            return d
    return None


def _yaml_value(s):
    m = re.match(r'''^\s*(?:"([^"]*)"|'([^']*)'|([^\s#]+))''', s)
    if not m:
        return ''
    return next(g for g in m.groups() if g is not None)


def cal_refs(d):
    """branding.desc が参照するファイル（images: と slideshow:）を [(キー, 値)] で返す"""
    try:
        with open(os.path.join(d, 'branding.desc'), encoding='utf-8', errors='replace') as f:
            lines = f.read().split('\n')
    except OSError:
        return []
    refs, block = [], None
    for l in lines:
        if not l.strip() or l.lstrip().startswith('#'):
            continue
        top = re.match(r'^([A-Za-z_]\w*):\s*(.*)$', l)
        if top:
            block = top.group(1)
            if block == 'slideshow' and _yaml_value(top.group(2)):
                refs.append(('slideshow', _yaml_value(top.group(2))))
            continue
        if block == 'images':
            m = re.match(r'^\s+([A-Za-z_]\w*):\s*(.*)$', l)
            if m and _yaml_value(m.group(2)):
                refs.append((m.group(1), _yaml_value(m.group(2))))
        elif block == 'slideshow':
            m = re.match(r'^\s+-\s*(.*)$', l)
            if m and _yaml_value(m.group(1)):
                refs.append(('slideshow', _yaml_value(m.group(1))))
    return refs


def cal_check(root):
    """Calamares が起動時に必要とする画像・スライドの有無を調べる。
    戻り値: (branding のフォルダ または None, 調べた数, [(キー, 値, 実際のパス)] 欠けているもの)"""
    d = cal_desc_dir(root)
    if d is None:
        return None, 0, []
    checked, missing = 0, []
    for key, v in cal_refs(d):
        # 拡張子のない名前はアイコンテーマの名前として扱われる（存在を確かめられない）
        if not (v.lower().endswith(IMAGE_EXT + ('.qml',)) or '/' in v):
            continue
        checked += 1
        p = os.path.join(root, v.lstrip('/')) if v.startswith('/') else os.path.join(d, v)
        if not os.path.exists(p):
            missing.append((key, v, p))
    return d, checked, missing


def write_blank_svg(path):
    with open(path, 'w', encoding='utf-8') as f:
        f.write('<?xml version="1.0" encoding="UTF-8"?>\n<svg xmlns="http://www.w3.org/2000/svg" width="1" height="1"/>\n')


def replace_in_place(rp, have_logo, size=None):
    """画像 rp を、同じ場所・同じ名前のまま Okatsugi のロゴ（または透明な画像）に差し替える。
    PNG 以外の形式（jpg など）には PNG の中身を入れる（Qt は拡張子でなく中身で読める）。"""
    low = rp.lower()
    if low.endswith('.svg'):
        if have_logo:
            shutil.copyfile(real(LOGO_SVG), rp)
        else:
            write_blank_svg(rp)
    elif low.endswith('.svgz'):
        import gzip
        src = real(LOGO_SVG)
        data = open(src, 'rb').read() if have_logo and os.path.exists(src) else (
            b'<?xml version="1.0"?>\n<svg xmlns="http://www.w3.org/2000/svg" width="1" height="1"/>\n')
        with open(rp, 'wb') as f:
            f.write(gzip.compress(data))
    else:
        w, h = size or (png_size(rp) if os.path.isfile(rp) else None) or (800, 600)
        render_png(rp, w, h)


def cal_repair(have_logo):
    """branding.desc が参照するのに無い画像を補う。補えなかったものを返す"""
    _d, _n, missing = cal_check(R)
    fixed, bad = [], []
    for key, v, p in missing:
        low = v.lower()
        if low.endswith('.qml') or (low.endswith('.svg') and not have_logo):
            bad.append(v)
            continue
        try:
            os.makedirs(os.path.dirname(p), exist_ok=True)
            replace_in_place(p, have_logo, CAL_SIZES.get(key, (256, 256)))
            fixed.append(rel_of(p))
        except OSError:
            bad.append(v)
    return fixed, bad


def remove_empty_dirs(paths):
    dirs = sorted({os.path.dirname(p) for p in paths}, key=len, reverse=True)
    for d in dirs:
        while len(d) > len(R.rstrip('/')) + 1:
            try:
                os.rmdir(d)
            except OSError:
                break
            d = os.path.dirname(d)


def calamares_branding_files():
    """Debian 用の Calamares のブランド画像（calamares-settings-debian のもの、または debian という名前のフォルダ）"""
    found = set()
    for p in dpkg_files(R, 'calamares-settings-debian'):
        rp = real(p)
        if '/branding/' in p and is_image(p) and os.path.isfile(rp) and not os.path.islink(rp):
            found.add(rp)
    for base in ('/etc/calamares/branding', '/usr/share/calamares/branding'):
        if not os.path.isdir(real(base)):
            continue
        for d in os.listdir(real(base)):
            if 'debian' not in d.lower():
                continue
            for dp, _dn, fn in os.walk(os.path.join(real(base), d)):
                for n in fn:
                    rp = os.path.join(dp, n)
                    if is_image(n) and os.path.isfile(rp) and not os.path.islink(rp):
                        found.add(rp)
    return sorted(found)


def rel_of(rp):
    return '/' + os.path.relpath(rp, R)


def setup():
    have_logo = make_logo_svg()
    if not have_logo:
        print('OKATSUGI-WARN: ロゴ（logo.svg）を作れませんでした。Calamares の画像は透明な画像に差し替えます')
    removed = []

    def drop(rp):
        try:
            os.remove(rp)
            removed.append(rp)
        except OSError as e:
            print('OKATSUGI-WARN: %s を消せませんでした: %s' % (rel_of(rp), e))

    for pkg in BRAND_PACKAGES:
        for p in dpkg_files(R, pkg):
            rp = real(p)
            if keep(p) or os.path.isdir(rp) and not os.path.islink(rp):
                continue
            if os.path.isfile(rp) or os.path.islink(rp):
                drop(rp)
    # 名前に Debian のロゴを思わせる語がある画像（desktop-base 以外のパッケージのもの）
    for top in ('/usr/share', '/usr/lib', '/etc', '/opt'):
        for dp, dn, fn in os.walk(real(top)):
            rdp = rel_of(dp)
            if under(rdp, SKIP_DIRS):
                dn[:] = []
                continue
            for n in fn:
                rp = os.path.join(dp, n)
                # Calamares の画像は、消さずに下で差し替える（消すとインストーラーが起動しなくなる）
                if (is_brand_name(n) and not keep(rel_of(rp)) and not in_cal_branding(rel_of(rp))
                        and (os.path.isfile(rp) or os.path.islink(rp))):
                    drop(rp)
    remove_empty_dirs(removed)
    replaced, repaired = [], []
    for rp in calamares_branding_files():
        try:
            replace_in_place(rp, have_logo)
            replaced.append(rel_of(rp))
        except OSError as e:
            print('OKATSUGI-WARN: %s を差し替えられませんでした: %s' % (rel_of(rp), e))
    # branding.desc が参照するのに無い画像があると、Calamares は何も表示せずに終了する。補っておく
    repaired, bad = cal_repair(have_logo)
    if repaired:
        print('OKATSUGI-WARN: インストーラーが参照する画像 %d 件が無かったため、Okatsugi の画像で補いました: %s' %
              (len(repaired), ' '.join(repaired[:5])))
    if bad:
        print('OKATSUGI-WARN: インストーラー（Calamares）が参照するファイルが無く、起動できない可能性があります: %s' %
              ' '.join(bad[:5]))
    if R == '/' and shutil.which('gtk-update-icon-cache') and os.path.isdir('/usr/share/icons/hicolor'):
        subprocess.run(['gtk-update-icon-cache', '-f', '-t', '/usr/share/icons/hicolor'],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    os.makedirs(os.path.dirname(real(STATE)), exist_ok=True)
    with open(real(STATE), 'w', encoding='utf-8') as f:
        f.write('# Debian のロゴ画像の除去・差し替えの記録（ISO を作るときに自動で書かれます）\n')
        f.write('removed-count: %d\n' % len(removed))
        for rp in sorted(removed)[:400]:
            f.write('removed: %s\n' % rel_of(rp))
        for p in replaced:
            f.write('replaced: %s\n' % p)
        for p in repaired:
            f.write('repaired: %s\n' % p)
    print('Debian のロゴ画像: 取り除いた %d 件、Calamares の画像を差し替え %d 件（補った画像 %d 件）' %
          (len(removed), len(replaced), len(repaired)))


# ---- audit ---------------------------------------------------------------------------------------

def read_state(root):
    done = set()
    try:
        with open(os.path.join(root, STATE.lstrip('/')), encoding='utf-8') as f:
            for l in f:
                if l.startswith(('replaced: ', 'dropped: ', 'repaired: ')):
                    done.add(l.split(': ', 1)[1].rstrip('\n'))
    except OSError:
        pass
    return done


def sha256(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for b in iter(lambda: f.read(1 << 20), b''):
            h.update(b)
    return h.hexdigest()


def audit_root(root, findings, notes):
    root = os.path.abspath(root)
    brand_owned = set()
    for pkg in BRAND_PACKAGES:
        brand_owned.update(p for p in dpkg_files(root, pkg) if not keep(p))
    cal_owned = {p for p in dpkg_files(root, 'calamares-settings-debian') if '/branding/' in p and is_image(p)}
    replaced = read_state(root)
    kept_names = []
    skip = tuple(os.path.join(root, d.lstrip('/')) for d in SKIP_DIRS)
    for dp, dn, fn in os.walk(root):
        if dp in skip or dp.startswith(tuple(s + '/' for s in skip)):
            dn[:] = []
            continue
        for n in fn:
            full = os.path.join(dp, n)
            rel = '/' + os.path.relpath(full, root)
            if os.path.islink(full):
                continue
            if rel in brand_owned and is_image(n):
                findings.append(('desktop-base の画像', rel))
            elif rel in replaced:
                if is_brand_name(n):
                    kept_names.append(rel)
            elif rel in cal_owned:
                findings.append(('Calamares の Debian 用の画像（差し替えの記録なし）', rel))
            elif is_brand_name(n):
                findings.append(('名前に Debian のロゴを思わせる語がある画像', rel))
    if kept_names:
        notes.append('ファイル名に debian を含む画像が %d 件ありますが、Okatsugi の画像に差し替え済みです'
                     '（インストーラーの設定ファイルが名前で参照するため、名前は変えていません）。例: %s' %
                     (len(kept_names), sorted(kept_names)[0]))
    for pkg in BRAND_PACKAGES:
        if dpkg_files(root, pkg):
            notes.append('パッケージ %s が入っています（画像は取り除く設定です。取り除かれたかは上の一覧で分かります）。' % pkg)
    if os.path.exists(os.path.join(root, STATE.lstrip('/'))):
        notes.append('ロゴ画像の除去・差し替えの記録があります（%s）。' % STATE)
    else:
        notes.append('ロゴ画像の除去・差し替えの記録（%s）がありません。除去の処理が実行されていない可能性があります。' % STATE)
    return root


def audit_medium(medium, root, findings, notes):
    ours = set()
    for n in ('boot-640.png', 'boot-1024.png', 'boot-splash.png'):
        p = os.path.join(root, 'usr/share/okatsugi', n)
        if os.path.isfile(p):
            ours.add(sha256(p))
    for dp, _dn, fn in os.walk(medium):
        for n in fn:
            full = os.path.join(dp, n)
            rel = '[ISO]/' + os.path.relpath(full, medium)
            if is_brand_name(n):
                findings.append(('ISO の中の、名前に Debian のロゴを思わせる語がある画像', rel))
            elif is_image(n) and re.search(r'(?i)(splash|background|logo)', n):
                if ours and sha256(full) not in ours:
                    findings.append(('ISO の起動画面の画像が Okatsugi のものと一致しません', rel))
    for d in ('install', 'd-i') + tuple(
            x for x in (os.listdir(medium) if os.path.isdir(medium) else []) if x.startswith('install.')):
        dd = os.path.join(medium, d)
        if os.path.isdir(dd) and any(f.startswith('initrd') for _p, _d, fs in os.walk(dd) for f in fs):
            notes.append('ISO にインストーラー（debian-installer）の initrd（%s/）が入っています。'
                         '中に Debian のロゴ画像を含みますが、起動メニューからは起動できません。'
                         'Debian のロゴを一切入れたくない場合は、インストーラーなし（DISTRIBUTOR=1）で作ってください。' % d)
            break


def audit(argv):
    media, report, root = [], None, None
    it = iter(argv)
    for a in it:
        if a == '--medium':
            media.append(next(it, ''))
        elif a == '--report':
            report = next(it, '')
        elif root is None:
            root = a
        else:
            return 2
    if root is None or not os.path.isdir(root) or any(not os.path.isdir(m) for m in media):
        print('使い方: brand.py audit <ルート> [--medium <ISO の中身>]... [--report <出力ファイル>]', file=sys.stderr)
        return 2
    findings, notes = [], []
    absroot = audit_root(root, findings, notes)
    for m in media:
        audit_medium(m, absroot, findings, notes)
    lines = ['Debian のロゴ画像の検査（名前・持ち主のパッケージ・差し替えの記録で調べています。画像の中身は見ていません）',
             '調べた場所: %s%s' % (root, ''.join(' と ' + m for m in media)),
             '見つかった件数: %d' % len(findings), '']
    kinds = {}
    for k, p in findings:
        kinds.setdefault(k, []).append(p)
    for k, ps in kinds.items():
        lines.append('■ %s（%d 件）' % (k, len(ps)))
        lines += ['  ' + p for p in sorted(ps)[:200]]
        if len(ps) > 200:
            lines.append('  …ほか %d 件' % (len(ps) - 200))
        lines.append('')
    if notes:
        lines.append('■ 補足')
        lines += ['  ' + n for n in notes]
    text = '\n'.join(lines).rstrip('\n') + '\n'
    if report:
        with open(report, 'w', encoding='utf-8') as f:
            f.write(text)
    print('BRAND-FOUND: %d' % len(findings))
    for k, ps in kinds.items():
        print('BRAND-KIND: %s（%d 件、例: %s）' % (k, len(ps), sorted(ps)[0]))
    for n in notes:
        if 'initrd' in n:
            print('BRAND-NOTE: ' + n)
    if not report:
        print(text)
    return 1 if findings else 0


def calamares_check(argv):
    """インストーラー（Calamares）が起動に必要とする画像・スライドが全部あるかを調べる
    終了コード: 0 = 全部ある / 1 = 欠けている / 2 = 使い方の誤り / 3 = Calamares の設定が見つからない"""
    root = argv[0] if argv else '/'
    if len(argv) > 1 or not os.path.isdir(root):
        print('使い方: brand.py calamares-check [<ルート>]', file=sys.stderr)
        return 2
    d, checked, missing = cal_check(os.path.abspath(root))
    if d is None:
        print('CAL-NONE: Calamares の branding（%s）が見つかりません' % cal_active_name(root))
        return 3
    for key, _v, p in missing:
        print('CAL-MISSING: %s: %s' % (key, p))
    if missing:
        print('CAL-FAIL: %s が参照するファイル %d 件のうち %d 件が無く、インストーラーは起動しません' %
              (d, checked, len(missing)))
        return 1
    print('CAL-OK: %s が参照するファイル %d 件はすべてあります' % (d, checked))
    return 0


def main():
    if len(sys.argv) >= 2 and sys.argv[1] == 'setup' and len(sys.argv) == 2:
        setup()
        return 0
    if len(sys.argv) >= 2 and sys.argv[1] == 'calamares-check':
        return calamares_check(sys.argv[2:])
    if len(sys.argv) >= 3 and sys.argv[1] == 'audit':
        return audit(sys.argv[2:])
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == '__main__':
    sys.exit(main())
BRANDEOF
    chmod 755 "$lib/brand.py"
}

# ---- ビルド環境（Debian 13 の chroot） ---------------------------------------
in_builder() {
    chroot "$BUILDER" /usr/bin/env -i HOME=/root TERM="${TERM:-dumb}" \
        PATH=/usr/sbin:/usr/bin:/sbin:/bin LANG=C.UTF-8 LC_ALL=C.UTF-8 \
        DEBIAN_FRONTEND=noninteractive \
        http_proxy="${http_proxy:-}" https_proxy="${https_proxy:-}" "$@"
}

prepare_builder() {
    if [[ $SOURCE_ONLY == 1 && ! -f $BUILDER/.okatsugi-ready ]]; then
        die "SOURCE_ONLY=1 は、先に通常のビルドを済ませた環境でだけ使えます。"
    fi
    if [[ ! -f $BUILDER/.okatsugi-ready ]]; then
        log "ビルド用の Debian 13 環境を作ります（初回のみ）"
        if findmnt -rn -o TARGET | grep "^$BUILDER/" >/dev/null; then
            die "$BUILDER 以下にマウントが残っています。'wsl --shutdown' の後で再実行してください。"
        fi
        rm -rf --one-file-system "$BUILDER"
        local script=/usr/share/debootstrap/scripts/$DIST
        [[ -e $script ]] || script=/usr/share/debootstrap/scripts/sid
        debootstrap --variant=minbase --arch="$ARCH" \
            --keyring=/usr/share/keyrings/debian-archive-keyring.gpg \
            --include=ca-certificates "$DIST" "$BUILDER" "$MIRROR" "$script"
        touch "$BUILDER/.okatsugi-ready"
    fi

    # ここでのマウントは専用の名前空間内だけ。終了すると自動で外れる。
    mount -t proc proc "$BUILDER/proc"
    mount --rbind /sys "$BUILDER/sys"
    mount --rbind /dev "$BUILDER/dev"

    cp -L /etc/resolv.conf "$BUILDER/etc/resolv.conf"
    printf '#!/bin/sh\nexit 101\n' > "$BUILDER/usr/sbin/policy-rc.d"
    chmod 755 "$BUILDER/usr/sbin/policy-rc.d"
    cat > "$BUILDER/etc/apt/sources.list" <<EOF
deb $MIRROR $DIST main
deb $MIRROR $DIST-updates main
deb http://security.debian.org/debian-security $DIST-security main
EOF
    # ソースだけを集めるときは、ISO を作ったときの版を保つため、ビルド環境を更新しない
    if [[ $SOURCE_ONLY != 1 ]]; then
        log "live-build を準備します"
        in_builder apt-get update
        in_builder apt-get -y dist-upgrade
        in_builder apt-get -y install live-build debootstrap debian-archive-keyring \
            apt-utils squashfs-tools xorriso cpio file wget rsync xz-utils gnupg python3
    fi
}

configure_live_build() {
    log "ISO の構成を作ります"
    mkdir -p "$LB"
    if [[ -d $LB/config ]]; then
        in_builder bash -c 'cd /build/okatsugi && lb clean'
    fi
    # ダウンロードキャッシュ (cache/) は残して、設定は毎回作り直す
    rm -rf --one-file-system "$LB/config" "$LB/auto" "$LB/local"
    find "$LB" -maxdepth 1 -type f -name '*.iso' -delete
    rm -f "$LB/okatsugi-bootmenu.txt"

    local areas="main" firmware=false installer=none
    if [[ $INCLUDE_FIRMWARE == 1 ]]; then areas="main non-free-firmware"; firmware=true; fi
    if [[ $INCLUDE_INSTALLER == 1 ]]; then installer=live; fi

    local boot="boot=live components locales=$LOCALE timezone=$TIMEZONE keyboard-layouts=$KEYBOARD username=okatsugi hostname=okatsugi"
    if [[ $AUTOLOGIN == 0 ]]; then boot+=" nox11autologin"; fi
    if [[ $RTC_LOCAL == 1 ]]; then boot+=" utc=no"; fi
    # Live 起動では /etc, /var の更新後処理 (ldconfig など) を省く。ISO 作成時に済んでいる。
    boot+=" systemd.condition_needs_update=false"

    local args=(
        --distribution "$DIST"
        --architecture "$ARCH"
        --archive-areas "$areas"
        --mirror-bootstrap "$MIRROR/"
        --mirror-chroot "$MIRROR/"
        --mirror-binary "http://deb.debian.org/debian/"
        --security true
        --updates true
        --apt-recommends true
        --firmware-chroot "$firmware"
        --firmware-binary "$firmware"
        --binary-image iso-hybrid
        --debian-installer "$installer"
        --bootappend-live "$boot"
        --iso-application "Okatsugi Linux"
        --iso-publisher "Okatsugi Linux Project"
        --iso-volume "OKATSUGI"
        --image-name "okatsugi-linux-$VERSION"
    )
    in_builder bash -c 'cd /build/okatsugi && lb config "$@"' lb-config "${args[@]}"

    write_package_list
    write_desktop_settings
    write_live_session
    write_clock_settings
    write_tools
    write_extras
    write_brand_tool
    write_hooks
    write_binary_hook
    fetch_extra_packages
    third_party_licenses
}

verify_packages() {
    local manifest=$LB/chroot.packages.live pkg
    if [[ ! -f $manifest ]]; then
        warn "パッケージ一覧が見つからないため、収録確認を省略します。"
        return 0
    fi
    local required=(cinnamon-core nemo fcitx5 fcitx5-mozc l3afpad chromium podman)
    [[ $INCLUDE_LIBREOFFICE == 1 ]] && required+=(libreoffice)
    [[ $INCLUDE_VSCODIUM == 1 ]] && required+=(codium)
    [[ $INCLUDE_INSTALLER == 1 ]] && required+=(calamares calamares-settings-debian)
    for pkg in "${required[@]}"; do
        awk '{sub(/:.*/, "", $1); print $1}' "$manifest" | grep -x -- "$pkg" >/dev/null ||
            die "ISO に $pkg が入っていません。"
    done
}

# 完成した ISO に、自動起動の設定が実際に入ったかを確かめる
check_boot_menu() {
    [[ -f $LB/okatsugi-bootmenu.txt ]] ||
        echo "起動メニューの調整が実行されませんでした" >> "$WORK/warnings.txt"
    in_builder bash -c 'cd /build/okatsugi && d=$(mktemp -d) && set -- *.iso &&
        xorriso -osirrox on -indev "$1" -extract /boot/grub/grub.cfg "$d/grub.cfg" \
            -extract /isolinux/isolinux.cfg "$d/isolinux.cfg" >/dev/null 2>&1
        grep -qs okatsugi-autoboot "$d/grub.cfg" && grep -Eqs "^[[:space:]]*timeout 50" "$d/isolinux.cfg"
        rc=$?; rm -rf "$d"; exit $rc' ||
        echo "ISO の起動メニューに自動起動の設定が確認できません" >> "$WORK/warnings.txt"
}

# 第三者（Debian のパッケージ以外）のソフトウェアのライセンス文書を集めて、ISO の中に入れる
# （MIT や Apache-2.0 は、配るときにライセンス文と著作権表示を添える条件のため）
# ISO の元になる環境と ISO の中身に、Debian のロゴ画像が残っていないかを検査する
check_branding() {
    local out rc=0 tool=/build/okatsugi/config/includes.chroot/usr/local/lib/okatsugi/brand.py
    log "Debian のロゴ画像が残っていないかを検査します"
    rm -f "$LB/okatsugi-brand-report.txt"
    out=$(in_builder python3 -I "$tool" audit /build/okatsugi/chroot --medium /build/okatsugi/binary \
        --report /build/okatsugi/okatsugi-brand-report.txt) || rc=$?
    case $rc in
        0) echo "  Debian のロゴ画像は見つかりませんでした" ;;
        1)
            warn "Debian のロゴと思われる画像が残っています。報告: okatsugi-linux-$VERSION.brand-report.txt"
            sed -n 's/^BRAND-KIND: /  /p' <<< "$out" >&2
            echo "Debian のロゴと思われる画像が ISO に残っています（$(sed -n 's/^BRAND-FOUND: //p' <<< "$out") 件）。配る前に okatsugi-linux-$VERSION.brand-report.txt を確認してください。" >> "$WORK/warnings.txt" ;;
        *)
            warn "Debian のロゴ画像の検査を実行できませんでした（終了コード $rc）。"
            echo "Debian のロゴ画像の検査を実行できませんでした。ISO を起動して okatsugi-brandcheck で確認してください。" >> "$WORK/warnings.txt" ;;
    esac
    sed -n 's/^BRAND-NOTE: /  補足: /p' <<< "$out"
    check_installer_files "$tool"
}

# インストーラー（Calamares）は、設定が参照する画像が 1 枚でも無いと、何も表示せずに終了する。
# ロゴ除去が必要な画像まで消していないかを、ISO の元になる環境で確かめる
check_installer_files() {
    [[ $INCLUDE_INSTALLER == 1 ]] || return 0
    local tool=$1 out rc=0
    out=$(in_builder python3 -I "$tool" calamares-check /build/okatsugi/chroot) || rc=$?
    if [[ $rc == 0 ]]; then
        echo "  インストーラー（Calamares）が起動に必要な画像は、すべてあります"
        return 0
    fi
    warn "インストーラー（Calamares）が起動に必要なファイルが欠けています。この ISO ではインストーラーが起動しません。"
    sed -n 's/^CAL-\(MISSING\|NONE\|FAIL\): /  /p' <<< "$out" >&2
    echo "インストーラー（Calamares）が起動に必要なファイルが欠けているため、この ISO ではインストーラーが起動しません。$(sed -n 's/^CAL-\(MISSING\|NONE\): //p' <<< "$out" | head -3 | tr '\n' ' ')" >> "$WORK/warnings.txt"
}

write_license_tool() {
    mkdir -p "$BUILDER/usr/local/lib"
    cat > "$BUILDER/usr/local/lib/okatsugi-licenses.py" <<'LICEOF'
#!/usr/bin/env python3
# Okatsugi Linux: 第三者（Debian のパッケージ以外）のソフトウェアのライセンス文書を、1 つのテキストにまとめる。
# 使い方: okatsugi-licenses.py <.deb のフォルダ> <言語パックの .vsix（なければ空でよい）> <出力のテキスト>
# 終了コードは常に 0（ビルドを止めない）。標準出力の最後の行に、文書が見つからなかったパッケージを書く。
# SPDX-License-Identifier: MIT OR Apache-2.0
import glob
import hashlib
import os
import re
import subprocess
import sys
import tarfile
import zipfile

DEBS, VSIX, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
PER_FILE = 300 * 1024      # 1 つの文書の上限
PER_PKG = 8                # 1 つのパッケージから載せる文書の数
LIC = re.compile(r'^(license|licence|copying|notice|unlicense|copyright|third[-_ ]?party[-_ ]?(notices?|licen[cs]es?)?)'
                 r'([-_. ].*)?$', re.I)
SKIP_EXT = ('.html', '.htm', '.gz', '.png', '.svg', '.js', '.json', '.map', '.asar')
SKIP_DIR = ('node_modules/', '/extensions/', '/locales/')


def field(deb, name):
    r = subprocess.run(['dpkg-deb', '-f', deb, name], capture_output=True, text=True)
    return r.stdout.strip() if r.returncode == 0 else ''


def wanted(path, size):
    base = path.rsplit('/', 1)[-1]
    low = base.lower()
    if low.endswith(SKIP_EXT) or any(d in path for d in SKIP_DIR):
        return False
    return bool(LIC.match(base)) and 0 < size


def from_deb(deb):
    """(パス, 本文) の一覧と、大きすぎて載せなかったパスの一覧"""
    got, big, seen = [], [], set()
    p = subprocess.Popen(['dpkg-deb', '--fsys-tarfile', deb], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    try:
        with tarfile.open(fileobj=p.stdout, mode='r|') as tf:
            for m in tf:
                if not m.isfile():
                    continue
                path = re.sub(r'^\./', '', m.name)
                if not wanted(path, m.size):
                    continue
                if m.size > PER_FILE or len(got) >= PER_PKG:
                    big.append(path)
                    continue
                data = tf.extractfile(m).read()
                h = hashlib.sha256(data).hexdigest()
                if h in seen:
                    continue
                seen.add(h)
                got.append((path, data.decode('utf-8', 'replace')))
    except Exception as exc:                      # 壊れた .deb など。ほかのパッケージは続ける
        big.append('（読み取り中にエラー: %s）' % exc)
    finally:
        p.stdout.close()
        p.wait()
    return got, big


def from_vsix(path):
    got = []
    with zipfile.ZipFile(path) as z:
        for n in z.namelist():
            if n.startswith('extension/') and wanted(n, z.getinfo(n).file_size) and z.getinfo(n).file_size <= PER_FILE:
                got.append((n, z.read(n).decode('utf-8', 'replace')))
    return got[:PER_PKG]


parts, missing = [], []
rule = '=' * 70
for deb in sorted(glob.glob(DEBS + '/*.deb')):
    name, ver = field(deb, 'Package') or os.path.basename(deb), field(deb, 'Version') or '不明'
    home = field(deb, 'Homepage') or '（記載なし）'
    got, big = from_deb(deb)
    lines = [rule, 'パッケージ: %s  版: %s' % (name, ver), '配布元: ' + home, rule]
    if got:
        for path, text in got:
            lines += ['', '--- /%s ---' % path, text.rstrip()]
    else:
        missing.append(name)
        lines += ['', 'この .deb の中に、ライセンスの文書（LICENSE、COPYING、NOTICE、copyright など）のファイルは見つかりませんでした。',
                  '配布元（%s）のライセンスを参照してください。' % home]
    if big:
        lines += ['', '（大きいなどの理由で、ここには載せていない文書。インストールされたシステムの同じパスにあります）']
        lines += ['  /' + b for b in big]
    parts.append('\n'.join(lines))

if VSIX and os.path.isfile(VSIX):
    try:
        got = from_vsix(VSIX)
    except Exception:
        got = []
    lines = [rule, '日本語の言語パック（VS Code Japanese Language Pack、Open VSX から取得した .vsix）', rule]
    if got:
        for path, text in got:
            lines += ['', '--- %s ---' % path, text.rstrip()]
    else:
        missing.append('codium-lang.vsix')
        lines += ['', '.vsix の中に、ライセンスの文書は見つかりませんでした。配布元のライセンスを参照してください。']
    parts.append('\n'.join(lines))

head = """Okatsugi Linux  第三者のソフトウェアのライセンス文書

この ISO に含まれる、Debian のパッケージ以外のソフトウェア（Craft シリーズ、MailCraft、SolidCraft、VSCodium など）の
ライセンス文書を、それぞれの .deb（または .vsix）の中から集めたものです。ビルド時に自動で作成しています。
Debian のパッケージのライセンスは、インストールされたシステムの /usr/share/doc/<パッケージ名>/copyright にあります。
各ソフトウェアの一覧と、ライセンスの確認状況は、プロジェクトの THIRD-PARTY.md を参照してください。
"""
os.makedirs(os.path.dirname(OUT), exist_ok=True)
with open(OUT, 'w', encoding='utf-8') as f:
    f.write(head + '\n\n' + '\n\n\n'.join(parts) + '\n')
print('ライセンス文書: %d 件のパッケージを処理（文書なし %d 件）' % (len(parts), len(missing)))
print('NOLICENSE: ' + ', '.join(missing))
LICEOF
    chmod 755 "$BUILDER/usr/local/lib/okatsugi-licenses.py"
}

third_party_licenses() {
    local cfg=$LB/config/includes.chroot vsix=''
    compgen -G "$cfg/opt/okatsugi-debs/*.deb" >/dev/null || [[ -f $cfg/usr/share/okatsugi/codium-lang.vsix ]] || return 0
    [[ -f $cfg/usr/share/okatsugi/codium-lang.vsix ]] && vsix=/build/okatsugi/config/includes.chroot/usr/share/okatsugi/codium-lang.vsix
    log "第三者のソフトウェアのライセンス文書を集めます"
    write_license_tool
    mkdir -p "$cfg/usr/share/doc/okatsugi-linux"
    local out missing=''
    out=$(in_builder python3 /usr/local/lib/okatsugi-licenses.py \
        /build/okatsugi/config/includes.chroot/opt/okatsugi-debs "$vsix" \
        /build/okatsugi/config/includes.chroot/usr/share/doc/okatsugi-linux/THIRD-PARTY-LICENSES.txt) || {
        warn "ライセンス文書の収集に失敗しました。THIRD-PARTY-LICENSES.txt は作られません。"
        echo "第三者のソフトウェアのライセンス文書を集められませんでした。ISO にライセンス文書が入っていません。" >> "$WORK/warnings.txt"
        return 0
    }
    echo "  ${out%%$'\n'*}"
    missing=$(sed -n 's/^NOLICENSE: //p' <<< "$out")
    if [[ -n $missing ]]; then
        warn "ライセンスの文書が .deb の中に見つからなかったもの: $missing"
        echo "ライセンスの文書が .deb の中に見つからなかった第三者パッケージ: $missing（配布元のライセンスを確認してください）" >> "$WORK/warnings.txt"
    fi
}

# ISO に含まれる Debian パッケージの「対応するソース」を集める（GPL などへの対応）
write_source_collector() {
    mkdir -p "$BUILDER/usr/local/lib"
    cat > "$BUILDER/usr/local/lib/okatsugi-collect-source.py" <<'PYEOF'
#!/usr/bin/python3
# Okatsugi Linux: ISO に含まれる Debian パッケージの「対応するソース」を集める。
# build-okatsugi.sh が、ISO を作った直後のビルド用環境の中で実行する。
# 終了コード: 0 = 完全 / 3 = 不完全（取得できないものがある）
# SPDX-License-Identifier: MIT OR Apache-2.0
import datetime
import glob
import gzip
import hashlib
import lzma
import os
import re
import shutil
import subprocess
import sys
import tarfile

VERSION = os.environ['VERSION']
LB = os.environ.get('LB', '/build/okatsugi')
OUT = os.environ.get('SRC_OUT', '/build/source-out')
WORK = os.environ.get('SRC_WORK', '/build/source-work')
LIMIT = int(os.environ.get('SOURCE_LIMIT', str(1900 * 1024 * 1024)))
MIRROR = os.environ.get('MIRROR', 'http://deb.debian.org/debian').rstrip('/')
DIST = os.environ.get('DIST', 'trixie')
AREAS = os.environ.get('AREAS', 'main').split()
INSTALLER = os.environ.get('INSTALLER_EXPECTED', '0') == '1'
BATCH = int(os.environ.get('SOURCE_BATCH', '40'))
# 取得できなかった版を、Debian の snapshot（過去のアーカイブ）から取り直す（0 で無効）
SNAPSHOT = os.environ.get('SNAPSHOT_FALLBACK', '1') == '1'
SNAPSHOT_BASE = os.environ.get('SNAPSHOT_BASE', 'http://snapshot.debian.org').rstrip('/')
PREFIX = 'okatsugi-linux-' + VERSION

issues = []     # 取得できなかったもの・確認できなかったもの（あれば「不完全」）
notes = []      # 参考情報


def say(msg):
    print('  ' + msg, flush=True)


def paragraphs(text):
    for block in re.split(r'\n\s*\n', text):
        d, key = {}, None
        for line in block.splitlines():
            if line[:1] in ' \t' and key:
                d[key] += '\n' + line
            elif ':' in line:
                key, _, val = line.partition(':')
                key = key.lower()
                d[key] = val.strip()
        if d.get('package'):
            yield d


def source_of(d):
    """dpkg の ${source:Package} / ${source:Version} と同じ規則"""
    name, ver = d['package'], d.get('version', '')
    src = d.get('source', '').strip()
    m = re.match(r'^(\S+)\s*\(([^)]+)\)', src)
    if m:
        sname, sver = m.group(1), m.group(2)
    elif src:
        sname, sver = src.split()[0], ver
    else:
        sname, sver = name, ver
    return sname, fix_installer_version(sname, sver)


def fix_installer_version(sname, sver):
    """インストーラーの initrd の部品表には、cdrom-gtk / cdrom-isolinux という名前の疑似パッケージがあり、
    Version が「cdrom-gtk-20250803+deb13u8」のように“種類名-”を前に付けた形になっている。
    ソースの版は「20250803+deb13u8」なので、先頭の「<英字と記号>-」を外す。
    （普通の版番号は数字から始まるので、影響しない）"""
    if sname == 'debian-installer' and not re.match(r'^(\d+:)?\d', sver):
        fixed = re.sub(r'^[A-Za-z][A-Za-z0-9.+_-]*?-(?=\d{8})', '', sver)
        if fixed != sver:
            return fixed
    return sver


def installed(d):
    return d.get('status', '').split()[-1:] == ['installed']


def read_status(path):
    with open(path, encoding='utf-8', errors='replace') as f:
        return [d for d in paragraphs(f.read()) if installed(d)]


def run(cmd, **kw):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, errors='replace', **kw)
    except OSError as exc:      # コマンドがない場合など
        return subprocess.CompletedProcess(cmd, 127, '', str(exc))


def xorriso_extract(iso, isopath, dest):
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    r = run(['xorriso', '-osirrox', 'on', '-indev', iso, '-extract', isopath, dest])
    return r.returncode == 0 and os.path.exists(dest)


# ---- 1. ISO に入っているパッケージの一覧を集める ---------------------------------
entries = {}    # (ソース名, ソース版) -> {'bins': set, 'origins': set}


def add(d, origin):
    sname, sver = source_of(d)
    e = entries.setdefault((sname, sver), {'bins': set(), 'origins': set()})
    e['bins'].add(d['package'])
    e['origins'].add(origin)


# 第三者の .deb（Debian のソースではないので対象外）
third = {}
for p in sorted(glob.glob(LB + '/config/includes.chroot/opt/okatsugi-debs/*.deb')):
    r = run(['dpkg-deb', '-f', p])
    for d in paragraphs(r.stdout):
        third[d['package']] = d

iso_list = sorted(glob.glob(LB + '/*.iso'))
iso = iso_list[0] if iso_list else ''
if not iso:
    issues.append('ISO が見つかりません')

# (a) ISO 本体（Live システム）
status_path = LB + '/chroot/var/lib/dpkg/status'
if not os.path.exists(status_path) and iso:
    say('chroot が見つからないため、ISO の squashfs から一覧を取り出します')
    sq = WORK + '/filesystem.squashfs'
    st_dir = WORK + '/squash'
    if xorriso_extract(iso, '/live/filesystem.squashfs', sq):
        run(['unsquashfs', '-f', '-d', st_dir, sq, 'var/lib/dpkg/status'])
        status_path = st_dir + '/var/lib/dpkg/status'
        os.remove(sq)
if os.path.exists(status_path):
    live = read_status(status_path)
    n = 0
    for d in live:
        if d['package'] in third:
            continue
        add(d, 'live')
        n += 1
    say('Live システムのパッケージ: %d' % n)
    if n < 300:
        issues.append('Live システムのパッケージ数が少なすぎます（%d）' % n)
else:
    issues.append('Live システムの導入済みパッケージ一覧を読めません')

# (b) ISO 上の .deb（インストーラー用の pool、ファームウェア）
bin_root = LB + '/binary'
if not os.path.isdir(bin_root) and iso:
    bin_root = WORK + '/binary'
    for sub in ('/pool', '/firmware', '/install'):
        xorriso_extract(iso, sub, bin_root + sub)
n = 0
for root, _dirs, files in os.walk(bin_root):
    for fn in files:
        if fn.endswith(('.deb', '.udeb')):
            r = run(['dpkg-deb', '-f', os.path.join(root, fn)])
            for d in paragraphs(r.stdout):
                if d['package'] in third:
                    continue
                d.setdefault('status', 'install ok installed')
                add(d, 'iso-pool')
                n += 1
say('ISO 上の .deb: %d' % n)

# (c) インストーラー（d-i）の initrd の中の udeb
def cpio_find(f, suffix):
    """newc 形式の cpio から、名前が suffix で終わる最初のファイルの中身を返す"""
    def skip(n):
        while n > 0:
            got = f.read(min(n, 1 << 20))
            if not got:
                return
            n -= len(got)
    while True:
        h = f.read(110)
        if len(h) < 110 or h[:6] != b'070701':
            return None
        fsize, nsize = int(h[54:62], 16), int(h[94:102], 16)
        name = f.read(nsize)[:-1].decode('utf-8', 'replace')
        skip((4 - (110 + nsize) % 4) % 4)
        if name == 'TRAILER!!!':
            return None
        if name.endswith(suffix):
            return f.read(fsize).decode('utf-8', 'replace')
        skip(fsize + (4 - fsize % 4) % 4)


def initrd_status(path):
    with open(path, 'rb') as f:
        magic = f.read(6)
    opener = gzip.open if magic[:2] == b'\x1f\x8b' else lzma.open if magic[:4] == b'\xfd7zX' else open
    with opener(path, 'rb') as f:
        return cpio_find(f, 'var/lib/dpkg/status') or ''


# live-build の版により /install か /d-i に置かれる（gtk 版などの下位フォルダもある）
initrds = sorted({p for pat in ('/install*/initrd.gz', '/install*/*/initrd.gz', '/d-i/initrd.gz', '/d-i/*/initrd.gz')
                  for p in glob.glob(bin_root + pat)})
for p in initrds:
    try:
        got = initrd_status(p)
    except Exception as exc:
        got = ''
        notes.append('initrd を読めませんでした（%s）: %s' % (os.path.relpath(p, bin_root), exc))
    ds = [d for d in paragraphs(got) if installed(d)]
    if not ds:
        issues.append('インストーラーの initrd の部品一覧を読めません: ' + os.path.relpath(p, bin_root))
    for d in ds:
        add(d, 'installer-initrd')
    say('%s の部品: %d' % (os.path.relpath(p, bin_root), len(ds)))
if INSTALLER and not initrds:
    issues.append('インストーラーの initrd.gz（/install または /d-i の下）が ISO の作業フォルダに見つかりません')

# (d) ISO の起動用ファイルを作るのに使ったビルド環境側のパッケージ
BUILDER_PKGS = re.compile(r'^(live-build|syslinux|syslinux-common|isolinux|grub-pc-bin|'
                          r'grub-efi-amd64-bin|grub-common|grub2-common|memtest86\+)$')
bst = LB + '/okatsugi-builder.status'
if not os.path.exists(bst):
    bst = '/var/lib/dpkg/status'
    notes.append('ビルド環境の記録がなかったため、現在のビルド環境のパッケージ版を使いました')
for d in read_status(bst):
    if BUILDER_PKGS.match(d['package']):
        add(d, 'builder')

say('ソースパッケージ（重複を除く）: %d' % len(entries))

# ---- 2. Debian のアーカイブからソースを取得する -----------------------------------
os.makedirs(WORK, exist_ok=True)
dl = WORK + '/dl'
lists = WORK + '/lists'
os.makedirs(dl, exist_ok=True)
os.makedirs(lists + '/partial', exist_ok=True)
sl = WORK + '/sources.list'


def write_sources(with_proposed):
    with open(sl, 'w') as f:
        areas = ' '.join(AREAS)
        f.write('deb-src %s %s %s\n' % (MIRROR, DIST, areas))
        f.write('deb-src %s %s-updates %s\n' % (MIRROR, DIST, areas))
        f.write('deb-src http://security.debian.org/debian-security %s-security %s\n' % (DIST, areas))
        if with_proposed:
            # 安定版の定期更新の直前は、インストーラーなどの新しい版が proposed-updates にだけある時期がある。
            # 版を指定して取得するので、ほかの版が混ざることはない
            f.write('deb-src %s %s-proposed-updates %s\n' % (MIRROR, DIST, areas))


write_sources(True)


def apt_cmd(sourcelist, listdir, tool='apt-get'):
    cmd = [tool, '-o', 'Dir::Etc::sourcelist=' + sourcelist, '-o', 'Dir::Etc::sourceparts=-',
           '-o', 'Dir::State::lists=' + listdir, '-o', 'APT::Sandbox::User=root']
    return cmd[:1] + ['-q'] + cmd[1:] if tool == 'apt-get' else cmd


APT = apt_cmd(sl, lists)

r = run(APT + ['update'])
if r.returncode != 0:
    # ミラーに proposed-updates がない場合に備えて、それを外してもう一度
    write_sources(False)
    r2 = run(APT + ['update'])
    if r2.returncode == 0:
        notes.append('このミラーでは %s-proposed-updates の一覧を取得できなかったため、使いませんでした' % DIST)
        r = r2
ok_update = r.returncode == 0
if not ok_update:
    issues.append('ソースの一覧 (apt-get update) を取得できません: ' + (r.stderr or r.stdout).strip()[-300:])


def dsc_name(name, ver):
    return '%s_%s.dsc' % (name, re.sub(r'^\d+:', '', ver))


def have(name, ver):
    return os.path.exists(os.path.join(dl, dsc_name(name, ver)))


def fetch(pairs, apt=None):
    spec = ['%s=%s' % p for p in pairs]
    return run((apt or APT) + ['source', '--download-only'] + spec, cwd=dl)


failed = {}
dpkg_dev = False


def fetch_batches(todo, apt=None):
    """まとめて取得し、失敗した分は 1 件ずつ取り直す。取得できなかったものを返す"""
    global dpkg_dev
    bad = {}
    for i in range(0, len(todo), BATCH):
        chunk = todo[i:i + BATCH]
        r = fetch(chunk, apt)
        if r.returncode != 0 and 'dpkg-source' in (r.stderr + r.stdout) and not dpkg_dev:
            say('dpkg-dev を入れて再試行します')
            run(['apt-get', '-y', 'install', 'dpkg-dev'], env=dict(os.environ, DEBIAN_FRONTEND='noninteractive'))
            dpkg_dev = True
            r = fetch(chunk, apt)
        if r.returncode != 0:
            for p in chunk:
                if have(*p):
                    continue
                rr = fetch([p], apt)
                if rr.returncode != 0 or not have(*p):
                    text = (rr.stderr or rr.stdout).strip()
                    lines = [ln.strip() for ln in text.splitlines() if ln.strip()]
                    bad[p] = ' / '.join(lines[-2:]) or '不明'
                    print('  [取得失敗] %s %s\n    %s' % (p[0], p[1], text[-800:].replace('\n', '\n    ')), flush=True)
        print('  取得 %d / %d' % (min(i + BATCH, len(todo)), len(todo)), flush=True)
    for p in todo:
        if p not in bad and not have(*p):
            bad[p] = 'ダウンロード後に .dsc が見つかりません'
    return bad


if ok_update:
    failed = fetch_batches(sorted(entries))
else:
    failed = {p: '通常のアーカイブの一覧を取得できませんでした' for p in entries}

# 取得できなかった版（アーカイブから下げられた等）は、Debian の snapshot から取り直す。
# snapshot は過去の全版を保存している Debian 公式のサービス（署名つきの一覧で検証される）。
from_snapshot = {}
if failed and SNAPSHOT:
    stamp = datetime.datetime.now(datetime.timezone.utc).strftime('%Y%m%dT%H%M%SZ')
    ssl = WORK + '/sources-snapshot.list'
    slists = WORK + '/lists-snapshot'
    os.makedirs(slists + '/partial', exist_ok=True)
    areas = ' '.join(AREAS)
    with open(ssl, 'w') as f:
        for suite in (DIST, DIST + '-updates', DIST + '-proposed-updates'):
            f.write('deb-src [check-valid-until=no] %s/archive/debian/%s/ %s %s\n' % (SNAPSHOT_BASE, stamp, suite, areas))
        f.write('deb-src [check-valid-until=no] %s/archive/debian-security/%s/ %s-security %s\n' % (SNAPSHOT_BASE, stamp, DIST, areas))
    SAPT = apt_cmd(ssl, slists)
    say('通常のアーカイブで取得できなかった %d 件を、snapshot.debian.org（%s）から取り直します' % (len(failed), stamp))
    r = run(SAPT + ['update'])
    if r.returncode == 0:
        still = fetch_batches(sorted(failed), SAPT)
        for p in sorted(failed):
            if p not in still:
                from_snapshot[p] = stamp
        failed = {p: ('%s ／ snapshot でも取得できませんでした' % why) for p, why in failed.items() if p in still}
        if from_snapshot:
            notes.append('通常のアーカイブになく、snapshot.debian.org（%s）から取得したソース: %d 件' % (stamp, len(from_snapshot)))
    else:
        notes.append('snapshot.debian.org に接続できませんでした: ' + (r.stderr or r.stdout).strip()[-200:])

def known_versions(name, lists_dirs):
    """一覧（apt-cache showsrc）にある、そのソースの版。調べられなければ None"""
    vers, ran = [], False
    for sourcelist, listdir in lists_dirs:
        r = run(apt_cmd(sourcelist, listdir, 'apt-cache') + ['showsrc', '--only-source', name])
        if r.returncode == 0:
            ran = True
            vers += [d.get('version', '?') for d in paragraphs(r.stdout)]
    return sorted(set(vers)) if ran else None


diag_lists = [(sl, lists)] if ok_update else []
if 'ssl' in globals():
    diag_lists.append((ssl, slists))
for (n, v), why in sorted(failed.items()):
    kv = known_versions(n, diag_lists) if diag_lists else None
    if kv is None:
        extra = ''
    elif kv:
        extra = ' ／ 一覧にある版: ' + ', '.join(kv)
    else:
        extra = ' ／ 一覧にこのソースの記載がありません'
    issues.append('ソースを取得できません: %s %s（%s）%s' % (n, v, why, extra))


def sha256_of(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for chunk in iter(lambda: f.read(8 * 1024 * 1024), b''):
            h.update(chunk)
    return h.hexdigest()


# ---- 3. .dsc から各ソースのファイルを調べ、2GiB 未満の tar にまとめる ----------------
verified = set()


def dsc_files(path):
    out, block = [], False
    with open(path, encoding='utf-8', errors='replace') as f:
        for line in f:
            if line.startswith('Checksums-Sha256:'):
                block = True
                continue
            if block:
                if line[:1] in ' \t':
                    parts = line.split()
                    if len(parts) == 3:
                        out.append((parts[2], int(parts[1]), parts[0]))
                else:
                    block = False
    return out


pkgfiles = {}   # (名前, 版) -> [ファイル名...]（.dsc を含む）
sizes = {}
dscsha = {}     # (名前, 版) -> .dsc の SHA256
for p in sorted(entries):
    if p in failed:
        continue
    dsc = dsc_name(*p)
    names = [dsc]
    sizes[dsc] = os.path.getsize(os.path.join(dl, dsc))
    dscsha[p] = sha256_of(os.path.join(dl, dsc))
    fl = dsc_files(os.path.join(dl, dsc))
    if not fl:
        issues.append('.dsc に Checksums-Sha256 がありません: %s' % dsc)
    for fn, sz, want in fl:
        names.append(fn)
        sizes[fn] = sz
        path = os.path.join(dl, fn)
        if not os.path.exists(path) or os.path.getsize(path) != sz:
            issues.append('ソースのファイルが不足または大きさが違います: %s（%s %s）' % (fn, p[0], p[1]))
        elif fn not in verified:
            # .dsc に書かれた SHA256 と、実際のファイルの内容が一致するか
            verified.add(fn)
            if sha256_of(path) != want:
                issues.append('ソースのファイルの内容が .dsc の SHA256 と一致しません: %s（%s %s）' % (fn, p[0], p[1]))
    pkgfiles[p] = names

where = {}      # ファイル名 -> 収録先のファイル名
bins, cur, cur_size = [], [], 0
bigs = []
order = []
for p in sorted(pkgfiles):
    for fn in pkgfiles[p]:
        if fn not in where:
            order.append(fn)
            where[fn] = None
for fn in order:
    sz = sizes[fn]
    if sz > LIMIT:
        bigs.append(fn)
        continue
    if cur and cur_size + sz > LIMIT:
        bins.append(cur)
        cur, cur_size = [], 0
    cur.append(fn)
    cur_size += sz
if cur:
    bins.append(cur)

os.makedirs(OUT, exist_ok=True)
for old in glob.glob('%s/%s-source-*' % (OUT, PREFIX)):
    os.remove(old)
joins = []
for i, fl in enumerate(bins, 1):
    tname = '%s-source-%02d.tar' % (PREFIX, i)
    with tarfile.open(os.path.join(OUT, tname), 'w', format=tarfile.GNU_FORMAT) as tf:
        for fn in fl:
            src = os.path.join(dl, fn)
            if os.path.exists(src):
                tf.add(src, arcname='source/' + fn)
                where[fn] = tname
    for fn in fl:
        try:
            os.remove(os.path.join(dl, fn))
        except OSError:
            pass
    print('  作成 %s（%d ファイル）' % (tname, len(fl)), flush=True)
for fn in bigs:
    src = os.path.join(dl, fn)
    parts = []
    if os.path.exists(src):
        # 大きいファイルは LIMIT ごとに分割して書き出す
        with open(src, 'rb') as f:
            idx = 0
            while True:
                idx += 1
                pname = '%s-source-big-%s.part%02d' % (PREFIX, fn, idx)
                written = 0
                with open(os.path.join(OUT, pname), 'wb') as o:
                    while written < LIMIT:
                        chunk = f.read(min(64 * 1024 * 1024, LIMIT - written))
                        if not chunk:
                            break
                        o.write(chunk)
                        written += len(chunk)
                if written == 0:
                    os.remove(os.path.join(OUT, pname))
                    break
                parts.append(pname)
        os.remove(src)
    where[fn] = ' + '.join(parts) if parts else None
    joins.append((fn, parts))
    print('  分割 %s → %d 個' % (fn, len(parts)), flush=True)

for fn, w in where.items():
    if w is None:
        issues.append('収録できていないファイル: ' + fn)

# ---- 4. 一覧（manifest）を書く -----------------------------------------------------
status = 'INCOMPLETE' if issues else 'COMPLETE'
man = OUT + '/%s-source-manifest.txt' % PREFIX
now = datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%d %H:%M UTC')
with open(man, 'w', encoding='utf-8') as m:
    m.write('Okatsugi Linux %s  対応するソースの一覧\n作成: %s\n\n' % (VERSION, now))
    m.write('状態: %s\n' % ('完全（取得できなかったものはありません）' if not issues else
                           '不完全（下の「確認が必要な項目」を参照。この ISO は公開しないでください）'))
    m.write('''
■ これは何か
  この ISO に含まれる Debian のパッケージについて、対応するソースパッケージ（.dsc、元のソース、
  Debian の差分）を、Debian のアーカイブ（%s）から ISO を作った直後に取得してまとめたものです。
  GPL などが求める「対応するソースコード」として、ISO と同じ場所で配布します。

■ 使い方
  tar -xf %s-source-01.tar        （tar ごとに独立して展開できます）
  dpkg-source -x source/<名前>_<版>.dsc     （ソースの展開。dpkg-dev が必要）
''' % (MIRROR, PREFIX))
    if joins:
        m.write('\n■ 分割したファイル（大きいため。cat で結合してください）\n')
        for fn, parts in joins:
            m.write('  cat %s-source-big-%s.part* > %s\n' % (PREFIX, fn, fn))
    m.write('''
■ ISO のビルド用の設定
  %s-build-scripts.tar.gz に、ビルドスクリプト (build-okatsugi.sh) と、ISO を作る設定
  （live-build の config）を入れています。

■ 対象外のもの（第三者の .deb。Debian のソースではありません）
''' % PREFIX)
    if third:
        for n, d in sorted(third.items()):
            m.write('  %s %s  配布元: %s\n' % (n, d.get('version', ''), d.get('homepage', d.get('maintainer', '不明'))))
        m.write('  これらは MIT または Apache-2.0 などで公開されています（各パッケージ内のライセンス文書を参照）。\n')
        m.write('  ソースは各配布元の公開リポジトリにあります。同梱のライブラリに GPL などが含まれる場合は、\n')
        m.write('  別途確認が必要です（このスクリプトでは確認していません）。\n')
    else:
        m.write('  なし\n')
    if issues:
        m.write('\n■ 確認が必要な項目\n')
        for x in issues:
            m.write('  - %s\n' % x)
    if notes:
        m.write('\n■ 参考\n')
        for x in notes:
            m.write('  - %s\n' % x)
    m.write('\n■ 収録したソース（%d 件）\n  ソース名 / 版 / ISO 内での用途 / 収録先 / .dsc の SHA256 / 取得元\n' % len(pkgfiles))
    for p in sorted(pkgfiles):
        e = entries[p]
        tars = sorted({where.get(fn) or '?' for fn in pkgfiles[p]})
        src = 'snapshot ' + from_snapshot[p] if p in from_snapshot else 'archive'
        m.write('  %s  %s  [%s]  %s  %s  %s\n' % (p[0], p[1], ','.join(sorted(e['origins'])), ' '.join(tars),
                                                   dscsha.get(p, '-'), src))

with open(OUT + '/.status', 'w') as f:
    f.write(status + '\n')
shutil.rmtree(WORK, ignore_errors=True)
print('ソースの収集: %s（ソース %d 件、確認が必要な項目 %d 件）' % (status, len(pkgfiles), len(issues)), flush=True)
sys.exit(0 if not issues else 3)
PYEOF
    chmod 755 "$BUILDER/usr/local/lib/okatsugi-collect-source.py"
}

collect_source() {
    log "ISO に対応するソースを集めます（回線により 30 分〜1 時間程度、10GB 以上）"
    local out=$BUILDER/build/source-out prefix=okatsugi-linux-$VERSION areas=main rc=0
    if [[ $INCLUDE_FIRMWARE == 1 ]]; then areas="main non-free-firmware"; fi
    write_source_collector
    rm -rf --one-file-system "$out" "$BUILDER/build/source-work"
    in_builder env VERSION="$VERSION" LB=/build/okatsugi SRC_OUT=/build/source-out \
        SRC_WORK=/build/source-work SOURCE_LIMIT="$SOURCE_LIMIT" MIRROR="$MIRROR" DIST="$DIST" \
        AREAS="$areas" INSTALLER_EXPECTED="$([[ $INCLUDE_INSTALLER == 1 ]] && echo 1 || echo 0)" \
        python3 /usr/local/lib/okatsugi-collect-source.py 2>&1 | tee "$WORK/source.log" || rc=${PIPESTATUS[0]}
    mkdir -p "$out"
    # 第三者のソフトウェアのライセンス文書（ISO の中にも入っているもの）
    if [[ -f $LB/config/includes.chroot/usr/share/doc/okatsugi-linux/THIRD-PARTY-LICENSES.txt ]]; then
        cp "$LB/config/includes.chroot/usr/share/doc/okatsugi-linux/THIRD-PARTY-LICENSES.txt" "$out/$prefix-THIRD-PARTY-LICENSES.txt"
    fi
    # ISO を作った設定とスクリプト（第三者の .deb は含めない）
    tar -czf "$out/$prefix-build-scripts.tar.gz" --exclude='*.deb' --exclude='*.vsix' \
        -C "$LB" config -C "$(dirname "$SELF")" "$(basename "$SELF")"
    if [[ ! -f $out/.status ]]; then
        echo INCOMPLETE > "$out/.status"
        echo "ソースの収集が途中で止まりました（終了コード $rc）。$WORK/source.log を確認してください。" >> "$WORK/warnings.txt"
    elif [[ $(cat "$out/.status") != COMPLETE ]]; then
        echo "ISO に対応するソースが不完全です。この ISO は公開しないでください。理由は source-$VERSION の manifest にあります。" >> "$WORK/warnings.txt"
    fi
    # 収集が途中で止まっていても、できたファイルの一覧は作る
    (cd "$out" && find . -maxdepth 1 -type f ! -name '.*' ! -name '*.sha256' -printf '%f\n' | sort |
        xargs -r sha256sum > "$prefix-source.sha256")
}

# 完成したソース一式を出力先へコピーして確かめる
publish_source_output() {
    [[ $INCLUDE_SOURCE == 1 ]] || return 0
    local src=$WORK/builder/build/source-out dst=$OUT_DIR/source-$VERSION
    [[ -d $src ]] || { warn "ソースの出力が見つかりません。"; return 0; }
    log "ソース一式を出力先へコピーします"
    rm -rf --one-file-system "$dst"
    mkdir -p "$dst"
    cp -a "$src"/. "$dst"/
    (cd "$dst" && sha256sum -c --quiet "okatsugi-linux-$VERSION-source.sha256") ||
        die "コピーしたソースが元と一致しません。空き容量を確認して再実行してください。"
    if [[ -s $WORK/warnings.txt ]]; then
        cp "$WORK/warnings.txt" "$dst/okatsugi-linux-$VERSION.source-warnings.txt"
    fi
    cp "$WORK/source.log" "$dst/okatsugi-linux-$VERSION.source.log" 2>/dev/null || true
}

# ソースだけを取り直すときは、ISO を作ったときの設定（ファームウェア・インストーラー）を使う。
# 指定が違っていても、ISO に入っているものに合わせないと、ソースが足りなくなるため
restore_build_settings() {
    local f=$LB/okatsugi-settings k v
    if [[ ! -f $f ]]; then
        warn "ISO を作ったときの設定の記録がありません。今回の指定（ファームウェア=$INCLUDE_FIRMWARE、インストーラー=$INCLUDE_INSTALLER）で集めます。ISO を作ったときと違う場合は、同じ指定（例: FULL=1）を付けてください。"
        return 0
    fi
    for k in INCLUDE_FIRMWARE INCLUDE_INSTALLER; do
        v=$(sed -n "s/^$k=\([01]\)\$/\1/p" "$f" | head -n1)
        [[ -n $v ]] || continue
        if [[ ${!k} != "$v" ]]; then
            log "ISO を作ったときの設定に合わせます: $k=$v（今回の指定は ${!k}）"
            printf -v "$k" '%s' "$v"
            export "$k"
        fi
    done
}

# ---- 各段階 ------------------------------------------------------------------
# 専用のマウント／プロセス名前空間の中で実行する
namespace_stage() {
    BUILDER=$WORK/builder
    LB=$BUILDER/build/okatsugi
    : > "$WORK/skipped.txt"
    : > "$WORK/warnings.txt"
    prepare_builder
    if [[ $SOURCE_ONLY == 1 ]]; then
        compgen -G "$LB/*$VERSION*.iso" >/dev/null ||
            die "VERSION=$VERSION の ISO が作業フォルダにありません。ISO を作ったときの VERSION を指定してください。"
        [[ -d $LB/config ]] || die "ISO を作った設定が見つかりません。通常のビルドをやり直してください。"
        if [[ -f $LB/okatsugi-version && $(cat "$LB/okatsugi-version") != "$VERSION" ]]; then
            die "作業フォルダの ISO は VERSION=$(cat "$LB/okatsugi-version") のものです。同じ VERSION を指定してください。"
        fi
        # 出力先に同じ版の ISO がある場合は、中身が同じかを確かめる（別の ISO のソースを公開しないため）
        local built shipped=$OUT_DIR/okatsugi-linux-$VERSION-$ARCH.iso
        built=$(find "$LB" -maxdepth 1 -type f -name '*.iso' | head -n1)
        if [[ -f $shipped && -n $built ]]; then
            if [[ $(sha256sum "$built" | cut -d' ' -f1) != "$(sha256sum "$shipped" | cut -d' ' -f1)" ]]; then
                die "出力先の ISO と、作業フォルダの ISO の中身が違います。ソースは作業フォルダの ISO に対応するものになるため、中止します。"
            fi
            log "出力先の ISO と作業フォルダの ISO が一致していることを確認しました"
        fi
        restore_build_settings
        collect_source
        return 0
    fi
    configure_live_build
    log "ISO をビルドします（回線と PC の性能により 30 分〜2 時間程度）"
    IN_LB_BUILD=1
    in_builder bash -c 'cd /build/okatsugi && lb build' 2>&1 | tee "$WORK/build.log"
    IN_LB_BUILD=0
    # ISO の起動用ファイルを作ったビルド環境のパッケージ版を記録（ソースの対応づけに使う）
    cp "$BUILDER/var/lib/dpkg/status" "$LB/okatsugi-builder.status" ||
        warn "ビルド環境のパッケージ一覧を記録できませんでした（ソースの収集で現在の一覧を代わりに使います）。"
    echo "$VERSION" > "$LB/okatsugi-version"
    printf 'INCLUDE_FIRMWARE=%s\nINCLUDE_INSTALLER=%s\n' "$INCLUDE_FIRMWARE" "$INCLUDE_INSTALLER" > "$LB/okatsugi-settings"
    sed -n 's/^OKATSUGI-SKIP: //p' "$WORK/build.log" >> "$WORK/skipped.txt"
    sed -n 's/^OKATSUGI-WARN: //p' "$WORK/build.log" >> "$WORK/warnings.txt"
    verify_packages
    compgen -G "$LB/*.iso" >/dev/null || die "ISO が生成されませんでした。$WORK/build.log を確認してください。"
    check_boot_menu
    check_branding
    if [[ $INCLUDE_SOURCE == 1 ]]; then collect_source; fi
}

root_stage() {
    check_disk
    mkdir -p "$WORK"
    exec 9>"$WORK/.lock"
    flock -n 9 || die "別のビルドが実行中です。"

    log "WSL 側に必要な道具を入れます"
    update_host_apt
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        debootstrap debian-archive-keyring ca-certificates curl jq gpg util-linux

    unshare --mount --pid --fork --mount-proc --propagation private \
        bash "$SELF" __namespace || exit $?

    if [[ $SOURCE_ONLY == 1 ]]; then
        publish_source_output
        return 0
    fi
    local lb=$WORK/builder/build/okatsugi iso name
    iso=$(find "$lb" -maxdepth 1 -type f -name '*.iso' | head -n1)
    name=okatsugi-linux-$VERSION-$ARCH.iso

    log "ISO を出力先へコピーします"
    mkdir -p "$OUT_DIR"
    cp "$iso" "$OUT_DIR/$name"
    verify_sha256 "$OUT_DIR/$name" "$(sha256sum "$iso" | cut -d' ' -f1)"
    (cd "$OUT_DIR" && sha256sum "$name" > "$name.sha256")
    split_for_github "$OUT_DIR" "$name"
    cp "$WORK/build.log" "$OUT_DIR/okatsugi-linux-$VERSION.build.log"
    rm -f "$OUT_DIR/okatsugi-linux-$VERSION.skipped.txt" "$OUT_DIR/okatsugi-linux-$VERSION.brand-report.txt" \
        "$OUT_DIR/okatsugi-linux-$VERSION.warnings.txt" "$OUT_DIR/okatsugi-linux-$VERSION.bootmenu.txt"
    if [[ -s $WORK/warnings.txt ]]; then
        cp "$WORK/warnings.txt" "$OUT_DIR/okatsugi-linux-$VERSION.warnings.txt"
    fi
    if [[ -f $lb/okatsugi-bootmenu.txt ]]; then
        cp "$lb/okatsugi-bootmenu.txt" "$OUT_DIR/okatsugi-linux-$VERSION.bootmenu.txt"
    fi
    if [[ -f $lb/okatsugi-brand-report.txt ]]; then
        cp "$lb/okatsugi-brand-report.txt" "$OUT_DIR/okatsugi-linux-$VERSION.brand-report.txt"
    fi
    if [[ -s $WORK/skipped.txt ]]; then
        cp "$WORK/skipped.txt" "$OUT_DIR/okatsugi-linux-$VERSION.skipped.txt"
    fi
    if [[ -f $lb/chroot.packages.live ]]; then
        cp "$lb/chroot.packages.live" "$OUT_DIR/okatsugi-linux-$VERSION.packages.txt"
    fi
    publish_source_output
}

# GitHub Releases は 1 ファイル 2GiB 未満なので、大きい ISO は分割する
split_for_github() {  # <出力先> <ISOファイル名>
    local dir=$1 name=$2 out=$1/github-$VERSION size part list=''
    [[ $GITHUB_SPLIT == 1 ]] || return 0
    size=$(stat -c %s "$dir/$name")
    (( size >= ${SPLIT_LIMIT:-2147483648} )) || return 0
    log "GitHub 用に ISO を分割します"
    rm -rf "$out"
    mkdir -p "$out"
    split -b "${SPLIT_SIZE:-1900M}" -d "$dir/$name" "$out/$name.part"
    for part in "$out/$name".part*; do list+="${list:+ + }\"${part##*/}\""; done
    printf '@echo off\r\ncd /d "%%~dp0"\r\ncopy /b %s "%s"\r\ncertutil -hashfile "%s" SHA256\r\ntype "%s.sha256"\r\npause\r\n' \
        "$list" "$name" "$name" "$name" > "$out/join-windows.bat"
    cp "$dir/$name.sha256" "$out/"
}

source_message() {
    local dir=$OUT_DIR/source-$VERSION status=不明
    [[ -f $dir/.status ]] && status=$(cat "$dir/.status")
    echo
    echo "ソース一式: $dir  ($(du -sh "$dir" 2>/dev/null | cut -f1)、$(find "$dir" -maxdepth 1 -type f ! -name '.*' | wc -l) ファイル)"
    if [[ $status == COMPLETE ]]; then
        echo "  状態: 完全。ISO と同じ Release に、このフォルダのファイルをすべて添付してください。"
    else
        warn "ソースが不完全です。この ISO は公開しないでください（理由は同じフォルダの manifest と .source-warnings.txt）。"
        echo "  取得だけやり直す場合: SOURCE_ONLY=1 VERSION=$VERSION を付けて再実行"
    fi
}

finish_message() {
    local name=okatsugi-linux-$VERSION-$ARCH.iso shown=$OUT_DIR
    if is_wsl && command -v wslpath >/dev/null; then
        shown=$(wslpath -w "$OUT_DIR" 2>/dev/null || echo "$OUT_DIR")
    fi
    if [[ $SOURCE_ONLY == 1 ]]; then
        log "ソースの収集が終わりました"
        source_message
        return 0
    fi
    log "完成しました"
    cat <<EOF
ISO    : $shown
ファイル: $name  ($(du -h "$OUT_DIR/$name" | cut -f1))

残りは USB メモリ（16GB 以上を推奨）への書き込みだけです。
  1. Windows で Rufus (https://rufus.ie/) を起動
  2. USB メモリと上の ISO を選んで「スタート」
  3. 方式を聞かれたら「DD イメージモード」を選択（聞かれなければ既定のままで可）
  ※ USB メモリの中身はすべて消えます。
  ※ USB での起動に 10 分近くかかった例があります。まず 15 分ほど待ち、
     それでも進まなければ電源を切ってもう一度起動してください。

起動すると、起動メニューは 5 秒で自動的に Live へ進みます。
起動後のユーザー名: okatsugi  /  パスワード: $LIVE_PASSWORD
$([[ $AUTOLOGIN == 1 ]] && echo "（Live 起動では自動ログインします）")
$([[ $INCLUDE_INSTALLER == 1 ]] && printf '%s\n' \
    "PC へのインストールは、アプリメニューの「$([[ $LOCALE == ja_JP.* ]] && echo 'Okatsugi Linux をインストール' || echo 'Install Okatsugi Linux')」から行います。" \
    '  ※ ディスクの内容が消えることがあります。最初は VirtualBox で試してください。' ||
    echo 'この構成にはディスクへのインストーラーがありません（USB や仮想マシンで Live として使います）。')
$([[ $INCLUDE_FIRMWARE == 1 ]] || echo 'この構成には非フリーのファームウェアが入っていないため、実機の Wi-Fi や一部の GPU は動かないことがあります（仮想マシンでは影響しません）。')
画面が出ないアプリがあるとき（起動後の端末で）:
  okatsugi-gfx software   描画をソフトウェア方式に切り替え
  okatsugi-diag           調査用の情報をホームフォルダに保存
EOF
    if [[ -f $OUT_DIR/okatsugi-linux-$VERSION.skipped.txt ]]; then
        warn "次のものは ISO に入っていません:"
        cat "$OUT_DIR/okatsugi-linux-$VERSION.skipped.txt" >&2
    fi
    if [[ -f $OUT_DIR/okatsugi-linux-$VERSION.warnings.txt ]]; then
        warn "確認が必要な項目があります（詳しくは同じフォルダの .bootmenu.txt と .build.log）:"
        cat "$OUT_DIR/okatsugi-linux-$VERSION.warnings.txt" >&2
    fi
    if [[ $INCLUDE_SOURCE == 1 ]]; then
        source_message
    else
        warn "ソースを集めていないため、この ISO は公開しないでください（自分で使う ISO です）。公開・配布するときは DISTRIBUTOR=1 で作り直してください。"
    fi
    if is_wsl; then
        local explorer
        explorer=$(command -v explorer.exe || echo /mnt/c/Windows/explorer.exe)
        if [[ -x $explorer ]]; then "$explorer" "$shown" >/dev/null 2>&1 || true; fi
    fi
}

main() {
    case "${1:-}" in
        __namespace) namespace_stage; return ;;
        __root)      root_stage; return ;;
        "")          ;;
        *)           die "引数は不要です。" ;;
    esac

    preflight
    check_clock
    detect_region
    if [[ -z $OUT_DIR ]]; then
        local dl
        if dl=$(windows_downloads); then
            OUT_DIR=$dl/okatsugi
        else
            OUT_DIR=$WORK/out
            warn "Windows のダウンロードフォルダを特定できないため、$OUT_DIR に出力します。"
        fi
    fi
    OUT_DIR=$(realpath -m "$OUT_DIR")
    echo "出力先: $OUT_DIR"
    show_settings

    if (( EUID == 0 )); then
        root_stage
    else
        log "管理者権限が必要です（WSL のパスワードを入力してください）"
        sudo env VERSION="$VERSION" MIRROR="$MIRROR" WORK="$WORK" OUT_DIR="$OUT_DIR" \
            LOCALE="$LOCALE" TIMEZONE="$TIMEZONE" \
            KEYBOARD="$KEYBOARD" FULL="$FULL" DISTRIBUTOR="$DISTRIBUTOR" BOOT_TIMEOUT="$BOOT_TIMEOUT" INCLUDE_FIRMWARE="$INCLUDE_FIRMWARE" \
            INCLUDE_CRAFT="$INCLUDE_CRAFT" CRAFT_APPS="$CRAFT_APPS" \
            INCLUDE_VSCODIUM="$INCLUDE_VSCODIUM" INCLUDE_VIRT="$INCLUDE_VIRT" \
            INCLUDE_INSTALLER="$INCLUDE_INSTALLER" TERM="${TERM:-dumb}" \
            INCLUDE_MAILCRAFT="$INCLUDE_MAILCRAFT" MAILCRAFT_REPO="$MAILCRAFT_REPO" \
            INCLUDE_LIBREOFFICE="$INCLUDE_LIBREOFFICE" \
            INCLUDE_SOLIDCRAFT="$INCLUDE_SOLIDCRAFT" SOLIDCRAFT_REPO="$SOLIDCRAFT_REPO" \
            INCLUDE_CODIUM_L10N="$INCLUDE_CODIUM_L10N" GITHUB_SPLIT="$GITHUB_SPLIT" \
            AUTOLOGIN="$AUTOLOGIN" LIVE_PASSWORD="$LIVE_PASSWORD" GFX_MODE="$GFX_MODE" \
            RTC_LOCAL="$RTC_LOCAL" INCLUDE_SOURCE="$INCLUDE_SOURCE" \
            SOURCE_ONLY="$SOURCE_ONLY" SOURCE_LIMIT="$SOURCE_LIMIT" \
            http_proxy="${http_proxy:-}" https_proxy="${https_proxy:-}" \
            bash "$SELF" __root || exit $?
    fi
    finish_message
}

IN_LB_BUILD=0
on_error() {
    (( BASH_SUBSHELL == 0 )) || return 0
    printf '\n[エラー] %s 行目で失敗しました。直前のメッセージを確認してください。\n' "$1" >&2
    if (( IN_LB_BUILD )); then printf 'ビルドログ: %s/build.log\n' "$WORK" >&2; fi
}
trap 'on_error "$LINENO"' ERR

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main "$@"
fi
