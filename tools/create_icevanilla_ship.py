#!/usr/bin/python3
"""The IceVanillas' ship seen from above, nose to the right, for the ship battle
on the flight from Phoenix to Kalafat (scripts/ship_battle/icevanillas_battle.gd,
GameData.SHIPS "icevanilla_ship").

The IceVanillas are the three bounty hunters Donat beat on Ledomat's harbour ice
(scripts/actors/ledomat_hackers.gd): the Bailiff, Two-Tone and the Sleeper. Their
ship is dressed like them, in powder blue and white with frost on it:
- the hull is quilted in puffed bands, like the Bailiff's puffer suit;
- the cockpit at the front is a round fur hat;
- a gold cuff hangs on a short chain under the nose, the Bailiff's weapon;
- the hull is two colours split down the middle, like Two-Tone's coat;
- a striped pillow sits over the stern, the Sleeper's;
- frost crystals sit on the edges, and a pale exhaust is at the back.

It is 58 by 40, a little smaller than the Lasta (72 by 40): a light ship.

Writes assets/art/ship_battle/icevanilla_ship.png. Deterministic.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

from create_otpornik_ship_art import INK, GLOW_HOT

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/ship_battle/icevanilla_ship.png"

POWDER = (164, 198, 232)
POWDER_LIGHT = (200, 224, 246)
POWDER_DARK = (112, 146, 190)
SNOW = (244, 249, 255)
SNOW_SHADE = (208, 220, 236)
FROST = (226, 244, 255)
FUR = (236, 232, 222)
FUR_DARK = (196, 188, 172)
GOLD = (232, 190, 76)
GOLD_DARK = (170, 128, 44)
PILLOW = (246, 244, 250)
PILLOW_STRIPE = (150, 178, 220)
EXHAUST = (96, 110, 136)


def icevanilla_ship():
    rng = random.Random(53)
    img = Image.new("RGBA", (58, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # short swept fins, white above and powder blue below (Two-Tone's split)
    d.polygon([(14, 12), (20, 2), (30, 3), (30, 12)], fill=SNOW, outline=INK)
    d.polygon([(14, 27), (20, 37), (30, 36), (30, 27)], fill=POWDER, outline=INK)
    d.line((21, 4, 28, 4), fill=SNOW_SHADE)
    d.line((21, 35, 28, 35), fill=POWDER_DARK)
    # exhaust
    d.rectangle((1, 16, 7, 23), fill=EXHAUST, outline=INK)
    d.point((2, 19), fill=GLOW_HOT)
    d.point((2, 20), fill=GLOW_HOT)
    # the hull: a rounded puffer, white on the upper half, powder blue below
    hull = [(6, 13), (12, 9), (36, 8), (46, 11), (52, 16), (54, 19), (52, 23), (46, 28), (36, 31), (12, 30), (6, 26)]
    d.polygon(hull, fill=POWDER, outline=INK)
    top = Image.new("L", img.size, 0)
    ImageDraw.Draw(top).polygon([(6, 13), (12, 9), (36, 8), (46, 11), (52, 16), (54, 19), (6, 19)], fill=255)
    snow = Image.new("RGBA", img.size, SNOW)
    img.paste(snow, (0, 0), top)
    d = ImageDraw.Draw(img)
    d.polygon(hull, outline=INK)
    # the seam down the middle where the two halves are sewn together
    for x in range(7, 53, 2):
        d.point((x, 19), fill=INK)
    # quilted puffer bands across the hull, with a light and a dark edge each
    for x in (14, 22, 30, 38):
        for y in range(10 if x < 36 else 11, 30):
            if y == 19:
                continue
            shade = SNOW_SHADE if y < 19 else POWDER_DARK
            d.point((x, y), fill=shade)
            light = POWDER_LIGHT if y > 19 else (255, 255, 255)
            d.point((x + 1, y), fill=light)
    # the striped pillow over the stern
    d.rounded_rectangle((7, 14, 14, 25), radius=2, fill=PILLOW, outline=INK)
    for y in (16, 19, 22):
        d.line((8, y, 13, y), fill=PILLOW_STRIPE)
    # the fur-hat cockpit near the nose
    d.ellipse((36, 13, 46, 25), fill=FUR, outline=INK)
    for _ in range(26):
        a, r = rng.random() * math.tau, rng.random()
        d.point((41 + math.cos(a) * 4 * r, 19 + math.sin(a) * 5 * r), fill=rng.choice((FUR_DARK, (255, 255, 255))))
    d.ellipse((39, 16, 43, 22), fill=POWDER_DARK, outline=INK)
    d.point((40, 17), fill=FROST)
    # the gold cuff on its chain at the nose
    for i, x in enumerate(range(53, 56)):
        d.point((x, 19 + (i % 2)), fill=GOLD if i % 2 == 0 else GOLD_DARK)
    d.ellipse((53, 15, 57, 19), outline=GOLD)
    d.ellipse((53, 20, 57, 24), outline=GOLD)
    d.point((55, 17), fill=GOLD_DARK)
    d.point((55, 22), fill=GOLD_DARK)
    # frost crystals on the hull's edges and the fin tips
    for x, y in ((12, 9), (24, 8), (34, 8), (46, 11), (12, 30), (26, 31), (40, 30), (20, 2), (20, 37), (50, 14), (50, 25)):
        d.point((x, y), fill=FROST)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            px, py = x + dx, y + dy
            if 0 <= px < 58 and 0 <= py < 40 and img.getpixel((px, py))[3] > 0:
                d.point((px, py), fill=(255, 255, 255))
    return img


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    icevanilla_ship().save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
