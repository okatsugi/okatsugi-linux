#!/usr/bin/env bash
# Okatsugi Linux: Live（USB・ISO）で起動した状態から、PC のストレージへインストールする
#
# SPDX-License-Identifier: MIT OR Apache-2.0
#
# 使い方（Live で起動した Okatsugi Linux の端末で）:
#     bash okatsugi-install.sh                 対話式（ディスクを選び、案内に沿って答える）
#     bash okatsugi-install.sh --list          ディスクの一覧だけを表示
#     bash okatsugi-install.sh --dry-run ...   実行する操作を表示するだけ（何も変更しない）
#   ディスク全体を使う（ディスクの中身はすべて消えます）:
#     bash okatsugi-install.sh --disk /dev/sda
#   既存のパーティションを使う（Windows と併用するとき。UEFI 起動のみ）:
#     bash okatsugi-install.sh --root /dev/sda5 --esp /dev/sda1
#
# 何をするか:
#   Live で動いているシステム（ISO の中身）を、そのままディスクにコピーします。
#   そのあと、ネットワーク経由で Debian から、起動ローダー（GRUB）と、非フリーの
#   ファームウェア（Wi-Fi・GPU など。non-free-firmware）のパッケージを取得して入れます。
#   ISO の中にはインストーラーも非フリーのファームウェアも入っていません。
set -Eeuo pipefail
shopt -s nullglob

INSTALL_VERSION=1
PROG=okatsugi-install.sh

# ---- 設定（環境変数は試験用） ---------------------------------------------------
MIRROR=${OKATSUGI_MIRROR:-http://deb.debian.org/debian}
SECURITY_MIRROR=${OKATSUGI_SECURITY_MIRROR:-http://deb.debian.org/debian-security}
SRC=${OKATSUGI_SRC:-}                       # コピー元（通常は自動で見つける）
TARGET=${OKATSUGI_TARGET:-/mnt/okatsugi-target}
FORCE=${OKATSUGI_FORCE:-0}                  # 1 = Live 以外でも実行する（試験用。通常は使わない）
SKIP_NETCHECK=${OKATSUGI_SKIP_NETCHECK:-0}  # 1 = ネットワーク確認を省く（試験用）
ALLOW_LOOP=${OKATSUGI_ALLOW_LOOP:-0}        # 1 = ループデバイスも対象にできる（試験用）
ESP_FS=${OKATSUGI_ESP_FS:-vfat}             # EFI パーティションの形式（試験用。本物は vfat のまま）
LOG=${OKATSUGI_LOG:-/var/log/okatsugi-install.log}

DISK=""; ROOT_PART=""; ESP_PART=""
HOSTNAME_NEW=""; USER_NAME=""; PASS_FILE=""; USER_PASS=""
WITH_FIRMWARE=1; COPY_NETWORK=1; AUTOLOGIN=0
DRY_RUN=0; ASSUME_YES=0; LIST_ONLY=0
MODE=""                                      # disk | partition
SUITE=trixie
BOOT_MODE=bios
MOUNTED=0; SQ_MNT=""; RESOLV_SAVED=0

# ---- 表示 ------------------------------------------------------------------
if [[ -t 2 ]]; then C_B=$'\e[1m'; C_R=$'\e[31m'; C_Y=$'\e[33m'; C_G=$'\e[32m'; C_0=$'\e[0m'; else C_B=; C_R=; C_Y=; C_G=; C_0=; fi
msg()  { printf '%s\n' "$*" >&2; }
step() { printf '\n%s==> %s%s\n' "$C_B" "$*" "$C_0" >&2; }
warn() { printf '%s[注意]%s %s\n' "$C_Y" "$C_0" "$*" >&2; }
die()  { printf '%s[エラー]%s %s\n' "$C_R" "$C_0" "$*" >&2; exit 1; }

usage() {
    sed -n '2,/^set -Eeuo/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//; s/^#$//'
    cat >&2 <<'EOF'

オプション:
  --disk DEV          ディスク全体を使う（中身はすべて消えます）
  --root DEV          インストール先の既存パーティション（ext4 で初期化します）
  --esp DEV           --root と一緒に使う EFI システムパーティション（初期化しません）
  --hostname NAME     コンピューター名（既定: okatsugi）
  --user NAME         ユーザー名（既定: okatsugi）
  --password-file F   パスワードを 1 行目に書いたファイル（自動実行用。通常は対話で入力）
  --autologin         ログイン画面を省いて自動ログインにする
  --no-firmware       非フリーのファームウェアを入れない
  --no-copy-network   Live で設定した Wi-Fi などの接続情報を引き継がない
  --list              ディスクの一覧を表示して終了
  --dry-run           実行する操作を表示するだけで、何も変更しない
  --yes               最後の確認を省く（自動実行用。ディスクを消す操作なので注意）
  -h, --help          この説明
EOF
}

# ---- 引数 ------------------------------------------------------------------
parse_args() {
    while (($#)); do
        case $1 in
            --disk) DISK=${2-}; shift 2 || die "--disk にディスクを指定してください";;
            --root) ROOT_PART=${2-}; shift 2 || die "--root にパーティションを指定してください";;
            --esp)  ESP_PART=${2-}; shift 2 || die "--esp にパーティションを指定してください";;
            --hostname) HOSTNAME_NEW=${2-}; shift 2 || die "--hostname に名前を指定してください";;
            --user) USER_NAME=${2-}; shift 2 || die "--user に名前を指定してください";;
            --password-file) PASS_FILE=${2-}; shift 2 || die "--password-file にファイルを指定してください";;
            --autologin) AUTOLOGIN=1; shift;;
            --no-firmware) WITH_FIRMWARE=0; shift;;
            --no-copy-network) COPY_NETWORK=0; shift;;
            --list) LIST_ONLY=1; shift;;
            --dry-run) DRY_RUN=1; shift;;
            --yes) ASSUME_YES=1; shift;;
            -h|--help) usage; exit 0;;
            *) usage; die "知らないオプションです: $1";;
        esac
    done
    if [[ -n $DISK && ( -n $ROOT_PART || -n $ESP_PART ) ]]; then die "--disk と --root/--esp は同時に指定できません。"; fi
    if [[ -n $ESP_PART && -z $ROOT_PART ]]; then die "--esp は --root と一緒に指定してください。"; fi
    if [[ -n $ROOT_PART && -z $ESP_PART ]]; then :; fi   # ESP は後で探す
    if [[ -n $DISK ]]; then MODE=disk; fi
    if [[ -n $ROOT_PART ]]; then MODE=partition; fi
    return 0
}

