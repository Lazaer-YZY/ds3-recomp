#!/usr/bin/env bash
# APK 0402 (heat lane, issue #20): APK 0400 with its crash fixed. Exactly APK 0379's patch set plus bb-android 0400
# (the "lto" renderer build class) and 0402 (no unchecked __builtin_return_address(1): APK 0400 faulted in
# Scheduler::EndRendering at 0xa on every level load, because the class drops frame pointers). Built like 0400
# (BB_BUILD_CLASS=lto). Output: /mnt/c/ds3/out/bb-android/ds3_apk_0402_lto.apk (+ .sha256), and
# ~/ds3w/build_0402_report.txt (library sizes, link warnings, copy relocations, flags check).
# The shared tree ~/ds3w/bb-android is put back as found: a 0380 listed in .ds3_patches_applied (the dual-screen lane,
# src/ and Java only) is reversed for the build and re-applied at the end, 0402 and 0400 are reversed again, and DS3.apk
# in out/bb-android is restored from ds3_apk_0380.apk. What stays: the class directory out/bionic/gpu-lto (now
# 0379+0400+0402) and out/bionic/lib, bin/bb-probe and out/release built from that tree (the next bb_apk_rebuild.sh
# replaces them).
# Waits up to WAIT_MIN (90) minutes for the one-build lock and for any bb_apk_rebuild run to end.
# Start (the path has spaces, so one quoted argument string):
#   Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d Ubuntu-24.04 -- bash "/mnt/c/Personal Project/DS3 Recomp/tools/wsl/run_detached.sh" build_0402.sh'
# Log: ~/ds3w/run_build_0402.log (last line "exit N at ..."). Expected: 10-40 minutes (incremental: gpu-lto
# reconfigures for 0400's CMake file, recompiles the 0402 files and their dependants, then the ThinLTO link).
WT=${WT:-"/mnt/c/Personal Project/DS3 Recomp"}
set -uo pipefail
export DS3_LANE=${DS3_LANE:-heat}
SRC=$HOME/ds3w/bb-android
OUT=/mnt/c/ds3/out/bb-android
REPORT=$HOME/ds3w/build_0402_report.txt
LOCK="$WT/tools/wsl/build_lock.sh"
P400="$WT/patches/bb-android/0400-bb-renderer-lto-class.patch"
P402="$WT/patches/bb-android/0402-bb-safe-caller-of-caller.patch"
P380="$WT/patches/bb-android/0380-ds3-hud-updates.patch"
N400=$(basename "$P400"); N402=$(basename "$P402"); N380=$(basename "$P380")
deadline=$(( $(date +%s) + ${WAIT_MIN:-90} * 60 ))
until ! pgrep -f bb_apk_rebuild.sh >/dev/null && BUILD_LOCK_PID=$$ bash "$LOCK" take build_0402 180; do
  [ "$(date +%s)" -lt "$deadline" ] || { echo "exit 3: the build lock or a bb_apk_rebuild run stayed busy"; exit 3; }
  sleep 60
done
export BUILD_LOCK_HELD=1
cd "$SRC" || exit 1
had380=0
unlist() { grep -vx "$1" .ds3_patches_applied > .ds3_patches_applied.tmp; mv .ds3_patches_applied.tmp .ds3_patches_applied; }
restore() {
  cd "$SRC" || return
  if grep -qx "$N402" .ds3_patches_applied; then
    if git apply -R "$P402"; then unlist "$N402"; echo "restore: 0402 reversed"; else echo "restore: 0402 did NOT reverse"; fi
  fi
  if grep -qx "$N400" .ds3_patches_applied; then
    if git apply -R "$P400"; then unlist "$N400"; echo "restore: 0400 reversed"; else echo "restore: 0400 did NOT reverse"; fi
  fi
  if [ "$had380" = 1 ] && ! grep -qx "$N380" .ds3_patches_applied; then
    if git apply "$P380"; then echo "$N380" >> .ds3_patches_applied; echo "restore: 0380 re-applied"; else echo "restore: 0380 did NOT re-apply"; fi
  fi
  [ -f "$OUT/ds3_apk_0380.apk" ] && cp -f "$OUT/ds3_apk_0380.apk" "$OUT/DS3.apk" && (cd "$OUT" && sha256sum DS3.apk > DS3.apk.sha256) \
    && echo "restore: DS3.apk is ds3_apk_0380.apk again"
  echo "restore: tree list ends with: $(tail -3 .ds3_patches_applied | tr '\n' ' ')"
  bash "$LOCK" release build_0402
}
trap restore EXIT
grep -qx 0379-ds3-channel-order-views.patch .ds3_patches_applied || { echo "tree is not at 0379: stop"; exit 4; }
last=$(tail -1 .ds3_patches_applied)
case $last in
  0379-ds3-channel-order-views.patch) ;;
  "$N380") git apply -R --check "$P380" || { echo "0380 does not reverse cleanly: stop"; exit 4; }
           git apply -R "$P380" && unlist "$N380" && had380=1 && echo "0380 reversed for the build" || exit 4 ;;
  *) echo "tree has $last after 0379: not APK 0379's set, stop"; exit 4 ;;
