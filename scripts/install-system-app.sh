#!/bin/sh
# Installs MuseRooms on the Echo Show as a system (privileged) app, so that "Connect automatically"
# can ask the set phone to connect.
#
#   scripts/install-system-app.sh <muserooms.apk>   check, install into /system and restart
#   scripts/install-system-app.sh --revert          make it an ordinary app again and restart
#
# It adds three files to /system: the APK in /system/priv-app/MuseRooms, a privapp-permissions file
# granting BLUETOOTH_PRIVILEGED, and a sysconfig file letting MuseRooms (only) call the Bluetooth
# methods Android 11 keeps out of the public SDK. The device enforces the privapp list: a privileged
# app asking for a permission that is not listed stops the device from starting, so MuseRooms must
# ask for no privileged permission other than BLUETOOTH_PRIVILEGED.
# The APK must be io.github.muserooms, its signature must verify, and it must be signed with the same
# certificate as the MuseRooms already installed, so its settings and data stay. Updates from the
# app's own update check keep working. It also waits for no call: a call in progress stops the script.
# Needs adb (the device must allow adb root: a userdebug build), and apksigner and aapt2 from the
# Android SDK build-tools (found through ANDROID_HOME, local.properties or the Homebrew command-line
# tools; set BUILD_TOOLS to choose).
set -eu

PKG=io.github.muserooms
DIR=/system/priv-app/MuseRooms
PRIVAPP=/system/etc/permissions/privapp-permissions-muserooms.xml
HIDDENAPI=/system/etc/sysconfig/muserooms-hiddenapi.xml
PRIVILEGED=android.permission.BLUETOOTH_PRIVILEGED

die() { echo "ERROR: $*" >&2; exit 1; }
say() { echo "$*" >&2; }

adb=${ADB:-adb}
command -v "$adb" >/dev/null 2>&1 || die "adb was not found. Set ADB or put platform-tools on PATH."
# adb never reads the script's input, which is kept for the answer to "Continue?".
run_adb() { "$adb" "$@" </dev/null; }

find_build_tools() {
    if [ -n "${BUILD_TOOLS:-}" ]; then echo "$BUILD_TOOLS"; return; fi
    root=$(dirname "$0")/..
    for sdk in "${ANDROID_HOME:-}" "${ANDROID_SDK_ROOT:-}" \
        "$(sed -n 's/^sdk\.dir=//p' "$root/local.properties" 2>/dev/null)" \
        /opt/homebrew/share/android-commandlinetools "$HOME/Library/Android/sdk" "$HOME/Android/Sdk"; do
        [ -n "$sdk" ] && [ -d "$sdk/build-tools" ] || continue
        bt=$(find "$sdk/build-tools" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -V | tail -1)
        [ -x "$bt/apksigner" ] && [ -x "$bt/aapt2" ] && { echo "$bt"; return; }
    done
}

tmp=$(mktemp -d "${TMPDIR:-/tmp}/muserooms-system.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM

cert_of() { "$BT/apksigner" verify --print-certs "$1" 2>/dev/null | sed -n 's/^Signer #[0-9]* certificate SHA-256 digest: //p'; }

# Checks the APK; prints nothing and exits on any problem.
check_apk() {
    apk=$1
    [ -f "$apk" ] || die "No such file: $apk"
    badging=$("$BT/aapt2" dump badging "$apk" 2>/dev/null) || die "Not an APK: $apk"
    name=$(printf '%s\n' "$badging" | sed -n "s/^package: name='\([^']*\)'.*/\1/p")
    [ "$name" = "$PKG" ] || die "The package is '$name', not $PKG."
    "$BT/apksigner" verify "$apk" >/dev/null 2>&1 || die "The signature does not verify."
    # Every privileged permission it asks for must be in the privapp file, or the device will not start.
    for p in $(printf '%s\n' "$badging" | sed -n "s/^uses-permission: name='\([^']*\)'.*/\1/p"); do
        prot=$(run_adb shell dumpsys package permission "$p" 2>/dev/null | sed -n 's/.*prot=//p' | head -1 | tr -d '\r')
        case "$prot" in
            *privileged*) [ "$p" = "$PRIVILEGED" ] || die "It asks for $p, a privileged permission this script does not list. Do not install it." ;;
        esac
    done
    want=$(cert_of "$apk")
    installed=$(run_adb shell pm path "$PKG" 2>/dev/null | sed -n 's/^package://p' | head -1 | tr -d '\r')
    if [ -n "$installed" ]; then
        run_adb pull "$installed" "$tmp/installed.apk" >/dev/null 2>&1 || die "Could not read the installed MuseRooms."
        [ "$(cert_of "$tmp/installed.apk")" = "$want" ] ||
            die "It is not signed with the same certificate as the installed MuseRooms; its data would be lost. Do not install it."
        rm -f "$tmp/installed.apk"
    fi
    say "OK: $PKG $(printf '%s\n' "$badging" | sed -n "s/^package: .*versionName='\([^']*\)'.*/\1/p"), signed by $(printf '%s' "$want" | cut -c1-16)..."
}

