#!/usr/bin/env bash
# Build a debuggable developer APK of the Bloodborne Android port (ducvd89/Bloodborne-Android @ 1600cc0)
# plus Turnip (main) from Mesa source, inside WSL2 Ubuntu 24.04, in the WSL filesystem (~/ds3w/bb-android).
# Re-runnable: every stage leaves a stamp in ~/ds3w/bb-stamps. Start it detached (run_detached.sh build_bb_android.sh).
# The edits made to the upstream tree are listed in docs/bb_android_build_patches.md.
set -euo pipefail
# The one-WSL-build rule (tools/wsl/build_lock.sh; BUILD_MIN is the deadline): ~/ds3w/.build.lock while this runs.
if [ -z "${BUILD_LOCK_HELD:-}" ]; then
  BUILD_LOCK_PID=$$ bash "$(dirname "$0")/build_lock.sh" take "$(basename "$0" .sh)" "${BUILD_MIN:-90}" || exit 3
  export BUILD_LOCK_HELD=1
  trap 'bash "$(dirname "$0")/build_lock.sh" release "$(basename "$0" .sh)"' EXIT
fi
PROJ=${PROJ:-"/mnt/c/Personal Project/DS3 Recomp"}
WORK=${WORK:-$HOME/ds3w}
PIN=1600cc0967871e61090c4b4f1bbf547c4c517ea4
SRC=$WORK/bb-android
ST=$WORK/bb-stamps
KEYS=$WORK/keys
mkdir -p "$WORK" "$ST" "$KEYS"
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
# 2 jobs while the recompiler build (build_rebuild_tool.log) has no exit line, else 6.
pick_jobs() {
  if grep -q -s '^exit ' "$WORK/run_build_rebuild_tool.log" "$WORK/build_rebuild_tool.log"; then echo 6; else echo 2; fi
}
stage() { # name, function
  local n=$1; shift
  if [ -f "$ST/$n" ]; then log "skip $n (done)"; return; fi
  export BB_JOBS; BB_JOBS=$(pick_jobs)
  log "stage $n (BB_JOBS=$BB_JOBS)"
  "$@"
  touch "$ST/$n"
}
dl() { # url dest : download to .part, move when complete
  [ -s "$2" ] && return 0
  curl -fsSL --retry 3 -o "$2.part" "$1" && mv "$2.part" "$2"
}

s_clone() {
  [ -d "$SRC/.git" ] || git clone -q "$PROJ/refs/Bloodborne-Android" "$SRC"
  git -C "$SRC" -c advice.detachedHead=false checkout -q $PIN
  cd "$SRC"
  git submodule update --init gpu/third_party/fsr-vulkan gpu/third_party/imgui third_party/LibAtrac9
}

s_patches() { # minimal documented edits (docs/bb_android_build_patches.md)
  cd "$SRC"
  sed -i 's/taskset -c 2-23 nice -n 19/nice -n 19/' tools/android/build_bionic.sh tools/android/build_bloodframe.sh \
    tools/android/build_prepare.sh tools/android/build_pkg_tool.sh tools/android/build_bionic_deps.sh tools/android/build_turnip_android.sh
  if grep -n 'taskset -c 2-23' tools/android/build_*.sh; then log "taskset left"; exit 1; fi
  grep -q 'android:debuggable' tools/android/frontend/AndroidManifest.xml ||
    sed -i 's/<application /<application android:debuggable="true" /' tools/android/frontend/AndroidManifest.xml
  grep -q 'android:debuggable="true"' tools/android/frontend/AndroidManifest.xml
}

s_sdk() {
  cd "$SRC"
  local sdk=$PWD/.local-deps/android/sdk
  mkdir -p "$sdk"
  local rb=$WORK/rebuild-tool/.local-deps/android/ndk/android-ndk-r29
  if [ -f "$rb/build/cmake/android.toolchain.cmake" ] && grep -q '29.0.14206865' "$rb/source.properties"; then
    log "reusing the rebuild tool's NDK r29"
    mkdir -p "$sdk/ndk"; ln -sfn "$rb" "$sdk/ndk/29.0.14206865"
  fi
  local tools=$PWD/.local-deps/android/cmdline-tools-dl
  mkdir -p "$tools"
  dl https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip "$tools/cmdline.zip"
  [ -x "$tools/x/cmdline-tools/bin/sdkmanager" ] || { rm -rf "$tools/x"; mkdir "$tools/x"; unzip -q "$tools/cmdline.zip" -d "$tools/x"; }
  yes | "$tools/x/cmdline-tools/bin/sdkmanager" --sdk_root="$sdk" --licenses >/dev/null 2>&1 || true
  local pk=("platforms;android-35" "build-tools;35.0.0")
  [ -f "$sdk/ndk/29.0.14206865/build/cmake/android.toolchain.cmake" ] || pk+=("ndk;29.0.14206865")
  "$tools/x/cmdline-tools/bin/sdkmanager" --sdk_root="$sdk" "${pk[@]}"
  [ -f "$sdk/ndk/29.0.14206865/build/cmake/android.toolchain.cmake" ]
  [ -x "$sdk/build-tools/35.0.0/apksigner" ]
}

