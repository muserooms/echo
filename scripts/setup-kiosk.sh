#!/bin/sh
# Sets up an Echo Show running LineageOS as a MuseRooms kiosk, in one go. For macOS and Linux;
# setup-kiosk.ps1 does the same on Windows. Change both together.
#
#   sh setup-kiosk.sh                  the newest MuseRooms from github.com/muserooms/android
#   sh setup-kiosk.sh <muserooms.apk>  a MuseRooms APK of your own
#
# Connect the Echo Show by USB with USB debugging and "Rooted debugging" on, and run it. It:
#
#   1. checks the computer and the device, and changes nothing unless every check passes;
#   2. gets the three overlay APKs of its own release and the newest MuseRooms, over HTTPS only. The
#      overlays must match the checksums written into this script when it was released;
#   3. installs MuseRooms (or updates it), checks that Android verified it as signed with the
#      MuseRooms release certificate, and only then lets it show over other apps;
#   4. makes MuseRooms the device owner: the screen stays on MuseRooms, it is the home app, and the
#      status bar, notifications, lock screen and power menu stay away;
#   5. turns off the stock launcher;
#   6. as root: the top button rests the screen, no empty bars at the top and bottom edges, no
#      Android volume panel over MuseRooms' own, and cover art for the phone's music;
#   7. asks whether to turn "Rooted debugging" off, restarts the device, and checks that it came back.
#
# Each step is skipped when it is already done, so it can run again after an update or a failure.
# It stops at the first step that fails and says why. It never touches the device while a
# conversation is on. Needs adb (Android SDK Platform-Tools), curl and a shell.
# To undo the kiosk, see docs/manual.md.
set -eu

PKG=io.github.muserooms
OWNER=$PKG/.kiosk.KioskAdminReceiver
OVERLAYS="MuseRoomsNoBars MuseRoomsVolumePanel MuseRoomsBtCoverArt"
APP_REPO=muserooms/android
# SHA-256 of the certificate MuseRooms releases are signed with (docs/install.md of the app).
APP_CERT=e901ffb4561804868e9d433bbaf5b4e73bc75b933afba733fa42d6f426b0cd18
# Filled in by scripts/stamp-setup.sh when a release is made: the tag, and name=sha256 per overlay.
RELEASE=""
OVERLAY_SUMS=""

die() { echo "ERROR: $*" >&2; exit 1; }
say() { echo "$*" >&2; }
step() { echo "== $*" >&2; }

here=$(cd "$(dirname "$0")" && pwd)
apk=
for a in "$@"; do
    case "$a" in
        -h|--help) sed -n '2,/^set -eu/p' "$0" | sed -n 's/^# \{0,1\}//p'; exit 0 ;;
        -*) die "Unknown option: $a" ;;
        *) apk=$a ;;
    esac
done
[ -z "$apk" ] || [ -f "$apk" ] || die "No file $apk."
[ -z "$apk" ] || apk=$(cd "$(dirname "$apk")" && pwd)/$(basename "$apk")

adb=${ADB:-adb}
run_adb() { "$adb" "$@" </dev/null; }
prop() { run_adb shell getprop "$1" | tr -d '\r'; }
if command -v sha256sum >/dev/null 2>&1; then sum="sha256sum"; else sum="shasum -a 256"; fi
sha() { $sum "$1" | awk '{print $1}'; }
# HTTPS only, redirects included.
fetch() { curl --proto '=https' --proto-redir '=https' --tlsv1.2 -fsSL -o "$1" "$2"; }
installed() { run_adb shell pm path "$PKG" 2>/dev/null | grep -q '^package:'; }
# The package that owns the device, if any. Android 11's dpm cannot list owners.
owner() {
    run_adb shell dumpsys device_policy 2>/dev/null | tr -d '\r' |
        awk '/Device Owner:/ {o = 1; next} o && /User ID:/ {exit} o' | sed -n 's/^ *package=//p'
}
free_mb() { run_adb shell df -k "$1" 2>/dev/null | awk 'NR == 2 {print int($4 / 1024)}'; }

