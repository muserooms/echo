# Make it a kiosk

[日本語](ja/kiosk.md)

How to make the Echo Show a machine only for Muse (a kiosk). First finish [Set it up for the first time](setup.md), so that you can talk with Muse. Your pairing and settings stay.

## What changes

- **The screen is always MuseRooms.** The home screen, lock screen and Android's notifications do not appear.
- **It keeps itself up to date.** New versions of MuseRooms install by themselves at night.
- **The button on top rests the screen.** Press it briefly (tested on the 1st generation).
- **It is safe to touch.** Nothing on the screen leads to the home screen or resets the device.
- **Music can show its cover art.** Whether it appears also depends on the phone and the app.

In return, other apps can no longer be used. Android's settings, such as Wi-Fi, open from MuseRooms' settings. Going back needs a computer ([Go back to ordinary Android](manual.md#go-back-to-ordinary-android)).

## Steps

1. Check that the Echo Show has no Google or other account, in Settings → Accounts. Remove any that are there.
2. Open Settings → System → Advanced → Developer options and turn on "Rooted debugging".
3. Connect the Echo Show to the computer by USB, then paste and run one line.

   Mac and Linux (Terminal):

   ```sh
   curl --proto '=https' --tlsv1.2 -fLO https://github.com/muserooms/echo/releases/latest/download/setup-kiosk.sh && sh setup-kiosk.sh
   ```

   Windows (PowerShell):

   ```powershell
   curl.exe --proto '=https' --tlsv1.2 -fLO https://github.com/muserooms/echo/releases/latest/download/setup-kiosk.ps1; if ($?) { powershell -ExecutionPolicy Bypass -File setup-kiosk.ps1 }
   ```

   `-ExecutionPolicy Bypass` lets this script run this one time. It does not change Windows' settings.

The script downloads what it needs. It goes like this:

1. It checks the computer and the device. If anything shows `NG`, it ends without changing anything.
2. It brings MuseRooms up to date and sets up the kiosk.
3. It asks `Turn Rooted debugging off? [Y/n]`. Press Enter to turn it off again.
4. The Echo Show restarts. When `Done.` appears, it is finished.

If it stops, look up the reason after `NG` or `ERROR:` in [If something goes wrong](#if-something-goes-wrong), fix it, then run the same command again.

## If something goes wrong

| Message | What to do |
| --- | --- |
| `devices are connected` | Leave only the Echo Show connected to the computer. |
| `The device has … account(s)` | On the Echo Show, remove every account in Settings → Accounts. |
| `Rooted debugging is off` | Turn on "Rooted debugging". |
| `not a release build` | A MuseRooms you built yourself is installed. The release cannot replace it, so uninstall it first; its pairing and settings are lost. |
| `A conversation may be on` | End the conversation with Muse, then run it again. |
| `is not the file of release` | The file is damaged or a different one. If overlay APKs are in the same folder as the script, delete them, then run it again. |
| `This is not an Echo Show 5` | Check that the connected device is an Echo Show 5 and has started LineageOS. |
| `not signed with the MuseRooms release certificate` | It may not be the real MuseRooms. Do not use it, and tell us in an [issue](https://github.com/muserooms/echo/issues). |

If the device is not found or shows `unauthorized`, see [If something goes wrong](setup.md#if-something-goes-wrong) in the setup page.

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

To do the steps one at a time, stop the kiosk or undo a setting, see [Manual steps](manual.md).

## Safety

Before it starts, the script checks all of the following. If anything is not right, it lists what is missing and ends without changing the device.

- The computer has `adb` and `curl`, exactly one device is connected, and USB debugging is allowed.
- The device is an Echo Show 5 (`checkers` or `cronos`) running LineageOS (Android 11 or later).
- "Rooted debugging" is on.
- No conversation with Muse is on.
- There is no account on the device, and no other app manages it.
- There is enough free space.

It also checks the files it installs. Every download goes over HTTPS.

- Only overlay APKs that match the checksums written into the script are used.
- The MuseRooms APK is checked against the `SHA256SUMS` of its release. MuseRooms is not given control of the device until the signature Android verified matches the MuseRooms release certificate.

At the end it asks whether to turn "Rooted debugging" off. Press Enter to turn it off. We recommend off: while it is on, a computer you allowed can change anything on the device.

You can also check that the script itself was made by this repository's GitHub Actions. With the [GitHub CLI](https://cli.github.com/), run this before you run the script (on Windows, with `setup-kiosk.ps1`):

```sh
gh attestation verify setup-kiosk.sh -R muserooms/echo
```