# ---- 実行の補助 ------------------------------------------------------------
run() {
    if ((DRY_RUN)); then printf '  + %s\n' "$*" >&2; return 0; fi
    "$@" || { printf '%s[失敗]%s コマンドが失敗しました: %s\n' "$C_R" "$C_0" "$*" >&2; return 1; }
}
put() {   # put ファイル  … 標準入力の内容をファイルに書く
    if ((DRY_RUN)); then printf '  + (書き込み) %s\n' "$1" >&2; cat >/dev/null; return 0; fi
    cat > "$1"
}
ask() {   # ask 変数名 "質問" [既定値]
    local __v=$1 __q=$2 __d=${3-} __a
    if [[ -n $__d ]]; then printf '%s [%s]: ' "$__q" "$__d" >&2; else printf '%s: ' "$__q" >&2; fi
    IFS= read -r __a || die "入力が得られませんでした。"
    printf -v "$__v" '%s' "${__a:-$__d}"
}
need_cmd() { command -v "$1" >/dev/null 2>&1; }

# ---- 前提の確認 ------------------------------------------------------------
become_root() {
    ((EUID == 0)) && return 0
    need_cmd sudo || die "管理者（root）で実行してください: sudo bash $PROG"
    [[ -r $0 && -f $0 ]] || die "このスクリプトをファイルとして保存してから実行してください（パイプでの実行は未対応です）。"
    exec sudo -E bash "$0" "$@"
}

check_live() {
    ((FORCE)) && return 0
    if grep -qw 'boot=live' /proc/cmdline 2>/dev/null || [[ -d /run/live ]]; then return 0; fi
    die "Live で起動した Okatsugi Linux の中で実行してください。インストール済みのシステムでは実行できません。"
}

detect_src() {
    if [[ -n $SRC ]]; then [[ -d $SRC/etc && -d $SRC/usr ]] || die "コピー元が見つかりません: $SRC"; return 0; fi
    local d f m
    for d in /run/live/rootfs/*.squashfs /usr/lib/live/mount/rootfs/*.squashfs /lib/live/mount/rootfs/*.squashfs; do
        if [[ -d $d/etc && -d $d/usr ]]; then SRC=$d; return 0; fi
    done
    while IFS= read -r d; do
        if [[ -d $d/etc && -d $d/usr/bin ]]; then SRC=$d; return 0; fi
    done < <(findmnt -rn -t squashfs -o TARGET 2>/dev/null || true)
    for m in /run/live/medium /usr/lib/live/mount/medium /lib/live/mount/medium; do
        for f in "$m"/live/*.squashfs; do
            SQ_MNT=$(mktemp -d /run/okatsugi-sq.XXXXXX)
            if mount -t squashfs -o ro,loop "$f" "$SQ_MNT" 2>/dev/null && [[ -d $SQ_MNT/etc ]]; then SRC=$SQ_MNT; return 0; fi
            umount "$SQ_MNT" 2>/dev/null || true; rmdir "$SQ_MNT" 2>/dev/null || true; SQ_MNT=""
        done
    done
    die "Live システムの中身（squashfs）が見つかりません。USB を抜かずに、Live で起動した状態で実行してください。"
}

ensure_tools() {
    local -A pk=([parted]=parted [mkfs.vfat]=dosfstools [mkfs.ext4]=e2fsprogs [rsync]=rsync [openssl]=openssl
                 [wipefs]=util-linux [lsblk]=util-linux [blkid]=util-linux [findmnt]=util-linux [curl]=curl)
    local c p need=()
    for c in "${!pk[@]}"; do
        need_cmd "$c" && continue
        p=${pk[$c]}; [[ " ${need[*]-} " == *" $p "* ]] || need+=("$p")
    done
    ((${#need[@]})) || return 0
    msg "必要なツールを取得します: ${need[*]}"
    if ((DRY_RUN)); then msg "  + apt-get install -y ${need[*]}"; return 0; fi
    apt-get update -qq || warn "パッケージ一覧の更新に失敗しました。ネットワークを確認してください。"
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${need[@]}" || die "ツール（${need[*]}）を入れられませんでした。ネットワークに接続してから、もう一度実行してください。"
}

check_network() {
    ((SKIP_NETCHECK)) && return 0
    need_cmd curl || return 0
    if curl -fsS -m 20 -o /dev/null "$MIRROR/dists/$SUITE/Release" 2>/dev/null; then return 0; fi
    local m="Debian のサーバー（$MIRROR）に接続できません。起動ローダーとファームウェアの取得にネットワークが必要です。
画面右下のネットワークのアイコンで Wi-Fi か有線に接続してから、もう一度実行してください。"
    if ((DRY_RUN)); then warn "$m"; return 0; fi
    die "$m"
}

# ---- ディスクの調べ方 ------------------------------------------------------
part_path() { case $1 in *[0-9]) printf '%sp%s' "$1" "$2";; *) printf '%s%s' "$1" "$2";; esac; }
disk_of()   { local pk; pk=$(lsblk -no PKNAME "$1" 2>/dev/null | head -n1); if [[ -n $pk ]]; then printf '/dev/%s' "$pk"; else printf '%s' "$1"; fi; }
ensure_node() {   # udev が無い環境（コンテナなど）でも、パーティションの /dev を用意する
    local dev=$1 n i
    n=${dev##*/}
    for i in 1 2 3 4 5 6 7 8 9 10; do [[ -b $dev ]] && return 0; sleep 0.5; done
    if [[ -r /sys/class/block/$n/dev ]]; then
        mknod "$dev" b "$(cut -d: -f1 /sys/class/block/$n/dev)" "$(cut -d: -f2 /sys/class/block/$n/dev)" 2>/dev/null || true
    fi
    [[ -b $dev ]] || die "デバイスが現れません: $dev"
}
fstype_of() {   # udev が無くても調べられるよう、blkid で直接読む
    local t; t=$(blkid -p -s TYPE -o value "$1" 2>/dev/null || true)
    [[ -n $t ]] || t=$(lsblk -dno FSTYPE "$1" 2>/dev/null | tr -d ' ' || true)
    printf '%s' "$t"
}
parttype_of() { blkid -p -s PART_ENTRY_TYPE -o value "$1" 2>/dev/null | tr 'A-Z' 'a-z' || true; }
size_h()    { lsblk -dno SIZE "$1" 2>/dev/null | tr -d ' '; }
size_b()    { lsblk -bdno SIZE "$1" 2>/dev/null | tr -d ' '; }
model_of()  { lsblk -dno MODEL "$1" 2>/dev/null | sed 's/ *$//'; }

