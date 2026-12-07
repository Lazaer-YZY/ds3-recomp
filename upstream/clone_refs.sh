#!/usr/bin/env bash
# Clone the reference repos (read-only use) and record the pinned commits in refs/PINS.txt.
set -uo pipefail
cd "$(dirname "$0")"
repos="ducvd89/Bloodborne-Android ducvd89/Bloodborne-android-rebuild-tool deadinside28/bloodborne_pc
shadps4-emu/shadPS4 bloodborne-native/bloodborne-recomp bloodborne-native/bbcpu bloodborne-native/bloodborne-runtime
droogie/bbhost shadps4-emu/ps4_cheats soulsmods/Paramdex"
: > PINS.txt
for r in $repos; do
  d=$(basename "$r")
  if [ -d "$d/.git" ]; then git -C "$d" fetch --quiet origin; else git clone --quiet --no-recurse-submodules "https://github.com/$r.git" "$d"; fi
  printf '%s\t%s\t%s\n' "$r" "$(git -C "$d" rev-parse HEAD)" "$(git -C "$d" log -1 --format=%cs)" >> PINS.txt
done
echo "done"; cat PINS.txt; du -sh . 2>/dev/null
