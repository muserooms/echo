# MuseRooms Echo

[English](../../README.md)

Echo Show 5を、[MuseRooms](https://github.com/muserooms/android)でMuse専用の機械にする設定を、1つのコマンドで行います。このリポジトリは端末側を受け持ちます。設定のスクリプト、そのスクリプトが入れるシステムのオーバーレイ、手で行うときの手順です。アプリ本体は[muserooms/android](https://github.com/muserooms/android)にあります。

## 始める前に

- LineageOS（Android 11以降）を入れたEcho Show 5。第1世代（`checkers`）でも第2世代（`cronos`）でもかまいません。アンロックとLineageOSの入れ方は、このリポジトリでは扱いません。
- 開発者向けオプションで、USBデバッグと「ルート権限でのデバッグ」をオンにします。
- 端末にGoogleなどのアカウントを入れないでください（MuseRoomsがデバイスオーナーになるためです）。
- `adb`（[Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools)）と`curl`が使えるパソコン。

## 設定する

1. 最新の[リリース](https://github.com/muserooms/echo/releases)のファイルを、すべて同じフォルダにダウンロードします。`setup-kiosk.sh`、オーバーレイのAPKが3つ、`SHA256SUMS`です。
2. Echo ShowをUSBでつなぎ、次のコマンドを実行します。

   ```sh
   sh setup-kiosk.sh
   ```

スクリプトは、ファイルをすべて確かめます。続けて、最新のMuseRoomsをそのリリースからダウンロードし、リリースの`SHA256SUMS`と照らし合わせます。そのあと端末を設定して、再起動します。途中で失敗したら、その手順で止まって理由を表示します。もう一度実行してもかまいません。済んだ手順は飛ばします。手元にあるMuseRoomsのAPKを入れるときは、`sh setup-kiosk.sh muse-rooms-vX.Y.Z.apk`のように渡します。

Echo Showが起動すると、MuseRoomsのセットアップが出ます。SDKトークンを登録して、Museアプリとペアリングしてください（アプリの[インストール](https://github.com/muserooms/android/blob/main/docs/ja/install.md#セットアップとペアリング)を参照してください）。

## 変わること

| 手順 | すること |
| --- | --- |
| MuseRooms | アプリを入れるか更新して、ほかのアプリの上に表示できるようにします。 |
| デバイスオーナー | MuseRoomsをデバイスオーナーにします。画面はMuseRoomsに固定され、MuseRoomsがホームアプリになります。ステータスバー、通知、ロック画面、電源メニューは出ません。Androidの設定からは、初期化、セーフモード、ユーザーの追加、提供元不明のアプリの許可ができなくなります。ADBは使えるままです。 |
| 標準のランチャー | 無効にします。MuseRoomsが一瞬止まっても、すぐに戻ります。 |
| 上のボタン | 上のマイクのボタンを短く押すと、画面が休みます。 |
| ふちの帯 | ふちからスワイプしても、空のステータスバーとナビゲーションバーが出ません。 |
| 音量パネル | スマホから音量を変えたとき、MuseRoomsの音量の表示だけが出ます。 |
| ジャケット写真 | スマホの音楽のジャケット写真を出せるようにします。 |

元に戻すときや、手で設定するときは、[manual.md](manual.md)を参照してください。同じページに、必要なときだけ行う2つの手順もあります。MuseRoomsをシステムアプリとして入れる（「自動でつなぐ」に使います）手順と、WebViewを新しくする手順です。

## ライセンス

[MIT](../../LICENSE)
