#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

echo "==> Building jsonic_native (Rust)..."

case "${1:-host}" in
  host)
    cargo build --release
    echo "==> Built: target/release/libjsonic_native.so"
    ;;
  android)
    echo "==> Cross-compiling for Android..."
    rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android 2>/dev/null || true
    NDK="${ANDROID_NDK:-$HOME/Android/Sdk/ndk/*}"
    TOOLCHAIN="$NDK/toolchains/llvm/prebuilt/linux-x86_64"
    export CC_aarch64_linux_android="$TOOLCHAIN/bin/aarch64-linux-android21-clang"
    export CC_armv7_linux_androideabi="$TOOLCHAIN/bin/armv7a-linux-androideabi21-clang"
    export CC_x86_64_linux_android="$TOOLCHAIN/bin/x86_64-linux-android21-clang"
    export CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER="$CC_aarch64_linux_android"
    export CARGO_TARGET_ARMV7_LINUX_ANDROIDEABI_LINKER="$CC_armv7_linux_androideabi"
    export CARGO_TARGET_X86_64_LINUX_ANDROID_LINKER="$CC_x86_64_linux_android"

    OUT="$(dirname "$0")/../build/android"
    mkdir -p "$OUT/arm64-v8a" "$OUT/armeabi-v7a" "$OUT/x86_64"

    cargo build --target aarch64-linux-android --release
    cp target/aarch64-linux-android/release/libjsonic_native.so "$OUT/arm64-v8a/"

    cargo build --target armv7-linux-androideabi --release
    cp target/armv7-linux-androideabi/release/libjsonic_native.so "$OUT/armeabi-v7a/"

    cargo build --target x86_64-linux-android --release
    cp target/x86_64-linux-android/release/libjsonic_native.so "$OUT/x86_64/"

    echo "==> Android libs built in $OUT"
    echo "==> Copy to android/app/src/main/jniLibs/<abi>/ for bundling"
    ;;
  clean)
    cargo clean
    rm -rf ../build/android
    echo "==> Cleaned"
    ;;
  *)
    echo "Usage: $0 [host|android|clean]"
    exit 1
    ;;
esac
