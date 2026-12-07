#!/usr/bin/env bash
# Import binding check of the Bloodborne-Android runtime on the host (x86-64, no GPU, no game code run):
# tools/bb_android/imports_check.c linked with src/runtime*.c of
#   - the base tree (tag ds3-base-0006, exported with git archive), and
#   - the working tree (patch 0101 and later: -DNEW_API),
# run over the linked boot images in ~/ds3w/imports-check/{bb,ds3}/boot-linked.bin (copies of the rebuild tool's
# .bbwork/data/boot-linked.bin). Checks that Bloodborne binds every import to the same function as before, and
# writes DS3's load report. Output: ~/ds3w/imports-check/{bb_old,bb_new,ds3_new}.txt and the diff.
# The game folders are ~/ds3w/games/CUSA03173 and CUSA07439 (eboot.bin, sce_sys/param.sfo). About a minute.
set -euo pipefail
PROJ=${PROJ:-"/mnt/c/Personal Project/DS3 Recomp"}
SRC=$HOME/ds3w/bb-android
W=$HOME/ds3w/imports-check
G=$HOME/ds3w/games
mkdir -p "$W"
rm -rf "$W/base-tree"; mkdir -p "$W/base-tree"
git -C "$SRC" archive ds3-base-0006 src gpu/bbgpu.h | tar -x -C "$W/base-tree"
# NIDs the GPU library registers (GnmDriver, VideoOut, event queues, AvPlayer: bbgpu_init, bbgpu_register_kernel).
lib=$SRC/gpu/shadps4/core/libraries
grep -ho 'LIB_FUNCTION("[^"]*"' "$lib/gnmdriver/gnmdriver.cpp" "$lib/videoout/video_out.cpp" "$lib/avplayer/avplayer.cpp" \
    "$lib/kernel/equeue.cpp" | sed 's/LIB_FUNCTION("//; s/"$//' | sort -u > "$W/gpu-nids.txt"
echo "GPU NIDs: $(wc -l < "$W/gpu-nids.txt")"
cflags=(-std=c11 -O1 -g -pthread -DBB_NO_SDL=1 -w -no-pie)
link=(-lm -Wl,--unresolved-symbols=ignore-all)
extra=()
[ -f "$SRC/src/runtime_zlib.c" ] && extra=(-lz)
gcc "${cflags[@]}" -I"$W/base-tree" -I"$W/base-tree/src" -I"$SRC" "$PROJ/tools/bb_android/imports_check.c" "$W/base-tree"/src/runtime*.c \
    "${link[@]}" -o "$W/check_old"
gcc "${cflags[@]}" -DNEW_API -I"$SRC" -I"$SRC/src" "$PROJ/tools/bb_android/imports_check.c" "$SRC"/src/runtime*.c \
    "${link[@]}" "${extra[@]}" -o "$W/check_new"
# Host function addresses as symbol names (each binary has its own addresses).
symbolize() { # binary output
    nm "$1" | awk '$2 ~ /^[tTbBdD]$/ {print $1, $3}' | sort > "$W/syms.tmp"
    awk 'NR==FNR {s[$1]=$2; next} /^IMPORT/ {a=$6; sub(/^0x/,"",a); a=sprintf("%016s",a); gsub(/ /,"0",a); n=(a in s)?s[a]:($6=="0"?"-":$6); print $2, $3, $4, $5, n}' \
        "$W/syms.tmp" "$2"
}
"$W/check_old" "$W/bb/boot-linked.bin" "$W/gpu-nids.txt" "$G/CUSA03173" > "$W/bb_old.raw"
"$W/check_new" "$W/bb/boot-linked.bin" "$W/gpu-nids.txt" "$G/CUSA03173" > "$W/bb_new.raw"
"$W/check_new" "$W/ds3/boot-linked.bin" "$W/gpu-nids.txt" "$G/CUSA07439" > "$W/ds3_new.raw"
symbolize "$W/check_old" "$W/bb_old.raw" > "$W/bb_old.txt"
symbolize "$W/check_new" "$W/bb_new.raw" > "$W/bb_new.txt"
symbolize "$W/check_new" "$W/ds3_new.raw" > "$W/ds3_new.txt"
echo "Bloodborne: $(wc -l < "$W/bb_old.txt") imports; host-bound before $(awk '/^IMPORT/ && $6!="0"' "$W/bb_old.raw" | wc -l), after $(awk '/^IMPORT/ && $6!="0"' "$W/bb_new.raw" | wc -l)"
if diff "$W/bb_old.txt" "$W/bb_new.txt" > "$W/bb.diff"; then echo "Bloodborne: every import binds as before"
else echo "Bloodborne: binding CHANGED:"; head -40 "$W/bb.diff"; fi
grep -v '^IMPORT' "$W/bb_new.raw" | head -8
echo "== DS3"
grep -v '^IMPORT' "$W/ds3_new.raw"
