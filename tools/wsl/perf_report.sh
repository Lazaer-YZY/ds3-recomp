#!/usr/bin/env bash
# Text reports of a pulled simpleperf recording of the DS3 game process, made on the PC with the NDK's simpleperf and
# a symbol folder that mirrors the phone's paths (the runtime's libraries, the native game code, the GPU driver).
# Usage: perf_report.sh <profile folder (Windows path under /mnt/c)>
set -euo pipefail
P=$1
SP=$(ls -d ~/ds3w/bb-android/.local-deps/android/sdk/ndk/*/simpleperf/bin/linux/x86_64/simpleperf | tail -1)
SYM=$(mktemp -d)
APP=$SYM/data/user/0/com.lazaer.ds3/files
mkdir -p "$APP/bbport/bionic/bin" "$APP/bbport/bionic/lib" "$APP/bbport/aot" "$APP/drivers/turnip-v27.0.0-r3"
cp ~/ds3w/bb-android/out/bionic/bin/bb-probe "$APP/bbport/bionic/bin/"
cp ~/ds3w/bb-android/out/bionic/lib/*.so "$APP/bbport/bionic/lib/"
cp /mnt/c/ds3/out/bb-android/aot_ds3_tso_mono/libbbaot.so "$APP/bbport/aot/" 2>/dev/null || true
unzip -o -q ~/ds3w/bb-android/.local-deps/android/drivers/Turnip_v27.0.0-R3.zip libvulkan_freedreno.so -d "$APP/drivers/turnip-v27.0.0-r3/"
for data in perf perf_offcpu; do
  [ -f "$P/$data.data" ] || continue
  "$SP" report -i "$P/$data.data" --symfs "$SYM" --sort comm -n --percent-limit 0.5 > "$P/host_${data}_threads.txt" 2>"$P/host_${data}.err" || true
  "$SP" report -i "$P/$data.data" --symfs "$SYM" --sort comm,dso,symbol --percent-limit 0.3 > "$P/host_${data}_symbols.txt" 2>>"$P/host_${data}.err" || true
done
rm -rf "$SYM"
ls -la "$P"/host_*
