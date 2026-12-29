#!/bin/sh
# Builds callaudio, the program that carries the sound of phone calls on the Echo Show, into the given folder.
# Usage: callaudio/build.sh <out-dir>      needs an Android NDK (ANDROID_NDK_HOME, or in the Android SDK)
set -eu
here=$(cd "$(dirname "$0")" && pwd)
out=${1:?out dir}
sdk=${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/opt/homebrew/share/android-commandlinetools}}
ndk=${ANDROID_NDK_HOME:-$(find "$sdk/ndk" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -V | tail -1)}
clang=$(find "$ndk/toolchains/llvm/prebuilt" -name armv7a-linux-androideabi30-clang 2>/dev/null | head -1)
[ -n "$clang" ] || { echo "ERROR: no Android NDK was found. Set ANDROID_NDK_HOME." >&2; exit 1; }
mkdir -p "$out"
flags='-O2 -Wall -Wextra -Werror'
# The part that needs no device is tested on this computer first.
# shellcheck disable=SC2086
cc $flags -o "$out/queue_test" "$here/test/queue_test.c" "$here/src/queue.c"
"$out/queue_test"
rm "$out/queue_test"
# shellcheck disable=SC2086
"$clang" $flags -s -o "$out/callaudio" "$here"/src/*.c -llog
cp "$here/callaudio.rc" "$out/callaudio.rc"
echo "$out/callaudio"
