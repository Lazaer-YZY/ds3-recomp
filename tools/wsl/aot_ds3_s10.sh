#!/usr/bin/env bash
# DS3's AOT library for the Galaxy S10 (Cortex-A76: no FlagM, no LSE2), as aot_s10.sh does for Bloodborne: the core
# compile with --host armv8.2, memory ordering mono and the scene-size variants (data/ds3_patches), from the linked
# image a lift_ds3.sh run kept (~/ds3w/aot/ds3_tso_mono/.bbwork/data/boot-linked.bin).
# Output ~/ds3w/aot/ds3_s10/aot, copied to out/bb-android/aot_ds3_s10. Env: JOBS (default 5),
# DS3_EXTRA_ENTRIES (addresses that must be unit entries, as lift_census.sh: default data/ds3_extra_entries.txt; none: no list). About 11 min.
set -euo pipefail
# The one-WSL-build rule (tools/wsl/build_lock.sh; BUILD_MIN is the deadline): ~/ds3w/.build.lock while this runs.
if [ -z "${BUILD_LOCK_HELD:-}" ]; then
  BUILD_LOCK_PID=$$ bash "$(dirname "$0")/build_lock.sh" take "$(basename "$0" .sh)" "${BUILD_MIN:-90}" || exit 3
  export BUILD_LOCK_HELD=1
  trap 'bash "$(dirname "$0")/build_lock.sh" release "$(basename "$0" .sh)"' EXIT
fi
W=$HOME/ds3w
T=$W/rebuild-tool/out/recomp-linux/bb-recomp
BOOT=$W/aot/ds3_tso_mono/.bbwork/data/boot-linked.bin
GAME=$W/games/CUSA07439
OUT=$W/aot/ds3_s10/aot
JOBS=${JOBS:-5}
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
[ -f "$BOOT" ] || { log "no $BOOT: run lift_ds3.sh first"; exit 1; }
xe=()
EE=${DS3_EXTRA_ENTRIES:-/mnt/c/ds3/data/ds3_extra_entries.txt}
if [ "$EE" != none ]; then
  [ -f "$EE" ] || { log "no extra entries file $EE (DS3_EXTRA_ENTRIES=none: no list)"; exit 1; }
  xe=(--extra-entries "$EE")
fi
rm -rf "$OUT"; mkdir -p "$OUT"; cd "$OUT"
log "core compile --host armv8.2 --tso=mono with variants (jobs $JOBS) ${xe[*]}"
t0=$SECONDS
BB_SKIP_GAME_CHECK=1 nice -n 10 "$T" --boot "$BOOT" --game-dir "$GAME" --so libbbaot.so --stats compile.txt -O1 --jobs "$JOBS" \
     --variants /mnt/c/ds3/data/ds3_patches --host armv8.2 --tso=mono "${xe[@]}" > "$W/aot_ds3_s10_compile.log" 2>&1
log "done in $((SECONDS - t0)) s"
grep -E 'units with bbr_trap|variants:|libbbaot.so:' compile.txt || true
grep -E 'extra entries' "$W/aot_ds3_s10_compile.log" || true
# Into the app's folder through temporary names and a rename, so that a device run never pushes a half-written library.
D=/mnt/c/ds3/out/bb-android/aot_ds3_s10
mkdir -p "$D"
for f in libbbaot.so libbbaot.json; do cp "$OUT/$f" "$D/.$f.tmp" && mv -f "$D/.$f.tmp" "$D/$f"; done
ls -la "$D/"
