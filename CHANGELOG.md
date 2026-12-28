# Changelog

All notable changes to this repository are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Releases are on
[GitHub Releases](https://github.com/muserooms/echo/releases).

## [Unreleased]

## [0.1.2] - 2026-12-28

- The README is now a guide from an unlocked device to a working kiosk: LineageOS, USB debugging,
  MuseRooms, pairing, updates and what to do when a step fails. Installing and updating LineageOS
  is in the new [docs/lineageos.md](docs/lineageos.md).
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

[Unreleased]: https://github.com/muserooms/echo/compare/v0.1.2...HEAD
[0.1.2]: https://github.com/muserooms/echo/compare/v0.1.1...v0.1.2
[0.1.1]: https://github.com/muserooms/echo/compare/v0.1.0...v0.1.1
[0.1.0]: https://github.com/muserooms/echo/releases/tag/v0.1.0
