#!/usr/bin/env python3
"""An original launcher icon for the DS3 port: an ember flame over "III", drawn from scratch.

It uses no game artwork, logo or game font: shapes drawn here and DejaVu Serif, whose licence is free.
Output: a 512x512 PNG (default tools/branding/ds3_icon.png, committed), the app's icon (tools/wsl/bb_apk_rebuild.sh).
Usage (WSL, python3-pil, fonts-dejavu): python3 make_ds3_icon.py [out.png]
"""
import math, os, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

S = 512
out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "ds3_icon.png")

# Background: near-black, warmer towards the flame.
bg = Image.new("RGB", (S, S), (10, 10, 12))
px = bg.load()
cx, cy = S / 2, S * 0.50
for y in range(S):
    for x in range(S):
        d = math.hypot(x - cx, (y - cy) * 1.15) / (S * 0.62)
        t = max(0.0, 1.0 - d) ** 2
        px[x, y] = (int(10 + 70 * t), int(10 + 30 * t), int(12 + 6 * t))

def flame(scale, lean=0.0):
    """A teardrop flame, pointed at the top and round at the bottom, leaning sideways near its tip."""
    base, height, width = S * 0.645, S * 0.52 * scale, S * 0.235 * scale
    top = base - height
    right, left = [], []
    for i in range(0, 181):
        th = math.radians(i)                                   # 0 at the tip, pi at the bottom
        y = top + height * (1 - math.cos(th)) / 2
        half = width * math.sin(th) * math.sin(th / 2) ** 2 / 0.65
        shift = lean * width * (1 - (1 - math.cos(th)) / 2) ** 2  # strongest at the tip
        right.append((cx + shift + half, y))
        left.append((cx + shift - half, y))
    return right + left[::-1]

# Glow, then three flame layers from deep orange to pale gold.
glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(glow).polygon(flame(1.25), fill=(255, 110, 20, 150))
glow = glow.filter(ImageFilter.GaussianBlur(28))
img = Image.alpha_composite(bg.convert("RGBA"), glow)
layers = [(1.0, 0.35, (200, 70, 12, 255)), (0.76, -0.25, (245, 150, 30, 255)), (0.5, 0.15, (253, 225, 140, 255))]
for scale, lean, colour in layers:
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(layer).polygon(flame(scale, lean), fill=colour)
    img = Image.alpha_composite(img, layer.filter(ImageFilter.GaussianBlur(2)))

# A few embers rising.
d = ImageDraw.Draw(img)
for ex, ey, r in [(0.36, 0.22, 4), (0.62, 0.17, 3), (0.70, 0.30, 2.5), (0.30, 0.35, 2), (0.55, 0.10, 2)]:
    d.ellipse([ex * S - r, ey * S - r, ex * S + r, ey * S + r], fill=(255, 170, 60, 230))

# "III" under the flame, in DejaVu Serif Bold.
font_path = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"
if not os.path.exists(font_path):
    font_path = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
font = ImageFont.truetype(font_path, 110)
text = "III"
w = d.textlength(text, font=font)
tx, ty = (S - w) / 2, S * 0.69
shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(shadow).text((tx + 3, ty + 4), text, font=font, fill=(0, 0, 0, 200))
img = Image.alpha_composite(img, shadow.filter(ImageFilter.GaussianBlur(4)))
ImageDraw.Draw(img).text((tx, ty), text, font=font, fill=(232, 226, 212, 255))

os.makedirs(os.path.dirname(out), exist_ok=True)
img.convert("RGB").save(out)
print(out, img.size)
