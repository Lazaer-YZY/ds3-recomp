#!/usr/bin/env bash
# The DS3 Rebuild Tool package for the APK (bb-android 0456): the Android package that build_rebuild_tool_android.sh made from our
# recompiler tree (~/ds3w/rebuild-tool/out/android: libbbrecomp.so, bundle/, licenses/, VERSION), with
#   variants/  DS3's catalog instead of Bloodborne's: data/ds3_patches + data/ds3_patches_pending/hooks-ds3-fe.txt (the Thor's play
#              library aot_ds3_o2_pgo_fe_guard, catalog e727f6061397cd44) + ds3-aspect.txt (Fill screen: the S10's play library has it;
#              without it a wider-than-16:9 phone such as the S25 stays 16:9; 2026-12-07) = catalog 359c5ddab7be88da, and its CATALOG_HASH;
#   ds3/       the PC build's other inputs (AotBuild.ds3Args/ds3Env): extra_entries.txt (data/ds3_extra_entries.txt), dispatch_guards.tsv
#              (data/dispatch_guards_v1.tsv), profile.profdata (out/pgo/q233t.profdata). Addresses, hashes and counts only: no game bytes;
#   VERSION    plus a "ds3 ..." line naming them (RecompAssets re-copies the files when VERSION changes).
# Output: /mnt/c/ds3/out/recomp-android/ds3-recomp-android-aarch64.tar.xz (+ .sha256), the BB_RECOMP_ANDROID_TARBALL of an APK build.
# Usage (WSL): bash make_ds3_recomp_package.sh   Env: PROF (profile), GUARDS (guard list), CATALOG_EXPECT (default 359c5ddab7be88da; "any" skips the check).
set -euo pipefail
T=$HOME/ds3w/rebuild-tool/out/recomp-linux/bb-recomp
SRC=$HOME/ds3w/rebuild-tool/out/android
D=/mnt/c/ds3/data
PROF=${PROF:-/mnt/c/ds3/out/pgo/q233t.profdata}
GUARDS=${GUARDS:-$D/dispatch_guards_v1.tsv}
EE=$D/ds3_extra_entries.txt
OUT=/mnt/c/ds3/out/recomp-android
[ -x "$SRC/libbbrecomp.so" ] || { echo "no $SRC/libbbrecomp.so: run build_rebuild_tool_android.sh first" >&2; exit 1; }
for f in "$PROF" "$GUARDS" "$EE"; do [ -s "$f" ] || { echo "missing $f" >&2; exit 1; }; done
st=$(mktemp -d); trap 'rm -rf "$st"' EXIT
pkg=$st/android
cp -a "$SRC" "$pkg"
rm -rf "$pkg/variants" "$pkg/manifest"; mkdir -p "$pkg/variants" "$pkg/ds3"
cp "$D"/ds3_patches/*.txt "$pkg/variants/"
cp "$D/ds3_patches_pending/hooks-ds3-fe.txt" "$D/ds3_patches_pending/ds3-aspect.txt" "$pkg/variants/"
cat=$("$T" --print-catalog-hash --variants "$pkg/variants" | tr -d '\r\n')
expect=${CATALOG_EXPECT:-359c5ddab7be88da}
[ "$expect" = any ] || [ "$cat" = "$expect" ] || { echo "catalog hash $cat, expected $expect (fe + aspect)" >&2; exit 1; }
echo "$cat" > "$pkg/variants/CATALOG_HASH"
cp "$EE" "$pkg/ds3/extra_entries.txt"
cp "$GUARDS" "$pkg/ds3/dispatch_guards.tsv"
cp "$PROF" "$pkg/ds3/profile.profdata"
printf 'ds3 catalog %s profile %s guards %s entries %s\n' "$cat" "$(sha256sum "$PROF" | cut -c1-12)" "$(sha256sum "$GUARDS" | cut -c1-12)" \
  "$(sha256sum "$EE" | cut -c1-12)" >> "$pkg/VERSION"
mkdir -p "$OUT"
tar -C "$st" -cJf "$OUT/ds3-recomp-android-aarch64.tar.xz" android
(cd "$OUT" && sha256sum ds3-recomp-android-aarch64.tar.xz | tee ds3-recomp-android-aarch64.tar.xz.sha256)
cat "$pkg/VERSION"
ls -la "$pkg" "$pkg/ds3"