# Never while a conversation is on: the last call or wake line must be a listening or an end.
in_call() {
    installed || return 1
    last=$(run_adb shell dumpsys activity service "$PKG/$PKG.service.MuseRoomsService" 2>/dev/null |
        grep -E 'Z (call|wake) ' | tail -1 | tr -d '\r' || true)
    case "$last" in
        ''|*"wake listening"*|*"wake mic_muted"*|*after_hangup*|*user_hangup*|*idle_timeout*|*end_word*|\
        *remote_stop*|*remote_end*|*overall_timeout*|*no_speech*|*back_button*|*phone_away*) return 1 ;;
        *) return 0 ;;
    esac
}
check_no_call() { ! in_call || die "A conversation may be on. Run this again after it ends."; }

# SHA-256 of the certificate Android verified the installed MuseRooms against, from the package
# manager's own record (a binary file from Android 12 on). Empty when it cannot be read.
installed_cert() {
    key=$(run_adb shell 'abx2xml /data/system/packages.xml - 2>/dev/null || cat /data/system/packages.xml' | tr -d '\r' |
        awk -v p="<package name=\"$PKG\" " '
            index($0, p) {inside = 1}
            /<\/package>/ {inside = 0}
            /<cert index="/ {
                i = $0; sub(/.*<cert index="/, "", i); sub(/".*/, "", i)
                if ($0 ~ / key="/) {k = $0; sub(/.* key="/, "", k); sub(/".*/, "", k); keys[i] = k}
                if (inside && mine == "") mine = i
            }
            END {if (mine != "") print keys[mine]}')
    case "$key" in ''|*[!0-9a-f]*) return 0 ;; esac
    run_adb shell "echo $key | xxd -r -p | sha256sum" | awk '{print $1}'
}

# --- 1. Checks: nothing is changed until all of them pass --------------------------------------
step "Checking before starting"
problems=0
ok() { say "  OK  $*"; }
ng() { say "  NG  $*"; problems=$((problems + 1)); }
stop_if_problems() {
    [ "$problems" = 0 ] || die "$problems problem(s) above. Nothing was changed: fix them and run this again."
}

[ -n "$RELEASE" ] || die "This is the source copy. Take setup-kiosk.sh from https://github.com/muserooms/echo/releases/latest"
if command -v curl >/dev/null 2>&1; then ok "curl"; else ng "curl was not found: install it."; fi
if command -v "$adb" >/dev/null 2>&1; then ok "adb"; else ng "adb was not found: install Android SDK Platform-Tools, or set ADB."; fi
stop_if_problems

states=$(run_adb devices | awk 'NR > 1 && NF {print $2}')
n=$(printf '%s' "$states" | grep -c . || true)
if [ "$n" = 0 ]; then
    ng "No device is connected: check the USB cable and that USB debugging is on."
elif [ "$n" -gt 1 ] && [ -z "${ANDROID_SERIAL:-}" ]; then
    ng "$n devices are connected: leave only the Echo Show, or set ANDROID_SERIAL."
elif ! state=$(run_adb get-state 2>/dev/null) || [ "$state" != device ]; then
    case "$states" in
        *unauthorized*) ng "The Echo Show has not allowed this computer: allow USB debugging on its screen." ;;
        *) ng "The device is not ready (it says '$(echo "$states" | tr '\n' ' ')'): start LineageOS on it." ;;
    esac
else
    ok "One device is connected, and USB debugging is allowed"
fi
stop_if_problems

model=$(prop ro.product.device)
case "$model" in
    checkers) ok "Echo Show 5, 1st generation (checkers)" ;;
    cronos) ok "Echo Show 5, 2nd generation (cronos)" ;;
    *) ng "This is not an Echo Show 5 (it says '$model')." ;;
esac
# No other check, and no adb root, on a machine this script is not for.
stop_if_problems
lineage=$(prop ro.lineage.version)
if [ -n "$lineage" ]; then ok "LineageOS $lineage"; else ng "The device does not run LineageOS."; fi
sdk=$(prop ro.build.version.sdk)
if [ "${sdk:-0}" -ge 30 ]; then ok "Android API $sdk"; else ng "Android API $sdk is too old: MuseRooms needs Android 11 (API 30) or later."; fi
if [ "$(prop sys.boot_completed)" = 1 ]; then ok "The device has finished starting"; else ng "The device is still starting: wait a little."; fi
if in_call; then ng "A conversation with Muse may be on: end it first."; else ok "No conversation is on"; fi
own=$(owner)
case "$own" in
    "$PKG") ok "MuseRooms is already the device owner" ;;
    '')
        accounts=$(run_adb shell dumpsys account 2>/dev/null | awk '/^ *Accounts: [0-9]/ {n += $2} END {print n + 0}')
        if [ "$accounts" = 0 ]; then ok "No account on the device"
        else ng "The device has $accounts account(s): remove them in Settings > Accounts."; fi ;;
    *) ng "Another app manages the device ($own): remove it first." ;;
