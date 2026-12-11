Okatsugi Linux

Okatsugi Linux（オカツギ・リナックス）は、Debian 13 をベースにしたデスクトップ Linux です。

日本語入力を標準で利用でき、創作・オフィス・開発・コンテナなどの用途に配慮しています。USB メモリから起動でき、同梱アプリはネットワークに接続していない環境でも起動できる構成です。

<p align="center">
<img src="./screenshot1.png" width="48%" alt="デスクトップと創作アプリの画面" />
<img src="./screenshot2.png" width="48%" alt="メニューとオフィスアプリの画面" />
</p>

VirtualBox での ISO イメージからの起動を確認しています。
Rufus で作成した USB メモリから、実機で起動できることを確認しています。
[!NOTE]
VirtualBox で起動する場合は、「ディスプレイの設定」で解像度を調整すると快適に利用できます。
ダウンロード
Windows 用クイックダウンロード

以下の 4 ファイルを Windows の同じフォルダにダウンロードし、join-windows.bat をダブルクリックしてください。

分割された ISO イメージが結合され、1 つの ISO イメージが作成されます。

ファイル	ダウンロード	説明
結合用バッチ	join-windows.bat	ISO イメージの結合
ISO 分割ファイル 1	okatsugi-linux-20261210-amd64.iso.part00	ISO イメージ本体
ISO 分割ファイル 2	okatsugi-linux-20261210-amd64.iso.part01	ISO イメージ本体
SHA256 チェックサム	okatsugi-linux-20261210-amd64.iso.sha256	ファイルの破損確認
その他のバージョン・最新版: GitHub Releases
利用上の注意
[!CAUTION]
Okatsugi Linux、本プロジェクトのビルドスクリプト、および同梱アプリは、すべて自己責任でご利用ください。

本プロジェクトおよび同梱アプリは、開発中から早期アルファ版の段階にあり、正式版（安定版）ではありません。

不具合によってデータが破損・消失する可能性があります。
使用前に、大切なデータを必ず別の場所へバックアップしてください。
大切なファイルの唯一の保存先として使用しないでください。
USB メモリへの書き込みや PC へのインストールによって、対象ストレージのデータが消去される場合があります。書き込み先を十分に確認してください。
本ソフトウェアは無保証です。利用によって生じた損害について、制作者は責任を負いません。
主な機能・収録ソフトウェア
分類	内容
デスクトップ	Cinnamon、Nemo、L3afpad（メモ帳）
言語・日本語入力	fcitx5、Mozc、Noto CJK フォント
Web ブラウザー	Chromium
創作・オフィス	Craft シリーズ（配布版があるもの）
外部プロジェクト	MailCraft（UCSLabs）、SolidCraft（Tangency Labs）
開発	VSCodium、Git
コンテナ	Podman、podman-compose
仮想化	virt-manager
追加可能な機能	Calamares、非フリーのファームウェア、VSCodium 表示言語パック
補足
デスクトップ下部のバーに主なアプリを固定しています。
日本語環境では fcitx5 + Mozc による日本語入力を利用できます。
Craft シリーズは配布版があるものを収録しています。一部のアプリ（Craft Anything など）は含まれません。
MailCraft は UCSLabs、SolidCraft は Tangency Labs のプロジェクトです。ArtCraft とは別チームです。
追加可能な機能の収録状況は、ビルド構成によって異なります。

詳細は「構成の区分」を参照してください。

起動方法
USB メモリから起動する
上記の 4 ファイルをダウンロードします。
すべてのファイルを同じフォルダに配置します。
join-windows.bat を実行して ISO イメージを結合します。
表示される 2 つの SHA256 が一致することを確認します。
Rufus で ISO イメージを選択します。
「スタート」を押して USB メモリに書き込みます。

書き込み方式を確認された場合は「DD イメージモード」を選択してください。確認画面が表示されない場合は、既定の設定で進めてください。

[!WARNING]
USB メモリの内容はすべて消去されます。書き込み先を間違えないように注意してください。
VirtualBox から起動する
仮想マシンの光学ドライブに ISO イメージを指定します。
仮想マシンを起動します。
起動時に ISO イメージを選び直す画面が表示された場合は、ISO イメージを再指定して起動してください。
使い方
Live 環境
起動メニューは 5 秒で自動的に Live 環境へ進みます。
Live 環境では自動ログインします。
ユーザー名とパスワードは、どちらも okatsugi です。
下部のバーのアイコンにマウスを載せると、アプリの機能名が表示されます。
初回起動やアプリの初回起動には、USB メモリの速度によって時間がかかる場合があります。
日本語入力は半角／全角キー、または Ctrl + Space で切り替えます。
Live 環境で保存したファイルや設定は、再起動すると消えます。
Podman

Podman と、一般ユーザーでコンテナを利用するための関連パッケージを収録しています。

