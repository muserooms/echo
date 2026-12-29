# MuseRooms Echo

[English](../../README.md)

Echo Show 5を、AIの[Muse](https://muse.ai/)と話せるスマートディスプレイに変えるための手順です。[MuseRooms](https://github.com/muserooms/android)というアプリを入れて使います。

| | | |
| --- | --- | --- |
| ![待機画面](https://raw.githubusercontent.com/muserooms/android/main/docs/images/home.jpg) | ![Museとの会話](https://raw.githubusercontent.com/muserooms/android/main/docs/images/call.jpg) | ![スマホの音楽](https://raw.githubusercontent.com/muserooms/android/main/docs/images/music.jpg) |
| 待機画面 | Museとの会話 | スマホの音楽 |

## MuseRoomsを入れるとできること

- 「Hey Muse」と声をかけるか、画面をタップすると、手を使わずにMuseと話せます。会話は字幕で出ます。
- 待機画面に、Museのアバターの部屋と時計が出ます。ニュースのまとめなど、Museが作るウィジェットも置けます。
- スマホの音楽をEcho Showで流せます。「次の曲」「音量を下げて」と声でも頼めます。
- iPhoneの着信と通知を、画面に出せます。

くわしくは、MuseRoomsの[使い方](https://github.com/muserooms/android/blob/main/docs/ja/user-guide.md)を参照してください。

## はじめる前に知っておくこと

買ってきたままのEcho Showには、MuseRoomsを入れられません。中のOSを、Amazonのものから、Androidをもとにした**LineageOS**に入れ替えて使います。

- **使える機種:** Echo Show 5の第1世代と第2世代です。本体の底の型番で見分けられます。

  | 世代 | 型番 | この手順での呼び名 |
  | --- | --- | --- |
  | 第1世代（2019年） | H23K37 | `checkers` |
  | 第2世代（2021年） | C76N8S | `cronos` |

- **アンロック（ブートローダーのロック解除）が必要です。** OSを入れ替えられるようにする作業です。やり方は、ここでは扱いません。XDAのページ（英語、[第1世代](https://xdaforums.com/t/unlock-root-twrp-unbrick-amazon-echo-show-5-1st-gen-2019-checkers.4762900/)、[第2世代](https://xdaforums.com/t/unlock-root-twrp-unbrick-amazon-echo-show-5-2nd-gen-2021-cronos.4772596/)）を参照してください。このリポジトリとは別の人たちが公開しているもので、内容についてのサポートはできません。
- **アンロックが済むまで、Wi-Fiにつながないでください。** Amazonの自動アップデートが入ると、アンロックできなくなることがあります。
- **Alexaは使えなくなります。** 中のデータも消えます。
- **失敗すると、起動しなくなることがあります。** 自分の責任で行ってください。
- **パソコン（Windows、Mac、Linux）とUSBケーブルが必要です。** スマホのMuseアプリも使います。

## 進め方

上から順に進めてください。2から5までは、[はじめて設定する](setup.md)で1つずつ説明しています。

1. Echo Showをアンロックします（[はじめる前に知っておくこと](#はじめる前に知っておくこと)のリンク先を参照してください）。
2. [LineageOSを入れます](setup.md#1-lineageosを入れる)。
3. [USBデバッグをオンにします](setup.md#2-usbデバッグをオンにする)。
4. [MuseRoomsを入れます](setup.md#3-museroomsを入れる)。
5. [Museとつなぎます](setup.md#4-museとつなぐ)。**ここまでで、Museと話せるようになります。**

### プラスアルファ：キオスクにする

Museと話せるようになったら、Echo ShowをMuse専用の機械（キオスク）にもできます。やらなくても、MuseRoomsは使えます。

- 画面がいつもMuseRoomsになり、Androidのホーム画面や通知が出なくなります。
- MuseRoomsの新しいバージョンが、夜中に自動で入ります。
- 家族やお客さんが触っても、設定を変えられたり初期化されたりしにくくなります。

パソコンで1行のコマンドを実行するだけです。[キオスクにする](kiosk.md)を参照してください。

### プラスアルファ：iPhoneの電話を受ける（第1世代だけ）

キオスクにしたあとは、iPhoneにかかってきた電話に、Echo Showで出て話すこともできます。電話をかけたり、通話を録音してMuseに要約を頼んだりもできます。

AndroidのBluetoothの一部を書き換えます。元にも戻せます。[iPhoneの電話をEcho Showで受ける](calls.md)を参照してください。

## 使い始めたあと

| したいこと | ページ |
| --- | --- |
| 使い方を知る | [MuseRoomsの使い方](https://github.com/muserooms/android/blob/main/docs/ja/user-guide.md) |
| 新しいバージョンにする | [アップデートする](update.md) |
| Muse専用の機械にする | [キオスクにする](kiosk.md) |
| iPhoneの電話を受ける | [iPhoneの電話をEcho Showで受ける](calls.md) |
| キオスクをやめる、設定を1つずつ変える | [手動での設定手順](manual.md) |

## ライセンス

[MIT](../../LICENSE)
