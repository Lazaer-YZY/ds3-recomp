#!/usr/bin/env bash
# The rebuild tool's developer build (not bundled): bb-recomp plus the test runners bb-recomp-asmtest and
# bb-recomp-difftest (x86-64 Linux only). It uses the LLVM 23.1.3 release fetched by build_rebuild_tool.sh
# as "system" LLVM, and the FEX tree it prepared. Our patches/rebuild-tool/*.patch must be applied first
# (jt_fix_check.sh does). Output: ~/ds3w/rebuild-tool/out/recomp-dev/. Expected about 10-15 min at 6 jobs.
set -euo pipefail
# The one-WSL-build rule (tools/wsl/build_lock.sh; BUILD_MIN is the deadline): ~/ds3w/.build.lock while this runs.
if [ -z "${BUILD_LOCK_HELD:-}" ]; then
  BUILD_LOCK_PID=$$ bash "$(dirname "$0")/build_lock.sh" take "$(basename "$0" .sh)" "${BUILD_MIN:-90}" || exit 3
  export BUILD_LOCK_HELD=1
  trap 'bash "$(dirname "$0")/build_lock.sh" release "$(basename "$0" .sh)"' EXIT
fi
R=$HOME/ds3w/rebuild-tool
llvm=$R/.local-deps/llvm/x/LLVM-23.1.3-Linux-X64
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
cd "$R"
[ -x "$llvm/bin/clang" ] || { log "no LLVM release at $llvm: run build_rebuild_tool.sh first"; exit 1; }
log "configure (dev build, LLVM $llvm)"
cmake -S . -B out/recomp-dev -G Ninja -DBB_RECOMP_BUNDLED=OFF -DBB_RECOMP_PLAYER=OFF \
  -DBB_RECOMP_LLVM_DIR="$llvm/lib/cmake/llvm" -DBB_RECOMP_CC="$llvm/bin/clang" -DBB_RECOMP_CXX="$llvm/bin/clang++" \
  -DCMAKE_C_COMPILER="$llvm/bin/clang" -DCMAKE_CXX_COMPILER="$llvm/bin/clang++" \
  -DBB_RECOMP_NASM="$(command -v nasm)" -DBB_RECOMP_JOBS=6 > "$HOME/ds3w/dev-configure.log" 2>&1 || { tail -30 "$HOME/ds3w/dev-configure.log"; exit 1; }
log "build"
nice -n 10 cmake --build out/recomp-dev -j 6 > "$HOME/ds3w/dev-build.log" 2>&1 || { grep -E 'error|Error' "$HOME/ds3w/dev-build.log" | head -20; tail -20 "$HOME/ds3w/dev-build.log"; exit 1; }
find out/recomp-dev -maxdepth 3 -name 'bb-recomp*' -type f -perm -u+x -printf '%p %s\n'
log "done"