esac
grep -qx "$N400" .ds3_patches_applied && { echo "0400 already listed: stop"; exit 4; }
grep -qx "$N402" .ds3_patches_applied && { echo "0402 already listed: stop"; exit 4; }
ST=$HOME/ds3w/stage_0402
rm -rf "$ST"; mkdir -p "$ST/patches/bb-android"
ln -s "$WT/tools" "$ST/tools"
cp "$P400" "$P402" "$ST/patches/bb-android/"
BB_BUILD_CLASS=lto BUILD_MIN=180 PROJ="$ST" bash "$WT/tools/wsl/bb_apk_rebuild.sh"
rc=$?
if [ $rc = 0 ]; then
  (cd "$OUT" && cp DS3.apk ds3_apk_0402_lto.apk && sha256sum ds3_apk_0402_lto.apk | tee ds3_apk_0402_lto.apk.sha256)
  # The host-side checks build_bionic.sh ends with (NEEDED, PIE, every undefined symbol provided).
  tools/android/check_bionic_symbols.sh > "$HOME/ds3w/check_bionic_symbols_0402.log" 2>&1; crc=$?
  llvm=$SRC/.local-deps/android/sdk/ndk/29.0.14206865/toolchains/llvm/prebuilt/linux-x86_64/bin
  o=out/bionic
  {
    echo "APK 0402 (class lto, 0379+0400+0402) $(date '+%F %T')"
    cat "$OUT/ds3_apk_0402_lto.apk.sha256"
    echo "check_bionic_symbols.sh: exit $crc (log ~/ds3w/check_bionic_symbols_0402.log)"
    for d in gpu gpu-lto; do
      f=$o/$d/libbbgpu.so
      "$llvm/llvm-strip" --strip-debug -o "/tmp/libbbgpu.$d.so" "$f"
      echo "libbbgpu.so $d: $(stat -c %s "$f") bytes with debug info, $(stat -c %s "/tmp/libbbgpu.$d.so") stripped of debug info"
      "$llvm/llvm-size" -A "$f" | awk '$1==".text"||$1==".plt"||$1==".rodata"{printf "  %s %d\n",$1,$2}'
      echo "  frame records (mov x29, sp): $("$llvm/llvm-objdump" -d --no-show-raw-insn "/tmp/libbbgpu.$d.so" | grep -cE 'mov[[:space:]]+x29, sp')"
      echo "  outlined atomics (bl __aarch64_*): $("$llvm/llvm-objdump" -d --no-show-raw-insn "/tmp/libbbgpu.$d.so" | grep -cE 'bl[[:space:]]+.*<__aarch64_')"
      rm -f "/tmp/libbbgpu.$d.so"
    done
    for d in gpu gpu-lto; do
      for fl in -flto=thin -fomit-frame-pointer -fno-omit-frame-pointer -fno-semantic-interposition; do
        echo "  $d/build.ninja lines with $fl: $(grep -c -- "$fl" $o/$d/build.ninja)"
      done
    done
    echo "R_AARCH64_COPY relocations in bb-probe: $("$llvm/llvm-readelf" -r $o/bin/bb-probe | grep -c R_AARCH64_COPY)"
    echo "link/LTO warnings (gpu-lto build logs):"
    cat $o/gpu-lto-build.log "$HOME/ds3w/bbgpu-incr.log" 2>/dev/null | grep -iE 'warning: .*(odr|lto|linking module|mismatch|ld\.lld)|ld\.lld: warning|ODR' | sort | uniq -c | head -30
    echo "(end of warnings)"
  } > "$REPORT" 2>&1
  cat "$REPORT"
  [ $crc = 0 ] || rc=5
fi
echo "build_0402 rc $rc"
exit $rc
