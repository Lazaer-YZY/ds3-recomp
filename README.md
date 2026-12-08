# DS3 Recomp: Dark Souls III (PS4) running natively on Android

An unofficial, fan-made port of the PS4 version of Dark Souls III to Android handhelds and phones. The game's x86-64 code is **statically recompiled** to native arm64 code, the PS4 system libraries are implemented on the host, and the game's GNM/GCN graphics are translated to Vulkan, running on the open-source Turnip driver on Snapdragon (Adreno) GPUs.

It is not an emulator running the game in a loop of interpretation: the game's code is compiled ahead of time, once, on the phone itself.

> **Built on the Bloodborne Android port.** This project exists because of [ducvd89](https://github.com/ducvd89)'s [Bloodborne-Android](https://github.com/ducvd89/Bloodborne-Android) (the Android app, runtime and renderer) and [Bloodborne Android Rebuild Tool](https://github.com/ducvd89/Bloodborne-android-rebuild-tool) (the static recompiler), which in turn build on [shadPS4](https://github.com/shadps4-emu/shadPS4). DS3 Recomp is a modified version of them, adapted to Dark Souls III. It is not the original, nor an official release of it. Full credits in [NOTICE.md](NOTICE.md).

![Dark Souls III on the AYN Thor: Lothric Castle from the High Wall](media/thor_lothric_castle.jpg)

> **Work in progress: v0.1 preview.** Playable on the developer's own devices, with rough edges (see [Known issues](#known-issues)). Download: [Releases](https://github.com/Lazaer-YZY/ds3-recomp/releases).
>
> **You need your own copy of the game.** This project contains no game files and never will. You supply your own PS4 dump or PKGs of Dark Souls III (CUSA07439, version 01.00).

## Install (v0.1)

1. On a phone with a Snapdragon (Adreno) GPU, install the APK from [Releases](https://github.com/Lazaer-YZY/ds3-recomp/releases). Android may warn that the app "was built for an older version of Android". That is expected (it targets API 28 on purpose); tap **Install anyway**.
2. Copy your own DS3 PKGs (base game and update) or an extracted dump folder (with `eboot.bin` and `sce_module/`) to the phone.
3. Open the app and choose **Install from PKG…** or the dump folder.
4. The first start builds the game's native code on the phone, once. It takes about 15-20 minutes; keep the phone charging and the app open.
5. Play. Settings are in the in-game Menu (Back, or Select + Start).

## Only tested on Snapdragon (Adreno) GPUs

| GPU | Device tested | State |
|---|---|---|
| **Adreno 7xx** | AYN Thor (Adreno 740) | Main target. Native 720p, roughly 33-45 fps depending on preset and scene. Goal: 40+ fps with 1% lows above 30. |
| **Adreno 6xx** | Samsung Galaxy S10 (Adreno 640) | Runs at a reduced internal resolution (360p, temporal upscaling to 720p), around 20 fps today. Goal: 30 fps. |
| **Adreno 8xx** | Samsung Galaxy S25 (Adreno 830) | Early. Runs with a bundled Turnip Gen8 driver. About 43 fps from cold at Medium, but the phone throttles its GPU under sustained load (about 28 fps after 5-10 min). |
| Mali, Xclipse, PowerVR, others | none | **Not tested, not expected to work.** The renderer relies on Turnip, Mesa's Vulkan driver for Adreno. |

Other Adreno phones may work. Expect bugs; reports from other devices are welcome as issues.

## Dual screen (AYN Thor and other two-screen handhelds)

On a dual-screen handheld such as the AYN Thor, the second screen becomes a live companion display: health, FP and stamina with exact numbers, level, the equipped items, the Estus count and the souls, all drawn in the game's own style from the game's own art. The game's own HUD can then be hidden, which leaves the main screen clear.

<p align="center">
  <img src="media/dual_gundyr.gif" alt="Both Thor screens during the Iudex Gundyr fight" width="420">
  <img src="media/dual_bonfire_lit.gif" alt="Both Thor screens: boss defeated, bonfire lit, health refilled on the second screen" width="420">
</p>
<p align="center">
  <img src="media/dual_castle.gif" alt="Both Thor screens: Lothric Castle from the High Wall" width="420">
  <img src="media/dual_wyvern.gif" alt="Both Thor screens: the wyvern on the High Wall" width="420">
</p>

<sub>Both screens recorded at the same moment on the AYN Thor and stacked as they sit on the device: the game on top, the second-screen HUD below.</sub>

**Video:** [two-screen gameplay trailer, 1.5 min](media/thor_dual_screen_trailer.mp4) (gameplay only: Cemetery of Ash, Iudex Gundyr, the Firelink Shrine bonfire, High Wall of Lothric, the Menu).

| | |
|---|---|
| ![Both screens: Lothric Castle](media/dual_castle.jpg) | ![Both screens: at the bonfire](media/dual_bonfire.jpg) |
| ![Both screens: Iudex Gundyr](media/dual_gundyr.jpg) | ![Both screens: the wyvern](media/dual_wyvern.jpg) |

## Gameplay

<p align="center">
  <img src="media/highwall_exit.gif" alt="Stepping out onto the High Wall of Lothric" width="560">
  <img src="media/highwall_fight.gif" alt="Fighting hollows on the High Wall of Lothric" width="560">
</p>

| | |
|---|---|
| ![The wyvern on the High Wall](media/thor_wyvern.jpg) | ![Iudex Gundyr](media/thor_iudex_gundyr.jpg) |
| ![High Wall of Lothric ramparts](media/thor_high_wall_ramparts.jpg) | ![Heir of Fire Destroyed](media/thor_gundyr_defeated.jpg) |
| ![Firelink Shrine](media/thor_firelink_shrine.jpg) | ![The Firelink Shrine bonfire](media/thor_firelink_bonfire.jpg) |
| ![High Wall bonfire](media/thor_high_wall_bonfire.jpg) | ![Opening cinematic: Lothric](media/thor_intro_lothric.jpg) |
| ![Galaxy S10: opening cinematic](media/s10_intro_cinematic.jpg) | ![Galaxy S10: High Wall](media/s10_highwall.jpg) |

<sub>AYN Thor (Adreno 740), recorded 2026-12-08 on the Medium preset: 960x540 rendered, upscaled with Snapdragon GSR 2, 30 fps cap. Over about 7 minutes of play, the recordings average 29.6-29.8 fps against the 30 cap, with 1% lows of 15-17 fps (see Known issues). The overlay at the top right is the optional frame-rate counter. Bottom row: the Galaxy S10 (Adreno 640) at its lower internal resolution.</sub>

### The in-game Menu

Every setting is in the Menu, which opens over the game and works with a controller or touch.

| | |
|---|---|
| ![Menu: Quality tab](media/menu_quality.jpg) | ![Menu: Image tab](media/menu_image.jpg) |

## Features

- **Native code built on the phone:** the first start recompiles the game's code for your phone, once (about 15-20 minutes on a Galaxy S10). After that the game starts directly.
- **Install from PKG** in the app, or point it at an extracted dump folder.
- **Low / Medium / High presets** chosen by GPU class (Adreno 6xx / 7xx / 8xx), with every setting adjustable in the in-game Menu: resolution, temporal upscaling, frame cap, shadows, ambient occlusion, reflections and more.
- **Controller support** with menus that follow the game's own conventions, plus an on-screen touch controller.
- **Dual-screen companion HUD** on two-screen handhelds.
- **Bundled GPU drivers:** Turnip builds chosen per Adreno generation, installed automatically.
- Save backup and restore, log reports for bug reports.

## How it works

| Part | What it does |
|---|---|
| Recompiler | Translates the game's x86-64 code to arm64 ahead of time, with the memory-ordering handling that ARM needs. Based on the Bloodborne Android rebuild tool, with the DS3 changes in [`patches/rebuild-tool`](patches/rebuild-tool). |
| Runtime | Implements the PS4 system libraries the game calls on the host (Android/bionic). |
| Renderer | Translates GNM command buffers and GCN shaders to Vulkan, derived from shadPS4 via Bloodborne-Android, with DS3-specific performance work (culling, pass merging, reduced-precision targets where the difference is not visible). |
| Android app | Game setup, PKG installer, on-phone native-code build, settings Menu, second-screen HUD. |

The full source of the changes is in this repository as patch series against pinned upstream commits ([`upstream/PINS.txt`](upstream/PINS.txt)). See [BUILDING.md](BUILDING.md).

## Known issues

The footage above shows the parts that work. These are being worked on:

- [#4](https://github.com/Lazaer-YZY/ds3-recomp/issues/4) Stutter: short frame-time hitches in gameplay (1% lows of 15-17 fps at a 30 fps cap), and longer ones when entering areas.
- [#3](https://github.com/Lazaer-YZY/ds3-recomp/issues/3) A stretched black polygon on the Cemetery of Ash cliff path.
- [#2](https://github.com/Lazaer-YZY/ds3-recomp/issues/2) Now and then one frame is drawn as a corrupted pattern (Menu tab switches, and once in gameplay); the Quit dialog is drawn over the title screen.
- [#1](https://github.com/Lazaer-YZY/ds3-recomp/issues/1) Menu: the controller's X button does not activate Quit (touch works).
- Adreno 8xx phones throttle under sustained load (see the GPU table above).

Found something else? [Open an issue](https://github.com/Lazaer-YZY/ds3-recomp/issues/new) with your phone, GPU and what you saw.

## Status and plans

- Play-tested through the opening areas (Cemetery of Ash, Firelink Shrine, High Wall of Lothric) on the AYN Thor and the Galaxy S10.
- Current work: performance toward the goals in the table above, and Adreno 8xx stability.
- v0.1 (2026-12-08) is the first public preview build.

## Legal

Dark Souls III is © Bandai Namco Entertainment Inc. / © FromSoftware, Inc. This project is not affiliated with or endorsed by them, or by Sony Interactive Entertainment. It contains no game code, assets or keys. You must own the game and dump it from your own console.

This is a modified version of the projects listed in [NOTICE.md](NOTICE.md). It is not the original Bloodborne-Android or Bloodborne Android Rebuild Tool, nor an official release of either. Licensed under the GNU GPL, version 3 or later ([LICENSE](LICENSE)), with the additional terms that come with the rebuild tool ([`patches/rebuild-tool/ADDITIONAL_TERMS.md`](patches/rebuild-tool/ADDITIONAL_TERMS.md)).
