#!/usr/bin/env bash
# Apply our rebuild-tool patches (patches/rebuild-tool/*.patch, in order) to the WSL clone, rebuild
# incrementally, and run the analysis-only mode (--units-only, about 1 min per game) on Bloodborne
# 1.09 and DS3. Prints the indirect-jump line of each, so a patch's effect on jump-table resolution
# shows at once. Bloodborne must stay at 3981 bounded + 71 scanned + 8 unresolved.
# The jump-table patch was made here first and saved with `git diff`.
set -euo pipefail
PROJ=${PROJ:-"/mnt/c/Personal Project/DS3 Recomp"}
W=$HOME/ds3w
R=$W/rebuild-tool
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
cd "$R"
for p in "$PROJ"/patches/rebuild-tool/*.patch; do
  [ -f "$p" ] || continue
  if git apply --reverse --check "$p" 2>/dev/null; then log "already applied: $(basename "$p")"
  else git apply "$p" && log "applied: $(basename "$p")"; fi
done
log "rebuild"
nice -n 10 cmake --build out/recomp-linux -j 6 > "$W/rebuild_incr.log" 2>&1 || { tail -30 "$W/rebuild_incr.log"; exit 1; }
for g in bb:CUSA03173 ds3:CUSA07439; do
  name=${g%%:*}; id=${g##*:}
  log "$name: --units-only"
  out=$W/scratch/units_after_$name.txt
  mkdir -p "$W/scratch"
  ( cd "$W/scratch" && BB_SKIP_GAME_CHECK=1 "$R/out/recomp-linux/bb-recomp" --boot "$W/aot/$name/.bbwork/data/boot-linked.bin" \
      --game-dir "$W/games/$id" --units-only --dump-units "$out" > "$W/scratch/units_after_$name.log" 2>&1 ) || { tail -20 "$W/scratch/units_after_$name.log"; exit 1; }
  grep -h -E 'indirect jmps|units [0-9]|lift failures|granular' "$W/scratch/units_after_$name.log" | head -5
done
log "done"
