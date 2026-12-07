#!/usr/bin/env bash
# Build the Android rebuild tool (FEXCore IR -> LLVM -> arm64 recompiler, ducvd89/Bloodborne-android-rebuild-tool)
# inside WSL2 (Ubuntu 24.04), from the pinned clone in refs/, the way upstream's package.sh builds its release:
# LLVM 23.1.3 official release, Ubuntu 22.04 sysroot, static zlib/zstd/SDL3, FEX 2609.1 fetched on configure.
# Then NDK r29 (needed by --so / --game to write the arm64 library).
#
# Runs as the normal WSL user, in the WSL filesystem (~/ds3w), because /mnt/c is slow for builds.
# Usage (from Windows): wsl -d Ubuntu-24.04 -- bash "/mnt/c/Personal Project/DS3 Recomp/tools/wsl/build_rebuild_tool.sh"
# Env: JOBS (default 6: WSL has 15 GB, upstream peaks at 13-16 GB with 22 jobs).
set -euo pipefail
# The one-WSL-build rule (tools/wsl/build_lock.sh; BUILD_MIN is the deadline): ~/ds3w/.build.lock while this runs.
if [ -z "${BUILD_LOCK_HELD:-}" ]; then
  BUILD_LOCK_PID=$$ bash "$(dirname "$0")/build_lock.sh" take "$(basename "$0" .sh)" "${BUILD_MIN:-90}" || exit 3
  export BUILD_LOCK_HELD=1
  trap 'bash "$(dirname "$0")/build_lock.sh" release "$(basename "$0" .sh)"' EXIT
fi
PROJ=${PROJ:-"/mnt/c/Personal Project/DS3 Recomp"}
WORK=${WORK:-$HOME/ds3w}
JOBS=${JOBS:-6}
mkdir -p "$WORK"
cd "$WORK"
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }

pin=$(awk '$1=="ducvd89/Bloodborne-android-rebuild-tool"{print $2}' "$PROJ/refs/PINS.txt")
if [ ! -d rebuild-tool/.git ]; then git clone -q "$PROJ/refs/Bloodborne-android-rebuild-tool" rebuild-tool; fi
git -C rebuild-tool -c advice.detachedHead=false checkout -q "$pin"
cd rebuild-tool
log "rebuild tool at $(git rev-parse --short HEAD)"

# fetch-deps.sh skips the download when the archive file exists, so an interrupted download would
# be unpacked half. Test it first and start over if it is damaged.
arc=.local-deps/llvm/dl/LLVM-23.1.3-Linux-X64.tar.zst
if [ -f "$arc" ] && [ ! -x .local-deps/llvm/x/LLVM-23.1.3-Linux-X64/bin/clang ] && ! zstd -q -t --long=31 "$arc" 2>/dev/null; then
  log "removing a damaged or partial $arc"
  rm -f "$arc"
  rm -rf .local-deps/llvm/x && mkdir -p .local-deps/llvm/x
fi
# archive.ubuntu.com refuses Python's default client for .deb files (403), so fetch the sysroot's
# packages with curl into the folder fetch-sysroot.py reads (it skips files that are there).
sysroot=.local-deps/sysroot-jammy
if [ ! -f "$sysroot/usr/include/GL/glx.h" ]; then
  log "sysroot packages via curl"
  # fetch-sysroot.py opens the file before its download fails, so a refused download leaves an
  # empty .deb: drop every file that is not an ar archive.
  mkdir -p "$sysroot/.debs"
  for f in "$sysroot"/.debs/*.deb; do
    [ -f "$f" ] || continue
    [ "$(head -c 7 "$f")" = '!<arch>' ] || { log "removing invalid $(basename "$f")"; rm -f "$f"; }
  done
  python3 "$PROJ/tools/wsl/sysroot_urls.py" "$sysroot"
  while read -r u; do
    f="$sysroot/.debs/$(basename "$u")"
    [ -f "$f" ] && continue
    curl -fsSL --retry 3 -o "$f.part" "$u" && mv "$f.part" "$f" || { log "download failed: $u"; exit 1; }
  done < "$sysroot/.debs/urls.txt"
fi
log "fetch-deps.sh (LLVM 23.1.3 release, sysroot, zlib, zstd, SDL3, imgui)"
BB_JOBS=$JOBS ./fetch-deps.sh > "$WORK/fetch-deps.log" 2>&1 || { tail -30 "$WORK/fetch-deps.log"; exit 1; }

deps=$PWD/.local-deps
llvm=$deps/llvm/x/LLVM-23.1.3-Linux-X64
log "configure (as package.sh, bundled)"
cmake -S . -B out/recomp-linux -G Ninja -DBB_RECOMP_BUNDLED=ON \
    -DBB_RECOMP_TOOLCHAIN_FILE="$PWD/linux-jammy-toolchain.cmake" -DBB_SYSROOT="$deps/sysroot-jammy" -DBB_LLVM_ROOT="$llvm" \
    -DBB_RECOMP_LLVM_DIR="$llvm/lib/cmake/llvm" -DBB_RECOMP_DEPS_PREFIX="$deps/deps/prefix-jammy" \
    -DBB_RECOMP_SDL_PREFIX="$deps/sdl/prefix-linux" -DBB_RECOMP_IMGUI_DIR="$(ls -d "$deps"/imgui/imgui-* | head -1)" \
    -DBB_RECOMP_JOBS="$JOBS" -DBB_RECOMP_NASM="$(command -v nasm)" > "$WORK/configure.log" 2>&1 || { tail -30 "$WORK/configure.log"; exit 1; }
log "build (-j $JOBS)"
nice -n 10 cmake --build out/recomp-linux -j "$JOBS" > "$WORK/build.log" 2>&1 || { tail -40 "$WORK/build.log"; exit 1; }
ls -la out/recomp-linux/bb-recomp* 2>/dev/null || find out/recomp-linux -maxdepth 3 -name 'bb-recomp*' -type f

log "fetch-ndk.sh (NDK r29)"
./fetch-ndk.sh > "$WORK/fetch-ndk.log" 2>&1 || { tail -10 "$WORK/fetch-ndk.log"; exit 1; }
log "done"
