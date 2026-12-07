#!/usr/bin/env bash
# Adds the prefetch lowering (patches/rebuild-tool/0010-prefetch.patch: BBR_PREFETCH=1 turns x86 PREFETCH* into llvm.prefetch / AArch64
# PRFM; inert when unset, so a build without it is the same code) to the rebuild tool in ~/ds3w/rebuild-tool and rebuilds it
# incrementally. The first time the old binary is kept as bb-recomp.pre-prefetch beside it, and the sources as ~/ds3w/prefetch/orig.
# Needs 0009 first (build_rebuild_tool_guard.sh). Idempotent. DECISIONS 2026-12-07 ("material rebind read", the prefetch row).
# Detached: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','build_rebuild_tool_prefetch.sh'
set -euo pipefail
if [ -z "${BUILD_LOCK_HELD:-}" ]; then
  BUILD_LOCK_PID=$$ bash "$(dirname "$0")/build_lock.sh" take "$(basename "$0" .sh)" "${BUILD_MIN:-30}" || exit 3
  export BUILD_LOCK_HELD=1
  trap 'bash "$(dirname "$0")/build_lock.sh" release "$(basename "$0" .sh)"' EXIT
fi
W=$HOME/ds3w
R=$W/rebuild-tool
PATCH=$(cd "$(dirname "$0")/../.." && pwd)/patches/rebuild-tool/0010-prefetch.patch
JOBS=${JOBS:-6}
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
cd "$R"
grep -q BBR_DISPATCH_GUARDS src/compile.cpp || { log "0009 (dispatch guards) is not in the source: run build_rebuild_tool_guard.sh first"; exit 1; }
if grep -q BBR_PREFETCH src/compile.cpp; then
  log "prefetch lowering already in the source"
else
  mkdir -p "$W/prefetch/orig"
  for f in lower_llvm.h lower_ops.cpp compile.cpp; do [ -f "$W/prefetch/orig/$f" ] || cp -p "src/$f" "$W/prefetch/orig/"; done
  # the patch file starts with a prose paragraph: GNU patch ignores it up to the first diff header
  patch -p1 --dry-run < "$PATCH" > /dev/null || { log "0010-prefetch.patch does not apply"; exit 1; }
  patch -p1 < "$PATCH"
fi
[ -f out/recomp-linux/bb-recomp.pre-prefetch ] || cp -p out/recomp-linux/bb-recomp out/recomp-linux/bb-recomp.pre-prefetch
log "incremental build (-j $JOBS)"
nice -n 10 cmake --build out/recomp-linux -j "$JOBS" > "$W/build_prefetch.log" 2>&1 || { tail -40 "$W/build_prefetch.log"; exit 1; }
ls -la out/recomp-linux/bb-recomp*
strings -a out/recomp-linux/bb-recomp | grep -c BBR_PREFETCH || true
log "done"
