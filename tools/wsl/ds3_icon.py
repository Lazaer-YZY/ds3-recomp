#!/usr/bin/env python3
"""Launcher icon resources from the square icon image (tools/branding/ds3_icon.png, our own drawing), for bb_apk_rebuild.sh (WSL, python3-pil).

Usage: python3 -I ds3_icon.py <art.png> <frontend res dir>     write the generated resources
       python3 -I ds3_icon.py --clean <frontend res dir>        remove them (the build keeps the drawable icon)

Writes, beside the tree's own resources (bb-android patch 0113: res/mipmap/ic_launcher.xml is the fallback):
  mipmap-{m,h,xh,xxh,xxxh}dpi/ic_launcher.png            the art, 48 to 192 px (launchers before Android 8)
  mipmap-{m,h,xh,xxh,xxxh}dpi/ic_launcher_foreground.png the art in the adaptive icon's safe zone, 108 to 432 px
  mipmap-anydpi-v26/ic_launcher.xml                      the adaptive icon: that foreground on a background colour
  values/ds3_icon.xml                                     the background: the art's border colour
These files are generated, so they stay out of git (bb_apk_rebuild.sh lists them in .git/info/exclude) and out of the
patches. Use only art we made: no game or fan artwork may be in an APK (public issue #24; tools/release/check_apk_icons.py).
"""
import os
import sys

DENSITIES = {"mdpi": 1.0, "hdpi": 1.5, "xhdpi": 2.0, "xxhdpi": 3.0, "xxxhdpi": 4.0}
GENERATED = ["mipmap-%s/ic_launcher.png" % d for d in DENSITIES] + \
            ["mipmap-%s/ic_launcher_foreground.png" % d for d in DENSITIES] + \
            ["mipmap-anydpi-v26/ic_launcher.xml", "values/ds3_icon.xml"]


def clean(res):
    for rel in GENERATED:
        path = os.path.join(res, rel)
        if os.path.exists(path):
            os.remove(path)
    for d in ["mipmap-%s" % d for d in DENSITIES] + ["mipmap-anydpi-v26"]:
        path = os.path.join(res, d)
        if os.path.isdir(path) and not os.listdir(path):
            os.rmdir(path)


def border_colour(img):
    """The mean colour of the outer 4% of the image (the background around the art)."""
    w, h = img.size
    b = max(1, w // 25)
    px = img.load()
    total = [0, 0, 0]
    n = 0
    for y in range(h):
        for x in range(w):
            if x < b or y < b or x >= w - b or y >= h - b:
                r, g, bl = px[x, y][:3]
                total[0] += r; total[1] += g; total[2] += bl
                n += 1
    return tuple(int(c / n) for c in total)


def main(argv):
    if len(argv) == 3 and argv[1] == "--clean":
        clean(argv[2])
        print("ds3_icon: generated icon resources removed")
        return 0
    if len(argv) != 3:
        print(__doc__)
        return 2
    from PIL import Image
    art_path, res = argv[1], argv[2]
    art = Image.open(art_path).convert("RGBA")
    side = min(art.size)
    left, top = (art.size[0] - side) // 2, (art.size[1] - side) // 2
    art = art.crop((left, top, left + side, top + side))
    background = border_colour(art.convert("RGB"))
    for name, scale in DENSITIES.items():
        folder = os.path.join(res, "mipmap-" + name)
        os.makedirs(folder, exist_ok=True)
        legacy = round(48 * scale)
        art.resize((legacy, legacy), Image.LANCZOS).save(os.path.join(folder, "ic_launcher.png"), optimize=True)
        # Adaptive icon: a 108 dp layer, of which the launcher shows the inner 72 dp (masked); the art fills the
        # 72 dp safe zone, the rest is the background colour.
        canvas = round(108 * scale)
        inner = round(72 * scale)
        layer = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
        offset = (canvas - inner) // 2
        layer.paste(art.resize((inner, inner), Image.LANCZOS), (offset, offset))
        layer.save(os.path.join(folder, "ic_launcher_foreground.png"), optimize=True)
    os.makedirs(os.path.join(res, "mipmap-anydpi-v26"), exist_ok=True)
    with open(os.path.join(res, "mipmap-anydpi-v26", "ic_launcher.xml"), "w", encoding="utf-8", newline="") as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n'
                '<!-- Generated at build time (DS3 repo tools/wsl/ds3_icon.py); not in git. -->\n'
                '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
                '    <background android:drawable="@color/ds3_icon_background" />\n'
                '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
                '</adaptive-icon>\n')
    os.makedirs(os.path.join(res, "values"), exist_ok=True)
    with open(os.path.join(res, "values", "ds3_icon.xml"), "w", encoding="utf-8", newline="") as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n'
                '<!-- Generated at build time (DS3 repo tools/wsl/ds3_icon.py): the launcher icon\'s background. -->\n'
                '<resources>\n    <color name="ds3_icon_background">#%02X%02X%02X</color>\n</resources>\n'
                % background)
    print("ds3_icon: launcher icon from %s (%dx%d), background #%02X%02X%02X" % (
        os.path.basename(art_path), side, side, *background))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
