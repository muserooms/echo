# LineageOSを入れる・アップデートする

[English](../lineageos.md)

アンロック済みのEcho Show 5に、LineageOS 18.1（Android 11）を入れる手順と、新しいビルドに上げる手順です。root化（ブートローダーのアンロック）については扱いません。

> [!WARNING]
> OSの入れ替えに失敗すると、Echo Showが起動しなくなることがあります。自分の責任で行ってください。書き込みが終わるまで、電源とUSBケーブルを抜かないでください。

## 準備: ファイルをダウンロードする

LineageOSは、[amazon-oss](https://github.com/amazon-oss/releases/releases)が配布している非公式のビルドを使います。**自分の世代のファイル**を選んでください。ほかの機種のファイルは使えません。

| Echo Show 5 | ファイル名の終わり | 2026年12月時点の最新 | 詳しい説明 |
| --- | --- | --- | --- |
| 第1世代（2019年） | `checkers.zip` | [v0.9](https://github.com/amazon-oss/releases/releases/tag/lineage-18.1-checkers-v0.9) | [XDA](https://xdaforums.com/t/rom-unofficial-11-checkers-lineageos-18-1-for-the-amazon-echo-show-5-2019.4763475/) |
| 第2世代（2021年） | `cronos.zip` | [v0.6](https://github.com/amazon-oss/releases/releases/tag/lineage-18.1-cronos-v0.6) | [XDA](https://xdaforums.com/t/rom-unofficial-11-cronos-lineageos-18-1-for-the-amazon-echo-show-5-2021.4772598/) |

MuseRoomsは、第1世代のv0.9で動作を確かめています。

ダウンロードしたら、ファイルが壊れていないか確かめます。次のコマンドで出る文字列が、配布ページの`sha256sum`と同じなら問題ありません。違うときは、ダウンロードし直してください。

```sh
shasum -a 256 lineage-18.1-*.zip
```

## はじめて入れる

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

[README](README.md#1-lineageosを入れる)に戻って、続きを行ってください。

## アップデートする

同じLineageOS 18.1の、新しいビルドに上げる手順です。データは消さないので、MuseRoomsのペアリングと設定は残ります。

1. 「準備」の手順で、新しいファイルをダウンロードして確かめます。
2. MuseRoomsをシステムアプリにしている場合だけ、先に通常のアプリに戻します。戻さずに進めると、ペアリングと設定が消えることがあります。スクリプトは、このリポジトリを`git clone`したフォルダで実行します。

   ```sh
   scripts/install-system-app.sh --revert
   ```

3. Echo Showを電源とパソコンにつなぎ、次のコマンドでTWRPを起動します。

   ```sh
   adb reboot recovery
   ```

4. 「Advanced」→「ADB Sideload」を選び、「はじめて入れる」の5と同じように、新しいファイルを送ります。**「Format Data」は行わないでください。**
5. エラーが出ていないことを確かめて、「Reboot System」を選びます。
6. MuseRoomsが起動したら、パソコンで[キオスクの設定](README.md#3-museroomsを入れてキオスクにする)をもう一度実行します。OSを書き換えると、画面のふち、音量、ジャケット写真の設定が消えるためです。

   ```sh
   sh setup-kiosk.sh
   ```

7. システムアプリや新しいWebViewを使っていた場合は、[手動での設定手順](manual.md)でもう一度入れます。

LineageOS 18.1から別のバージョンに上げるときは、この手順ではデータを残せないことがあります。配布ページの説明に従ってください。

## うまくいかないとき

| 症状 | すること |
| --- | --- |
| `adb sideload`で端末が見つからない | TWRPで「ADB Sideload」の受信を始めているか確かめ、ケーブルを挿し直します。`adb devices`に`sideload`と出れば送れます。 |
| 書き込み中にエラーが出た | 再起動せずに、ファイルが自分の世代のものか、`sha256sum`が合っているかを確かめます。原因がわからないときは、エラーの表示を控えて、XDAのページで調べてください。 |