esac
data=$(free_mb /data)
if [ "${data:-0}" -ge 300 ]; then ok "Free space: $data MB"; else ng "Only ${data:-0} MB is free on the device: 300 MB is needed."; fi
sys=$(free_mb /)
if [ "${sys:-0}" -ge 5 ]; then ok "Free space in the system area: $sys MB"; else ng "Only ${sys:-0} MB is free in the system area: 5 MB is needed."; fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"; run_adb unroot >/dev/null 2>&1 || true' EXIT
trap 'exit 130' INT TERM
cd "$tmp"
run_adb root >/dev/null 2>&1 || true
# Whether Developer options > Rooted debugging is on, as the service behind it says.
root_setting() { run_adb shell service call adbroot_service 2 2>/dev/null | grep -q '00000000 00000001'; }
# adb drops the connection for a moment here; with the setting on, wait until it is root.
uid=
for _ in 1 2 3 4 5 6 7 8 9 10; do
    sleep 1
    uid=$(run_adb shell id -u 2>/dev/null | tr -d '\r' || true)
    [ "$uid" != 0 ] || break
    [ -z "$uid" ] || root_setting || break
done
if [ "$uid" = 0 ]; then
    ok "Rooted debugging is on"
    if installed && [ -z "$apk" ]; then
        if [ "$(installed_cert)" = "$APP_CERT" ]; then ok "The installed MuseRooms is a release build"
        else ng "The installed MuseRooms is not a release build and cannot be updated: uninstall it first (its pairing and settings are lost)."; fi
    fi
else
    ng "Rooted debugging is off: turn it on in Settings > System > Advanced > Developer options."
fi
stop_if_problems

# --- 2. The files -----------------------------------------------------------------------------
step "Getting the files"
for o in $OVERLAYS; do
    want=
    for s in $OVERLAY_SUMS; do case "$s" in "$o="*) want=${s#*=} ;; esac; done
    [ -n "$want" ] || die "This script has no checksum for $o.apk."
    if [ -f "$here/$o.apk" ]; then
        cp "$here/$o.apk" .
    else
        say "Downloading $o.apk"
        fetch "$o.apk" "https://github.com/muserooms/echo/releases/download/$RELEASE/$o.apk" ||
            die "Could not download $o.apk from GitHub."
    fi
    [ "$(sha "$o.apk")" = "$want" ] || die "$o.apk is not the file of release $RELEASE. Nothing was changed."
done
say "The overlays are those of release $RELEASE."

given=$apk
if [ -z "$apk" ]; then
    fetch release.json "https://api.github.com/repos/$APP_REPO/releases/latest" ||
        die "Could not reach GitHub for the newest MuseRooms."
    urls=$(sed -n 's/.*"browser_download_url": *"\([^"]*\)".*/\1/p' release.json |
        grep "^https://github\.com/$APP_REPO/releases/download/" || true)
    apk_url=$(echo "$urls" | grep '/muse-rooms-v[0-9.]*\.apk$' | head -1)
    sums_url=$(echo "$urls" | grep '/SHA256SUMS$' | head -1)
    [ -n "$apk_url" ] && [ -n "$sums_url" ] || die "The newest MuseRooms release has no APK or SHA256SUMS."
    name=$(basename "$apk_url")
    say "Downloading $name"
    fetch "$name" "$apk_url" && fetch SHA256SUMS "$sums_url" || die "Could not download MuseRooms."
    want=$(awk -v f="$name" '$2 == f || $2 == "*" f {print $1}' SHA256SUMS)
    [ -n "$want" ] && [ "$(sha "$name")" = "$want" ] || die "$name does not match its SHA256SUMS. Nothing was changed."
    apk=$tmp/$name
fi

# --- 3. MuseRooms -----------------------------------------------------------------------------
step "Installing $(basename "$apk")"
check_no_call
if installed; then had=1; else had=; fi
run_adb install -r -g "$apk" >/dev/null || die "adb install failed. If another MuseRooms (a build of your own) is on the device, uninstall it first."
cert=$(installed_cert)
if [ "$cert" = "$APP_CERT" ]; then
    say "Installed. Signed with the MuseRooms release certificate."
elif [ -n "$given" ]; then
    say "WARNING: $(basename "$apk") is not signed with the MuseRooms release certificate. Going on, as you gave this file."
else
    # A copy this run put there has never been started; one that was there before keeps its data.
    [ -n "$had" ] || run_adb uninstall "$PKG" >/dev/null 2>&1 || true
    die "MuseRooms is not signed with the MuseRooms release certificate (found '${cert:-none}'). Stopped before giving it any control."
fi
run_adb shell appops set "$PKG" SYSTEM_ALERT_WINDOW allow

# --- 4. Device owner --------------------------------------------------------------------------
step "Making MuseRooms the device owner"
if [ "$own" = "$PKG" ]; then
    say "Already the device owner."
else
    out=$(run_adb shell dpm set-device-owner "$OWNER" 2>&1 || true)
    case "$out" in
        *Success*) say "Done." ;;
        *ccount*) die "The device has an account (Google or other): remove every account in Android's settings, then run this again." ;;
        *) die "dpm set-device-owner failed: $out" ;;
    esac
