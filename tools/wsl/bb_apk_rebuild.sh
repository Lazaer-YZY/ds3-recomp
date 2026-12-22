#!/usr/bin/env bash
# Incremental rebuild of the debuggable Bloodborne-Android APK after runtime (src/), renderer (gpu/), launch script
# or app (tools/android/frontend) changes: the counterpart of bb_gpu_rebuild.sh for the whole app. The tree must
# have been built once by build_bb_android.sh (its stamps in ~/ds3w/bb-stamps: deps, bionic, keystore, runtime,
# frontend). Stages, each only as much as changed:
#   1. our patches (patches/bb-android/*.patch, in order; those listed in .ds3_patches_applied are skipped);
#   2. libbbcpu, libbbgpu and libbbnet20: incremental ninja (as build_bionic.sh);
#   3. bb-probe: build_bionic.sh's compile line (all of src/, about a minute); bb-prepare only when
#      tools/android/prepare/ is newer than it;
#   4. out/bionic/lib refreshed, the runtime archive (build_release_runtime.py: strips, compiles the patch parts);
#      then the launcher icon from our own art, tools/branding/ds3_icon.png (ds3_icon.py; DS3_ICON=<png> overrides);
#   5. the APK (build_frontend.sh, with build_bb_android.sh's s_frontend settings), copied with its SHA-256 to
#      /mnt/c/ds3/out/bb-android/, and checked: the runtime archive inside it holds the bb-probe and libbbgpu.so
#      just built.
# STOP_AFTER=gpu|probe|runtime (or that word as the first argument) ends after that stage (a compile check).
# BB_BUILD_CLASS=lto (bb-android 0400 must be in the tree): libbbgpu/libbbnet20 from the renderer build class
# directory out/bionic/gpu-lto (ThinLTO, no frame pointers), configured and built in full by build_bionic.sh
# (BB_GPU_ONLY=1) the first time (30-60 minutes); the default directory out/bionic/gpu is left alone.
# Start it detached (arguments after the script's name are passed on):
#   Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','bb_apk_rebuild.sh'
# Expected: 2-25 minutes (a header the renderer includes everywhere rebuilds most of libbbgpu).
set -euo pipefail
# The one-WSL-build rule (tools/wsl/build_lock.sh; BUILD_MIN is the deadline): ~/ds3w/.build.lock while this runs.
if [ -z "${BUILD_LOCK_HELD:-}" ]; then
  BUILD_LOCK_PID=$$ bash "$(dirname "$0")/build_lock.sh" take "$(basename "$0" .sh)" "${BUILD_MIN:-90}" || exit 3
  export BUILD_LOCK_HELD=1
  trap 'bash "$(dirname "$0")/build_lock.sh" release "$(basename "$0" .sh)"' EXIT
fi
PROJ=${PROJ:-"/mnt/c/Personal Project/DS3 Recomp"}
WORK=$HOME/ds3w
SRC=$WORK/bb-android
KEYS=$WORK/keys
OUT=/mnt/c/ds3/out/bb-android
STOP_AFTER=${1:-${STOP_AFTER:-}}
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
for s in deps bionic keystore runtime frontend; do
  [ -f "$WORK/bb-stamps/$s" ] || { log "stage $s of build_bb_android.sh has not run: build the tree first"; exit 1; }
done
cd "$SRC"
J=${BB_JOBS:-$(( $(nproc) > 2 ? $(nproc) - 2 : 1 ))}

