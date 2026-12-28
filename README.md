# MuseRooms Echo

[日本語](docs/ja/README.md)

Sets up an Echo Show 5 as a machine only for Muse, with [MuseRooms](https://github.com/muserooms/android), in one command. This repository holds the device side: the setup script, the system overlays it installs, and the manual steps. The app itself is in [muserooms/android](https://github.com/muserooms/android).

## Before you start

- An Echo Show 5, 1st (`checkers`) or 2nd (`cronos`) generation, already running LineageOS (Android 11 or later). How to unlock it and install LineageOS is outside the scope of this repository.
- In Developer options, turn on USB debugging and "Rooted debugging".
- No Google or other account on the device (MuseRooms becomes the device owner).
- A computer with `adb` ([Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools)) and `curl`.

## Set it up

1. Download every file of the newest [release](https://github.com/muserooms/echo/releases) into one folder: `setup-kiosk.sh`, the three overlay APKs and `SHA256SUMS`.
2. Connect the Echo Show by USB and run:

   ```sh
   sh setup-kiosk.sh
   ```

The script checks every file, downloads the newest MuseRooms from its releases and checks it against their `SHA256SUMS`, sets up the device and restarts it. It stops at the first step that fails and says why. You can run it again; steps already done are skipped. To install a MuseRooms APK you already have, give it: `sh setup-kiosk.sh muse-rooms-vX.Y.Z.apk`.

When the Echo Show starts, MuseRooms shows its setup: add your SDK token and pair it with the Muse app (see [Install](https://github.com/muserooms/android/blob/main/docs/install.md#setup-and-pairing) in the app's documents).

## What it changes

| Step | What it does |
| --- | --- |
| MuseRooms | Installs or updates the app, and lets it show over other apps. |
| Device owner | MuseRooms becomes the device owner: the screen stays on MuseRooms, it is the home app, and the status bar, notifications, lock screen and power menu stay away. Android's settings can no longer reset the device, start safe mode, add users or allow unknown apps. ADB still works. |
| Stock launcher | Turned off, so MuseRooms comes straight back if it stops for a moment. |
| Top button | A short press on the microphone button on top rests the screen. |
| Edge bars | No empty status bar or navigation bar when you swipe from an edge. |
| Volume panel | Only MuseRooms' volume display shows when the phone changes the volume. |
| Cover art | The phone's music can show its cover art. |

To undo any of it, or to do the steps by hand, see [docs/manual.md](docs/manual.md). The same page covers two optional extras: installing MuseRooms as a system app (for "Connect automatically") and a newer WebView.

## License

[MIT](LICENSE)
