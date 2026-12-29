#!/bin/sh
# Builds the three overlays that calls on the Echo Show need, into the given output folder.
# Usage: overlays/calls/build.sh <out-dir>
set -e
here=$(cd "$(dirname "$0")" && pwd)
out=${1:?out dir}
sdk=${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/opt/homebrew/share/android-commandlinetools}}
bt=$(ls -d "$sdk"/build-tools/*/ | tail -1)
jar=${ANDROID_JAR:-$(ls "$sdk"/platforms/*/android.jar | tail -1)}
mkdir -p "$out"
build() { # folder, name
  "$bt/aapt2" compile --dir "$here/$1/res" -o "$out/res.zip"
  "$bt/aapt2" link -o "$out/unsigned.apk" -I "$jar" --manifest "$here/$1/AndroidManifest.xml" "$out/res.zip"
  "$bt/zipalign" -f 4 "$out/unsigned.apk" "$out/aligned.apk"
  "$bt/apksigner" sign --v4-signing-enabled false --ks "$HOME/.android/debug.keystore" --ks-pass pass:android \
    --out "$out/$2.apk" "$out/aligned.apk"
  rm -f "$out/res.zip" "$out/unsigned.apk" "$out/aligned.apk"
  echo "$out/$2.apk"
}
build hfp-client MuseRoomsHfpClient
build voice-capable MuseRoomsVoiceCapable
build pbap-client MuseRoomsPbapClient
