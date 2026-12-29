#!/bin/sh
# Writes the setup scripts of a release, setup-kiosk and setup-calls (.sh and .ps1): this repository's
# copies with the tag and the checksums of the files they install in them, so they accept only the
# files they were released with. Puts calls-device.sh beside them.
#
#   scripts/stamp-setup.sh <tag> <folder with the overlay APKs, callaudio and callaudio.rc>   writes there
set -eu
[ $# = 2 ] || { sed -n '2,6p' "$0" >&2; exit 2; }
tag=$1 out=$2
src=$(dirname "$0")
if command -v sha256sum >/dev/null 2>&1; then sum="sha256sum"; else sum="shasum -a 256"; fi

# name=sha256 for each file; the name is written without the ending $1.
sums_of() {
    end=$1; shift
    for f in "$@"; do
        [ -f "$out/$f" ] || { echo "ERROR: no $out/$f" >&2; exit 1; }
        printf '%s=%s ' "${f%"$end"}" "$($sum "$out/$f" | awk '{print $1}')"
    done
}
stamp() { # script without its ending, name of the sums in .sh, in .ps1, the sums
    sed -e "s|^RELEASE=\"\"\$|RELEASE=\"$tag\"|" -e "s|^$2=\"\"\$|$2=\"$4\"|" "$src/$1.sh" >"$out/$1.sh"
    sed -e "s|^\\\$Release = ''\$|\$Release = '$tag'|" -e "s|^\\\$$3 = ''\$|\$$3 = '$4'|" "$src/$1.ps1" >"$out/$1.ps1"
    grep -qxF "RELEASE=\"$tag\"" "$out/$1.sh" && grep -qxF "$2=\"$4\"" "$out/$1.sh" &&
        grep -qxF "\$Release = '$tag'" "$out/$1.ps1" && grep -qxF "\$$3 = '$4'" "$out/$1.ps1" ||
        { echo "ERROR: could not stamp $1" >&2; exit 1; }
}

cp "$src/calls-device.sh" "$out/calls-device.sh"
kiosk=$(sums_of .apk MuseRoomsNoBars.apk MuseRoomsVolumePanel.apk MuseRoomsBtCoverArt.apk)
calls=$(sums_of '' calls-device.sh callaudio callaudio.rc MuseRoomsHfpClient.apk MuseRoomsVoiceCapable.apk MuseRoomsPbapClient.apk)
stamp setup-kiosk OVERLAY_SUMS OverlaySums "${kiosk% }"
stamp setup-calls FILE_SUMS FileSums "${calls% }"
