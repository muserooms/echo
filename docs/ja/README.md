# MuseRooms Echo

[English](../../README.md)

Echo Show 5を、[MuseRooms](https://github.com/muserooms/android)でMuse専用の機械にするための手順とスクリプトです。電源を入れるとMuseRoomsが立ち上がり、画面はいつもMuseRoomsのままになります（キオスク）。

root化（ブートローダーのアンロック）については扱いません。アンロックが済んだところから、使い始めてアップデートするまでを説明します。

## 全体の流れ

| | すること | 操作する場所 |
| --- | --- | --- |
| 1 | [LineageOSを入れる](#1-lineageosを入れる) | パソコンとEcho Show |
| 2 | [USBデバッグをオンにする](#2-usbデバッグをオンにする) | Echo Show |
| 3 | [MuseRoomsを入れてキオスクにする](#3-museroomsを入れてキオスクにする) | パソコン（コマンド1つ） |
| 4 | [Museとつなぐ](#4-museとつなぐ) | Echo Showとスマホ |

LineageOSがもう入っているときは、2から始めてください。

## 用意するもの

- アンロックして、TWRP（OSを入れ替えるための画面）を起動できるEcho Show 5。第1世代（`checkers`）か第2世代（`cronos`）。
- パソコン。スクリプトは`sh`で動くので、macOSかLinuxを使います。
- パソコンで使う`adb`（[Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools)）と`curl`。
- データ通信ができるUSBケーブルと、Echo Showの電源アダプター。
- Museのアカウントと、スマホのMuseアプリ。

## 1. LineageOSを入れる

[LineageOSを入れる・アップデートする](lineageos.md)の「はじめて入れる」を行います。終わったら、Echo Showの画面で次の2つを済ませてください。

- 初期設定を進めて、Wi-Fiにつなぎます。
- Googleなどのアカウントは追加しないでください。アカウントがあると、手順3でキオスクにできません。

## 2. USBデバッグをオンにする

パソコンからEcho Showを設定できるようにします。

1. Echo Showで「設定」を開き、いちばん下の「タブレット情報」を選びます。
2. いちばん下の「ビルド番号」を、7回続けてタップします。「開発者向けオプションが有効になりました」と出ます。
3. 「設定」に戻り、「システム」→「詳細設定」→「開発者向けオプション」を開きます。
4. 「USBデバッグ」をオンにします。最初からオンのこともあります。
5. 同じ画面の「ルート状態でのデバッグ」（英語では「Rooted debugging」）をオンにします。
6. Echo ShowをUSBでパソコンにつなぎ、パソコンで次のコマンドを実行します。

   ```sh
   adb devices
   ```

7. Echo Showに「USBデバッグを許可しますか？」と出たら、**「このパソコンからのUSBデバッグを常に許可する」にチェックを入れて**許可します。キオスクにしたあとは、この確認が画面に出ないことがあります。
8. もう一度`adb devices`を実行します。番号の横に`device`と出れば、準備完了です。

## 3. MuseRoomsを入れてキオスクにする

1. 最新の[リリース](https://github.com/muserooms/echo/releases/latest)から、次の5つのファイルを同じフォルダにダウンロードします。
   - `setup-kiosk.sh`
   - `MuseRoomsNoBars.apk`、`MuseRoomsVolumePanel.apk`、`MuseRoomsBtCoverArt.apk`
   - `SHA256SUMS`
2. パソコンのターミナルでそのフォルダに移り、次のコマンドを実行します。

   ```sh
   sh setup-kiosk.sh
   ```

MuseRoomsの最新版も、スクリプトが自動でダウンロードして入れます。最後に「Done.」と出て、Echo Showが再起動します。

途中で失敗すると、そこで止まり、`ERROR:`に続けて理由を表示します。[うまくいかないとき](#うまくいかないとき)を見て直し、同じコマンドをもう一度実行してください。

## 4. Museとつなぐ

再起動すると、MuseRoomsのセットアップが画面に出ます。

1. パソコンかスマホで[gadgets.muse.ai](https://gadgets.muse.ai/settings/sdk-tokens)を開き、SDKトークン（`mgst_…`）を作ります。トークンはパスワードと同じように扱い、ほかの人に見せないでください。
2. Echo Showの画面で、トークンを入力します。
3. スマホのMuseアプリで、設定 > デバイス > 開発者モードを開き、「コミュニティデバイスを許可」をオンにします。
4. Museアプリでデバイスを追加し、Echo Showの画面に出ている`MuseGadget…`を選びます。
5. Echo Showで、設定を開くときのパスコードを決めます。

待機画面になったら完了です。「Hey Muse」と話しかけてみてください。使い方は、MuseRoomsの[使い方](https://github.com/muserooms/android/blob/main/docs/ja/user-guide.md)で説明しています。

## アップデート

| アップデートするもの | 方法 |
| --- | --- |
| MuseRooms | 新しいバージョンが出ると、自動で入ります（最初の設定では3:00）。すぐに入れるときは、MuseRoomsの設定の「アップデート」で「確認」を押し、続けて「更新」を押します。 |
| キオスクの設定 | このリポジトリの新しいリリースをダウンロードし、`sh setup-kiosk.sh`をもう一度実行します。ペアリングと設定は残ります。 |
| LineageOS | [LineageOSを入れる・アップデートする](lineageos.md)の「アップデートする」を行います。終わったら、`sh setup-kiosk.sh`をもう一度実行します。 |

## スクリプトが変えること

root権限を使わない設定と、使う設定があります。

**root権限を使わない設定**

| 設定 | 変わること |
| --- | --- |
| MuseRooms | アプリを入れて、ほかのアプリの上に表示できるようにします。 |
| デバイスオーナー | MuseRoomsが端末を管理するアプリになります。画面はMuseRoomsに固定され、ステータスバー、通知、ロック画面、電源メニューは出ません。Androidの設定からの初期化、セーフモード、ユーザーの追加、提供元不明のアプリの許可もできなくなります。 |
| 標準のホームアプリ | 無効にします。MuseRoomsが一瞬止まっても、すぐに戻ります。 |

**root権限を使う設定**（「ルート状態でのデバッグ」が必要です）

| 設定 | 変わること |
| --- | --- |
| 上のボタン | マイクのボタンを短く押すと、画面が休みます。 |
| 画面のふち | ふちからスワイプしても、空の帯が出ません。 |
| 音量 | 音量を変えたとき、MuseRoomsの音量だけが表示されます。 |
| ジャケット写真 | スマホで再生している音楽の、ジャケット写真を受け取れるようにします。 |

1つずつ設定するとき、キオスクをやめるとき、元に戻すときは、[手動での設定手順](manual.md)を参照してください。

## うまくいかないとき

| 表示や症状 | すること |
| --- | --- |
| `adb devices`に何も出ない | データ通信ができるUSBケーブルか確かめます。手順2の「USBデバッグ」がオンかも確かめます。 |
| `adb devices`に`unauthorized`と出る | Echo Showの画面で、USBデバッグを許可します。確認が出ていなければ、ケーブルを挿し直します。 |
| `Connect exactly one device` | パソコンにつなぐAndroidの端末を、Echo Showだけにします。 |
| `The device has an account` | Echo Showの「設定」→「アカウント」で、アカウントをすべて削除します。 |
| `adb root failed` | 手順2の「ルート状態でのデバッグ」をオンにします。 |
| `adb install failed` | 自分でビルドしたMuseRoomsが入っていると、上書きできません。先にアンインストールします。ペアリングと設定は消えます。 |
| `A conversation may be on` | Museとの会話を終えてから、もう一度実行します。 |

## ライセンス

[MIT](../../LICENSE)
