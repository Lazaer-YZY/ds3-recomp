#!/usr/bin/env bash
# DS3's standard AOT library: memory ordering level mono (DECISIONS.md 2026-11-25: no compiler reordering of the game's
# racy code, no run-time cost on the Thor) and the patch variants of data/ds3_patches (the scene-size patch).
# Output ~/ds3w/aot/ds3_tso_mono; copy it to out/bb-android/aot_ds3_tso_mono for the device scripts.
# Other levels: tools/wsl/lift_ds3_tso.sh <off|full|paranoid>. DS3_VARIANTS= (empty) builds without variants.
exec bash /mnt/c/ds3/tools/wsl/lift_ds3_tso.sh mono "$@"