# 1. Patches, as bb_gpu_rebuild.sh applies them.
touch .ds3_patches_applied
for p in "$PROJ"/patches/bb-android/*.patch; do
  [ -f "$p" ] || continue
  n=$(basename "$p")
  if grep -qx "$n" .ds3_patches_applied; then continue; fi
  git apply "$p" || { log "FAILED to apply $n"; exit 1; }
  echo "$n" >> .ds3_patches_applied
  log "applied: $n"
done

# 2. Libraries.
ndk=$SRC/.local-deps/android/sdk/ndk/29.0.14206865
llvm=$ndk/toolchains/llvm/prebuilt/linux-x86_64
out=out/bionic
gdir=$out/gpu
case ${BB_BUILD_CLASS:-} in
  '') ;;
  lto)
    gdir=$out/gpu-lto
    grep -q BB_BUILD_CLASS tools/android/build_bionic.sh || { log "BB_BUILD_CLASS=lto needs bb-android 0400 in the tree"; exit 1; }
    if [ ! -f "$gdir/build.ninja" ]; then
      log "configure and build $gdir (class lto, full build)"
      BB_JOBS=$J BB_BUILD_CLASS=lto BB_GPU_ONLY=1 bash tools/android/build_bionic.sh || exit 1
    fi ;;
  *) log "unknown BB_BUILD_CLASS=$BB_BUILD_CLASS"; exit 1 ;;
esac
log "ninja bbcpu, bbgpu, bbnet20 (-j $J, $gdir)"
t0=$SECONDS
nice -n 10 ninja -C "$out/cpu" -j "$J" bbcpu > "$WORK/bbcpu-incr.log" 2>&1 || { grep -E "error|FAILED" "$WORK/bbcpu-incr.log" | head -40; exit 1; }
nice -n 10 ninja -C "$gdir" -j "$J" bbgpu bbnet20 > "$WORK/bbgpu-incr.log" 2>&1 || { grep -v '^\[' "$WORK/bbgpu-incr.log" | tail -40; exit 1; }
log "libraries built in $((SECONDS - t0)) s"
[ "$STOP_AFTER" = gpu ] && { log "STOP_AFTER=gpu"; exit 0; }

# 3. bb-probe (build_bionic.sh: the same command), bb-prepare when its sources changed.
cc=("$llvm/bin/aarch64-linux-android30-clang" -fuse-ld=lld)
prefix=$SRC/.local-deps/android/bionic-prefix
links=(-L"$out/lib" -lbbgpu -lbbcpu -Wl,-rpath,'$ORIGIN/../lib' -rdynamic -pie)
zlib=()
grep -q 'libz.a' tools/android/build_bionic.sh && zlib=("$llvm/sysroot/usr/lib/aarch64-linux-android/libz.a" -Wl,--exclude-libs,libz.a)
cp -f "$out/cpu/libbbcpu.so" "$gdir/libbbgpu.so" "$gdir/libbbnet20.so" "$out/lib/"
log "bb-probe"
"${cc[@]}" -std=c11 -O2 -g -Wall -Wextra -Werror -pthread -I"$prefix/include" -I. -Isrc \
    src/probe.c src/runtime*.c src/vulkan_smoke.c "$out/libatrac9.a" -lm "${zlib[@]}" "${links[@]}" \
    -o "$out/bin/bb-probe"
# Every strong undefined symbol of libbbgpu.so / libbbcpu.so must be provided (the API 30 system stubs, our libs,
# bb-probe): a missing one only shows on the phone as "CANNOT LINK EXECUTABLE" (0223, fixed by 0223b).
python3 "$PROJ/tools/wsl/check_undefined.py" "$llvm/bin/llvm-nm" "$llvm/sysroot/usr/lib/aarch64-linux-android/30" \
    "$out/lib" "$out/bin/bb-probe" || { log "undefined symbols: the APK would not start"; exit 1; }
if [ -n "$(find tools/android/prepare -newer "$out/bin/bb-prepare" -type f | head -1)" ]; then
  log "bb-prepare (its sources changed)"
  BB_JOBS=$J tools/android/build_prepare.sh android
fi
[ "$STOP_AFTER" = probe ] && { log "STOP_AFTER=probe"; exit 0; }

# 4. The runtime archive.
log "runtime archive"
python3 tools/android/build_release_runtime.py | tail -1
[ "$STOP_AFTER" = runtime ] && { log "STOP_AFTER=runtime"; exit 0; }

# 4b. The app's icon (bb-android patch 0113): $DS3_ICON, by default tools/branding/ds3_icon.png, which we drew
#     (tools/branding/make_ds3_icon.py): no game or fan art in an APK (public issue #24). ds3_icon.py scales it into the
#     tree's launcher icon resources (every mipmap density and an adaptive icon; generated, so listed in the tree's
#     .git/info/exclude). bb-android 0538 takes the same file for res/drawable/icon.png. A missing file stops the build.
ICON=${DS3_ICON:-$PROJ/tools/branding/ds3_icon.png}
[ -f "$ICON" ] || { log "no icon $ICON"; exit 1; }
res=tools/android/frontend/res
mkdir -p .git/info
for pattern in "/$res/mipmap-*dpi/" "/$res/mipmap-anydpi-v26/" "/$res/values/ds3_icon.xml"; do
  grep -qxF "$pattern" .git/info/exclude 2>/dev/null || echo "$pattern" >> .git/info/exclude
done
python3 -I "$PROJ/tools/wsl/ds3_icon.py" "$ICON" "$res"

# 5. The APK (build_bb_android.sh s_frontend), copied and checked.
log "APK"
# DS3_RECOMP_TARBALL=<file> (bb-android 0456): the APK carries that Rebuild Tool package (tools/wsl/make_ds3_recomp_package.sh) and builds
# the native code on the phone; without it the APK has no tool (BB_SKIP_RECOMP=1, as in every play build before 1207b).
recomp_env=(BB_SKIP_RECOMP=1)
if [ -n "${DS3_RECOMP_TARBALL:-}" ]; then
  [ -f "$DS3_RECOMP_TARBALL" ] || { log "no $DS3_RECOMP_TARBALL"; exit 1; }
  recomp_env=(BB_RECOMP_ANDROID_TARBALL="$DS3_RECOMP_TARBALL" BB_RECOMP_ANDROID_SHA256="$(sha256sum "$DS3_RECOMP_TARBALL" | cut -d' ' -f1)")
  rm -rf .local-deps/android/recomp/android   # unpacked again from this package
  log "Rebuild Tool package: $DS3_RECOMP_TARBALL"
fi
env "${recomp_env[@]}" BB_RUNTIME_ARCHIVE=$PWD/out/release/runtime.tar.gz BB_SKIP_MAKO=1 DS3_APP_ICON="$ICON" \
  BB_KEYSTORE=$KEYS/ks.p12 BB_KEYSTORE_PASS_FILE=$KEYS/pass.txt bash tools/android/build_frontend.sh > "$WORK/bb-frontend.log" 2>&1 \
  || { tail -30 "$WORK/bb-frontend.log"; exit 1; }
mkdir -p "$OUT"
# bb-android 0280: the APK is DS3.apk (app ID com.lazaer.ds3); builds of the tree before 0280 still make Bloodborne-Thor.apk.
apk_name=DS3.apk; [ -f out/thor/frontend/$apk_name ] || apk_name=Bloodborne-Thor.apk
cp out/thor/frontend/$apk_name "$OUT/"
apk=$OUT/$apk_name
sha256sum "$apk" | tee "$OUT/$apk_name.sha256"
check=$WORK/apk-check
rm -rf "$check"; mkdir -p "$check"
unzip -q -o "$apk" assets/runtime.payload -d "$check"
tar -xzf "$check/assets/runtime.payload" -C "$check" bbport/bionic/bin/bb-probe bbport/bionic/lib/libbbgpu.so bbport/run-bionic.sh
strip=$llvm/bin/llvm-strip
"$strip" --strip-debug -o "$check/bb-probe.built" "$out/bin/bb-probe"
"$strip" --strip-debug -o "$check/libbbgpu.built" "$out/lib/libbbgpu.so"
ok=1
cmp -s "$check/bb-probe.built" "$check/bbport/bionic/bin/bb-probe" || { log "the APK's bb-probe is not the one just built"; ok=0; }
cmp -s "$check/libbbgpu.built" "$check/bbport/bionic/lib/libbbgpu.so" || { log "the APK's libbbgpu.so is not the one just built"; ok=0; }
cmp -s tools/android/run-bionic.sh "$check/bbport/run-bionic.sh" || { log "the APK's run-bionic.sh is not the tree's"; ok=0; }
# A stack without 0538 still packs the inherited Bloodborne art: fine for our own tests, never for a release.
python3 -I "$PROJ/tools/release/check_apk_icons.py" "$apk" "$ICON" || log "WARNING: the APK's icons are not all ours: do not publish it (bb-android 0538)"
[ "$ok" = 1 ] && log "APK checked: bb-probe, libbbgpu.so and run-bionic.sh are the ones just built"
ls -la "$apk"
[ "$ok" = 1 ]