live_medium_disk() {   # Live の起動に使っている媒体のディスク
    local m s
    for m in /run/live/medium /usr/lib/live/mount/medium /lib/live/mount/medium; do
        mountpoint -q "$m" 2>/dev/null || continue
        s=$(findmnt -no SOURCE "$m" 2>/dev/null | head -n1)
        [[ -n $s ]] && { disk_of "$s"; return 0; }
    done
    return 1
}
is_boot_media() {   # 起動用の USB らしいか（Live の媒体、または ISO9660 を含む）
    local d=$1 lm
    lm=$(live_medium_disk 2>/dev/null || true)
    [[ -n $lm && $lm == "$d" ]] && return 0
    local n
    while IFS= read -r n; do
        [[ $(fstype_of "$n") == iso9660 ]] && return 0
    done < <(lsblk -pnro NAME "$d" 2>/dev/null)
    return 1
}
candidate_disks() {
    local d t
    while read -r d t; do
        if [[ $t == disk ]] || { ((ALLOW_LOOP)) && [[ $t == loop ]]; }; then
            case $d in /dev/zram*|/dev/ram*|/dev/sr*|/dev/fd*) continue;; esac
            printf '%s\n' "$d"
        fi
    done < <(lsblk -dpnro NAME,TYPE 2>/dev/null)
}
show_disks() {
    local d i=0 tran mark
    msg ""
    msg "ディスクの一覧:"
    while IFS= read -r d; do
        i=$((i + 1))
        tran=$(lsblk -dno TRAN "$d" 2>/dev/null | tr -d ' ')
        mark=""
        if is_boot_media "$d"; then mark="  ← 起動に使っている USB（選べません）"; fi
        printf '  %2d) %-12s %8s  %-24s %s%s\n' "$i" "$d" "$(size_h "$d")" "$(model_of "$d")" "${tran:+[$tran]}" "$mark" >&2
        lsblk -pno NAME,SIZE,FSTYPE,LABEL "$d" 2>/dev/null | tail -n +2 | sed 's/^/        /' >&2
    done < <(candidate_disks)
    msg ""
}

