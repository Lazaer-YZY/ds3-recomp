#!/usr/bin/env bash
# DS3's -O2 game-code library with the hot units placed together (issue #24; docs/analysis/game_code_cpu_profile_2026-12-02.md):
# the same compile as aot_ds3_o2 (aot_ds3_o2_pipe.sh with PIPE=none TUNE_CPU=none: -O2 --host armv8.2 --tso=mono, the scene-size
# variants, the extra entries, 5 jobs), plus BBR_FUNC_SECTIONS=1 (patches/rebuild-tool/0008, build_rebuild_tool_fsec.sh) and an
# lld symbol-ordering file through the BBR_PGO_LINK hook. The units' code is the same as aot_ds3_o2's; only their order differs.
# Usage: aot_ds3_o2_order.sh [name] [order file]   (default: order -> out/bb-android/aot_ds3_o2_order, data/ds3_hot_order.txt;
#        the order file is made by tools/analysis/aot_order_file.py from simpleperf profiles)
# Env:   JOBS (default 5), DS3_EXTRA_ENTRIES, BUILD_MIN, FSEC (default 1; 0 = no sections and no ordering, a control build).
# Detached: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','aot_ds3_o2_order.sh'
# Log ~/ds3w/run_aot_ds3_o2_order.log, compile log ~/ds3w/aot_ds3_o2_<name>_compile.log.
set -euo pipefail
NAME=${1:-order}
ORDER=${2:-/mnt/c/ds3/data/ds3_hot_order.txt}
case "$NAME" in *[!A-Za-z0-9_]*|"") echo "bad name $NAME" >&2; exit 2 ;; esac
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
grep -qa BBR_FUNC_SECTIONS "$T" || { log "the rebuild tool has no BBR_FUNC_SECTIONS: run build_rebuild_tool_fsec.sh first"; exit 1; }
xe=()
EE=${DS3_EXTRA_ENTRIES:-/mnt/c/ds3/data/ds3_extra_entries.txt}
if [ "$EE" != none ]; then
  [ -f "$EE" ] || { log "no extra entries file $EE (DS3_EXTRA_ENTRIES=none: no list)"; exit 1; }
  xe=(--extra-entries "$EE")
fi
unset BBR_PIPE BBR_PIPE_TEXT BBR_TUNE_CPU BBR_PGO_GEN BBR_PGO_USE BBR_PGO_LINK BBR_FUNC_SECTIONS
if [ "${FSEC:-1}" = 1 ]; then
  [ -f "$ORDER" ] || { log "no order file $ORDER"; exit 1; }
  # a copy without spaces in its path (the link line is a shell command string)
  export BBR_FUNC_SECTIONS=1
  # Warnings stay on: a stale or CRLF order file would otherwise give a silently unordered library (Fable code review).
  tr -d $'\r' < "$ORDER" > "$W/fsec/order_$NAME.txt"
  export BBR_PGO_LINK="--symbol-ordering-file=$W/fsec/order_$NAME.txt"
fi
rm -rf "$OUT"; mkdir -p "$OUT"; cd "$OUT"
log "core compile -O2 --host armv8.2 --tso=mono with variants (jobs $JOBS) BBR_FUNC_SECTIONS=${BBR_FUNC_SECTIONS:-} BBR_PGO_LINK=${BBR_PGO_LINK:-} ${xe[*]}"
t0=$SECONDS
BB_SKIP_GAME_CHECK=1 nice -n 10 "$T" --boot "$BOOT" --game-dir "$GAME" --so libbbaot.so --stats compile.txt -O2 --jobs "$JOBS" \
     --variants /mnt/c/ds3/data/ds3_patches --host armv8.2 --tso=mono "${xe[@]}" > "$W/aot_ds3_o2_${NAME}_compile.log" 2>&1
log "done in $((SECONDS - t0)) s"
grep -E 'units with bbr_trap|variants:|\.text|wall time|CPU time|peak RSS|libbbaot.so:' compile.txt || true
echo "symbol-ordering warnings in the compile log (expected 0): $(grep -c 'symbol ordering file' "$W/aot_ds3_o2_${NAME}_compile.log")"
D=/mnt/c/ds3/out/bb-android/aot_ds3_o2_$NAME
mkdir -p "$D"
for f in libbbaot.so libbbaot.json; do cp "$OUT/$f" "$D/.$f.tmp" && mv -f "$D/.$f.tmp" "$D/$f"; done
ls -la "$D/"
