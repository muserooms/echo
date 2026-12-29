# はじめて設定する

[English](../setup.md)

アンロック済みのEcho Show 5にLineageOSを入れ、MuseRoomsでMuseと話せるようになるまでの手順です。アンロック（ブートローダーのロック解除）のやり方は扱いません。

## 全体の流れ

| | すること | 操作する場所 |
| --- | --- | --- |
| 1 | [LineageOSを入れる](#1-lineageosを入れる) | パソコンとEcho Show |
| 2 | [USBデバッグをオンにする](#2-usbデバッグをオンにする) | Echo Show |
| 3 | [MuseRoomsを入れる](#3-museroomsを入れる) | パソコン |
| 4 | [Museとつなぐ](#4-museとつなぐ) | Echo Showとスマホ |

LineageOSがもう入っているときは、2から始めてください。4まで終わると、Museと話せるようになります。

## 用意するもの

- アンロックして、TWRP（OSを入れ替えるための画面）を起動できるEcho Show 5。第1世代（`checkers`）か第2世代（`cronos`）。
- パソコン（Windows、Mac、Linux）。コマンドは、MacとLinuxでは「ターミナル」、Windowsでは「PowerShell」に貼り付けて実行します。
- パソコンに入れる`adb`。パソコンからEcho Showを操作するための道具です。入れたあと、新しく開いた画面で`adb version`を実行して番号が出れば、使える状態です。

  | パソコン | 入れ方 |
  | --- | --- |
  | Windows | `winget install Google.PlatformTools` |
  | Mac（[Homebrew](https://brew.sh/)） | `brew install --cask android-platform-tools` |
  | Ubuntu、Debian | `sudo apt install adb` |
  | そのほか | [Googleのページ](https://developer.android.com/tools/releases/platform-tools)からダウンロード |

- データ通信ができるUSBケーブルと、Echo Showの電源アダプター。
- Museのアカウントと、スマホのMuseアプリ。

## 1. LineageOSを入れる

LineageOS 18.1（Android 11）を入れます。

> [!WARNING]
> OSの入れ替えに失敗すると、Echo Showが起動しなくなることがあります。自分の責任で行ってください。書き込みが終わるまで、電源とUSBケーブルを抜かないでください。

### ファイルをダウンロードする

LineageOSは、[amazon-oss](https://github.com/amazon-oss/releases/releases)が配布している非公式のビルドを使います。**自分の世代のファイル**を選んでください。ほかの機種のファイルは使えません。

| Echo Show 5 | ファイル名の終わり | 2026年12月時点の最新 | 詳しい説明 |
| --- | --- | --- | --- |
| 第1世代（2019年） | `checkers.zip` | [v0.9](https://github.com/amazon-oss/releases/releases/tag/lineage-18.1-checkers-v0.9) | [XDA](https://xdaforums.com/t/rom-unofficial-11-checkers-lineageos-18-1-for-the-amazon-echo-show-5-2019.4763475/) |
| 第2世代（2021年） | `cronos.zip` | [v0.6](https://github.com/amazon-oss/releases/releases/tag/lineage-18.1-cronos-v0.6) | [XDA](https://xdaforums.com/t/rom-unofficial-11-cronos-lineageos-18-1-for-the-amazon-echo-show-5-2021.4772598/) |

MuseRoomsは、第1世代のv0.9で動作を確かめています。

ダウンロードしたら、ファイルが壊れていないか確かめます。次のコマンドで出る文字列が、配布ページの`sha256sum`と同じなら問題ありません。違うときは、ダウンロードし直してください。

MacとLinux:

```sh
shasum -a 256 lineage-18.1-*.zip
```

Windows（大文字と小文字の違いは気にしなくてかまいません）:

```powershell
Get-FileHash lineage-18.1-*.zip
```

### 書き込む

Echo Showの中のデータは、すべて消えます。

1. Echo Showを電源につなぎ、USBでパソコンにもつなぎます。
2. Echo ShowでTWRPを起動します。起動のしかたは、アンロックしたときの手順に従ってください。
3. TWRPで「Wipe」→「Format Data」を選び、`yes`と入力して実行します。前のOSのアプリやデータが残らないようにするためです。
4. TWRPの最初の画面に戻り、「Advanced」→「ADB Sideload」を選んで、受信を始めます。
5. パソコンで、ダウンロードしたファイルを送ります。ファイル名は、自分のものに置き換えてください。

   ```sh
   adb sideload lineage-18.1-20261101-UNOFFICIAL-checkers.zip
   ```

6. 数分待ちます。Echo Showの画面にエラーが出ていないことを確かめて、「Reboot System」を選びます。
7. LineageOSの初期設定の画面が出たら完了です。

### 最初の設定

Echo Showの画面で、初期設定を進めてWi-Fiにつなぎます。Googleなどのアカウントは、なくても使えます。あとで[キオスク](kiosk.md)にするなら、追加しないでください。

## 2. USBデバッグをオンにする

パソコンからEcho Showを設定できるようにします。

1. Echo Showで「設定」を開き、いちばん下の「タブレット情報」を選びます。
2. いちばん下の「ビルド番号」を、7回続けてタップします。「開発者向けオプションが有効になりました」と出ます。
3. 「設定」に戻り、「システム」→「詳細設定」→「開発者向けオプション」を開きます。
4. 「USBデバッグ」をオンにします。最初からオンのこともあります。
5. Echo ShowをUSBでパソコンにつなぎ、パソコンで次のコマンドを実行します。

   ```sh
   adb devices
   ```

6. Echo Showに「USBデバッグを許可しますか？」と出たら、**「このパソコンからのUSBデバッグを常に許可する」にチェックを入れて**許可します。
7. もう一度`adb devices`を実行します。番号の横に`device`と出れば、準備完了です。

## 3. MuseRoomsを入れる

1. パソコンで、MuseRoomsの[最新のリリース](https://github.com/muserooms/android/releases/latest)から、`muse-rooms-vX.Y.Z.apk`と`SHA256SUMS`を、空の新しいフォルダにダウンロードします。`X.Y.Z`は番号です。
2. ターミナルかPowerShellでそのフォルダに移り、ファイルが壊れていないか確かめます。

   MacとLinux（`OK`と出れば問題ありません）:

   ```sh
   shasum -a 256 -c SHA256SUMS
   ```

   Windows（`True`と出れば問題ありません）:

   ```powershell
   (Get-FileHash muse-rooms-v*.apk).Hash -eq (Get-Content SHA256SUMS).Split()[0]
   ```

3. Echo Showをつないだまま、次の3行を貼り付けて実行します。

   MacとLinux:

   ```sh
   adb install -r -g muse-rooms-v*.apk
   adb shell -n appops set io.github.muserooms SYSTEM_ALERT_WINDOW allow
   adb shell -n am start -n io.github.muserooms/io.github.muserooms.ui.MainActivity
   ```

   Windows:

   ```powershell
   adb install -r -g (Get-Item muse-rooms-v*.apk).FullName
   adb shell -n appops set io.github.muserooms SYSTEM_ALERT_WINDOW allow
   adb shell -n am start -n io.github.muserooms/io.github.muserooms.ui.MainActivity
   ```

Echo Showの画面にMuseRoomsが出れば、入っています。

## 4. Museとつなぐ

MuseRoomsが立ち上がると、セットアップが画面に出ます。

1. パソコンかスマホで[gadgets.muse.ai](https://gadgets.muse.ai/settings/sdk-tokens)を開き、SDKトークン（`mgst_…`）を作ります。トークンはパスワードと同じように扱い、ほかの人に見せないでください。
2. トークンをEcho Showに登録します。48文字あるので、パソコンから送るのが簡単です。Echo Showをつないだまま、次の1行を実行し、トークンを貼り付けてEnterを押します。貼り付けた文字は、画面に出ません。

   MacとLinux:

   ```sh
   curl --proto '=https' --tlsv1.2 -fLO https://raw.githubusercontent.com/muserooms/echo/main/scripts/set-sdk-token.sh && sh set-sdk-token.sh
   ```

   Windows:

   ```powershell
   curl.exe --proto '=https' --tlsv1.2 -fLO https://raw.githubusercontent.com/muserooms/echo/main/scripts/set-sdk-token.ps1; if ($?) { powershell -ExecutionPolicy Bypass -File set-sdk-token.ps1 }
   ```

   Echo Showの画面の「画面で入力」から、直接入力することもできます。

3. Echo Showの画面で「次へ」に進み、「受付を開始」を押します。受付は10分間です。
4. スマホのBluetoothをオンにします。Museアプリの設定 > デバイス > 開発者モードで、「Allow community devices」（コミュニティデバイスを許可）をオンにします。
5. Museアプリの「Add Device」（デバイスを追加）で、Echo Showの画面に出ている`MuseGadget…`を選びます。Wi-Fiを確かめて進めます。
6. Echo Showで、設定を開くときのパスコード（4〜8桁の数字）を決めます。「あとで」を選んでもかまいません。
7. 「はじめる」を押します。

待機画面になったら完了です。「Hey Muse」と話しかけてみてください。使い方は、MuseRoomsの[使い方](https://github.com/muserooms/android/blob/main/docs/ja/user-guide.md)で説明しています。

## プラスアルファ：キオスクにする

Echo ShowをMuse専用にして、画面をいつもMuseRoomsにしておくこともできます。[キオスクにする](kiosk.md)に進んでください。やらなくても、このまま使えます。

## うまくいかないとき

| 表示や症状 | すること |
| --- | --- |
| `adb devices`に何も出ない、`No device is connected` | データ通信ができるUSBケーブルか確かめます。手順2の「USBデバッグ」がオンかも確かめます。Windowsでは、[Google USBドライバー](https://developer.android.com/studio/run/win-usb)が必要なことがあります。 |
| `unauthorized`、`has not allowed this computer` | Echo Showの画面で、USBデバッグを許可します。確認が出ていなければ、ケーブルを挿し直します。 |
| `adb sideload`で端末が見つからない | TWRPで「ADB Sideload」の受信を始めているか確かめ、ケーブルを挿し直します。`adb devices`に`sideload`と出れば送れます。 |
| 書き込み中にエラーが出た | 再起動せずに、ファイルが自分の世代のものか、`sha256sum`が合っているかを確かめます。原因がわからないときは、エラーの表示を控えて、XDAのページで調べてください。 |
