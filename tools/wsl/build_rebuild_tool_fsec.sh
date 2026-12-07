#!/usr/bin/env bash
# Adds BBR_FUNC_SECTIONS (patches/rebuild-tool/0008-function-sections.patch: one text section per unit; inert when unset) to the
# rebuild tool in ~/ds3w/rebuild-tool and rebuilds it incrementally. The shared tool is replaced by the patched one: without the
# variable it behaves as before. The first time the old binary is kept as bb-recomp.pre-fsec beside it, and the source as
# ~/ds3w/fsec/orig. Needs 0006 and 0007 first (build_rebuild_tool_pgo.sh, build_rebuild_tool_pipe.sh). Idempotent.
# Detached: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','build_rebuild_tool_fsec.sh'
set -euo pipefail
if [ -z "${BUILD_LOCK_HELD:-}" ]; then
  BUILD_LOCK_PID=$$ bash "$(dirname "$0")/build_lock.sh" take "$(basename "$0" .sh)" "${BUILD_MIN:-30}" || exit 3
  export BUILD_LOCK_HELD=1
  trap 'bash "$(dirname "$0")/build_lock.sh" release "$(basename "$0" .sh)"' EXIT
fi
W=$HOME/ds3w
R=$W/rebuild-tool
PATCH=$(cd "$(dirname "$0")/../.." && pwd)/patches/rebuild-tool/0008-function-sections.patch
JOBS=${JOBS:-6}
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
cd "$R"
grep -q BBR_PIPE src/codegen.cpp || { log "0007 (pipeline experiments) is not in the source: run build_rebuild_tool_pipe.sh first"; exit 1; }
if grep -q BBR_FUNC_SECTIONS src/codegen.cpp; then
  log "function sections switch already in the source"
else
  mkdir -p "$W/fsec/orig"; cp src/codegen.cpp "$W/fsec/orig/"
  # the patch file starts with a prose paragraph: GNU patch ignores it up to the first diff header
  patch -p1 --dry-run < "$PATCH" > /dev/null || { log "0008-function-sections.patch does not apply"; exit 1; }
  patch -p1 < "$PATCH"
fi
[ -f out/recomp-linux/bb-recomp.pre-fsec ] || cp -p out/recomp-linux/bb-recomp out/recomp-linux/bb-recomp.pre-fsec
log "incremental build (-j $JOBS)"
nice -n 10 cmake --build out/recomp-linux -j "$JOBS" > "$W/build_fsec.log" 2>&1 || { tail -40 "$W/build_fsec.log"; exit 1; }
ls -la out/recomp-linux/bb-recomp*
strings -a out/recomp-linux/bb-recomp | grep -c BBR_FUNC_SECTIONS || true
log "done"
