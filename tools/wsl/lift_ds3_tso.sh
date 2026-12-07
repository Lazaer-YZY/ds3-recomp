#!/usr/bin/env bash
# DS3's AOT library at a memory ordering level (docs/design/tso_lowering.md), variants included, into ~/ds3w/aot/ds3_tso_<level>
# (the Off library stays in ~/ds3w/aot/ds3_variants). Log: ~/ds3w/lift_ds3_tso_<level>.log; the compile summary is in the output's .bbwork/compile.txt.
#   lift_ds3_tso.sh [level=full] [more bb-recomp options, e.g. --tso-ranges <file> or --host armv9 (AYN Thor only: ldapur/stlur)]
# Detached: Start-Process wsl.exe ... run_detached.sh lift_ds3_tso.sh full
level=${1:-full}; [ $# -gt 0 ] && shift
GAMES=ds3 JOBS=${JOBS:-5} DS3_VARIANTS=${DS3_VARIANTS-/mnt/c/ds3/data/ds3_patches} DS3_OUT=${DS3_OUT:-$HOME/ds3w/aot/ds3_tso_$level} DS3_LOG=ds3_tso_$level   DS3_EXTRA="--tso=$level $*" bash /mnt/c/ds3/tools/wsl/lift_census.sh
