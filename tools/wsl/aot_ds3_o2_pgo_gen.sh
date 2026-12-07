#!/usr/bin/env bash
# The instrumented (PGO generate) build of DS3's -O2 game-code library, for collecting a profile on a phone:
# the same compile as aot_ds3_o2 (aot_ds3_s10.sh's core compile, --host armv8.2, --tso=mono, the scene-size variants, the extra
# entries, -O2, 5 jobs) with BBR_PGO_GEN=1, which makes the rebuild tool instrument the optimised IR of every shard (edge counters;
# patches/rebuild-tool/0006-pgo-hooks.patch), plus the profile runtime and the writer thread linked in (BBR_PGO_LINK):
#   - the runtime is LLVM 23.1.3's compiler-rt/lib/profile (git sparse clone of the tag into ~/ds3w/pgo/llvm-src, built for
#     aarch64-android30 with the NDK clang into ~/ds3w/pgo/rt): the NDK's own libclang_rt.profile is LLVM 21 and its raw profile
#     format (v10, 64-byte data records) is not what the tool's LLVM 23 emits (v11, 72 bytes);
#   - tools/wsl/pgo/ds3_pgo_writer.c: a constructor thread that writes the profile every DS3_PGO_INTERVAL s (default 20).
# This is not clang's -fprofile-generate: this library is not C++ compiled by clang, the tool lowers LLVM IR in process
# (docs/analysis/pgo_setup_2026-12-01.md).
# Output ~/ds3w/aot/ds3_o2_pgogen/aot, copied to out/bb-android/aot_ds3_o2_pgogen (libbbaot.so + libbbaot.json: what the device scripts push).
# Env: JOBS (default 5), DS3_EXTRA_ENTRIES (default data/ds3_extra_entries.txt), PGO_ATOMIC=1 (atomic counters: exact under threads, slower),
#      PGO_DEFAULT_FILE (the writer's default path pattern), BUILD_MIN (lock deadline, default 90).
# Detached: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','aot_ds3_o2_pgo_gen.sh'
# Log ~/ds3w/run_aot_ds3_o2_pgo_gen.log, compile log ~/ds3w/aot_ds3_o2_pgogen_compile.log.
set -euo pipefail
# The one-WSL-build rule (tools/wsl/build_lock.sh; BUILD_MIN is the deadline): ~/ds3w/.build.lock while this runs.
if [ -z "${BUILD_LOCK_HELD:-}" ]; then
  BUILD_LOCK_PID=$$ bash "$(dirname "$0")/build_lock.sh" take "$(basename "$0" .sh)" "${BUILD_MIN:-90}" || exit 3
  export BUILD_LOCK_HELD=1
  trap 'bash "$(dirname "$0")/build_lock.sh" release "$(basename "$0" .sh)"' EXIT
fi
HERE=$(cd "$(dirname "$0")" && pwd)
W=$HOME/ds3w
RT=$W/rebuild-tool
T=$RT/out/recomp-linux/bb-recomp
NDKBIN=$RT/.local-deps/android/ndk/android-ndk-r29/toolchains/llvm/prebuilt/linux-x86_64/bin
BOOT=$W/aot/ds3_tso_mono/.bbwork/data/boot-linked.bin
GAME=$W/games/CUSA07439
OUT=$W/aot/ds3_o2_pgogen/aot
PGO=$W/pgo
JOBS=${JOBS:-5}
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
[ -f "$BOOT" ] || { log "no $BOOT: run lift_ds3.sh first"; exit 1; }
grep -qa BBR_PGO_GEN "$T" || { log "the rebuild tool has no PGO hooks: run build_rebuild_tool_pgo.sh first"; exit 1; }
xe=()
EE=${DS3_EXTRA_ENTRIES:-/mnt/c/ds3/data/ds3_extra_entries.txt}
if [ "$EE" != none ]; then
  [ -f "$EE" ] || { log "no extra entries file $EE (DS3_EXTRA_ENTRIES=none: no list)"; exit 1; }
  xe=(--extra-entries "$EE")
fi

# ---- the profile runtime (LLVM 23.1.3) and the writer, for aarch64-android30 ----
SRC=$PGO/llvm-src
if [ ! -f "$SRC/compiler-rt/lib/profile/InstrProfiling.c" ]; then
  log "fetching compiler-rt/lib/profile of llvmorg-23.1.3 (sparse clone)"
  rm -rf "$SRC"
  git clone -q -c advice.detachedHead=false --depth 1 --filter=blob:none --sparse --branch llvmorg-23.1.3 https://github.com/llvm/llvm-project.git "$SRC"
  git -C "$SRC" sparse-checkout set compiler-rt/lib/profile compiler-rt/include/profile
