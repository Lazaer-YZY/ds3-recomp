# POCO X7 Pro / Mali-G720 MC7

Experimental DS3 Recomp driver pack for Android 15 (arm64, API 35). Tested with versionCode 42 on one phone. The existing app can load both libraries from its private driver directory. No APK rebuild or system driver replacement is required.

## Build

From this directory on Windows with PowerShell 7 and Android NDK 28.2.13676358, run

    ./build.ps1 -ndk $env:ANDROID_NDK_HOME

The script downloads the two Vulkan loader sources from [Bloodborne-Android](https://github.com/ducvd89/Bloodborne-Android/tree/1600cc0967871e61090c4b4f1bbf547c4c517ea4/gpu/shim) and the [Bachata V3.2 release](https://github.com/ducvd89/Bloodborne-Android/releases/tag/panvk-android-v3.2-2a9358a), checks SHA-256, compiles and validates the compute shader and builds the wrapper. Output is out/PanVK-G720-BC6.zip. Expected SHA-256 on the tested setup

    3979ce406770299669cf22bc3bdb5f0985c499591fe3817001678dcaa46946ab  libbc6.so
    9002ddaf65a16b3a4b404a5004ac6952a075879809415bd01aa0ec93d118b971  libvulkan_panfrost.so

## Try it

Keep your current driver available. Import the ZIP through the custom GPU driver picker, select PanVK G720 BC6 and restart. The UI import step still needs confirmation. Device tests used the unpacked files directly in the app driver directory. Look for G720 BC6 and TILE corrected in the game log. To revert, select the previous driver or Auto and restart.

## Scope

* bc.cpp tracks image view extents and supplies a common mip extent for zero-by-zero rendering at the origin when all used attachment views are known. Investigate the original empty pass before generalizing this workaround.
* bc.h and decode.comp handle the DS3 buffer-to-image upload path for BC1, BC4/5 UNORM, BC6H UFLOAT and BC7. Expanded images and temporary buffers cost extra memory. Assumes one logical device and upload queue, and that DS3 rebinds compute state. No general copy coverage, signed BC4/5/6 or BC2/3 support.
* bc6.cpp sets process-local DS3 tuning flags. BC6 here is the pack revision. Some flags override existing settings. Keep the pack opt-in.
* Preset Auto Low, scene 640x360. Roughly 14 FPS in a stationary view in Cemetery of Ash. No full playthrough or other GPU validation.

See the parent project LICENSE and NOTICE.md. The HAL loader is from ducvd89. The unmodified PanVK binary uses [JICA98 Bachata](https://github.com/JICA98/panvk-kbase-android/tree/2a9358a000fd691dac36d04c170fa3bd4101ff06). Upstream notices remain in the pack. Decoder tables and logic derive from [bcdec by Sergii Kudlai](https://github.com/iOrange/bcdec/tree/80859ed3b7afb1c527a2a99d70c61457bea72d0c), see bcdec-LICENSE.txt.
