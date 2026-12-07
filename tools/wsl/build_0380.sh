#!/usr/bin/env bash
# APK 0380: the shared tree as APK 0379 left it (0378's set plus 0379) plus 0380 (issue #18: the second screen's HUD
# follows the game). Applied to ~/ds3w/bb-android when .ds3_patches_applied does not list it yet. Waits up to WAIT_MIN
# (90) minutes for the one-build lock. Log: ~/ds3w/run_build_0380.log (last line "exit N at ...").
#   copy (CRs stripped) to ~/ds3w/build_0380.sh, then: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/home/<user>/ds3w/build_0380.sh'
WT=${WT:-"/mnt/c/Personal Project/DS3 Recomp/.claude/worktrees/hud18"}
LOG=$HOME/ds3w/run_build_0380.log
{
echo "started $(date '+%F %T')"
set -uo pipefail
export DS3_LANE=${DS3_LANE:-dual-screen}
SRC=$HOME/ds3w/bb-android
LOCK="$WT/tools/wsl/build_lock.sh"
deadline=$(( $(date +%s) + ${WAIT_MIN:-90} * 60 ))
until BUILD_LOCK_PID=$$ bash "$LOCK" take build_0380 120; do
  [ "$(date +%s)" -lt "$deadline" ] || { echo "exit 3 at $(date '+%F %T') (the build lock stayed busy)"; exit 3; }
  sleep 60
done
export BUILD_LOCK_HELD=1
trap 'bash "$LOCK" release build_0380' EXIT
cd "$SRC"
grep -qx 0379-ds3-channel-order-views.patch .ds3_patches_applied \
  || { echo "tree is not at 0379: stop"; echo "exit 4 at $(date '+%F %T')"; exit 4; }
P="$WT/patches/bb-android/0380-ds3-hud-updates.patch"
ST=$HOME/ds3w/stage_0380
rm -rf "$ST"; mkdir -p "$ST/patches/bb-android"
ln -s "$WT/tools" "$ST/tools"
cp "$P" "$ST/patches/bb-android/"
BUILD_MIN=120 PROJ="$ST" bash "$WT/tools/wsl/bb_apk_rebuild.sh"
rc=$?
if [ $rc = 0 ]; then
  cd /mnt/c/ds3/out/bb-android && cp DS3.apk ds3_apk_0380.apk && sha256sum ds3_apk_0380.apk | tee ds3_apk_0380.apk.sha256
fi
echo "exit $rc at $(date '+%F %T')"
} > "$LOG" 2>&1