s_headers() { # header-only prefix .local-deps/root/usr
  cd "$SRC"
  local p=$PWD/.local-deps/root/usr b=$PWD/.local-deps/hdr-build
  mkdir -p "$p/include" "$p/lib/cmake/Boost-1.92.0" "$p/lib/cmake/boost_headers-1.92.0" "$p/share/cmake/VulkanMemoryAllocator" "$b"
  # Boost 1.92 headers from boost.org (Ubuntu's 1.83 asio does not compile with the NDK's libc++: missing <exception>).
  if [ ! -f "$p/include/boost/version.hpp" ]; then
    rm -rf "$p/include/boost"
    dl https://archives.boost.io/release/1.92.0/source/boost_1_92_0.tar.bz2 "$b/boost_1_92_0.tar.bz2"
    tar -xjf "$b/boost_1_92_0.tar.bz2" -C "$p/include" --strip-components=1 boost_1_92_0/boost
    [ -f "$p/include/boost/version.hpp" ]
  fi
  cat > "$p/lib/cmake/boost_headers-1.92.0/boost_headers-config.cmake" <<'C'
if(NOT TARGET Boost::headers)
  get_filename_component(_bp "${CMAKE_CURRENT_LIST_DIR}/../../../include" ABSOLUTE)
  add_library(Boost::headers INTERFACE IMPORTED)
  set_target_properties(Boost::headers PROPERTIES INTERFACE_INCLUDE_DIRECTORIES "${_bp}")
endif()
set(boost_headers_FOUND TRUE)
C
  cat > "$p/lib/cmake/Boost-1.92.0/BoostConfig.cmake" <<'C'
include("${CMAKE_CURRENT_LIST_DIR}/../boost_headers-1.92.0/boost_headers-config.cmake")
set(Boost_FOUND TRUE)
set(Boost_VERSION_STRING 1.92.0)
C
  # VMA: the Ubuntu archive's header, with our own config (the packaged one points at the host's /usr/include)
  cp /usr/include/vk_mem_alloc.h "$p/include/"
  cat > "$p/share/cmake/VulkanMemoryAllocator/VulkanMemoryAllocatorConfig.cmake" <<'C'
if(NOT TARGET GPUOpen::VulkanMemoryAllocator)
  get_filename_component(_vp "${CMAKE_CURRENT_LIST_DIR}/../../../include" ABSOLUTE)
  add_library(GPUOpen::VulkanMemoryAllocator INTERFACE IMPORTED)
  set_target_properties(GPUOpen::VulkanMemoryAllocator PROPERTIES INTERFACE_INCLUDE_DIRECTORIES "${_vp}")
endif()
C
  # magic_enum and robin-map are not in the Ubuntu archive: the upstream release sources (header-only), installed with their own CMake.
  dl https://github.com/Neargye/magic_enum/archive/refs/tags/v0.9.7.tar.gz "$b/magic_enum.tar.gz"
  dl https://github.com/Tessil/robin-map/archive/refs/tags/v1.4.0.tar.gz "$b/robin-map.tar.gz"
  for pn in magic_enum robin-map; do
    rm -rf "$b/$pn-src" "$b/$pn-bld"; mkdir "$b/$pn-src"
    tar -xf "$b/$pn.tar.gz" -C "$b/$pn-src" --strip-components=1
    cmake -S "$b/$pn-src" -B "$b/$pn-bld" -G Ninja -DCMAKE_INSTALL_PREFIX="$p" -DCMAKE_INSTALL_LIBDIR=lib \
      -DMAGIC_ENUM_OPT_BUILD_EXAMPLES=OFF -DMAGIC_ENUM_OPT_BUILD_TESTS=OFF -DBUILD_TESTING=OFF >/dev/null
    cmake --install "$b/$pn-bld" >/dev/null
  done
  for pair in "magic_enum:magic_enumConfig.cmake" "tsl-robin-map:tsl-robin-mapConfig.cmake"; do
    pn=${pair%%:*}; pf=${pair##*:}
    if [ ! -f "$p/share/cmake/$pn/$pf" ]; then
      d=$(dirname "$(find "$p" -name "$pf" | head -1)")
      mkdir -p "$p/share/cmake"; cp -r "$d" "$p/share/cmake/$pn"
    fi
    [ -f "$p/share/cmake/$pn/$pf" ]
  done
}

s_pkgtool_src() {
  cd "$SRC"
  local d=$PWD/.local-deps/src/ps4-pkg-tools
  mkdir -p "$PWD/.local-deps/src"
  [ -d "$d/.git" ] || git clone -q https://github.com/xXJSONDeruloXx/ps4-pkg-tools.git "$d"
  git -C "$d" -c advice.detachedHead=false checkout -q 45baeda
  git -C "$d" submodule update --init --recursive
  [ -f "$d/externals/cryptopp/cryptlib.h" ]
  # The repo's patch (pkg-tool-patches) expects the zlib include as an absolute host path, which 45baeda does not have.
  sed -i 's|#include "zlib/zlib.h"|#include </usr/include/zlib.h>|' "$d/src/core/file_format/pkg.cpp"
}

s_deps()    { cd "$SRC"; tools/android/build_bionic_deps.sh; }
s_bionic()  { cd "$SRC"; BB_ARM64_HEADERS=$PWD/.local-deps/root/usr tools/android/build_bionic.sh; }

s_gamefiles() {
  cd "$SRC"
  mkdir -p out game/CUSA03173/sce_sys
  cp "$PROJ/out/eboot.elf" out/eboot.elf
  sha256sum out/eboot.elf | grep -q '^941f887a'
  cp "$PROJ/TS - Data/Bloodborne.Game.of.the.Year/sce_sys/icon0.dds" game/CUSA03173/sce_sys/icon0.dds
}

s_keystore() {
  [ -f "$KEYS/ks.p12" ] && return 0
  umask 077
  head -c 24 /dev/urandom | base64 | tr -d '/+=\n' > "$KEYS/pass.txt"; echo >> "$KEYS/pass.txt"
  keytool -genkeypair -keystore "$KEYS/ks.p12" -storetype PKCS12 -alias bloodborne -keyalg RSA -keysize 2048 \
    -validity 10000 -dname CN=dev -storepass:file "$KEYS/pass.txt" -keypass:file "$KEYS/pass.txt"
}

s_runtime() { cd "$SRC"; python3 tools/android/build_release_runtime.py; ls -la out/release; }

s_frontend() {
  cd "$SRC"
  # Unattended device runs: the main activity may show over the lock screen and turn the screen on (as alarm and
  # camera apps do). The phone stays locked; this only lets the game's surface come up while it is.
  grep -q 'android:showWhenLocked' tools/android/frontend/AndroidManifest.xml ||
    sed -i 's|<activity android:name="com.ducvd89.bloodborne.MainActivity" |<activity android:name="com.ducvd89.bloodborne.MainActivity" android:showWhenLocked="true" android:turnScreenOn="true" |' tools/android/frontend/AndroidManifest.xml
  grep -q 'android:showWhenLocked="true"' tools/android/frontend/AndroidManifest.xml
  BB_RUNTIME_ARCHIVE=$PWD/out/release/runtime.tar.gz BB_SKIP_DRIVERS=1 BB_SKIP_MAKO=1 BB_SKIP_RECOMP=1 \
    BB_KEYSTORE=$KEYS/ks.p12 BB_KEYSTORE_PASS_FILE=$KEYS/pass.txt bash tools/android/build_frontend.sh
}

s_turnip() {
  cd "$SRC"
  tools/android/build_turnip_android.sh main
  python3 tools/android/release_turnip_android.py main
}

s_copy() {
  cd "$SRC"
  local o=/mnt/c/ds3/out/bb-android
  mkdir -p "$o"
  cp out/thor/frontend/Bloodborne-Thor.apk "$o/"
  cp out/bionic/turnip-release/Turnip-android-main-*.zip "$o/"
  ls -la "$o"; sha256sum "$o"/*.apk "$o"/*.zip
}

log "bb-android build, pin $PIN"
stage clone s_clone
stage patches s_patches
stage sdk s_sdk
stage headers s_headers
stage pkgtool_src s_pkgtool_src
stage deps s_deps
stage bionic s_bionic
stage gamefiles s_gamefiles
stage keystore s_keystore
stage runtime s_runtime
stage frontend s_frontend
stage turnip s_turnip
stage copy s_copy
log "done"
