# iPhoneの電話をEcho Showで受ける

[English](../calls.md)

iPhoneにかかってきた電話に、Echo Showで出られるようにする手順です。Echo Showのマイクとスピーカーで話せます。先に[キオスクにする](kiosk.md)を終わらせておいてください。ペアリングと設定は、そのまま残ります。

> [!WARNING]
> AndroidのBluetoothの一部を書き換えます。うまくいかないと、[元に戻す](#元に戻す)まで、Bluetoothや音が使えなくなることがあります。確かめたのは、Echo Show 5（第1世代）の1台だけです。自分の責任で行ってください。

## できるようになること

- **電話に出る、断る。** 着信すると、相手の名前か番号と、応答のボタンが出ます。
- **電話をかける。** Museに「〇〇に電話して」と頼みます。かける前に、毎回画面で確認します。
- **通話中の操作。** 消音、録音、終話ができます。「iPhoneで話す」を押すと、iPhoneでの通話に切り替わります。
- **通話中にMuseと話す。** 「Hey Muse」と言うと、通話が保留になります。その間、相手にはこちらの声が聞こえません。
- **通話の録音と要約。** 録音したあと、Museに「さっきの電話、要約して」と頼めます。録音は端末に最大5件、24時間だけ残り、許可したときだけMuseに送られます。

**緊急通報はできません。** 110番や119番などには、iPhoneからかけてください。

録音するときは、相手に伝えてください。国や地域によっては、相手の同意が必要です。

## 使える条件

| 必要なもの | 内容 |
| --- | --- |
| 機種 | Echo Show 5の第1世代（`checkers`）。第2世代には、まだ対応していません。書き換えるBluetoothのファイルが機種ごとに違い、第2世代では調べていないためです。 |
| LineageOS | [はじめて設定する](setup.md#ファイルをダウンロードする)で案内している`checkers`のv0.9。ほかのビルドでは、スクリプトが何も変えずに止まります。 |
| MuseRooms | 0.3.4以降のリリース版。キオスクにしてあること。 |
| スマホ | iPhone。Androidのスマホでは確かめていません。 |

## 手順

1. MuseRoomsの設定の「Androidの設定」を開きます。「システム」→「詳細設定」→「開発者向けオプション」で、「ルート状態でのデバッグ」（英語では「Rooted debugging」）をオンにします。
2. Echo ShowをUSBでパソコンにつなぎ、次の1行を貼り付けて実行します。

   MacとLinux（ターミナル）:

   ```sh
   curl --proto '=https' --tlsv1.2 -fLO https://github.com/muserooms/echo/releases/latest/download/setup-calls.sh && sh setup-calls.sh
   ```

   Windows（PowerShell）:

   ```powershell
   curl.exe --proto '=https' --tlsv1.2 -fLO https://github.com/muserooms/echo/releases/latest/download/setup-calls.ps1; if ($?) { powershell -ExecutionPolicy Bypass -File setup-calls.ps1 }
   ```

3. 確認の結果が出ます。`NG`があれば、何も変えずに終わります。すべて`OK`なら`Go on? [y/N]`と聞かれるので、`y`を入力してEnterを押します。
4. `Turn Rooted debugging off? [Y/n]`と聞かれます。Enterを押すと、「ルート状態でのデバッグ」をオフに戻します。
5. Echo Showが再起動し、`Done.`と出たら完了です。

## iPhoneの設定

1. iPhoneの「設定」→「Bluetooth」で、Echo Showとつながっているか確かめます。つながっていなければ、名前をタップします。
2. Echo Showの横の「i」を開き、「連絡先を同期」をオンにします。相手の名前と写真を出すために使います。
3. Bluetoothをつなぎ直します。連絡先は、オンにしただけでは届きません。届くまで、つながってから1〜2分かかります。

ほかの電話からiPhoneにかけて、Echo Showに応答のボタンが出れば使えます。

## うまくいかないとき

| 表示や症状 | すること |
| --- | --- |
| `is not the one this was made for` | LineageOSのビルドが違います。このスクリプトは使えません。 |
| `does not run as a kiosk` | 先に[キオスクにする](kiosk.md)の手順を行います。 |
| `This MuseRooms is too old` | MuseRoomsの設定の「アップデート」で、新しくします。 |
| `Rooted debugging is off` | 手順1の「ルート状態でのデバッグ」をオンにします。 |
| `may be on: end it first` | Museとの会話か電話を終えてから、もう一度実行します。 |
| `Calls are not ready` | [元に戻す](#元に戻す)の手順で戻します。 |
| 着信しても応答のボタンが出ない | iPhoneのBluetoothの設定で、Echo Showをつなぎ直します。 |
| 応答したのに、声がiPhoneから出る | iPhoneの通話画面の「オーディオ」で、Echo Showを選びます。 |
| 番号だけで名前が出ない | [iPhoneの設定](#iphoneの設定)の2と3を確かめます。 |
| キーンという音がする | 相手の電話が同じ部屋にあると起きます。離れて話してください。 |

端末が見つからないときや`unauthorized`と出るときは、はじめて設定するの[うまくいかないとき](setup.md#うまくいかないとき)を参照してください。

## 元に戻す

「ルート状態でのデバッグ」をオンにして、同じスクリプトを次のように実行します。ダウンロードしたフォルダで実行してください。

MacとLinux:

```sh
sh setup-calls.sh --undo
```

Windows:

```powershell
powershell -ExecutionPolicy Bypass -File setup-calls.ps1 -Undo
```

書き換えたファイルを元のバイトに戻し、元のファイルと一致することを確かめてから再起動します。電話は、またiPhoneだけで受けます。MuseRoomsのペアリングと設定は残ります。

**LineageOSを書き換えるときも、先に元に戻してください。** 戻さずに進めると、ペアリングと設定が消えることがあります。

## スクリプトが変えること

AmazonやMediaTekのファイルは配布していません。Echo Showの中にあるファイルを、その場で書き換えます。チェックサムが想定と違うファイルには、手を加えません。途中で失敗したら、すべて元に戻します。

| 変えるもの | 内容 |
| --- | --- |
| `/system/product/overlay`の`MuseRoomsHfpClient`、`MuseRoomsVoiceCapable`、`MuseRoomsPbapClient` | Androidのハンズフリーと連絡先の受け取りを有効にする、静的オーバーレイです。 |
| Bluetoothのサービス | ハンズフリーと連絡先のサービスを有効にし、通話をAndroidの電話アプリに渡すサービスを無効にします。 |
| `/vendor/lib/modules/mt76x8_bt.ko` | Bluetoothドライバーの1バイトを変え、通話の音を16kHzでサウンドデバイス（I2S）に出させます。 |
| `/system/lib/libbluetooth.so` | 6バイトを変え、広帯域の音声（mSBC）をBluetoothチップにデコードさせます。 |
| `/system/bin/callaudio`、`/system/etc/init/callaudio.rc` | BluetoothチップとMuseRoomsの間で通話の音を中継する常駐プログラムです。ソースは[`callaudio/`](../../callaudio)にあります。MuseRooms以外からの接続は断ります。 |
| MuseRooms | [システムアプリ](manual.md#必要なときだけmuseroomsをシステムアプリにする)にします。通話の操作に必要です。連絡先と通話履歴の権限も許可します。Museに渡すときは、別に画面で確認します。 |

端末側の処理は[`scripts/calls-device.sh`](../../scripts/calls-device.sh)にまとめてあります。

スクリプト自体が、このリポジトリのGitHub Actionsで作られたものかも確かめられます。[GitHub CLI](https://cli.github.com/)で、実行する前に次のコマンドを使います。Windowsでは、`setup-calls.ps1`に置き換えてください。

```sh
gh attestation verify setup-calls.sh -R muserooms/echo
```
