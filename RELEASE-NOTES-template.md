# Okatsugi Linux @VERSION@

## ご利用は自己責任でお願いします

不具合により、データが壊れたり失われたりする可能性があります。大切なデータは必ずバックアップし、USB メモリへの書き込みやインストールの前に、書き込み先をよく確認してください。無保証です。まず VirtualBox などの仮想マシンで試すことをお勧めします。

## ファイル

ISO（容量が大きいため分割しています）

- `okatsugi-linux-@VERSION@-amd64.iso.part00`、`.part01` … : 分割した ISO です。
- `join-windows.bat`: 同じフォルダに全部を置いて実行すると結合します。結合後の SHA256 は次のとおりです。

  `@ISO_SHA256@`

ソースコード（Debian のパッケージに対応するもの）

- `okatsugi-linux-@VERSION@-source-NN.tar` ほか: 下の「ソースコードの提供」を参照してください。
- `okatsugi-linux-@VERSION@-source-manifest.txt`: 収録したソースの一覧（名前・版・SHA256・収録先）です。
- `okatsugi-linux-@VERSION@-build-scripts.tar.gz`: この ISO を作ったスクリプトと設定です。
- `okatsugi-linux-@VERSION@-THIRD-PARTY-LICENSES.txt`: 第三者のソフトウェア（Craft シリーズ、MailCraft、SolidCraft、VSCodium）のライセンス文書をまとめたものです（ISO の `/usr/share/doc/okatsugi-linux/` にも入っています）。
- `okatsugi-linux-@VERSION@-source.sha256`: 上記の SHA256 です（`sha256sum -c` で確認できます）。

## 含まれるソフトウェア

Debian 13（main）、Cinnamon、Chromium、Craft シリーズ（storytold）、MailCraft（UCSLabs）、SolidCraft（Tangency Labs）、VSCodium、Podman ほか。それぞれのライセンスに従います。

<!-- この ISO の構成に合わせて、次の 2 つのうち 1 つを残してください -->
構成: 配布用（`DISTRIBUTOR=1`）。インストーラー、非フリーのファームウェア、VSCodium の表示言語パックは含みません。実機の Wi-Fi や一部の GPU は動かないことがあります。

構成: 全部入り（`FULL=1`）。インストーラー（Calamares）、非フリーのファームウェア、VSCodium の表示言語パック、LibreOffice を含みます。詳しくは [THIRD-PARTY.md](THIRD-PARTY.md) をご覧ください。

## ソースコードの提供

この ISO に含まれる Debian のパッケージ（GPL などのソフトウェアを含みます）の対応するソースコードを、この Release に添えています（上の「ソースコード」のファイル）。この ISO をこの Release に置いている間は、ソースのファイルも削除しません（置くのをやめたあとも、少なくとも 3 年間は提供できる状態を保つ方針です）。

- 使い方: `tar -xf okatsugi-linux-@VERSION@-source-01.tar` で展開し、`dpkg-source -x source/<名前>_<版>.dsc` でソースを展開できます。1 つのファイルが大きいものは `cat` で結合する手順を manifest に書いています。
- 第三者の .deb（Craft シリーズ、MailCraft、SolidCraft、VSCodium）は Debian のソースではないため、このソースには含みません。それぞれの配布元の公開リポジトリで公開されています。詳しくは manifest と THIRD-PARTY.md をご覧ください。

## 商標

本プロジェクトは Debian、ArtCraft、UCSLabs、Tangency Labs の承認や支援を受けたものではありません。
