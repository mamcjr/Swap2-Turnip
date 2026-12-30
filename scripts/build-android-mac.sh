#!/bin/bash
# The release build on a Mac (Apple silicon), for when the PC is not at hand: a Mesa worktree of the base with the
# shipping patches, cross-built for Android arm64 / KGSL with the Android SDK's NDK r30, packed as the adrenotools zip.
# Needs Homebrew bison (Xcode's 2.3 fails on ir3_parser.y) and a venv with meson, ninja and mako.
# Usage: MESA=<mesa clone> WORK=<folder> VENV=<venv> build-android-mac.sh [name]
# Example (2026-12-24): MESA=~/turnip/mesa WORK=~/turnip VENV=~/turnip/venv build-android-mac.sh Swap2-Turnip
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
P=$(cd "$here/../patches" && pwd)
BASE=da3f9ea9b1
REL="0001 0002 0004 0005c 0007 0010 0012 0013 0014 0019 0024 0025"   # 0001 0002 0004 and build-release.sh's REL
NAME=${1:-Swap2-Turnip}
NDK=${NDK:-$HOME/Library/Android/sdk/ndk/30.0.16248370}
TC=$NDK/toolchains/llvm/prebuilt/darwin-x86_64/bin
export PATH=/opt/homebrew/opt/bison/bin:$VENV/bin:$PATH
SRC=$WORK/mesa-rel; BUILD=$WORK/build-android-rel
[ -d "$SRC" ] || git -C "$MESA" worktree add -q --detach "$SRC" $BASE
git -C "$SRC" checkout -q -f --detach $BASE && git -C "$SRC" clean -qfd
for n in $REL; do f=$(ls "$P"/$n-*.patch); git -C "$SRC" apply "$f"; echo "applied $(basename "$f")"; done
cat > "$WORK/android-rel.cross" <<CROSS
[binaries]
ar = '$TC/llvm-ar'
c = ['$TC/aarch64-linux-android29-clang']
cpp = ['$TC/aarch64-linux-android29-clang++', '-fno-exceptions', '-fno-unwind-tables', '-fno-asynchronous-unwind-tables', '-Wno-c++11-narrowing']
c_ld = 'lld'
cpp_ld = 'lld'
strip = '$TC/llvm-strip'
pkg-config = ['/usr/bin/false']
[host_machine]
system = 'android'
cpu_family = 'aarch64'
cpu = 'armv8'
endian = 'little'
CROSS
# As build-android.sh; -static-libstdc++ goes to the link (clang++ rejects it on a compile), and perfetto is off (no
# subprojects download).
if [ ! -f "$BUILD/build.ninja" ]; then
  meson setup "$BUILD" "$SRC" --cross-file "$WORK/android-rel.cross" -Dcpp_link_args=-static-libstdc++ \
    -Dbuildtype=release -Db_ndebug=true -Dstrip=true \
    -Dplatforms=android -Dplatform-sdk-version=36 -Dandroid-stub=true -Dandroid-libbacktrace=disabled \
    -Dgallium-drivers= -Dvulkan-drivers=freedreno -Dfreedreno-kmds=kgsl \
    -Dvulkan-beta=true -Degl=disabled -Dgles1=disabled -Dgles2=disabled -Dopengl=false -Dglx=disabled \
    -Dllvm=disabled -Dzstd=disabled -Dexpat=disabled -Dvalgrind=disabled -Dlibunwind=disabled \
    -Dcpp_rtti=false -Db_lto=false -Dperfetto=false
fi
ninja -C "$BUILD" src/freedreno/vulkan/libvulkan_freedreno.so | tail -1
stage=$(mktemp -d)
"$TC/llvm-strip" --strip-unneeded -o "$stage/libvulkan_freedreno.so" "$BUILD/src/freedreno/vulkan/libvulkan_freedreno.so"
cat > "$stage/meta.json" <<META
{"schemaVersion": 1, "name": "$NAME", "description": "Turnip built by Swap2-Native, A8xx Android/KGSL, release (Mesa $BASE + patches $REL)", "author": "Swap2-Native", "packageVersion": "1", "vendor": "Mesa", "driverVersion": "Vulkan 1.4", "minApi": 29, "libraryName": "libvulkan_freedreno.so"}
META
zip="$WORK/Swap2-Turnip-$BASE-release.zip"
rm -f "$zip"; (cd "$stage" && zip -q "$zip" meta.json libvulkan_freedreno.so); rm -rf "$stage"
shasum -a 256 "$zip"