uidmap
passt
slirp4netns
fuse-overlayfs

動作確認には以下のコマンドを使用できます。

bash
podman run hello

ビルド方法
必要な環境
項目	要件
PC	x86_64
OS	WSL2
Linux ディストリビューション	Ubuntu 24.04 以降
ストレージ	30 GB 以上の空き容量
インターネット	必要

ソースコードも収集する構成では、50 GB 以上の空き容量が必要です。

基本的なビルド

以下は既定の構成で ISO イメージを作成する例です。

powershell
wsl -d Ubuntu bash ./build-okatsugi.sh


作成された ISO イメージは、Windows の「ダウンロード\okatsugi」フォルダに保存されます。

[!TIP]
可能であれば、ビルド時にパスワードを確認されない環境にしておくと便利です。
構成の区分

ビルドスクリプトには、用途に応じた 3 つの構成があります。

項目	既定	DISTRIBUTOR=1	FULL=1
用途	自分で使う	ISO イメージを配布する	全機能を試す
ディスクへのインストーラー	あり	なし	あり
非フリーのファームウェア	あり	なし	あり
VSCodium 日本語化	あり	なし	あり
LibreOffice	なし	なし	あり
対応ソースの収集	なし	あり	あり
ISO イメージの分割	なし	あり	あり
必要な空き容量	30 GB 以上	50 GB 以上	50 GB 以上
既定（自分で使う）

自分の PC で利用するための標準構成です。

DISTRIBUTOR=1（配布用）

GitHub Releases などで ISO イメージを公開・配布するための構成です。

配布用 ISO イメージには、ディスクへのインストーラーや非フリーのファームウェアなどは含まれません。

FULL=1（全部入り）

すべての機能を試すための構成です。LibreOffice も追加されます。

構成別の実行コマンド
powershell
# 既定
wsl -d Ubuntu bash ./build-okatsugi.sh

# 配布用
wsl -d Ubuntu env DISTRIBUTOR=1 bash ./build-okatsugi.sh

# 全部入り
wsl -d Ubuntu env FULL=1 bash ./build-okatsugi.sh

[!WARNING]
DISTRIBUTOR=1 と FULL=1 は同時に指定できません。

配布用 ISO イメージには非フリーのファームウェアが含まれないため、実機の Wi-Fi や一部の GPU が動作しない場合があります。

実機で利用する場合は、既定または FULL=1 の構成で自分用の ISO イメージを作成してください。VirtualBox などの仮想マシンでは、この制限の影響はありません。

個別に指定した項目は、構成の既定値より優先されます。

例えば、配布用構成にインストーラーを追加する場合は、次のように指定します。

powershell
wsl -d Ubuntu env DISTRIBUTOR=1 INCLUDE_INSTALLER=1 bash ./build-okatsugi.sh

ビルドオプション

以下は上級者向けの設定です。

基本的な指定方法は次のとおりです。

powershell
wsl -d Ubuntu env 名前=値 bash ./build-okatsugi.sh

言語・アプリ関連
環境変数	既定値	内容
LOCALE	自動	言語設定
TIMEZONE	自動	タイムゾーン
KEYBOARD	自動	キーボード配列
INCLUDE_CRAFT	1	Craft シリーズの収録
CRAFT_APPS	一式	収録するアプリ名（空白区切り）
INCLUDE_MAILCRAFT	1	MailCraft の収録
INCLUDE_SOLIDCRAFT	1	SolidCraft の収録
INCLUDE_VSCODIUM	1	VSCodium の収録
INCLUDE_VIRT	1	virt-manager の収録
INCLUDE_LIBREOFFICE	0（FULL=1: 1）	LibreOffice の収録
システム関連
環境変数	既定値	内容
DISTRIBUTOR	0	1 で配布用構成
FULL	0	1 で全部入り構成
INCLUDE_INSTALLER	1（配布用: 0）	Calamares の収録
INCLUDE_FIRMWARE	1（配布用: 0）	非フリーのファームウェア
INCLUDE_CODIUM_L10N	1（配布用: 0）	VSCodium の表示言語パック
AUTOLOGIN	1	Live 環境の自動ログイン
RTC_LOCAL	1	PC の時計を地域時刻として扱う設定（Windows 併用向け）
GFX_MODE	compat	描画方式（compat / software / native）
ISO イメージ・ソース関連
環境変数	既定値	内容
GITHUB_SPLIT	0（配布用・全部入り: 1）	2 GiB 以上の ISO イメージを GitHub 用に分割
INCLUDE_SOURCE	0（配布用・全部入り: 1）	ISO イメージに対応する Debian ソースの収集
SOURCE_ONLY	0	ISO イメージを作り直さず、ソース収集だけを再実行
BOOT_TIMEOUT	60	起動時に各処理が待機する最大秒数
SOURCE_ONLY の補足

SOURCE_ONLY=1 を指定すると、ISO イメージを再作成せずにソース収集だけをやり直します。

