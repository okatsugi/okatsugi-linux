# Okatsugi Linux

Okatsugi Linux（オカツギ・リナックス）は、Debian 13 を土台にしたデスクトップ Linux です。日本語入力と、創作・オフィス・開発・コンテナ用途に配慮しています。USB メモリから起動でき、同梱のアプリは、ネットワークに接続しなくても起動できます。

<p align="center">
  <img src="./screenshot1.png" width="48%" alt="デスクトップと創作アプリの画面" />
  <img src="./screenshot2.png" width="48%" alt="メニューとオフィスアプリの画面" />
</p>

VirtualBox での ISO イメージからの起動と、Rufus で書き込んだ USB メモリからの実機での起動を確認しています。

## 目次

- [クイックダウンロード（Windows 用）](#クイックダウンロードwindows-用)
- [ISO イメージのビルド](#iso-イメージのビルド)
- [ストレージへのインストール](#ストレージへのインストール)
- [ご利用上の注意](#ご利用上の注意)
- [主な内容](#主な内容)
- [起動する](#起動する)
- [使い方](#使い方)
- [ビルド方法](#ビルド方法)
- [インストールの詳細](#インストールの詳細)
- [動作確認の状況](#動作確認の状況)
- [困ったとき](#困ったとき)
- [セキュリティ上の注意](#セキュリティ上の注意)
- [ライセンスと再配布](#ライセンスと再配布)
- [商標](#商標)

## クイックダウンロード（Windows 用）

以下の **4 ファイル**を Windows の同じフォルダにダウンロードし、`join-windows.bat` をダブルクリックして、1 つの ISO イメージに結合します。

| ファイル種別 | ダウンロードリンク | 備考 |
| :--- | :--- | :--- |
| 結合用バッチ | [join-windows.bat](https://github.com/okatsugi/okatsugi-linux/releases/download/v20261210/join-windows.bat) | 最初に実行して ISO イメージを結合します |
| ISO 分割 1 | [okatsugi-linux-20261210-amd64.iso.part00](https://github.com/okatsugi/okatsugi-linux/releases/download/v20261210/okatsugi-linux-20261210-amd64.iso.part00) | 分割ファイル本体 |
| ISO 分割 2 | [okatsugi-linux-20261210-amd64.iso.part01](https://github.com/okatsugi/okatsugi-linux/releases/download/v20261210/okatsugi-linux-20261210-amd64.iso.part01) | 分割ファイル本体 |
| チェックサム | [okatsugi-linux-20261210-amd64.iso.sha256](https://github.com/okatsugi/okatsugi-linux/releases/download/v20261210/okatsugi-linux-20261210-amd64.iso.sha256) | 結合時の破損確認用 |

表のリンクは v20261210 のものです。その他のバージョンや最新のリリースは、[Releases ページ](https://github.com/okatsugi/okatsugi-linux/releases/latest)で確認できます。結合した ISO イメージの使い方は、[起動する](#起動する)をご覧ください。

## ISO イメージのビルド

ここで配布している ISO イメージには、ディスクへのインストーラー（Calamares）、非フリーのファームウェア（Wi-Fi など）、VSCodium の表示言語パックを含めていません。Windows の WSL2 上で実行できるビルドスクリプト（[build-okatsugi.sh](https://github.com/okatsugi/okatsugi-linux/blob/main/build-okatsugi.sh)）を使うと、これらを加えた ISO イメージを、自分で作成できます。手順は、[ビルド方法](#ビルド方法)をご覧ください。

なお、ストレージへのインストールだけが目的であれば、ISO イメージを作り直す必要はありません。次の、インストール用のスクリプトを使えます。

## ストレージへのインストール

配布している ISO イメージにはインストーラーが入っていません。代わりに、Live で起動した状態で、このリポジトリのスクリプト（[okatsugi-install.sh](https://github.com/okatsugi/okatsugi-linux/blob/main/okatsugi-install.sh)）を取得して実行すると、ストレージ（内蔵ディスク、または VirtualBox の仮想ディスク）にインストールできます。

- ネットワークへの接続が必要です。
- 実機の Wi-Fi などに必要な非フリーのファームウェアは、インストールする PC が Debian から取得して入れます（ISO イメージには含まれません）。
- Wi-Fi のファームウェアが必要な PC では、Live の状態では Wi-Fi が使えません。有線 LAN に接続してください（スマートフォンの USB テザリングが使えることもあります）。
- **最初は、VirtualBox の新しい仮想ディスクで試すことをお勧めします**（[動作確認の状況](#動作確認の状況)）。

**手順**

1. Live で起動し、ネットワークに接続します。
2. 端末を開き、スクリプトを取得して、内容を確認します（`less` は `q` で閉じます）。

   ```bash
   curl -fLO --proto '=https' --tlsv1.2 https://raw.githubusercontent.com/okatsugi/okatsugi-linux/main/okatsugi-install.sh
   less okatsugi-install.sh
   ```

3. スクリプトを実行します。案内に従って、インストール先のディスク、コンピューター名、ユーザー名、パスワードを決めます。

   ```bash
   bash okatsugi-install.sh
   ```

4. 完了の案内が出たら、再起動し、起動の途中で USB メモリを抜きます。

> **このスクリプトは、管理者権限でディスクを書き換えます。** 実行する前に、内容を確認してください。ディスク全体を選ぶと、そのディスクの内容はすべて消えます。大切なデータは、事前にバックアップしてください。

ディスクの選び方、Windows との併用、オプションは、[インストールの詳細](#インストールの詳細)をご覧ください。

## ご利用上の注意

> **Okatsugi Linux、そのビルドスクリプト、同梱アプリの利用は、すべて自己責任です。** 同梱アプリは、開発元においても「開発中」から「早期アルファ版」の段階にあり、正式版（安定版）には達していません。
>
> - 不具合により、データが壊れたり失われたりする可能性があります。
> - 大切なデータは、使う前に必ず別の場所へバックアップしてください。大事なファイルの唯一の保存先にしないでください。
> - USB メモリへの書き込みやパソコンへのインストールでは、書き込み先やインストール先の内容が消えることがあります。対象をよく確認してください。
> - 無保証です。利用によって生じた損害について、制作者は責任を負いません。

## 主な内容

| 分類 | 内容 |
| :--- | :--- |
| デスクトップ | Cinnamon、Nemo、L3afpad（メモ帳）。下部のバーに主なアプリを固定 |
| 言語・入力 | ビルドした環境の言語に合わせます（日本語は fcitx5 + Mozc、Noto CJK フォント） |
| ブラウザ | Chromium |
| 創作・オフィス | Craft シリーズ（配布版があるものを収録。Craft Anything など一部は未同梱） |
| 外部プロジェクト | MailCraft（UCSLabs）、SolidCraft（Tangency Labs）。ArtCraft とは別チームです |
| 開発 | VSCodium、Git |
| コンテナ・仮想化 | Podman、podman-compose、virt-manager |
| 任意（ビルドの区分によって異なる） | ディスクへのインストーラー（Calamares）、非フリーのファームウェア（Wi-Fi、GPU など）、VSCodium の表示言語パック |

スクリプトによるビルドには、現在、暫定的に **3 つの区分**（既定・`DISTRIBUTOR=1`・`FULL=1`）があります。上の「任意」の項目が含まれるかどうかは、区分によって決まります（[構成の区分](#構成の区分)）。

## 起動する

### USB メモリ

分割された ISO イメージをダウンロードし、すべてのファイルを同じフォルダに置いて `join-windows.bat` を実行すると、ISO イメージが結合されます。表示される 2 つの SHA256 が一致することを確認してください。

[Rufus](https://rufus.ie/) で ISO イメージを選び、「スタート」を押します。書き込みの方式を聞かれた場合は DD イメージモードを選び、聞かれない場合は既定のまま進めます。**USB メモリの中身は消えます。**

### VirtualBox

仮想マシンの光学ドライブに ISO イメージを指定して起動します。起動時に ISO イメージを選び直す画面が表示された場合は、ISO イメージを指定して再試行します。

VirtualBox で ISO イメージから起動する場合は、「ディスプレイの設定」で解像度を調整すると、快適に操作できます。

## 使い方

- 起動メニューは、5 秒後に自動で Live へ進みます。
- Live では自動でログインします。ユーザー名とパスワードは、どちらも `okatsugi` です。
- 下部のバーのアイコンにマウスカーソルを合わせると、「写真編集 (PhotoCraft)」のように機能名が表示されます。
- 初回の起動時と、各アプリの初回の起動時は、USB メモリの速度によって、時間がかかることがあります。
- 日本語入力は、半角／全角キー、または Ctrl+Space で切り替えます。
- Live で保存したファイルや設定は、再起動すると消えます。残したい場合は、[ストレージにインストール](#ストレージへのインストール)してください。

### Podman

Podman と、一般ユーザーで使うための部品（uidmap、passt、slirp4netns、fuse-overlayfs）を入れています。動作の確認には、次のコマンドを使えます。

```bash
podman run hello
```

## ビルド方法

必要なものは、x86_64 の PC、WSL2 の Ubuntu 24.04 以降、30GB 以上の空き容量（ソースも集める区分では 50GB 以上）、インターネット接続です。

以下は、既定の区分で ISO イメージをビルドする例です。ビルド中に、WSL の sudo のパスワードを求められることがあります。パスワードなしで sudo を使えるように設定しておくと、スムーズに進みます。

```powershell
wsl -d Ubuntu bash ./build-okatsugi.sh
```

ISO イメージは、Windows の `ダウンロード\okatsugi` に作成されます。

### 構成の区分

| 項目 | 既定（自分で使う） | `DISTRIBUTOR=1`（配布用） | `FULL=1`（全部入り） |
| :--- | :--- | :--- | :--- |
| 使う人 | スクリプトを実行して自分で使う | ISO イメージを公開・配布する人 | 全機能を試したい人 |
| ディスクへのインストーラー | あり | **なし** | あり |
| ストレージへのインストール方法 | アプリメニューのインストーラー | **スクリプトを取得して実行**（[手順](#ストレージへのインストール)） | アプリメニューのインストーラー |
| 非フリーのファームウェア（Wi-Fi など） | あり | **なし**（インストール時に、インストール先の PC が取得） | あり |
| VSCodium の日本語化（表示言語パック） | あり | **なし** | あり |
| LibreOffice | なし | なし | あり |
| 対応するソースの収集 | **なし** | あり | あり |
| ISO イメージの分割（GitHub Releases 用） | なし | あり | あり |
| 必要な空き容量 | 30GB 以上 | 50GB 以上 | 50GB 以上 |

```powershell
# 既定
wsl -d Ubuntu bash ./build-okatsugi.sh

# 配布用（ここで配布している ISO イメージの構成）
wsl -d Ubuntu env DISTRIBUTOR=1 INSTALL_REPO=okatsugi/okatsugi-linux bash ./build-okatsugi.sh

# 全部入り
wsl -d Ubuntu env FULL=1 bash ./build-okatsugi.sh
```

個別に指定した項目は、区分の既定値より優先されます（例: `DISTRIBUTOR=1 INCLUDE_INSTALLER=1`）。`DISTRIBUTOR=1` と `FULL=1` は、同時に指定できません。

`INSTALL_REPO` は、配布用の ISO イメージのメニューが、インストール用のスクリプトを取得するリポジトリです（`所有者/リポジトリ名`）。指定しないと、ビルドの最後に警告が出て、メニューで URL を入力する形になります。

**配布用の ISO イメージは、Live のままでは、実機の Wi-Fi や一部の GPU が動かないことがあります**（非フリーのファームウェアがないため）。仮想マシン（VirtualBox など）では影響しません。実機のストレージにインストールする場合は、[インストール用のスクリプト](#ストレージへのインストール)が、非フリーのファームウェアを Debian から取得して入れます。Live のまま実機で使う場合は、既定（または `FULL=1`）で、自分用の ISO イメージを作成してください。

### 指定（上級者向け）

`wsl -d Ubuntu env 名前=値 bash ./build-okatsugi.sh` の形式で指定します。

| 名前 | 既定 | 内容 |
| :--- | :--- | :--- |
| `LOCALE` / `TIMEZONE` / `KEYBOARD` | 自動 | 言語、タイムゾーン、キーボード配列 |
| `INCLUDE_CRAFT` | 1 | Craft シリーズ |
| `CRAFT_APPS` | 一式 | 収録するアプリ名（空白区切り） |
| `INCLUDE_MAILCRAFT` / `INCLUDE_SOLIDCRAFT` | 1 | 外部プロジェクト |
| `DISTRIBUTOR` | 0 | 1 にすると、配布用の区分になります（[構成の区分](#構成の区分)）。個別の指定が優先されます |
| `FULL` | 0 | 1 にすると、全部入りの区分になります。`DISTRIBUTOR` とは同時に指定できません |
| `INCLUDE_INSTALLER` | 1（`DISTRIBUTOR`: 0） | ディスクへのインストーラー |
| `INSTALL_REPO` | （空） | インストーラーなしの ISO イメージが、インストール用のスクリプトを取得する GitHub のリポジトリ（`所有者/リポジトリ名`）。空だと、メニューで URL を入力する形になります |
| `INSTALL_REF` | main | 取得するブランチまたはタグ |
| `INSTALL_SCRIPT_URL` | `https://raw.githubusercontent.com/<INSTALL_REPO>/<INSTALL_REF>/okatsugi-install.sh` | 取得先の URL を直接指定します（`https://` のみ）。指定すると、`INSTALL_REPO` と `INSTALL_REF` より優先されます |
| `INCLUDE_FIRMWARE` | 1（`DISTRIBUTOR`: 0） | Wi-Fi、GPU などの非フリーのファームウェア |
| `INCLUDE_CODIUM_L10N` | 1（`DISTRIBUTOR`: 0） | VSCodium の表示言語パック |
| `INCLUDE_LIBREOFFICE` | 0（`FULL`: 1） | LibreOffice |
| `INCLUDE_VSCODIUM` | 1 | VSCodium |
| `INCLUDE_VIRT` | 1 | virt-manager |
| `AUTOLOGIN` | 1 | Live 起動時の自動ログイン |
| `RTC_LOCAL` | 1 | PC の時計を、地域の時刻として扱う（Windows との併用向け） |
| `GFX_MODE` | compat | 描画方式（compat / software / native） |
| `GITHUB_SPLIT` | 0（`DISTRIBUTOR`・`FULL`: 1） | 2GiB 以上の ISO イメージを、GitHub 用に分割 |
| `INCLUDE_SOURCE` | 0（`DISTRIBUTOR`・`FULL`: 1） | ISO イメージに対応する Debian のソースも集める（ISO イメージを公開するのに必要） |
| `BOOT_TIMEOUT` | 60 | 起動時に 1 つの処理が待つ最大秒数（0 にすると、systemd の既定値である 90 秒。[詳細](#起動に時間がかかる場合)） |
| `SOURCE_ONLY` | 0 | ISO イメージは作り直さず、ソースの収集だけをやり直す（`VERSION` は ISO イメージと同じ値。ファームウェアとインストーラーの有無は、ISO イメージを作成したときの記録に合わせます） |

ビルドの最後に「確認が必要な項目があります」と表示された場合は、出力フォルダの `.warnings.txt`、`.bootmenu.txt`、`.build.log` を確認してください。

## インストールの詳細

### 配布用の ISO イメージ（スクリプトを使う）

[okatsugi-install.sh](https://github.com/okatsugi/okatsugi-linux/blob/main/okatsugi-install.sh) は、起動中の Live の内容をストレージへコピーし、起動ローダー（GRUB）と非フリーのファームウェアを、インストールする PC が Debian から取得して入れます。流れは次のとおりです。

1. ディスクを選びます。次のディスクは、選べないようにしています: Live の起動に使っている USB メモリや ISO、LVM・RAID・暗号化（LUKS）のディスク、容量が足りないディスク。
2. コンピューター名、ユーザー名、パスワードを決めます。Live の言語、タイムゾーン、キーボード配列、Wi-Fi の接続情報は、引き継ぎます。パスワードは、暗号化した値（ハッシュ）だけをディスクに書きます。
3. 選んだディスク名（例: `sda`）を入力して、最終確認をします。間違えた場合は、何も変更せずに止まります。
4. パーティションの作成、システムのコピー、GRUB とファームウェアの取得・設定の順に進みます。ネットワークからの取得があるため、回線によって数分から数十分かかります。記録は `/var/log/okatsugi-install.log` に残り、インストールしたシステムにも保存されます。

方式は、次の 2 つです。

| 方式 | 使う場面 | 起動の方式 |
| :--- | :--- | :--- |
| ディスク全体（`--disk`） | そのディスクを Okatsugi Linux 専用にする。VirtualBox の新しい仮想ディスクは、こちら | BIOS・UEFI |
| 既存のパーティション（`--root`、`--esp`） | Windows と併用する。指定した 1 つのパーティションだけを使う | UEFI のみ |

ディスク全体を選ぶと、そのディスクは GPT で区切り直され、**中身はすべて消えます。** 既存のパーティションを使う方式では、指定したパーティションが ext4 で初期化されます。EFI システムパーティションは初期化せず、起動ファイルを追加するだけです。

最初に、`--dry-run` で、実行する操作だけを確認することをお勧めします（何も変更しません）。

```bash
bash okatsugi-install.sh --list                      # ディスクの一覧だけを表示
bash okatsugi-install.sh --disk /dev/sda --dry-run   # 実行する操作だけを表示
```

<details>
<summary>オプション一覧</summary>

| オプション | 内容 |
| :--- | :--- |
| `--list` | ディスクの一覧を表示して終了する |
| `--dry-run` | 実行する操作を表示するだけで、何も変更しない |
| `--disk DEV` | ディスク全体を使う（中身はすべて消える）。例: `/dev/sda`、`/dev/nvme0n1` |
| `--root DEV` / `--esp DEV` | 既存のパーティションを使う（UEFI のみ）。`--esp` を省くと、EFI システムパーティションを自動で探す（1 つだけ見つかったとき。複数あるときは `--esp` で指定） |
| `--hostname NAME` / `--user NAME` | コンピューター名、ユーザー名（どちらも既定は `okatsugi`） |
| `--autologin` | ログイン画面を省いて、自動でログインする |
| `--no-firmware` | 非フリーのファームウェアを入れない（Debian の `main` だけを使う） |
| `--no-copy-network` | Live で設定した Wi-Fi などの接続情報を、引き継がない |
| `--password-file FILE` / `--yes` | 自動実行用。パスワードを書いたファイルを指定する / 最後の確認を省く。**`--yes` は、ディスクを消す操作の確認を省きます。** 通常は使いません |

</details>

<details>
<summary>Windows と併用する場合（UEFI のみ）</summary>

1. 先に、Windows のデータをバックアップします。
2. Windows の「ディスクの管理」で、C ドライブを縮小して、空き領域を作ります（Okatsugi Linux 用に 20GB 以上）。**高速スタートアップは、無効にしてください**（有効だと、Windows のディスクが、読み書きできない状態のままになることがあります）。
3. Okatsugi Linux の Live を起動し、GParted で、空き領域に ext4 のパーティションを 1 つ作ります。このスクリプトは、パーティションの作成や縮小をしません。
4. 端末で、そのパーティション（例: `/dev/sda5`）を指定して実行します。Windows が使っている EFI システムパーティションには、起動ファイルが追加されます。

   ```bash
   bash okatsugi-install.sh --root /dev/sda5 --dry-run   # まず、確認だけ
   bash okatsugi-install.sh --root /dev/sda5
   ```

5. 再起動すると、GRUB のメニューに、Okatsugi Linux と Windows が表示されます。Windows が表示されないときは、起動後に端末で `sudo update-grub` を実行してください。

</details>

**できないこと・注意**

- スワップ領域は作りません。必要な場合は、あとからスワップファイルを作ってください。
- LVM、RAID、暗号化（LUKS）には対応していません。パーティションの自動作成（ディスク全体を使う場合を除く）や、ディスクの縮小もしません。
- BIOS（従来）で起動している PC では、既存のパーティションを使う方式は使えません。ディスク全体を使う方式にしてください。
- Secure Boot が有効な PC には、Debian の署名済みの shim と GRUB を入れますが、**この組み合わせでの起動は未確認**です。起動しない場合は、PC の設定で Secure Boot を無効にしてください。

### インストーラーを含めた ISO イメージ（Calamares）

既定または `FULL=1`（配布用に追加する場合は `INCLUDE_INSTALLER=1`）で作成した ISO イメージでは、アプリメニューの「Okatsugi Linux をインストール」を使います。デスクトップにはアイコンを置いていません。起動中の Live 環境の内容（アプリを含む）をディスクへ書き込む方式です。

- 「ディスクを消去」を選ぶと、そのディスクの内容はすべて消えます。
- Windows が入っている実機にインストールする場合は、自己責任で、事前にバックアップを取ってください。

## 動作確認の状況

実機の USB メモリと Windows 上の VirtualBox で、以下を確認しています。確認した構成も併記します。

### 配布 ISO イメージ

ここで配布している ISO イメージです（インストーラー・ファームウェア・VSCodium の日本語化なし）。

- 分割した ISO イメージを `join-windows.bat` で結合し、実機の USB メモリから起動できること。
- VirtualBox での起動。
- 配布用の構成（VSCodium の日本語化なし、インストーラーなし）が反映されていること。

### 既定の ISO イメージ

自分で使うためにスクリプトを実行して作成した ISO イメージです（インストーラー・ファームウェア・VSCodium の日本語化あり）。

- VirtualBox での起動。
- 自動ログイン、日本語入力、下部のバーへのアプリの固定と機能名の表示。
- PhotoCraft・FilmCraft・SolidCraft・TextureCraft・MaterialCraft・WordCraft・GridCraft の起動。
- VSCodium の初回起動からの日本語表示。
- Podman の `hello`。
- Calamares による、VirtualBox の仮想ディスクへのインストールと、そのディスクからの起動。

### 未確認の内容

- **インストール用のスクリプト（`okatsugi-install.sh`）による、VirtualBox の仮想ディスクや実機のストレージへのインストール。** 開発環境では、仮想のディスクを使った模擬的な試験だけを行っています。実際の Debian からのファームウェアの取得、UEFI と Secure Boot、Windows との併用、インストール後の起動は、確認していません。
- 実機の内蔵ディスクへのインストール（Calamares を含む）。
- 日本語以外の言語（`LOCALE` の指定）。

## 困ったとき

### 起動に時間がかかる場合

手元の環境では、KIOXIA 製以外の USB メモリでは、起動できなかったり、非常に遅かったりしました。

- 別の USB ポート（USB 3.x）を試してください。
- 別の USB メモリも試してください。

### アプリの画面が表示されない場合

```bash
okatsugi-gfx software            # 描画方式を、ソフトウェア描画に切り替える
pkill -if craft ; pkill codium   # 起動中のアプリを終了する（そのあと、開き直す）
okatsugi-diag                    # 診断情報を保存する
```

### インストールが途中で止まった場合

インストール用のスクリプトの記録（`/var/log/okatsugi-install.log`）を確認してください。ネットワークの切断が原因の場合は、ネットワークに接続し直してから、同じコマンドを最初から実行し直します（選んだディスクやパーティションは、もう一度初期化されます）。

## セキュリティ上の注意

- Live 環境はパスワードが公開されており、自動ログインと画面ロック無効が設定されています。人のいる場所で放置しないでください。
- Live 環境の VSCodium は、認証情報を簡易な方式で保存します。
- 外部から取得する .deb は SHA256 を照合していますが、アプリ自体の安全性を保証するものではありません。
- メールなどの大切なアカウントを登録する前に、アプリの内容をよく確認してください。
- インストール用のスクリプトは、管理者権限で動き、ディスクを書き換えます。取得したスクリプトは、実行する前に、内容を確認してください。

## ライセンスと再配布

このリポジトリのスクリプトと文書は、[MIT](LICENSE-MIT) または [Apache-2.0](LICENSE-APACHE) のいずれか好きな方で利用できます。起動画面のムササビとメモ帳のアイコンは、このプロジェクト用に描いたもので、同じ条件で利用できます。

ISO イメージに含まれるソフトウェアは、それぞれのライセンスに従います。
対応するソースコードは、各 Release に添付しています

## 商標

Debian は Software in the Public Interest, Inc. の登録商標です。Debian の名前やロゴは、製品名やロゴの一部には使えません。本プロジェクトは、Debian、ArtCraft、UCSLabs、Tangency Labs の承認や支援を受けたものではありません。各製品名は、各権利者に帰属します。
