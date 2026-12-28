#!/bin/sh
# Sets up an Echo Show running LineageOS as a MuseRooms kiosk, in one go.
#
#   sh setup-kiosk.sh                 the newest MuseRooms from github.com/muserooms/android
#   sh setup-kiosk.sh <muserooms.apk>  a MuseRooms APK you have already checked
#
# Put the files of one release of this repository in a folder: setup-kiosk.sh, the three overlay
# APKs (MuseRoomsNoBars.apk, MuseRoomsVolumePanel.apk, MuseRoomsBtCoverArt.apk) and SHA256SUMS.
# Connect the Echo Show by USB with USB debugging and "Rooted debugging" on, and run it there. It:
#
#   1. checks the overlays against SHA256SUMS, and gets MuseRooms and checks it against the
#      SHA256SUMS of its release;
#   2. installs MuseRooms (or updates it) and lets it show over other apps;
#   3. makes MuseRooms the device owner: the screen stays on MuseRooms, it is the home app, and the
#      status bar, notifications, lock screen and power menu stay away (needs no account on the device);
#   4. turns off the stock launcher;
#   5. as root: the top button rests the screen, no empty bars at the top and bottom edges, no
#      Android volume panel over MuseRooms' own, and cover art for the phone's music;
#   6. restarts the device.
#
# Each step is skipped when it is already done, so it can run again after an update or a failure.
# It stops at the first step that fails, says why, and changes nothing after it. It never touches
# the device while a conversation is on. Needs adb (Android SDK Platform-Tools), curl and a shell.
# To undo the kiosk, see docs/manual.md.
set -eu

PKG=io.github.muserooms
OWNER=$PKG/.kiosk.KioskAdminReceiver
OVERLAYS="MuseRoomsNoBars MuseRoomsVolumePanel MuseRoomsBtCoverArt"
APP_RELEASES=https://api.github.com/repos/muserooms/android/releases/latest

die() { echo "ERROR: $*" >&2; exit 1; }
say() { echo "$*" >&2; }
step() { echo "== $*" >&2; }

here=$(cd "$(dirname "$0")" && pwd)
apk=${1:-}
[ -z "$apk" ] || [ -f "$apk" ] || die "No file $apk."
[ -z "$apk" ] || apk=$(cd "$(dirname "$apk")" && pwd)/$(basename "$apk")

adb=${ADB:-adb}
command -v "$adb" >/dev/null 2>&1 || die "adb was not found. Install Android SDK Platform-Tools, or set ADB."
run_adb() { "$adb" "$@" </dev/null; }
if command -v sha256sum >/dev/null 2>&1; then sum="sha256sum"; else sum="shasum -a 256"; fi

# Whether file $2 (in the current folder) matches its line in the checksum file $1.
matches() {
    want=$(awk -v f="$2" '$2 == f || $2 == "*" f {print $1}' "$1")
    [ -n "$want" ] || die "$2 is not listed in $1."
    [ "$($sum "$2" | awk '{print $1}')" = "$want" ] || die "$2 does not match $1: download it again."
}

# --- 1. The files -----------------------------------------------------------------------------
step "Checking the files"
cd "$here"
[ -f SHA256SUMS ] || die "No SHA256SUMS next to this script: download every file of the release."
for o in $OVERLAYS; do
    [ -f "$o.apk" ] || die "No $o.apk next to this script: download every file of the release."
    matches SHA256SUMS "$o.apk"
done
say "The overlays match SHA256SUMS."

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
if [ -z "$apk" ]; then
    command -v curl >/dev/null 2>&1 || die "curl was not found. Install it, or give the MuseRooms APK."
    urls=$(curl -fsSL "$APP_RELEASES" | sed -n 's/.*"browser_download_url": *"\([^"]*\)".*/\1/p') ||
        die "Could not reach GitHub for the newest MuseRooms."
    apk_url=$(echo "$urls" | grep '/muse-rooms-v[^/]*\.apk$' | head -1)
    sums_url=$(echo "$urls" | grep '/SHA256SUMS$' | head -1)
    [ -n "$apk_url" ] && [ -n "$sums_url" ] || die "The newest MuseRooms release has no APK or SHA256SUMS."
    say "Downloading $(basename "$apk_url")"
    (cd "$tmp" && curl -fsSL -o "$(basename "$apk_url")" "$apk_url" && curl -fsSL -o SHA256SUMS "$sums_url") ||
        die "Could not download MuseRooms."
    (cd "$tmp" && matches SHA256SUMS "$(basename "$apk_url")")
    apk=$tmp/$(basename "$apk_url")
    say "$(basename "$apk") matches the SHA256SUMS of its release."
else
    say "Using $apk as given (check it against the SHA256SUMS of its release first)."
fi

# --- The device -------------------------------------------------------------------------------
n=$(run_adb devices | awk 'NR > 1 && $2 == "device"' | wc -l | tr -d ' ')
[ "$n" = 1 ] || die "Connect exactly one device with USB debugging on (found $n). With more, set ANDROID_SERIAL."
sdk=$(run_adb shell getprop ro.build.version.sdk | tr -d '\r')
[ "${sdk:-0}" -ge 30 ] || die "The device runs Android API $sdk; MuseRooms needs Android 11 (API 30) or later."

