# Install or update LineageOS

[日本語](ja/lineageos.md)

How to install LineageOS 18.1 (Android 11) on an unlocked Echo Show 5, and how to move to a newer build. Rooting (unlocking the bootloader) is not covered.

> [!WARNING]
> If replacing the OS fails, the Echo Show may no longer start. You do this at your own risk. Do not unplug the power or the USB cable until writing has finished.

## Get ready: download the file

LineageOS here means the unofficial builds published by [amazon-oss](https://github.com/amazon-oss/releases/releases). Choose **the file for your generation**. Files for other models do not work.

| Echo Show 5 | File name ends in | Newest as of December 2026 | Details |
| --- | --- | --- | --- |
| 1st generation (2019) | `checkers.zip` | [v0.9](https://github.com/amazon-oss/releases/releases/tag/lineage-18.1-checkers-v0.9) | [XDA](https://xdaforums.com/t/rom-unofficial-11-checkers-lineageos-18-1-for-the-amazon-echo-show-5-2019.4763475/) |
| 2nd generation (2021) | `cronos.zip` | [v0.6](https://github.com/amazon-oss/releases/releases/tag/lineage-18.1-cronos-v0.6) | [XDA](https://xdaforums.com/t/rom-unofficial-11-cronos-lineageos-18-1-for-the-amazon-echo-show-5-2021.4772598/) |

MuseRooms is tested on v0.9 for the 1st generation.

After downloading, check that the file is intact. If the text this command prints is the same as the `sha256sum` on the download page, it is fine. If not, download it again.

```sh
shasum -a 256 lineage-18.1-*.zip
```

## Install it for the first time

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

Go back to the [README](../README.md#1-install-lineageos) and carry on.

## Update it

How to move to a newer build of the same LineageOS 18.1. No data is erased, so MuseRooms' pairing and settings stay.

1. Download and check the new file as in "Get ready".
2. Only if you made MuseRooms a system app, make it an ordinary app again first. Otherwise its pairing and settings may be lost. Run the script in a `git clone` of this repository.

   ```sh
   scripts/install-system-app.sh --revert
   ```

3. Connect the Echo Show to power and to the computer, and start TWRP with:

   ```sh
   adb reboot recovery
   ```

4. Choose Advanced → ADB Sideload and send the new file as in step 5 of "Install it for the first time". **Do not run Format Data.**
5. Check that there is no error, and choose Reboot System.
6. When MuseRooms has started, run the [kiosk setup](../README.md#3-install-muserooms-and-make-it-a-kiosk) again on the computer. Rewriting the OS removes the settings for the screen edges, volume and cover art.

   ```sh
   sh setup-kiosk.sh
   ```

7. If you used the system app or a newer WebView, install them again with the [manual steps](manual.md).

Moving from LineageOS 18.1 to a different version may not keep your data with these steps. Follow the download page's instructions.

## If something goes wrong

| Problem | What to do |
| --- | --- |
| `adb sideload` does not find the device | Check that ADB Sideload is started in TWRP, and plug the cable in again. When `adb devices` shows `sideload`, you can send the file. |
| An error appears while writing | Do not restart. Check that the file is for your generation and that its `sha256sum` matches. If you cannot find the cause, note the error and look it up on the XDA page. |