VERSION は ISO イメージ作成時と同じ値にしてください。
ファームウェアとインストーラーの有無は、ISO イメージ作成時の記録に合わせてください。
BOOT_TIMEOUT の補足

BOOT_TIMEOUT=0 にすると、systemd の既定値である 90 秒になります。

ISO イメージを公開する場合のソース収集については「ISO イメージを公開する」を参照してください。

ISO イメージを公開する

ISO イメージを公開・配布する場合は、対応するソースコードも収集してください。

配布用構成では、次の設定が有効になります。

INCLUDE_SOURCE=1
GITHUB_SPLIT=1

必要に応じて SOURCE_ONLY=1 を使用することで、ISO イメージを作り直さずにソース収集を再実行できます。

ディスクへのインストール
インストーラーについて

配布用 ISO イメージには、ディスクへのインストーラーは含まれていません。

インストーラーを使用する場合は、次のいずれかの構成で ISO イメージを作成してください。

既定の構成
FULL=1
配布用構成に INCLUDE_INSTALLER=1 を追加

インストーラーを収録した場合は、アプリケーションメニューの「Okatsugi Linux をインストール」から起動できます。

デスクトップにはインストーラーのアイコンを配置していません。

インストール方式

起動中の Live 環境を、アプリを含めてディスクにインストールする方式です。

[!WARNING]
「ディスクを消去」を選択すると、対象ディスクの内容はすべて消去されます。
Windows がインストールされている実機に導入する場合は、事前に必ずバックアップを取ってください。
実機へのインストールは未確認です。自己責任で実施してください。
動作確認状況

実機の USB メモリと Windows 上の VirtualBox で動作を確認しています。

配布用 ISO イメージ

現在 GitHub Releases で配布している構成です。

収録されない機能：

ディスクへのインストーラー
非フリーのファームウェア
VSCodium の日本語表示言語パック

確認済みの内容：

分割 ISO イメージの結合
実機の USB メモリからの起動
VirtualBox での起動
配布用構成のオプションが反映されていること
既定の ISO イメージ

自分でビルドした、インストーラー・ファームウェア・VSCodium 日本語化を含む構成です。

確認済みの内容：

VirtualBox での起動
自動ログイン
日本語入力
下部バーへのアプリ固定と機能名の表示
以下のアプリの起動
PhotoCraft
FilmCraft
SolidCraft
TextureCraft
MaterialCraft
WordCraft
GridCraft
VSCodium の初回起動時からの日本語表示
Podman の hello コマンド
VirtualBox の仮想ディスクへのインストール
インストールしたディスクからの起動
未確認の内容
実機 PC のディスクへのインストール
日本語以外の言語（LOCALE を指定した場合）
トラブルシューティング
起動に時間がかかる・起動できない

手元の環境では、KIOXIA 以外の USB メモリで起動できなかったり、起動が非常に遅くなったりするケースがありました。

以下を試してください。

USB 3.x 対応の別の USB ポートを使用する。
別の USB メモリを使用する。
アプリの画面が表示されない

以下のコマンドを実行してください。

bash
okatsugi-gfx software
pkill -if craft ; pkill codium
okatsugi-diag

セキュリティ上の注意

Live 環境は動作確認や試用を目的とした構成です。

パスワードが公開されており、自動ログインと画面ロック無効の設定になっています。人のいる場所で放置しないでください。
Live 環境の VSCodium は、認証情報を簡易な方式で保存します。
外部から取得する .deb ファイルは SHA256 を照合していますが、アプリ自体の安全性を保証するものではありません。
メールなどの大切なアカウントを登録する前に、アプリの内容や安全性を十分に確認してください。
インストール・ビルド用スクリプト
Live 環境からインストールする

Live 環境からストレージにインストールするためのスクリプトも用意しています。

okatsugi-install.sh

自分で ISO イメージをビルドする

Windows の WSL2 上で実行できるビルドスクリプトです。

build-okatsugi.sh

このスクリプトでは、次の機能などを追加しています。

ディスクへのインストーラー（Calamares）
非フリーのファームウェア（Wi-Fi など）
VSCodium の表示言語パック
ライセンスと再配布

本リポジトリのスクリプトおよび文書は、以下のいずれかのライセンスで利用できます。

MIT License
Apache License 2.0

起動画面のムササビとメモ帳のアイコンは、本プロジェクト用に制作したもので、同じ条件で利用できます。

ISO イメージに含まれるソフトウェアは、それぞれのライセンスに従います。

商標

Debian は Software in the Public Interest, Inc. の登録商標です。

Debian の名称やロゴは、製品名やロゴの一部として使用できません。

本プロジェクトは Debian、ArtCraft、UCSLabs、Tangency Labs の承認や支援を受けたものではありません。

各製品名および商標は、それぞれの権利者に帰属します。
