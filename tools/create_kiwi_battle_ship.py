#!/usr/bin/python3
"""The Bordeu Kiwis' ship seen from above, nose to the right, for the ship battle
over Skamp (scripts/ship_battle/, GameData.SHIPS "kiwi_ship").

It is the same ship as the side view on the headland (tools/create_skamp_concept.py
kiwi_ship): a round fuzzy brown body, a long pale beak for a nose, stubby wings, the
green kiwi slice on top and an exhaust at the back. Two green bolt lamps sit on the
wings.

Writes assets/art/ship_battle/kiwi_ship.png. Deterministic.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

from create_otpornik_ship_art import INK, CREAM, GLOW_HOT

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/ship_battle/kiwi_ship.png"
KIWI_BROWN = (132, 96, 62)
KIWI_LIGHT = (170, 130, 86)
KIWI_DARK = (100, 72, 48)
KIWI_GREEN = (120, 176, 52)
KIWI_FLESH = (220, 236, 170)
BEAK = (220, 196, 150)
BEAK_DARK = (176, 150, 108)
EXHAUST = (70, 66, 74)
LAMP = (170, 240, 90)


def kiwi_ship():
    rng = random.Random(41)
    img = Image.new("RGBA", (60, 44), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # stubby wings
    d.polygon([(18, 16), (24, 3), (32, 5), (32, 16)], fill=KIWI_DARK, outline=INK)
    d.polygon([(18, 28), (24, 41), (32, 39), (32, 28)], fill=KIWI_DARK, outline=INK)
    # exhaust
    d.rectangle((1, 18, 8, 26), fill=EXHAUST, outline=INK)
    d.point((2, 22), fill=GLOW_HOT)
    # round fuzzy body
    d.ellipse((5, 9, 45, 35), fill=KIWI_BROWN, outline=INK)
    for _ in range(90):
        a, r = rng.random() * math.tau, rng.random()
        x, y = 25 + math.cos(a) * 17 * r, 22 + math.sin(a) * 10 * r
        d.point((x, y), fill=rng.choice((KIWI_LIGHT, KIWI_DARK)))
    # the kiwi slice on top
    d.ellipse((14, 15, 30, 29), fill=KIWI_GREEN, outline=INK)
    d.ellipse((18, 19, 26, 25), fill=KIWI_FLESH)
    for i in range(8):
        a = i / 8 * math.tau
        d.point((22 + math.cos(a) * 5, 22 + math.sin(a) * 4), fill=INK)
    # the long beak
    d.polygon([(43, 19), (59, 22), (43, 25)], fill=BEAK, outline=INK)
    d.line((45, 22, 56, 22), fill=BEAK_DARK)
    # eyes
    d.point((39, 18), fill=CREAM)
    d.point((39, 26), fill=CREAM)
    # bolt lamps on the wings
    for x, y in ((27, 7), (27, 37)):
        d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=LAMP, outline=INK)
    return img


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    kiwi_ship().save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
