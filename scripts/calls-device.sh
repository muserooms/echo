#!/system/bin/sh
# The part of setup-calls that runs on the Echo Show, as root. setup-calls.sh and setup-calls.ps1 copy it
# there with the files beside it, and it says what it finds in lines of "OK" and "NG".
#
#   sh calls-device.sh check      changes nothing
#   sh calls-device.sh install    needs a restart afterwards
#   sh calls-device.sh undo       needs a restart afterwards
#   sh calls-device.sh status     after a restart; needs no root
#
# No file of Amazon, MediaTek or LineageOS is handed out: the two that have to differ are changed on the
# device, 7 bytes in all, and only when they are exactly the ones this was made with. undo puts the same
# bytes back and checks that the original files are there again.
set -u
S=${SYS:-}                       # tests run this on a pretend device in a folder
HERE=$(cd "$(dirname "$0")" && pwd)
PKG=io.github.muserooms
APP_CERT=e901ffb4561804868e9d433bbaf5b4e73bc75b933afba733fa42d6f426b0cd18
APP_SINCE=11                     # versionCode of MuseRooms 0.3.4, the first with calls

# The Bluetooth driver: the chip gives the sound of a call to the sound devices, at 16 kHz.
DRIVER=$S/system/vendor/lib/modules/mt76x8_bt.ko
DRIVER_WAS=6e7c870c3a85f7186816a2635dbdb5106a95af7b38a1483ef7a8a7bf494b5bf8
DRIVER_IS=984673157006ee0d33e3489505cc9bf9be81f18c3e289d05f5180f0fd80b36e0
DRIVER_AT=14289                  # 0 -> 1
# Android's Bluetooth library: the chip unpacks the wide-band sound (mSBC) by itself.
LIBRARY=$S/system/lib/libbluetooth.so
LIBRARY_WAS=8347861ea0613f037ace4c0d0cb0e9e8d14b73063b4affa404f9006f1f490d5c
LIBRARY_IS=ae669fb386337b4caf689a38a3d24221b83df5606dbec851ecea35f2b6077482
LIBRARY_AT='642302 642303 642366 642367 642430 642431'   # 0 -> 16

OVERLAY=$S/system/product/overlay
OVERLAYS='MuseRoomsHfpClient MuseRoomsVoiceCapable MuseRoomsPbapClient'
CALLAUDIO=$S/system/bin/callaudio
CALLAUDIO_RC=$S/system/etc/init/callaudio.rc
APP=$S/system/priv-app/MuseRooms
PRIVAPP=$S/system/etc/permissions/privapp-permissions-muserooms.xml
HIDDENAPI=$S/system/etc/sysconfig/muserooms-hiddenapi.xml
MARK=$S/system/etc/muserooms-calls   # there: this script made MuseRooms a system app, so undo ends that
BT=com.android.bluetooth
SERVICES="$BT/.hfpclient.HeadsetClientService $BT/.pbapclient.PbapClientService $BT/.pbapclient.AuthenticationService"
# On, it would hand the calls to Android's own phone app.
PHONE_APP=$BT/.hfpclient.connserv.HfpClientConnectionService

problems=0
ok() { echo "  OK  $*"; }
ng() { echo "  NG  $*"; problems=$((problems + 1)); }
fail() { echo "ERROR: $*"; exit 1; }
sha() { sha256sum "$1" 2>/dev/null | cut -c1-64; }

# original, changed or unknown
kind() { # file, original sum, changed sum
    case "$(sha "$1")" in "$2") echo original ;; "$3") echo changed ;; *) echo unknown ;; esac
}
driver_kind() { kind "$DRIVER" $DRIVER_WAS $DRIVER_IS; }
library_kind() { kind "$LIBRARY" $LIBRARY_WAS $LIBRARY_IS; }

app_path() { pm path $PKG 2>/dev/null | sed -n 's/^package://p' | head -1; }

# SHA-256 of the certificate Android verified the installed MuseRooms against.
app_cert() {
    xml=$S/data/system/packages.xml
    i=$(sed -n "/<package name=\"$PKG\" /,/<\/package>/p" "$xml" | sed -n 's/.*<cert index="\([0-9]*\)".*/\1/p' | head -1)
    [ -n "$i" ] || return 0
    key=$(sed -n "s/.*<cert index=\"$i\" key=\"\([0-9a-f]*\)\".*/\1/p" "$xml" | head -1)
    [ -z "$key" ] || echo "$key" | xxd -r -p | sha256sum | cut -c1-64
}

# The device does not start when a system app asks for a privileged permission that is not listed for it.
unlisted_permission() {
    for p in $(dumpsys package $PKG | sed -n '/requested permissions:/,/install permissions:/p' |
        grep -o 'android\.permission\.[A-Z_]*' | sort -u); do
        [ "$p" != android.permission.BLUETOOTH_PRIVILEGED ] || continue
        case "$(dumpsys package permission "$p" | grep 'prot=')" in *privileged*) echo "$p"; return ;; esac
    done
}

