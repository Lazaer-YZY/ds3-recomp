#!/usr/bin/env bash
# APK 0403 (heat lane, issue #20): exactly APK 0379's patch set plus bb-android 0402 (no unchecked
# __builtin_return_address(1)) and 0403 (BB_CPU_PRIME=3, the CPU placement's load rule; the busy rule's flip feed),
# in the default renderer build class (not 0400's lto class, not 0401). Output:
# /mnt/c/ds3/out/bb-android/ds3_apk_0403.apk (+ .sha256), and ~/ds3w/build_0403_report.txt (SHA-256, the symbol
# check, the new symbols in bb-probe and libbbgpu.so, the host test of 0403's decisions).
# The shared tree ~/ds3w/bb-android is put back as found: a 0380 listed in .ds3_patches_applied (the dual-screen lane,
# src/ and Java only) is reversed for the build and re-applied at the end, 0403 and 0402 are reversed again, and
# DS3.apk in out/bb-android is restored from ds3_apk_0380.apk. What stays: out/bionic/gpu, out/bionic/lib,
# bin/bb-probe and out/release built from the 0379+0402+0403 tree (the next bb_apk_rebuild.sh replaces them).
# Waits up to WAIT_MIN (90) minutes for the one-build lock and for any bb_apk_rebuild run to end.
# Start (the path has spaces, so one quoted argument string):
#   Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d Ubuntu-24.04 -- bash "/mnt/c/Personal Project/DS3 Recomp/tools/wsl/run_detached.sh" build_0403.sh'
# Log: ~/ds3w/run_build_0403.log (last line "exit N at ..."). Expected: 5-30 minutes (incremental: driver.cpp,
# vk_staging_buffer_pool.cpp and 0402's three files in libbbgpu, then bb-probe's compile line).
WT=${WT:-"/mnt/c/Personal Project/DS3 Recomp"}
set -uo pipefail
export DS3_LANE=${DS3_LANE:-heat}
SRC=$HOME/ds3w/bb-android
OUT=/mnt/c/ds3/out/bb-android
REPORT=$HOME/ds3w/build_0403_report.txt
LOCK="$WT/tools/wsl/build_lock.sh"
P402="$WT/patches/bb-android/0402-bb-safe-caller-of-caller.patch"
P403="$WT/patches/bb-android/0403-bb-cpu-prime-load-rule.patch"
P380="$WT/patches/bb-android/0380-ds3-hud-updates.patch"
N402=$(basename "$P402"); N403=$(basename "$P403"); N380=$(basename "$P380")
deadline=$(( $(date +%s) + ${WAIT_MIN:-90} * 60 ))
until ! pgrep -f bb_apk_rebuild.sh >/dev/null && BUILD_LOCK_PID=$$ bash "$LOCK" take build_0403 120; do
  [ "$(date +%s)" -lt "$deadline" ] || { echo "exit 3: the build lock or a bb_apk_rebuild run stayed busy"; exit 3; }
  sleep 60
done
export BUILD_LOCK_HELD=1
cd "$SRC" || exit 1
had380=0
unlist() { grep -vx "$1" .ds3_patches_applied > .ds3_patches_applied.tmp; mv .ds3_patches_applied.tmp .ds3_patches_applied; }
restore() {
  cd "$SRC" || return
  if grep -qx "$N403" .ds3_patches_applied; then
    if git apply -R "$P403"; then unlist "$N403"; echo "restore: 0403 reversed"; else echo "restore: 0403 did NOT reverse"; fi
  fi
  if grep -qx "$N402" .ds3_patches_applied; then
    if git apply -R "$P402"; then unlist "$N402"; echo "restore: 0402 reversed"; else echo "restore: 0402 did NOT reverse"; fi
  fi
  if [ "$had380" = 1 ] && ! grep -qx "$N380" .ds3_patches_applied; then
    if git apply "$P380"; then echo "$N380" >> .ds3_patches_applied; echo "restore: 0380 re-applied"; else echo "restore: 0380 did NOT re-apply"; fi
  fi
  [ -f "$OUT/ds3_apk_0380.apk" ] && cp -f "$OUT/ds3_apk_0380.apk" "$OUT/DS3.apk" && (cd "$OUT" && sha256sum DS3.apk > DS3.apk.sha256) \
    && echo "restore: DS3.apk is ds3_apk_0380.apk again"
  echo "restore: tree list ends with: $(tail -3 .ds3_patches_applied | tr '\n' ' ')"
  bash "$LOCK" release build_0403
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
for n in "$N402" "$N403" 0400-bb-renderer-lto-class.patch 0401-ds3-cap-lean.patch; do
  grep -qx "$n" .ds3_patches_applied && { echo "$n already listed: stop"; exit 4; }
done
ST=$HOME/ds3w/stage_0403
rm -rf "$ST"; mkdir -p "$ST/patches/bb-android"
ln -s "$WT/tools" "$ST/tools"
cp "$P402" "$P403" "$ST/patches/bb-android/"
BUILD_MIN=120 PROJ="$ST" bash "$WT/tools/wsl/bb_apk_rebuild.sh"
rc=$?
if [ $rc = 0 ]; then
  (cd "$OUT" && cp DS3.apk ds3_apk_0403.apk && sha256sum ds3_apk_0403.apk | tee ds3_apk_0403.apk.sha256)
  # The host-side checks build_bionic.sh ends with (NEEDED, PIE, every undefined symbol provided).
  tools/android/check_bionic_symbols.sh > "$HOME/ds3w/check_bionic_symbols_0403.log" 2>&1; crc=$?
  # The host test of 0403's decisions, against the header in the tree as built.
  cc -std=c11 -Wall -Wextra -Werror -I "$SRC/src" "$WT/tools/host_tests/prime_rule_test.c" -o /tmp/prime_rule_test_0403 \
    && /tmp/prime_rule_test_0403 > "$HOME/ds3w/prime_rule_test_0403.log" 2>&1; trc=$?
  llvm=$SRC/.local-deps/android/sdk/ndk/29.0.14206865/toolchains/llvm/prebuilt/linux-x86_64/bin
  o=out/bionic
  {
    echo "APK 0403 (default class, 0379+0402+0403) $(date '+%F %T')"
    cat "$OUT/ds3_apk_0403.apk.sha256"
    echo "check_bionic_symbols.sh: exit $crc (log ~/ds3w/check_bionic_symbols_0403.log)"
    echo "prime_rule_test: exit $trc ($(tail -1 "$HOME/ds3w/prime_rule_test_0403.log" 2>/dev/null))"
    echo "bb-probe exports: $("$llvm/llvm-nm" -D --defined-only $o/bin/bb-probe | grep -cE ' T runtime_thread_(load_signal|flip|frame)$') of 3 (runtime_thread_load_signal, _flip, _frame)"
    echo "libbbgpu.so imports: $("$llvm/llvm-nm" -D --undefined-only $o/gpu/libbbgpu.so | grep -cE 'runtime_thread_(load_signal|flip)$') of 2"
    echo "strings in bb-probe: $(strings $o/bin/bb-probe | grep -c 'load rule (BB_CPU_PRIME=3)') load-rule start line"
  } > "$REPORT" 2>&1
  cat "$REPORT"
  [ $crc = 0 ] || rc=5
  [ "$trc" = 0 ] || rc=6
fi
echo "build_0403 rc $rc"
exit $rc
