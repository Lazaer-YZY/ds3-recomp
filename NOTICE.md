# Notices and credits

**First and foremost: the Bloodborne Android port by ducvd89.** DS3 Recomp is built directly on [Bloodborne-Android](https://github.com/ducvd89/Bloodborne-Android) and the [Bloodborne Android Rebuild Tool](https://github.com/ducvd89/Bloodborne-android-rebuild-tool): the Android app, the PS4 runtime, the Vulkan renderer and the static recompiler all come from that work. This project adapts it to Dark Souls III. Thank you.

DS3 Recomp is a **modified version** of the projects below. It is not any of them, nor an official release of any of them. Their copyright notices, licences and attributions stay with their code. The pinned commits are in [`upstream/PINS.txt`](upstream/PINS.txt).

| Project | Used for | Licence |
|---|---|---|
| [ducvd89/Bloodborne-Android](https://github.com/ducvd89/Bloodborne-Android) | The base of the Android app, runtime and renderer. Changed by [`patches/bb-android`](patches/bb-android). | GPL-2.0-or-later. The app as a whole is GPL-3.0-or-later, per its README. Third-party notices in its `THIRD_PARTY_LICENSES.txt` and `DRIVERS_NOTICE.txt` |
| [ducvd89/Bloodborne-android-rebuild-tool](https://github.com/ducvd89/Bloodborne-android-rebuild-tool) | The static recompiler (x86-64 to arm64). Changed by [`patches/rebuild-tool`](patches/rebuild-tool). | GPL-3.0-or-later with section 7 additional terms ([`patches/rebuild-tool/ADDITIONAL_TERMS.md`](patches/rebuild-tool/ADDITIONAL_TERMS.md)) |
| [shadps4-emu/shadPS4](https://github.com/shadps4-emu/shadPS4) | The GNM/GCN to Vulkan renderer, vendored in Bloodborne-Android. | GPL-2.0-or-later |
| [Mesa Turnip](https://gitlab.freedesktop.org/mesa/mesa) and community Turnip builds (StevenMXZ, whitebelyash) | Vulkan drivers for Adreno GPUs, bundled as driver packages. | MIT (Mesa). See each build's notice |
| [soulsmods/Paramdex](https://github.com/soulsmods/Paramdex) | Reference for the game's parameter layouts. | No licence stated; used as reference only |

The rebuild tool's terms require interactive versions to keep the "About" notice that names its original author, ducvd89, its repository and the licence. Builds of this app must keep that notice.

Dark Souls III is © Bandai Namco Entertainment Inc. / © FromSoftware, Inc. This project is not affiliated with them or with Sony Interactive Entertainment, and it contains no game code, assets or keys.
