# MuseRooms Echo

[日本語](docs/ja/README.md)

How to turn an Echo Show 5 into a smart display that talks with [Muse](https://muse.ai/), an AI. It uses an app called [MuseRooms](https://github.com/muserooms/android).

| | | |
| --- | --- | --- |
| ![Standby screen](https://raw.githubusercontent.com/muserooms/android/main/docs/images/home.jpg) | ![Talking with Muse](https://raw.githubusercontent.com/muserooms/android/main/docs/images/call.jpg) | ![Music from your phone](https://raw.githubusercontent.com/muserooms/android/main/docs/images/music.jpg) |
| Standby screen | Talking with Muse | Music from your phone |

## What MuseRooms gives you

- Say "Hey Muse" or tap the screen to talk with Muse hands-free. The conversation shows as captions.
- The standby screen shows the room of Muse's avatar and a clock. Muse can also make widgets for it, such as a news summary.
- Play music from your phone on the Echo Show, and ask by voice for "next song" or "volume down".
- An iPhone's incoming calls and notifications can show on the screen.

See the MuseRooms [user guide](https://github.com/muserooms/android/blob/main/docs/user-guide.md) for more.

## Before you start

MuseRooms cannot be installed on an Echo Show as you buy it. You replace the OS inside, Amazon's, with **LineageOS**, which is based on Android.

- **Which models work:** the Echo Show 5, 1st and 2nd generation. The model number on the bottom tells them apart.

  | Generation | Model number | Name used in these steps |
  | --- | --- | --- |
  | 1st (2019) | H23K37 | `checkers` |
  | 2nd (2021) | C76N8S | `cronos` |

- **The bootloader must be unlocked.** This is what lets you replace the OS. How to do it is not covered here; see the XDA pages ([1st generation](https://xdaforums.com/t/unlock-root-twrp-unbrick-amazon-echo-show-5-1st-gen-2019-checkers.4762900/), [2nd generation](https://xdaforums.com/t/unlock-root-twrp-unbrick-amazon-echo-show-5-2nd-gen-2021-cronos.4772596/)). Other people publish them, and we cannot support what they describe.
- **Do not connect it to Wi-Fi until it is unlocked.** An automatic update from Amazon can make unlocking impossible.
- **Alexa will no longer work,** and the data on the device is erased.
- **If something fails, the device may no longer start.** You do this at your own risk.
- **You need a computer (Windows, Mac or Linux) and a USB cable,** and the Muse app on your phone.

## The steps

Go from top to bottom. [Set it up for the first time](docs/setup.md) explains steps 2 to 5 one by one.

1. Unlock the Echo Show (see the links in [Before you start](#before-you-start)).
2. [Install LineageOS](docs/setup.md#1-install-lineageos).
3. [Turn on USB debugging](docs/setup.md#2-turn-on-usb-debugging).
4. [Install MuseRooms](docs/setup.md#3-install-muserooms).
5. [Connect it to Muse](docs/setup.md#4-connect-it-to-muse). **Now you can talk with Muse.**

### Extra: make it a kiosk

Once you can talk with Muse, you can also make the Echo Show a machine only for Muse (a kiosk). MuseRooms works without this.

- The screen is always MuseRooms; Android's home screen and notifications do not appear.
- New versions of MuseRooms install by themselves at night.
- When family or guests touch it, they are less likely to change settings or reset it.

It takes one command on the computer. See [Make it a kiosk](docs/kiosk.md).

### Extra: take the iPhone's calls (1st generation only)

After making it a kiosk, you can also answer your iPhone's calls on the Echo Show and talk there. You can call people too, record a call and ask Muse to summarise it.

This changes parts of Android's Bluetooth, and it can be put back. See [Take the iPhone's calls on the Echo Show](docs/calls.md).

## After you start using it

| What you want to do | Page |
| --- | --- |
| Learn how to use it | [MuseRooms user guide](https://github.com/muserooms/android/blob/main/docs/user-guide.md) |
| Move to a new version | [Update](docs/update.md) |
| Make it a machine only for Muse | [Make it a kiosk](docs/kiosk.md) |
| Take the iPhone's calls | [Take the iPhone's calls on the Echo Show](docs/calls.md) |
| Stop the kiosk, or change one setting at a time | [Manual steps](docs/manual.md) |

## License

[MIT](LICENSE)
