# Okatsugi Linux

Okatsugi Linux（オカツギ・リナックス）は、Debian 13 を土台にしたデスクトップ Linux です。日本語入力と、創作・オフィス・開発・コンテナ用途に配慮しています。USB メモリから起動でき、同梱アプリはネットワークなしでも起動できる構成です。

<p align="center">
  <img src="./screenshot1.png" width="48%" alt="デスクトップと創作アプリの画面" />
  <img src="./screenshot2.png" width="48%" alt="メニューとオフィスアプリの画面" />
</p>

VirtualBox での ISO イメージによる起動と、Rufus で書き込んだ USB メモリによる実機での起動を確認しています。

## 目次

- [クイックダウンロード（Windows 用）](#クイックダウンロードwindows-用)
- [ISO イメージのビルド](#iso-イメージのビルド)
- [ストレージへのインストール](#ストレージへのインストール)
- [ご利用上の注意](#ご利用上の注意)
- [主な内容](#主な内容)
- [起動する](#起動する)
- [使い方](#使い方)
- [ビルド方法](#ビルド方法)
- [仮想マシン内のストレージへのインストール](#仮想マシン内のストレージへのインストール)
- [動作確認の状況](#動作確認の状況)
- [困ったとき](#困ったとき)
- [セキュリティ上の注意](#セキュリティ上の注意)
- [ライセンスと再配布](#ライセンスと再配布)
- [商標](#商標)

## クイックダウンロード（Windows 用）

以下の **4 ファイル**を Windows の同じフォルダにダウンロードし、`join-windows.bat` をダブルクリックして 1 つの ISO イメージに結合します。

| ファイル種別 | ダウンロードリンク | 備考 |
| :--- | :--- | :--- |
| 結合用バッチ | [join-windows.bat](https://github.com/okatsugi/okatsugi-linux/releases/download/v20261210/join-windows.bat) | 最初に実行して ISO イメージを結合します |
| ISO 分割 1 | [okatsugi-linux-20261210-amd64.iso.part00](https://github.com/okatsugi/okatsugi-linux/releases/download/v20261210/okatsugi-linux-20261210-amd64.iso.part00) | 分割ファイル本体 |
| ISO 分割 2 | [okatsugi-linux-20261210-amd64.iso.part01](https://github.com/okatsugi/okatsugi-linux/releases/download/v20261210/okatsugi-linux-20261210-amd64.iso.part01) | 分割ファイル本体 |
| チェックサム | [okatsugi-linux-20261210-amd64.iso.sha256](https://github.com/okatsugi/okatsugi-linux/releases/download/v20261210/okatsugi-linux-20261210-amd64.iso.sha256) | 結合時の破損確認用 |

その他のバージョンや最新リリースは、[Releases ページ](https://github.com/okatsugi/okatsugi-linux/releases/latest)から確認できます。

## ISO イメージのビルド

Windows の WSL2 上で実行できる拡張用スクリプト（[build-okatsugi.sh](https://github.com/okatsugi/okatsugi-linux/blob/main/build-okatsugi.sh)）も用意しています。

> 拡張用スクリプトでは、ディスクへのインストーラー（Calamares）、非フリーのファームウェア（Wi-Fi など）、VSCodium の表示言語パックの追加などを行います。

## ストレージへのインストール

Live 起動中に実行すると、ストレージにインストールできるスクリプト（[okatsugi-install.sh](https://github.com/okatsugi/okatsugi-linux/blob/main/okatsugi-install.sh)）も用意しています。

## ご利用上の注意

> **Okatsugi Linux、そのビルドスクリプト、同梱アプリの利用は、すべて自己責任です。同梱アプリは、開発元においても「開発中」から「早期アルファ版」の段階にあり、正式版（安定版）には達していません。**
>
> - 不具合により、データが壊れたり失われたりする可能性があります。
> - 大切なデータは、使う前に必ず別の場所へバックアップしてください。
> - 大事なファイルの唯一の保存先にしないでください。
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
| 任意（構成によって異なる） | ディスクへのインストーラー（Calamares）、非フリーのファームウェア（Wi-Fi、GPU など）、VSCodium の表示言語パック |

スクリプトによるビルドには、現在、暫定的に **3 つの区分**（既定・`DISTRIBUTOR=1`・`FULL=1`）があります。上の「任意」の項目が含まれるかどうかは、区分によって決まります（[構成の区分](#構成の区分)）。

## 起動する

### USB メモリ

分割された ISO イメージをダウンロードし、すべてのファイルを同じフォルダに置いて `join-windows.bat` を実行すると、ISO イメージが結合されます。表示される 2 つの SHA256 が一致することを確認してください。

[Rufus](https://rufus.ie/) で ISO イメージを選び、「スタート」を押します。方式を聞かれた場合は DD イメージモードを選び、聞かれない場合は既定のままで進めます。**USB メモリの中身は消えます。**

### VirtualBox

仮想マシンの光学ドライブに ISO イメージを指定して起動します。起動時に ISO イメージを選び直す画面が表示された場合は、ISO イメージを指定して再試行します。

- VirtualBox で ISO イメージから起動する場合は、「ディスプレイの設定」で解像度を調整すると快適に操作できます。


## 使い方

- 起動メニューは 5 秒後に自動で Live へ進みます。
- Live 起動時は自動ログインします。ユーザー名とパスワードはどちらも `okatsugi` です。
- 下部のバーのアイコンにマウスカーソルを合わせると、「写真編集 (PhotoCraft)」のように機能名が表示されます。
- 初回起動時やアプリの初回起動時は、USB メモリの速度によって時間がかかることがあります。
- 日本語入力は半角／全角キー、または Ctrl+Space で切り替えます。
- Live 環境で保存したファイルや設定は、再起動すると消えます。

### Podman

Podman と、一般ユーザーで使うための部品（uidmap、passt、slirp4netns、fuse-overlayfs）を入れています。

```bash
podman run hello
```

## ビルド方法

必要なものは、x86_64 の PC、WSL2 の Ubuntu 24.04 以降、30GB 以上の空き容量（ソースも集める区分では 50GB 以上）、インターネット接続です。

以下は、既定の区分でスクリプトを実行し、ISO イメージをビルドする例です。可能であれば、パスワードを求められないように設定しておくとスムーズです。

```powershell
wsl -d Ubuntu bash ./build-okatsugi.sh
```

ISO イメージは、Windows の `ダウンロード\okatsugi` に作成されます。

### 構成の区分

| 項目 | 既定（自分で使う） | `DISTRIBUTOR=1`（配布用） | `FULL=1`（全部入り） |
| :--- | :--- | :--- | :--- |
| 使う人 | スクリプトを実行して自分で使う | ISO イメージを公開・配布する人 | 全機能を試したい人 |
| ディスクへのインストーラー | あり | **なし** | あり |
| 非フリーのファームウェア（Wi-Fi など） | あり | **なし** | あり |
| VSCodium の日本語化（表示言語パック） | あり | **なし** | あり |
| LibreOffice | なし | なし | あり |
| 対応するソースの収集 | **なし** | あり | あり |
| ISO イメージの分割（GitHub Releases 用） | なし | あり | あり |
| 必要な空き容量 | 30GB 以上 | 50GB 以上 | 50GB 以上 |

```powershell
wsl -d Ubuntu bash ./build-okatsugi.sh                      # 既定
wsl -d Ubuntu env DISTRIBUTOR=1 bash ./build-okatsugi.sh    # 配布用（ここで配布されている内容と同じ ISO イメージ用）
wsl -d Ubuntu env FULL=1 bash ./build-okatsugi.sh           # 全部入り
```

個別に指定した項目は、区分の既定値より優先されます（例：`DISTRIBUTOR=1 INCLUDE_INSTALLER=1`）。`DISTRIBUTOR=1` と `FULL=1` は同時に指定できません。

**配布用の ISO イメージでは、実機の Wi-Fi や一部の GPU が動かないことがあります**（非フリーのファームウェアがないため）。仮想マシン（VirtualBox など）では影響しません。実機で使う ISO イメージは、既定（または `FULL=1`）で自分用に作成してください。

### 指定（上級者向け）

`wsl -d Ubuntu env 名前=値 bash ./build-okatsugi.sh` の形式で指定します。

| 名前 | 既定 | 内容 |
| :--- | :--- | :--- |
| `LOCALE` / `TIMEZONE` / `KEYBOARD` | 自動 | 言語、タイムゾーン、キーボード配列 |
| `INCLUDE_CRAFT` | 1 | Craft シリーズ |
| `CRAFT_APPS` | 一式 | 収録するアプリ名（空白区切り） |
| `INCLUDE_MAILCRAFT` / `INCLUDE_SOLIDCRAFT` | 1 | 外部プロジェクト |
| `DISTRIBUTOR` | 0 | 1 にすると配布用の区分になります（[構成の区分](#構成の区分)）。個別の指定が優先されます |
| `FULL` | 0 | 1 にすると全部入りの区分になります。`DISTRIBUTOR` とは同時に指定できません |
| `INCLUDE_INSTALLER` | 1（`DISTRIBUTOR`: 0） | ディスクへのインストーラー |
| `INCLUDE_FIRMWARE` | 1（`DISTRIBUTOR`: 0） | Wi-Fi、GPU などの非フリーファームウェア |
| `INCLUDE_CODIUM_L10N` | 1（`DISTRIBUTOR`: 0） | VSCodium の表示言語パック |
| `INCLUDE_LIBREOFFICE` | 0（`FULL`: 1） | LibreOffice |
| `INCLUDE_VSCODIUM` | 1 | VSCodium |
| `INCLUDE_VIRT` | 1 | virt-manager |
| `AUTOLOGIN` | 1 | Live 起動時の自動ログイン |
| `RTC_LOCAL` | 1 | PC の時計を地域の時刻として扱う（Windows 併用向け） |
| `GFX_MODE` | compat | 描画方式（compat / software / native） |
| `GITHUB_SPLIT` | 0（`DISTRIBUTOR`・`FULL`: 1） | 2GiB 以上の ISO イメージを GitHub 用に分割 |
| `INCLUDE_SOURCE` | 0（`DISTRIBUTOR`・`FULL`: 1） | ISO イメージに対応する Debian のソースも集める（ISO イメージを公開するのに必要） |
| `BOOT_TIMEOUT` | 60 | 起動時に 1 つの処理が待つ最大秒数（0 にすると systemd の既定値である 90 秒。[詳しくは](#起動に時間がかかる場合)） |
| `SOURCE_ONLY` | 0 | ISO イメージは作り直さず、ソースの収集だけをやり直します（`VERSION` は ISO イメージと同じ値。ファームウェアとインストーラーの有無は、ISO イメージを作成したときの記録に合わせます） |

ビルドの最後に「確認が必要な項目があります」と表示された場合は、出力フォルダの `.warnings.txt`、`.bootmenu.txt`、`.build.log` を確認してください。

## 仮想マシン内のストレージへのインストール

**配布用 ISO イメージには、インストーラーが含まれていません**（Live として使います）。インストーラーを含めた ISO イメージは、既定または `FULL=1`（配布用に追加する場合は `INCLUDE_INSTALLER=1`）で作成します。インストーラーを含めた場合は、アプリメニューの「Okatsugi Linux をインストール」を使います。デスクトップにはアイコンを置いていません。起動中の Live 環境の内容（アプリを含む）をディスクへ書き込む方式です。

- 「ディスクを消去」を選ぶと、そのディスクの内容はすべて消えます。
- Windows が入っている実機にインストールする場合は、自己責任で、事前にバックアップを取ってください。

## 動作確認の状況

実機の USB メモリと Windows 上の VirtualBox で、以下を確認しています。確認した構成も併記します。

### 配布 ISO イメージ

ここで配布している ISO イメージです（インストーラー・ファームウェア・VSCodium の日本語化なし）。

- 分割した ISO イメージを `join-windows.bat` で結合し、実機の USB メモリから起動できること。
- VirtualBox での起動確認。
- 既定のオプション（VSCodium の日本語化なし、インストーラーなし）が反映されていること。

### 既定の ISO イメージ

自分で使うためにスクリプトを実行して作成した ISO イメージです（インストーラー・ファームウェア・VSCodium の日本語化あり）。

- VirtualBox での起動確認。
- 自動ログイン、日本語入力、下部のバーへのアプリの固定と機能名の表示。
- PhotoCraft・FilmCraft・SolidCraft・TextureCraft・MaterialCraft・WordCraft・GridCraft の起動。
- VSCodium の初回起動からの日本語表示。
- Podman の `hello`。
- VirtualBox の仮想ディスクへのインストールと、そのディスクからの起動。

### 未確認の内容

- 実機自体のディスクへのインストール。
- 日本語以外の言語（`LOCALE` の指定）。

## 困ったとき

### 起動に時間がかかる場合

手元の環境では、KIOXIA 以外の USB メモリでは起動できなかったり、起動が非常に遅かったりしました。

- 別の USB ポート（USB 3.x）を試してください。
- 別の USB メモリも試してください。

### アプリの画面が表示されない場合

```bash
okatsugi-gfx software
pkill -if craft ; pkill codium
okatsugi-diag
```

## セキュリティ上の注意

- Live 環境はパスワードが公開されており、自動ログインと画面ロック無効が設定されています。人のいる場所で放置しないでください。
- Live 環境の VSCodium は、認証情報を簡易な方式で保存します。
- 外部から取得する .deb は SHA256 を照合していますが、アプリ自体の安全性を保証するものではありません。
- メールなどの大切なアカウントを登録する前に、アプリの内容をよく確認してください。

## ライセンスと再配布

このリポジトリのスクリプトと文書は、[MIT](LICENSE-MIT) または [Apache-2.0](LICENSE-APACHE) のいずれか好きな方で利用できます。起動画面のムササビとメモ帳のアイコンはこのプロジェクト用に描いたもので、同じ条件で利用できます。

ISO イメージに含まれるソフトウェアは、それぞれのライセンスに従います。

## 商標

Debian は Software in the Public Interest, Inc. の登録商標です。Debian の名前やロゴは、製品名やロゴの一部には使えません。本プロジェクトは Debian、ArtCraft、UCSLabs、Tangency Labs の承認や支援を受けたものではありません。各製品名は各権利者に帰属します。
