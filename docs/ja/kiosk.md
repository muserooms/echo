# キオスクにする

[English](../kiosk.md)

Echo Showを、Muse専用の機械（キオスク）にする手順です。先に[はじめて設定する](setup.md)を終わらせて、Museと話せるようにしておいてください。ペアリングと設定は、そのまま残ります。

## キオスクにすると変わること

- **画面はいつもMuseRoomsです。** ホーム画面、ロック画面、Androidの通知は出ません。
- **自動で新しくなります。** MuseRoomsの新しいバージョンが、夜中に自動で入ります。
- **上のボタンで画面を休ませられます。** 短く押すと画面が休みます（第1世代で確かめています）。
- **触られても安心です。** 画面の操作では、ホーム画面に出たり、端末を初期化したりできません。
- **音楽のジャケット写真を出せます。** 写真が出るかどうかは、スマホやアプリにもよります。

代わりに、ほかのアプリは使えなくなります。Wi-FiなどのAndroidの設定は、MuseRoomsの設定から開けます。やめるときはパソコンを使います（[ふつうのAndroidに戻す](manual.md#ふつうのandroidに戻す)）。

## 手順

1. Echo Showに、Googleなどのアカウントが入っていないことを確かめます。「設定」→「アカウント」で見られます。入っていたら削除します。
2. 「設定」→「システム」→「詳細設定」→「開発者向けオプション」を開き、「ルート状態でのデバッグ」（英語では「Rooted debugging」）をオンにします。
3. Echo ShowをUSBでパソコンにつなぎ、次の1行を貼り付けて実行します。

   MacとLinux（ターミナル）:

   ```sh
   curl --proto '=https' --tlsv1.2 -fLO https://github.com/muserooms/echo/releases/latest/download/setup-kiosk.sh && sh setup-kiosk.sh
   ```

   Windows（PowerShell）:

   ```powershell
   curl.exe --proto '=https' --tlsv1.2 -fLO https://github.com/muserooms/echo/releases/latest/download/setup-kiosk.ps1; if ($?) { powershell -ExecutionPolicy Bypass -File setup-kiosk.ps1 }
   ```

   `-ExecutionPolicy Bypass`は、このスクリプトを1回だけ実行できるようにする指定です。Windowsの設定は変わりません。

必要なファイルは、スクリプトが自動でダウンロードします。次のように進みます。

1. 端末とパソコンの状態を確認します。`NG`と出た項目があれば、何も変更せずに終わります。
2. MuseRoomsを最新版にして、キオスクの設定をします。
3. `Turn Rooted debugging off? [Y/n]`と聞かれます。「ルート状態でのデバッグ」をオフに戻すかの確認です。Enterを押すと、オフに戻します。
4. Echo Showが再起動し、`Done.`と出たら完了です。

止まったときは、`NG`か`ERROR:`に続く理由を[うまくいかないとき](#うまくいかないとき)で調べて直し、同じコマンドをもう一度実行してください。

## うまくいかないとき

| 表示 | すること |
| --- | --- |
| `devices are connected` | パソコンにつなぐAndroidの端末を、Echo Showだけにします。 |
| `The device has … account(s)` | Echo Showの「設定」→「アカウント」で、アカウントをすべて削除します。 |
| `Rooted debugging is off` | 「ルート状態でのデバッグ」をオンにします。 |
| `not a release build` | 自分でビルドしたMuseRoomsが入っています。リリース版で上書きできないので、先にアンインストールします。ペアリングと設定は消えます。 |
| `A conversation may be on` | Museとの会話を終えてから、もう一度実行します。 |
| `is not the file of release` | ファイルが壊れているか、別のものです。スクリプトと同じフォルダにオーバーレイのAPKがあれば消して、もう一度実行します。 |
| `This is not an Echo Show 5` | つないだ端末がEcho Show 5か、LineageOSで起動しているかを確かめます。 |
| `not signed with the MuseRooms release certificate` | 配布元のMuseRoomsではないおそれがあります。使わずに、[Issue](https://github.com/muserooms/echo/issues)で知らせてください。 |

端末が見つからないときや`unauthorized`と出るときは、はじめて設定するの[うまくいかないとき](setup.md#うまくいかないとき)を参照してください。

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

## 安全のために

スクリプトは、作業を始める前に次のことをすべて確認します。1つでも合わなければ、何が足りないかをまとめて表示し、端末には何も変更を加えずに終わります。

- パソコンに`adb`と`curl`があり、端末が1台だけつながっていて、USBデバッグが許可されている。
- 端末がEcho Show 5（`checkers`か`cronos`）で、LineageOS（Android 11以降）が動いている。
- 「ルート状態でのデバッグ」がオンになっている。
- Museとの会話中ではない。
- アカウントが入っておらず、ほかのアプリが端末を管理していない。
- 空き容量が足りている。

入れるファイルも確認します。ダウンロードはすべてHTTPSで行います。

- オーバーレイのAPKは、スクリプトに書き込まれたチェックサムと一致するものだけを使います。
- MuseRoomsのAPKは、リリースの`SHA256SUMS`と照らし合わせます。さらに、Androidが確認した署名がMuseRoomsのリリース用の証明書と一致するまで、端末を管理する権限を渡しません。

最後に、「ルート状態でのデバッグ」をオフにするかを聞きます。Enterを押すと、オフに戻します。オンのままだと、許可したパソコンから端末のすべてを変更できるので、オフをおすすめします。

スクリプト自体が、このリポジトリのGitHub Actionsで作られたものかも確かめられます。[GitHub CLI](https://cli.github.com/)で、実行する前に次のコマンドを使います。Windowsでは、`setup-kiosk.ps1`に置き換えてください。

```sh
gh attestation verify setup-kiosk.sh -R muserooms/echo
```
