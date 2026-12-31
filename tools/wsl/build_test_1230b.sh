#!/usr/bin/env bash
# The test APK ds3_apk_test_1230b.apk (2026-12-30) = 1229f (release v0.5.3) + 0556 (public issue #40): a recorder for the page of common
# shaders before the display buffer (DS3_PAGE_GUARD, on by default); (1230a had a first version of 0556, never run); diagnostics only, the picture is 1229f's.
#   MSYS_NO_PATHCONV=1 wsl.exe -d Ubuntu-24.04 -- bash "/mnt/c/Personal Project/DS3 Recomp/tools/wsl/run_detached.sh" build_test_1230b.sh &
# 1229f = 1229e + 0555.
# 1229e's notes follow.
# The release candidate ds3_apk_test_1229e.apk (2026-12-29) = 1229d + 0549 + 0553 + 0554. 0549: the lighting row's known values and writer, which
# 0554 uses (its own test switch DS3_Q_LIGHTING_RAW does nothing unless set). 0553: the Menu's signature and a plain web link. 0554: Shadows Off and
# the Torch and lamp shadows switch. To publish: tools/release/neutral_build_paths.sh first (its output is the file to publish).
#   MSYS_NO_PATHCONV=1 wsl.exe -d Ubuntu-24.04 -- bash "/mnt/c/Personal Project/DS3 Recomp/tools/wsl/run_detached.sh" build_test_1229e.sh &
# 1229d's notes follow.
# The release candidate ds3_apk_test_1229d.apk (2026-12-29) = test 1228a (release v0.5.2) + 0546 + 0548 + 0552. 0552: the performance presets'
# shadows are Middle on Medium and High and Low on Low (the owner, 2026-12-29 and 2026-11-29); app code only. 0546 + 0548: the five CPU cuts,
# on by Auto on an Adreno 7xx only. This file is build_test_1229a.sh with 0552 in place of 0549 (a test switch: none is in this build); on
# exit DS3.apk becomes a copy of ds3_apk_test_1227t.apk again. To publish: tools/release/neutral_build_paths.sh first (its output is the file).
# Start, from Git Bash:
#   MSYS_NO_PATHCONV=1 wsl.exe -d Ubuntu-24.04 -- bash "/mnt/c/Personal Project/DS3 Recomp/tools/wsl/run_detached.sh" build_test_1229d.sh &
# 1229a's notes follow (0549 is not in this build).
# The candidate test APK ds3_apk_test_1229a.apk (2026-12-29) = test 1228a (release v0.5.2) + 0546 + 0548 + 0549. 0546: five CPU cuts, each with
# its switch; it applies as it is without 0543 and 0545. 0548: they are on by Auto on an Adreno 7xx only and off when unset (0546 alone:
# on when unset, on every GPU). 0549: DS3_Q_LIGHTING_RAW, a test switch for the lighting level's 8 bytes, unset by default. Without 0543
# and 0545. This file is build_test_1228a.sh with the three added; on exit DS3.apk becomes a copy of ds3_apk_test_1227t.apk again.
# Not run on a phone yet. To publish: tools/release/neutral_build_paths.sh first (its output is the file to publish).
# Start: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','build_test_1229a.sh'
# 1228a's notes follow.
# The release candidate ds3_apk_test_1228a.apk (2026-12-28) = test 1227r (release v0.5.1) + 0547 only: DS3_COPY_DEST_IMAGE=1 and
# DS3_CLUSTER_CULL_MORE=1 are the Auto default on an Adreno 8xx too (run-bionic.sh; the native code is 1227r's). Without 0543, 0545 and
# 0546. This file is build_test_1227r.sh with 0547 added; on exit DS3.apk becomes a copy of ds3_apk_test_1227t.apk again.
# To publish: tools/release/neutral_build_paths.sh first (its output is the file to publish).
# Start: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','build_test_1228a.sh'
# 1227r's notes follow.
# The test APK ds3_apk_test_1227r.apk (2026-12-27) = play 1224a + 0544 only (public issue #37): no image reference is kept over an insert
# into the image list, which moves when it grows past its room (2048 before, 8192 now); the image count in the log. Without 0543. This
# file is build_play_1224a.sh with 0544 added (made from build_test_1227q.sh). For the player of #37 after a run on one of our phones.
# Start: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','build_test_1227r.sh'
# 1224a's notes follow.
# The test APK ds3_apk_play_1224a.apk (2026-12-24) = 1222c (release v0.5) + 0542 only (public issue #34): a second finger on the same
# on-screen stick is ignored instead of crashing the app. App code only; the native code is 1222c's. 1222c's notes follow.
# The play and release candidate ds3_apk_play_1222c.apk (2026-12-22) = 1222b + 0541 (public issue #29): a driver's framebuffer limit of 65536
# (PanVK, newer Mali) no longer becomes a 0x0 render area; any zero area left is logged. Adreno renders as before. 1222b's notes follow.
# The play candidate ds3_apk_play_1222b.apk (2026-12-22) = 1222a + 0540 (public issue #18): a controller's buttons by Android's
# key layout instead of the Thor's scancodes (tests/pad/run.sh runs on the patched tree; a failure fails the build). 1222a's notes follow.
# The play candidate ds3_apk_play_1222a.apk (2026-12-22) = play 1212a + 0538 (public issue #24): the APK's icons are our own
# drawing (tools/branding/ds3_icon.png) instead of the Bloodborne dump's icon and a fan-made launcher icon. Nothing else changes.
# tools/release/check_apk_icons.py fails the build when any picture in the APK is not ours.
# This file is build_play_1212a.sh with 0538 added; 1212a's notes follow.
# The play candidate ds3_apk_play_1212a.apk (2026-12-12) = play 1211k (v0.4) + 0527: an Adreno 8xx's performance preset Auto is
# Medium, not High (the owner, 2026-12-12: "Yes, Auto = Medium"). The S25 night of 12-11 (s25pw_1211e): the 8 Elite's GPU cap falls
# to 525-700 MHz within a minute of play; High held 34.3 FPS walking at a 40 cap, Medium 39.8 at about half the watts. Run-bionic.sh
# and the Menu's Device.presetAuto change together; class_defaults_test.sh expects medium for its two 8xx cases once 0527 is in.
# 0528 (the owner, 2026-12-12): the Menu's Anti-aliasing row greyed while GSR 2 upscales (the game's antialiasing is off
# then anyway), and Fill screen on by default (ds3_fill_screen missing = on; 0 turns it off). 0529 (the owner): DS2's
# drag-to-look on the on-screen controller (a drag on the right side away from the buttons turns the camera; the Menu's
# Controls: "Drag to look", off by default as in DS2, and "Drag speed").
# This file is build_play_1211k.sh with 0527, 0528 and 0529 added; 1211k's notes follow.
# The release candidate ds3_apk_play_1211k.apk (2026-12-11, v0.4) = 1211j with the recomp package's VERSION naming each build's PGO
# profile (make_ds3_recomp_package.sh), so an update that adds only the profile re-copies the package (q464t: the Thor kept 1211i's copy
# and its own 1.15 build had no PGO). Code identical to 1211j. 1211j's notes follow.
# The play and release candidate ds3_apk_play_1211k.apk (2026-12-11, v0.4) = play 1211i + 0526 (0360's weak load anchor on the Low and
# Standard memory profiles: no false loads in play from staging frames; public #12) and a recomp package whose 1.03 build carries the
# moved PGO profile (make_ds3_recomp_package.sh: out/pgo/q233t_0103.profdata), so a phone's own 1.15 build is PGO-built too.
# This file is build_play_1211i.sh with 0526 added; 1211i's notes follow.
# The play candidate ds3_apk_play_1211k.apk (2026-12-11) = 0511c + 0520 (the unsupported-build warning) + 0521 (the runtime's
# patches through a build's map) + 0522 (the app: the 01.03 update, game 1.15, by its map) + 0523 (a game-folder library not judged
# against a stale image). On the Thor with 1.15 it pairs with aot_ds3_0103_pgo (tools/wsl/aot_0103_pgo.sh). 0511c's notes follow.
# Test APK ds3_apk_play_1211k.apk (2026-12-11) = 0511 with both recipes recorded with Particles Half: thor_q445t (q444t + q445t) and s10_q453s (q451s + q453s). 0511: 0510c + 0511 (the Menu's Particles row). 0510c: play 1211h + 0509d (the buffer told by the composite's sampled image) + 0510b (BB_RO_MERGE=1, off unless set: no barrier between two
# reads in the same read-only layout: the 640x360 effects pass's per-draw restarts). 0509's notes: play 1211h + 0509 (BB_SCALEBUF_ALPHA=1, off unless set: draws into the game's
# half-size effects buffer blend alpha as its coverage, for DS3_SFX_BLENDBUF=1 without the black smoke of q413t/q417t).
# This file is build_play_1211h.sh with 0509 added; 1211h's notes follow. The play candidate 1211h (2026-12-11) = play 1211g + 0508 (0506's pacer floor and 0507's spare
# budget on the High memory profile only: the S10 keeps the old pacer and the 64 MiB budget, q434s).
# 1211g's notes follow (this file is build_play_1211g.sh with 0508 added).
# The play candidate ds3_apk_play_1211g.apk (2026-12-11) = play 1211f + 0507 (the staging throttle's load budget is
# 256 MiB a frame while MemAvailable is at least the pacer floor plus that; else 64: q433t's last route stall).
# 1211f's notes follow (this file is build_play_1211f.sh with 0507 added).
# The play candidate ds3_apk_play_1211f.apk (2026-12-11) = play 1211e + 0506 (the load pacer sleeps only while
# MemAvailable is under BB_LOAD_PACE_FLOOR_MB=1536 plus its debt: the Thor's Firelink route stalls of q430t).
# 1211e's notes follow (this file is build_play_1211e.sh with 0506 added).
# The play candidate ds3_apk_play_1211e.apk (2026-12-11) = play 1211d + 0505 (A1 nearest-recipe fallback: a GPU with no
# exact recipe translates the nearest one with its own profile; DS3_RECIPE_NEAREST=0 off). RECIPES (space-separated
# folders, default the Thor's thor_q419t) adds the S10's recipe once recorded (tools/device/queues/s10_recipe.sh).
# 1211d's notes follow (this file is build_play_1211d.sh with 0505 added).
# 1211d: ds3_apk_play_1211d.apk (2026-12-11), the public release v0.3 = play 1211c + 0375 (pipeline pre-build) +
# 0500 (A1 shader recipe: import, translate and pre-build) + 0501 (the recipe in the runtime archive, DS3_RECIPES): the owner,
# 2026-12-11: "Include shader pre-build". A device whose GPU profile matches a bundled recipe (here the Thor's, thor_q419t)
# translates and pre-builds the recipe's shaders on the first start (q421t: in-play compiles 404+177 -> 11+8); others run as
# 1211c. The 0375/0500/0501 parts are build_0501.sh's (stack 1210c + 0375 + 0500 + 0501); no file overlaps 0496-0504.
# 1211c's notes follow.
# 1211c: ds3_apk_play_1211c.apk (2026-12-11) = play 1211b + 0504 (the SD card's install folder is DS3/ at the top of
# the card when the app can write there, else the app's own folder: q424t, Thor Android 13 lets this app write anywhere on a
# public card). Java only. 1211b's notes follow.
# 1211b: ds3_apk_play_1211b.apk (2026-12-11) = play 1211a + 0498 (Bloom and glow back on through the game's ForceLevel 0:
# q422t found 0497 walking the balancer down from level 19 with AA, SSAO, DOF and motion blur off ~25 s). 1211a = play 1210d + 0502 (the game on an SD card: a game in DS3/ or the app's
# own folder on any volume is found without the picker, the PKG install offers the SD card (the app's folder there, the
# only place on a card Android lets it write) and catches a folder it can't write, hasFragileUserData). Java and manifest
# only: the runtime, bb-probe and the libraries are 1210d's. 1210d's notes follow.
# 1210d: ds3_apk_play_1210d.apk (2026-12-11) = play 1210c + 0496 (the game's GPU balancer and blend buffer: measurement
# switches in bb-probe, off unless set; the poller 0497 uses) + 0497 (the Menu's Bloom and glow row, Off in the Low and Medium
# presets: the owner, 2026-12-11). 1210c was: play 1210b + 0495 (the frame-rate unlock Auto on above a 30 limit: a 40 cap
# ran at 30 on Adreno 8xx; refresh_match=1|2, off by default, for display-mode power tests). 1210b was: play 1210a + 0491 (the quit confirmation reads the pad as the Menu: issue #1) + 0490 (Menu and MainActivity's windows drawn by the CPU, not
# hardware-accelerated, when ctrl_ui_software is on: the Thor's Menu garbling, DECISIONS 2026-12-10). 1210a was: the test APK 0485's stack (1209b + 0482 + 0483 cloth rate and Menu row + 0484 FPS
# counter off on new installs + 0485 BB_CULL_STAGE_A, off by default) with the recomp package's catalog fe + aspect + cloth
# (f00297dedaabdb0a, make_ds3_recomp_package.sh, remade here under the build lock), the same catalog as the play library
# aot_ds3_o2_pgo_play_guard (tools/wsl/aot_play_1210.sh). Equal catalogs = no "Native code update available" offer, and a phone build
# keeps the cloth hook. Checks: build_0485.sh's, plus the APK's CATALOG_HASH = the play library's catalog_hash.
# Output: /mnt/c/ds3/out/bb-android/ds3_apk_play_1211k.apk (+ .sha256) and ~/ds3w/build_play_1211k_report.txt.
# Start: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','build_play_1211k.sh'
WT=${WT:-"/mnt/c/Personal Project/DS3 Recomp"}
set -uo pipefail
export DS3_LANE=${DS3_LANE:-thor-gpu}
SRC=$HOME/ds3w/bb-android
OUT=/mnt/c/ds3/out/bb-android
REPORT=$HOME/ds3w/build_test_1230b_report.txt
LOCK="$WT/tools/wsl/build_lock.sh"
P401="$WT/patches/bb-android/0401-ds3-cap-lean.patch"
P402="$WT/patches/bb-android/0402-bb-safe-caller-of-caller.patch"
P404="$WT/patches/bb-android/0404-ds3-cap-lean-np-set.patch"
P405="$WT/patches/bb-android/0405-bb-dispatch-cache.patch"
P406="$WT/patches/bb-android/0406-bb-guest-stack-sampler.patch"
P407="$WT/patches/bb-android/0407-ds3-lod-evict-age.patch"
P408="$WT/patches/bb-android/0408-bb-guest-prof-host-calls.patch"
P409="$WT/patches/bb-android/0409-bb-dispatch-cache-default-on.patch"
P410="$WT/patches/bb-android/0410-ds3-ctrl-power-saving.patch"
P411="$WT/patches/bb-android/0411-hle-call-fast-lane.patch"
P412="$WT/patches/bb-android/0412-ds3-copy-census.patch"
P413="$WT/patches/bb-android/0413-ds3-foliage.patch"
P414="$WT/patches/bb-android/0414-ds3-copy-dest-shadow.patch"
P415="$WT/patches/bb-android/0415-ds3-game-speed-realtime.patch"
P416="$WT/patches/bb-android/0416-ds3-6xx-defaults.patch"
P417="$WT/patches/bb-android/0417-ds3-level-store.patch"
P418="$WT/patches/bb-android/0418-ds3-copy-dest-review-fixes.patch"
P419="$WT/patches/bb-android/0419-ds3-copy-dest-default-7xx.patch"
P422="$WT/patches/bb-android/0422-ds3-ctrl-perf-presets.patch"
P423="$WT/patches/bb-android/0423-ds3-lod-mb-256.patch"
P424="$WT/patches/bb-android/0424-ds3-mesh-audit-depth.patch"
P425="$WT/patches/bb-android/0425-ds3-join-audit.patch"
P426="$WT/patches/bb-android/0426-ds3-perdraw-defaults.patch"
P427="$WT/patches/bb-android/0427-ds3-hud-tidy.patch"
P428="$WT/patches/bb-android/0428-ds3-ctrl-tidy.patch"
P381="$WT/patches/bb-android/0381-ds3-pkg-install.patch"
P430="$WT/patches/bb-android/0430-ds3-fe-probe.patch"
P431="$WT/patches/bb-android/0431-ds3-fill-screen-camera.patch"
P432="$WT/patches/bb-android/0432-ds3-hud-hide.patch"
P436="$WT/patches/bb-android/0436-ds3-hdr-census.patch"
P433="$WT/patches/bb-android/0433-ds3-hud-hide-app.patch"
P434="$WT/patches/bb-android/0434-ds3-ui-software.patch"
P435="$WT/patches/bb-android/0435-ds3-quit-ends-app.patch"
P437="$WT/patches/bb-android/0438-ds3-ctrl-fill-screen.patch"
P439="$WT/patches/bb-android/0439-ds3-fill-screen-tall.patch"
P441="$WT/patches/bb-android/0441-ds3-ctrl-tabs.patch"
P442="$WT/patches/bb-android/0442-ds3-ctrl-tabs-pad-reach.patch"
M437="$WT/patches/bb-android/0437-bb-memory-calls-stats-only.patch"
M440="$WT/patches/bb-android/0440-bb-dispatch-hot-path-census.patch"
M444="$WT/patches/bb-android/0444-bb-hle-int-lane.patch"
M445="$WT/patches/bb-android/0445-bb-hle-int-default-on.patch"
M446="$WT/patches/bb-android/0446-bb-dispatch-guard-marker.patch"
M451="$WT/patches/bb-android/0451-ds3-fxaa-target-swizzle.patch"
M452="$WT/patches/bb-android/0452-ds3-menu-pad-ds3.patch"
M453="$WT/patches/bb-android/0453-ds3-hud-estus-empty.patch"
M454="$WT/patches/bb-android/0454-ds3-sema-fast-7xx.patch"
M456="$WT/patches/bb-android/0456-ds3-phone-build.patch"
M457="$WT/patches/bb-android/0457-ds3-touch-select-start.patch"
M458="$WT/patches/bb-android/0458-ds3-preset-720p.patch"
M459="$WT/patches/bb-android/0459-ds3-fill-movie-zoom.patch"
M460="$WT/patches/bb-android/0460-ds3-8xx-turnip-sysmem-qcom-storage-formats.patch"
M461="$WT/patches/bb-android/0461-ds3-placement-no-efficiency-cores.patch"
M462="$WT/patches/bb-android/0462-ds3-8xx-stable-turnip-v2.patch"
M470="$WT/patches/bb-android/0470-ds3-fill-movie-avplayer.patch"
M479="$WT/patches/bb-android/0479-ds3-8xx-turnip-gen8-v39-patched.patch"
M480="$WT/patches/bb-android/0480-ds3-presets-1209.patch"
M481="$WT/patches/bb-android/0481-ds3-game-language.patch"
M482="$WT/patches/bb-android/0482-ds3-cloth-rate.patch"
M483="$WT/patches/bb-android/0483-ds3-cloth-menu.patch"
M484="$WT/patches/bb-android/0484-ds3-fps-counter-off.patch"
M485="$WT/patches/bb-android/0485-bb-cull-stage-a.patch"
M490="$WT/patches/bb-android/0490-ds3-ui-window-software.patch"
M491="$WT/patches/bb-android/0491-ds3-quit-confirm-pad.patch"
M495="$WT/patches/bb-android/0495-ds3-unlock-above-30-refresh-match.patch"
M496="$WT/patches/bb-android/0496-ds3-gpu-balancer-probe.patch"
M497="$WT/patches/bb-android/0497-ds3-bloom-menu.patch"
M502="$WT/patches/bb-android/0502-ds3-sd-card.patch"
M504="$WT/patches/bb-android/0504-ds3-sd-card-top-folder.patch"
M498="$WT/patches/bb-android/0498-ds3-bloom-release.patch"
M375="$WT/patches/bb-android/0375-ds3-pipeline-prebuild.patch"
M500="$WT/patches/bb-android/0500-ds3-a1-shader-recipe.patch"
M501="$WT/patches/bb-android/0501-ds3-a1-recipes-in-runtime.patch"
M505="$WT/patches/bb-android/0505-ds3-a1-nearest-recipe.patch"
M506="$WT/patches/bb-android/0506-ds3-pacer-memory-floor.patch"
M507="$WT/patches/bb-android/0507-ds3-throttle-spare-budget.patch"
M508="$WT/patches/bb-android/0508-ds3-pacer-spare-high-memory-only.patch"
M509="$WT/patches/bb-android/0509-ds3-scalebuf-alpha.patch"
M510="$WT/patches/bb-android/0510-bb-ro-barrier-merge.patch"
M511="$WT/patches/bb-android/0511-ds3-particles-menu.patch"
M520="$WT/patches/bb-android/0520-ds3-game-build-warning.patch"
M521="$WT/patches/bb-android/0521b-ds3-other-build-places-on-0511.patch"   # 0521 rebased on 0511 (its Particles writes mapped too)
M522="$WT/patches/bb-android/0522-ds3-mapped-builds-app.patch"
M523="$WT/patches/bb-android/0523-ds3-stale-image-import.patch"
M526="$WT/patches/bb-android/0526-ds3-weak-anchor-low-standard.patch"
M527="$WT/patches/bb-android/0527-ds3-8xx-auto-medium.patch"
M528="$WT/patches/bb-android/0528-ds3-aa-greyed-gsr2-fill-default.patch"
M529="$WT/patches/bb-android/0529-ds3-touch-drag-to-look.patch"
M538="$WT/patches/bb-android/0538-ds3-own-app-icon.patch"
M540="$WT/patches/bb-android/0540-ds3-pad-android-key-layout.patch"
M541="$WT/patches/bb-android/0541-ds3-zero-render-area.patch"
M542="$WT/patches/bb-android/0542-ds3-touch-two-fingers-one-stick.patch"
M544="$WT/patches/bb-android/0544-ds3-image-list-growth.patch"
M546="$WT/patches/bb-android/0546-ds3-cpu-cuts.patch"
M547="$WT/patches/bb-android/0547-ds3-8xx-copy-dest-cull-more.patch"
M548="$WT/patches/bb-android/0548-ds3-cpu-cuts-7xx-auto.patch"
M552="$WT/patches/bb-android/0552-ds3-preset-shadows.patch"
M549="$WT/patches/bb-android/0549-ds3-lighting-raw-test.patch"
M553="$WT/patches/bb-android/0553-ds3-menu-signature.patch"
M554="$WT/patches/bb-android/0554-ds3-shadows-off-local-shadows.patch"
M555="$WT/patches/bb-android/0555-ds3-local-shadows-preset.patch"
M556="$WT/patches/bb-android/0556-ds3-page-guard.patch"
RECIPES=${RECIPES-/mnt/c/ds3/out/recipes/thor_q445t /mnt/c/ds3/out/recipes/s10_q453s}   # RECIPES= (empty) builds without a recipe
for r in $RECIPES; do [ -f "$r/profile.bin" ] && [ -f "$r/programs.txt" ] || { echo "no recipe $r"; exit 2; }; done
M463="$WT/patches/bb-android/0463-ds3-gpu-id-and-weak-gpu-defaults.patch"
M464="$WT/patches/bb-android/0464-ds3-quit-everywhere.patch"
M465="$WT/patches/bb-android/0465-ds3-8xx-nolrz-discard-kill.patch"
M466="$WT/patches/bb-android/0466-ds3-8xx-turnip-flags-menu.patch"
M467="$WT/patches/bb-android/0467-ds3-8xx-format-lists.patch"
RTAR=${RTAR:-/mnt/c/ds3/out/recomp-android/ds3-recomp-android-aarch64.tar.xz}
[ -f "$RTAR" ] || { echo "no $RTAR: run make_ds3_recomp_package.sh"; exit 1; }
P380="$WT/patches/bb-android/0380-ds3-hud-updates.patch"
N401=$(basename "$P401"); N402=$(basename "$P402"); N404=$(basename "$P404"); N405=$(basename "$P405"); N406=$(basename "$P406"); N407=$(basename "$P407"); N408=$(basename "$P408"); N409=$(basename "$P409"); N410=$(basename "$P410"); N411=$(basename "$P411"); N412=$(basename "$P412"); N413=$(basename "$P413"); N414=$(basename "$P414"); N415=$(basename "$P415"); N416=$(basename "$P416"); N417=$(basename "$P417"); N418=$(basename "$P418"); N419=$(basename "$P419"); N422=$(basename "$P422"); N423=$(basename "$P423"); N424=$(basename "$P424"); N425=$(basename "$P425"); N426=$(basename "$P426"); N380=$(basename "$P380")
N427=$(basename "$P427"); N428=$(basename "$P428"); N381=$(basename "$P381"); N430=$(basename "$P430"); N431=$(basename "$P431"); N432=$(basename "$P432"); N436=$(basename "$P436"); N433=$(basename "$P433"); N434=$(basename "$P434"); N435=$(basename "$P435"); N437=$(basename "$P437"); N439=$(basename "$P439"); N441=$(basename "$P441"); N442=$(basename "$P442"); NM437=$(basename "$M437"); NM440=$(basename "$M440"); NM444=$(basename "$M444"); NM445=$(basename "$M445"); NM446=$(basename "$M446"); NM451=$(basename "$M451"); NM452=$(basename "$M452"); NM453=$(basename "$M453"); NM454=$(basename "$M454"); NM456=$(basename "$M456"); NM457=$(basename "$M457"); NM458=$(basename "$M458"); NM459=$(basename "$M459"); NM460=$(basename "$M460"); NM461=$(basename "$M461"); NM462=$(basename "$M462"); NM470=$(basename "$M470"); NM479=$(basename "$M479"); NM480=$(basename "$M480"); NM481=$(basename "$M481"); NM482=$(basename "$M482"); NM483=$(basename "$M483"); NM484=$(basename "$M484"); NM485=$(basename "$M485"); NM490=$(basename "$M490"); NM491=$(basename "$M491"); NM495=$(basename "$M495"); NM496=$(basename "$M496"); NM497=$(basename "$M497"); NM502=$(basename "$M502"); NM504=$(basename "$M504"); NM498=$(basename "$M498"); NM375=$(basename "$M375"); NM500=$(basename "$M500"); NM501=$(basename "$M501"); NM505=$(basename "$M505"); NM506=$(basename "$M506"); NM507=$(basename "$M507"); NM508=$(basename "$M508"); NM463=$(basename "$M463"); NM464=$(basename "$M464"); NM465=$(basename "$M465"); NM466=$(basename "$M466"); NM467=$(basename "$M467")
NM509=$(basename "$M509")
NM510=$(basename "$M510")
NM511=$(basename "$M511"); NM520=$(basename "$M520"); NM521=$(basename "$M521"); NM522=$(basename "$M522"); NM523=$(basename "$M523"); NM526=$(basename "$M526"); NM527=$(basename "$M527"); NM528=$(basename "$M528"); NM529=$(basename "$M529"); NM538=$(basename "$M538"); NM540=$(basename "$M540"); NM541=$(basename "$M541"); NM542=$(basename "$M542"); NM544=$(basename "$M544"); NM546=$(basename "$M546"); NM547=$(basename "$M547"); NM548=$(basename "$M548"); NM549=$(basename "$M549"); NM552=$(basename "$M552"); NM553=$(basename "$M553"); NM554=$(basename "$M554"); NM555=$(basename "$M555"); NM556=$(basename "$M556")
deadline=$(( $(date +%s) + ${WAIT_MIN:-120} * 60 ))
until ! pgrep -f bb_apk_rebuild.sh >/dev/null && BUILD_LOCK_PID=$$ bash "$LOCK" take build_test_1230b 90; do
  [ "$(date +%s)" -lt "$deadline" ] || { echo "exit 3: the build lock or a bb_apk_rebuild run stayed busy"; exit 3; }
  sleep 60
