#!/bin/sh
# Registers a Muse SDK token on MuseRooms over ADB, for macOS and Linux.
#
#   scripts/set-sdk-token.sh [--open-pairing]
#
# The token is asked for with the input hidden, or read from standard input when it is not a
# terminal (e.g. pbpaste | scripts/set-sdk-token.sh). It is never put on a command line, so it
# stays out of the shell history and the computer's process list.
# Set ADB to use an adb other than the one on PATH.
set -eu

open_pairing=0
for arg in "$@"; do
    case "$arg" in
        --open-pairing) open_pairing=1 ;;
        -h|--help) sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Unknown argument: $arg (the token is asked for, not given as an argument)" >&2; exit 2 ;;
    esac
done

adb=${ADB:-adb}
if ! command -v "$adb" >/dev/null 2>&1; then
    for c in "${ANDROID_HOME:-}/platform-tools/adb" "${ANDROID_SDK_ROOT:-}/platform-tools/adb" \
        "$HOME/Library/Android/sdk/platform-tools/adb" "$HOME/Android/Sdk/platform-tools/adb"; do
        if [ -x "$c" ]; then adb=$c; break; fi
    done
fi
command -v "$adb" >/dev/null 2>&1 || { echo "adb was not found. Install Android platform-tools or set ADB." >&2; exit 1; }

if [ -t 0 ]; then
    printf 'SDK token (mgst_..., input hidden): ' >&2
    stty -echo
    trap 'stty echo' EXIT INT TERM
    IFS= read -r token || token=
    stty echo
    trap - EXIT INT TERM
    printf '\n' >&2
else
    IFS= read -r token || true
fi
token=$(printf '%s' "$token" | tr -d ' \t\r\n')

if ! printf '%s' "$token" | grep -Eq '^mgst_[A-Za-z0-9_-]{42}[AEIMQUYcgkosw048]$'; then
    echo "Invalid SDK token format. Give the 48-character mgst_... token issued at gadgets.muse.ai." >&2
    exit 1
fi

receiver=io.github.muserooms/io.github.muserooms.service.AdminCommandReceiver
echo "Sending the SDK token to MuseRooms..." >&2
# The token goes to the device on standard input and is read there.
out=$(printf '%s\n' "$token" | "$adb" shell \
    "read -r t; am broadcast --include-stopped-packages -a io.github.muserooms.ACTION_SET_TOKEN -n $receiver --es token \"\$t\"")
token=
echo "$out"
case "$out" in
    *result=0*'data="OK:'*) ;;
    *) echo "Failed to set the SDK token. Make sure MuseRooms is installed." >&2; exit 1 ;;
esac

if [ "$open_pairing" = 1 ]; then
    "$adb" shell am start -n io.github.muserooms/io.github.muserooms.ui.MainActivity >/dev/null
    echo "Opening BLE pairing (10 minutes)..." >&2
    pout=$("$adb" shell am broadcast --include-stopped-packages -a io.github.muserooms.ACTION_START_PAIRING -n "$receiver")
    echo "$pout"
    case "$pout" in
        *result=0*'data="OK:'*) ;;
        *) echo "Failed to open BLE pairing." >&2; exit 1 ;;
    esac
fi
