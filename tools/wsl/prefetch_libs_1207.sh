#!/usr/bin/env bash
# 2026-12-07, the prefetch A/B (rebuild-tool 0010, BBR_PREFETCH=1; DECISIONS 2026-12-07 "material rebind read"): two libraries with
# the Thor play library's recipe (aot_ds3_o2_pgo_fe_guard: list data/dispatch_guards_v1.tsv, catalogs data/ds3_patches + the pending
# hooks-ds3-fe.txt, profile q233t), one after the other (each takes the one-build lock itself):
#   aot_ds3_o2_pgo_fe_guard_ctl  the 0010 tool without BBR_PREFETCH: must be byte-identical to aot_ds3_o2_pgo_fe_guard (off = unchanged)
#   aot_ds3_o2_pgo_fe_guard_pf   the same with BBR_PREFETCH=1 (7 functions lose their q233t profile: hash mismatch, e.g. 0x20c8f40, 0x1b236a0)
#   aot_ds3_o2_fe_guard_nopgo / aot_ds3_o2_fe_guard_nopgo_pf: both without a profile (PROF=none): the clean A/B pair (ONLY="ctl0 pf0")
# ONLY="pf" (or the names as arguments) builds a subset. Start: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','prefetch_libs_1207.sh'
set -u
D=$(cd "$(dirname "$0")" && pwd)
L=/mnt/c/ds3/data/dispatch_guards_v1.tsv
P=/mnt/c/ds3/data
T=$HOME/ds3w/rebuild-tool/out/recomp-linux/bb-recomp
grep -qa BBR_PREFETCH "$T" || { echo "the rebuild tool has no BBR_PREFETCH: run build_rebuild_tool_prefetch.sh first"; exit 1; }
mkdir -p "$HOME/ds3w/variants_fe"; rm -f "$HOME"/ds3w/variants_fe/*.txt
cp $P/ds3_patches/*.txt $P/ds3_patches_pending/hooks-ds3-fe.txt "$HOME/ds3w/variants_fe/"
for w in ${ONLY:-${*:-ctl pf}}; do
  case $w in
    ctl) env -u BBR_PREFETCH DS3_VARIANTS_DIR=$HOME/ds3w/variants_fe bash "$D/aot_ds3_o2_pgo_guard.sh" $L aot_ds3_o2_pgo_fe_guard_ctl
         rc=$?
         if cmp -s /mnt/c/ds3/out/bb-android/aot_ds3_o2_pgo_fe_guard/libbbaot.so /mnt/c/ds3/out/bb-android/aot_ds3_o2_pgo_fe_guard_ctl/libbbaot.so; then
           echo "ctl: byte-identical to aot_ds3_o2_pgo_fe_guard"
         else
           echo "ctl: DIFFERS from aot_ds3_o2_pgo_fe_guard"
         fi ;;
    pf)  BBR_PREFETCH=1 DS3_VARIANTS_DIR=$HOME/ds3w/variants_fe bash "$D/aot_ds3_o2_pgo_guard.sh" $L aot_ds3_o2_pgo_fe_guard_pf
         rc=$?
         O=$HOME/ds3w/aot/o2_pgo_fe_guard_pf/aot
         echo "pf: prfm instructions in libbbaot.so: $("$HOME/ds3w/rebuild-tool/.local-deps/llvm/x/LLVM-23.1.3-Linux-X64/bin/llvm-objdump" -d --no-show-raw-insn /mnt/c/ds3/out/bb-android/aot_ds3_o2_pgo_fe_guard_pf/libbbaot.so 2>/dev/null | grep -c $'\tprfm')" ;;
    ctl0) PROF=none env -u BBR_PREFETCH DS3_VARIANTS_DIR=$HOME/ds3w/variants_fe bash "$D/aot_ds3_o2_pgo_guard.sh" $L aot_ds3_o2_fe_guard_nopgo
         rc=$? ;;
    pf0) PROF=none BBR_PREFETCH=1 DS3_VARIANTS_DIR=$HOME/ds3w/variants_fe bash "$D/aot_ds3_o2_pgo_guard.sh" $L aot_ds3_o2_fe_guard_nopgo_pf
         rc=$?
         echo "pf0: prfm instructions in libbbaot.so: $("$HOME/ds3w/rebuild-tool/.local-deps/llvm/x/LLVM-23.1.3-Linux-X64/bin/llvm-objdump" -d --no-show-raw-insn /mnt/c/ds3/out/bb-android/aot_ds3_o2_fe_guard_nopgo_pf/libbbaot.so 2>/dev/null | grep -c $'	prfm')" ;;
    *) echo "unknown $w"; continue ;;
  esac
  echo "== $w exit $rc at $(date +%T)"
done