fi
PR=$SRC/compiler-rt/lib/profile
ROBJ=$PGO/rt
mkdir -p "$ROBJ"
cfl=(--target=aarch64-linux-android30 -O2 -fPIC -fvisibility=hidden -fno-stack-protector -DNDEBUG -Wno-pedantic
     -DCOMPILER_RT_HAS_ATOMICS=1 -DCOMPILER_RT_HAS_FCNTL_LCK=1 -DCOMPILER_RT_HAS_FLOCK=1 -DCOMPILER_RT_HAS_UNAME=1 -I"$PR" -I"$SRC/compiler-rt/include")
objs=()
for f in InstrProfiling InstrProfilingInternal InstrProfilingBuffer InstrProfilingMerge InstrProfilingMergeFile InstrProfilingNameVar \
         InstrProfilingVersionVar InstrProfilingWriter InstrProfilingPlatformLinux InstrProfilingFile InstrProfilingUtil InstrProfilingValue; do
  "$NDKBIN/clang" "${cfl[@]}" -c "$PR/$f.c" -o "$ROBJ/$f.o"; objs+=("$ROBJ/$f.o")
done
"$NDKBIN/clang++" "${cfl[@]}" -std=c++17 -fno-exceptions -fno-rtti -c "$PR/InstrProfilingRuntime.cpp" -o "$ROBJ/InstrProfilingRuntime.o"
objs+=("$ROBJ/InstrProfilingRuntime.o")
wdef=()
[ -n "${PGO_DEFAULT_FILE:-}" ] && wdef=("-DDS3_PGO_DEFAULT_FILE=\"$PGO_DEFAULT_FILE\"")
"$NDKBIN/clang" --target=aarch64-linux-android30 -O2 -fPIC -fvisibility=hidden -fno-stack-protector "${wdef[@]}" \
    -c "$HERE/pgo/ds3_pgo_writer.c" -o "$ROBJ/ds3_pgo_writer.o"
objs+=("$ROBJ/ds3_pgo_writer.o")
log "profile runtime + writer: ${#objs[@]} objects in $ROBJ"

# ---- the compile ----
rm -rf "$OUT"; mkdir -p "$OUT"; cd "$OUT"
export BBR_PGO_GEN=1 BBR_PGO_LINK="${objs[*]}"
[ "${PGO_ATOMIC:-0}" = 1 ] && export BBR_PGO_ATOMIC=1
log "core compile -O2 --host armv8.2 --tso=mono with variants, instrumented (jobs $JOBS) ${xe[*]}"
t0=$SECONDS
BB_SKIP_GAME_CHECK=1 nice -n 10 "$T" --boot "$BOOT" --game-dir "$GAME" --so libbbaot.so --stats compile.txt -O2 --jobs "$JOBS" \
     --variants /mnt/c/ds3/data/ds3_patches --host armv8.2 --tso=mono "${xe[@]}" > "$W/aot_ds3_o2_pgogen_compile.log" 2>&1
log "done in $((SECONDS - t0)) s"
grep -E 'compile summary|units with bbr_trap|CPU time|\.text|wall time|libbbaot.so:' compile.txt || true

# ---- checks, then into the app's folder through temporary names and a rename ----
log "checks"
# (the runtime is built -fvisibility=hidden: its symbols are in .symtab, not in .dynsym)
"$NDKBIN/llvm-nm" libbbaot.so | grep -E '__llvm_profile_(write_file|set_filename|raw_version)|ds3_pgo_start' || { log "no __llvm_profile_* symbols"; exit 1; }
"$NDKBIN/llvm-readelf" -S libbbaot.so | grep -E '__llvm_prf_(cnts|data|names)' || { log "no __llvm_prf_* sections"; exit 1; }
D=/mnt/c/ds3/out/bb-android/aot_ds3_o2_pgogen
mkdir -p "$D"
for f in libbbaot.so libbbaot.json; do cp "$OUT/$f" "$D/.$f.tmp" && mv -f "$D/.$f.tmp" "$D/$f"; done
ls -la "$D/"
