#!/usr/bin/env bash
# APK 0378: 0370's set exactly (the shared tree up to 0323 plus 0362-0370; not 0324, 0325, 0340) plus 0371-0374 and
# 0376-0378 (the inherited-CPU audit switches; 0375 is the shader pre-build lane's). Waits up to WAIT_MIN (90) minutes
# for the one-build lock, then holds it for the whole build. Another lane's patch applied on top of 0370 in the shared
# tree (0375-ds3-pipeline-prebuild) is reversed and taken off .ds3_patches_applied first, so the next build of that
# lane applies it again. bb_apk_rebuild.sh from this checkout, PROJ = a staging folder with only these patches.
# Log: ~/ds3w/run_build_0378.log (last line "exit N at ...").
#   copy (CRs stripped) to ~/ds3w/build_0378.sh, then: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/home/tomse/ds3w/build_0378.sh'
WT=${WT:-"/mnt/c/Personal Project/DS3 Recomp/.claude/worktrees/lever-ledger"}
LOG=$HOME/ds3w/run_build_0378.log
{
echo "started $(date '+%F %T')"
set -uo pipefail
export DS3_LANE=infra
SRC=$HOME/ds3w/bb-android
LOCK="$WT/tools/wsl/build_lock.sh"
deadline=$(( $(date +%s) + ${WAIT_MIN:-90} * 60 ))
until BUILD_LOCK_PID=$$ bash "$LOCK" take build_0378 120; do
  [ "$(date +%s)" -lt "$deadline" ] || { echo "exit 3 at $(date '+%F %T') (the build lock stayed busy)"; exit 3; }
  sleep 60
done
export BUILD_LOCK_HELD=1
trap 'bash "$LOCK" release build_0378' EXIT
cd "$SRC"
# Other lanes' patches after 0370: reversed (newest first) when their patch file is found, else stop.
mapfile -t after < <(awk 'f{print} /^0370-ds3-lod-medium-removed.patch$/{f=1}' .ds3_patches_applied)
for (( i=${#after[@]}-1; i>=0; i-- )); do
  n=${after[$i]}
  p=$(ls "/mnt/c/Personal Project/DS3 Recomp/.claude/worktrees/"*/patches/bb-android/"$n" "$WT/patches/bb-android/$n" 2>/dev/null | head -1)
  [ -n "$p" ] || { echo "applied after 0370: $n, its patch file not found: stop"; echo "exit 4 at $(date '+%F %T')"; exit 4; }
  git apply -R --check "$p" || { echo "cannot reverse $n: stop"; echo "exit 4 at $(date '+%F %T')"; exit 4; }
  git apply -R "$p" && grep -vx "$n" .ds3_patches_applied > .ds3_patches_applied.tmp && mv .ds3_patches_applied.tmp .ds3_patches_applied
  echo "reversed $n (from $p) and took it off .ds3_patches_applied"
done
tail -1 .ds3_patches_applied | grep -qx 0370-ds3-lod-medium-removed.patch || { echo "tree is not at 0370: stop"; echo "exit 4 at $(date '+%F %T')"; exit 4; }
ST=$HOME/ds3w/stage_0378
rm -rf "$ST"; mkdir -p "$ST/patches/bb-android"
ln -s "$WT/tools" "$ST/tools"
for n in 0371 0372 0373 0374 0376 0377 0378; do cp "$WT"/patches/bb-android/$n-*.patch "$ST/patches/bb-android/"; done
ls "$ST/patches/bb-android"
BUILD_MIN=120 PROJ="$ST" bash "$WT/tools/wsl/bb_apk_rebuild.sh"
rc=$?
if [ $rc = 0 ]; then
  cd /mnt/c/ds3/out/bb-android && cp DS3.apk ds3_apk_0378.apk && sha256sum ds3_apk_0378.apk | tee ds3_apk_0378.apk.sha256
fi
echo "exit $rc at $(date '+%F %T')"
} > "$LOG" 2>&1
