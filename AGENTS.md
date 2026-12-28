# AGENTS.md

The device side of MuseRooms: the one-command kiosk setup, the system overlays and the manual steps.
The app is in [muserooms/android](https://github.com/muserooms/android).

- This repository is public. Never commit a device serial, a MAC address, a phone's name, an SDK
  token, a keystore or a password.
- Code, comments and commit messages are in English. The documents are in English (`README.md`,
  `docs/`) and Japanese (`docs/ja/`); change both in the same commit. The Japanese is plain
  です・ます, with no space between Japanese and English words.
- The app's name is MuseRooms, one word.
- Scripts are POSIX `sh` and pass `shellcheck -s sh`. They stop at the first failure and say why,
  and never touch the device while a MuseRooms conversation is on.
- `setup-kiosk.ps1` is `setup-kiosk.sh` for Windows: change both together. It must run in Windows
  PowerShell 5.1: ASCII only, and no double quotes in what is passed to adb. Run
  `python3 tests/test_setup.py sh` and `... pwsh`; `.github/workflows/test.yml` also runs 5.1.
- `setup-kiosk.sh` must stay safe to run again: each step checks whether it is already done.
- `setup-kiosk.sh` installs only what it has checked: overlay checksums stamped in by
  `scripts/stamp-setup.sh`, HTTPS only, the MuseRooms release certificate, an Echo Show 5. Never
  weaken a check to make a run pass. To try it before a release, stamp a copy into a temporary folder.
  All checks of the device come before the first change; a new requirement goes there too.
- `.github/workflows/release.yml` runs on a `vX.Y.Z` tag: it checks CHANGELOG.md has a
  `## [X.Y.Z]` section, builds the overlays and publishes them with `setup-kiosk.sh`,
  `setup-kiosk.ps1` and `SHA256SUMS`. To release: move Unreleased into a dated section, commit, then push a signed tag.
