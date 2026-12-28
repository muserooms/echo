#!/bin/sh
# Writes the setup-kiosk.sh of a release: this repository's copy with the tag and the checksums of
# the overlays in it, so the script accepts only the overlays it was released with.
#
#   scripts/stamp-setup.sh <tag> <folder with the overlay APKs>   writes setup-kiosk.sh there
set -eu
[ $# = 2 ] || { sed -n '2,5p' "$0" >&2; exit 2; }
src=$(dirname "$0")/setup-kiosk.sh
if command -v sha256sum >/dev/null 2>&1; then sum="sha256sum"; else sum="shasum -a 256"; fi
sums=
for o in MuseRoomsNoBars MuseRoomsVolumePanel MuseRoomsBtCoverArt; do
    [ -f "$2/$o.apk" ] || { echo "ERROR: no $2/$o.apk" >&2; exit 1; }
    sums="$sums $o=$($sum "$2/$o.apk" | awk '{print $1}')"
done
sed -e "s|^RELEASE=\"\"\$|RELEASE=\"$1\"|" -e "s|^OVERLAY_SUMS=\"\"\$|OVERLAY_SUMS=\"${sums# }\"|" "$src" >"$2/setup-kiosk.sh"
grep -q "^RELEASE=\"$1\"\$" "$2/setup-kiosk.sh" && grep -q '^OVERLAY_SUMS="MuseRoomsNoBars=' "$2/setup-kiosk.sh" ||
    { echo "ERROR: could not stamp setup-kiosk.sh" >&2; exit 1; }
