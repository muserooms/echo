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
- `setup-kiosk.sh` must stay safe to run again: each step checks whether it is already done.
- `.github/workflows/release.yml` runs on a `vX.Y.Z` tag: it checks CHANGELOG.md has a
  `## [X.Y.Z]` section, builds the overlays and publishes them with `setup-kiosk.sh` and
  `SHA256SUMS`. To release: move Unreleased into a dated section, commit, then push a signed tag.
