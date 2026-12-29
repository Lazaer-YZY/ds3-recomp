# Building

This repository holds the complete set of changes as patch series against pinned upstream commits, plus the build scripts the project uses. It is a developer's setup, not yet a one-command build: the scripts assume the paths of the original build machine. A cleaner build guide will follow.

## What is where

| Path | What |
|---|---|
| `upstream/PINS.txt`, `upstream/clone_refs.sh` | The upstream repositories and the exact commits the patches apply to. |
| `patches/bb-android/` | The app, runtime and renderer changes, applied in file-name order to Bloodborne-Android at its pin. |
| `patches/rebuild-tool/` | The recompiler changes, applied in order to Bloodborne-android-rebuild-tool at its pin. |
| `data/` | DS3 inputs to the recompiler: extra function entries, the hot-code order, and the variant catalogs (small byte patches such as the render-resolution site, with no game code). |
| `tools/wsl/` | Build scripts, run in WSL2 Ubuntu 24.04. |

## Outline

1. On a Linux or WSL2 (Ubuntu 24.04) machine with the Android NDK and SDK, clone the upstream repositories at their pins (`upstream/clone_refs.sh`).
2. `tools/wsl/build_bb_android.sh` builds the base app and Turnip. `tools/wsl/bb_apk_rebuild.sh` applies the `patches/bb-android` series and builds the APK.
3. `tools/wsl/build_rebuild_tool_android.sh` builds the recompiler for Android, and `tools/wsl/make_ds3_recomp_package.sh` packs it with `data/` into the APK. With that, the app builds the game's native code on the phone from the player's own dump.
4. `tools/wsl/build_test_1229f.sh` is the script for the latest release build (v0.5.3) and shows the complete sequence; `tools/release/neutral_build_paths.sh` then takes the build machine's user name out of the APK and signs it. Game 1.15 (the 01.03 update) comes from `data/builds/cusa07439-0103/` (its address map, moved catalogs and guard list: offsets and hashes only, made by `tools/sig/`); its moved PGO profile is not in this repository (`make_ds3_recomp_package.sh` takes it from `out/pgo/` when present, else that build has none).
5. The release APK also carries shader recipes for the AYN Thor and the Galaxy S10 (`RECIPES`, patches 0500, 0501 and 0505): pipeline keys and masked shader inputs recorded from the game on those phones, with no shader code. It is made from the game's files, so it is not in this repository. Build with `RECIPES=` (empty) to leave it out; the app then compiles shaders as they are first needed, as before.

The scripts expect the project at `/mnt/c/Personal Project/DS3 Recomp` (also reachable as `/mnt/c/ds3`) and a work tree in `~/ds3w`. Override `PROJ`, `WORK` or `WT` where a script offers it, or edit the paths.

Never commit game files, recompiled output, translated shaders or caches.
