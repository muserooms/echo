# Update

[日本語](ja/update.md)

| What to update | How | What stays |
| --- | --- | --- |
| [MuseRooms](#muserooms) | By itself on a kiosk; otherwise from a computer | Everything |
| [Kiosk setup](#kiosk-setup) (kiosk only) | One command | Everything |
| [LineageOS](#lineageos) | Written with TWRP | Pairing and settings |

## MuseRooms

**Kiosk:** a new version installs by itself (at 3:00 by default). To update right away, open "Update" in MuseRooms' settings and press "Check", then "Update".

**Not a kiosk:** the standby screen says there is a new version. Install the new APK over the old one with the same steps as [Install MuseRooms](setup.md#3-install-muserooms).

## Kiosk setup

Do this when this repository has a new [release](https://github.com/muserooms/echo/releases): follow the steps of [Make it a kiosk](kiosk.md#steps) again. Settings already in place are skipped.

On a kiosk, open "Android settings" in MuseRooms' settings in place of Settings.

## LineageOS

How to move to a newer build of the same LineageOS 18.1. No data is erased, so MuseRooms' pairing and settings stay.

1. Download and check the new file as in [Set it up for the first time](setup.md#download-the-file).
2. If you set it up to [take the iPhone's calls](calls.md), [put that back](calls.md#put-it-back) first. Otherwise MuseRooms' pairing and settings may be lost.
3. Only if you made MuseRooms a system app with `install-system-app.sh`, make it an ordinary app again first. Otherwise its pairing and settings may be lost. Run the script in a `git clone` of this repository.

   ```sh
   scripts/install-system-app.sh --revert
   ```

   This script is for Mac and Linux. Turn on "Rooted debugging" first.

4. Connect the Echo Show to power and to the computer, and start TWRP with:

   ```sh
   adb reboot recovery
   ```

5. Choose Advanced → ADB Sideload and send the new file from the computer. Replace the file name with yours. **Do not run Format Data**: it erases your data.

   ```sh
   adb sideload lineage-18.1-20261101-UNOFFICIAL-checkers.zip
   ```

6. Check that there is no error, and choose Reboot System.
7. For a kiosk, when MuseRooms has started, run the [kiosk setup](#kiosk-setup) again on the computer. Rewriting the OS removes the settings for the screen edges, volume and cover art.
8. If it took the iPhone's calls, [set that up again](calls.md#steps) after that. It works only with the build named on that page.
9. If you used the system app or a newer WebView, install them again with the [manual steps](manual.md).

Moving from LineageOS 18.1 to a different version may not keep your data with these steps. Follow the download page's instructions.
