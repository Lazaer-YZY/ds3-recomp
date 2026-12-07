#!/usr/bin/env bash
# The -O2 PGO game-code library with guarded direct calls at the hot dispatch sites (rebuild-tool 0009; docs/design/dispatch_guards.md):
# aot_ds3_o2_pgo_use.sh with BBR_DISPATCH_GUARDS=<guard list> (tools/analysis/dispatch_guard_list.py) and the same profile as
# aot_ds3_o2_pgo (out/pgo/q233t.profdata). GUARDS=none builds the same library without guards (the control: with the 0009 tool it must
# be byte-identical to aot_ds3_o2_pgo, whose catalog is data/ds3_patches as it is).
# Usage: aot_ds3_o2_pgo_guard.sh <guard list | none> [name] [reuse|local]
#   name: default aot_ds3_o2_pgo_guard (the control: aot_ds3_o2_pgo_ctl); reuse|local: BBR_DISPATCH_GUARD_BASE (default reuse).
# Env: PROF (default /mnt/c/ds3/out/pgo/q233t.profdata); the rest as aot_ds3_o2_pgo_use.sh.
# Detached: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','aot_ds3_o2_pgo_guard.sh','/mnt/c/ds3/out/pgo/guards_v1.tsv'
set -euo pipefail
G=${1:?usage: $0 <guard list | none> [name] [reuse|local]}
NAME=${2:-aot_ds3_o2_pgo_guard}
case "${3:-reuse}" in reuse|local) export BBR_DISPATCH_GUARD_BASE=${3:-reuse} ;; *) echo "base policy: reuse or local" >&2; exit 2 ;; esac
PROF=${PROF:-/mnt/c/ds3/out/pgo/q233t.profdata}
T=$HOME/ds3w/rebuild-tool/out/recomp-linux/bb-recomp
grep -qa BBR_DISPATCH_GUARDS "$T" || { echo "the rebuild tool has no dispatch guards: run build_rebuild_tool_guard.sh first" >&2; exit 1; }
if [ "$G" = none ]; then
  unset BBR_DISPATCH_GUARDS
else
  [ -s "$G" ] || { echo "no guard list $G" >&2; exit 2; }
  G=$(readlink -f "$G")
  cp "$G" "/mnt/c/ds3/out/bb-android/.guards_${NAME}.tsv.tmp"   # kept next to the library below
  export BBR_DISPATCH_GUARDS=$G
fi
PGO_NAME=$NAME bash "$(dirname "$0")/aot_ds3_o2_pgo_use.sh" "$PROF"
D=/mnt/c/ds3/out/bb-android/$NAME
if [ "$G" != none ]; then mv -f "/mnt/c/ds3/out/bb-android/.guards_${NAME}.tsv.tmp" "$D/dispatch_guards.tsv"; fi
grep -h -E "dispatch guards" "$HOME/ds3w/aot/${NAME#aot_}/aot/compile.txt" "$HOME/ds3w/${NAME}_compile.log" || true
sha256sum "$D/libbbaot.so"
