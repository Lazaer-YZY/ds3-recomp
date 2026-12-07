#!/usr/bin/env bash
# The Rebuild Tool for the phone, from OUR recompiler tree (~/ds3w/rebuild-tool: upstream at the refs/PINS.txt pin plus
# patches/rebuild-tool 0001-0009, the tree every PC AOT build uses), so the APK can build DS3's native code on the phone.
# Upstream's APK fetches its own release package (bb-recomp-android-aarch64.tar.xz, Bloodborne's tool without our patches); our
# play builds set BB_SKIP_RECOMP=1 because of that. This makes the same package from our tree with upstream's own scripts:
#   1. LLVM 23.1.3 sources and mimalloc 3.6.0 (the URLs package-windows.sh uses; downloads approved by the owner 2026-12-07);
#   2. arm64/package-android.sh: arm64/build.sh android (NDK r29 bionic; LLVM + LLD built for AArch64 Android, then bb-recomp),
#      then out/android/ and out/dist/bb-recomp-android-aarch64.tar.xz (+ .sha256);
#   3. the tarball copied to /mnt/c/ds3/out/recomp-android/ (git-ignored).
# Start: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','build_rebuild_tool_android.sh'
# Log ~/ds3w/run_build_rebuild_tool_android.log. Env: JOBS (default 8; LLVM is most of the time on the first run).
set -euo pipefail
if [ -z "${BUILD_LOCK_HELD:-}" ]; then
  BUILD_LOCK_PID=$$ bash "$(dirname "$0")/build_lock.sh" take "$(basename "$0" .sh)" "${BUILD_MIN:-150}" || exit 3
  export BUILD_LOCK_HELD=1
  trap 'bash "$(dirname "$0")/build_lock.sh" release "$(basename "$0" .sh)"' EXIT
fi
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
cd "$HOME/ds3w/rebuild-tool"
deps=$PWD/.local-deps
V=23.1.3
log "tool tree $(git rev-parse --short HEAD), $(git diff --stat | tail -1)"
grep -q BBR_DISPATCH_GUARDS src/compile.cpp || { log "the tree lacks patch 0009 (dispatch guards): not our tool tree"; exit 1; }

src=$deps/llvm/src/llvm-project-$V.src
if [ ! -d "$src/llvm" ]; then
  mkdir -p "$deps/llvm/dl" "$deps/llvm/src"
  f=$deps/llvm/dl/llvm-project-$V.src.tar.xz
  [ -f "$f" ] || { log "download llvm-project-$V.src.tar.xz"; curl -fL --retry 3 -o "$f.part" "https://github.com/llvm/llvm-project/releases/download/llvmorg-$V/llvm-project-$V.src.tar.xz"; mv "$f.part" "$f"; }
  log "unpack LLVM sources"
  (cd "$deps/llvm/src" && tar xf "$f")
fi
mi=$deps/mimalloc/mimalloc-3.6.0
if [ ! -f "$mi/src/static.c" ]; then
  mkdir -p "$deps/mimalloc"
  log "download mimalloc 3.6.0"
  curl -fL --retry 3 -o "$deps/mimalloc/mimalloc.tar.gz" https://github.com/microsoft/mimalloc/archive/refs/tags/v3.6.0.tar.gz
  tar -xf "$deps/mimalloc/mimalloc.tar.gz" -C "$deps/mimalloc"
fi

fex=$PWD/out/recomp-fex
[ -f "$fex/FEXCore/CMakeLists.txt" ] || fex=$(dirname "$(find "$PWD/out" -maxdepth 4 -path '*FEXCore/CMakeLists.txt' | head -1)")/..
log "FEX tree $fex"
log "package-android.sh (NDK build of bb-recomp; LLVM for Android on the first run)"
BB_JOBS=${JOBS:-8} BB_X86_DEPS=$deps BB_FEX_TREE=$fex BB_NDK=$deps/android/ndk/android-ndk-r29 nice -n 10 arm64/package-android.sh
ls -la out/dist/
mkdir -p /mnt/c/ds3/out/recomp-android
cp -f out/dist/bb-recomp-android-aarch64.tar.xz* /mnt/c/ds3/out/recomp-android/
log "done: $(cat out/dist/bb-recomp-android-aarch64.tar.xz.sha256 2>/dev/null || sha256sum out/dist/bb-recomp-android-aarch64.tar.xz)"
