# Changelog

All notable changes to this repository are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Releases are on
[GitHub Releases](https://github.com/muserooms/echo/releases).

## [Unreleased]

## [0.2.0] - 2026-12-29

- `setup-calls.sh` and `setup-calls.ps1` let an Echo Show 5 (1st generation) take the iPhone's calls, on top of the
  kiosk: answering, calling, and talking through its microphone and speaker. They turn on Android's hands-free and
  contacts parts, make MuseRooms a system app, add `callaudio`, which carries the sound of a call, and change 7 bytes
  in the Bluetooth driver and library of the device, only when those are exactly the ones of LineageOS 18.1 v0.9 for
  `checkers`. `--undo` (`-Undo`) puts everything back. See `docs/calls.md`.
- The source of `callaudio` and of the three overlays for calls.
- `setup-kiosk.sh` no longer shows a line for every file it copies.

## [0.1.5] - 2026-12-28

- Documents: how to go back from the kiosk to ordinary Android (the standard home app has to be turned
  on again), sending the SDK token from the computer, the pairing steps as the screen shows them, and
  what is not tested on the 2nd generation or does not run on Windows.

## [0.1.4] - 2026-12-28

- `setup-kiosk.ps1` sets up the kiosk from Windows, with the same checks as `setup-kiosk.sh`. It runs in
  the Windows PowerShell that comes with Windows. The documents show the commands for Windows too.
- `setup-kiosk.sh` waits until adb has become root before it decides that Rooted debugging is off.
- Both setup scripts are tested against a pretend Echo Show on Linux, macOS and Windows.

## [0.1.3] - 2026-12-28

- `setup-kiosk.sh` downloads what it needs, so setting up is one line in a terminal.
- `setup-kiosk.sh` checks everything before it starts (the model, LineageOS, USB and rooted debugging,
  accounts, another managing app, free space, a conversation in progress), lists every problem at once,
  and changes nothing unless all of them pass.
- `setup-kiosk.sh` is stricter about what it installs. It downloads over HTTPS only, accepts only the
  overlays it was released with (their checksums are written into it), and gives MuseRooms control of
  the device only after checking that Android verified it as signed with the MuseRooms release
  certificate.
- `setup-kiosk.sh` asks at the end whether to turn "Rooted debugging" off, and checks that the Echo
  Show came back after the restart.
- Release files carry a GitHub build attestation: `gh attestation verify <file> -R muserooms/echo`.
- The documents are rewritten for someone who has just bought an Echo Show: one path from LineageOS to
  talking with Muse ([set it up](docs/setup.md)), then the kiosk as an extra
  ([make it a kiosk](docs/kiosk.md)), and [updates](docs/update.md) and
  [manual steps](docs/manual.md) for later.

## [0.1.2] - 2026-12-28

- The README is now a guide from an unlocked device to a working kiosk: LineageOS, USB debugging,
  MuseRooms, pairing, updates and what to do when a step fails. Installing and updating LineageOS
  is in a page of its own.
- `setup-kiosk.sh` can run again on a device that is already a kiosk: it asked for the device owner
  with a command Android 11 does not have, and stopped there.

## [0.1.1] - 2026-12-28

- The overlays are built against Android 11 (API 30), the platform the Echo Show runs, instead of
  the newest platform on the build machine. `build.sh` takes `ANDROID_JAR` to choose one.

## [0.1.0] - 2026-12-28

- `setup-kiosk.sh` sets up an Echo Show running LineageOS as a MuseRooms kiosk in one command: it
  installs the newest MuseRooms (checked against its release's SHA256SUMS), makes it the device
  owner, turns off the stock launcher, sets up the top button, removes the edge bars and the
  Android volume panel, turns on cover art, and restarts the device.
- The three system overlays (`MuseRoomsNoBars`, `MuseRoomsVolumePanel`, `MuseRoomsBtCoverArt`) are
  built by CI and attached to each release, so setting up needs only `adb` and `curl`.
- The device-side scripts and steps move here from
  [muserooms/android](https://github.com/muserooms/android): `install-system-app.sh`,
  `install-webview.sh`, `set-sdk-token.sh` and `set-sdk-token.ps1`, and the manual steps in
  [docs/manual.md](docs/manual.md).

[Unreleased]: https://github.com/muserooms/echo/compare/v0.2.0...HEAD
[0.2.0]: https://github.com/muserooms/echo/compare/v0.1.5...v0.2.0
[0.1.5]: https://github.com/muserooms/echo/compare/v0.1.4...v0.1.5
[0.1.4]: https://github.com/muserooms/echo/compare/v0.1.3...v0.1.4
[0.1.3]: https://github.com/muserooms/echo/compare/v0.1.2...v0.1.3
[0.1.2]: https://github.com/muserooms/echo/compare/v0.1.1...v0.1.2
[0.1.1]: https://github.com/muserooms/echo/compare/v0.1.0...v0.1.1
[0.1.0]: https://github.com/muserooms/echo/releases/tag/v0.1.0
