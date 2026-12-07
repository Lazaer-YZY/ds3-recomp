#!/usr/bin/env bash
# Check the built Bloodborne dev APK: debuggable flag, package, embedded runtime, signature.
cd ~/ds3w/bb-android || exit 1
A=/mnt/c/ds3/out/bb-android/Bloodborne-Thor.apk
BT=.local-deps/android/sdk/build-tools/35.0.0
$BT/aapt dump badging "$A" | grep -E "^package|application-debuggable|^sdkVersion|^targetSdk"
unzip -l "$A" | grep -E "runtime.payload|runtime.sha256|libbbpresent|classes.dex"
$BT/apksigner verify --print-certs "$A" | head -3
unzip -l /mnt/c/ds3/out/bb-android/Turnip-android-main-*.zip
