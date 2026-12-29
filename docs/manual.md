# Manual steps

[日本語](ja/manual.md)

`setup-kiosk.sh` (on Windows, `setup-kiosk.ps1`) does the steps on this page for you. Use this page to do one by hand, to check one, or to undo it. Each starts from an Echo Show running LineageOS with MuseRooms installed, connected over USB with USB debugging on. The overlay APKs are in each [release](https://github.com/muserooms/echo/releases); to build one yourself, run `overlays/<name>/build.sh <out-dir>` (needs the Android SDK build-tools and a platform).

The commands are for Terminal on Mac and Linux. Run the scripts in `scripts/` in a `git clone` of this repository. On Windows, the commands of "The system side" and the shell scripts in `scripts/` do not work as they are (they need something like WSL).

## Make MuseRooms the device owner

This is the core of the kiosk. When MuseRooms is the device owner (the app that manages the device), MuseRooms does the following:

- Locks the screen to MuseRooms (you can still move to the Android Settings app).
- Makes MuseRooms the home app.
- Hides the status bar, notifications, the lock screen and the power menu.
- Blocks factory reset, safe mode, adding and switching users, and allowing apps from unknown sources in the Android settings. ADB still works.

You can make an app the device owner only when the device has no accounts (Google or others). If there is an account, the command below fails.

```sh
adb shell dpm set-device-owner io.github.muserooms/.kiosk.KioskAdminReceiver
adb shell am start -n io.github.muserooms/io.github.muserooms.ui.MainActivity
```

You can open the Android settings from "Android settings" in MuseRooms's settings. Use it for things like Wi-Fi settings.

## Turn off the standard launcher

MuseRooms is registered as the device's home app. But if the standard Android launcher (`com.android.launcher3`) is installed, the app switcher comes to the front when MuseRooms stops for a moment. This happens when you reinstall the app, for example.

This device is used as a dedicated machine, so we turn off the standard launcher. With it turned off, MuseRooms restarts right away even if it stops.

```sh
adb shell pm disable-user --user 0 com.android.launcher3
```

To undo this, run `adb shell pm enable com.android.launcher3`.

## The system side

The steps from here change the device's system area. Turn on "Rooted debugging" in Developer options, so that `adb root` works. If you set up the device again, do these steps again.

`Device or resource busy` may appear. Only the last line, which makes the area read-only again, failed; the restart does it.

### The top button rests the screen

This is made for the button of the 1st generation (`checkers`). It is not tested on the 2nd (`cronos`), where it may do nothing.

1. Turn on "Rooted debugging" in Developer options.
2. Run the commands below, then restart the device.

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

To check that the setting took effect, run `adb shell dumpsys input | grep -A3 gating`. If it shows `KeyLayoutFile: /data/system/devices/keylayout/gating.kl`, it took effect.

To undo it, delete this file and restart the device.

### Remove the bars at the top and bottom edges

Even in full screen, swiping from the top or bottom edge makes Android's status bar and navigation bar show for a moment as empty bars. The app cannot stop this, so we set the bar heights to 0 on the system side.

| Bar | How |
| --- | --- |
| Top (status bar) | Put an overlay that sets the height to 0 (`overlays/nobars/`) in `/system/product/overlay/MuseRoomsNoBars/`. |
| Bottom (navigation bar) | The gesture navigation overlay takes priority, so the overlay above alone does not remove it. Turn off LineageOS's "Navigation hint" setting, which turns on the overlay that LineageOS already has for setting the bottom bar height to 0 (nohint). |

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

The `rm -rf` line removes the same overlay under its old name (`EchoMuseNoBars`), which MuseRooms versions before 0.2.2 used.

To check that it took effect, run `adb shell dumpsys window | grep "InsetsSource type=ITYPE_"`. If the frame height of the status bar and the navigation bar is 0, it took effect.

To undo it, delete the overlay folder, set `navigation_bar_hint` back to 1, and restart the device.

### The Android volume panel

When you change the volume on the phone, the Echo Show's volume changes too, and MuseRooms shows its volume display on the screen. At this point, Bluetooth on LineageOS 18.1 also shows Android's volume panel, so the two overlap. To stop Android's volume panel from showing, install the overlay (`overlays/volume-panel/`) that sets the SystemUI resource `enable_volume_ui` to false. The headphone volume warning still shows.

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

The `rm -rf` line removes the same overlay under its old name (`EchoMuseVolumePanel`), which MuseRooms versions before 0.2.2 used.

After the restart, if `adb shell cmd overlay lookup com.android.systemui com.android.systemui:bool/enable_volume_ui` returns `false`, the overlay is working.

To undo it, delete the folder `/system/product/overlay/MuseRoomsVolumePanel` and restart the device.

### Cover art

By default, Bluetooth on LineageOS 18.1 does not receive cover art (AVRCP cover art). To receive it, install the overlay (`overlays/bt-coverart/`) that sets the Bluetooth app's resource `avrcp_controller_enable_cover_art` to true. Whether cover art actually arrives also depends on whether the phone sends it.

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

The `rm -rf` line removes the same overlay under its old name (`EchoMuseBtCoverArt`), which MuseRooms versions before 0.2.2 used.

After the restart, if `adb shell dumpsys bluetooth_manager | grep "Cover Artwork"` returns `True`, the overlay is working. To undo it, delete the folder `/system/product/overlay/MuseRoomsBtCoverArt` and restart the device.

If cover art still does not show and the log says `Failed to find provider info for com.android.bluetooth.avrcpcontroller.AvrcpCoverArtProvider`, the content provider that passes the cover art is still disabled. Enable it with the commands below. This setting stays after a restart. Running it restarts the Bluetooth app, so connected devices disconnect once.

```sh
adb root
adb shell pm enable com.android.bluetooth/.avrcpcontroller.AvrcpCoverArtProvider
adb unroot
```

## Optional: MuseRooms as a system app

MuseRooms' "Connect automatically" setting (the Echo Show asks the phone you set to connect) needs MuseRooms installed as a system app. `scripts/install-system-app.sh` installs MuseRooms as a system app. It needs a userdebug build that allows `adb root`, such as the LineageOS 18.1 build for this device. The APK must be signed with the same certificate as the MuseRooms already installed; the script checks this, so your settings and pairing stay.

```sh
scripts/install-system-app.sh muse-rooms-vX.Y.Z.apk
```

The script adds three files to `/system` and restarts the Echo Show:

- `/system/priv-app/MuseRooms/MuseRooms.apk`: the app.
- `/system/etc/permissions/privapp-permissions-muserooms.xml`: grants `BLUETOOTH_PRIVILEGED`, the permission for asking other machines to connect.
- `/system/etc/sysconfig/muserooms-hiddenapi.xml`: lets MuseRooms, and only MuseRooms, use the Bluetooth methods that Android 11 keeps out of the public SDK.

This build of LineageOS does not start if a system app asks for a privileged permission that is not on the allowlist. The script stops before changing anything if the APK asks for any privileged permission other than `BLUETOOTH_PRIVILEGED`. It also stops while a conversation with Muse is in progress.

After the restart, if `adb shell dumpsys package io.github.muserooms | grep "BLUETOOTH_PRIVILEGED: granted=true"` prints a line, it worked. Updates from the app's own update check install as before.

To make it an ordinary app again, run `scripts/install-system-app.sh --revert`. It installs the same APK as an ordinary app first, so your settings stay, then removes the three files and restarts.

`install-system-app.sh` checks the APK with the Android SDK build-tools (`apksigner`, `aapt2`).

## Optional: a newer WebView

To use a newer WebView, get Google's Android System WebView APK (armeabi-v7a, for Android 10 or later) and run `scripts/install-webview.sh <APK>`. The script installs it only when the APK's signing certificate matches a certificate that the device's OS trusts as Google WebView. The script reads the trusted certificates from the device each time. It checks this with the Android SDK build-tools (`apksigner`, `aapt2`). During a conversation with Muse, it stops without changing anything. An APK that does not match is not used as WebView by the OS, and it may also have been tampered with. This device has no Play Store, so updates do not arrive by themselves. When a new version comes out, install it again with the same steps. To go back, run `scripts/install-webview.sh --revert`.

## Pause or stop the kiosk

You can stop the kiosk only over ADB. You cannot stop it from the screen.

| What to do | Value to pass to `-a` in the command |
| --- | --- |
| Pause it (stays device owner) | `io.github.muserooms.ACTION_KIOSK_OFF` |
| Start it again | `io.github.muserooms.ACTION_KIOSK_ON` |
| Stop it for good (removes the device owner) | `io.github.muserooms.ACTION_KIOSK_REMOVE_OWNER` |

```sh
adb shell am broadcast -n io.github.muserooms/io.github.muserooms.service.AdminCommandReceiver -a io.github.muserooms.ACTION_KIOSK_OFF
```

### Go back to ordinary Android

This ends the kiosk, so that you can use other apps too. MuseRooms' pairing and settings stay.

```sh
adb shell am broadcast -n io.github.muserooms/io.github.muserooms.service.AdminCommandReceiver -a io.github.muserooms.ACTION_KIOSK_REMOVE_OWNER
adb shell pm enable com.android.launcher3
adb reboot
```

`OK: device owner removed` means MuseRooms is no longer the device owner. The second line brings back the standard launcher. The settings for the top button, edge bars, volume panel and cover art stay; to undo them too, see "To undo" in each section.

Do this before you uninstall MuseRooms as well: a device owner app cannot be uninstalled.
