# Take the iPhone's calls on the Echo Show

[日本語](ja/calls.md)

How to answer calls to your iPhone on the Echo Show, and talk with its microphone and speaker. First [make it a kiosk](kiosk.md). Your pairing and settings stay.

> [!WARNING]
> This changes parts of Android's Bluetooth. If it goes wrong, Bluetooth or the sound may not work until you [put it back](#put-it-back). It was tested on a single Echo Show 5 (1st generation). You do this at your own risk.

## What you can do then

- **Answer or decline.** When the phone rings, the screen shows the caller's name or number and a button to answer.
- **Call someone.** Ask Muse, "Call ...". The screen asks before every call.
- **During a call,** mute, record or hang up. "Use iPhone" moves the call to the iPhone.
- **Talk to Muse during a call.** Say "Hey Muse", and the call is put on hold. The other person does not hear you meanwhile.
- **Record and summarise calls.** After recording one, ask Muse, "Summarise the call I just had". The last 5 recordings stay on the device, for 24 hours, and go to Muse only when you allow it.

**It cannot make emergency calls.** Use the iPhone for them.

Tell the other person when you record. In some places you need their consent.

## What you need

| | |
| --- | --- |
| Model | An Echo Show 5, 1st generation (`checkers`). The 2nd is not supported yet: the Bluetooth files to change differ between the models, and those of the 2nd have not been studied. |
| LineageOS | v0.9 for `checkers`, as in [Set it up for the first time](setup.md#download-the-file). With any other build the script stops and changes nothing. |
| MuseRooms | A release, 0.3.4 or later, set up as a kiosk. |
| Phone | An iPhone. Android phones have not been tested. |

## Steps

1. Open "Android settings" in MuseRooms' settings. In "System" > "Advanced" > "Developer options", turn on "Rooted debugging".
2. Connect the Echo Show to the computer by USB, then paste this line and run it.

   Mac and Linux (Terminal):

   ```sh
   curl --proto '=https' --tlsv1.2 -fLO https://github.com/muserooms/echo/releases/latest/download/setup-calls.sh && sh setup-calls.sh
   ```

   Windows (PowerShell):

   ```powershell
   curl.exe --proto '=https' --tlsv1.2 -fLO https://github.com/muserooms/echo/releases/latest/download/setup-calls.ps1; if ($?) { powershell -ExecutionPolicy Bypass -File setup-calls.ps1 }
   ```

3. It shows what it checked. With any `NG` it ends without changing anything. When everything is `OK`, it asks `Go on? [y/N]`: type `y` and press Enter.
4. It asks `Turn Rooted debugging off? [Y/n]`. Press Enter to turn it off again.
5. The Echo Show restarts. When you see `Done.`, it is finished.

## On the iPhone

1. In "Settings" > "Bluetooth", see whether the Echo Show is connected. If not, tap its name.
2. Open the "i" beside it and turn on "Sync Contacts". This is for the names and photos of callers.
3. Disconnect Bluetooth and connect it again: turning the setting on does not send the contacts by itself. They arrive 1 to 2 minutes after it connects.

Call the iPhone from another phone. If the Echo Show shows a button to answer, it works.

## If something goes wrong

| What you see | What to do |
| --- | --- |
| `is not the one this was made for` | This is another build of LineageOS. The script cannot be used with it. |
| `does not run as a kiosk` | [Make it a kiosk](kiosk.md) first. |
| `This MuseRooms is too old` | Update it under "Update" in MuseRooms' settings. |
| `Rooted debugging is off` | Turn on "Rooted debugging", step 1. |
| `may be on: end it first` | End the conversation with Muse or the phone call, then run it again. |
| `Calls are not ready` | [Put it back](#put-it-back). |
| No button to answer when the phone rings | Connect the Echo Show again in the iPhone's Bluetooth settings. |
| You answered, but the voice comes from the iPhone | Choose the Echo Show under "Audio" on the iPhone's call screen. |
| A number but no name | See 2 and 3 in [On the iPhone](#on-the-iphone). |
| A howling sound | It happens when the other phone is in the same room. Move apart. |

If the device is not found, or you see `unauthorized`, see [If something goes wrong](setup.md#if-something-goes-wrong) in the first setup.

## Put it back

Turn on "Rooted debugging" and run the same script like this, in the folder you downloaded it to.

Mac and Linux:

```sh
sh setup-calls.sh --undo
```

Windows:

```powershell
powershell -ExecutionPolicy Bypass -File setup-calls.ps1 -Undo
```

It puts the original bytes back into the files it changed, checks that they are the original files again, and restarts. Calls are then taken on the iPhone only. MuseRooms keeps its pairing and settings.

**Put it back before you write a new LineageOS, too.** Otherwise the pairing and settings can be lost.

## What the script changes

No file of Amazon or MediaTek is handed out: the files on your own Echo Show are changed in place. A file whose checksum is not the expected one is left alone. If a step fails, everything is put back.

| What | |
| --- | --- |
| `MuseRoomsHfpClient`, `MuseRoomsVoiceCapable` and `MuseRoomsPbapClient` in `/system/product/overlay` | Static overlays that turn on Android's hands-free side and the receiving of contacts. |
| Bluetooth services | The hands-free and contacts services are turned on; the one that hands calls to Android's own phone app is turned off. |
| `/vendor/lib/modules/mt76x8_bt.ko` | 1 byte in the Bluetooth driver: the sound of a call goes to the sound devices (I2S) at 16 kHz. |
| `/system/lib/libbluetooth.so` | 6 bytes: the Bluetooth chip decodes the wide-band sound (mSBC). |
| `/system/bin/callaudio` and `/system/etc/init/callaudio.rc` | A service that carries the sound of a call between the Bluetooth chip and MuseRooms. Its source is in [`callaudio/`](../callaudio). It refuses everyone but MuseRooms. |
| MuseRooms | Becomes a [system app](manual.md#optional-muserooms-as-a-system-app), which it needs to handle calls, and may read the contacts and the call history. The screen still asks before Muse gets any of them. |

The part that runs on the device is [`scripts/calls-device.sh`](../scripts/calls-device.sh).

You can also check that the script was built by this repository's GitHub Actions. With the [GitHub CLI](https://cli.github.com/), run this before you use it. On Windows, write `setup-calls.ps1` instead.

```sh
gh attestation verify setup-calls.sh -R muserooms/echo
```