# Stops unless the last call line in the log is an end, as AGENTS.md asks before touching the device.
check_no_call() {
    last=$(run_adb logcat -d -s MuseRoomsChat 2>/dev/null | grep ' call ' | tail -1 || true)
    if [ -z "$last" ]; then
        say "No call in the log since it was last cleared; check the screen shows no call."
        printf 'Continue? [y/N] ' >&2; read -r ans; [ "$ans" = y ] || die "Stopped."
        return
    fi
    case "$last" in
        *user_hangup*|*idle_timeout*|*end_word*|*remote_stop*|*remote_end*|*overall_timeout*|*failed*|*timeout*|*phone_away*|*back_button*|*no_speech*) ;;
        *) die "A call may be in progress (last: ${last##* call }). Try again after it ends." ;;
    esac
}

become_root() {
    run_adb root >/dev/null 2>&1 || die "adb root failed; this needs a userdebug build."
    run_adb wait-for-device
    [ "$(run_adb shell id -u | tr -d '\r')" = 0 ] || die "adb is not running as root."
}

# Runs one shell line on the device with / writable, then makes / read-only again.
on_system() {
    run_adb shell "mount -o rw,remount / 2>/dev/null; $1; rc=\$?; mount -o ro,remount / 2>/dev/null; exit \$rc" ||
        die "Changing /system failed; nothing was restarted. Check $DIR, $PRIVAPP and $HIDDENAPI by hand."
}

case "${1:-}" in
    --revert)
        check_no_call
        become_root
        run_adb shell "[ -e $DIR/MuseRooms.apk ]" || die "MuseRooms is not installed as a system app."
        # Keep the app and its data: install the system copy as an ordinary update first.
        run_adb shell "pm path $PKG" | grep -q '^package:/data/' || {
            run_adb pull "$DIR/MuseRooms.apk" "$tmp/MuseRooms.apk" >/dev/null || die "Could not read $DIR/MuseRooms.apk."
            run_adb install -r "$tmp/MuseRooms.apk" >/dev/null || die "Could not install MuseRooms as an ordinary app; nothing was removed."
        }
        on_system "rm -rf $DIR $PRIVAPP $HIDDENAPI"
        say "Restarting the Echo Show..."
        run_adb reboot
        say "After it starts, MuseRooms is an ordinary app and \"Connect automatically\" is no longer available." ;;
    ""|-h|--help)
        sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//' ;;
    -*)
        die "Unknown option: $1" ;;
    *)
        BT=$(find_build_tools)
        [ -n "$BT" ] || die "apksigner and aapt2 were not found. Install Android SDK build-tools or set BUILD_TOOLS."
        check_apk "$1"
        check_no_call
        cat >"$tmp/privapp.xml" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<permissions>
    <privapp-permissions package="$PKG">
        <permission name="$PRIVILEGED"/>
    </privapp-permissions>
</permissions>
EOF
        cat >"$tmp/hiddenapi.xml" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<config>
    <hidden-api-whitelisted-app package="$PKG"/>
</config>
EOF
        become_root
        run_adb push "$1" /data/local/tmp/MuseRooms.apk >/dev/null || die "Could not copy the APK to the device."
        run_adb push "$tmp/privapp.xml" /data/local/tmp/muserooms-privapp.xml >/dev/null || die "Could not copy to the device."
        run_adb push "$tmp/hiddenapi.xml" /data/local/tmp/muserooms-hiddenapi.xml >/dev/null || die "Could not copy to the device."
        # The permission files go in first: the APK must never be in priv-app without them.
        on_system "cp /data/local/tmp/muserooms-privapp.xml $PRIVAPP &&
            cp /data/local/tmp/muserooms-hiddenapi.xml $HIDDENAPI &&
            chmod 644 $PRIVAPP $HIDDENAPI && chcon u:object_r:system_file:s0 $PRIVAPP $HIDDENAPI &&
            mkdir -p $DIR && cp /data/local/tmp/MuseRooms.apk $DIR/MuseRooms.apk &&
            chmod 755 $DIR && chmod 644 $DIR/MuseRooms.apk && chcon -R u:object_r:system_file:s0 $DIR"
        run_adb shell rm -f /data/local/tmp/MuseRooms.apk /data/local/tmp/muserooms-privapp.xml /data/local/tmp/muserooms-hiddenapi.xml
        say "Restarting the Echo Show..."
        run_adb reboot
        say "After it starts, check: adb shell dumpsys package $PKG | grep '$PRIVILEGED: granted=true'"
        say "Then turn on Settings > Connect automatically. To undo: $0 --revert" ;;
esac
