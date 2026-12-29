# DS3 Recomp: Dark Souls III (PS4) running natively on Android

An unofficial, fan-made port of the PS4 version of Dark Souls III to Android handhelds and phones. The game's x86-64 code is **statically recompiled** to native arm64 code, the PS4 system libraries are implemented on the host, and the game's GNM/GCN graphics are translated to Vulkan, running on the open-source Turnip driver on Snapdragon (Adreno) GPUs.

It is not an emulator running the game in a loop of interpretation: the game's code is compiled ahead of time, once, on the phone itself.

> **Built on the Bloodborne Android port.** This project exists because of [ducvd89](https://github.com/ducvd89)'s [Bloodborne-Android](https://github.com/ducvd89/Bloodborne-Android) (the Android app, runtime and renderer) and [Bloodborne Android Rebuild Tool](https://github.com/ducvd89/Bloodborne-android-rebuild-tool) (the static recompiler), which in turn build on [shadPS4](https://github.com/shadps4-emu/shadPS4). DS3 Recomp is a modified version of them, adapted to Dark Souls III. It is not the original, nor an official release of it. Full credits in [NOTICE.md](NOTICE.md).

![Dark Souls III on the AYN Thor: Lothric Castle from the High Wall](media/thor_lothric_castle.jpg)

> **v0.5.3: playable now, and getting better fast.** Grab the APK from [Releases](https://github.com/Lazaer-YZY/ds3-recomp/releases), give it a go on your phone, and tell us how it runs: every report from a new device helps the next build.
>
> **You need your own copy of the game.** This project contains no game files and never will. You supply your own PS4 dump or PKGs of Dark Souls III (CUSA07439, version 01.00, or 1.15 with the 01.03 update).

## Install (v0.5.3)

1. On a phone with a Snapdragon (Adreno) GPU, install the APK from [Releases](https://github.com/Lazaer-YZY/ds3-recomp/releases). Android may warn that the app "was built for an older version of Android". That is expected (it targets API 28 on purpose); tap **Install anyway**. Updating from an earlier version keeps your saves and settings.
2. Copy your own DS3 PKGs (base game, and the 01.03 update for game 1.15 if you want it) or an extracted dump folder (with `eboot.bin` and `sce_module/`) to the phone or to an SD card. A dump in `DS3/CUSA07439` at the top of the phone storage or the card is found by itself.
3. Open the app and choose **Install from PKG…** (it can install to the SD card) or the dump folder.
4. The first start builds the game's native code on the phone, once. It takes about 15-20 minutes; keep the phone charging and the app open. The first game start also prepares most of the game's shaders in a few seconds (recipes for Adreno 6xx and 7xx; other Adreno GPUs take the closest one), so far fewer stutter the first time you see an area.
5. Pick the game's language when asked (English, German, French, Italian, Spanish, Polish or Russian; it can be changed later in Menu → Game). Then play. Settings are in the in-game Menu (Back, or Select + Start).

## Only tested on Snapdragon (Adreno) GPUs

| GPU | Device tested | State |
|---|---|---|
| **Adreno 7xx** | AYN Thor (Adreno 740) | Main target. Holds a steady 30 fps on Medium; 40-58 fps with the 60 fps cap (see [Benchmarks](#benchmarks)). Goal: 40+ fps with 1% lows above 30. |
| **Adreno 6xx** | Samsung Galaxy S10 (Adreno 640) | Runs at a reduced internal resolution (360p, temporal upscaling to 720p), around 20 fps today. Goal: 30 fps. |
| **Adreno 8xx** | Samsung Galaxy S25 (Adreno 830) | Early. Runs with a bundled Turnip Gen8 driver. About 43 fps from cold at Medium, but the phone throttles its GPU under sustained load (about 28 fps after 5-10 min). |
| Mali, Xclipse, PowerVR, others | none | **Not tested, not expected to work.** The renderer relies on Turnip, Mesa's Vulkan driver for Adreno. |

Other Adreno phones may well work: if you have one, please try it and [tell us](https://github.com/Lazaer-YZY/ds3-recomp/issues/new) your phone, GPU and fps.

**Mali-G720 (community project):** [DS3 Recomp for Mali-G720](https://github.com/Grintustop/ds3-recomp-mali-g720/tree/g720-stable) by Grintustop is an experimental driver pack for the POCO X7 Pro. It is not part of this project and we have not tested it; please report problems with it there.

## Benchmarks

AYN Thor (Adreno 740, 12 GB), Medium preset as in v0.2: 960x540 rendered and upscaled to 720p with Snapdragon GSR 2, ambient occlusion and reflections Low. Each scene is a scripted run of the same save (standing, camera turns, a 3-minute fight, a walk through Firelink Shrine and back). Measured 2026-12-09.

| Scene | 30 fps cap: mean fps | 1% low | power | 60 fps cap: mean fps | 1% low | power |
|---|---|---|---|---|---|---|
| Cemetery of Ash, standing | 29.9 | 29.6 | 8.6 W | 40.6 | 34.6 | 11.8 W |
| Firelink vista, standing | 29.9 | 29.7 | 8.6 W | 43.2 | 32.4 | 11.7 W |
| Firelink vista, full camera turn | 29.9 | 29.6 | 8.7 W | 42.3 | 30.3 | 11.5 W |
| Cemetery of Ash, 3-minute fight | 29.9 | 29.6 | 7.2 W | 58.3 | 43.6 | 11.1 W |
| Into Firelink Shrine and back (with area loads) | 29.5 | 23.4 | 7.4 W | 54.6 | 27.6 | 10.5 W |

<sub>Mean fps over 5-second windows; 1% low = 1000 / the mean of the windows' 99th-percentile frame times. At the 30 cap the Thor runs about 15 C cooler than at 60 (CPU ~76-81 C vs ~94 C). The 60 fps runs are GPU-bound in the heavy views. Power is the whole device with the screen on, sampled every 2 s; the Thor was on its charger, so it is the charger's input minus what went into the battery (indicative: not measured on battery).</sub>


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

<sub>AYN Thor (Adreno 740), recorded 2026-12-08 on the Medium preset: 960x540 rendered, upscaled with Snapdragon GSR 2, 30 fps cap. The overlay at the top right is the optional frame-rate counter. Bottom row: the Galaxy S10 (Adreno 640) at its lower internal resolution.</sub>

### The in-game Menu

Every setting is in the Menu, which opens over the game and works with a controller or touch.

| | |
|---|---|
| ![Menu: Quality tab](media/menu_quality.jpg) | ![Menu: Image tab](media/menu_image.jpg) |

## Features

- **Native code built on the phone:** the first start recompiles the game's code for your phone, once (about 15-20 minutes on a Galaxy S10). After that the game starts directly.
- **Install from PKG** in the app, or point it at an extracted dump folder, on the phone storage or an SD card.
- **Game versions 01.00 and 1.15** (the 01.03 update), each with all the port's settings and fixes; any other build is named in a one-time message.
- **Shaders prepared ahead:** bundled shader recipes (Adreno 740 and Adreno 640; other Adreno GPUs take the closest) let the phone build most of the game's shaders on the first start instead of mid-play.
- **Low / Medium / High presets** chosen by GPU class (Adreno 6xx / 7xx / 8xx), with every setting adjustable in the in-game Menu: resolution, temporal upscaling, frame cap, shadows, torch and lamp shadows (off on Low and Medium), ambient occlusion, reflections, bloom and glow (off on Low and Medium), half-resolution particles (Half on Low and Medium) and more.
- **Controller support** with menus that follow the game's own conventions, plus an on-screen touch controller.
- **Dual-screen companion HUD** on two-screen handhelds.
- **Bundled GPU drivers:** Turnip builds chosen per Adreno generation, installed automatically.
- **Game language:** the game's text in any of the seven languages on the disc, chosen at first start or in the Menu.
- Save backup and restore, log reports for bug reports.

## How it works

| Part | What it does |
|---|---|
| Recompiler | Translates the game's x86-64 code to arm64 ahead of time, with the memory-ordering handling that ARM needs. Based on the Bloodborne Android rebuild tool, with the DS3 changes in [`patches/rebuild-tool`](patches/rebuild-tool). |
| Runtime | Implements the PS4 system libraries the game calls on the host (Android/bionic). |
| Renderer | Translates GNM command buffers and GCN shaders to Vulkan, derived from shadPS4 via Bloodborne-Android, with DS3-specific performance work (culling, pass merging, reduced-precision targets where the difference is not visible). |
| Android app | Game setup, PKG installer, on-phone native-code build, settings Menu, second-screen HUD. |

The full source of the changes is in this repository as patch series against pinned upstream commits ([`upstream/PINS.txt`](upstream/PINS.txt)). See [BUILDING.md](BUILDING.md).

## Help us improve it

The fastest way to make this better is more people playing it. If you try it:

- Tell us your phone, GPU, preset and roughly what fps you see, good or bad, in an [issue](https://github.com/Lazaer-YZY/ds3-recomp/issues/new). The Menu's report button saves the logs to attach.
- Spotted a glitch? A screenshot and where it happened is plenty.

Rough edges we already know about and are working on: occasional short hitches and longer ones on area loads ([#4](https://github.com/Lazaer-YZY/ds3-recomp/issues/4)), a couple of rare visual glitches ([#3](https://github.com/Lazaer-YZY/ds3-recomp/issues/3), [#2](https://github.com/Lazaer-YZY/ds3-recomp/issues/2)), and Adreno 8xx phones slowing down when they get hot.

## Status and plans

- Play-tested through the opening areas (Cemetery of Ash, Firelink Shrine, High Wall of Lothric) on the AYN Thor and the Galaxy S10.
- Current work: performance toward the goals in the table above, and Adreno 8xx stability.
- v0.5.3 (2026-12-29): a switch for the shadows of torches, lamps and bonfires, off by default on Low and Medium (Firelink Shrine 52 to 56 fps on the AYN Thor); lighter sun shadows by default (Middle on Medium and High, Low on Low), and Shadows can be turned off.
- v0.5.2 (2026-12-28): on Adreno 8xx (Snapdragon 8 Elite), two GPU savings already on by default on Adreno 7xx are now on by default too: about 3% less GPU work per frame on the Galaxy S25, same picture.
- v0.5.1 (2026-12-28): fixes a crash when very many textures are loaded, and a crash when two fingers touch the same on-screen stick.
- v0.5 (2026-12-22): the right buttons on more controllers, our own app icon, Medium as the Auto preset on Adreno 8xx, optional drag-to-look camera, Fill screen on by default.
- v0.4 (2026-12-12): game 1.15 (the 01.03 update) supported, fewer stutters while the game streams, half-resolution particles, shader recipes for Adreno 6xx too.
- v0.3 (2026-12-11): the game on an SD card, Bloom and glow setting (off on Low and Medium), shaders prepared ahead on the AYN Thor, FPS counter off by default, Menu fixes.
- v0.2 (2026-12-09): new Medium and High presets, game language choice.
- v0.1 (2026-12-08): the first public build.

## Legal

Dark Souls III is © Bandai Namco Entertainment Inc. / © FromSoftware, Inc. This project is not affiliated with or endorsed by them, or by Sony Interactive Entertainment. It contains no game code, assets or keys. You must own the game and dump it from your own console.

This is a modified version of the projects listed in [NOTICE.md](NOTICE.md). It is not the original Bloodborne-Android or Bloodborne Android Rebuild Tool, nor an official release of either. Licensed under the GNU GPL, version 3 or later ([LICENSE](LICENSE)), with the additional terms that come with the rebuild tool ([`patches/rebuild-tool/ADDITIONAL_TERMS.md`](patches/rebuild-tool/ADDITIONAL_TERMS.md)).
