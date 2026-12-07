#!/usr/bin/env bash
# Build Bloodborne's libbbaot.so for the Galaxy S10 (Cortex-A76: no FlagM, no LSE2) with the cautious --host armv8.2
# lifter profile. Player mode (--game) cannot take --host, so this is the core compile the phone build runs
# (AotBuild.java:45 of the app): it reuses the linked image (.bbwork/data/boot-linked.bin) of a lift_census.sh run.
# --game-dir writes the matching libbbaot.json (game build, ABI, checksum) next to the .so.
# Output: ~/ds3w/aot/bb_s10/aot/{libbbaot.so,libbbaot.json}. Env: JOBS (default 4).
set -euo pipefail
# The one-WSL-build rule (tools/wsl/build_lock.sh; BUILD_MIN is the deadline): ~/ds3w/.build.lock while this runs.
if [ -z "${BUILD_LOCK_HELD:-}" ]; then
  BUILD_LOCK_PID=$$ bash "$(dirname "$0")/build_lock.sh" take "$(basename "$0" .sh)" "${BUILD_MIN:-90}" || exit 3
  export BUILD_LOCK_HELD=1
  trap 'bash "$(dirname "$0")/build_lock.sh" release "$(basename "$0" .sh)"' EXIT
fi
W=$HOME/ds3w
T=$W/rebuild-tool/out/recomp-linux/bb-recomp
BOOT=$W/aot/bb/.bbwork/data/boot-linked.bin
GAME=$W/games/CUSA03173
OUT=$W/aot/bb_s10/aot
JOBS=${JOBS:-4}
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
[ -f "$BOOT" ] || { log "no $BOOT: run lift_census.sh first"; exit 1; }
rm -rf "$OUT"; mkdir -p "$OUT"
cd "$OUT"
log "core compile --host armv8.2 (jobs $JOBS)"
t0=$SECONDS
"$T" --boot "$BOOT" --game-dir "$GAME" --so libbbaot.so --stats compile.txt -O1 --jobs "$JOBS" \
     --variants "$W/rebuild-tool/variants" --host armv8.2 > "$W/aot_s10_compile.log" 2>&1
log "done in $((SECONDS - t0)) s"
ls -la "$OUT"
tail -n 14 compile.txt
cat libbbaot.json