done
# The recomp package with the fe + aspect + cloth catalog (it checks the hash itself), made under the build lock.
bash "$WT/tools/wsl/make_ds3_recomp_package.sh" > "$HOME/ds3w/make_ds3_recomp_package_test_1230b.log" 2>&1 || { echo "make_ds3_recomp_package.sh failed: ~/ds3w/make_ds3_recomp_package_test_1230b.log" | tee -a "$REPORT"; exit 1; }
export BUILD_LOCK_HELD=1
cd "$SRC" || exit 1
had380=0
unlist() { grep -vx "$1" .ds3_patches_applied > .ds3_patches_applied.tmp; mv .ds3_patches_applied.tmp .ds3_patches_applied; }
# restore reverses in the reverse of the build order as listed here (0439, 0438, 0435, 0434, 0436, 0433, 0432, 0431, 0430, 0381, 0428, ...), while
# bb_apk_rebuild.sh applies by file name (0381 first): this works because 0381 touches only files of its own.
# The EXIT trap is set before the tree checks below, so an exit 4 there also runs restore (which copies
# ds3_apk_0380.apk over DS3.apk when it exists).
restore() {
  cd "$SRC" || return
  for m in "$M556:$NM556" "$M555:$NM555" "$M554:$NM554" "$M553:$NM553" "$M552:$NM552" "$M549:$NM549" "$M548:$NM548" "$M547:$NM547" "$M546:$NM546" "$M544:$NM544" "$M542:$NM542" "$M541:$NM541" "$M540:$NM540" "$M538:$NM538" "$M529:$NM529" "$M528:$NM528" "$M527:$NM527" "$M526:$NM526" "$M523:$NM523" "$M522:$NM522" "$M521:$NM521" "$M520:$NM520" "$M511:$NM511" "$M510:$NM510" "$M509:$NM509" "$M508:$NM508" "$M507:$NM507" "$M506:$NM506" "$M505:$NM505" "$M504:$NM504" "$M502:$NM502" "$M501:$NM501" "$M500:$NM500" "$M498:$NM498" "$M497:$NM497" "$M496:$NM496" "$M495:$NM495" "$M491:$NM491" "$M490:$NM490" "$M485:$NM485" "$M484:$NM484" "$M483:$NM483" "$M482:$NM482" "$M481:$NM481" "$M480:$NM480" "$M479:$NM479" "$M470:$NM470" "$M467:$NM467" "$M466:$NM466" "$M465:$NM465" "$M464:$NM464" "$M463:$NM463" "$M462:$NM462" "$M461:$NM461" "$M460:$NM460" "$M459:$NM459" "$M458:$NM458" "$M457:$NM457" "$M456:$NM456" "$M454:$NM454" "$M453:$NM453" "$M452:$NM452" "$M451:$NM451" "$M446:$NM446" "$M445:$NM445" "$M444:$NM444" "$M440:$NM440" "$M437:$NM437"; do
    mp=${m%%:*}; mn=${m##*:}
    if grep -qx "$mn" .ds3_patches_applied; then
      if git apply -R "$mp"; then unlist "$mn"; echo "restore: $mn reversed"; else echo "restore: $mn did NOT reverse"; fi
    fi
  done
  if grep -qx "$N442" .ds3_patches_applied; then
    if git apply -R "$P442"; then unlist "$N442"; echo "restore: 0442 reversed"; else echo "restore: 0442 did NOT reverse"; fi
  fi
  if grep -qx "$N441" .ds3_patches_applied; then
    if git apply -R "$P441"; then unlist "$N441"; echo "restore: 0441 reversed"; else echo "restore: 0441 did NOT reverse"; fi
  fi
  if grep -qx "$N439" .ds3_patches_applied; then
    if git apply -R "$P439"; then unlist "$N439"; echo "restore: 0439 reversed"; else echo "restore: 0439 did NOT reverse"; fi
  fi
  if grep -qx "$N437" .ds3_patches_applied; then
    if git apply -R "$P437"; then unlist "$N437"; echo "restore: 0439 reversed"; else echo "restore: 0439 did NOT reverse"; fi
  fi
  if grep -qx "$N435" .ds3_patches_applied; then
    if git apply -R "$P435"; then unlist "$N435"; echo "restore: 0435 reversed"; else echo "restore: 0435 did NOT reverse"; fi
  fi
  if grep -qx "$N434" .ds3_patches_applied; then
    if git apply -R "$P434"; then unlist "$N434"; echo "restore: 0434 reversed"; else echo "restore: 0434 did NOT reverse"; fi
  fi
  if grep -qx "$N436" .ds3_patches_applied; then
    if git apply -R "$P436"; then unlist "$N436"; echo "restore: 0436 reversed"; else echo "restore: 0436 did NOT reverse"; fi
  fi
  if grep -qx "$N433" .ds3_patches_applied; then
    if git apply -R "$P433"; then unlist "$N433"; echo "restore: 0433 reversed"; else echo "restore: 0433 did NOT reverse"; fi
  fi
  if grep -qx "$N432" .ds3_patches_applied; then
    if git apply -R "$P432"; then unlist "$N432"; echo "restore: 0432 reversed"; else echo "restore: 0432 did NOT reverse"; fi
  fi
  if grep -qx "$N431" .ds3_patches_applied; then
    if git apply -R "$P431"; then unlist "$N431"; echo "restore: 0431 reversed"; else echo "restore: 0431 did NOT reverse"; fi
  fi
  if grep -qx "$N430" .ds3_patches_applied; then
    if git apply -R "$P430"; then unlist "$N430"; echo "restore: 0430 reversed"; else echo "restore: 0430 did NOT reverse"; fi
  fi
  if grep -qx "$N381" .ds3_patches_applied; then
    if git apply -R "$P381"; then unlist "$N381"; echo "restore: 0381 reversed"; else echo "restore: 0381 did NOT reverse"; fi
  fi
  if grep -qx "$N428" .ds3_patches_applied; then
    if git apply -R "$P428"; then unlist "$N428"; echo "restore: 0428 reversed"; else echo "restore: 0428 did NOT reverse"; fi
  fi
  if grep -qx "$N427" .ds3_patches_applied; then
    if git apply -R "$P427"; then unlist "$N427"; echo "restore: 0427 reversed"; else echo "restore: 0427 did NOT reverse"; fi
  fi
  if grep -qx "$N426" .ds3_patches_applied; then
    if git apply -R "$P426"; then unlist "$N426"; echo "restore: 0426 reversed"; else echo "restore: 0426 did NOT reverse"; fi
  fi
  if grep -qx "$N425" .ds3_patches_applied; then
    if git apply -R "$P425"; then unlist "$N425"; echo "restore: 0425 reversed"; else echo "restore: 0425 did NOT reverse"; fi
  fi
  if grep -qx "$N424" .ds3_patches_applied; then
    if git apply -R "$P424"; then unlist "$N424"; echo "restore: 0424 reversed"; else echo "restore: 0424 did NOT reverse"; fi
  fi
  if grep -qx "$N423" .ds3_patches_applied; then
    if git apply -R "$P423"; then unlist "$N423"; echo "restore: 0423 reversed"; else echo "restore: 0423 did NOT reverse"; fi
  fi
  if grep -qx "$N422" .ds3_patches_applied; then
    if git apply -R "$P422"; then unlist "$N422"; echo "restore: 0422 reversed"; else echo "restore: 0422 did NOT reverse"; fi
  fi
  if grep -qx "$N419" .ds3_patches_applied; then
    if git apply -R "$P419"; then unlist "$N419"; echo "restore: 0419 reversed"; else echo "restore: 0419 did NOT reverse"; fi
  fi
  if grep -qx "$N418" .ds3_patches_applied; then
    if git apply -R "$P418"; then unlist "$N418"; echo "restore: 0418 reversed"; else echo "restore: 0418 did NOT reverse"; fi
  fi
  if grep -qx "$N417" .ds3_patches_applied; then
    if git apply -R "$P417"; then unlist "$N417"; echo "restore: 0417 reversed"; else echo "restore: 0417 did NOT reverse"; fi
  fi
  if grep -qx "$N416" .ds3_patches_applied; then
    if git apply -R "$P416"; then unlist "$N416"; echo "restore: 0416 reversed"; else echo "restore: 0416 did NOT reverse"; fi
  fi
  if grep -qx "$N415" .ds3_patches_applied; then
    if git apply -R "$P415"; then unlist "$N415"; echo "restore: 0415 reversed"; else echo "restore: 0415 did NOT reverse"; fi
  fi
  if grep -qx "$N414" .ds3_patches_applied; then
    if git apply -R "$P414"; then unlist "$N414"; echo "restore: 0414 reversed"; else echo "restore: 0414 did NOT reverse"; fi
  fi
  if grep -qx "$N413" .ds3_patches_applied; then
    if git apply -R "$P413"; then unlist "$N413"; echo "restore: 0413 reversed"; else echo "restore: 0413 did NOT reverse"; fi
  fi
  if grep -qx "$N412" .ds3_patches_applied; then
    if git apply -R "$P412"; then unlist "$N412"; echo "restore: 0412 reversed"; else echo "restore: 0412 did NOT reverse"; fi
  fi
  if grep -qx "$N411" .ds3_patches_applied; then
    if git apply -R "$P411"; then unlist "$N411"; echo "restore: 0411 reversed"; else echo "restore: 0411 did NOT reverse"; fi
  fi
  if grep -qx "$N410" .ds3_patches_applied; then
    if git apply -R "$P410"; then unlist "$N410"; echo "restore: 0410 reversed"; else echo "restore: 0410 did NOT reverse"; fi
  fi
  if grep -qx "$N409" .ds3_patches_applied; then
    if git apply -R "$P409"; then unlist "$N409"; echo "restore: 0409 reversed"; else echo "restore: 0409 did NOT reverse"; fi
  fi
  if grep -qx "$N408" .ds3_patches_applied; then
    if git apply -R "$P408"; then unlist "$N408"; echo "restore: 0408 reversed"; else echo "restore: 0408 did NOT reverse"; fi
  fi
  if grep -qx "$N407" .ds3_patches_applied; then
    if git apply -R "$P407"; then unlist "$N407"; echo "restore: 0407 reversed"; else echo "restore: 0407 did NOT reverse"; fi
  fi
  if grep -qx "$N406" .ds3_patches_applied; then
    if git apply -R "$P406"; then unlist "$N406"; echo "restore: 0406 reversed"; else echo "restore: 0406 did NOT reverse"; fi
  fi
  if grep -qx "$N405" .ds3_patches_applied; then
    if git apply -R "$P405"; then unlist "$N405"; echo "restore: 0405 reversed"; else echo "restore: 0405 did NOT reverse"; fi
  fi
  if grep -qx "$N404" .ds3_patches_applied; then
    if git apply -R "$P404"; then unlist "$N404"; echo "restore: 0404 reversed"; else echo "restore: 0404 did NOT reverse"; fi
  fi
  if grep -qx "$N402" .ds3_patches_applied; then
    if git apply -R "$P402"; then unlist "$N402"; echo "restore: 0402 reversed"; else echo "restore: 0402 did NOT reverse"; fi
  fi
  if grep -qx "$N401" .ds3_patches_applied; then
    if git apply -R "$P401"; then unlist "$N401"; echo "restore: 0401 reversed"; else echo "restore: 0401 did NOT reverse"; fi
  fi
  if [ "$had380" = 1 ] && ! grep -qx "$N380" .ds3_patches_applied; then
    if git apply "$P380"; then echo "$N380" >> .ds3_patches_applied; echo "restore: 0380 re-applied"; else echo "restore: 0380 did NOT re-apply"; fi
  fi
  [ -f "$OUT/ds3_apk_0380.apk" ] && cp -f "$OUT/ds3_apk_0380.apk" "$OUT/DS3.apk" && (cd "$OUT" && sha256sum DS3.apk > DS3.apk.sha256) \
    && echo "restore: DS3.apk is ds3_apk_0380.apk again"
  # 0375 is applied first (file-name order), so it is reversed last.
  if grep -qx "$NM375" .ds3_patches_applied; then
    if git apply -R "$M375"; then unlist "$NM375"; echo "restore: 0375 reversed"; else echo "restore: 0375 did NOT reverse"; fi
  fi
  echo "restore: tree list ends with: $(tail -3 .ds3_patches_applied | tr '\n' ' ')"
  # The shared default APK (bb_phone_run.sh's) stays test 1227t, not this build.
  [ -f "$OUT/ds3_apk_test_1227t.apk" ] && cp -f "$OUT/ds3_apk_test_1227t.apk" "$OUT/DS3.apk" && (cd "$OUT" && sha256sum DS3.apk > DS3.apk.sha256) \
    && echo "restore: DS3.apk is ds3_apk_test_1227t.apk again"
  bash "$LOCK" release build_test_1230b
}
trap restore EXIT
grep -qx 0379-ds3-channel-order-views.patch .ds3_patches_applied || { echo "tree is not at 0379: stop"; exit 4; }
last=$(tail -1 .ds3_patches_applied)
case $last in
  0379-ds3-channel-order-views.patch) ;;
  "$N380") git apply -R --check "$P380" || { echo "0380 does not reverse cleanly: stop"; exit 4; }
           git apply -R "$P380" && unlist "$N380" && had380=1 && echo "0380 reversed for the build" || exit 4 ;;
  *) echo "tree has $last after 0379: not APK 0379's set, stop"; exit 4 ;;
