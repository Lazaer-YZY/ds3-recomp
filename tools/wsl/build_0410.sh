#!/usr/bin/env bash
# APK 0410 (issue #24; the owner's play build 1202b): APK 0409's set (0379 + 0401, 0402, 0404, 0405-0409) plus bb-android
# 0410 (CTRL menu: Power saving at 30 fps cap, on by default). Made from build_0409.sh. In the default
# renderer build (not 0400's lto class). Output: /mnt/c/ds3/out/bb-android/ds3_apk_0410.apk (+ .sha256), and
# ~/ds3w/build_0410_report.txt (symbol check, the APK's run-bionic.sh checked: the same file as the patched tree's,
# parses with sh -n, holds the Cap lean block, and its lean set is the np set: no BB_CPU_PLACEMENT in it).
# The shared tree ~/ds3w/bb-android is put back as found: a 0380 listed in .ds3_patches_applied (the dual-screen lane,
# src/ and Java only) is reversed for the build and re-applied at the end, 0401, 0402, 0404, 0405, 0406, 0407, 0408, 0409 and 0410 are reversed again, and DS3.apk in
# out/bb-android is restored from ds3_apk_0380.apk. What stays: out/bionic/lib, bin/bb-probe and out/release built
# from the 0379+0401+0402+0404+0405+0406+0407+0408+0409+0410 tree (the next bb_apk_rebuild.sh replaces them).
# Waits up to WAIT_MIN (90) minutes for the one-build lock and for any bb_apk_rebuild run to end.
# Start (the path has spaces, so one quoted argument string):
#   Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d Ubuntu-24.04 -- bash "/mnt/c/Personal Project/DS3 Recomp/tools/wsl/run_detached.sh" build_0410.sh'
# Log: ~/ds3w/run_build_0410.log (last line "exit N at ..."). Expected: 3-25 minutes (bb-probe, an incremental
# libbbgpu after 0400's CMake file is reversed, the runtime archive and the APK).
WT=${WT:-"/mnt/c/Personal Project/DS3 Recomp"}
set -uo pipefail
export DS3_LANE=${DS3_LANE:-heat}
SRC=$HOME/ds3w/bb-android
OUT=/mnt/c/ds3/out/bb-android
REPORT=$HOME/ds3w/build_0410_report.txt
LOCK="$WT/tools/wsl/build_lock.sh"
P401="$WT/patches/bb-android/0401-ds3-cap-lean.patch"
P402="$WT/patches/bb-android/0402-bb-safe-caller-of-caller.patch"
P404="$WT/patches/bb-android/0404-ds3-cap-lean-np-set.patch"
P405="$WT/patches/bb-android/0405-bb-dispatch-cache.patch"
P406="$WT/patches/bb-android/0406-bb-guest-stack-sampler.patch"
P407="$WT/patches/bb-android/0407-ds3-lod-evict-age.patch"
P408="$WT/patches/bb-android/0408-bb-guest-prof-host-calls.patch"
P409="$WT/patches/bb-android/0409-bb-dispatch-cache-default-on.patch"
P410="$WT/patches/bb-android/0410-ds3-ctrl-power-saving.patch"
P380="$WT/patches/bb-android/0380-ds3-hud-updates.patch"
N401=$(basename "$P401"); N402=$(basename "$P402"); N404=$(basename "$P404"); N405=$(basename "$P405"); N406=$(basename "$P406"); N407=$(basename "$P407"); N408=$(basename "$P408"); N409=$(basename "$P409"); N410=$(basename "$P410"); N380=$(basename "$P380")
deadline=$(( $(date +%s) + ${WAIT_MIN:-90} * 60 ))
until ! pgrep -f bb_apk_rebuild.sh >/dev/null && BUILD_LOCK_PID=$$ bash "$LOCK" take build_0410 90; do
  [ "$(date +%s)" -lt "$deadline" ] || { echo "exit 3: the build lock or a bb_apk_rebuild run stayed busy"; exit 3; }
  sleep 60
