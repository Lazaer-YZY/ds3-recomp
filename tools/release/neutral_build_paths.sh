#!/usr/bin/env bash
# A release APK without the build machine's user name in it (neutral_build_paths.py), aligned and signed with the release key as
# build_frontend.sh does. Run in WSL, for every APK we publish: bash neutral_build_paths.sh <in.apk> <out.apk>
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
in=$1; out=$2; KEYS=${KEYS:-$HOME/ds3w/keys}
bt=${BUILD_TOOLS:-$HOME/ds3w/bb-android/.local-deps/android/sdk/build-tools/35.0.0}
[ -x "$bt/zipalign" ] || { echo "no Android build tools: set BUILD_TOOLS"; exit 1; }
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
python3 -I "$here/neutral_build_paths.py" "$in" "$t/unsigned.apk" "$HOME"
"$bt/zipalign" -f 4 "$t/unsigned.apk" "$t/aligned.apk"
"$bt/apksigner" sign --ks "$KEYS/ks.p12" --ks-pass "file:$KEYS/pass.txt" --ks-key-alias "${BB_KEY_ALIAS:-bloodborne}" --v1-signer-name DS3 \
  --out "$t/signed.apk" "$t/aligned.apk"
"$bt/apksigner" verify "$t/signed.apk"
"$bt/zipalign" -c 4 "$t/signed.apk"
cp "$t/signed.apk" "$out"; sha256sum "$out"