# ---- 対象を選ぶ ------------------------------------------------------------
choose_target() {
    [[ -n $MODE ]] && return 0
    ((ASSUME_YES)) && die "--yes を使うときは、--disk か --root を指定してください。"
    show_disks
    local c
    msg "どちらでインストールしますか。"
    msg "  1) ディスク全体を使う（そのディスクの中身はすべて消えます）"
    msg "  2) 作ってある空のパーティションを使う（Windows と併用するとき。UEFI 起動のみ）"
    ask c "番号" 1
    case $c in
        1) MODE=disk
           local -a ds=(); mapfile -t ds < <(candidate_disks)
           ((${#ds[@]})) || die "インストールできるディスクが見つかりません。"
           ask c "インストール先のディスクの番号か名前（例: 1 または /dev/sda）"
           if [[ $c =~ ^[0-9]+$ ]]; then
               ((c >= 1 && c <= ${#ds[@]})) || die "その番号のディスクはありません。"
               DISK=${ds[c-1]}
           else DISK=$c; fi;;
        2) MODE=partition
           ask ROOT_PART "Okatsugi Linux を入れるパーティション（例: /dev/sda5。中身は消えます）"
           ask ESP_PART "EFI システムパーティション（Windows と共有するもの。例: /dev/sda1。消しません）";;
        *) die "1 か 2 を入力してください。";;
    esac
}

validate_target() {
    local d
    if [[ -n ${OKATSUGI_BOOT_MODE:-} ]]; then BOOT_MODE=$OKATSUGI_BOOT_MODE      # 試験用
    elif [[ -d /sys/firmware/efi ]]; then BOOT_MODE=uefi
    else BOOT_MODE=bios; fi
    if [[ $MODE == disk ]]; then
        [[ -b $DISK ]] || die "ディスクが見つかりません: $DISK"
        [[ $(lsblk -dno TYPE "$DISK") == disk || ( $ALLOW_LOOP == 1 && $(lsblk -dno TYPE "$DISK") == loop ) ]] || die "$DISK はディスクではありません（パーティション全体ではなく、/dev/sda のようなディスクを指定してください）。"
        if is_boot_media "$DISK"; then die "$DISK は、いま Live の起動に使っている USB（または ISO を含む媒体）です。ここにはインストールできません。"; fi
        if lsblk -nro TYPE "$DISK" | grep -Eqx 'lvm|crypt|raid[0-9]*|md'; then die "$DISK には LVM・RAID・暗号化が含まれています。この方式では未対応です。"; fi
        BOOT_DISK=$DISK
    else
        [[ -b $ROOT_PART ]] || die "パーティションが見つかりません: $ROOT_PART"
        [[ $(lsblk -dno TYPE "$ROOT_PART") == part ]] || die "$ROOT_PART はパーティションではありません。"
        d=$(disk_of "$ROOT_PART")
        is_boot_media "$d" && die "$ROOT_PART は、いま Live の起動に使っている USB の中にあります。"
        [[ $BOOT_MODE == uefi ]] || die "既存のパーティションを使う方式は、UEFI で起動した場合のみ対応しています（いまは従来の BIOS 方式で起動しています）。ディスク全体を使う方式を選ぶか、UEFI で起動し直してください。"
        if [[ -z $ESP_PART ]]; then
            local -a esps=(); local n
            while IFS= read -r n; do
                [[ $(parttype_of "$n") == c12a7328-f81f-11d2-ba4b-00a0c93ec93b ]] && esps+=("$n")
            done < <(lsblk -pnro NAME "$d" | tail -n +2)
            ((${#esps[@]} == 1)) || die "EFI システムパーティションを特定できません。--esp で指定してください。"
            ESP_PART=${esps[0]}
            msg "EFI システムパーティション: $ESP_PART（自動で見つけました）"
        fi
        [[ -b $ESP_PART ]] || die "パーティションが見つかりません: $ESP_PART"
        [[ $ESP_PART != "$ROOT_PART" ]] || die "--root と --esp に同じパーティションは指定できません。"
        [[ $(fstype_of "$ESP_PART") == "$ESP_FS" ]] || die "$ESP_PART は FAT（vfat）ではありません。EFI システムパーティションを指定してください。"
        [[ $(lsblk -dno TYPE "$ESP_PART") == part ]] || die "$ESP_PART はパーティションではありません。"
        if [[ $(lsblk -dno MOUNTPOINT "$ROOT_PART") == / ]]; then die "$ROOT_PART は使用中です。"; fi
        BOOT_DISK=$(disk_of "$ESP_PART")
    fi
}

check_space() {
    local used need have
    if [[ -n ${OKATSUGI_SRC_USED:-} ]]; then used=$OKATSUGI_SRC_USED      # 試験用
    else
        used=$(df -B1 --output=used "$SRC" 2>/dev/null | tail -n1 | tr -d ' ')
        [[ $used =~ ^[0-9]+$ ]] || used=0
        ((used > 1073741824)) || used=$((12 * 1073741824))
    fi
    need=$((used + 4 * 1073741824))
    if [[ $MODE == disk ]]; then have=$(( $(size_b "$DISK") - 514 * 1048576 )); else have=$(size_b "$ROOT_PART"); fi
    [[ $have =~ ^[0-9]+$ ]] || have=0
    USED_GIB=$(( (used + 1073741823) / 1073741824 ))
    if ((have < need)); then
        die "容量が足りません。システムのコピーに約 $USED_GIB GB、余裕を含めて約 $(( (need + 1073741823) / 1073741824 )) GB が必要です（対象: 約 $(( have / 1073741824 )) GB）。"
    fi
}

# ---- 設定を聞く ------------------------------------------------------------
read_live_settings() {
    LIVE_LANG=$(. /etc/default/locale 2>/dev/null && printf '%s' "${LANG:-}" || true)
    [[ -n $LIVE_LANG ]] || LIVE_LANG=$(printf '%s' "${LANG:-ja_JP.UTF-8}")
    LIVE_TZ=$(cat /etc/timezone 2>/dev/null || true)
    [[ -n $LIVE_TZ ]] || LIVE_TZ=$(timedatectl show -p Timezone --value 2>/dev/null || true)
    [[ -n $LIVE_TZ ]] || LIVE_TZ=Asia/Tokyo
    RTC_LOCAL=0
    if grep -qE '(^| )utc=no( |$)' /proc/cmdline 2>/dev/null; then RTC_LOCAL=1; fi
}

ask_settings() {
    [[ -n $HOSTNAME_NEW ]] || { if ((ASSUME_YES)); then HOSTNAME_NEW=okatsugi; else ask HOSTNAME_NEW "コンピューター名" okatsugi; fi; }
    [[ -n $USER_NAME ]] || { if ((ASSUME_YES)); then USER_NAME=okatsugi; else ask USER_NAME "ユーザー名（英小文字・数字・_ -）" okatsugi; fi; }
    [[ $HOSTNAME_NEW =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$ ]] || die "コンピューター名に使えない文字があります: $HOSTNAME_NEW"
    [[ $USER_NAME =~ ^[a-z_][a-z0-9_-]{0,31}$ ]] || die "ユーザー名は、英小文字か _ で始まり、英小文字・数字・_ - だけにしてください: $USER_NAME"
    [[ $USER_NAME != root ]] || die "root はユーザー名に使えません。"
    if [[ -n $PASS_FILE ]]; then
        [[ -r $PASS_FILE ]] || die "パスワードのファイルを読めません: $PASS_FILE"
        IFS= read -r USER_PASS < "$PASS_FILE" || true
        [[ -n $USER_PASS ]] || die "パスワードのファイルの 1 行目が空です。"
    else
        local a b
        while :; do
            printf 'パスワード（ログインと sudo に使います）: ' >&2; IFS= read -rs a || die "入力が得られませんでした。"; echo >&2
            printf 'もう一度: ' >&2; IFS= read -rs b || die "入力が得られませんでした。"; echo >&2
            [[ -n $a ]] || { warn "空のパスワードは使えません。"; continue; }
            [[ $a == "$b" ]] && break
            warn "2 回の入力が一致しません。やり直してください。"
        done
        USER_PASS=$a
    fi
}

confirm() {
    local typed expect
    step "インストールの内容"
    if [[ $MODE == disk ]]; then
        msg "  方式        : ディスク全体（GPT。BIOS 用 1MiB・EFI 512MiB・システム ext4）"
        msg "  ディスク    : $DISK  $(size_h "$DISK")  $(model_of "$DISK")"
        msg "  ${C_R}このディスクの中身は、すべて消えます。${C_0}"
        expect=${DISK#/dev/}
    else
        msg "  方式        : 既存のパーティション（UEFI）"
        msg "  システム    : $ROOT_PART  $(size_h "$ROOT_PART")  ← ext4 で初期化します（中身は消えます）"
        msg "  EFI         : $ESP_PART  ← 初期化しません（Okatsugi の起動ファイルを追加します）"
        expect=${ROOT_PART#/dev/}
    fi
    msg "  起動の方式  : $( [[ $BOOT_MODE == uefi ]] && echo UEFI || echo 'BIOS（従来方式）' )"
    msg "  コンピューター名 : $HOSTNAME_NEW    ユーザー名 : $USER_NAME"
    msg "  言語 : $LIVE_LANG    タイムゾーン : $LIVE_TZ"
    msg "  非フリーのファームウェア : $( ((WITH_FIRMWARE)) && echo 'インストールする（Debian から取得）' || echo 'インストールしない' )"
    msg "  Wi-Fi などの接続情報の引き継ぎ : $( ((COPY_NETWORK)) && echo する || echo しない )"
    msg "  自動ログイン : $( ((AUTOLOGIN)) && echo する || echo しない )"
    msg ""
    msg "  所要時間のめやす: コピーに数分〜十数分、そのあとのパッケージ取得に数分〜数十分（回線による）"
    if ((ASSUME_YES || DRY_RUN)); then return 0; fi
    msg ""
    printf '続けるなら、対象の名前「%s」をそのまま入力してください（やめるなら Enter）: ' "$expect" >&2
    IFS= read -r typed || die "入力が得られませんでした。"
    [[ $typed == "$expect" ]] || die "中止しました。何も変更していません。"
}

# ---- 実行 ------------------------------------------------------------------
start_log() {
    ((DRY_RUN)) && return 0
    mkdir -p "$(dirname "$LOG")" 2>/dev/null || true
    exec > >(tee -a "$LOG") 2>&1
    msg "記録: $LOG"
}

unmount_disk() {
    local d=$1 p
    while IFS= read -r p; do
        [[ -n $p ]] || continue
        if findmnt -rn -S "$p" >/dev/null 2>&1; then
            msg "  使用中のものを外します: $p"
            run umount "$p" || die "$p を外せません。ファイルマネージャーなどで開いていれば閉じてください。"
        fi
        if swapon --noheadings --show=NAME 2>/dev/null | grep -qx "$p"; then run swapoff "$p"; fi
    done < <(lsblk -pnro NAME "$d" 2>/dev/null | tail -n +2)
}

partition_disk() {
    step "ディスクを区切ります（$DISK）"
    unmount_disk "$DISK"
    run wipefs -a "$DISK"
    run parted -s "$DISK" -- mklabel gpt \
        mkpart bios_boot 1MiB 2MiB set 1 bios_grub on \
        mkpart esp fat32 2MiB 514MiB set 2 esp on \
        mkpart okatsugi ext4 514MiB 100%
    if ((!DRY_RUN)); then
        need_cmd partprobe && partprobe "$DISK" || true
        need_cmd udevadm && udevadm settle || true
    fi
    ROOT_PART=$(part_path "$DISK" 3)
    ESP_PART=$(part_path "$DISK" 2)
    if ((!DRY_RUN)); then ensure_node "$ESP_PART"; ensure_node "$ROOT_PART"; fi
    if [[ $ESP_FS == vfat ]]; then run mkfs.vfat -F 32 -n OKATSUGIEFI "$ESP_PART"; else run "mkfs.$ESP_FS" -q -F "$ESP_PART"; fi
    run mkfs.ext4 -q -F -L okatsugi "$ROOT_PART"
}

format_root_only() {
    step "パーティションを初期化します（$ROOT_PART）"
    unmount_disk "$ROOT_PART"
    run wipefs -a "$ROOT_PART"
    run mkfs.ext4 -q -F -L okatsugi "$ROOT_PART"
}

mount_target() {
    step "マウントします"
    run mkdir -p "$TARGET"
    run mount "$ROOT_PART" "$TARGET"; MOUNTED=1
    run mkdir -p "$TARGET/boot/efi"
    run mount -t "$ESP_FS" "$ESP_PART" "$TARGET/boot/efi"
}

copy_system() {
    step "システムをコピーします（コピー元: $SRC）"
    msg "  数分〜十数分かかります。画面が止まって見えても、そのままお待ちください。"
    if ((DRY_RUN)); then
        printf '  + rsync -aHAX --numeric-ids --info=progress2 --exclude=/proc/* --exclude=/sys/* --exclude=/dev/* --exclude=/run/* %s/ %s/\n' "$SRC" "$TARGET" >&2
        return 0
    fi
    rsync -aHAX --numeric-ids --info=progress2 \
        --exclude='/proc/*' --exclude='/sys/*' --exclude='/dev/*' --exclude='/run/*' \
        "$SRC/" "$TARGET/" 2>&1 | stdbuf -oL tr '\r' '\n' |
        awk 'BEGIN{last=-10} /%/ { p=$2; sub("%","",p); if (p+0 >= last+10) { printf "    コピー %s（%s）\n", $2, $1; fflush(); last=p+0 }; next } NF { print; fflush() }'
    mkdir -p "$TARGET"/{proc,sys,dev,run,tmp,mnt,media}
    chmod 1777 "$TARGET/tmp"
}

uuid_of() { blkid -s UUID -o value "$1"; }

write_target_files() {
    step "設定ファイルを書きます"
    local ruuid euuid
    if ((DRY_RUN)); then ruuid='<ルートの UUID>'; euuid='<EFI の UUID>'; else ruuid=$(uuid_of "$ROOT_PART"); euuid=$(uuid_of "$ESP_PART"); fi
    put "$TARGET/etc/fstab" <<EOF
# /etc/fstab: Okatsugi Linux のインストーラー（$PROG）が作りました
UUID=$ruuid  /          ext4  errors=remount-ro  0  1
UUID=$euuid  /boot/efi  $ESP_FS  umask=0077         0  2
EOF
    if [[ -r /etc/default/keyboard ]]; then run cp /etc/default/keyboard "$TARGET/etc/default/keyboard"; fi
    if ((COPY_NETWORK)) && compgen -G '/etc/NetworkManager/system-connections/*' >/dev/null; then
        msg "  Wi-Fi などの接続情報を引き継ぎます"
        run mkdir -p "$TARGET/etc/NetworkManager/system-connections"
        run cp -a /etc/NetworkManager/system-connections/. "$TARGET/etc/NetworkManager/system-connections/"
    fi
    local hash=''
    if ((!DRY_RUN)); then hash=$(printf '%s' "$USER_PASS" | openssl passwd -6 -stdin); else hash='<パスワードのハッシュ>'; fi
    ((DRY_RUN)) || { umask 077; }
    put "$TARGET/tmp/okatsugi-vars.sh" <<EOF
HOSTNAME_NEW=$(printf '%q' "$HOSTNAME_NEW")
USER_NAME=$(printf '%q' "$USER_NAME")
USER_HASH=$(printf '%q' "$hash")
LIVE_LANG=$(printf '%q' "$LIVE_LANG")
LIVE_TZ=$(printf '%q' "$LIVE_TZ")
SUITE=$(printf '%q' "$SUITE")
MIRROR=$(printf '%q' "$MIRROR")
SECURITY_MIRROR=$(printf '%q' "$SECURITY_MIRROR")
BOOT_MODE=$(printf '%q' "$BOOT_MODE")
MODE=$(printf '%q' "$MODE")
BOOT_DISK=$(printf '%q' "$BOOT_DISK")
WITH_FIRMWARE=$WITH_FIRMWARE
AUTOLOGIN=$AUTOLOGIN
RTC_LOCAL=$RTC_LOCAL
EOF
    ((DRY_RUN)) || { umask 022; }
}

mount_chroot() {
    step "ネットワーク設定を用意して、新しいシステムの中に入ります"
    run mount --rbind /dev "$TARGET/dev"
    run mount --make-rslave "$TARGET/dev"
    run mount -t proc proc "$TARGET/proc"
    run mount --rbind /sys "$TARGET/sys"
    run mount --make-rslave "$TARGET/sys"
    run mount -t tmpfs tmpfs "$TARGET/run"
    run mkdir -p "$TARGET/run/lock"
    if ((!DRY_RUN)); then
        if [[ -e $TARGET/etc/resolv.conf || -L $TARGET/etc/resolv.conf ]]; then mv "$TARGET/etc/resolv.conf" "$TARGET/etc/resolv.conf.okatsugi-orig"; RESOLV_SAVED=1; fi
        cat /etc/resolv.conf > "$TARGET/etc/resolv.conf" 2>/dev/null || true
    else
        msg "  + (resolv.conf を一時的に差し替え)"
    fi
}

emit_chroot_script() {
    cat <<'CHROOT_EOF'
#!/bin/bash
# 新しいシステムの中で動く（okatsugi-install.sh が作って実行する）
set -Eeuo pipefail
. /tmp/okatsugi-vars.sh
export DEBIAN_FRONTEND=noninteractive LC_ALL=C
step() { echo; echo "---- $*"; }
softfail() { echo "[注意] $*" >&2; }

step "名前・時刻・言語"
echo "$HOSTNAME_NEW" > /etc/hostname
cat > /etc/hosts <<EOF
127.0.0.1	localhost
127.0.1.1	$HOSTNAME_NEW

::1	localhost ip6-localhost ip6-loopback
ff02::1	ip6-allnodes
ff02::2	ip6-allrouters
EOF
if [ -e "/usr/share/zoneinfo/$LIVE_TZ" ]; then
    ln -sf "/usr/share/zoneinfo/$LIVE_TZ" /etc/localtime
    echo "$LIVE_TZ" > /etc/timezone
fi
if [ -f /etc/locale.gen ]; then
    esc=$(printf '%s' "$LIVE_LANG" | sed 's/[.[\*^$]/\\&/g')
    sed -i "s/^# *\(${esc} .*\)$/\1/" /etc/locale.gen
    grep -q '^en_US.UTF-8' /etc/locale.gen || sed -i 's/^# *\(en_US.UTF-8 UTF-8\)/\1/' /etc/locale.gen
    locale-gen || softfail "ロケールの生成に失敗しました"
fi
update-locale "LANG=$LIVE_LANG" || echo "LANG=$LIVE_LANG" > /etc/default/locale
if [ "$RTC_LOCAL" = 1 ]; then
    printf '0.0 0 0.0\n0\nLOCAL\n' > /etc/adjtime
fi

step "ユーザー"
groups=""
for g in sudo audio cdrom dip floppy video plugdev netdev scanner bluetooth lpadmin fuse; do
    getent group "$g" >/dev/null && groups="$groups,$g"
done
if id "$USER_NAME" >/dev/null 2>&1; then
    usermod -p "$USER_HASH" -s /bin/bash -aG "${groups#,}" "$USER_NAME"
else
    useradd -m -s /bin/bash -G "${groups#,}" -p "$USER_HASH" "$USER_NAME"
fi
passwd -l root >/dev/null 2>&1 || true
if [ "$AUTOLOGIN" = 1 ]; then
    mkdir -p /etc/lightdm/lightdm.conf.d
    printf '[Seat:*]\nautologin-user=%s\nautologin-user-timeout=0\nautologin-session=cinnamon\n' "$USER_NAME" \
        > /etc/lightdm/lightdm.conf.d/60-okatsugi-autologin.conf
fi

step "Live 用の部品を外す"
pk=""
for p in live-boot live-boot-initramfs-tools live-config live-config-systemd live-tools; do
    if dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q 'ok installed'; then pk="$pk $p"; fi
done
# shellcheck disable=SC2086
if [ -n "$pk" ]; then apt-get purge -y $pk || softfail "Live 用の部品を外せませんでした:$pk"; fi
rm -f /etc/okatsugi/live.conf
systemctl disable okatsugi-live.service >/dev/null 2>&1 || true
rm -f /etc/systemd/system.conf.d/90-okatsugi-timeout.conf /etc/systemd/user.conf.d/90-okatsugi-timeout.conf
: > /etc/machine-id
mkdir -p /var/lib/dbus
rm -f /var/lib/dbus/machine-id
ln -s /etc/machine-id /var/lib/dbus/machine-id

step "パッケージの取得元（Debian）を設定"
comps="main"
[ "$WITH_FIRMWARE" = 1 ] && comps="main non-free-firmware"
: > /etc/apt/sources.list
rm -f /etc/apt/sources.list.d/debian.sources
cat > /etc/apt/sources.list.d/debian.sources <<EOF
Types: deb
URIs: $MIRROR
Suites: $SUITE ${SUITE}-updates
Components: $comps
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg

Types: deb
URIs: $SECURITY_MIRROR
Suites: ${SUITE}-security
Components: $comps
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
EOF
apt-get update

step "起動ローダー（GRUB）"
if ! ls /boot/vmlinuz-* >/dev/null 2>&1; then apt-get install -y linux-image-amd64; fi
if [ "$BOOT_MODE" = uefi ]; then
    apt-get install -y grub-efi-amd64 grub-efi-amd64-signed shim-signed efibootmgr
else
    echo "grub-pc grub-pc/install_devices multiselect $BOOT_DISK" | debconf-set-selections
    echo "grub-pc grub-pc/install_devices_empty boolean false" | debconf-set-selections
    apt-get install -y grub-pc
fi
mkdir -p /etc/default/grub.d
{
    echo '# Okatsugi Linux のインストーラーが作りました'
    echo 'GRUB_DISTRIBUTOR="Okatsugi Linux"'
    echo 'GRUB_CMDLINE_LINUX_DEFAULT="quiet"'
} > /etc/default/grub.d/okatsugi.cfg
if [ "$MODE" = partition ]; then
    apt-get install -y os-prober || softfail "os-prober を入れられませんでした（Windows が起動メニューに出ないことがあります）"
    echo 'GRUB_DISABLE_OS_PROBER=false' >> /etc/default/grub.d/okatsugi.cfg
fi

if [ "$WITH_FIRMWARE" = 1 ]; then
    step "非フリーのファームウェア（Debian の non-free-firmware）"
    fw=$(apt-cache dumpavail | awk 'BEGIN{RS="";FS="\n"} { p=""; s=""; for(i=1;i<=NF;i++){ if($i ~ /^Package: /) p=substr($i,10); if($i ~ /^Section: /) s=substr($i,10) } if (s ~ /^non-free-firmware/ && p ~ /^firmware-/) print p }' | sort -u)
    if [ -n "$fw" ]; then
        echo "  対象: $(echo "$fw" | wc -l) パッケージ（数百 MB 程度）"
        # shellcheck disable=SC2086
        apt-get install -y --no-install-recommends $fw amd64-microcode || softfail "ファームウェアの一部を入れられませんでした。あとで「sudo apt install firmware-linux」などで入れ直せます。"
    else
        softfail "ファームウェアのパッケージが見つかりませんでした。あとで「sudo apt install firmware-linux」などで入れてください。"
    fi
fi

step "起動の準備（initramfs と GRUB）"
update-initramfs -u -k all
if [ "$BOOT_MODE" = uefi ]; then
    extra=""
    [ "$MODE" = disk ] && extra="--force-extra-removable"
    grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=okatsugi $extra
else
    grub-install --target=i386-pc --recheck "$BOOT_DISK"
fi
update-grub

step "後片づけ"
apt-get clean
rm -f /tmp/okatsugi-vars.sh
echo "OKATSUGI-CHROOT-DONE"
CHROOT_EOF
}

run_chroot() {
    step "新しいシステムの設定（パッケージの取得があるため、時間がかかります）"
    if ((DRY_RUN)); then
        msg "  + chroot $TARGET /bin/bash /tmp/okatsugi-chroot.sh   （次の内容）"
        emit_chroot_script | sed 's/^/      | /' >&2
        return 0
    fi
    emit_chroot_script > "$TARGET/tmp/okatsugi-chroot.sh"
    chmod 700 "$TARGET/tmp/okatsugi-chroot.sh"
    chroot "$TARGET" /bin/bash /tmp/okatsugi-chroot.sh
    rm -f "$TARGET/tmp/okatsugi-chroot.sh" "$TARGET/tmp/okatsugi-vars.sh"
}

restore_resolv() {
    ((RESOLV_SAVED)) || return 0
    rm -f "$TARGET/etc/resolv.conf"
    mv "$TARGET/etc/resolv.conf.okatsugi-orig" "$TARGET/etc/resolv.conf"
    RESOLV_SAVED=0
}

cleanup() {
    local rc=$?
    set +e
    trap - ERR
    if ((MOUNTED && !DRY_RUN)); then
        restore_resolv
        rm -f "$TARGET/tmp/okatsugi-vars.sh" "$TARGET/tmp/okatsugi-chroot.sh"
        [[ -f $LOG && -d $TARGET/var/log ]] && cp "$LOG" "$TARGET/var/log/okatsugi-install.log" 2>/dev/null
        sync
        umount -R "$TARGET" 2>/dev/null || { sleep 2; umount -R "$TARGET" 2>/dev/null || umount -R -l "$TARGET" 2>/dev/null; }
        MOUNTED=0
        rmdir "$TARGET" 2>/dev/null
    fi
    if [[ -n $SQ_MNT ]]; then umount "$SQ_MNT" 2>/dev/null; rmdir "$SQ_MNT" 2>/dev/null; fi
    if ((rc != 0 && STARTED == 1)); then
        printf '\n%s[失敗]%s インストールは途中で止まりました。記録: %s\n' "$C_R" "$C_0" "$LOG" >&2
        printf 'ディスクは中途半端な状態です。もう一度このスクリプトを実行すれば、最初からやり直せます。\n' >&2
    fi
    return $rc
}

finish_message() {
    cat >&2 <<EOF

${C_G}インストールが完了しました。${C_0}

  1. Okatsugi Linux を終了します（アプリメニューの「シャットダウン」→「再起動」）。
  2. 再起動の途中で、起動に使った USB メモリを抜いてください。
  3. 初めてのログインは、ユーザー名「$USER_NAME」と、いま決めたパスワードです。

  * 起動しないとき: PC の起動メニュー（F12・Esc・F2 などのキー）で、「okatsugi」を選んでください。
  * Windows と併用していて Windows が選べないとき: 起動後に端末で「sudo update-grub」を実行します。
  * 記録: インストールした側の /var/log/okatsugi-install.log
EOF
}

STARTED=0
BOOT_DISK=""
USED_GIB=0
LIVE_LANG=ja_JP.UTF-8; LIVE_TZ=Asia/Tokyo; RTC_LOCAL=0

main() {
    parse_args "$@"
    become_root "$@"
    trap cleanup EXIT
    trap 'printf "%s[失敗]%s %s 行目: %s\n" "$C_R" "$C_0" "$LINENO" "$BASH_COMMAND" >&2' ERR
    if ((LIST_ONLY)); then show_disks; exit 0; fi
    check_live
    msg "Okatsugi Linux ディスクへのインストール（$PROG 版 $INSTALL_VERSION）"
    ((DRY_RUN)) && warn "ドライランです。ディスクは変更しません。"
    ensure_tools
    detect_src
    SUITE=$( . "$SRC/etc/os-release" 2>/dev/null && printf '%s' "${VERSION_CODENAME:-trixie}" || printf trixie )
    check_network
    choose_target
    validate_target
    check_space
    read_live_settings
    ask_settings
    confirm
    start_log
    STARTED=1
    if [[ $MODE == disk ]]; then partition_disk; else format_root_only; fi
    mount_target
    copy_system
    write_target_files
    mount_chroot
    run_chroot
    restore_resolv
    ((DRY_RUN)) || sync
    if ((DRY_RUN)); then msg ""; msg "ドライランを終えました。何も変更していません。"; else finish_message; fi
}

main "$@"