fi

# --- 5. Stock launcher ------------------------------------------------------------------------
step "Turning off the stock launcher"
if run_adb shell pm list packages -d 2>/dev/null | grep -q 'com.android.launcher3$'; then
    say "Already off."
elif run_adb shell pm path com.android.launcher3 >/dev/null 2>&1; then
    run_adb shell pm disable-user --user 0 com.android.launcher3 >/dev/null
    say "Done."
else
    say "No stock launcher on this device."
fi

# --- 6. System side, as root ------------------------------------------------------------------
step "Setting up the system side (as root)"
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
    said=$(run_adb push "$o.apk" /data/local/tmp/ 2>&1) || die "Could not copy $o.apk to the device: $said"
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

# --- 7. Rooted debugging, restart -------------------------------------------------------------
step "Finishing"
root_off=
if [ -t 0 ]; then
    say "The setup no longer needs Rooted debugging. Off is safer: with it on, an allowed computer can"
    say "change anything on the Echo Show. USB debugging stays on either way."
    printf 'Turn Rooted debugging off? [Y/n] ' >&2
    read -r answer || answer=n
    case "$answer" in [nN]*) ;; *) root_off=1 ;; esac
fi
check_no_call
if [ -n "$root_off" ]; then
    # LineageOS keeps the switch in this file and reads it when the device starts.
    run_adb shell '[ ! -f /data/adbroot/enabled ] || printf 0 > /data/adbroot/enabled' ||
        say "WARNING: could not turn Rooted debugging off: turn it off in Developer options."
fi
run_adb reboot
trap 'rm -rf "$tmp"' EXIT
say "Restarting the Echo Show. This takes a minute or two..."
sleep 10
i=0
until [ "$(prop sys.boot_completed 2>/dev/null)" = 1 ]; do
    i=$((i + 1))
    [ "$i" -lt 60 ] || die "Everything is set up, but the Echo Show did not come back over USB. Look at its screen."
    sleep 3
done
if [ -z "$root_off" ]; then
    say "Rooted debugging was left on. You can turn it off in Developer options."
else
    # The shell may ask the service for the state: the last word of the reply is 0 when it is off.
    case "$(run_adb shell service call adbroot_service 2 2>/dev/null)" in
        *"00000000 00000000"*) say "Rooted debugging is off again. USB debugging stays on." ;;
        *) say "WARNING: Rooted debugging may still be on: turn it off in Developer options." ;;
    esac
fi
[ "$(owner)" = "$PKG" ] || die "MuseRooms is not the device owner after the restart."
say ""
say "Done. On a new Echo Show, MuseRooms now shows its setup: add your SDK token and pair it with"
say "the Muse app."
