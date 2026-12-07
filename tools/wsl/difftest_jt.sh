#!/usr/bin/env bash
# Difftest the functions whose jump tables recompiler patch 0001 newly resolves (granular before the patch,
# not after: scratch/units_ds3.txt vs units_after_ds3.txt from jt_fix_check.sh). It runs bb-recomp-difftest
# (developer build, build_rebuild_tool_dev.sh) on an even sample of N of them, each with 6 generated inputs,
# lowered code against native x86, P at a time, and prints the tally plus every mismatch.
# Usage (WSL): bash difftest_jt.sh [N=60] [P=3]
set -uo pipefail
N=${1:-60}; P=${2:-3}
W=$HOME/ds3w; R=$W/rebuild-tool; S=$W/scratch
DT=$R/out/recomp-dev/bb-recomp-difftest
awk '$1=="unit" && $3!="" && $6=="1" {print $5}' "$S/units_ds3.txt" | sort -u > "$S/gran_before.txt"
awk '$1=="unit" && $6=="1" {print $5}' "$S/units_after_ds3.txt" | sort -u > "$S/gran_after.txt"
comm -23 "$S/gran_before.txt" "$S/gran_after.txt" > "$S/jt_resolved_funcs.txt"
total=$(wc -l < "$S/jt_resolved_funcs.txt")
echo "functions granular before and resolved after: $total; sampling $N"
awk -v n="$N" -v t="$total" 'BEGIN{step=(t>n)?t/n:1} {if (NR-1 >= next_pick) {print; next_pick += step}}' "$S/jt_resolved_funcs.txt" | head -n "$N" > "$S/jt_sample.txt"
mkdir -p "$S/dt"
run_one() {
  local f=$1
  "$DT" --elf "$W/aot/ds3/.bbwork/eboot.elf" --boot "$W/aot/ds3/.bbwork/data/boot-linked.bin" \
        --prx-dir "$W/games/CUSA07439/sce_module" --func "$f" --inputs 6 --jobs 1 > "$S/dt/$f.log" 2>&1
  local ok skip mis
  ok=$(awk '/^  ok:/{print $2}' "$S/dt/$f.log"); skip=$(grep -E '^  skip' "$S/dt/$f.log" | awk '{s+=$2} END{print s+0}')
  mis=$(sed -n '/^mismatches:/,$p' "$S/dt/$f.log" | grep -c -v -E '^mismatches:|^\s*$')
  echo "$f ok=${ok:-0} skip=$skip mismatches=$mis"
}
export -f run_one; export DT W S
xargs -a "$S/jt_sample.txt" -P "$P" -I{} bash -c 'run_one {}' | tee "$S/jt_difftest_results.txt"
echo "== tally"
awk '{split($2,a,"="); split($3,b,"="); split($4,c,"="); ok+=a[2]; sk+=b[2]; mi+=c[2]; if (c[2]>0) bad++} END{printf "functions %d, ok runs %d, skipped runs %d, mismatch lines %d, functions with mismatches %d\n", NR, ok, sk, mi, bad+0}' "$S/jt_difftest_results.txt"
grep -h -A4 '^mismatches:' "$S"/dt/*.log | grep -v -E '^mismatches:|^--$|^\s*$' | head -20
