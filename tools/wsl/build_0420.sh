#!/usr/bin/env bash
# APK 0420 (issue #21, LRZ diagnosis): APK 0419's set plus bb-android 0420 (DS3_PASS_LOGCAT=N, passes named in logcat;
# diagnostic, off when unset). Derived from build_0419.sh, whose header follows.
# APK 0419 (issue #12, Thor GPU lane): APK 0418's set plus bb-android 0419 (DS3_COPY_DEST_IMAGE=1 by default on an
# Adreno 7xx, run-bionic.sh). The Thor play candidate. Derived from build_0418.sh, whose header follows.
# APK 0418 (issue #12, Thor GPU lane): APK 0415's set plus bb-android 0418 (0414 after its Fable code review,
# docs/analysis/fable_review_0414.md: S1 source recheck, S3 source-read counter, S4 idle housekeeping, S5 table in the
# constructor, N7 assert; DS3_COPY_DEST_IMAGE still off by default). Derived from build_0415.sh, whose header follows.
# APK 0415 (the owner's game-speed question, 2026-12-04): APK 0414's set plus bb-android 0415 (DS3_GAME_SPEED=realtime,
# default on: real-time game speed down to 20 FPS at the game's own pacing). Derived from build_0414.sh, whose header follows.
# APK 0414 (issue #12, Thor GPU lane): APK 0412's set plus bb-android 0414 (DS3_COPY_DEST_IMAGE, the copy-shader
# destinations as a private shadow image, Fable design docs/analysis/fable_copy_dest_design.md; off by default).
# Derived from build_0412.sh: APK 0411's set plus bb-android 0412 (DS3_COPY_CENSUS / DS3_COPY_SKIP, measure-only,
# off by default); derived from build_0411.sh, whose header follows. APK 0411 (issue #24): APK 0410's set (0379 + 0401, 0402, 0404, 0405-0410; the play build 1202b) plus bb-android 0411
# (HLE call fast lane, BB_HLE_FAST=1 to enable; off by default). Made from build_0410.sh, whose tree handling it keeps:
# the shared tree ~/ds3w/bb-android is put back as found (0380 re-applied if it was listed, 0401-0411 reversed, DS3.apk
# restored from ds3_apk_0380.apk). Output: /mnt/c/ds3/out/bb-android/ds3_apk_0420.apk (+ .sha256) and
# ~/ds3w/build_0420_report.txt. Waits up to WAIT_MIN (90) minutes for the one-build lock.
# Start: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d Ubuntu-24.04 -- bash "/mnt/c/Personal Project/DS3 Recomp/tools/wsl/run_detached.sh" build_0420.sh'
# Log: ~/ds3w/run_build_0420.log.
WT=${WT:-"/mnt/c/Personal Project/DS3 Recomp"}
set -uo pipefail
export DS3_LANE=${DS3_LANE:-thor-gpu}
SRC=$HOME/ds3w/bb-android
OUT=/mnt/c/ds3/out/bb-android
REPORT=$HOME/ds3w/build_0420_report.txt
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
P411="$WT/patches/bb-android/0411-hle-call-fast-lane.patch"
P412="$WT/patches/bb-android/0412-ds3-copy-census.patch"
P414="$WT/patches/bb-android/0414-ds3-copy-dest-shadow.patch"
P415="$WT/patches/bb-android/0415-ds3-game-speed-realtime.patch"
P418="$WT/patches/bb-android/0418-ds3-copy-dest-review-fixes.patch"
P419="$WT/patches/bb-android/0419-ds3-copy-dest-default-7xx.patch"
P420="$WT/patches/bb-android/0420-ds3-pass-logcat.patch"
P380="$WT/patches/bb-android/0380-ds3-hud-updates.patch"
N401=$(basename "$P401"); N402=$(basename "$P402"); N404=$(basename "$P404"); N405=$(basename "$P405"); N406=$(basename "$P406"); N407=$(basename "$P407"); N408=$(basename "$P408"); N409=$(basename "$P409"); N410=$(basename "$P410"); N411=$(basename "$P411"); N412=$(basename "$P412"); N414=$(basename "$P414"); N415=$(basename "$P415"); N418=$(basename "$P418"); N419=$(basename "$P419"); N420=$(basename "$P420"); N380=$(basename "$P380")
deadline=$(( $(date +%s) + ${WAIT_MIN:-90} * 60 ))
until ! pgrep -f bb_apk_rebuild.sh >/dev/null && BUILD_LOCK_PID=$$ bash "$LOCK" take build_0420 90; do
  [ "$(date +%s)" -lt "$deadline" ] || { echo "exit 3: the build lock or a bb_apk_rebuild run stayed busy"; exit 3; }
  sleep 60