# Never while a conversation or a phone call is on.
busy() {
    last=$(dumpsys activity service $PKG/$PKG.service.MuseRoomsService 2>/dev/null | grep -E 'Z (call|wake) ' | tail -1)
    case "$last" in
        ''|*"wake listening"*|*"wake mic_muted"*|*after_hangup*|*user_hangup*|*idle_timeout*|*end_word*|\
        *remote_stop*|*remote_end*|*overall_timeout*|*no_speech*|*back_button*|*phone_away*) return 1 ;;
        *) return 0 ;;
    esac
}

check_files() {
    case "$(driver_kind)" in
        original) ok 'The Bluetooth driver is the one this was made for' ;;
        changed) ok 'The Bluetooth driver is already set for calls' ;;
        *) ng 'The Bluetooth driver is not the one this was made for (LineageOS 18.1 v0.9 for checkers).' ;;
    esac
    case "$(library_kind)" in
        original) ok 'The Bluetooth library is the one this was made for' ;;
        changed) ok 'The Bluetooth library is already set for calls' ;;
        *) ng 'The Bluetooth library is not the one this was made for (LineageOS 18.1 v0.9 for checkers).' ;;
    esac
}

check() {
    [ "$(getprop ro.product.device)" = checkers ] || { ng 'Calls work on the Echo Show 5, 1st generation (checkers) only.'; return; }
    check_files
    # callaudio.rc starts it in a context only such a build has.
    if [ "$(getprop ro.build.type)" = userdebug ] && [ "$(getenforce)" = Permissive ]; then ok 'LineageOS lets callaudio run'
    else ng 'This LineageOS does not let callaudio run: it needs a userdebug build with SELinux permissive.'; fi
    if [ -z "$(app_path)" ]; then ng 'MuseRooms is not installed.'; else
        v=$(dumpsys package $PKG 2>/dev/null | sed -n 's/.*versionCode=\([0-9]*\).*/\1/p' | head -1)
        if [ "${v:-0}" -ge $APP_SINCE ]; then ok 'MuseRooms can take calls'; else ng 'This MuseRooms is too old: update it to 0.3.4 or later.'; fi
        if [ "$(app_cert)" = "${TEST_CERT:-$APP_CERT}" ]; then ok 'MuseRooms is a release build'; else ng 'The installed MuseRooms is not a release build.'; fi
        p=$(unlisted_permission)
        [ -z "$p" ] || ng "MuseRooms asks for $p: this script is too old for it. Take the newest one."
    fi
    if dumpsys device_policy | grep -A3 'Device Owner:' | grep -q "package=$PKG\$"; then ok 'MuseRooms runs as a kiosk'
    else ng 'MuseRooms does not run as a kiosk: run setup-kiosk first.'; fi
    # shellcheck disable=SC2046
    set -- $(df -k "$S/system" | tail -1)
    if [ "${4:-0}" -ge 20480 ]; then ok "Free space in the system area: $(($4 / 1024)) MB"
    else ng 'Too little free space in the system area: 20 MB is needed.'; fi
    if busy; then ng 'A conversation or a phone call may be on: end it first.'; else ok 'No conversation or phone call is on'; fi
}

# Puts a finished file in place in one step: a program that uses the old one keeps it until the restart.
place() { # new file (on the same storage), place, mode
    chown root:root "$1" && chmod "$3" "$1" && chcon u:object_r:system_file:s0 "$1" && mv -f "$1" "$2"
}
copy() { # file, place, mode
    cp "$1" "$2.new" && place "$2.new" "$2" "$3"
}
bytes() { # file, printf escape, places
    f=$1 b=$2; shift 2
    for at in "$@"; do
        # shellcheck disable=SC2059
        printf "$b" | dd of="$f" bs=1 seek="$at" conv=notrunc 2>/dev/null || return 1
    done
}
# Changes a copy, and lets it take the place of the file only when it came out exactly right.
change() { # file, sum it must have, printf escape, places
    file=$1 want=$2 b=$3; shift 3
    context=$(ls -Z "$file" | sed 's/ .*//')
    cp "$file" "$file.new" && bytes "$file.new" "$b" "$@" && [ "$(sha "$file.new")" = "$want" ] &&
        chown root:root "$file.new" && chmod 644 "$file.new" && chcon "$context" "$file.new" && mv -f "$file.new" "$file" && return
    rm -f "$file.new"
    return 1
}

writable() { mount -o rw,remount / || fail 'The system area cannot be changed. Nothing was changed.'; }
# Often busy; the restart makes it read-only again. Android writes the services' states about 10 seconds later.
settle() { sync; sleep 12; sync; mount -o ro,remount / 2>/dev/null; }

