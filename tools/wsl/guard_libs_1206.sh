#!/usr/bin/env bash
# 2026-12-06, dispatch guards before a default (docs/design/dispatch_guards_device_checks.md, DECISIONS "Dispatch guards: ..."):
# the libraries after aot_ds3_o2_pgo_fe_guard, one after the other (each takes the one-build lock itself):
#   aot_ds3_o2_pgo_guard_test    list data/dispatch_guards_v1.tsv, catalogs ~/ds3w/variants_test (data/ds3_patches + the pending
#                                hooks-ds3-fe and ds3-aspect + data/ds3_patches_test/guard-flip.txt): the device checks' G runs
#   aot_ds3_o2_pgo_test          the same without guards (its twin): the U runs
#   aot_ds3_o2_pgo_aspect_guard  list v1, catalogs ~/ds3w/variants_aspect (as aot_ds3_o2_pgo_aspect, the S10's play library)
# The Thor's guarded play library aot_ds3_o2_pgo_fe_guard: aot_ds3_o2_pgo_guard.sh <list> aot_ds3_o2_pgo_fe_guard with
# DS3_VARIANTS_DIR=~/ds3w/variants_fe. ONLY="test aspect" picks a subset (names: guard_test test aspect fe guard_test2; fe as above).
# guard_test2 (not in the default set): aot_ds3_o2_pgo_guard_test2, list data/dispatch_guards_test.tsv = v1 + the site q338t's
# unwind passed through (check (b)), catalogs ~/ds3w/variants_test.
# Start: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','guard_libs_1206.sh'
set -u
D=$(cd "$(dirname "$0")" && pwd)
L=/mnt/c/ds3/data/dispatch_guards_v1.tsv
ONLY=${ONLY:-guard_test test aspect}
# The catalog folders are made here from the repo every time (Fable's review: hand-made copies could go stale after a catalog edit).
# variants_fe = data/ds3_patches + pending hooks-ds3-fe; variants_aspect = data/ds3_patches + pending ds3-aspect: the play libraries'
# catalogs (catalog_hash e727f6061397cd44 and 36aaba1daca4b1ad, the same as aot_ds3_o2_pgo_fe / _aspect).
P=/mnt/c/ds3/data
for v in test fe aspect; do mkdir -p "$HOME/ds3w/variants_$v"; rm -f "$HOME"/ds3w/variants_$v/*.txt; cp $P/ds3_patches/*.txt "$HOME/ds3w/variants_$v/"; done
cp $P/ds3_patches_pending/hooks-ds3-fe.txt $P/ds3_patches_pending/ds3-aspect.txt $P/ds3_patches_test/guard-flip.txt "$HOME/ds3w/variants_test/"
cp $P/ds3_patches_pending/hooks-ds3-fe.txt "$HOME/ds3w/variants_fe/"
cp $P/ds3_patches_pending/ds3-aspect.txt "$HOME/ds3w/variants_aspect/"
for w in $ONLY; do
  case $w in
    guard_test) DS3_VARIANTS_DIR=$HOME/ds3w/variants_test bash "$D/aot_ds3_o2_pgo_guard.sh" $L aot_ds3_o2_pgo_guard_test ;;
    guard_test2) DS3_VARIANTS_DIR=$HOME/ds3w/variants_test bash "$D/aot_ds3_o2_pgo_guard.sh" /mnt/c/ds3/data/dispatch_guards_test.tsv aot_ds3_o2_pgo_guard_test2 ;;
    test)       DS3_VARIANTS_DIR=$HOME/ds3w/variants_test bash "$D/aot_ds3_o2_pgo_guard.sh" none aot_ds3_o2_pgo_test ;;
    fe)         DS3_VARIANTS_DIR=$HOME/ds3w/variants_fe bash "$D/aot_ds3_o2_pgo_guard.sh" $L aot_ds3_o2_pgo_fe_guard ;;
    aspect)     DS3_VARIANTS_DIR=$HOME/ds3w/variants_aspect bash "$D/aot_ds3_o2_pgo_guard.sh" $L aot_ds3_o2_pgo_aspect_guard ;;
    *) echo "unknown $w"; continue ;;
  esac
  echo "== $w exit $? at $(date +%T)"
done
