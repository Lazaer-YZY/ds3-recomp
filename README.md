# DS3 Recomp: Dark Souls III (PS4) running natively on Android

An unofficial, fan-made port of the PS4 version of Dark Souls III to Android handhelds and phones. The game's x86-64 code is **statically recompiled** to native arm64 code, the PS4 system libraries are implemented on the host, and the game's GNM/GCN graphics are translated to Vulkan, running on the open-source Turnip driver on Snapdragon (Adreno) GPUs.

It is not an emulator running the game in a loop of interpretation: the game's code is compiled ahead of time, once, on the phone itself.

![Dark Souls III on the AYN Thor: High Wall of Lothric rooftops](media/thor_highwall_rooftops.jpg)

> **Work in progress.** It is playable on the developer's own devices, but rough edges remain. There is no public download yet.
>
> **You need your own copy of the game.** This project contains no game files and never will. You supply your own PS4 dump or PKGs of Dark Souls III (CUSA07439, version 01.00).

## Only tested on Snapdragon (Adreno) GPUs

| GPU | Device tested | State |
|---|---|---|
| **Adreno 7xx** | AYN Thor (Adreno 740) | Main target. Native 720p, roughly 33-45 fps depending on preset and scene. Goal: 40+ fps with 1% lows above 30. |
| **Adreno 6xx** | Samsung Galaxy S10 (Adreno 640) | Runs at a reduced internal resolution (360p, temporal upscaling to 720p), around 20 fps today. Goal: 30 fps. |
| **Adreno 8xx** | Samsung Galaxy S25 (Adreno 830) | Early. Runs with a bundled Turnip Gen8 driver. About 43 fps from cold at Medium, but the phone throttles its GPU under sustained load (about 28 fps after 5-10 min). |
| Mali, Xclipse, PowerVR, others | none | **Not tested, not expected to work.** The renderer relies on Turnip, Mesa's Vulkan driver for Adreno. |

Other Adreno phones may work. Expect bugs; reports from other devices are welcome as issues.

## Dual screen (AYN Thor and other two-screen handhelds)

On a dual-screen handheld such as the AYN Thor, the second screen becomes a live companion display: health, FP and stamina with exact numbers, level, the equipped items, the Estus count and the souls, all drawn in the game's own style from the game's own art.

![Top and bottom screens of the AYN Thor](media/thor_dual_screen.jpg)

<sub>Top: the game. Bottom: the second-screen HUD. The two images were captured at different moments, which is why the Estus and soul counts differ.</sub>

<p align="center"><img src="media/second_screen_hud.gif" alt="The second-screen HUD updating live: title, then the in-game status and equipment" width="620"></p>

## Gameplay

<p align="center">
  <img src="media/highwall_arrival.gif" alt="Arriving at the High Wall of Lothric" width="640">
  <img src="media/firelink_shrine.gif" alt="Firelink Shrine" width="640">
</p>

| | |
|---|---|
| ![High Wall bonfire](media/thor_highwall_bonfire.jpg) | ![Firelink Shrine](media/thor_firelink_shrine.jpg) |
| ![High Wall towers](media/thor_highwall_towers.jpg) | ![High Wall tower](media/thor_highwall_tower.jpg) |
| ![Galaxy S10: opening cinematic](media/s10_intro_cinematic.jpg) | ![Galaxy S10: High Wall](media/s10_highwall.jpg) |

<sub>Thor screenshots at native 720p (the overlay at the top right is the optional frame-rate counter). Bottom row: the Galaxy S10 at its lower internal resolution.</sub>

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

## Status and plans

- Play-tested through the opening areas (Cemetery of Ash, Firelink Shrine, High Wall of Lothric) on the AYN Thor and the Galaxy S10.
- Current work: performance toward the goals in the table above, and Adreno 8xx stability.
- A public test build will follow once it is ready for other people's phones.

## Legal

Dark Souls III is © Bandai Namco Entertainment Inc. / © FromSoftware, Inc. This project is not affiliated with or endorsed by them, or by Sony Interactive Entertainment. It contains no game code, assets or keys. You must own the game and dump it from your own console.

This is a modified version of the projects listed in [NOTICE.md](NOTICE.md). It is not the original Bloodborne-Android or Bloodborne Android Rebuild Tool, nor an official release of either. Licensed under the GNU GPL, version 3 or later ([LICENSE](LICENSE)), with the additional terms that come with the rebuild tool ([`patches/rebuild-tool/ADDITIONAL_TERMS.md`](patches/rebuild-tool/ADDITIONAL_TERMS.md)).
