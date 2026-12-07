#!/usr/bin/env bash
# Adds the PGO hooks (patches/rebuild-tool/0006-pgo-hooks.patch: BBR_PGO_GEN, BBR_PGO_USE, BBR_PGO_LINK; all inert when unset) to the
# rebuild tool in ~/ds3w/rebuild-tool and rebuilds it incrementally (codegen.cpp and compile.cpp, then the link; a few minutes).
# The tool the other builds use is replaced by the hooked one: behaviour is unchanged without the variables. The first time the
# old binary is kept as bb-recomp.pre-pgo beside it, and the two sources as ~/ds3w/pgo/orig. Idempotent.
# Detached: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','build_rebuild_tool_pgo.sh'
set -euo pipefail
if [ -z "${BUILD_LOCK_HELD:-}" ]; then
  BUILD_LOCK_PID=$$ bash "$(dirname "$0")/build_lock.sh" take "$(basename "$0" .sh)" "${BUILD_MIN:-60}" || exit 3
  export BUILD_LOCK_HELD=1
  trap 'bash "$(dirname "$0")/build_lock.sh" release "$(basename "$0" .sh)"' EXIT
fi
W=$HOME/ds3w
R=$W/rebuild-tool
PATCH=$(cd "$(dirname "$0")/../.." && pwd)/patches/rebuild-tool/0006-pgo-hooks.patch
JOBS=${JOBS:-6}
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
cd "$R"
if grep -q BBR_PGO_GEN src/codegen.cpp; then
  log "hooks already in the source"
else
  mkdir -p "$W/pgo/orig"; cp src/codegen.cpp src/compile.cpp "$W/pgo/orig/"
  # the patch file starts with a prose paragraph: GNU patch ignores it up to the first diff header
  patch -p1 --dry-run < "$PATCH" > /dev/null || { log "0006-pgo-hooks.patch does not apply"; exit 1; }
  patch -p1 < "$PATCH"
fi
[ -f out/recomp-linux/bb-recomp.pre-pgo ] || cp -p out/recomp-linux/bb-recomp out/recomp-linux/bb-recomp.pre-pgo
log "incremental build (-j $JOBS)"
nice -n 10 cmake --build out/recomp-linux -j "$JOBS" > "$W/build_pgo.log" 2>&1 || { tail -40 "$W/build_pgo.log"; exit 1; }
ls -la out/recomp-linux/bb-recomp*
strings -a out/recomp-linux/bb-recomp | grep -c BBR_PGO || true
log "done"
