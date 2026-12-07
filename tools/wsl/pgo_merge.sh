#!/usr/bin/env bash
# Merge raw profiles from the phone into one indexed profile for aot_ds3_o2_pgo_use.sh, with the llvm-profdata of the SAME LLVM the
# rebuild tool instruments with (23.1.3; the NDK's llvm-profdata is LLVM 21 and cannot read raw format v11).
# Usage: pgo_merge.sh <a.profraw> [b.profraw ...] <out.profdata>
# Each input is checked first with `llvm-profdata show` (a file torn by a kill mid-write is skipped with a note).
set -euo pipefail
[ $# -ge 2 ] || { echo "usage: $0 <profraw...> <out.profdata>" >&2; exit 2; }
PD=$HOME/ds3w/rebuild-tool/.local-deps/llvm/x/LLVM-23.1.3-Linux-X64/bin/llvm-profdata
out="${!#}"
good=()
for f in "${@:1:$#-1}"; do
  if "$PD" show "$f" > /dev/null 2>&1; then good+=("$f"); else echo "skipped (unreadable or torn): $f" >&2; fi
done
[ "${#good[@]}" -gt 0 ] || { echo "no readable input" >&2; exit 1; }
"$PD" merge -sparse -o "$out" "${good[@]}"
"$PD" show --detailed-summary "$out" | head -20
ls -la "$out"
