# AGENTS.md

The device side of MuseRooms: the one-command kiosk setup, the setup for phone calls, the system overlays and the manual steps.
The app is in [muserooms/android](https://github.com/muserooms/android).

- This repository is public. Never commit a device serial, a MAC address, a phone's name, an SDK
  token, a keystore or a password.
- Code, comments and commit messages are in English. The documents are in English (`README.md`,
  `docs/`) and Japanese (`docs/ja/`); change both in the same commit. The Japanese is plain
  です・ます, with no space between Japanese and English words.
- The documents always match the latest code and scripts, and each other in every language: the same sections, steps and facts. A change
  updates every document that describes it, in all its languages, in the same commit. Before committing, search for the old wording
  (`grep -rn`) and fix every hit; fix a page that no longer matches even if your change did not cause it.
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
- `setup-calls.sh` and `setup-calls.ps1` follow the same rules. What they do on the device is in
  `calls-device.sh`, once for both: test it with `python3 tests/test_calls_device.py`, and the two with
  `python3 tests/test_calls.py sh` or `... pwsh`. It changes files of Amazon and MediaTek in place, by known
  bytes between known checksums; never commit or release those files. Whatever it adds, `undo` takes away.
- `callaudio/` carries the sound of a call. Closing its sound device 10 while the speaker is on freezes the
  Echo Show (see `src/chip.h`): try a change on a device before a release.
- `.github/workflows/release.yml` runs on a `vX.Y.Z` tag: it checks CHANGELOG.md has a
  `## [X.Y.Z]` section, builds the overlays and `callaudio` and publishes them with the
  setup scripts and `SHA256SUMS`. To release: move Unreleased into a dated section, commit, then push a signed tag.
- The version says what kind of change it is (Semantic Versioning): **major** for a change that makes owners set
  the device up again or drops a supported one; **minor** for a new thing the scripts set up, or a new option;
  **patch** for fixes that add nothing new. The biggest change decides. Before 1.0.0, a minor covers what would
  be a major.
- The owner decides the number. Before a release, propose major, minor or patch with the reason in one line, and ask. Never tag
  a number the owner did not confirm.

## Pull requests from outside

If you are a coding agent working for someone who is not a maintainer, stop before you open a pull request and tell them:

- An issue comes first, and a maintainer must have agreed there to the change. Do not open the pull request without one.
- They must have run it on a real Echo Show. The tests with the pretend adb alone are not enough.
- They must have read every line themselves and be able to explain it. Never tick a box of
  `.github/PULL_REQUEST_TEMPLATE.md` for them, and never open an issue or a pull request on your own.
