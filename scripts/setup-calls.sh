#!/bin/sh
# Lets an Echo Show 5 (1st generation) take the iPhone's calls. For macOS and Linux; setup-calls.ps1 does
# the same on Windows. Change both together.
#
#   sh setup-calls.sh          set it up
#   sh setup-calls.sh --undo   put everything back, also before you write a new LineageOS
#
# Run setup-kiosk.sh first. Connect the Echo Show by USB with USB debugging and "Rooted debugging" on. It:
#
#   1. checks the computer and the device, and changes nothing unless every check passes. It works with
#      one version of LineageOS only, whose Bluetooth files it knows by their checksums;
#   2. gets the files of its own release over HTTPS; they must match the checksums written into it;
#   3. on the device, as root: turns on Android's hands-free and contacts parts, makes MuseRooms a
#      system app, adds callaudio (it carries the sound of a call), and changes 7 bytes in the
#      Bluetooth driver and library. When a step fails, everything is put back;
#   4. asks whether to turn "Rooted debugging" off, restarts the device, and checks that it came back.
#
# scripts/calls-device.sh does the part on the device. Needs adb, curl and a shell.
set -eu

PKG=io.github.muserooms
FILES="calls-device.sh callaudio callaudio.rc MuseRoomsHfpClient.apk MuseRoomsVoiceCapable.apk MuseRoomsPbapClient.apk"
TMP=/data/local/tmp/muserooms-calls
# Filled in by scripts/stamp-setup.sh when a release is made: the tag, and name=sha256 per file.
RELEASE=""
FILE_SUMS=""

die() { echo "ERROR: $*" >&2; exit 1; }
say() { echo "$*" >&2; }
step() { echo "== $*" >&2; }

here=$(cd "$(dirname "$0")" && pwd)
undo=
for a in "$@"; do
    case "$a" in
        --undo) undo=1 ;;
        -h|--help) sed -n '2,/^set -eu/p' "$0" | sed -n 's/^# \{0,1\}//p'; exit 0 ;;
        *) die "Unknown option: $a" ;;
    esac
done

adb=${ADB:-adb}
run_adb() { "$adb" "$@" </dev/null; }
prop() { run_adb shell getprop "$1" | tr -d '\r'; }
if command -v sha256sum >/dev/null 2>&1; then sum="sha256sum"; else sum="shasum -a 256"; fi
sha() { $sum "$1" | awk '{print $1}'; }
# HTTPS only, redirects included.
fetch() { curl --proto '=https' --proto-redir '=https' --tlsv1.2 -fsSL -o "$1" "$2"; }

# Runs the device's part, shows what it says, and fails when it does.
on_device() {
    out=$(run_adb shell "sh $TMP/calls-device.sh $1; echo exit=\$?" | tr -d '\r')
    printf '%s\n' "$out" | sed '/^exit=[0-9]*$/d' >&2
    [ "$(printf '%s\n' "$out" | tail -1)" = exit=0 ]
}

# --- 1. Checks: nothing is changed until all of them pass --------------------------------------
step "Checking before starting"
problems=0
ok() { say "  OK  $*"; }
ng() { say "  NG  $*"; problems=$((problems + 1)); }
stop_if_problems() {
    [ "$problems" = 0 ] || die "$problems problem(s) above. Nothing was changed: fix them and run this again."
}

[ -n "$RELEASE" ] || die "This is the source copy. Take setup-calls.sh from https://github.com/muserooms/echo/releases/latest"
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
    cronos) ng "Calls work on the 1st generation (checkers) only. This is the 2nd (cronos)." ;;
    *) ng "This is not an Echo Show 5 (it says '$model')." ;;
esac
# No other check, and no adb root, on a machine this script is not for.
stop_if_problems
if [ "$(prop sys.boot_completed)" = 1 ]; then ok "The device has finished starting"; else ng "The device is still starting: wait a little."; fi
stop_if_problems

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"; run_adb shell rm -rf $TMP >/dev/null 2>&1 || true; run_adb unroot >/dev/null 2>&1 || true' EXIT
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
if [ "$uid" = 0 ]; then ok "Rooted debugging is on"
else ng "Rooted debugging is off: turn it on in Settings > System > Advanced > Developer options."; fi
stop_if_problems

