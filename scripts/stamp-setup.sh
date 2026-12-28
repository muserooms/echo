#!/bin/sh
# Writes the setup-kiosk.sh and setup-kiosk.ps1 of a release: this repository's copies with the tag
# and the checksums of the overlays in them, so they accept only the overlays they were released with.
#
#   scripts/stamp-setup.sh <tag> <folder with the overlay APKs>   writes both there
set -eu
[ $# = 2 ] || { sed -n '2,5p' "$0" >&2; exit 2; }
src=$(dirname "$0")
if command -v sha256sum >/dev/null 2>&1; then sum="sha256sum"; else sum="shasum -a 256"; fi
sums=
for o in MuseRoomsNoBars MuseRoomsVolumePanel MuseRoomsBtCoverArt; do
    [ -f "$2/$o.apk" ] || { echo "ERROR: no $2/$o.apk" >&2; exit 1; }
    sums="$sums $o=$($sum "$2/$o.apk" | awk '{print $1}')"
done
sums=${sums# }
sed -e "s|^RELEASE=\"\"\$|RELEASE=\"$1\"|" -e "s|^OVERLAY_SUMS=\"\"\$|OVERLAY_SUMS=\"$sums\"|" \
    "$src/setup-kiosk.sh" >"$2/setup-kiosk.sh"
sed -e "s|^\\\$Release = ''\$|\$Release = '$1'|" -e "s|^\\\$OverlaySums = ''\$|\$OverlaySums = '$sums'|" \
    "$src/setup-kiosk.ps1" >"$2/setup-kiosk.ps1"
grep -qxF "RELEASE=\"$1\"" "$2/setup-kiosk.sh" && grep -qxF "OVERLAY_SUMS=\"$sums\"" "$2/setup-kiosk.sh" &&
    grep -qxF "\$Release = '$1'" "$2/setup-kiosk.ps1" && grep -qxF "\$OverlaySums = '$sums'" "$2/setup-kiosk.ps1" ||
    { echo "ERROR: could not stamp the setup scripts" >&2; exit 1; }
