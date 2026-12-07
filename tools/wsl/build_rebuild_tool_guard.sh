#!/usr/bin/env bash
# Adds the dispatch guards (patches/rebuild-tool/0009-dispatch-guards.patch: BBR_DISPATCH_GUARDS=<list>; inert when unset, and the
# site tags it adds are metadata only, so a build without the list is the same code) to the rebuild tool in ~/ds3w/rebuild-tool and
# rebuilds it incrementally. The first time the old binary is kept as bb-recomp.pre-guard beside it, and the sources as
# ~/ds3w/guard/orig. Needs 0006-0008 first (build_rebuild_tool_pgo.sh, _pipe.sh, _fsec.sh). Idempotent.
# Design: docs/design/dispatch_guards.md.
# Detached: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','build_rebuild_tool_guard.sh'
set -euo pipefail
if [ -z "${BUILD_LOCK_HELD:-}" ]; then
  BUILD_LOCK_PID=$$ bash "$(dirname "$0")/build_lock.sh" take "$(basename "$0" .sh)" "${BUILD_MIN:-30}" || exit 3
  export BUILD_LOCK_HELD=1
  trap 'bash "$(dirname "$0")/build_lock.sh" release "$(basename "$0" .sh)"' EXIT
fi
W=$HOME/ds3w
R=$W/rebuild-tool
PATCH=$(cd "$(dirname "$0")/../.." && pwd)/patches/rebuild-tool/0009-dispatch-guards.patch
JOBS=${JOBS:-6}
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
cd "$R"
grep -q BBR_FUNC_SECTIONS src/codegen.cpp || { log "0008 (function sections) is not in the source: run build_rebuild_tool_fsec.sh first"; exit 1; }
if grep -q BBR_DISPATCH_GUARDS src/compile.cpp; then
  log "dispatch guards already in the source"
else
  mkdir -p "$W/guard/orig"
  for f in lower_llvm.cpp codegen.h codegen.cpp compile.cpp; do [ -f "$W/guard/orig/$f" ] || cp -p "src/$f" "$W/guard/orig/"; done
  # the patch file starts with a prose paragraph: GNU patch ignores it up to the first diff header
  patch -p1 --dry-run < "$PATCH" > /dev/null || { log "0009-dispatch-guards.patch does not apply"; exit 1; }
  patch -p1 < "$PATCH"
fi
[ -f out/recomp-linux/bb-recomp.pre-guard ] || cp -p out/recomp-linux/bb-recomp out/recomp-linux/bb-recomp.pre-guard
log "incremental build (-j $JOBS)"
nice -n 10 cmake --build out/recomp-linux -j "$JOBS" > "$W/build_guard.log" 2>&1 || { tail -40 "$W/build_guard.log"; exit 1; }
ls -la out/recomp-linux/bb-recomp*
strings -a out/recomp-linux/bb-recomp | grep -c BBR_DISPATCH_GUARDS || true
log "done"