put_in() {
    for o in $OVERLAYS; do
        mkdir -p "$OVERLAY/$o" && chmod 755 "$OVERLAY/$o" && chcon u:object_r:system_file:s0 "$OVERLAY/$o" &&
            copy "$HERE/$o.apk" "$OVERLAY/$o/$o.apk" 644 || return 1
    done
    copy "$HERE/callaudio" "$CALLAUDIO" 755 && copy "$HERE/callaudio.rc" "$CALLAUDIO_RC" 644 || return 1
    # As a system app MuseRooms may answer calls (BluetoothHeadsetClient) and ask for the contacts.
    if [ ! -e "$APP/MuseRooms.apk" ]; then
        echo 'made MuseRooms a system app' >"$MARK.new" && place "$MARK.new" "$MARK" 644 || return 1
        # The permission files first: the app must never be there without them.
        echo "<permissions><privapp-permissions package=\"$PKG\"><permission name=\"android.permission.BLUETOOTH_PRIVILEGED\"/></privapp-permissions></permissions>" >"$PRIVAPP.new" &&
            place "$PRIVAPP.new" "$PRIVAPP" 644 &&
            echo "<config><hidden-api-whitelisted-app package=\"$PKG\"/></config>" >"$HIDDENAPI.new" &&
            place "$HIDDENAPI.new" "$HIDDENAPI" 644 &&
            mkdir -p "$APP" && chmod 755 "$APP" && chcon u:object_r:system_file:s0 "$APP" &&
            copy "$S$(app_path)" "$APP/MuseRooms.apk" 644 || return 1
    fi
    # Bluetooth does not start until the services its overlays name are on.
    for c in $SERVICES; do pm enable "$c" >/dev/null || return 1; done
    pm disable "$PHONE_APP" >/dev/null || return 1
    # Muse still asks on the screen before it gets anything of these.
    for p in READ_CONTACTS READ_CALL_LOG; do pm grant $PKG android.permission.$p || return 1; done
    [ "$(library_kind)" = changed ] || change "$LIBRARY" $LIBRARY_IS '\020' $LIBRARY_AT || return 1
    [ "$(driver_kind)" = changed ] || change "$DRIVER" $DRIVER_IS '\001' $DRIVER_AT || return 1
}

take_out() {
    rc=0
    [ "$(driver_kind)" != changed ] || change "$DRIVER" $DRIVER_WAS '\000' $DRIVER_AT || rc=1
    [ "$(library_kind)" != changed ] || change "$LIBRARY" $LIBRARY_WAS '\000' $LIBRARY_AT || rc=1
    for o in $OVERLAYS; do rm -rf "${OVERLAY:?}/$o" || rc=1; done
    rm -f "$CALLAUDIO" "$CALLAUDIO_RC" || rc=1
    for c in $SERVICES $PHONE_APP; do pm default-state "$c" >/dev/null || rc=1; done
    if [ -e "$MARK" ]; then
        # The app and its data stay: when it runs from here, it is installed as an ordinary app first.
        case "$(app_path)" in /system/*) pm install -r "$APP/MuseRooms.apk" >/dev/null || return 1 ;; esac
        rm -rf "$APP" && rm -f "$PRIVAPP" "$HIDDENAPI" "$MARK" || rc=1
    fi
    return $rc
}

case "${1:-}" in
check)
    check
    [ $problems = 0 ] ;;
check-undo)
    [ "$(getprop ro.product.device)" = checkers ] || { ng 'This is not an Echo Show 5, 1st generation (checkers).'; exit 1; }
    check_files
    if busy; then ng 'A conversation or a phone call may be on: end it first.'; else ok 'No conversation or phone call is on'; fi
    [ $problems = 0 ] ;;
install)
    check >/dev/null
    [ $problems = 0 ] || fail 'Something changed since the check. Nothing was changed: run this again.'
    writable
    if put_in; then settle; echo 'The Echo Show is ready for calls after a restart.'; else
        if take_out; then settle; fail 'It did not work, and everything was put back as it was.'
        else settle; fail 'It did not work, and not everything could be put back. Do not restart; run this with --undo.'; fi
    fi ;;
undo)
    ! busy || fail 'A conversation or a phone call may be on. Nothing was changed.'
    writable
    take_out || { settle; fail 'Not everything could be put back. Run this with --undo again.'; }
    settle
    [ "$(driver_kind)" = original ] && [ "$(library_kind)" = original ] || fail 'The original Bluetooth files are not back.'
    echo 'The original Bluetooth files are back.' ;;
status)
    if [ "$(library_kind)" = changed ]; then ok 'The Bluetooth library is set for calls'; else ng 'The Bluetooth library is not set for calls.'; fi
    if [ "$(driver_kind)" = changed ]; then ok 'The Bluetooth driver is set for calls'; else ng 'The Bluetooth driver is not set for calls.'; fi
    if [ "$(getprop init.svc.callaudio)" = running ]; then ok 'callaudio runs'; else ng 'callaudio does not run.'; fi
    bluetooth=$(dumpsys bluetooth_manager 2>/dev/null)
    case "$bluetooth" in *"state: ON"*) ok 'Bluetooth is on' ;; *) ng 'Bluetooth is not on.' ;; esac
    case "$bluetooth" in *"Profile: HeadsetClientService"*) ok 'The Echo Show can take calls' ;; *) ng 'Bluetooth does not offer to take calls.' ;; esac
    [ $problems = 0 ] ;;
*) sed -n '2,13p' "$0"; exit 2 ;;
esac
