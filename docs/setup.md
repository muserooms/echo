# Set it up for the first time

[日本語](ja/setup.md)

From installing LineageOS on an unlocked Echo Show 5 to talking with Muse through MuseRooms. Rooting (unlocking the bootloader) is not covered.

## Overview

| | What you do | Where |
| --- | --- | --- |
| 1 | [Install LineageOS](#1-install-lineageos) | Computer and Echo Show |
| 2 | [Turn on USB debugging](#2-turn-on-usb-debugging) | Echo Show |
| 3 | [Install MuseRooms](#3-install-muserooms) | Computer |
| 4 | [Connect it to Muse](#4-connect-it-to-muse) | Echo Show and phone |

If LineageOS is already installed, start from step 2. After step 4 you can talk with Muse.

## What you need

- An unlocked Echo Show 5 that can start TWRP (the screen used to replace the OS): 1st generation (`checkers`) or 2nd generation (`cronos`).
- A computer (Windows, Mac or Linux). You paste the commands into Terminal on Mac and Linux, or PowerShell on Windows.
- `adb` on the computer: the tool that controls the Echo Show from it. After installing it, open a new window and run `adb version`. When it prints a number, it is ready.

  | Computer | How to install it |
  | --- | --- |
  | Windows | `winget install Google.PlatformTools` |
  | Mac ([Homebrew](https://brew.sh/)) | `brew install --cask android-platform-tools` |
  | Ubuntu, Debian | `sudo apt install adb` |
  | Others | Download it from [Google's page](https://developer.android.com/tools/releases/platform-tools) |

- A USB cable that carries data, and the Echo Show's power adapter.
- A Muse account, and the Muse app on your phone.

## 1. Install LineageOS

This installs LineageOS 18.1 (Android 11).

> [!WARNING]
> If replacing the OS fails, the Echo Show may no longer start. You do this at your own risk. Do not unplug the power or the USB cable until writing has finished.

### Download the file

LineageOS here means the unofficial builds published by [amazon-oss](https://github.com/amazon-oss/releases/releases). Choose **the file for your generation**. Files for other models do not work.

| Echo Show 5 | File name ends in | Newest as of December 2026 | Details |
| --- | --- | --- | --- |
| 1st generation (2019) | `checkers.zip` | [v0.9](https://github.com/amazon-oss/releases/releases/tag/lineage-18.1-checkers-v0.9) | [XDA](https://xdaforums.com/t/rom-unofficial-11-checkers-lineageos-18-1-for-the-amazon-echo-show-5-2019.4763475/) |
| 2nd generation (2021) | `cronos.zip` | [v0.6](https://github.com/amazon-oss/releases/releases/tag/lineage-18.1-cronos-v0.6) | [XDA](https://xdaforums.com/t/rom-unofficial-11-cronos-lineageos-18-1-for-the-amazon-echo-show-5-2021.4772598/) |

MuseRooms is tested on v0.9 for the 1st generation.

After downloading, check that the file is intact. If the text this command prints is the same as the `sha256sum` on the download page, it is fine. If not, download it again.

Mac and Linux:

```sh
shasum -a 256 lineage-18.1-*.zip
```

Windows (upper and lower case do not matter):

```powershell
Get-FileHash lineage-18.1-*.zip
```

### Write it

This erases everything on the Echo Show.

1. Connect the Echo Show to power, and to the computer by USB.
2. Start TWRP on the Echo Show, the way the guide you unlocked it with describes.
3. In TWRP, choose Wipe → Format Data, type `yes` and run it, so that no apps or data of the old OS are left.
4. Go back to TWRP's first screen, choose Advanced → ADB Sideload and start it.
5. On the computer, send the file you downloaded. Replace the file name with yours.

   ```sh
   adb sideload lineage-18.1-20261101-UNOFFICIAL-checkers.zip
   ```

6. Wait a few minutes. Check that the Echo Show's screen shows no error, and choose Reboot System.
7. When the first setup of LineageOS appears, you are done.

### First setup

On the Echo Show's screen, go through the first setup and connect to Wi-Fi. A Google or other account is not needed. If you may make it a [kiosk](kiosk.md) later, do not add one.

## 2. Turn on USB debugging

This lets the computer set up the Echo Show.

1. On the Echo Show, open Settings and choose "About tablet" at the bottom.
2. Tap "Build number" at the bottom 7 times in a row. "You are now a developer!" appears.
3. Go back to Settings and open System → Advanced → Developer options.
4. Turn on "USB debugging". It may already be on.
5. Connect the Echo Show to the computer by USB, and run this on the computer:

   ```sh
   adb devices
   ```

6. When the Echo Show asks "Allow USB debugging?", **check "Always allow from this computer"** and allow it.
7. Run `adb devices` again. When `device` appears next to the number, you are ready.

## 3. Install MuseRooms

1. On the computer, download `muse-rooms-vX.Y.Z.apk` and `SHA256SUMS` from the newest [MuseRooms release](https://github.com/muserooms/android/releases/latest) into a new, empty folder. `X.Y.Z` is a number.
2. In Terminal or PowerShell, go to that folder and check that the file is intact.

   Mac and Linux (`OK` means it is fine):

   ```sh
   shasum -a 256 -c SHA256SUMS
   ```

   Windows (`True` means it is fine):

   ```powershell
   (Get-FileHash muse-rooms-v*.apk).Hash -eq (Get-Content SHA256SUMS).Split()[0]
   ```

3. With the Echo Show still connected, paste and run these three lines.

   Mac and Linux:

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

When MuseRooms appears on the Echo Show's screen, it is installed.

## 4. Connect it to Muse

When MuseRooms starts, it shows its setup on the screen.

1. On a computer or phone, open [gadgets.muse.ai](https://gadgets.muse.ai/settings/sdk-tokens) and make an SDK token (`mgst_…`). Treat it like a password and do not show it to anyone.
2. Register the token on the Echo Show. It is 48 characters long, so sending it from the computer is easiest. With the Echo Show still connected, run this line, paste the token and press Enter. What you paste does not show.

   Mac and Linux:

   ```sh
   curl --proto '=https' --tlsv1.2 -fLO https://raw.githubusercontent.com/muserooms/echo/main/scripts/set-sdk-token.sh && sh set-sdk-token.sh
   ```

   Windows:

   ```powershell
   curl.exe --proto '=https' --tlsv1.2 -fLO https://raw.githubusercontent.com/muserooms/echo/main/scripts/set-sdk-token.ps1; if ($?) { powershell -ExecutionPolicy Bypass -File set-sdk-token.ps1 }
   ```

   You can also type it on the Echo Show, with "Enter on screen".

3. On the Echo Show, press "Next", then "Start" to start pairing. It stays open for 10 minutes.
4. Turn on Bluetooth on your phone. In the Muse app, open Settings > Devices > Developer mode and turn on "Allow community devices".
5. In the Muse app, choose "Add Device" and the `MuseGadget…` shown on the Echo Show's screen. Check the Wi-Fi and go on.
6. On the Echo Show, choose a passcode (4 to 8 digits) for opening the settings. You can also choose "Later".
7. Press "Start".

When the idle screen appears, you are done. Say "Hey Muse" to try it. The MuseRooms [user guide](https://github.com/muserooms/android/blob/main/docs/user-guide.md) explains how to use it.

## Extra: make it a kiosk

You can also keep the Echo Show only for Muse, with the screen always on MuseRooms. Go on to [Make it a kiosk](kiosk.md). You can also just use it as it is.

## If something goes wrong

| Message or problem | What to do |
| --- | --- |
| `adb devices` shows nothing, `No device is connected` | Check that the USB cable carries data, and that "USB debugging" in step 2 is on. Windows may need the [Google USB Driver](https://developer.android.com/studio/run/win-usb). |
| `unauthorized`, `has not allowed this computer` | Allow USB debugging on the Echo Show's screen. If it does not ask, unplug the cable and plug it in again. |
| `adb sideload` does not find the device | Check that ADB Sideload is started in TWRP, and plug the cable in again. When `adb devices` shows `sideload`, you can send the file. |
| An error appears while writing | Do not restart. Check that the file is for your generation and that its `sha256sum` matches. If you cannot find the cause, note the error and look it up on the XDA page. |
