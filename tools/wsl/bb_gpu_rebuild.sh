#!/usr/bin/env bash
# Fast loop for renderer changes: apply our Bloodborne-Android patches (patches/bb-android/*.patch, in
# order, idempotent) to the WSL build tree, rebuild only libbbgpu.so (incremental ninja), strip it, and
# copy it to out/bb-android/libbbgpu.so for tools/device/bb_push_gpu.sh. The tree must have been built
# once by build_bb_android.sh. Expected: 1-6 minutes, depending on which files changed.
set -euo pipefail
# The one-WSL-build rule (tools/wsl/build_lock.sh; BUILD_MIN is the deadline): ~/ds3w/.build.lock while this runs.
if [ -z "${BUILD_LOCK_HELD:-}" ]; then
  BUILD_LOCK_PID=$$ bash "$(dirname "$0")/build_lock.sh" take "$(basename "$0" .sh)" "${BUILD_MIN:-90}" || exit 3
  export BUILD_LOCK_HELD=1
  trap 'bash "$(dirname "$0")/build_lock.sh" release "$(basename "$0" .sh)"' EXIT
fi
PROJ=${PROJ:-"/mnt/c/Personal Project/DS3 Recomp"}
SRC=$HOME/ds3w/bb-android
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
cd "$SRC"
# Applied patches are recorded in .ds3_patches_applied (a reverse check fails once a later patch
# changes lines next to an earlier one's).
touch .ds3_patches_applied
for p in "$PROJ"/patches/bb-android/*.patch; do
  [ -f "$p" ] || continue
  n=$(basename "$p")
  if grep -qx "$n" .ds3_patches_applied; then log "already applied: $n"; continue; fi
  git apply "$p" || { log "FAILED to apply $n"; exit 1; }
  echo "$n" >> .ds3_patches_applied
  log "applied: $n"
done
log "ninja bbgpu"
t0=$SECONDS
nice -n 10 ninja -C out/bionic/gpu -j 6 bbgpu > "$HOME/ds3w/bbgpu-incr.log" 2>&1 || { grep -v '^\[' "$HOME/ds3w/bbgpu-incr.log" | tail -40; exit 1; }
log "built in $((SECONDS - t0)) s"
strip=$(ls -d .local-deps/android/sdk/ndk/*/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-strip | head -1)
mkdir -p /mnt/c/ds3/out/bb-android
"$strip" --strip-unneeded -o /mnt/c/ds3/out/bb-android/libbbgpu.so out/bionic/gpu/libbbgpu.so
ls -la /mnt/c/ds3/out/bb-android/libbbgpu.so
sha256sum /mnt/c/ds3/out/bb-android/libbbgpu.so
