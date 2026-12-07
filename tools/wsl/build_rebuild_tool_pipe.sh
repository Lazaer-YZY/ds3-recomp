#!/usr/bin/env bash
# Adds the pipeline experiments (patches/rebuild-tool/0007-pipeline-experiments.patch: BBR_PIPE, BBR_PIPE_TEXT, BBR_TUNE_CPU; all inert
# when unset) to the rebuild tool in ~/ds3w/rebuild-tool and rebuilds it incrementally (codegen.cpp, then the link). The tool the other
# builds use is replaced by the patched one: without the variables it behaves as before. The first time the old binary is kept as
# bb-recomp.pre-pipe beside it, and the source as ~/ds3w/pipe/orig. Needs 0006 (build_rebuild_tool_pgo.sh) first. Idempotent.
# DEV=1 also rebuilds the developer build (out/recomp-dev: bb-recomp-asmtest, bb-recomp-difftest) after keeping its binaries as *.pre-pipe.
# Detached: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','build_rebuild_tool_pipe.sh'
set -euo pipefail
if [ -z "${BUILD_LOCK_HELD:-}" ]; then
  BUILD_LOCK_PID=$$ bash "$(dirname "$0")/build_lock.sh" take "$(basename "$0" .sh)" "${BUILD_MIN:-60}" || exit 3
  export BUILD_LOCK_HELD=1
  trap 'bash "$(dirname "$0")/build_lock.sh" release "$(basename "$0" .sh)"' EXIT
fi
W=$HOME/ds3w
R=$W/rebuild-tool
PATCH=$(cd "$(dirname "$0")/../.." && pwd)/patches/rebuild-tool/0007-pipeline-experiments.patch
JOBS=${JOBS:-6}
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
cd "$R"
grep -q BBR_PGO_GEN src/codegen.cpp || { log "0006 (PGO hooks) is not in the source: run build_rebuild_tool_pgo.sh first"; exit 1; }
if grep -q BBR_PIPE src/codegen.cpp; then
  log "pipeline experiments already in the source"
else
  mkdir -p "$W/pipe/orig"; cp src/codegen.cpp "$W/pipe/orig/"
  # the patch file starts with a prose paragraph: GNU patch ignores it up to the first diff header
  patch -p1 --dry-run < "$PATCH" > /dev/null || { log "0007-pipeline-experiments.patch does not apply"; exit 1; }
  patch -p1 < "$PATCH"
fi
[ -f out/recomp-linux/bb-recomp.pre-pipe ] || cp -p out/recomp-linux/bb-recomp out/recomp-linux/bb-recomp.pre-pipe
log "incremental build (-j $JOBS)"
nice -n 10 cmake --build out/recomp-linux -j "$JOBS" > "$W/build_pipe.log" 2>&1 || { tail -40 "$W/build_pipe.log"; exit 1; }
ls -la out/recomp-linux/bb-recomp*
strings -a out/recomp-linux/bb-recomp | grep -c BBR_PIPE || true
if [ "${DEV:-0}" = 1 ]; then
  for b in bb-recomp bb-recomp-asmtest bb-recomp-difftest; do
    [ -f "out/recomp-dev/$b.pre-pipe" ] || cp -p "out/recomp-dev/$b" "out/recomp-dev/$b.pre-pipe"
  done
  log "developer build (-j $JOBS)"
  nice -n 10 cmake --build out/recomp-dev -j "$JOBS" > "$W/build_pipe_dev.log" 2>&1 || { grep -E 'error' "$W/build_pipe_dev.log" | head -20; tail -20 "$W/build_pipe_dev.log"; exit 1; }
  ls -la out/recomp-dev/bb-recomp*
fi
log "done"