done
export BUILD_LOCK_HELD=1
cd "$SRC" || exit 1
had380=0
unlist() { grep -vx "$1" .ds3_patches_applied > .ds3_patches_applied.tmp; mv .ds3_patches_applied.tmp .ds3_patches_applied; }
restore() {
  cd "$SRC" || return
  if grep -qx "$N410" .ds3_patches_applied; then
    if git apply -R "$P410"; then unlist "$N410"; echo "restore: 0410 reversed"; else echo "restore: 0410 did NOT reverse"; fi
  fi
  if grep -qx "$N409" .ds3_patches_applied; then
    if git apply -R "$P409"; then unlist "$N409"; echo "restore: 0409 reversed"; else echo "restore: 0409 did NOT reverse"; fi
  fi
  if grep -qx "$N408" .ds3_patches_applied; then
    if git apply -R "$P408"; then unlist "$N408"; echo "restore: 0408 reversed"; else echo "restore: 0408 did NOT reverse"; fi
  fi
  if grep -qx "$N407" .ds3_patches_applied; then
    if git apply -R "$P407"; then unlist "$N407"; echo "restore: 0407 reversed"; else echo "restore: 0407 did NOT reverse"; fi
  fi
  if grep -qx "$N406" .ds3_patches_applied; then
    if git apply -R "$P406"; then unlist "$N406"; echo "restore: 0406 reversed"; else echo "restore: 0406 did NOT reverse"; fi
  fi
  if grep -qx "$N405" .ds3_patches_applied; then
    if git apply -R "$P405"; then unlist "$N405"; echo "restore: 0405 reversed"; else echo "restore: 0405 did NOT reverse"; fi
  fi
  if grep -qx "$N404" .ds3_patches_applied; then
    if git apply -R "$P404"; then unlist "$N404"; echo "restore: 0404 reversed"; else echo "restore: 0404 did NOT reverse"; fi
  fi
  if grep -qx "$N402" .ds3_patches_applied; then
    if git apply -R "$P402"; then unlist "$N402"; echo "restore: 0402 reversed"; else echo "restore: 0402 did NOT reverse"; fi
  fi
  if grep -qx "$N401" .ds3_patches_applied; then
    if git apply -R "$P401"; then unlist "$N401"; echo "restore: 0401 reversed"; else echo "restore: 0401 did NOT reverse"; fi
  fi
  if [ "$had380" = 1 ] && ! grep -qx "$N380" .ds3_patches_applied; then
    if git apply "$P380"; then echo "$N380" >> .ds3_patches_applied; echo "restore: 0380 re-applied"; else echo "restore: 0380 did NOT re-apply"; fi
  fi
  [ -f "$OUT/ds3_apk_0380.apk" ] && cp -f "$OUT/ds3_apk_0380.apk" "$OUT/DS3.apk" && (cd "$OUT" && sha256sum DS3.apk > DS3.apk.sha256) \
    && echo "restore: DS3.apk is ds3_apk_0380.apk again"
  echo "restore: tree list ends with: $(tail -3 .ds3_patches_applied | tr '\n' ' ')"
  bash "$LOCK" release build_0410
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
for n in "$N401" "$N402" "$N404" "$N405" "$N406" "$N407" "$N408" "$N409" "$N410"; do grep -qx "$n" .ds3_patches_applied && { echo "$n already listed: stop"; exit 4; }; done
grep -q BB_BUILD_CLASS tools/android/build_bionic.sh && { echo "0400 is in the tree (not listed): stop"; exit 4; }
ST=$HOME/ds3w/stage_0410
rm -rf "$ST"; mkdir -p "$ST/patches/bb-android"
ln -s "$WT/tools" "$ST/tools"
cp "$P401" "$P402" "$P404" "$P405" "$P406" "$P407" "$P408" "$P409" "$P410" "$ST/patches/bb-android/"
BUILD_MIN=90 PROJ="$ST" bash "$WT/tools/wsl/bb_apk_rebuild.sh"
rc=$?
if [ $rc = 0 ]; then
  (cd "$OUT" && cp DS3.apk ds3_apk_0410.apk && sha256sum ds3_apk_0410.apk | tee ds3_apk_0410.apk.sha256)
  # The host-side checks build_bionic.sh ends with (NEEDED, PIE, every undefined symbol provided).
  tools/android/check_bionic_symbols.sh > "$HOME/ds3w/check_bionic_symbols_0410.log" 2>&1; crc=$?
  chk=$HOME/ds3w/apk-check-0410
  rm -rf "$chk"; mkdir -p "$chk"
  unzip -q -o "$OUT/ds3_apk_0410.apk" assets/runtime.payload -d "$chk"
  tar -xzf "$chk/assets/runtime.payload" -C "$chk" bbport/run-bionic.sh
  rb=$chk/bbport/run-bionic.sh
  same=no; cmp -s tools/android/run-bionic.sh "$rb" && same=yes
  parse=fail; sh -n "$rb" && parse=ok
  lean=$(grep -c 'Cap lean: \|BB_CAP_LEAN' "$rb")
  npset=no; grep -q 'ds3_lean_vars="BB_DRAWPIPE_LAZY=1 ' "$rb" && ! grep -q 'ds3_lean_vars=.*BB_CPU_PLACEMENT' "$rb" && npset=yes
  {
    echo "APK 0410 (default renderer build) $(date '+%F %T')"
    cat "$OUT/ds3_apk_0410.apk.sha256"
    echo "check_bionic_symbols.sh: exit $crc (log ~/ds3w/check_bionic_symbols_0410.log)"
    echo "tree list: $(tail -3 .ds3_patches_applied | tr '\n' ' ')"
    echo "the APK's run-bionic.sh is the patched tree's: $same; sh -n: $parse; lines with the Cap lean block's names: $lean; np set only: $npset"
    echo "lto flags in out/bionic/gpu/build.ninja (expected 0): $(grep -c -- '-flto=thin' out/bionic/gpu/build.ninja)"
    echo "BB_DISPATCH_CACHE strings in out/bionic/lib/libbbcpu.so (expected >0): $(strings -a out/bionic/lib/libbbcpu.so | grep -c BB_DISPATCH_CACHE)"
    echo "BB_GUEST_PROF strings in out/bionic/lib/libbbcpu.so (expected >0): $(strings -a out/bionic/lib/libbbcpu.so | grep -c BB_GUEST_PROF)"
    echo "ctrl_cap_lean lines in the APK's run-bionic.sh (expected >0): $(grep -c ctrl_cap_lean "$rb")"
    echo "DS3_LOD_EVICT_AGE strings in out/bionic/lib/libbbgpu.so (expected >0): $(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_LOD_EVICT_AGE)"
  } > "$REPORT" 2>&1
  cat "$REPORT"
  [ $crc = 0 ] && [ "$same" = yes ] && [ "$parse" = ok ] && [ "$lean" -gt 0 ] && [ "$npset" = yes ] && [ "$(strings -a out/bionic/lib/libbbcpu.so | grep -c BB_DISPATCH_CACHE)" -gt 0 ] && [ "$(strings -a out/bionic/lib/libbbcpu.so | grep -c BB_GUEST_PROF)" -gt 0 ] && [ "$(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_LOD_EVICT_AGE)" -gt 0 ] && [ "$(grep -c ctrl_cap_lean "$rb")" -gt 0 ] || rc=5
fi
echo "build_0410 rc $rc"
exit $rc
