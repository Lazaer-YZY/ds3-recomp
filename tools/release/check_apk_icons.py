#!/usr/bin/env python3
"""Fails unless every picture in an APK's res/ comes from our own icon (public issue #24: Bloodborne art was in v0.4).

Usage: python3 -I check_apk_icons.py <apk> [icon.png]     (python3-pil; the default icon is tools/branding/ds3_icon.png)
Checks, by pixels (aapt re-encodes PNGs): res/drawable/icon.png is the icon; every ic_launcher.png is the icon scaled as
tools/wsl/ds3_icon.py scales it, every ic_launcher_foreground.png the same in its safe zone; no other picture is in res/;
no picture file is in assets/ or in the runtime archive (assets/runtime.payload).
"""
import io, os, sys, tarfile, zipfile
from PIL import Image, ImageChops

PICTURES = (".png", ".webp", ".jpg", ".jpeg", ".gif", ".bmp", ".dds")


def differ(a, b):
    return max(hi for _, hi in ImageChops.difference(a.convert("RGB"), b.convert("RGB")).getextrema())


def main(argv):
    if len(argv) not in (2, 3):
        print(__doc__)
        return 2
    here = os.path.dirname(os.path.abspath(__file__))
    icon = Image.open(argv[2] if len(argv) == 3 else os.path.join(here, "..", "branding", "ds3_icon.png")).convert("RGBA")
    bad, seen = [], {"icon.png": 0, "ic_launcher.png": 0, "ic_launcher_foreground.png": 0}
    with zipfile.ZipFile(argv[1]) as z:
        for name in z.namelist():
            if not name.lower().endswith(PICTURES):
                continue
            base = os.path.basename(name)
            if not name.startswith("res/") or base not in seen:
                bad.append("%s: not a picture we know" % name)
                continue
            seen[base] += 1
            img = Image.open(io.BytesIO(z.read(name))).convert("RGBA")
            side = img.size[0]
            if base == "ic_launcher_foreground.png":  # ds3_icon.py: 72 of the layer's 108 dp
                inner = round(side * 72 / 108)
                at = (side - inner) // 2
                img = img.crop((at, at, at + inner, at + inner))
                side = inner
            want = icon if side == icon.size[0] else icon.resize((side, side), Image.LANCZOS)
            if img.size != want.size or differ(img, want) > 2:
                bad.append("%s: not our icon" % name)
        with tarfile.open(fileobj=io.BytesIO(z.read("assets/runtime.payload")), mode="r:*") as t:
            bad += ["runtime.payload %s: a picture" % m.name for m in t if m.name.lower().endswith(PICTURES)]
    bad += ["no %s" % n for n, count in seen.items() if count == 0]
    for line in bad:
        print("check_apk_icons: " + line)
    print("check_apk_icons: %s (%d pictures)" % ("FAILED" if bad else "every picture is ours", sum(seen.values())))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
