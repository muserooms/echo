# MuseRooms Echo

[日本語](docs/ja/README.md)

The steps and scripts that turn an Echo Show 5 into a machine only for Muse, with [MuseRooms](https://github.com/muserooms/android). MuseRooms starts when the power comes on, and the screen always stays on MuseRooms (a kiosk).

Rooting (unlocking the bootloader) is not covered. This guide starts from an unlocked device and goes on through first use and updates.

## Overview

| | What you do | Where |
| --- | --- | --- |
| 1 | [Install LineageOS](#1-install-lineageos) | Computer and Echo Show |
| 2 | [Turn on USB debugging](#2-turn-on-usb-debugging) | Echo Show |
| 3 | [Install MuseRooms and make it a kiosk](#3-install-muserooms-and-make-it-a-kiosk) | Computer (one command) |
| 4 | [Connect it to Muse](#4-connect-it-to-muse) | Echo Show and phone |

If LineageOS is already installed, start from step 2.

## What you need

- An unlocked Echo Show 5 that can start TWRP (the screen used to replace the OS): 1st generation (`checkers`) or 2nd generation (`cronos`).
- A computer. The script runs in `sh`, so use macOS or Linux.
- `adb` ([Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools)) and `curl` on the computer.
- A USB cable that carries data, and the Echo Show's power adapter.
- A Muse account, and the Muse app on your phone.

## 1. Install LineageOS

Follow "Install it for the first time" in [Install or update LineageOS](docs/lineageos.md). Then, on the Echo Show's screen:

- Go through the first setup and connect to Wi-Fi.
- Do not add a Google or other account. With an account on the device, step 3 cannot make it a kiosk.

## 2. Turn on USB debugging

This lets the computer set up the Echo Show.

1. On the Echo Show, open Settings and choose "About tablet" at the bottom.
2. Tap "Build number" at the bottom 7 times in a row. "You are now a developer!" appears.
3. Go back to Settings and open System → Advanced → Developer options.
4. Turn on "USB debugging". It may already be on.
5. On the same screen, turn on "Rooted debugging".
6. Connect the Echo Show to the computer by USB, and run this on the computer:

   ```sh
   adb devices
   ```

7. When the Echo Show asks "Allow USB debugging?", **check "Always allow from this computer"** and allow it. Once the device is a kiosk, this question may not appear on the screen.
8. Run `adb devices` again. When `device` appears next to the number, you are ready.

## 3. Install MuseRooms and make it a kiosk

1. From the newest [release](https://github.com/muserooms/echo/releases/latest), download these five files into one folder:
   - `setup-kiosk.sh`
   - `MuseRoomsNoBars.apk`, `MuseRoomsVolumePanel.apk` and `MuseRoomsBtCoverArt.apk`
   - `SHA256SUMS`
2. In a terminal on the computer, go to that folder and run:

   ```sh
   sh setup-kiosk.sh
   ```

The script also downloads and installs the newest MuseRooms. At the end it says "Done." and the Echo Show restarts.

If something fails, the script stops there and shows the reason after `ERROR:`. Fix it with [If something goes wrong](#if-something-goes-wrong), then run the same command again.

## 4. Connect it to Muse

After the restart, MuseRooms shows its setup on the screen.

1. On a computer or phone, open [gadgets.muse.ai](https://gadgets.muse.ai/settings/sdk-tokens) and make an SDK token (`mgst_…`). Treat it like a password and do not show it to anyone.
2. Enter the token on the Echo Show's screen.
3. In the Muse app on your phone, open Settings > Devices > Developer mode and turn on "Allow community devices".
4. Add a device in the Muse app, and choose the `MuseGadget…` shown on the Echo Show's screen.
5. On the Echo Show, choose a passcode for opening the settings.

When the idle screen appears, you are done. Say "Hey Muse" to try it. The MuseRooms [user guide](https://github.com/muserooms/android/blob/main/docs/user-guide.md) explains how to use it.

## Updates

| What to update | How |
| --- | --- |
| MuseRooms | A new version installs by itself (at 3:00 by default). To update right away, open "Update" in MuseRooms' settings and press "Check", then "Update". |
| Kiosk setup | Download the new release of this repository and run `sh setup-kiosk.sh` again. Your pairing and settings stay. |
| LineageOS | Follow "Update it" in [Install or update LineageOS](docs/lineageos.md), then run `sh setup-kiosk.sh` again. |

## What the script changes

Some of the settings use root access and some do not.

**Without root access**

| Setting | What changes |
| --- | --- |
| MuseRooms | Installs the app and lets it show over other apps. |
| Device owner | MuseRooms becomes the app that manages the device. The screen stays on MuseRooms, and the status bar, notifications, lock screen and power menu do not appear. Android's settings can no longer reset the device, start safe mode, add users or allow unknown apps. |
| Standard home app | Turned off, so MuseRooms comes straight back if it stops for a moment. |

**With root access** (needs "Rooted debugging")

| Setting | What changes |
| --- | --- |
| Top button | A short press on the microphone button rests the screen. |
| Screen edges | No empty bars appear when you swipe from an edge. |
| Volume | Only MuseRooms' own volume display appears when the volume changes. |
| Cover art | The Echo Show can receive cover art for the music playing on your phone. |

To do the steps one at a time, stop the kiosk or undo a setting, see [Manual steps](docs/manual.md).

## If something goes wrong

| Message or problem | What to do |
| --- | --- |
| `adb devices` shows nothing | Check that the USB cable carries data, and that "USB debugging" in step 2 is on. |
| `adb devices` shows `unauthorized` | Allow USB debugging on the Echo Show's screen. If it does not ask, unplug the cable and plug it in again. |
| `Connect exactly one device` | Leave only the Echo Show connected to the computer. |
| `The device has an account` | On the Echo Show, remove every account in Settings → Accounts. |
| `adb root failed` | Turn on "Rooted debugging" in step 2. |
| `adb install failed` | A MuseRooms you built yourself cannot be replaced. Uninstall it first; its pairing and settings are lost. |
| `A conversation may be on` | End the conversation with Muse, then run it again. |

## License

[MIT](LICENSE)
