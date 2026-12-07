#!/usr/bin/env bash
# Lift census: run the rebuild tool's player mode (--game --keep-work) on Bloodborne 1.09 (the control: upstream
# reports 186,422 units, 0 lift failures) and on DS3 (title check skipped, no Bloodborne variants; DS3's own
# catalogs with DS3_VARIANTS).
# Each run writes <out>/aot/libbbaot.so + .json and keeps its work folder (.bbwork) with compile stats.
#
# The game folders are minimal copies in ~/ds3w/games (eboot.bin, sce_module/libc.prx, libSceFios2.prx,
# sce_sys/param.sfo: all the tool reads). They are game files: they stay in WSL, never in the repo.
# Run detached: Start-Process wsl.exe ... run_detached.sh lift_census.sh. Env: JOBS (default 3).
set -euo pipefail
PROJ=${PROJ:-"/mnt/c/Personal Project/DS3 Recomp"}
TS="$PROJ/TS - Data"
W=$HOME/ds3w
T=$W/rebuild-tool/out/recomp-linux/bb-recomp
JOBS=${JOBS:-3}
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }

mkgame() {  # dest base [update]
  local d=$1 base=$2 upd=${3:-}
  rm -rf "$d"; mkdir -p "$d/sce_module" "$d/sce_sys"
  cp "$base/sce_module/libc.prx" "$base/sce_module/libSceFios2.prx" "$d/sce_module/"
  cp "${upd:-$base}/sce_sys/param.sfo" "$d/sce_sys/"
  cp "${upd:-$base}/eboot.bin" "$d/eboot.bin"
}

run() {  # name game-dir out-dir extra-args...
  local name=$1 game=$2 out=$3; shift 3
  log "$name: bb-recomp --game (jobs $JOBS) $*"
  local t0=$SECONDS
  rm -rf "$out"
  if "$T" --game "$game" --out "$out" --keep-work --jobs "$JOBS" "$@" > "$W/lift_$name.log" 2>&1; then
    log "$name: done in $((SECONDS - t0)) s"
  else
    log "$name: FAILED after $((SECONDS - t0)) s (see ~/ds3w/lift_$name.log)"
  fi
  ls -la "$out/aot" 2>/dev/null || true
  find "$out" -maxdepth 3 -name 'compile.txt' -exec sh -c 'echo "== $1"; tail -n 25 "$1"' _ {} \; 2>/dev/null || true
}

[ -f "$W/games/CUSA03173/eboot.bin" ] || mkgame "$W/games/CUSA03173" "$TS/Bloodborne.Game.of.the.Year" "$TS/Eur update/EUR-Update-v1.09"
[ -f "$W/games/CUSA07439/eboot.bin" ] || mkgame "$W/games/CUSA07439" "$TS/Extracted DS3/Dark.Souls.III - TS"
"$T" --version 2>/dev/null | head -1 || true
# GAMES: which runs (default "bb ds3"). The tool in ~/ds3w/rebuild-tool carries our patches once
# jt_fix_check.sh has applied patches/rebuild-tool/*.patch.
for g in ${GAMES:-bb ds3}; do
  case $g in
    bb) run bb "$W/games/CUSA03173" "$W/aot/bb" ;;
    ds3)
      # DS3_VARIANTS: a folder of DS3 variant catalogs (data/ds3_patches: the scene-size patch); none: no variants.
      # DS3_OUT: the output folder (default ~/ds3w/aot/ds3).
      # DS3_EXTRA: more bb-recomp options (--tso=full ...); DS3_LOG: the name of the log, ~/ds3w/lift_<name>.log (default ds3).
      # DS3_EXTRA_ENTRIES: addresses that must be unit entries (default data/ds3_extra_entries.txt: the misses the phones reported, with
      # the other cases of their switches); none: no list.
      xe=()
      ee=${DS3_EXTRA_ENTRIES:-/mnt/c/ds3/data/ds3_extra_entries.txt}
      if [ "$ee" != none ]; then
        [ -f "$ee" ] || { log "no extra entries file $ee (DS3_EXTRA_ENTRIES=none: no list)"; exit 1; }
        xe=(--extra-entries "$ee")
      fi
      if [ -n "${DS3_VARIANTS:-}" ] && [ -d "$DS3_VARIANTS" ]; then
        BB_SKIP_GAME_CHECK=1 run "${DS3_LOG:-ds3}" "$W/games/CUSA07439" "${DS3_OUT:-$W/aot/ds3}" --variants "$DS3_VARIANTS" "${xe[@]}" ${DS3_EXTRA:-}
      else
        BB_SKIP_GAME_CHECK=1 run "${DS3_LOG:-ds3}" "$W/games/CUSA07439" "${DS3_OUT:-$W/aot/ds3}" --no-variants "${xe[@]}" ${DS3_EXTRA:-}
      fi ;;
  esac
done
log "census done"