for f in $FILES; do
    want=
    for s in $FILE_SUMS; do case "$s" in "$f="*) want=${s#*=} ;; esac; done
    [ -n "$want" ] || die "This script has no checksum for $f."
    if [ -f "$here/$f" ]; then
        cp "$here/$f" .
    else
        fetch "$f" "https://github.com/muserooms/echo/releases/download/$RELEASE/$f" || die "Could not download $f from GitHub."
    fi
    [ "$(sha "$f")" = "$want" ] || die "$f is not the file of release $RELEASE. Nothing was changed."
done
ok "The files are those of release $RELEASE"
# Only into the folder for temporary files, which is emptied again.
run_adb shell "rm -rf $TMP && mkdir -p $TMP" || die "Could not copy to the device."
for f in $FILES; do said=$(run_adb push "$f" "$TMP/$f" 2>&1) || die "Could not copy $f to the device: $said"; done
if [ -n "$undo" ]; then on_device check-undo || problems=1; else on_device check || problems=1; fi
[ "$problems" = 0 ] || die "See NG above. Nothing was changed: fix it and run this again."

# --- 2. The device ----------------------------------------------------------------------------
if [ -t 0 ] && [ -z "$undo" ]; then
    say "This changes Android's Bluetooth on the Echo Show. If something goes wrong, Bluetooth or the sound"
    say "may stop until you run this with --undo. You do this at your own risk."
    printf 'Go on? [y/N] ' >&2
    read -r answer || answer=n
    case "$answer" in [yY]*) ;; *) die "Stopped. Nothing was changed." ;; esac
fi
if [ -n "$undo" ]; then
    step "Putting everything back"
    on_device undo || die "See above."
else
    step "Setting up calls (as root)"
    on_device install || die "See above."
fi

# --- 3. Rooted debugging, restart -------------------------------------------------------------
step "Finishing"
root_off=
if [ -t 0 ]; then
    say "The setup no longer needs Rooted debugging. Off is safer: with it on, an allowed computer can"
    say "change anything on the Echo Show. USB debugging stays on either way."
    printf 'Turn Rooted debugging off? [Y/n] ' >&2
    read -r answer || answer=n
    case "$answer" in [nN]*) ;; *) root_off=1 ;; esac
fi
if [ -n "$root_off" ]; then
    # LineageOS keeps the switch in this file and reads it when the device starts.
    run_adb shell '[ ! -f /data/adbroot/enabled ] || printf 0 > /data/adbroot/enabled' ||
        say "WARNING: could not turn Rooted debugging off: turn it off in Developer options."
fi
run_adb reboot
say "Restarting the Echo Show. This takes a minute or two..."
sleep 10
i=0
until [ "$(prop sys.boot_completed 2>/dev/null)" = 1 ]; do
    i=$((i + 1))
    [ "$i" -lt 60 ] || die "The Echo Show did not come back over USB. Look at its screen."
    sleep 3
done
run_adb shell pm path "$PKG" 2>/dev/null | grep -q '^package:' || die "MuseRooms is not there after the restart."
if [ -n "$undo" ]; then
    say "Done. Calls stay on the iPhone again."
    exit 0
fi
step "Checking after the restart"
i=0
until on_device status 2>status.txt; do
    i=$((i + 1))
    if [ "$i" -ge 10 ]; then
        cat status.txt >&2
        die "Calls are not ready. Run this again with --undo to put everything back."
    fi
    sleep 6
done
cat status.txt >&2
say ""
say "Done. If the iPhone is not connected, connect it in its Bluetooth settings. For the names of callers,"
say "turn on \"Sync Contacts\" for the Echo Show there. Then call the iPhone to try it."
