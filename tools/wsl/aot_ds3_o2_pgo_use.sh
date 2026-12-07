#!/usr/bin/env bash
# DS3's -O2 game-code library built with a merged PGO profile (tools/wsl/pgo_merge.sh output): the same compile as aot_ds3_o2
# (aot_ds3_s10.sh's core compile at -O2) with BBR_PGO_USE=<profdata>, which makes the rebuild tool annotate each shard's optimised IR
# with the profile's branch weights before code generation (patches/rebuild-tool/0006-pgo-hooks.patch; the counterpart of clang's
# -fprofile-use; the -Wno-profile-instr-unprofiled / -Wno-profile-instr-out-of-date warnings are clang options with no tool
# equivalent: LLVM's PGO pass skips functions without data or with a changed CFG silently). Output out/bb-android/aot_ds3_o2_pgo.
# Usage: aot_ds3_o2_pgo_use.sh <merged.profdata>      Env: PGO_NAME (output folder under out/bb-android,
#   default aot_ds3_o2_pgo; e.g. aot_ds3_o2_pgo3 keeps the current library for an A/B), JOBS (default 5), DS3_EXTRA_ENTRIES, BUILD_MIN,
#   PGO_LTO=thin          refused: the tool makes one object per shard itself and links them with ld.lld, there is no bitcode/LTO stage;
#   PGO_MCPU=cortex-a76   passed as --cpu when this bb-recomp has that option, else refused (the target CPU is "generic" + the feature list).
#   DS3_VARIANTS_DIR      the variant catalogs (default /mnt/c/ds3/data/ds3_patches; a test folder with a pending group, e.g. E's ds3-aspect.txt).
# Detached: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','aot_ds3_o2_pgo_use.sh','<profdata>'
set -euo pipefail
PROF=${1:-}
# "none" (2026-12-07, the prefetch A/B): the same compile without a profile (no BBR_PGO_USE), for A/Bs where the profile would not match one arm
if [ "$PROF" != none ]; then
  [ -n "$PROF" ] && [ -s "$PROF" ] || { echo "usage: $0 <merged.profdata | none>" >&2; exit 2; }
  PROF=$(readlink -f "$PROF")
fi
case "${PGO_LTO:-}" in ""|0) ;; *) echo "PGO_LTO=${PGO_LTO}: the rebuild tool has no bitcode/LTO stage (docs/analysis/pgo_setup_2026-12-01.md)" >&2; exit 2 ;; esac
cpuarg=()
if [ -n "${PGO_MCPU:-}" ]; then
  "$HOME/ds3w/rebuild-tool/out/recomp-linux/bb-recomp" --help 2>&1 | grep -q -- '--cpu' || { echo "PGO_MCPU=${PGO_MCPU}: this bb-recomp has no --cpu option" >&2; exit 2; }
  cpuarg=(--cpu "$PGO_MCPU")
fi
# The one-WSL-build rule (tools/wsl/build_lock.sh; BUILD_MIN is the deadline): ~/ds3w/.build.lock while this runs.
# The lock script's absolute path: the script changes directory later, so a relative $0 would not find it at EXIT
# (2026-12-05: the release failed with exit 127 and left the lock to its dead-holder check).
LOCKSH="$(cd "$(dirname "$0")" && pwd)/build_lock.sh"
if [ -z "${BUILD_LOCK_HELD:-}" ]; then
  BUILD_LOCK_PID=$$ bash "$LOCKSH" take "$(basename "$0" .sh)" "${BUILD_MIN:-90}" || exit 3
  export BUILD_LOCK_HELD=1
  trap 'bash "$LOCKSH" release "$(basename "$0" .sh)"' EXIT
fi
W=$HOME/ds3w
T=$W/rebuild-tool/out/recomp-linux/bb-recomp
BOOT=$W/aot/ds3_tso_mono/.bbwork/data/boot-linked.bin
GAME=$W/games/CUSA07439
NAME=${PGO_NAME:-aot_ds3_o2_pgo}
[[ "$NAME" =~ ^aot_[A-Za-z0-9_]+$ ]] || { echo "PGO_NAME: aot_<letters, digits, _>" >&2; exit 2; }
OUT=$W/aot/${NAME#aot_}/aot
JOBS=${JOBS:-5}
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
[ -f "$BOOT" ] || { log "no $BOOT: run lift_ds3.sh first"; exit 1; }
grep -qa BBR_PGO_USE "$T" || { log "the rebuild tool has no PGO hooks: run build_rebuild_tool_pgo.sh first"; exit 1; }
xe=()
EE=${DS3_EXTRA_ENTRIES:-/mnt/c/ds3/data/ds3_extra_entries.txt}
if [ "$EE" != none ]; then
  [ -f "$EE" ] || { log "no extra entries file $EE (DS3_EXTRA_ENTRIES=none: no list)"; exit 1; }
  xe=(--extra-entries "$EE")
fi
rm -rf "$OUT"; mkdir -p "$OUT"; cd "$OUT"
if [ "$PROF" = none ]; then unset BBR_PGO_USE; else export BBR_PGO_USE="$PROF"; fi
log "core compile -O2 --host armv8.2 --tso=mono with variants, profile $PROF (jobs $JOBS) ${xe[*]}"
t0=$SECONDS
BB_SKIP_GAME_CHECK=1 nice -n 10 "$T" --boot "$BOOT" --game-dir "$GAME" --so libbbaot.so --stats compile.txt -O2 --jobs "$JOBS" \
     --variants "${DS3_VARIANTS_DIR:-/mnt/c/ds3/data/ds3_patches}" --host armv8.2 --tso=mono "${xe[@]}" "${cpuarg[@]}" > "$W/${NAME}_compile.log" 2>&1
log "done in $((SECONDS - t0)) s"
grep -E 'compile summary|CPU time|\.text|wall time|libbbaot.so:' compile.txt || true
D=/mnt/c/ds3/out/bb-android/$NAME
mkdir -p "$D"
for f in libbbaot.so libbbaot.json; do cp "$OUT/$f" "$D/.$f.tmp" && mv -f "$D/.$f.tmp" "$D/$f"; done
ls -la "$D/"
