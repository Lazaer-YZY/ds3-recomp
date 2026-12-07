#!/usr/bin/env bash
# DS3's -O2 game-code library with an experimental optimiser pipeline: the same compile as aot_ds3_o2 (aot_ds3_s10.sh's core
# compile at -O2: --host armv8.2, --tso=mono, the scene-size variants, the extra entries, 5 jobs) with the rebuild tool's
# BBR_PIPE / BBR_TUNE_CPU switches (patches/rebuild-tool/0007-pipeline-experiments.patch, build_rebuild_tool_pipe.sh;
# docs/analysis/recomp_pipeline_2026-12-01.md).
# Usage: aot_ds3_o2_pipe.sh [name]     (name: the output suffix, default pipe1 -> out/bb-android/aot_ds3_o2_pipe1)
# Env:   PIPE (default pipe1; "none" = the tool's own -O2 pipeline), PIPE_TEXT (any new-PM pipeline text, wins over PIPE),
#        TUNE_CPU (default cortex-a76; "none" = the generic tuning), JOBS (default 5), DS3_EXTRA_ENTRIES, BUILD_MIN.
# Detached: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','aot_ds3_o2_pipe.sh'
# Log ~/ds3w/run_aot_ds3_o2_pipe.log, compile log ~/ds3w/aot_ds3_o2_<name>_compile.log.
set -euo pipefail
NAME=${1:-pipe1}
case "$NAME" in *[!A-Za-z0-9_]*|"") echo "bad name $NAME" >&2; exit 2 ;; esac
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
OUT=$W/aot/ds3_o2_$NAME/aot
JOBS=${JOBS:-5}
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
[ -f "$BOOT" ] || { log "no $BOOT: run lift_ds3.sh first"; exit 1; }
grep -qa BBR_PIPE "$T" || { log "the rebuild tool has no pipeline switches: run build_rebuild_tool_pipe.sh first"; exit 1; }
xe=()
EE=${DS3_EXTRA_ENTRIES:-/mnt/c/ds3/data/ds3_extra_entries.txt}
if [ "$EE" != none ]; then
  [ -f "$EE" ] || { log "no extra entries file $EE (DS3_EXTRA_ENTRIES=none: no list)"; exit 1; }
  xe=(--extra-entries "$EE")
fi
unset BBR_PIPE BBR_PIPE_TEXT BBR_TUNE_CPU BBR_PGO_GEN BBR_PGO_USE BBR_PGO_LINK
PIPE=${PIPE:-pipe1}; TUNE_CPU=${TUNE_CPU:-cortex-a76}
[ "$PIPE" != none ] && export BBR_PIPE="$PIPE"
[ -n "${PIPE_TEXT:-}" ] && export BBR_PIPE_TEXT="$PIPE_TEXT"
[ "$TUNE_CPU" != none ] && export BBR_TUNE_CPU="$TUNE_CPU"
rm -rf "$OUT"; mkdir -p "$OUT"; cd "$OUT"
log "core compile -O2 --host armv8.2 --tso=mono with variants (jobs $JOBS) BBR_PIPE=${BBR_PIPE:-} BBR_PIPE_TEXT=${BBR_PIPE_TEXT:-} BBR_TUNE_CPU=${BBR_TUNE_CPU:-} ${xe[*]}"
t0=$SECONDS
BB_SKIP_GAME_CHECK=1 nice -n 10 "$T" --boot "$BOOT" --game-dir "$GAME" --so libbbaot.so --stats compile.txt -O2 --jobs "$JOBS" \
     --variants /mnt/c/ds3/data/ds3_patches --host armv8.2 --tso=mono "${xe[@]}" > "$W/aot_ds3_o2_${NAME}_compile.log" 2>&1
log "done in $((SECONDS - t0)) s"
grep -E 'experimental pass pipeline' "$W/aot_ds3_o2_${NAME}_compile.log" | head -1 | cut -c1-200 || true
grep -E 'units with bbr_trap|variants:|\.text|wall time|CPU time|peak RSS|libbbaot.so:' compile.txt || true
# Into the app's folder through temporary names and a rename, so that a device run never pushes a half-written library.
D=/mnt/c/ds3/out/bb-android/aot_ds3_o2_$NAME
mkdir -p "$D"
for f in libbbaot.so libbbaot.json; do cp "$OUT/$f" "$D/.$f.tmp" && mv -f "$D/.$f.tmp" "$D/$f"; done
ls -la "$D/"