done
export BUILD_LOCK_HELD=1
cd "$SRC" || exit 1
had380=0
unlist() { grep -vx "$1" .ds3_patches_applied > .ds3_patches_applied.tmp; mv .ds3_patches_applied.tmp .ds3_patches_applied; }
restore() {
  cd "$SRC" || return
  if grep -qx "$N420" .ds3_patches_applied; then
    if git apply -R "$P420"; then unlist "$N420"; echo "restore: 0420 reversed"; else echo "restore: 0420 did NOT reverse"; fi
  fi
  if grep -qx "$N419" .ds3_patches_applied; then
    if git apply -R "$P419"; then unlist "$N419"; echo "restore: 0419 reversed"; else echo "restore: 0419 did NOT reverse"; fi
  fi
  if grep -qx "$N418" .ds3_patches_applied; then
    if git apply -R "$P418"; then unlist "$N418"; echo "restore: 0418 reversed"; else echo "restore: 0418 did NOT reverse"; fi
  fi
  if grep -qx "$N415" .ds3_patches_applied; then
    if git apply -R "$P415"; then unlist "$N415"; echo "restore: 0415 reversed"; else echo "restore: 0415 did NOT reverse"; fi
  fi
  if grep -qx "$N414" .ds3_patches_applied; then
    if git apply -R "$P414"; then unlist "$N414"; echo "restore: 0414 reversed"; else echo "restore: 0414 did NOT reverse"; fi
  fi
  if grep -qx "$N412" .ds3_patches_applied; then
    if git apply -R "$P412"; then unlist "$N412"; echo "restore: 0412 reversed"; else echo "restore: 0412 did NOT reverse"; fi
  fi
  if grep -qx "$N411" .ds3_patches_applied; then
    if git apply -R "$P411"; then unlist "$N411"; echo "restore: 0411 reversed"; else echo "restore: 0411 did NOT reverse"; fi
  fi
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
  bash "$LOCK" release build_0420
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
for n in "$N401" "$N402" "$N404" "$N405" "$N406" "$N407" "$N408" "$N409" "$N410" "$N411" "$N412" "$N414" "$N415" "$N418" "$N419" "$N420"; do grep -qx "$n" .ds3_patches_applied && { echo "$n already listed: stop"; exit 4; }; done
grep -q BB_BUILD_CLASS tools/android/build_bionic.sh && { echo "0400 is in the tree (not listed): stop"; exit 4; }
ST=$HOME/ds3w/stage_0420
rm -rf "$ST"; mkdir -p "$ST/patches/bb-android"
ln -s "$WT/tools" "$ST/tools"
cp "$P401" "$P402" "$P404" "$P405" "$P406" "$P407" "$P408" "$P409" "$P410" "$P411" "$P412" "$P414" "$P415" "$P418" "$P419" "$P420" "$ST/patches/bb-android/"
BUILD_MIN=90 PROJ="$ST" bash "$WT/tools/wsl/bb_apk_rebuild.sh"
rc=$?
if [ $rc = 0 ]; then
  (cd "$OUT" && cp DS3.apk ds3_apk_0420.apk && sha256sum ds3_apk_0420.apk | tee ds3_apk_0420.apk.sha256)
  # The host-side checks build_bionic.sh ends with (NEEDED, PIE, every undefined symbol provided).
  tools/android/check_bionic_symbols.sh > "$HOME/ds3w/check_bionic_symbols_0420.log" 2>&1; crc=$?
  chk=$HOME/ds3w/apk-check-0420
  rm -rf "$chk"; mkdir -p "$chk"
  unzip -q -o "$OUT/ds3_apk_0420.apk" assets/runtime.payload -d "$chk"
  tar -xzf "$chk/assets/runtime.payload" -C "$chk" bbport/run-bionic.sh
  rb=$chk/bbport/run-bionic.sh
  same=no; cmp -s tools/android/run-bionic.sh "$rb" && same=yes
  parse=fail; sh -n "$rb" && parse=ok
  lean=$(grep -c 'Cap lean: \|BB_CAP_LEAN' "$rb")
  npset=no; grep -q 'ds3_lean_vars="BB_DRAWPIPE_LAZY=1 ' "$rb" && ! grep -q 'ds3_lean_vars=.*BB_CPU_PLACEMENT' "$rb" && npset=yes
  {
    echo "APK 0420 (default renderer build) $(date '+%F %T')"
    cat "$OUT/ds3_apk_0420.apk.sha256"
    echo "check_bionic_symbols.sh: exit $crc (log ~/ds3w/check_bionic_symbols_0420.log)"
    echo "tree list: $(tail -3 .ds3_patches_applied | tr '\n' ' ')"
    echo "the APK's run-bionic.sh is the patched tree's: $same; sh -n: $parse; lines with the Cap lean block's names: $lean; np set only: $npset"
    echo "lto flags in out/bionic/gpu/build.ninja (expected 0): $(grep -c -- '-flto=thin' out/bionic/gpu/build.ninja)"
    echo "BB_DISPATCH_CACHE strings in out/bionic/lib/libbbcpu.so (expected >0): $(strings -a out/bionic/lib/libbbcpu.so | grep -c BB_DISPATCH_CACHE)"
    echo "BB_GUEST_PROF strings in out/bionic/lib/libbbcpu.so (expected >0): $(strings -a out/bionic/lib/libbbcpu.so | grep -c BB_GUEST_PROF)"
    echo "ctrl_cap_lean lines in the APK's run-bionic.sh (expected >0): $(grep -c ctrl_cap_lean "$rb")"
    echo "BB_HLE_FAST strings in out/bionic/lib/libbbcpu.so (expected >0): $(strings -a out/bionic/lib/libbbcpu.so | grep -c BB_HLE_FAST)"
    echo "DS3_COPY_CENSUS strings in out/bionic/lib/libbbgpu.so (expected >0): $(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_COPY_CENSUS)"
    echo "DS3_GAME_SPEED strings in the APK's bb-probe (expected >0): $(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c DS3_GAME_SPEED)"
    echo "game-speed start lines in the APK's run-bionic.sh (expected 1): $(grep -c 'game speed: DS3_GAME_SPEED' "$rb")"
    echo "DS3_COPY_DEST_IMAGE strings in out/bionic/lib/libbbgpu.so (expected >0): $(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_COPY_DEST_IMAGE)"
    echo "DS3_LOD_EVICT_AGE strings in out/bionic/lib/libbbgpu.so (expected >0): $(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_LOD_EVICT_AGE)"
    echo "SOURCE READ strings in out/bionic/lib/libbbgpu.so (0418, expected >0): $(strings -a out/bionic/lib/libbbgpu.so | grep -c 'SOURCE READ')"
    echo "0419 default lines in the APK's run-bionic.sh (expected 1): $(grep -c 'ds3_set DS3_COPY_DEST_IMAGE 1' "$rb")"
    echo "DS3_PASS_LOGCAT strings in out/bionic/lib/libbbgpu.so (0420, expected >0): $(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_PASS_LOGCAT)"
  } > "$REPORT" 2>&1
  cat "$REPORT"
  [ $crc = 0 ] && [ "$same" = yes ] && [ "$parse" = ok ] && [ "$lean" -gt 0 ] && [ "$npset" = yes ] && [ "$(strings -a out/bionic/lib/libbbcpu.so | grep -c BB_DISPATCH_CACHE)" -gt 0 ] && [ "$(strings -a out/bionic/lib/libbbcpu.so | grep -c BB_GUEST_PROF)" -gt 0 ] && [ "$(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_LOD_EVICT_AGE)" -gt 0 ] && [ "$(grep -c ctrl_cap_lean "$rb")" -gt 0 ] && [ "$(strings -a out/bionic/lib/libbbcpu.so | grep -c BB_HLE_FAST)" -gt 0 ] && [ "$(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_COPY_CENSUS)" -gt 0 ] && [ "$(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_COPY_DEST_IMAGE)" -gt 0 ] && [ "$(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c DS3_GAME_SPEED)" -gt 0 ] || rc=5
  [ "$(grep -c 'ds3_set DS3_COPY_DEST_IMAGE 1' "$rb")" = 1 ] || rc=5
fi
echo "build_0420 rc $rc"
exit $rc
