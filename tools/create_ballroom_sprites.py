#!/usr/bin/python3
"""In-game sprites for the ballroom wall that Nikola breaks, from the approved sheet
art/concepts/ballroom_concept.png (tools/create_ballroom_concept.py, strip C and the wall views).

The street wall of the ballroom (tools/build_ambar_world.py) is one 8-pixel tile column, and the
break is 42 pixels tall. Each sprite is HW x HH and sits with its centre on the ballroom_wall_break
marker, so it covers the wall column with a few pixels to spare on either side:

- ballroom_wall_cracks.png: cracks running out from the point of impact, over the bricks.
- ballroom_wall_hole.png: the hole as it stays: a ragged gap through the wall, dark as on the
  sheet's plan view, with broken bricks at its ends and rubble on the threshold.
- ballroom_brick.png: one flying brick, for the burst.

Deterministic: only seeded random.Random. Run with /usr/bin/python3.
"""

from pathlib import Path
import math
import random

from PIL import Image, ImageDraw

from create_otpornik_ship_art import INK
from create_ballroom_concept import STONE, STONE_D, STONE_L, MORTAR
from create_palace_phase2_concept import CREAM_C

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/ambar"

HW, HH = 24, 52          # sprite size; the wall column is x 8..15 in it
WX0, WX1 = 8, 15
HOLE_Y0, HOLE_Y1 = 5, 46  # the gap, 42 pixels
GAP = (110, 100, 92)      # the gap's floor, as wall_band draws it on the sheet
GAP_D = (88, 80, 74)


def cracks():
    img = Image.new("RGBA", (HW, HH), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rng = random.Random(11)
    cx, cy = (WX0 + WX1) / 2, HH / 2
    for i in range(9):
        a = i * 2 * math.pi / 9 + rng.uniform(-0.25, 0.25)
        x, y = cx, cy
        for _ in range(4):
            nx = x + math.cos(a) * 3.0 + rng.uniform(-1, 1)
            ny = y + math.sin(a) * 6.0 + rng.uniform(-1, 1)
            nx = min(max(nx, WX0 - 1), WX1 + 1)
            d.line((x, y, nx, ny), fill=INK + (255,))
            x, y = nx, ny
    d.ellipse((cx - 2, cy - 2, cx + 2, cy + 2), fill=MORTAR + (255,))
    return img


def hole():
    img = Image.new("RGBA", (HW, HH), (0, 0, 0, 0))
    px = img.load()
    rng = random.Random(7)
    left, right = [], []
    for y in range(HOLE_Y0, HOLE_Y1 + 1):
        t = (y - HOLE_Y0) / (HOLE_Y1 - HOLE_Y0)
        bulge = 1.6 * math.sin(math.pi * t)
        left.append(WX0 - 1 - int(bulge + rng.uniform(0, 1.6)))
        right.append(WX1 + 1 + int(bulge + rng.uniform(0, 1.6)))
    for i, y in enumerate(range(HOLE_Y0, HOLE_Y1 + 1)):
        for x in range(left[i], right[i] + 1):
            px[x, y] = (GAP_D if (x * 7 + y * 3) % 5 == 0 else GAP) + (255,)
        px[left[i], y] = INK + (255,)
        px[right[i], y] = INK + (255,)
    d = ImageDraw.Draw(img)
    # Broken brick teeth at the top and bottom of the gap.
    for y0, step in ((HOLE_Y0, 1), (HOLE_Y1, -1)):
        for x in range(WX0 - 1, WX1 + 2, 3):
            h = rng.randrange(1, 4)
            d.rectangle((x, y0 - (h if step > 0 else 0), x + 1, y0 + (0 if step > 0 else h)), fill=STONE + (255,), outline=INK + (255,))
    # Rubble on the threshold and spilled either side.
    for _ in range(14):
        x = rng.randrange(1, HW - 3)
        y = rng.randrange(HOLE_Y0 + 3, HOLE_Y1 - 2)
        d.rectangle((x, y, x + rng.randrange(1, 3), y + 1), fill=rng.choice([STONE, STONE_D, STONE_L, CREAM_C]) + (255,))
    return img


def brick():
    img = Image.new("RGBA", (4, 3), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, 3, 2), fill=STONE + (255,), outline=INK + (255,))
    return img


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, draw in (("ballroom_wall_cracks", cracks), ("ballroom_wall_hole", hole), ("ballroom_brick", brick)):
        path = OUT / f"{name}.png"
        draw().save(path)
        print(path.relative_to(ROOT))


if __name__ == "__main__":
    main()
