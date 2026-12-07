#!/usr/bin/env bash
# Block counts of guest units from a merged PGO profile (issue #24: calls per frame of the game's functions).
# Usage: pgo_counts.sh <profile.profdata> <unit vaddr hex> [...]   e.g. pgo_counts.sh /mnt/c/ds3/out/pgo/q233t.profdata 5b62e0
# Prints one line per unit: vaddr, number of counters, the block counts (IR instrumentation: counters sit on spanning-tree
# edges, so the entry count is not always the first; the largest counts are the hot blocks).
set -u
PD=$HOME/ds3w/rebuild-tool/.local-deps/llvm/x/LLVM-23.1.3-Linux-X64/bin/llvm-profdata
prof=$1; shift
for f in "$@"; do
  line=$("$PD" show --counts --function="bbr_$f" "$prof" 2>/dev/null | grep "Block counts" | sed 's/.*Block counts: //')
  echo "$f ${line:-(no data)}"
done
