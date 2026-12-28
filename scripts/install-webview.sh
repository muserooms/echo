#!/bin/sh
# Installs Google's Android System WebView on the Echo Show and makes it the WebView provider.
#
#   scripts/install-webview.sh <webview.apk>   verify, install and switch
#   scripts/install-webview.sh --check <apk>   verify only; nothing is installed
#   scripts/install-webview.sh --trusted       print the certificate the device trusts
#   scripts/install-webview.sh --revert        switch back to the built-in WebView and remove Google's
#
# The APK is installed only if its package is com.google.android.webview, it runs on this
# device (Android 11, armeabi-v7a), its signature verifies, and its signing certificate is the
# one the device's own framework trusts for that package (read from framework-res.apk on the
# device). It also waits for no call: a call in progress stops the script.
# Needs adb, and apksigner and aapt2 from the Android SDK build-tools (found through ANDROID_HOME,
# local.properties or the Homebrew command-line tools; set BUILD_TOOLS to choose).
set -eu

PKG=com.google.android.webview
BUILTIN=com.android.webview
APP=io.github.muserooms
ACTIVITY=$APP/io.github.muserooms.ui.MainActivity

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

BT=$(find_build_tools)
[ -n "$BT" ] || die "apksigner and aapt2 were not found. Install Android SDK build-tools or set BUILD_TOOLS."

tmp=$(mktemp -d "${TMPDIR:-/tmp}/webview.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM

# SHA-256 of the certificate the device's framework trusts for com.google.android.webview.
trusted_cert() {
    run_adb pull /system/framework/framework-res.apk "$tmp/fr.apk" >/dev/null 2>&1 || die "Could not read framework-res.apk from the device."
    sig=$("$BT/aapt2" dump xmltree --file res/xml/config_webview_packages.xml "$tmp/fr.apk" 2>/dev/null |
        awk -v pkg="packageName=\"$PKG\"" 'index($0, pkg) { want = 1; next } /packageName=/ { want = 0 }
            want && /T: '\''/ { sub(/.*T: '\''/, ""); sub(/'\''.*/, ""); print; exit }')
    rm -f "$tmp/fr.apk"
    [ -n "$sig" ] || die "The device does not list $PKG as a WebView provider."
    # The framework stores it without the trailing '=' padding; macOS base64 drops a partial block.
    while [ $((${#sig} % 4)) -ne 0 ]; do sig="$sig="; done
    printf '%s' "$sig" | base64 -d | shasum -a 256 | cut -d' ' -f1
}

# Checks the APK; prints nothing and exits on any problem.
check_apk() {
    apk=$1
    [ -f "$apk" ] || die "No such file: $apk"
    badging=$("$BT/aapt2" dump badging "$apk" 2>/dev/null) || die "Not an APK (an .apkm, .xapk or bundle will not do): $apk"
    name=$(printf '%s\n' "$badging" | sed -n "s/^package: name='\([^']*\)'.*/\1/p")
    version=$(printf '%s\n' "$badging" | sed -n "s/^package: .*versionName='\([^']*\)'.*/\1/p")
    min_sdk=$(printf '%s\n' "$badging" | sed -n "s/^minSdkVersion:'\([0-9]*\)'.*/\1/p")
    [ "$name" = "$PKG" ] || die "The package is '$name', not $PKG."
    device_sdk=$(run_adb shell getprop ro.build.version.sdk | tr -d '\r')
    [ -n "$min_sdk" ] && [ "$min_sdk" -le "$device_sdk" ] || die "It needs Android API $min_sdk; the device has $device_sdk."
    printf '%s\n' "$badging" | grep -E "^(alt-)?native-code:.*'armeabi-v7a'" >/dev/null ||
        die "It has no armeabi-v7a code; this device runs only 32-bit apps."
    "$BT/apksigner" verify "$apk" >/dev/null 2>&1 || die "The signature does not verify."
    certs=$("$BT/apksigner" verify --print-certs "$apk" 2>/dev/null | sed -n 's/^Signer #[0-9]* certificate SHA-256 digest: //p')
    want=$(trusted_cert)
    printf '%s\n' "$certs" | grep -qx "$want" ||
        die "The signing certificate ($(printf '%s' "$certs" | head -1 | cut -c1-16)...) is not the one the device trusts ($(printf '%s' "$want" | cut -c1-16)...). Do not install it."
    say "OK: $PKG $version, API $min_sdk+, armeabi-v7a, signed by the trusted certificate ($(printf '%s' "$want" | cut -c1-16)...)."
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

current_provider() { run_adb shell dumpsys webviewupdate | sed -n 's/.*Current WebView package (name, version): (\(.*\))/\1/p' | tr -d '\r'; }

restart_app() {
    run_adb shell am force-stop "$APP"
    run_adb shell am start -n "$ACTIVITY" >/dev/null
}

case "${1:-}" in
    --trusted)
        trusted_cert ;;
    --check)
        [ $# -eq 2 ] || die "Usage: $0 --check <apk>"
        check_apk "$2" ;;
    --revert)
        check_no_call
        run_adb shell cmd webviewupdate set-webview-implementation "$BUILTIN" >/dev/null
        run_adb shell pm uninstall "$PKG" >/dev/null 2>&1 || true
        restart_app
        say "Now: $(current_provider)" ;;
    ""|-h|--help)
        sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//' ;;
    -*)
        die "Unknown option: $1" ;;
    *)
        check_apk "$1"
        check_no_call
        say "Installing (this takes a while)..."
        run_adb install -r "$1" >/dev/null || die "Install failed; the device still uses $(current_provider)."
        run_adb shell cmd webviewupdate set-webview-implementation "$PKG" | tr -d '\r' >&2
        now=$(current_provider)
        case "$now" in
            "$PKG",*) ;;
            *) die "The device still uses $now. Nothing else was changed; run --revert to remove $PKG." ;;
        esac
        restart_app
        say "Now: $now. Check the widgets and muse.ai; run $0 --revert to go back." ;;
esac
