# 手動での設定手順

[English](../manual.md)

このページの手順は、`setup-kiosk.sh`（Windowsは`setup-kiosk.ps1`）がまとめて行います。1つだけ手動で行うとき、確かめるとき、元に戻すときに使ってください。どの手順も、LineageOSとMuseRoomsを入れたEcho Showを、USBデバッグをオンにしてUSBでつないだ状態から始めます。オーバーレイのAPKは、各[リリース](https://github.com/muserooms/echo/releases)にあります。自分で作るときは、`overlays/<名前>/build.sh <出力先>`を実行します（Android SDKのbuild-toolsとプラットフォームが必要です）。

コマンドは、MacとLinuxのターミナル用です。`scripts/`のスクリプトは、このリポジトリを`git clone`したフォルダで実行します。Windowsでは、「システム側の設定」のコマンドと`scripts/`のシェルスクリプトはそのままでは動きません（WSLなどが必要です）。

## MuseRoomsをデバイスオーナーにする

キオスクの中心です。MuseRoomsをデバイスオーナー（端末を管理するアプリ）にすると、MuseRoomsは次のことをします。

- 画面をMuseRoomsに固定します（Androidの設定アプリにだけは移れます）。
- MuseRoomsをホームアプリにします。
- ステータスバー、通知、ロック画面、電源メニューを出さないようにします。
- Androidの設定から、初期化、セーフモード、ユーザーの追加と切り替え、提供元不明のアプリの許可をできないようにします。ADBは使えるままです。

デバイスオーナーにできるのは、端末にGoogleなどのアカウントが1つもないときだけです。アカウントがあると、次のコマンドは失敗します。

```sh
adb shell dpm set-device-owner io.github.muserooms/.kiosk.KioskAdminReceiver
adb shell am start -n io.github.muserooms/io.github.muserooms.ui.MainActivity
```

Androidの設定は、MuseRoomsの設定の「Androidの設定」から開けます。Wi-Fiの設定などに使ってください。

## 標準のランチャーを無効にする

MuseRoomsは端末のホームアプリとして登録されています。ただ、Android標準のランチャー（`com.android.launcher3`）が入っていると、MuseRoomsが一瞬止まったときにアプリ切り替えの画面が前面に出ます。たとえばアプリを再インストールしたときです。

この端末は専用機として使うので、標準のランチャーは無効にしています。無効にすると、MuseRoomsが止まってもすぐにMuseRoomsが再起動します。

```sh
adb shell pm disable-user --user 0 com.android.launcher3
```

元に戻すときは`adb shell pm enable com.android.launcher3`を実行してください。

## システム側の設定

ここからは、端末のシステム領域を書き換えます。開発者向けオプションで「ルート状態でのデバッグ」をオンにして、`adb root`が使えるようにします。端末をセットアップし直したときは、もう一度行ってください。

途中で`Device or resource busy`と出ることがあります。最後の、読み取り専用に戻す行だけの失敗なので、再起動すれば元に戻ります。

### 上のボタンで画面を休ませる

第1世代（`checkers`）のボタンに合わせた設定です。第2世代（`cronos`）では確かめていないので、効かないことがあります。

1. 開発者向けオプションで「ルート状態でのデバッグ」をオンにします。
2. 次のコマンドを実行して、端末を再起動します。

```sh
adb root
adb shell 'mkdir -p /data/system/devices/keylayout &&
  printf "key 116   F12\n" > /data/system/devices/keylayout/gating.kl &&
  chown -R system:system /data/system/devices &&
  chmod 775 /data/system/devices /data/system/devices/keylayout &&
  chmod 644 /data/system/devices/keylayout/gating.kl &&
  restorecon -R /data/system/devices'
adb reboot
```

設定が反映されたかは、`adb shell dumpsys input | grep -A3 gating`で確認できます。`KeyLayoutFile: /data/system/devices/keylayout/gating.kl`と表示されれば反映されています。

元に戻すときは、このファイルを削除して再起動してください。

### 上下のふちの帯を消す

全画面表示でも、上下のふちからスワイプすると、Androidのステータスバーとナビゲーションバーが空の帯として一瞬表示されます。アプリからは止められないため、システム側でバーの高さを0にしています。

| バー | 方法 |
| --- | --- |
| 上（ステータスバー） | 高さを0にするオーバーレイ（`overlays/nobars/`）を`/system/product/overlay/MuseRoomsNoBars/`に置きます。 |
| 下（ナビゲーションバー） | ジェスチャー方式のオーバーレイが優先されるため、上のオーバーレイだけでは消えません。LineageOSの「ナビゲーションの目印」の設定をオフにして、LineageOSに元からある、下のバーの高さを0にするオーバーレイ（nohint）を有効にします。 |

```sh
adb root
adb push MuseRoomsNoBars.apk /data/local/tmp/
adb shell 'mount -o rw,remount / &&
  rm -rf /system/product/overlay/EchoMuseNoBars &&
  mkdir -p /system/product/overlay/MuseRoomsNoBars &&
  cp /data/local/tmp/MuseRoomsNoBars.apk /system/product/overlay/MuseRoomsNoBars/ &&
  chmod 755 /system/product/overlay/MuseRoomsNoBars &&
  chmod 644 /system/product/overlay/MuseRoomsNoBars/MuseRoomsNoBars.apk &&
  chcon -R u:object_r:system_file:s0 /system/product/overlay/MuseRoomsNoBars &&
  mount -o ro,remount /'
adb shell content insert --uri content://lineagesettings/system \
  --bind name:s:navigation_bar_hint --bind value:s:0
adb reboot
```

`rm -rf`の行は、MuseRoomsの0.2.2より前のバージョンで使っていた古い名前（`EchoMuseNoBars`）の同じオーバーレイを消します。

反映されたかは、`adb shell dumpsys window | grep "InsetsSource type=ITYPE_"`で確認できます。ステータスバーとナビゲーションバーのframeの高さが0になっていれば反映されています。

元に戻すときは、オーバーレイのフォルダを削除し、`navigation_bar_hint`を1に戻して再起動してください。

### Androidの音量パネル

スマホの側で音量を変えると、Echo Showの音量も変わり、画面にMuseRoomsの音量の表示が出ます。LineageOS 18.1のBluetoothは、このときAndroidの音量パネルも出すので、そのままでは2つが重なります。Androidの音量パネルを出さないようにするには、SystemUIのリソース`enable_volume_ui`をfalseにするオーバーレイ（`overlays/volume-panel/`）を入れます。ヘッドホンの音量の警告は、そのまま出ます。

```sh
adb root
adb push MuseRoomsVolumePanel.apk /data/local/tmp/
adb shell 'mount -o rw,remount / &&
  rm -rf /system/product/overlay/EchoMuseVolumePanel &&
  mkdir -p /system/product/overlay/MuseRoomsVolumePanel &&
  cp /data/local/tmp/MuseRoomsVolumePanel.apk /system/product/overlay/MuseRoomsVolumePanel/ &&
  chmod 755 /system/product/overlay/MuseRoomsVolumePanel &&
  chmod 644 /system/product/overlay/MuseRoomsVolumePanel/MuseRoomsVolumePanel.apk &&
  chcon -R u:object_r:system_file:s0 /system/product/overlay/MuseRoomsVolumePanel &&
  mount -o ro,remount /'
adb reboot
```

`rm -rf`の行は、MuseRoomsの0.2.2より前のバージョンで使っていた古い名前（`EchoMuseVolumePanel`）の同じオーバーレイを消します。

再起動のあと、`adb shell cmd overlay lookup com.android.systemui com.android.systemui:bool/enable_volume_ui`が`false`を返せば有効になっています。

元に戻すときは、`/system/product/overlay/MuseRoomsVolumePanel`のフォルダを削除して再起動してください。

### ジャケット写真

LineageOS 18.1のBluetoothは、初期設定ではジャケット写真（AVRCPのカバーアート）を受け取りません。受け取るには、Bluetoothアプリのリソース`avrcp_controller_enable_cover_art`をtrueにするオーバーレイ（`overlays/bt-coverart/`）を入れます。ジャケット写真が実際に届くかは、スマホがカバーアートを送るかどうかにもよります。

```sh
adb root
adb push MuseRoomsBtCoverArt.apk /data/local/tmp/
adb shell 'mount -o rw,remount / &&
  rm -rf /system/product/overlay/EchoMuseBtCoverArt &&
  mkdir -p /system/product/overlay/MuseRoomsBtCoverArt &&
  cp /data/local/tmp/MuseRoomsBtCoverArt.apk /system/product/overlay/MuseRoomsBtCoverArt/ &&
  chmod 755 /system/product/overlay/MuseRoomsBtCoverArt &&
  chmod 644 /system/product/overlay/MuseRoomsBtCoverArt/MuseRoomsBtCoverArt.apk &&
  chcon -R u:object_r:system_file:s0 /system/product/overlay/MuseRoomsBtCoverArt &&
  mount -o ro,remount /'
adb reboot
```

`rm -rf`の行は、MuseRoomsの0.2.2より前のバージョンで使っていた古い名前（`EchoMuseBtCoverArt`）の同じオーバーレイを消します。

再起動のあと、`adb shell dumpsys bluetooth_manager | grep "Cover Artwork"`が`True`を返せば有効になっています。元に戻すときは、`/system/product/overlay/MuseRoomsBtCoverArt`のフォルダを削除して再起動してください。

それでもジャケット写真が出ず、ログに`Failed to find provider info for com.android.bluetooth.avrcpcontroller.AvrcpCoverArtProvider`と出るときは、カバーアートを渡すコンテンツプロバイダーが無効のままです。次のコマンドで有効にします。この設定は再起動しても残ります。実行するとBluetoothアプリが再起動するので、Bluetoothの接続は一度切れます。

```sh
adb root
adb shell pm enable com.android.bluetooth/.avrcpcontroller.AvrcpCoverArtProvider
adb unroot
```

## 必要なときだけ：MuseRoomsをシステムアプリにする

MuseRoomsの「自動でつなぐ」（設定したスマホに、Echo Showから接続を求める）は、MuseRoomsをシステムアプリとして入れたときだけ使えます。MuseRoomsをシステムアプリとして入れるには、`scripts/install-system-app.sh`を使います。`adb root`が使えるuserdebugのビルドが必要です。この端末向けのLineageOS 18.1は、これに当たります。APKは、入っているMuseRoomsと同じ証明書で署名されている必要があります。スクリプトがこれを確かめるので、設定とペアリングはそのまま残ります。

```sh
scripts/install-system-app.sh muse-rooms-vX.Y.Z.apk
```

スクリプトは、`/system`に次の3つのファイルを置いて、Echo Showを再起動します。

- `/system/priv-app/MuseRooms/MuseRooms.apk`：アプリ本体です。
- `/system/etc/permissions/privapp-permissions-muserooms.xml`：ほかの機器へ接続を求めるための権限`BLUETOOTH_PRIVILEGED`を許可します。
- `/system/etc/sysconfig/muserooms-hiddenapi.xml`：Android 11の公開SDKに含まれないBluetoothのメソッド（非SDKインターフェース）を、MuseRoomsにだけ使えるようにします。

このLineageOSは、システムアプリが許可リストにない特権権限を求めると起動しません。そのため、APKが`BLUETOOTH_PRIVILEGED`のほかに特権権限を求めていたら、スクリプトは何も変えずに止まります。Museとの会話中も止まります。

再起動のあと、`adb shell dumpsys package io.github.muserooms | grep "BLUETOOTH_PRIVILEGED: granted=true"`で1行が表示されれば、入っています。アプリの更新の確認からのアップデートは、これまでどおり入ります。

通常のアプリに戻すには、`scripts/install-system-app.sh --revert`を実行します。先に同じAPKを通常のアプリとして入れてから、3つのファイルを消して再起動するので、設定は残ります。

`install-system-app.sh`は、APKを確かめるのにAndroid SDKのbuild-tools（`apksigner`、`aapt2`）を使います。

## 必要なときだけ：WebViewを新しくする

新しいWebViewにするには、Google製のAndroid System WebViewのAPK（armeabi-v7a、Android 10以降に対応したもの）を用意して、`scripts/install-webview.sh <APK>`を実行します。スクリプトは、APKの署名の証明書が、端末のOSがGoogle WebViewとして信頼している証明書と一致するときだけ入れます。信頼している証明書は、そのつど端末から読みます。確かめるのに、Android SDKのbuild-tools（`apksigner`、`aapt2`）を使います。Museとの会話中は、何も変えずに止まります。一致しないAPKは、OSがWebViewとして使わないうえ、改ざんされているおそれもあります。この端末にはPlayストアがないので、更新は自動では届きません。新しいバージョンが出たら、同じ手順で入れ直してください。元に戻すときは`scripts/install-webview.sh --revert`を実行します。

## キオスクを止める、やめる

キオスクは、ADBからだけ止められます。画面の操作では止められません。

| すること | コマンドの`-a`に渡す値 |
| --- | --- |
| 一時的に止める（デバイスオーナーのまま） | `io.github.muserooms.ACTION_KIOSK_OFF` |
| もう一度始める | `io.github.muserooms.ACTION_KIOSK_ON` |
| やめる（デバイスオーナーを外す） | `io.github.muserooms.ACTION_KIOSK_REMOVE_OWNER` |

```sh
adb shell am broadcast -n io.github.muserooms/io.github.muserooms.service.AdminCommandReceiver -a io.github.muserooms.ACTION_KIOSK_OFF
```

### ふつうのAndroidに戻す

キオスクをやめて、ほかのアプリも使えるようにする手順です。MuseRoomsのペアリングと設定は残ります。

```sh
adb shell am broadcast -n io.github.muserooms/io.github.muserooms.service.AdminCommandReceiver -a io.github.muserooms.ACTION_KIOSK_REMOVE_OWNER
adb shell pm enable com.android.launcher3
adb reboot
```

`OK: device owner removed`と出れば、デバイスオーナーから外れています。2行目は、無効にしていた標準のランチャーを戻します。上のボタン、ふちの帯、音量パネル、ジャケット写真の設定は残ります。これも戻すときは、それぞれの節の「元に戻すとき」を参照してください。

MuseRoomsをアンインストールするときも、先にこの手順を行います。デバイスオーナーのアプリは、アンインストールできません。
