#!/usr/bin/env bash
# APK 0379: the shared tree as APK 0378 left it (0370's set plus 0371-0374, 0376-0378) plus 0379 (issue #32, the
# channel-order views). 0379 was edited straight into the tree (its patch made from that edit), so it is only listed
# in .ds3_patches_applied here, never applied again; on a tree without it the patch is applied. Waits up to WAIT_MIN
# (90) minutes for the one-build lock. Log: ~/ds3w/run_build_0379.log (last line "exit N at ...").
#   copy (CRs stripped) to ~/ds3w/build_0379.sh, then: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/home/tomse/ds3w/build_0379.sh'
WT=${WT:-"/mnt/c/Personal Project/DS3 Recomp/.claude/worktrees/lever-ledger"}
LOG=$HOME/ds3w/run_build_0379.log
{
echo "started $(date '+%F %T')"
set -uo pipefail
export DS3_LANE=infra
SRC=$HOME/ds3w/bb-android
LOCK="$WT/tools/wsl/build_lock.sh"
deadline=$(( $(date +%s) + ${WAIT_MIN:-90} * 60 ))
until BUILD_LOCK_PID=$$ bash "$LOCK" take build_0379 120; do
  [ "$(date +%s)" -lt "$deadline" ] || { echo "exit 3 at $(date '+%F %T') (the build lock stayed busy)"; exit 3; }
  sleep 60
done
export BUILD_LOCK_HELD=1
trap 'bash "$LOCK" release build_0379' EXIT
cd "$SRC"
tail -1 .ds3_patches_applied | grep -qx 0378-bb-nostats-all-audio-lean.patch || grep -qx 0379-ds3-channel-order-views.patch .ds3_patches_applied \
  || { echo "tree is not at 0378: stop"; echo "exit 4 at $(date '+%F %T')"; exit 4; }
P="$WT/patches/bb-android/0379-ds3-channel-order-views.patch"
if ! grep -qx 0379-ds3-channel-order-views.patch .ds3_patches_applied; then
  if git apply -R --check "$P" 2>/dev/null; then echo "0379 already in the tree: listed"; else git apply "$P" || { echo "exit 4 at $(date '+%F %T')"; exit 4; }; echo "0379 applied"; fi
  echo 0379-ds3-channel-order-views.patch >> .ds3_patches_applied
fi
ST=$HOME/ds3w/stage_0379
rm -rf "$ST"; mkdir -p "$ST/patches/bb-android"
ln -s "$WT/tools" "$ST/tools"
cp "$P" "$ST/patches/bb-android/"
BUILD_MIN=120 PROJ="$ST" bash "$WT/tools/wsl/bb_apk_rebuild.sh"
rc=$?
if [ $rc = 0 ]; then
  cd /mnt/c/ds3/out/bb-android && cp DS3.apk ds3_apk_0379.apk && sha256sum ds3_apk_0379.apk | tee ds3_apk_0379.apk.sha256
fi
echo "exit $rc at $(date '+%F %T')"
} > "$LOG" 2>&1
