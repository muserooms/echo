#!/bin/sh
# Builds MuseRoomsBtCoverArt.apk (a static overlay on com.android.bluetooth) into the given output folder.
# Usage: overlays/bt-coverart/build.sh <out-dir>
set -e
here=$(cd "$(dirname "$0")" && pwd)
out=${1:?out dir}
sdk=${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/opt/homebrew/share/android-commandlinetools}}
bt=$(ls -d "$sdk"/build-tools/*/ | tail -1)
jar=${ANDROID_JAR:-$(ls "$sdk"/platforms/*/android.jar | tail -1)}
mkdir -p "$out"
"$bt/aapt2" compile --dir "$here/res" -o "$out/res.zip"
"$bt/aapt2" link -o "$out/unsigned.apk" -I "$jar" --manifest "$here/AndroidManifest.xml" "$out/res.zip"
"$bt/zipalign" -f 4 "$out/unsigned.apk" "$out/aligned.apk"
"$bt/apksigner" sign --ks "$HOME/.android/debug.keystore" --ks-pass pass:android \
  --out "$out/MuseRoomsBtCoverArt.apk" "$out/aligned.apk"
rm -f "$out/res.zip" "$out/unsigned.apk" "$out/aligned.apk"
echo "$out/MuseRoomsBtCoverArt.apk"
