# Okatsugi Linux

Okatsugi Linux（オカツギ・リナックス）は、Debian 13 を土台にした（Debian-based）、日本語入力と創作・オフィス・開発・コンテナ用途に配慮したデスクトップ Linux です。USB メモリから起動でき、同梱アプリはネットワークがなくても起動できる構成です。

<p align="center">
  <img src="./screenshot1.png" width="48%" alt="デスクトップと創作アプリの画面" />
  <img src="./screenshot2.png" width="48%" alt="メニューとオフィスアプリの画面" />
</p>

- VirtualBox での ISOイメージ による起動と、Rufus で書き込んだ USB メモリによる実機での起動を確認しております。
> - （VirtualBox での ISOイメージ による起動時は「ディスプレイの設定」で解像度を調整すると快適になります）

## 🚀 クイックダウンロード（Windows 用）

以下の **4ファイル** を Windows の**同じフォルダ**にダウンロードし、`join-windows.bat` をダブルクリックして 1 つの ISO イメージに結合します。

| ファイル種別 | ダウンロードリンク | 備考 |
| :--- | :--- | :--- |
| **結合用バッチ** | [join-windows.bat](https://github.com/okatsugi/okatsugi-linux/releases/download/v20261210/join-windows.bat)| 最初に実行して ISO を結合します |
| **ISO 分割 1** | [okatsugi-linux-20261210-amd64.iso.part00](https://github.com/okatsugi/okatsugi-linux/releases/download/v20261210/okatsugi-linux-20261210-amd64.iso.part00)| 分割ファイル本体 |
| **ISO 分割 2** | [okatsugi-linux-20261210-amd64.iso.part01](https://github.com/okatsugi/okatsugi-linux/releases/download/v20261210/okatsugi-linux-20261210-amd64.iso.part01) | 分割ファイル本体 |
| **チェックサム** | [okatsugi-linux-20261210-amd64.iso.sha256](https://github.com/okatsugi/okatsugi-linux/releases/download/v20261210/okatsugi-linux-20261210-amd64.iso.sha256) | 結合時の破損確認用 |

> **📦 その他のバージョン・最新リリース:** [Releases ページ（最新版）](https://github.com/okatsugi/okatsugi-linux/releases/latest)

---

> 気に入ったら、Live 起動内で実行するとストレージにインストール可能なスクリプト（[okatsugi-install.sh](https://github.com/okatsugi/okatsugi-linux/blob/main/okatsugi-install.sh)）も用意しています。

---

> **🛠 自分で ISO イメージをビルドする場合:** Windows の WSL2 上で実行できる拡張用スクリプト（[build-okatsugi.sh](https://github.com/okatsugi/okatsugi-linux/blob/main/build-okatsugi.sh)）も用意しています。

> - 拡張用スクリプトでは、ディスクへのインストーラー（Calamares）、非フリーのファームウェア（Wi-Fi等）、VSCodium の表示言語パックの追加等を行っています。

## ⚠ ご利用は自己責任でお願いします

> **Okatsugi Linux、そのビルドスクリプト、同梱アプリ（アプリ開発元としても「開発中」から「早期アルファ版」の段階であり、正式版（安定版）にはまだ達していません）の利用は、すべて自己責任です。**
>
> - **不具合により、データが壊れたり、失われたりする可能性があります。**
> - **大切なデータは、使う前に必ず別の場所へバックアップしてください。**
> - **大事なファイルの唯一の保存先にしないでください。**
> - **USB メモリへの書き込みやパソコンへのインストールは、対象の中身を消すことがあります。書き込み先をよく確認してください。**
>
> - **無保証です。利用によって生じた損害について、制作者は責任を負いません。**

## 主な内容

| 分類 | 内容 |
|---|---|
| デスクトップ | Cinnamon、Nemo、L3afpad（メモ帳）。下部のバーに主なアプリを固定 |
| 言語・入力 | ビルドした環境の言語に合わせる（日本語は fcitx5 + Mozc、Noto CJK フォント） |
| ブラウザ | Chromium |
| 創作・オフィス | Craft シリーズ（配布版があるもの。※一部未同梱：Craft Anything 等） |
| 外部プロジェクト | MailCraft（UCSLabs）、SolidCraft（Tangency Labs）。ArtCraft とは別チームです |
| 開発 | VSCodium、Git |
| コンテナ・仮想化 | Podman、podman-compose、virt-manager |
| 任意（構成の区分で変わる） | ディスクへのインストーラー（Calamares）、非フリーのファームウェア（Wi-Fi、GPU など）、VSCodium の表示言語パック |

スクリプトのビルドには暫定で **3 つの区分**（既定・`DISTRIBUTOR=1`・`FULL=1`）があり、上の「任意」の項目が入るかどうかは区分で決まります（[構成の区分](#構成の区分)）。

## 起動する

### USB メモリ

分割された ISOイメージ をダウンロードし、すべてのファイルを同じフォルダに置き、`join-windows.bat` を実行して結合します。表示される 2 つの SHA256 が一致することを確認してください。

[Rufus](https://rufus.ie/) で ISOイメージ を選び「スタート」を押します。方式を聞かれたら DD イメージモード、聞かれなければ既定のままで進めます。**USB メモリの中身は消えます。**

### VirtualBox

仮想マシンの光学ドライブに ISOイメージ を指定して起動します。起動時に ISOイメージ を選び直す画面が出た場合は、ISOイメージ を指定して再試行します。

## 使い方

- 起動メニューは 5 秒で自動的に Live へ進みます。
- Live 起動は自動ログインします。ユーザー名とパスワードはどちらも `okatsugi` です。
- 下部のバーのアイコンにマウスを載せると、「写真編集 (PhotoCraft)」のように機能名が表示されます。
- 初回起動やアプリの初回起動は、USB メモリの速度によって時間がかかります。
- 日本語入力は半角／全角キー、または Ctrl+Space で切り替えます。
- Live で保存したファイルや設定は、再起動すると消えます。

### Podman

Podman と、一般ユーザーで使うための部品（uidmap、passt、slirp4netns、fuse-overlayfs）を入れています。

```bash
podman run hello
```

## ビルド方法

必要なもの: x86_64 の PC、WSL2 の Ubuntu 24.04 以降、30GB 以上の空き容量（ソースも集める区分では 50GB 以上）、インターネット接続。

- 下記は「規定」でのスクリプト実行で ISO をビルドする例です。（※可能ならパスワードを確認されない様にしておくと良いです）

```powershell
wsl -d Ubuntu bash ./build-okatsugi.sh
```

ISOイメージ は Windows の「ダウンロード\okatsugi」にできます。

### 構成の区分

| | **既定**（自分で使う） | **`DISTRIBUTOR=1`**（配布用） | **`FULL=1`**（全部入り） |
|---|---|---|---|
| 使う人 | スクリプトを実行して、自分で使う | ISOイメージ を公開・配布する人 | 全機能を試したい人 |
| ディスクへのインストーラー | あり | **なし** | あり |
| 非フリーのファームウェア（Wi-Fi など） | あり | **なし** | あり |
| VSCodium の日本語化（表示言語パック） | あり | **なし** | あり |
| LibreOffice | なし | なし | あり |
| 対応するソースの収集 | **なし** | あり | あり |
| ISOイメージ の分割（GitHub Releases 用） | なし | あり | あり |
| 必要な空き容量 | 30GB 以上 | 50GB 以上 | 50GB 以上 |

```powershell
wsl -d Ubuntu bash ./build-okatsugi.sh                      # 既定
wsl -d Ubuntu env DISTRIBUTOR=1 bash ./build-okatsugi.sh    # 配布用（※ここで配布されている内容と同じ内容の ISOイメージ 用です）
wsl -d Ubuntu env FULL=1 bash ./build-okatsugi.sh           # 全部入り
```

- 個別に指定した項目は、区分の既定より優先されます（例: `DISTRIBUTOR=1 INCLUDE_INSTALLER=1`）。`DISTRIBUTOR=1` と `FULL=1` は同時に指定できません。
- **配布用の ISOイメージ は、実機の Wi-Fi や一部の GPU が動かないことがあります**（非フリーのファームウェアがないため）。仮想マシン（VirtualBox など）では影響しません。実機で使う ISOイメージ は、既定（または `FULL=1`）で自分用に作ってください。

### 指定（※以降は上級者向けです）

`wsl -d Ubuntu env 名前=値 bash ./build-okatsugi.sh` の形で指定します。

| 名前 | 既定 | 内容 |
|---|---|---|
| `LOCALE` / `TIMEZONE` / `KEYBOARD` | 自動 | 言語、タイムゾーン、キーボード配列 |
| `INCLUDE_CRAFT` | 1 | Craft シリーズ |
| `CRAFT_APPS` | 一式 | 入れるアプリ名（空白区切り） |
| `INCLUDE_MAILCRAFT` / `INCLUDE_SOLIDCRAFT` | 1 | 外部プロジェクト |
| `DISTRIBUTOR` | 0 | 1 にすると配布用の区分（[構成の区分](#構成の区分)）。個別の指定が優先 |
| `FULL` | 0 | 1 にすると全部入りの区分。`DISTRIBUTOR` とは同時に指定できない |
| `INCLUDE_INSTALLER` | 1（`DISTRIBUTOR`: 0） | ディスクへのインストーラー |
| `INCLUDE_FIRMWARE` | 1（`DISTRIBUTOR`: 0） | Wi-Fi、GPU などの非フリーファームウェア |
| `INCLUDE_CODIUM_L10N` | 1（`DISTRIBUTOR`: 0） | VSCodium の表示言語パック |
| `INCLUDE_LIBREOFFICE` | 0（`FULL`: 1） | LibreOffice |
| `INCLUDE_VSCODIUM` | 1 | VSCodium |
| `INCLUDE_VIRT` | 1 | virt-manager |
| `AUTOLOGIN` | 1 | Live 起動時の自動ログイン |
| `RTC_LOCAL` | 1 | PC の時計を地域の時刻として扱う（Windows 併用向け） |
| `GFX_MODE` | compat | 描画方式（compat / software / native） |
| `GITHUB_SPLIT` | 0（`DISTRIBUTOR`・`FULL`: 1） | 2GiB 以上の ISOイメージ を GitHub 用に分割 |
| `INCLUDE_SOURCE` | 0（`DISTRIBUTOR`・`FULL`: 1） | ISOイメージ に対応する Debian のソースも集める（ISOイメージ を公開するのに必要。[詳しくは](#iso-を公開する)） |
| `BOOT_TIMEOUT` | 60 | 起動時に 1 つの処理が待つ最大の秒数（0 で systemd の既定の 90 秒。[詳しくは](#起動に時間がかかる場合)） |
| `SOURCE_ONLY` | 0 | ISOイメージ は作り直さず、ソースの収集だけをやり直す（`VERSION` は ISOイメージ と同じ値。ファームウェアとインストーラーの有無は、ISOイメージ を作ったときの記録に合わせる） |

ビルドの最後に「確認が必要な項目があります」と出た場合は、出力フォルダの `.warnings.txt`、`.bootmenu.txt`、`.build.log` を確認してください。


## 仮想マシン内のストレージへのインストール

**配布ISOイメージ には、インストーラーは入っていません**（Live として使います）。インストーラーを入れた ISOイメージ は、既定または `FULL=1`（配布用に足す場合は `INCLUDE_INSTALLER=1`）で作ります。入れた場合は、アプリメニューの「Okatsugi Linux をインストール」を使います。デスクトップにはアイコンを置きません。起動中の Live の内容（アプリを含む）をディスクへ入れる方式です。

- 「ディスクを消去」を選ぶと、そのディスクの内容はすべて消えます。
- 自己責任で Windows がある実機のパソコンに入れる場合は、先にバックアップを取ってください。


## 動作確認の状況

実機の USB メモリと、Windows の VirtualBox で、次を確認しています。確認した構成を併記します。

**配布ISOイメージ（ここで配布されている ISOイメージ です）**（インストーラー・ファームウェア・VSCodium 日本語化なし）:

- 分割した ISOイメージ を `join-windows.bat` で結合し、それを使って **実機の USB メモリで起動できること**。
- VirtualBox での起動確認
- 既定のオプション（VSCodium 日本語化なし、インストーラーなし）が反映されていること

**既定（自分で使うために、スクリプトを自分で実行して作成）の ISOイメージ**（インストーラー・ファームウェア・VSCodium 日本語化あり）:

- VirtualBox での起動確認
- 自動ログイン、日本語入力、下部のバーへのアプリの固定と機能名の表示、PhotoCraft・FilmCraft・SolidCraft・TextureCraft・MaterialCraft・WordCraft・GridCraft の起動、VSCodium の初回起動からの日本語表示、Podman の `hello`、**VirtualBox の仮想ディスクへのインストールと、そのディスクからの起動**


**次の内容は確認していません。**

- 実機自体のディスクへのインストール
- 日本語以外の言語（`LOCALE` の指定）


## 困ったとき

### 起動に時間がかかる場合

手元では KIOXIA 以外の USB メモリでは、起動できなかったり、非常に起動が遅かったりしました。
- 別の USB ポート（USB 3.x）や、別の USB メモリも試してください。

### アプリの画面が出ない場合

```bash
okatsugi-gfx software
pkill -if craft ; pkill codium
okatsugi-diag
```

## セキュリティ上の注意

- Live 環境はパスワードが公開されていて、自動ログインと画面ロック無効の設定です。人のいる場所で放置しないでください。
- Live の VSCodium は認証情報を簡易な方式で保存します。
- 外部から取得する .deb は SHA256 を照合しますが、アプリ自体の安全性を保証するものではありません。
- メールなどの大切なアカウントを登録する前に、アプリの内容をよく確認してください。

## ライセンスと再配布

このリポジトリのスクリプトと文書は [MIT](LICENSE-MIT) または [Apache-2.0](LICENSE-APACHE) の好きな方で利用できます。起動画面のムササビとメモ帳のアイコンはこのプロジェクト用に描いたもので、同じ条件で利用できます。

ISOイメージ に含まれるソフトウェアは、それぞれのライセンスに従います。


## 商標

Debian は Software in the Public Interest, Inc. の登録商標です。Debian の名前やロゴは、製品名やロゴの一部には使えません。本プロジェクトは Debian、ArtCraft、UCSLabs、Tangency Labs の承認や支援を受けたものではありません。各製品名は各権利者に帰属します。
