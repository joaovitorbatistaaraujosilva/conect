#!/bin/bash
# Builds librustdesk.so (arm64-v8a) inside WSL (Ubuntu) and copies it to the Windows tree.
# Run from Windows:  wsl -d Ubuntu -- bash /mnt/c/Projetos/conect/build_android_lib.sh
# Needs in WSL: rustup 1.75 + aarch64-linux-android target, cargo-ndk 3.1.2,
#               NDK r28c in ~/android/android-ndk-r28c, vcpkg in ~/vcpkg (commit 120deac3).
set -e -o pipefail
source "$HOME/.cargo/env"
export ANDROID_NDK_HOME="$HOME/android/android-ndk-r28c"
export ANDROID_NDK_ROOT="$ANDROID_NDK_HOME"
export ANDROID_NDK="$ANDROID_NDK_HOME"
export VCPKG_ROOT="$HOME/vcpkg"
SRC=/mnt/c/Projetos/conect
DST="$HOME/conect"

echo "=== sync source"
mkdir -p "$DST"
rsync -a --delete \
  --exclude /target --exclude /.git --exclude /flutter/build --exclude /flutter/.dart_tool \
  --exclude /vcpkg_installed --exclude /flutter/android/.gradle --exclude /flutter/android/app/build --exclude '*.exe' --exclude '*.apk' --exclude /flutter/android/key.properties \
  "$SRC/" "$DST/"

cd "$DST"
# Windows checkout uses CRLF (core.autocrlf); scripts and vcpkg patches need LF
grep -rIl $'\r' res/vcpkg flutter/*.sh vcpkg.json 2>/dev/null | xargs -r sed -i 's/\r$//'

echo "=== vcpkg deps (arm64-v8a)"
if [ ! -f "$VCPKG_ROOT/installed/arm64-android/lib/libavcodec.a" ]; then
  bash flutter/build_android_deps.sh arm64-v8a
else
  echo "already built"
fi

echo "=== cargo ndk"
cargo +1.75 ndk --platform 21 --target aarch64-linux-android build --locked --release --features flutter,hwcodec

echo "=== copy back"
OUT="$SRC/flutter/android/app/src/main/jniLibs/arm64-v8a"
mkdir -p "$OUT"
cp target/aarch64-linux-android/release/liblibrustdesk.so "$OUT/librustdesk.so"
cp "$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/sysroot/usr/lib/aarch64-linux-android/libc++_shared.so" "$OUT/"
ls -la "$OUT"
# Version compiled into librustdesk.so, checked by build_android_apk.bat
grep -m1 '^version = ' Cargo.toml | cut -d'"' -f2 > "$SRC/flutter/android/app/android_lib_version.txt"
echo "librustdesk.so version: $(cat "$SRC/flutter/android/app/android_lib_version.txt")"
echo BUILD_RUST_OK