esac
for n in "$N401" "$N402" "$N404" "$N405" "$N406" "$N407" "$N408" "$N409" "$N410" "$N411" "$N412" "$N413" "$N414" "$N415" "$N416" "$N417" "$N418" "$N419" "$N422" "$N423" "$N424" "$N425" "$N426" "$N427" "$N428" "$N381" "$N430" "$N431" "$N432" "$N436" "$N433" "$N434" "$N435" "$N437" "$N439" "$N441" "$N442" "$NM437" "$NM440" "$NM444" "$NM445" "$NM446" "$NM451" "$NM452" "$NM453" "$NM454" "$NM456" "$NM457" "$NM458" "$NM459" "$NM460" "$NM461" "$NM462" "$NM463" "$NM464" "$NM465" "$NM466" "$NM467" "$NM470" "$NM479" "$NM480" "$NM481" "$NM482" "$NM483" "$NM484" "$NM485" "$NM490" "$NM491" "$NM495" "$NM496" "$NM497" "$NM498" "$NM502" "$NM504" "$NM375" "$NM500" "$NM501" "$NM505" "$NM506" "$NM507" "$NM508" "$NM509" "$NM510" "$NM511" "$NM520" "$NM521" "$NM522" "$NM523" "$NM526" "$NM527" "$NM528" "$NM529" "$NM538" "$NM540" "$NM541" "$NM542" "$NM544" "$NM546" "$NM547" "$NM548" "$NM549" "$NM552" "$NM553" "$NM554" "$NM555" "$NM556"; do grep -qx "$n" .ds3_patches_applied && { echo "$n already listed: stop"; exit 4; }; done
grep -q BB_BUILD_CLASS tools/android/build_bionic.sh && { echo "0400 is in the tree (not listed): stop"; exit 4; }
ST=$HOME/ds3w/stage_test_1230b
rm -rf "$ST"; mkdir -p "$ST/patches/bb-android"
ln -s "$WT/tools" "$ST/tools"
cp "$P401" "$P402" "$P404" "$P405" "$P406" "$P407" "$P408" "$P409" "$P410" "$P411" "$P412" "$P413" "$P414" "$P415" "$P416" "$P417" "$P418" "$P419" "$P422" "$P423" "$P424" "$P425" "$P426" "$P427" "$P428" "$P381" "$P430" "$P431" "$P432" "$P436" "$P433" "$P434" "$P435" "$P437" "$P439" "$P441" "$P442" "$M437" "$M440" "$M444" "$M445" "$M446" "$M451" "$M452" "$M453" "$M454" "$M456" "$M457" "$M458" "$M459" "$M460" "$M461" "$M462" "$M463" "$M464" "$M465" "$M466" "$M467" "$M470" "$M479" "$M480" "$M481" "$M482" "$M483" "$M484" "$M485" "$M490" "$M491" "$M495" "$M496" "$M497" "$M498" "$M502" "$M504" "$M375" "$M500" "$M501" "$M505" "$M506" "$M507" "$M508" "$M509" "$M510" "$M511" "$M520" "$M521" "$M522" "$M523" "$M526" "$M527" "$M528" "$M529" "$M538" "$M540" "$M541" "$M542" "$M544" "$M546" "$M547" "$M548" "$M549" "$M552" "$M553" "$M554" "$M555" "$M556" "$ST/patches/bb-android/"
DS3_RECIPES="$RECIPES" DS3_RECOMP_TARBALL="$RTAR" BUILD_MIN=90 PROJ="$ST" bash "$WT/tools/wsl/bb_apk_rebuild.sh"
rc=$?
if [ $rc = 0 ]; then
  (cd "$OUT" && cp DS3.apk ds3_apk_test_1230b.apk && sha256sum ds3_apk_test_1230b.apk | tee ds3_apk_test_1230b.apk.sha256)
  # The host-side checks build_bionic.sh ends with (NEEDED, PIE, every undefined symbol provided).
  tools/android/check_bionic_symbols.sh > "$HOME/ds3w/check_bionic_symbols_test_1230b.log" 2>&1; crc=$?
  chk=$HOME/ds3w/apk-check-test_1230b
  rm -rf "$chk"; mkdir -p "$chk"
  unzip -q -o "$OUT/ds3_apk_test_1230b.apk" assets/runtime.payload -d "$chk"
  tar -xzf "$chk/assets/runtime.payload" -C "$chk" bbport/run-bionic.sh
  rb=$chk/bbport/run-bionic.sh
  same=no; cmp -s tools/android/run-bionic.sh "$rb" && same=yes
  parse=fail; sh -n "$rb" && parse=ok
  dparse=fail; dash -n "$rb" && dparse=ok
  unzip -q -o "$OUT/ds3_apk_test_1230b.apk" 'classes*.dex' -d "$chk"
  dexkeys=$(cat "$chk"/classes*.dex | strings -a | grep -c 'ctrl_lod_gen_auto')
  tbase=$HOME/ds3w/apk-check-0413b/bbport/run-bionic.sh
  trc=9; [ -f "$tbase" ] && { bash "$WT/tools/host_tests/class_defaults_test.sh" "$rb" --base "$tbase" --sh dash > "$chk/class_defaults_test.txt" 2>&1; trc=$?; }
  trcb=9; [ -f "$tbase" ] && { bash "$WT/tools/host_tests/class_defaults_test.sh" "$rb" --base "$tbase" --sh bash > "$chk/class_defaults_test_bash.txt" 2>&1; trcb=$?; }
  n_class=$(grep -c 'ds3_class' "$rb"); n_more=$(grep -c 'ds3_def_cull_more' "$rb")
  n_lodauto=$(grep -c 'ctrl_lod_gen_auto' "$rb"); n_lodgen=$(grep -c 'ds3_def_lod_gen' "$rb")
  n_gsr2=$(grep -c 'ds3_p_gsr2=fast' "$rb"); n_scene=$(grep -c 'ds3_scene_auto' "$rb")
  lean=$(grep -c 'Cap lean: \|BB_CAP_LEAN' "$rb")
  npset=no; grep -q 'ds3_lean_vars="BB_DRAWPIPE_LAZY=1 ' "$rb" && ! grep -q 'ds3_lean_vars=.*BB_CPU_PLACEMENT' "$rb" && npset=yes
  {
    echo "Play build 0509 = release v0.3 (1211c + 0375 + 0500 + 0501 shader pre-build, recipe $RECIPES) $(date '+%F %T')"
    cat "$OUT/ds3_apk_test_1230b.apk.sha256"
    echo "check_bionic_symbols.sh: exit $crc (log ~/ds3w/check_bionic_symbols_test_1230b.log)"
    echo "tree list: $(tail -3 .ds3_patches_applied | tr '\n' ' ')"
    echo "0417: dash -n: $dparse; ds3_class lines $n_class, ds3_def_cull_more $n_more, ds3_def_lod_gen $n_lodgen, ctrl_lod_gen_auto $n_lodauto, ds3_p_gsr2=fast (0422 preset table) $n_gsr2, ds3_scene_auto $n_scene (each expected >0); ctrl_lod_gen_auto strings in classes*.dex (expected >0): $dexkeys"
    echo "0417 class_defaults_test.sh on the APK's run-bionic.sh, base APK 0413b's: dash exit $trc ($(tail -1 "$chk/class_defaults_test.txt")); bash exit $trcb ($(tail -1 "$chk/class_defaults_test_bash.txt")) (each expected 0; 9: no base script)"
    grep -E '^(ok|FAIL)' "$chk/class_defaults_test.txt"
    echo "the APK's run-bionic.sh is the patched tree's: $same; sh -n: $parse; lines with the Cap lean block's names: $lean; np set only: $npset"
    echo "lto flags in out/bionic/gpu/build.ninja (expected 0): $(grep -c -- '-flto=thin' out/bionic/gpu/build.ninja)"
    echo "BB_DISPATCH_CACHE strings in out/bionic/lib/libbbcpu.so (expected >0): $(strings -a out/bionic/lib/libbbcpu.so | grep -c BB_DISPATCH_CACHE)"
    echo "BB_GUEST_PROF strings in out/bionic/lib/libbbcpu.so (expected >0): $(strings -a out/bionic/lib/libbbcpu.so | grep -c BB_GUEST_PROF)"
    echo "ctrl_cap_lean lines in the APK's run-bionic.sh (expected >0): $(grep -c ctrl_cap_lean "$rb")"
    echo "BB_HLE_FAST strings in out/bionic/lib/libbbcpu.so (expected >0): $(strings -a out/bionic/lib/libbbcpu.so | grep -c BB_HLE_FAST)"
    echo "DS3_COPY_CENSUS strings in out/bionic/lib/libbbgpu.so (expected >0): $(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_COPY_CENSUS)"
    echo "DS3_FOLIAGE strings in out/bionic/lib/libbbgpu.so (expected >0): $(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_FOLIAGE)"
    echo "ctrl_foliage lines in the APK's run-bionic.sh (expected >0): $(grep -c ctrl_foliage "$rb")"
    echo "DS3_FOLIAGE_STATS strings in out/bionic/lib/libbbgpu.so (expected >0): $(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_FOLIAGE_STATS)"
    echo "DS3_LOD_EVICT_AGE strings in out/bionic/lib/libbbgpu.so (expected >0): $(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_LOD_EVICT_AGE)"
    echo "DS3_GAME_SPEED strings in the APK's bb-probe (expected >0): $(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c DS3_GAME_SPEED)"
    echo "game-speed start lines in the APK's run-bionic.sh (expected 1): $(grep -c 'game speed: DS3_GAME_SPEED' "$rb")"
    echo "DS3_COPY_DEST_IMAGE strings in out/bionic/lib/libbbgpu.so (expected >0): $(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_COPY_DEST_IMAGE)"
    echo "Level store strings in out/bionic/lib/libbbgpu.so (expected >0): $(strings -a out/bionic/lib/libbbgpu.so | grep -c 'Level store: ')"
    echo "SOURCE READ strings in out/bionic/lib/libbbgpu.so (0418, expected >0): $(strings -a out/bionic/lib/libbbgpu.so | grep -c 'SOURCE READ')"
    echo "0419 and 0547 default lines in the APK's run-bionic.sh (expected 2): $(grep -c 'ds3_set DS3_COPY_DEST_IMAGE 1' "$rb")"
    echo "ctrl_perf_preset lines in the APK's run-bionic.sh (0422, expected >0): $(grep -c ctrl_perf_preset "$rb")"
    echo "DS3_MESH_AUDIT_DEPTH strings in out/bionic/lib/libbbgpu.so (0424, expected >0): $(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_MESH_AUDIT_DEPTH)"
    echo "BB_JOIN_AUDIT strings in the APK's bb-probe (0425, expected >0): $(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c BB_JOIN_AUDIT)"
    echo "0426 lines in the APK's run-bionic.sh (expected 1): $(grep -c 'at every frame limit; 0426' "$rb")"
    echo "0428 preset line in the APK's classes.dex (expected >0): $(cat "$chk"/classes*.dex | strings -a | grep -c 'Auto rows follow it')"
    echo "0480 preset help in the APK's classes.dex (expected >0): $(cat "$chk"/classes*.dex | strings -a | grep -c 'all with GSR 2 at 30 FPS')"
    echo "0481 language question in the APK's classes.dex (expected >0): $(cat "$chk"/classes*.dex | strings -a | grep -c 'Game language')"
    echo "0480 medium row in run-bionic.sh (expected 1): $(grep -c 'medium) ds3_p_scene=960x540 ds3_p_upscaler=temporal ds3_p_gsr2=fast' "$chk"/bbport/run-bionic.sh 2>/dev/null)"
    echo "0381 PKG install in the APK's classes.dex (expected >0): $(cat "$chk"/classes*.dex | strings -a | grep -c 'pkg_install_pending')"
    echo "0381 runtime: $(tar -tvzf "$chk/assets/runtime.payload" | grep -E 'ps4-pkg-tool' | tr -s ' ' | tr '
' ';')"
    echo "0423 lines in the APK's run-bionic.sh (expected 1): $(grep -c 'standard|high) export DS3_LOD_GEN_MB=256' "$rb")"
    echo "DS3_FE_PROBE strings in the APK's bb-probe (0430, expected >0): $(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c DS3_FE_PROBE)"
    echo "0431 fill screen strings in the APK's bb-probe (expected >0): $(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c 'DS3 fill screen')"
    echo "0431 lines in the APK's run-bionic.sh (expected >0): $(grep -c 'ds3_fill_screen' "$rb")"
    echo "DS3_HDR_CENSUS strings in out/bionic/lib/libbbgpu.so (0436, expected >0): $(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_HDR_CENSUS)"
    echo "DS3_HUD_HIDE strings in the APK's bb-probe (0432, expected >0): $(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c DS3_HUD_HIDE)"
    echo "DS3_HUD_HIDE_ALIVE strings in the APK's bb-probe (0433, expected >0): $(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c DS3_HUD_HIDE_ALIVE)"
    echo "ctrl_hud_hide strings in the APK's classes.dex (0433, expected >0): $(cat "$chk"/classes*.dex | strings -a | grep -c ctrl_hud_hide)"
    echo "ctrl_ui_software strings in the APK's classes.dex (0434, expected >0): $(cat "$chk"/classes*.dex | strings -a | grep -c ctrl_ui_software)"
    echo "ds3_fill_screen strings in the APK's classes.dex (0439, expected >0): $(cat "$chk"/classes*.dex | strings -a | grep -c ds3_fill_screen)"
    echo "0441 CtrlRows classes in the APK's classes.dex (expected >0): $(cat "$chk"/classes*.dex | strings -a | grep -c 'CtrlRows')"
    echo "0441 key legend in the APK's classes.dex (expected >0): $(cat "$chk"/classes*.dex | strings -a | grep -c 'Start apply')"
    echo "0495 unlock line in the APK's run-bionic.sh (expected 1): $(grep -c 'is above 30, 0495' "$rb")"
    echo "0495 refresh_match in the APK's classes.dex (expected >0): $(cat "$chk"/classes*.dex | strings -a | grep -c 'refresh_match')"
    echo "0497 ctrl_bloom in the APK's classes.dex (expected >0): $(cat "$chk"/classes*.dex | strings -a | grep -c 'ctrl_bloom')"
    echo "0498 'ForceLevel %d back' in the APK's bb-probe (expected >0): $(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c 'ForceLevel %d back')"
    echo "0502 GameStorage in the APK's classes.dex (expected >0): $(cat "$chk"/classes*.dex | strings -a | grep -c 'GameStorage')"
  } > "$REPORT" 2>&1
  cat "$REPORT"
  [ $crc = 0 ] && [ "$same" = yes ] && [ "$parse" = ok ] && [ "$dparse" = ok ] && [ "$n_class" -gt 0 ] && [ "$n_more" -gt 0 ] && [ "$n_lodgen" -gt 0 ] && [ "$n_lodauto" -gt 0 ] && [ "$n_gsr2" -gt 0 ] && [ "$n_scene" -gt 0 ] && [ "$dexkeys" -gt 0 ] && [ "$trc" = 0 ] && [ "$trcb" = 0 ] && [ "$lean" -gt 0 ] && [ "$npset" = yes ] && [ "$(strings -a out/bionic/lib/libbbcpu.so | grep -c BB_DISPATCH_CACHE)" -gt 0 ] && [ "$(strings -a out/bionic/lib/libbbcpu.so | grep -c BB_GUEST_PROF)" -gt 0 ] && [ "$(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_LOD_EVICT_AGE)" -gt 0 ] && [ "$(grep -c ctrl_cap_lean "$rb")" -gt 0 ] && [ "$(strings -a out/bionic/lib/libbbcpu.so | grep -c BB_HLE_FAST)" -gt 0 ] && [ "$(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_COPY_CENSUS)" -gt 0 ] && [ "$(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_FOLIAGE)" -gt 0 ] && [ "$(grep -c ctrl_foliage "$rb")" -gt 0 ] && [ "$(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_FOLIAGE_STATS)" -gt 0 ] && [ "$(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_COPY_DEST_IMAGE)" -gt 0 ] && [ "$(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c DS3_GAME_SPEED)" -gt 0 ] && [ "$(strings -a out/bionic/lib/libbbgpu.so | grep -c 'Level store: ')" -gt 0 ] || rc=5
  [ "$(strings -a out/bionic/lib/libbbgpu.so | grep -c 'SOURCE READ')" -gt 0 ] && [ "$(grep -c 'ds3_set DS3_COPY_DEST_IMAGE 1' "$rb")" = 2 ] && [ "$(grep -c 'standard|high) export DS3_LOD_GEN_MB=256' "$rb")" = 1 ] || rc=5
  [ "$(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_MESH_AUDIT_DEPTH)" -gt 0 ] || rc=5
  [ "$(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c BB_JOIN_AUDIT)" -gt 0 ] || rc=5
  [ "$(grep -c 'at every frame limit; 0426' "$rb")" = 1 ] || rc=5
  [ "$(grep -c 'is above 30, 0495' "$rb")" = 1 ] && [ "$(cat "$chk"/classes*.dex | strings -a | grep -c 'refresh_match')" -gt 0 ] || rc=5
  [ "$(cat "$chk"/classes*.dex | strings -a | grep -c 'ctrl_bloom')" -gt 0 ] && [ "$(cat "$chk"/classes*.dex | strings -a | grep -c 'GameStorage')" -gt 0 ] && [ "$(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c 'ForceLevel %d back')" -gt 0 ] && [ "$(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c 'DS3_BLOOM=')" -gt 0 ] || rc=5 # 0497
  [ "$(cat "$chk"/classes*.dex | strings -a | grep -c 'Auto rows follow it')" -gt 0 ] || rc=5
  [ "$(cat "$chk"/classes*.dex | strings -a | grep -c 'pkg_install_pending')" -gt 0 ] || rc=5
  [ "$(grep -c 'ds3_set DS3_LOAD_WEAK_ANCHOR 1 ;; # 0526' "$rb")" = 2 ] && [ "$(cat "$chk"/classes*.dex | strings -a | grep -c 'Auto suits most phones')" -gt 0 ] || rc=5 # 0526
  [ "$(grep -c '8) ds3_preset_auto=medium ;;' "$rb")" = 1 ] && [ "$(grep -c '8) ds3_preset_auto=high' "$rb")" = 0 ] || rc=5 # 0527
  [ "$(grep -c 'ds3_fill_screen)" != 0 ]' "$rb")" = 1 ] && [ "$(cat "$chk"/classes*.dex | strings -a | grep -c 'GSR 2 does the anti-aliasing')" -gt 0 ] || rc=5 # 0528
  [ "$(cat "$chk"/classes*.dex | strings -a | grep -c 'Drag to look')" -gt 0 ] && [ "$(cat "$chk"/classes*.dex | strings -a | grep -c 'look_drag')" -gt 0 ] || rc=5 # 0529
  [ "$(tar -tJf "$RTAR" | grep -c 'builds/.*/ds3/profile.profdata')" -gt 0 ] || rc=5 # the 1.03 build's moved profile
  [ "$(tar -xJOf "$RTAR" android/VERSION | grep -c ':profile-')" -gt 0 ] || rc=5 # the profile named in VERSION
  # (a listing in a variable: grep -q on a pipe ends tar early, and pipefail would count that as a failure)
  rtlist=$(tar -tvzf "$chk/assets/runtime.payload")
  grep -qE '^-rwx.* bbport/bionic/bin/ps4-pkg-tool$' <<<"$rtlist" || rc=5
  grep -qE ' bbport/licenses/ps4-pkg-tool\.NOTICE$' <<<"$rtlist" || rc=5
  # 0430: grep -c reads the whole stream (grep -q would end tar early: SIGPIPE under pipefail)
  [ "$(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c DS3_FE_PROBE)" -gt 0 ] || rc=5
  [ "$(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c 'DS3 fill screen')" -gt 0 ] || rc=5
  # 0482
  echo "0482: DS3_CLOTH strings in the APK's bb-probe (expected >0): $(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c DS3_CLOTH)" | tee -a "$REPORT"
  [ "$(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c DS3_CLOTH)" -gt 0 ] || rc=5
  echo "0483: 'Cloth physics' in the APK's classes.dex (expected >0): $(cat "$chk"/classes*.dex | strings -a | grep -c 'Cloth physics'); 'the Menu changes it' in bb-probe (expected >0): $(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c 'the Menu changes it')" | tee -a "$REPORT"
  [ "$(cat "$chk"/classes*.dex | strings -a | grep -c 'Cloth physics')" -gt 0 ] || rc=5
  [ "$(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c 'the Menu changes it')" -gt 0 ] || rc=5
  # the 1206w set: 0437, 0440, 0444/0445
  echo "play 1206w: BB_MEMORY_CALLS in bb-probe $(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c BB_MEMORY_CALLS), BB_DISPATCH_CENSUS in libbbcpu $(strings -a out/bionic/lib/libbbcpu.so | grep -c BB_DISPATCH_CENSUS), 0445 lane line $(strings -a out/bionic/lib/libbbcpu.so | grep -c 'BB_HLE_INT=0 turns it off') (each expected >0)" | tee -a "$REPORT"
  [ "$(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c BB_MEMORY_CALLS)" -gt 0 ] || rc=5
  [ "$(strings -a out/bionic/lib/libbbcpu.so | grep -c BB_DISPATCH_CENSUS)" -gt 0 ] || rc=5
  [ "$(strings -a out/bionic/lib/libbbcpu.so | grep -c 'BB_HLE_INT=0 turns it off')" -gt 0 ] || rc=5
  # 0446: the guard marker's texts in libbbcpu.so
  echo "0446: bbr_dispatch_guard_hash $(strings -a out/bionic/lib/libbbcpu.so | grep -c bbr_dispatch_guard_hash), 'dispatch_guard_hash %s' $(strings -a out/bionic/lib/libbbcpu.so | grep -c 'dispatch_guard_hash %s'), 'nor guarded calls that hit' $(strings -a out/bionic/lib/libbbcpu.so | grep -c 'nor guarded calls that hit') (each expected >0)" | tee -a "$REPORT"
  [ "$(strings -a out/bionic/lib/libbbcpu.so | grep -c bbr_dispatch_guard_hash)" -gt 0 ] || rc=5
  [ "$(strings -a out/bionic/lib/libbbcpu.so | grep -c 'dispatch_guard_hash %s')" -gt 0 ] || rc=5
  [ "$(strings -a out/bionic/lib/libbbcpu.so | grep -c 'nor guarded calls that hit')" -gt 0 ] || rc=5
  [ "$(grep -c 'ds3_fill_screen' "$rb")" -gt 0 ] || rc=5
  # 0432 (grep -c: the whole stream, as for 0430)
  [ "$(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c DS3_HUD_HIDE)" -gt 0 ] || rc=5
  [ "$(strings -a out/bionic/lib/libbbgpu.so | grep -c DS3_HDR_CENSUS)" -gt 0 ] || rc=5
  # 0433
  [ "$(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c DS3_HUD_HIDE_ALIVE)" -gt 0 ] || rc=5
  [ "$(cat "$chk"/classes*.dex | strings -a | grep -c ctrl_hud_hide)" -gt 0 ] || rc=5
  # 0434
  [ "$(cat "$chk"/classes*.dex | strings -a | grep -c ctrl_ui_software)" -gt 0 ] || rc=5
  # 0439 (bb-probe Vert+; the 0438 row in classes.dex)
  [ "$(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c Vert+)" -gt 0 ] || rc=5
  [ "$(grep -c "16:9: nothing to fill" "$rb")" -gt 0 ] || rc=5
  [ "$(cat "$chk"/classes*.dex | strings -a | grep -c ds3_fill_screen)" -gt 0 ] || rc=5
  # 0442
  [ "$(cat "$chk"/classes*.dex | strings -a | grep -c 'Hide HUD on main screen')" -gt 0 ] || rc=5
  # 0441
  [ "$(cat "$chk"/classes*.dex | strings -a | grep -c 'CtrlRows')" -gt 0 ] || rc=5
  [ "$(cat "$chk"/classes*.dex | strings -a | grep -c 'Start apply')" -gt 0 ] || rc=5
  # 0435
  [ "$(cat "$chk"/classes*.dex | strings -a | grep -c 'Quit game: ending the app process')" -gt 0 ] || rc=5
  # 0451, 0452
  echo "0451: 'the target's swizzle' in libbbgpu.so $(strings -a out/bionic/lib/libbbgpu.so | grep -c "the target's swizzle"); 0452: 'Frame generation (experimental)' in classes.dex $(cat "$chk"/classes*.dex | strings -a | grep -c 'Frame generation (experimental)'), 'Menu button' $(cat "$chk"/classes*.dex | strings -a | grep -c 'Menu button') (each expected >0)" | tee -a "$REPORT"
  [ "$(strings -a out/bionic/lib/libbbgpu.so | grep -c "the target's swizzle")" -gt 0 ] || rc=5
  [ "$(cat "$chk"/classes*.dex | strings -a | grep -c 'Frame generation (experimental)')" -gt 0 ] || rc=5
  [ "$(cat "$chk"/classes*.dex | strings -a | grep -c 'Menu button')" -gt 0 ] || rc=5
  # 0453
  echo "0453: 'greyPaint' in classes.dex $(cat "$chk"/classes*.dex | strings -a | grep -c greyPaint) (expected >0)" | tee -a "$REPORT"
  [ "$(cat "$chk"/classes*.dex | strings -a | grep -c greyPaint)" -gt 0 ] || rc=5
fi
n454=$(grep -c 'DS3 port (0454)' "$HOME/ds3w/apk-check-test_1230b/bbport/run-bionic.sh" 2>/dev/null)
echo "0454 lines in the APK's run-bionic.sh (expected 1): $n454" | tee -a "$REPORT"
[ "${n454:-0}" = 1 ] || rc=5
nicon=$(unzip -Z1 "$OUT/ds3_apk_test_1230b.apk" 2>/dev/null | grep -c 'mipmap-.*ic_launcher')
echo "icon resources in the APK (expected >= 10): $nicon" | tee -a "$REPORT"
[ "${nicon:-0}" -ge 10 ] || rc=5
a=$OUT/ds3_apk_test_1230b.apk
lst=$(unzip -Z1 "$a" 2>/dev/null)
echo "0456: $(grep -c 'lib/arm64-v8a/libbbrecomp.so' <<<"$lst") libbbrecomp.so, $(grep -c '^assets/recomp/ds3/' <<<"$lst") ds3 inputs (expected 3), $(grep -c '^assets/recomp/variants/' <<<"$lst") variant files, CATALOG_HASH $(unzip -p "$a" assets/recomp/variants/CATALOG_HASH 2>/dev/null), VERSION: $(unzip -p "$a" assets/recomp/VERSION 2>/dev/null | tr '\n' ';')" | tee -a "$REPORT"
[ "$(grep -c 'lib/arm64-v8a/libbbrecomp.so' <<<"$lst")" = 1 ] || rc=5
[ "$(grep -c '^assets/recomp/ds3/' <<<"$lst")" = 3 ] || rc=5
acat=$(unzip -p "$a" assets/recomp/variants/CATALOG_HASH 2>/dev/null | tr -d '\n')
lcat=$(grep -o '"catalog_hash": *"[0-9a-f]*"' "$OUT/aot_ds3_o2_pgo_play_guard/libbbaot.json" 2>/dev/null | grep -o '[0-9a-f]\{16\}')
echo "catalog: APK $acat, play library aot_ds3_o2_pgo_play_guard $lcat (expected both f00297dedaabdb0a)" | tee -a "$REPORT"
[ "$acat" = f00297dedaabdb0a ] && [ "$lcat" = "$acat" ] || rc=5
[ "$(unzip -p "$a" 'classes*.dex' | grep -a -c 'BBR_DISPATCH_GUARD_BASE')" -gt 0 ] || rc=5
echo "0458: high scene 1280x720 lines in run-bionic.sh (expected 1 since 0480): $(grep -c 'ds3_p_scene=1280x720' "$HOME/ds3w/apk-check-test_1230b/bbport/run-bionic.sh"); 0457: SELECT in classes.dex $(unzip -p "$a" 'classes*.dex' | grep -a -c SELECT)" | tee -a "$REPORT"
[ "$(grep -c 'ds3_p_scene=1280x720' "$HOME/ds3w/apk-check-test_1230b/bbport/run-bionic.sh")" = 1 ] || rc=5
echo "0470: 'during a movie' in libbbgpu.so (expected >0): $(strings -a out/bionic/lib/libbbgpu.so | grep -c 'during a movie')" | tee -a "$REPORT"
[ "$(strings -a out/bionic/lib/libbbgpu.so | grep -c 'during a movie')" -gt 0 ] || rc=5
echo "0460: TU_DEBUG lines in run-bionic.sh (expected >0): $(grep -c 'TU_DEBUG=sysmem\|ds3_tu_debug' "$HOME/ds3w/apk-check-test_1230b/bbport/run-bionic.sh")" | tee -a "$REPORT"
[ "$(grep -c 'ds3_tu_debug' "$HOME/ds3w/apk-check-test_1230b/bbport/run-bionic.sh")" -gt 0 ] || rc=5
n461=$(tar -xzOf "$HOME/ds3w/apk-check-test_1230b/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c 'no efficiency cores')
echo "0461: 'no efficiency cores' in the APK's bb-probe (expected >0): $n461" | tee -a "$REPORT"
[ "${n461:-0}" -gt 0 ] || rc=5
n462=$(unzip -Z1 "$OUT/ds3_apk_test_1230b.apk" | grep -c 'assets/drivers/stable-turnip-V2.zip')
n479=$(unzip -Z1 "$OUT/ds3_apk_test_1230b.apk" | grep -c 'assets/drivers/Turnip_Gen8_V39_Patched.zip')
n479s=$(unzip -p "$OUT/ds3_apk_test_1230b.apk" assets/drivers/Turnip_Gen8_V39_Patched.zip | sha256sum | cut -c1-64)
n479d=$(unzip -p "$a" 'classes*.dex' | grep -a -c 'Turnip_Gen8_V39_Patched.zip')
echo "0479: Turnip_Gen8_V39_Patched.zip in the APK (expected 1): $n479, sha256 $n479s (expected bd457b30...); in classes.dex: $n479d; stable-turnip-V2.zip (expected 0): $n462" | tee -a "$REPORT"
[ "$n479" = 1 ] && [ "$n462" = 0 ] && [ "$n479s" = bd457b30f195cf93a334b5302c221b1b5cb59c79c485935decf95d560a38c8a2 ] && [ "${n479d:-0}" -gt 0 ] || rc=5
n463=$(grep -c 'ds3_gpu_kind' "$HOME/ds3w/apk-check-test_1230b/bbport/run-bionic.sh")
echo "0463: ds3_gpu_kind lines in run-bionic.sh (expected >0): $n463; adrenoNumber in classes.dex: $(unzip -p "$a" 'classes*.dex' | grep -a -c 'SG6275P')" | tee -a "$REPORT"
[ "${n463:-0}" -gt 0 ] || rc=5
n464=$(unzip -p "$a" 'classes*.dex' | grep -a -c 'swiped away')
echo "0464: 'swiped away' in classes.dex (expected >0): $n464" | tee -a "$REPORT"
[ "${n464:-0}" -gt 0 ] || rc=5
n465=$(grep -c 'DS3_DISCARD_KILL' "$HOME/ds3w/apk-check-test_1230b/bbport/run-bionic.sh")
echo "0465: DS3_DISCARD_KILL lines in run-bionic.sh (expected >0): $n465" | tee -a "$REPORT"
[ "${n465:-0}" -gt 0 ] || rc=5
n466=$(unzip -p "$a" 'classes*.dex' | grep -a -c 'Turnip flags (Adreno 8xx)')
echo "0466: 'Turnip flags (Adreno 8xx)' in classes.dex (expected >0): $n466" | tee -a "$REPORT"
[ "${n466:-0}" -gt 0 ] || rc=5
n467=$(strings -a out/bionic/lib/libbbgpu.so | grep -c 'not an Adreno 7xx (not measured there)')
echo "0467: frame list text in libbbgpu.so (expected >0): $n467" | tee -a "$REPORT"
n485=$(strings -a out/bionic/lib/libbbgpu.so | grep -c 'BB_CULL_STAGE_A')
echo "0485: BB_CULL_STAGE_A strings in libbbgpu.so (expected >0): $n485" | tee -a "$REPORT"
[ "${n485:-0}" -gt 0 ] || rc=5
n484=$(tar -xzOf "$HOME/ds3w/apk-check-test_1230b/assets/runtime.payload" bbport/bbport.default.ini 2>/dev/null | grep -c '^show_fps=0')
echo "0484: show_fps=0 in the payload's bbport.default.ini (expected 1): $n484" | tee -a "$REPORT"
[ "${n484:-0}" = 1 ] || rc=5
n490=$(unzip -p "$a" 'classes*.dex' | grep -a -c 'window not accelerated, 0490')
n490m=$(unzip -p "$a" AndroidManifest.xml | LC_ALL=C grep -a -c -P 'h\x00a\x00r\x00d\x00w\x00a\x00r\x00e\x00A\x00c\x00c\x00')  # UTF-16 in the binary manifest; 1210a has 0
echo "0490: 'window not accelerated, 0490' in classes.dex (expected >0): $n490; hardwareAccelerated in the binary manifest (expected >0): $n490m" | tee -a "$REPORT"
[ "${n490:-0}" -gt 0 ] && [ "${n490m:-0}" -gt 0 ] || rc=5
n491=$(unzip -p "$a" 'classes*.dex' | grep -a -c 'padConfirm')
echo "0491: padConfirm in classes.dex (expected >0): $n491" | tee -a "$REPORT"
[ "${n491:-0}" -gt 0 ] || rc=5
n375=$(strings -a out/bionic/lib/libbbgpu.so | grep -c -e DS3_PIPELINE_PREBUILD -e "Pipeline pre-build")
echo "0375: pre-build strings in libbbgpu.so (expected >0): $n375" | tee -a "$REPORT"
[ "${n375:-0}" -gt 0 ] || rc=5
nrec=$(tar -tzf "$HOME/ds3w/apk-check-test_1230b/assets/runtime.payload" 2>/dev/null | grep -c '^bbport/bionic/recipes/.*\.meta$')
echo "0501: recipe metas in the runtime archive (expected 405): $nrec" | tee -a "$REPORT"
[ "${nrec:-0}" -gt 0 ] || rc=5
nb=$(strings -a out/bionic/lib/libbbgpu.so | grep -c 'bundled recipe')
echo "0500 step 7: bundled-recipe strings in libbbgpu.so (expected >0): $nb" | tee -a "$REPORT"
[ "${nb:-0}" -gt 0 ] || rc=5
n505=$(strings -a out/bionic/lib/libbbgpu.so | grep -c 'nearest bundled recipe')
echo "0505: nearest-recipe strings in libbbgpu.so (expected >0): $n505; recipes in the archive: $(tar -tzf "$HOME/ds3w/apk-check-test_1230b/assets/runtime.payload" 2>/dev/null | grep -o '^bbport/bionic/recipes/[^/]*/' | sort -u | xargs)" | tee -a "$REPORT"
[ "${n505:-0}" -gt 0 ] || rc=5
n506=$(strings -a out/bionic/lib/libbbgpu.so | grep -c 'BB_LOAD_PACE_FLOOR_MB')
echo "0506: pacer floor strings in libbbgpu.so (expected >0): $n506" | tee -a "$REPORT"
[ "${n506:-0}" -gt 0 ] || rc=5
n507=$(strings -a out/bionic/lib/libbbgpu.so | grep -c 'BB_LOAD_UPLOAD_SPARE_MB')
echo "0507: spare budget strings in libbbgpu.so (expected >0): $n507" | tee -a "$REPORT"
[ "${n507:-0}" -gt 0 ] || rc=5
n508=$(grep -c 'BB_LOAD_UPLOAD_SPARE_MB 0 # 0508' "$HOME/ds3w/apk-check-test_1230b/bbport/run-bionic.sh")
echo "0508: spare/floor off lines for low and standard in run-bionic.sh (expected 2): $n508" | tee -a "$REPORT"
[ "${n508:-0}" = 2 ] || rc=5
n509=$(strings -a out/bionic/lib/libbbgpu.so | grep -c 'BB_SCALEBUF_ALPHA')
echo "0509: scale-buffer alpha strings in libbbgpu.so (expected >0): $n509" | tee -a "$REPORT"
[ "${n509:-0}" -gt 0 ] || rc=5
n510=$(strings -a out/bionic/lib/libbbgpu.so | grep -c 'BB_RO_MERGE')
echo "0510: read-only merge strings in libbbgpu.so (expected >0): $n510" | tee -a "$REPORT"
[ "${n510:-0}" -gt 0 ] || rc=5
n511a=$(tar -xzOf "$HOME/ds3w/apk-check-test_1230b/assets/runtime.payload" bbport/bionic/bin/bb-probe 2>/dev/null | strings -a | grep -c 'DS3_PARTICLES')
n511b=$(unzip -p "$OUT/ds3_apk_test_1230b.apk" 'classes*.dex' | grep -a -c 'ctrl_particles')
n511c=$(grep -c 'BB_SCALEBUF_ALPHA=1' "$HOME/ds3w/apk-check-test_1230b/bbport/run-bionic.sh")
echo "0511: DS3_PARTICLES in bb-probe $n511a, ctrl_particles in classes.dex $n511b, BB_SCALEBUF_ALPHA=1 in run-bionic.sh $n511c (each expected >0)" | tee -a "$REPORT"
{ [ "${n511a:-0}" -gt 0 ] && [ "${n511b:-0}" -gt 0 ] && [ "${n511c:-0}" -gt 0 ]; } || rc=5
a=$OUT/ds3_apk_test_1230b.apk
n520=$(unzip -p "$a" 'classes*.dex' | grep -a -c 'Unsupported game build')
n521=$(tar -xzOf "$HOME/ds3w/apk-check-test_1230b/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c 'moved blocks, %d struct offsets')
n522=$(unzip -p "$a" 'classes*.dex' | grep -a -c 'DS3_BUILD_MAP')
n523=$(unzip -p "$a" 'classes*.dex' | grep -a -c 'ebootChanged')
nmap=$(unzip -Z1 "$a" | grep -c 'recomp/builds/0b1b913d716014f5eab596a5c0ae6b5db1361c53a557575487f27ccd83bb3c1e/runtime.map')
ncat=$(unzip -Z1 "$a" | grep -c 'recomp/builds/0b1b913d716014f5eab596a5c0ae6b5db1361c53a557575487f27ccd83bb3c1e/variants/CATALOG_HASH')
echo "0520 $n520, 0521 $n521, 0522 $n522, 0523 $n523, 1.03 map $nmap, catalog hash $ncat (each expected >0)" | tee -a "$REPORT"
for v in "$n520" "$n521" "$n522" "$n523" "$nmap" "$ncat"; do [ "${v:-0}" -gt 0 ] || rc=5; done
icons=$(python3 -I "$WT/tools/release/check_apk_icons.py" "$a" 2>&1); irc=$?
echo "0538: $icons" | tee -a "$REPORT"
[ $irc = 0 ] || rc=5
padt=$(bash "$WT/tests/pad/run.sh" ~/ds3w/bb-android 2>&1); prc=$?
echo "0540: $padt" | tee -a "$REPORT"
[ $prc = 0 ] || rc=6
if unzip -p "$a" assets/runtime.payload | tar -xzO --wildcards "*libbbgpu.so" | grep -ca "Zero render area" > /dev/null; then echo "0541: in the packed libbbgpu.so" | tee -a "$REPORT"; else echo "0541: NOT in the packed libbbgpu.so" | tee -a "$REPORT"; rc=7; fi
n542=$(grep -c 'PAD\[id\] != null && hit(id' tools/android/frontend/src/com/lazaer/ds3/Ds3TouchControls.java)
echo "0542: the null check in the built tree's Ds3TouchControls.java (expected 1): $n542" | tee -a "$REPORT"
[ "$n542" = 1 ] || rc=8
n544=$(unzip -p "$a" assets/runtime.payload | tar -xzO --wildcards "*libbbgpu.so" | grep -ca "Image list: room for")
echo "0544: 'Image list: room for' in the packed libbbgpu.so (expected >0): $n544" | tee -a "$REPORT"
[ "${n544:-0}" -gt 0 ] || rc=9
# 0547: the two defaults in the packed run-bionic.sh (class_defaults_test.sh above runs its 8xx cases), and nothing of 0543, 0545
rb=$HOME/ds3w/apk-check-test_1230b/bbport/run-bionic.sh
n547=$(grep -c '^        8) ds3_def_cpu=1 ds3_def_cull_more=1 ;;\|copy destinations as shadows (Adreno 8xx;' "$rb")
echo "0547: 8xx default lines in the packed run-bionic.sh (expected 2): $n547" | tee -a "$REPORT"
[ "${n547:-0}" = 2 ] || rc=10
grep -q '^class_defaults_test: 52 of 52 ' "$HOME/ds3w/apk-check-test_1230b/class_defaults_test.txt" || { echo "0547: class_defaults_test.sh did not pass all 52 cases" | tee -a "$REPORT"; rc=10; }
nout=$(grep -c '^054[35]-' .ds3_patches_applied)
echo "0543, 0545 in the built tree's list (expected 0): $nout" | tee -a "$REPORT"
[ "$nout" = 0 ] || rc=10
# 0546: its start lines in the two packed binaries (as in 1227u); 0548: the code's defaults off in the built tree, Auto on class 7 in the
# packed run-bionic.sh, and the class defaults test in bash too; 0552: the presets' shadow levels from the tree, its text in the dex
chk=$HOME/ds3w/apk-check-test_1230b
n546a=$(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/lib/libbbgpu.so | strings -a | grep -c -E 'BB_PREP_WAKE_ONE=%d|BB_COPYFILTER_EXACT_DROP=%d|BB_PUSH_HASH_WORDS=%d')
n546b=$(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c -E 'BB_MUTEX_SPIN_US=%ld|BB_PACER_RET_DIRECT=%d')
echo "0546: start lines in the packed libbbgpu.so (expected 3): $n546a, in bb-probe (expected 2): $n546b" | tee -a "$REPORT"
[ "$n546a" = 3 ] && [ "$n546b" = 2 ] || rc=11
n548a=$(cat gpu/shadps4/video_core/renderer_vulkan/vk_{copy_filter,draw_prep,instance}.cpp src/runtime_{mutex,pacer}.c | grep -c 'DS3 port (0548): unset: ')
n548b=$(grep -c 'CPU cuts (Adreno 7xx;' "$rb")
echo "0548: switches off when unset in the built tree (expected 5): $n548a; Auto line in the packed run-bionic.sh (expected 1): $n548b" | tee -a "$REPORT"
[ "$n548a" = 5 ] && [ "$n548b" = 1 ] || rc=12
grep -q '^class_defaults_test: 52 of 52 ' "$chk/class_defaults_test_bash.txt" || { echo "0548: class_defaults_test.sh did not pass all 52 cases in bash" | tee -a "$REPORT"; rc=12; }
bash "$WT/tools/host_tests/preset_shadows_test.sh" "$SRC" > "$chk/preset_shadows_test.txt" 2>&1; prc=$?
n552=$(unzip -p "$OUT/ds3_apk_test_1230b.apk" 'classes*.dex' | grep -a -c 'all with GSR 2 at 30 FPS')
echo "0552: preset_shadows_test.sh on the patched tree: exit $prc ($(tail -1 "$chk/preset_shadows_test.txt")); its preset text in classes.dex (expected 1): $n552" | tee -a "$REPORT"
{ [ "$prc" = 0 ] && [ "$n552" -ge 1 ]; } || rc=10
n554=$(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/bin/bb-probe | strings -a | grep -c 'Quality: local light shadows %s')
n554d=$(unzip -p "$OUT/ds3_apk_test_1230b.apk" 'classes*.dex' | strings -a | grep -c -E 'ctrl_local_shadows|github.com/Lazaer-YZY/ds3-recomp$')
echo "0554: its line in the packed bb-probe (expected 1): $n554; 0553 + 0554 names in classes.dex (expected 2 or more): $n554d" | tee -a "$REPORT"
{ [ "$n554" = 1 ] && [ "$n554d" -ge 2 ]; } || rc=13
n556=$(tar -xzOf "$chk/assets/runtime.payload" bbport/bionic/lib/libbbgpu.so | strings -a | grep -c 'Page guard (0556')
echo "0556: its start line in the packed libbbgpu.so (expected 1): $n556" | tee -a "$REPORT"
[ "$n556" = 1 ] || rc=14
echo "build_test_1230b rc $rc"
exit $rc
