#!/usr/bin/python3
"""Concept: Ambar's ground in the teal and mint colours of the user's reference picture
(dark teal grass, a pale mint path with brown cracks), instead of the yellow-green grass
and sand path of art/concepts/ambar_concept.png.

Each row shows a real in-game screenshot (reports/comic/raw) before and after. Only
pixels whose colour is one of the ground's colours (assets/art/ambar/ground.png) in TEAL,
as the game's tint shows them, are changed, so people, stalls and mushrooms keep theirs.
Writes art/concepts/ambar_teal_concept.png. Run with /usr/bin/python3.
"""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/ambar_teal_concept.png"
SHOTS = ["02_market_z1.png", "01_julius_z1.png"]

from build_ambar_world import GROUND_TEAL as TEAL


# The game draws the city through a warm tint (screenshot GRASS is 141,178,50 for
# 141,187,60 in ground.png), so the screenshot colours are the ground colours times this.
TINT = (1.0, 178 / 187, 50 / 60)


def tinted(col):
    return tuple(round(v * t) for v, t in zip(col, TINT))


def recolour(img):
    img = img.convert("RGB")
    keys = [(tinted(k), tinted(v)) for k, v in TEAL.items()]
    cache = {}
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            col = px[x, y]
            if col not in cache:
                cache[col] = None
                for key, new in keys:
                    if max(abs(a - b) for a, b in zip(col, key)) <= 3:
                        cache[col] = new
                        break
            if cache[col] is not None:
                px[x, y] = cache[col]
    return img


def main():
    font = ImageFont.load_default(size=22)
    rows = []
    for name in SHOTS:
        shot = Image.open(ROOT / "reports/comic/raw" / name).convert("RGB")
        rows.append((shot, recolour(shot.copy())))
    w = rows[0][0].width
    h = rows[0][0].height
    pad, top = 20, 70
    sheet = Image.new("RGB", (pad * 3 + w * 2, top + len(rows) * (h + 40) + pad), (36, 30, 52))
    d = ImageDraw.Draw(sheet)
    d.text((pad, 16), "Ambar's ground: now (left) and in the reference picture's teal and mint (right)", fill=(250, 240, 210), font=font)
    for i, (before, after) in enumerate(rows):
        y = top + i * (h + 40)
        sheet.paste(before, (pad, y))
        sheet.paste(after, (pad * 2 + w, y))
        d.text((pad, y + h + 6), "now", fill=(200, 200, 210), font=font)
        d.text((pad * 2 + w, y + h + 6), "teal grass, mint path", fill=(200, 200, 210), font=font)
    sheet.save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
