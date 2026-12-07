#!/usr/bin/env bash
# What is running in WSL for this project, and the tail of each log in ~/ds3w.
# Usage (from Windows): wsl -d Ubuntu-24.04 -- bash /mnt/c/ds3/tools/wsl/status.sh [lines]
n=${1:-4}
bash "$(dirname "$0")/build_lock.sh" status 2>/dev/null | head -2
echo "== processes"
ps -eo pid,etime,args | grep -E 'run_detached|build_rebuild|fetch-deps|fetch-ndk|curl|cmake|ninja|clang|bb-recomp|zstd|tar ' | grep -v -E 'grep|status.sh' | cut -c1-150 | head -12
for f in "$HOME"/ds3w/*.log; do
  [ -f "$f" ] || continue
  echo "== $(basename "$f") ($(stat -c %y "$f" | cut -c1-19))"
  tail -n "$n" "$f" | tr '\r' '\n' | tail -n "$n" | cut -c1-200
done
df -h "$HOME" | tail -1