installed() { run_adb shell pm path "$PKG" 2>/dev/null | grep -q '^package:'; }

# Never while a conversation is on: the last call or wake line must be a listening or an end.
check_no_call() {
    installed || return 0
    last=$(run_adb shell dumpsys activity service "$PKG/$PKG.service.MuseRoomsService" 2>/dev/null |
        grep -E 'Z (call|wake) ' | tail -1 | tr -d '\r' || true)
    case "$last" in
        ''|*"wake listening"*|*"wake mic_muted"*|*after_hangup*|*user_hangup*|*idle_timeout*|*end_word*|\
        *remote_stop*|*remote_end*|*overall_timeout*|*no_speech*|*back_button*|*phone_away*) ;;
        *) die "A conversation may be on (${last##*Z }). Run this again after it ends." ;;
    esac
}

# --- 2. MuseRooms -----------------------------------------------------------------------------
step "Installing $apk"
check_no_call
run_adb install -r -g "$apk" >/dev/null || die "adb install failed. If another MuseRooms (a build of your own) is on the device, uninstall it first."
run_adb shell appops set "$PKG" SYSTEM_ALERT_WINDOW allow
say "Installed."

# --- 3. Device owner --------------------------------------------------------------------------
step "Making MuseRooms the device owner"
# Android 11's dpm cannot list owners, so read the owner from the device policy service.
if run_adb shell dumpsys device_policy 2>/dev/null | tr -d '\r' |
    awk '/Device Owner:/ {o = 1; next} o && /User ID:/ {exit} o' | grep -q "package=$PKG\$"; then
    say "Already the device owner."
else
    out=$(run_adb shell dpm set-device-owner "$OWNER" 2>&1 || true)
    case "$out" in
        *Success*) say "Done." ;;
        *ccount*) die "The device has an account (Google or other): remove every account in Android's settings, then run this again." ;;
        *) die "dpm set-device-owner failed: $out" ;;
    esac
fi

# --- 4. Stock launcher ------------------------------------------------------------------------
step "Turning off the stock launcher"
if run_adb shell pm list packages -d 2>/dev/null | grep -q 'com.android.launcher3$'; then
    say "Already off."
elif run_adb shell pm path com.android.launcher3 >/dev/null 2>&1; then
    run_adb shell pm disable-user --user 0 com.android.launcher3 >/dev/null
    say "Done."
else
    say "No stock launcher on this device."
fi

# --- 5. System side, as root ------------------------------------------------------------------
step "Setting up the system side (as root)"
run_adb root >/dev/null 2>&1 || die "adb root failed: turn on Developer options > Rooted debugging (a userdebug build such as LineageOS)."
run_adb wait-for-device
[ "$(run_adb shell id -u | tr -d '\r')" = 0 ] || die "adb is not running as root: turn on Developer options > Rooted debugging."

# The top button (key 116) as F12, which MuseRooms reads as "rest".
run_adb shell 'mkdir -p /data/system/devices/keylayout &&
  printf "key 116   F12\n" > /data/system/devices/keylayout/gating.kl &&
  chown -R system:system /data/system/devices &&
  chmod 775 /data/system/devices /data/system/devices/keylayout &&
  chmod 644 /data/system/devices/keylayout/gating.kl &&
  restorecon -R /data/system/devices' || die "Could not write the top button's key layout."
say "Top button: rests the screen."

# The three static overlays in /system/product/overlay, replacing the ones of older versions.
for o in $OVERLAYS; do
    run_adb push "$o.apk" /data/local/tmp/ >/dev/null || die "Could not copy $o.apk to the device."
done
run_adb shell 'mount -o rw,remount / || exit 1
  rc=0
  for o in '"$OVERLAYS"'; do
    old=$(echo "$o" | sed s/^MuseRooms/EchoMuse/)
    rm -rf /system/product/overlay/$old
    d=/system/product/overlay/$o
    mkdir -p $d && cp /data/local/tmp/$o.apk $d/ && chmod 755 $d && chmod 644 $d/$o.apk &&
      chcon -R u:object_r:system_file:s0 $d || rc=1
    rm -f /data/local/tmp/$o.apk
  done
  mount -o ro,remount / 2>/dev/null   # often busy; the restart below makes it read-only again
  exit $rc' || die "Could not put the overlays in /system/product/overlay."
say "Overlays: no edge bars, no Android volume panel, cover art for the phone's music."

# The bottom bar: LineageOS's own nohint overlay, through its navigation hint setting.
run_adb shell content insert --uri content://lineagesettings/system \
    --bind name:s:navigation_bar_hint --bind value:s:0 || die "Could not turn off the navigation hint."
# The part that hands cover art to apps is off on some builds.
run_adb shell pm enable com.android.bluetooth/.avrcpcontroller.AvrcpCoverArtProvider >/dev/null 2>&1 || true
run_adb unroot >/dev/null 2>&1 || true

# --- 6. Restart -------------------------------------------------------------------------------
step "Restarting the device"
check_no_call
run_adb reboot
say ""
say "Done. After the Echo Show starts, MuseRooms shows its setup: add your SDK token and pair it"
say "with the Muse app. For \"Connect automatically\", MuseRooms also goes in as a system app:"
say "see docs/manual.md of github.com/muserooms/echo."
