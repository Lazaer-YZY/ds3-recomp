#!/usr/bin/env bash
# The controller layouts against the app's PadBridge.java (bb-android 0540), in WSL. Usage: tests/pad/run.sh <bb-android tree with the patches>
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); tree=$(cd "$1" && pwd)
dep=~/ds3w/bb-android/.local-deps/android
[ -x "$dep/jdk/usr/lib/jvm/java-27-openjdk/bin/javac" ] && PATH="$dep/jdk/usr/lib/jvm/java-27-openjdk/bin:$PATH"
jar="$dep/sdk/platforms/android-35/android.jar"; out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
javac --release 8 -nowarn -classpath "$jar" -d "$out" "$tree/tools/android/frontend/src/com/lazaer/ds3/PadBridge.java" "$here/PadLayoutTest.java" 2>&1 | grep -v -i "warning" || true
java -classpath "$out:$jar" com.lazaer.ds3.PadLayoutTest
