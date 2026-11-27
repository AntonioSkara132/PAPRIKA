#!/usr/bin/python3
"""Concept sheet for Phoenix, the capital of Breecia, on a volcanic planet (the first in the game).

Phoenix is built of red stone and black obsidian quarried on the volcano above it. The ground is
ash, the lava runs through the city in channels crossed by stone bridges, and the black lava
field east of the city ends in the Lenovijan ghetto, where the ash from the volcano falls.

Layout, by part of the map:
- south-west: the spaceport, where the Lasta lands next to the Breecian warship that escorted
  it; Malko and an honour guard wait on the pad;
- from there the Grand Avenue (the parade route, red line) crosses the Great Bridge over the
  west lava channel, runs through the trade square between the two Trade Centers and climbs
  to the palace square;
- north: Gregorio's palace on a basalt hill, with the eternal flame on the square in front;
- north-west: the Sport Arena, built into an old extinct crater;
- north-east: the volcano and the obsidian quarry on its west slope;
- east: the black lava field; at its far south end, past the checkpoint bridge, the Lenovijan
  ghetto under the falling ash;
- south: the lower town between the lava channels.

Writes art/concepts/phoenix_concept.png (the whole city at 1x with labels) and
art/concepts/phoenix_concept_levels.png (ground plan, the palace cut through, the floors of the
arena, the Trade Centers and the warship, the ghetto at 2x and the numbered connections).
"""

from pathlib import Path
import math
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

from create_otpornik_concept import INK, canvas, sign, shadow, load_sprite, blob, wobble
from create_bavarin_concept import lasta
from create_skamp_concept import marker, dashed, shade, person
from create_breecia_admins_concept import gregorio, highlander, cossack, chokha

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/phoenix_concept.png"
LEVELS_OUT = ROOT / "art/concepts/phoenix_concept_levels.png"
FONT = ImageFont.load_default()

W, H = 1792, 1280
FH = 22  # one storey on a facade
M = 12   # side margin of a house sprite

# ---------- palette ----------

ASH = (112, 104, 104)
ASH_LIGHT = (138, 130, 126)
ASH_DARK = (86, 80, 82)
BASALT = (48, 42, 48)
BASALT_LIGHT = (70, 62, 68)
BASALT_DARK = (30, 26, 32)
LAVA = (255, 124, 28)
LAVA_HOT = (255, 214, 96)
LAVA_DEEP = (204, 58, 22)
CRUST = (74, 34, 30)
REDS = [(158, 52, 44), (176, 66, 52), (140, 44, 42), (190, 88, 66), (166, 58, 58), (150, 62, 50)]
OBSIDIAN = (34, 28, 40)
OBS_MID = (54, 46, 64)
OBS_SHEEN = (96, 86, 132)
OBS_LIGHT = (156, 146, 196)
WHITE = (238, 230, 218)
WHITE_D = (196, 188, 178)
FLAG = (196, 40, 44)
FLAG_D = (130, 26, 32)
GLOW = (255, 188, 96)
GLASS = (44, 38, 58)
DOOR = (70, 40, 34)
WOOD = (122, 80, 52)
WOOD_LIGHT = (156, 110, 72)
WOOD_DARK = (84, 54, 38)
PAVE = (122, 70, 62)
PAVE_DARK = (98, 54, 50)
PAVE_EDGE = (62, 36, 38)
FLOOR = (100, 74, 72)    # the paved ground between the houses
SAND = (150, 84, 60)     # arena floor: crushed red stone
PAD = (64, 60, 66)
STEEL = (150, 154, 166)
STEEL_DARK = (100, 104, 116)
RUST = (138, 82, 52)
TARP = [(120, 128, 110), (140, 120, 90), (104, 112, 128), (150, 140, 120), (96, 104, 92)]
SCRAP = [(118, 112, 108), (138, 92, 64), (100, 100, 110), (128, 120, 100)]
LENOV = (70, 120, 90)    # the faded green of the old Lenovijan flag
GOLD = (236, 192, 56)    # labels and markers only; nothing in Breecia is gold
ROUTE = (226, 56, 48)
CREAM = (238, 228, 204)


# ---------- facade pieces ----------

def red_wall(d, b, base, rng):
    """Red stone in courses, with a white folk band at each floor line."""
    x0, y0, x1, y1 = b
    d.rectangle(b, fill=base)
    for row, y in enumerate(range(y0 + 1, y1, 4)):
        off = (row % 2) * 4
        for x in range(x0 + 1 - off, x1, 8):
            d.rectangle((max(x0 + 1, x), y, min(x1 - 1, x + 6), min(y1 - 1, y + 2)),
                        fill=shade(base, rng.choice((-18, -8, 0, 0, 10))))
    d.rectangle(b, outline=INK)


def obsidian_wall(d, b, rng):
    """Polished obsidian blocks with sheen streaks."""
    x0, y0, x1, y1 = b
    d.rectangle(b, fill=OBSIDIAN)
    for y in range(y0 + 6, y1, 7):
        d.line((x0 + 1, y, x1 - 1, y), fill=OBS_MID)
    for _ in range(max(1, (x1 - x0) * (y1 - y0) // 160)):
        sx, sy = rng.randint(x0 + 2, max(x0 + 3, x1 - 6)), rng.randint(y0 + 2, max(y0 + 3, y1 - 6))
        d.line((sx, sy + 4, sx + 3, sy), fill=OBS_SHEEN)
        d.point((sx + 3, sy), fill=OBS_LIGHT)
    d.rectangle(b, outline=INK)


def folk_band(d, x0, x1, y):
    """White band with small red diamonds, the Breecian embroidery pattern carved in stone."""
    d.rectangle((x0, y, x1, y + 2), fill=WHITE)
    for x in range(x0 + 2, x1 - 1, 5):
        d.point((x, y + 1), fill=FLAG)


def window(d, x, y, lit=False, tall=False):
    h = 11 if tall else 8
    d.ellipse((x, y - 2, x + 6, y + 3), fill=WHITE, outline=INK)
    d.rectangle((x, y, x + 6, y + h), fill=WHITE, outline=INK)
    d.rectangle((x + 1, y, x + 5, y + h - 1), fill=GLOW if lit else GLASS)
    d.point((x + 3, y - 1), fill=GLOW if lit else GLASS)
    if not lit:
        d.point((x + 2, y + 2), fill=OBS_SHEEN)


def arched_door(d, x, base, w=9, h=15, color=DOOR):
    d.ellipse((x, base - h - 3, x + w, base - h + 4), fill=color, outline=INK)
    d.rectangle((x, base - h, x + w, base), fill=color, outline=INK)
    d.line((x + 1, base - h, x + w - 1, base - h), fill=color)
    d.point((x + w - 2, base - h // 2), fill=WHITE_D)


def banner(d, x, y, n=14):
    """A hanging red-white-red banner."""
    d.rectangle((x, y, x + 5, y + n), fill=FLAG, outline=INK)
    d.rectangle((x + 1, y + n // 3, x + 4, y + 2 * n // 3), fill=WHITE)
    d.polygon([(x, y + n), (x + 5, y + n), (x + 2, y + n + 3)], fill=FLAG, outline=INK)


def balcony(d, x0, x1, y):
    """A carved wooden balcony (the Georgian kind), painted white."""
    d.rectangle((x0, y - 1, x1, y + 2), fill=WOOD, outline=INK)
    d.rectangle((x0, y - 9, x1, y - 1), outline=WHITE)
    for x in range(x0 + 2, x1, 3):
        d.line((x, y - 8, x, y - 2), fill=WHITE_D)
    d.line((x0, y - 9, x1, y - 9), fill=INK)
    for x in range(x0 + 1, x1, 4):
        d.point((x, y + 3), fill=WHITE)


def onion(d, cx, base, r=7, color=FLAG):
    """A small onion dome with a black spire."""
    d.ellipse((cx - r, base - 2 * r, cx + r, base), fill=color, outline=INK)
    d.polygon([(cx - r + 2, base - 2 * r + 3), (cx, base - 3 * r), (cx + r - 2, base - 2 * r + 3)], fill=color, outline=INK)
    d.line((cx - r + 3, base - r, cx - 1, base - 2 * r + 2), fill=WHITE)
    d.line((cx, base - 3 * r, cx, base - 3 * r - 6), fill=OBSIDIAN, width=2)
    d.rectangle((cx - r - 1, base - 1, cx + r + 1, base + 2), fill=WHITE, outline=INK)


def obsidian_roof(d, x0, x1, ft, rh, rng):
    d.polygon([(x0 - 2, ft), (x0 + 3, ft - rh), (x1 - 3, ft - rh), (x1 + 2, ft)], fill=OBSIDIAN, outline=INK)
    for y in range(ft - rh + 3, ft, 3):
        for x in range(x0 + (y % 4), x1 - 1, 5):
            d.line((x, y, x + 2, y), fill=OBS_MID)
    for _ in range(4):
        x = rng.randint(x0 + 2, x1 - 4)
        y = rng.randint(ft - rh + 2, ft - 3)
        d.point((x, y), fill=OBS_LIGHT)
    d.line((x0 + 3, ft - rh + 1, x1 - 3, ft - rh + 1), fill=OBS_SHEEN)
    d.line((x0 - 1, ft - 1, x1 + 1, ft - 1), fill=WHITE_D)


# ---------- houses ----------

ROOF_H = {"tile": 16, "stepped": 20, "flat": 12, "onion": 16}


def house_height(spec):
    return 10 + ROOF_H[spec["roof"]] + spec["floors"] * FH + (24 if spec["roof"] == "onion" else 0)


def house(spec):
    """A Phoenix town house seen from the front: red stone or obsidian walls, white folk bands,
    arched windows with ember light, and one of four roofs: obsidian tiles ('tile'), a stepped
    red gable to the street ('stepped'), a crenellated flat roof with a brazier ('flat') or
    obsidian tiles with a small onion dome ('onion').
    feat: balcony, banner, arcade (shop arches on the ground floor), stair (outside stairs, right),
    awning. Returns the sprite; its left wall is M pixels from the sprite's left edge."""
    rng = random.Random(spec["seed"])
    w, floors, kind = spec["w"], spec["floors"], spec["roof"]
    feat = spec.get("feat", set())
    rh = ROOF_H[kind]
    extra = 24 if kind == "onion" else 0
    hh = 10 + extra + rh + floors * FH
    img, d = canvas(w + 2 * M, hh + 1)
    x0, x1, base = M, M + w - 1, hh
    ft = base - floors * FH
    obs = spec["wall"] == "obsidian"
    if obs:
        obsidian_wall(d, (x0, ft, x1, base), rng)
    else:
        red_wall(d, (x0, ft, x1, base), spec["wall"], rng)
    for f in range(1, floors):
        folk_band(d, x0 + 1, x1 - 1, base - f * FH - 1)
    for f in range(floors):
        y = base - (f + 1) * FH + 7
        if f == 0:
            if "arcade" in feat:
                for ax in range(x0 + 3, x1 - 9, 12):
                    arched_door(d, ax, base, 9, 12, (60, 40, 40))
                    d.rectangle((ax + 2, base - 5, ax + 7, base - 1), fill=rng.choice(((200, 120, 60), (120, 160, 90), WHITE_D)))
                continue
            dx = x0 + 3 + rng.randint(0, max(0, w - 16))
            arched_door(d, dx, base)
            if w > 30:
                window(d, x1 - 10 if dx < x0 + w // 2 else x0 + 4, y - 1, rng.random() < .4)
            continue
        n = max(1, w // 14)
        for i in range(n):
            wx = int(x0 + (i + .5) * w / n) - 3
            window(d, wx, y - 1, rng.random() < .35, tall=f == 1)
    # roof
    if kind in ("tile", "onion"):
        obsidian_roof(d, x0, x1, ft, rh, rng)
        if kind == "onion":
            onion(d, (x0 + x1) // 2, ft - rh + 1, 6, rng.choice((FLAG, WHITE, FLAG)))
        elif rng.random() < .6:
            cx = rng.randint(x0 + 3, x1 - 8)
            d.rectangle((cx, ft - rh - 5, cx + 5, ft - rh + 3), fill=REDS[2], outline=INK)
            img.info["chimney"] = (cx + 2, ft - rh - 7)
    elif kind == "stepped":
        color = OBSIDIAN if obs else spec["wall"]
        steps = 3
        for s in range(steps):
            sx0 = x0 + s * (w // (2 * steps + 1))
            sx1 = x1 - s * (w // (2 * steps + 1))
            sy = ft - (s + 1) * rh // steps
            d.rectangle((sx0, sy, sx1, ft), fill=color, outline=INK)
            d.line((sx0, sy, sx1, sy), fill=WHITE, width=2)
        mid = (x0 + x1) // 2
        d.ellipse((mid - 3, ft - rh // 2 - 3, mid + 3, ft - rh // 2 + 3), fill=GLOW if rng.random() < .5 else GLASS, outline=WHITE)
    else:  # flat, crenellated
        d.rectangle((x0, ft - rh, x1, ft), fill=shade(REDS[0] if obs else spec["wall"], -20), outline=INK)
        for x in range(x0, x1 - 2, 6):
            d.rectangle((x, ft - rh - 4, x + 3, ft - rh), fill=OBSIDIAN if not obs else REDS[1], outline=INK)
        bx = x0 + w // 2 - 3
        d.rectangle((bx, ft - rh - 6, bx + 6, ft - rh - 2), fill=OBSIDIAN, outline=INK)  # brazier
        d.ellipse((bx, ft - rh - 11, bx + 6, ft - rh - 4), fill=LAVA)
        d.point((bx + 3, ft - rh - 9), fill=LAVA_HOT)
        img.info["fire"] = (bx + 3, ft - rh - 7)
    if "balcony" in feat and floors > 1:
        balcony(d, x0 + 2, x1 - 2, base - FH)
    if "banner" in feat and floors > 1:
        banner(d, x0 + 3 if rng.random() < .5 else x1 - 8, ft + 3, min(16, floors * FH - 26))
    if "awning" in feat:
        y = base - FH + 3
        for i, x in enumerate(range(x0 - 2, x1 + 2, 4)):
            d.rectangle((x, y, x + 4, y + 4), fill=FLAG if i % 2 else WHITE, outline=INK)
    if "stair" in feat and floors > 1:
        yb = base - FH
        d.polygon([(x1, yb), (x1 + 4, yb), (x1 + 11, base), (x1, base)], fill=REDS[3], outline=INK)
        for i in range(1, 7):
            d.line((x1 + 1, yb + i * 3, x1 + 3 + i, yb + i * 3), fill=REDS[2])
    return img


# ---------- special buildings ----------

def palace():
    """Gregorio's palace: a red stone front with obsidian corner towers, red and white onion
    domes, a deep portal, a balcony over it where the President watches the parade, and banners."""
    rng = random.Random(9)
    img, d = canvas(440, 250)
    base = 246
    # wings
    red_wall(d, (40, 120, 400, base), REDS[1], rng)
    for f in (1, 2, 3):
        folk_band(d, 41, 399, base - f * 30 - 1)
    for f in range(4):
        y = base - (f + 1) * 30 + 9
        for x in list(range(54, 170, 16)) + list(range(270, 390, 16)):
            if f == 0 and x in (54, 374):
                continue
            window(d, x, y, rng.random() < .5, tall=True)
    obsidian_roof(d, 40, 400, 120, 18, rng)
    # corner towers
    for tx in (14, 376):
        obsidian_wall(d, (tx, 70, tx + 50, base), rng)
        for y in range(90, base - 20, 30):
            window(d, tx + 22, y, True, tall=True)
        d.rectangle((tx - 3, 64, tx + 53, 72), fill=REDS[2], outline=INK)
        for x in range(tx - 3, tx + 50, 7):
            d.rectangle((x, 58, x + 4, 64), fill=REDS[2], outline=INK)
        onion(d, tx + 25, 58, 16, WHITE)
    # centre block
    red_wall(d, (160, 60, 280, base), REDS[0], rng)
    for f in (1, 2, 3, 4):
        folk_band(d, 161, 279, base - f * 36 - 1)
    for y in (88, 124):
        for x in (176, 216, 256):
            window(d, x - 3, y, True, tall=True)
    d.polygon([(156, 60), (220, 22), (284, 60)], fill=OBSIDIAN, outline=INK)
    d.line((166, 58, 220, 28), fill=OBS_SHEEN)
    onion(d, 220, 30, 12, FLAG)
    # portal
    d.ellipse((196, 178, 244, 214), fill=OBSIDIAN, outline=INK)
    d.rectangle((196, 196, 244, base), fill=OBSIDIAN, outline=INK)
    d.line((197, 196, 243, 196), fill=OBSIDIAN)
    d.rectangle((206, 200, 234, base), fill=(110, 30, 30), outline=INK)
    d.line((220, 200, 220, base), fill=INK)
    for x in (190, 246):
        d.rectangle((x, 172, x + 6, base), fill=WHITE, outline=INK)
    # the balcony over the portal
    d.rectangle((180, 158, 260, 164), fill=WHITE, outline=INK)
    for x in range(182, 260, 4):
        d.line((x, 150, x, 158), fill=WHITE_D)
    d.line((180, 150, 260, 150), fill=INK)
    d.rectangle((210, 136, 230, 158), fill=OBSIDIAN, outline=INK)  # balcony door
    for bx in (166, 266, 74, 346):
        banner(d, bx, 132 if bx in (166, 266) else 140, 34)
    # steps
    for i in range(4):
        d.rectangle((186 - i * 6, base - 3 * i - 3, 254 + i * 6, base - 3 * i), fill=shade(REDS[3], -i * 8), outline=INK)
    img.info["balcony"] = (220, 160)
    return img


def exchange():
    """Trade Center: the Exchange, a round hall under an obsidian dome, with a colonnade."""
    rng = random.Random(21)
    img, d = canvas(220, 150)
    base = 146
    red_wall(d, (20, 70, 200, base), REDS[3], rng)
    folk_band(d, 21, 199, 100)
    d.pieslice((40, 10, 180, 130), 180, 360, fill=OBSIDIAN, outline=INK)
    for a in range(200, 360, 20):
        r = math.radians(a)
        d.line((110, 70, 110 + 68 * math.cos(r), 70 + 58 * math.sin(r)), fill=OBS_MID)
    d.arc((52, 22, 168, 118), 210, 260, fill=OBS_LIGHT)
    onion(d, 110, 14, 6, WHITE)
    for x in range(28, 196, 14):
        d.rectangle((x, 104, x + 4, base), fill=WHITE, outline=INK)
    d.rectangle((20, 102, 200, 106), fill=WHITE, outline=INK)
    arched_door(d, 100, base, 20, 26, (60, 36, 34))
    for x in (40, 150):
        banner(d, x, 72, 22)
    return img


def bazaar():
    """Trade Center: the Bazaar, a long arcade hall with stalls under awnings along its front."""
    rng = random.Random(22)
    img, d = canvas(260, 110)
    base = 106
    red_wall(d, (10, 40, 250, base), REDS[4], rng)
    folk_band(d, 11, 249, 70)
    obsidian_roof(d, 10, 250, 40, 16, rng)
    for x in (60, 130, 200):
        onion(d, x, 26, 5, FLAG if x != 130 else WHITE)
    for x in range(18, 240, 14):
        arched_door(d, x, base, 10, 26, (58, 38, 38))
        d.rectangle((x + 2, base - 9, x + 8, base - 2), fill=rng.choice(((214, 120, 60), (120, 170, 90), WHITE_D, (180, 60, 60), (200, 180, 90))))
    for i, x in enumerate(range(8, 252, 4)):
        d.rectangle((x, 72, x + 4, 76), fill=FLAG if (x // 4) % 2 else WHITE, outline=INK)
    for y in range(48, 66, 9):
        for x in range(24, 240, 20):
            window(d, x, y, rng.random() < .5)
    return img


def tower():
    """Spaceport control tower: obsidian shaft, a red cab with lit windows."""
    rng = random.Random(41)
    img, d = canvas(50, 130)
    obsidian_wall(d, (16, 40, 34, 128), rng)
    d.polygon([(4, 20), (46, 20), (40, 42), (10, 42)], fill=REDS[1], outline=INK)
    for x in range(10, 40, 6):
        d.rectangle((x, 26, x + 3, 34), fill=GLOW, outline=INK)
    d.line((25, 20, 25, 4), fill=INK)
    d.ellipse((22, 0, 28, 6), fill=FLAG, outline=INK)
    return img


def hangar():
    rng = random.Random(42)
    img, d = canvas(150, 80)
    red_wall(d, (4, 30, 146, 78), REDS[5], rng)
    d.pieslice((4, 4, 146, 58), 180, 360, fill=OBSIDIAN, outline=INK)
    for x in range(14, 140, 10):
        d.line((x, 31 - int(25 * math.sin(math.pi * (x - 4) / 142)), x, 31), fill=OBS_MID)
    d.rectangle((30, 40, 120, 78), fill=(40, 36, 44), outline=INK)
    for x in range(34, 120, 8):
        d.line((x, 41, x, 77), fill=STEEL_DARK)
    return img


def warship():
    """The Breecian warship that stopped the Lasta, landed: a long black obsidian-plated hull with
    a red band, a white bridge tower, two gun turrets, engines at the stern and the flag."""
    rng = random.Random(51)
    img, d = canvas(300, 140)
    base = 128
    hull = [(6, 92), (30, 70), (250, 66), (292, 84), (284, 112), (40, 120), (10, 108)]
    d.polygon([(x, y + 6) for x, y in hull], fill=(0, 0, 0, 60))
    d.polygon(hull, fill=OBSIDIAN, outline=INK)
    for x in range(40, 280, 16):
        d.line((x, 70, x - 4, 118), fill=OBS_MID)
    d.polygon([(14, 92), (30, 80), (262, 78), (288, 90), (284, 98), (24, 100)], fill=FLAG, outline=INK)
    d.line((30, 88, 280, 88), fill=WHITE)
    for x in range(50, 250, 14):
        d.rectangle((x, 104, x + 6, 108), fill=GLOW, outline=INK)
    # bridge tower
    d.polygon([(150, 66), (160, 30), (220, 30), (232, 66)], fill=WHITE, outline=INK)
    d.rectangle((166, 36, 214, 44), fill=GLASS, outline=INK)
    for x in range(170, 212, 8):
        d.line((x, 37, x, 43), fill=OBS_SHEEN)
    d.rectangle((150, 52, 232, 56), fill=FLAG)
    d.line((190, 30, 190, 4), fill=INK, width=2)
    d.rectangle((191, 4, 215, 18), fill=FLAG, outline=INK)
    d.rectangle((192, 9, 214, 13), fill=WHITE)
    # turrets
    for tx, tdir in ((80, 1), (258, -1)):
        d.ellipse((tx - 14, 56, tx + 14, 72), fill=OBS_MID, outline=INK)
        d.line((tx, 62, tx + tdir * 34, 50), fill=STEEL_DARK, width=4)
        d.line((tx, 62, tx + tdir * 34, 50), fill=STEEL, width=1)
    # engines at the stern, still glowing
    for y in (86, 102):
        d.rectangle((0, y - 6, 12, y + 6), fill=STEEL_DARK, outline=INK)
        d.ellipse((-4, y - 4, 4, y + 4), fill=LAVA)
    # landing legs and the ramp
    for x in (50, 150, 250):
        d.line((x, 116, x - 6, base), fill=STEEL_DARK, width=3)
        d.rectangle((x - 12, base - 2, x, base), fill=STEEL, outline=INK)
    d.polygon([(110, 118), (138, 118), (146, base), (102, base)], fill=STEEL, outline=INK)
    for y in range(120, base, 3):
        d.line((106, y, 142, y), fill=STEEL_DARK)
    for _ in range(20):
        d.point((rng.randint(30, 270), rng.randint(72, 116)), fill=OBS_LIGHT)
    return img


# ---------- the ghetto ----------

def shack(seed):
    """A Lenovijan refugee shack: scrap sheets and a patched tarp roof, a stovepipe, ash on top."""
    r = random.Random(seed)
    w = r.choice((22, 26, 30, 34))
    h = r.choice((18, 20, 24))
    img, d = canvas(w + 8, h + 22)
    base = h + 21
    x0, x1, top = 4, w + 3, base - h
    for x in range(x0, x1, 6):
        c = r.choice(SCRAP)
        d.rectangle((x, top, min(x1, x + 6), base), fill=c)
        d.line((x + 2, top + 1, x + 2, base - 1), fill=shade(c, -16))
    d.rectangle((x0, top, x1, base), outline=INK)
    tc = r.choice(TARP)
    d.polygon([(x0 - 3, top + 2), (x0 + 2, top - 7), (x1 - 2, top - 9), (x1 + 3, top + 2)], fill=tc, outline=INK)
    d.rectangle((x0 + 6, top - 6, x0 + 12, top - 2), fill=r.choice(TARP))  # a patch
    d.line((x0 + 1, top - 5, x1 - 3, top - 7), fill=(196, 192, 188))          # ash on the roof
    if r.random() < .5:
        d.line((x0 + 1, top - 4, x1 - 2, top - 5), fill=(170, 166, 162))
    d.rectangle((x0 + 3, base - 12, x0 + 10, base), fill=r.choice(((60, 50, 46), tc, (90, 70, 50))), outline=INK)
    if w > 24:
        d.rectangle((x1 - 9, top + 5, x1 - 4, top + 10), fill=GLOW if r.random() < .4 else GLASS, outline=INK)
    if r.random() < .6:
        px = r.randint(x0 + 12, x1 - 4)
        d.rectangle((px, top - 16, px + 2, top - 6), fill=STEEL_DARK, outline=INK)
        img.info["chimney"] = (px + 1, top - 17)
    if r.random() < .3:  # an old Lenovijan flag, faded green and white
        d.line((x1, top - 2, x1, top - 14), fill=INK)
        d.rectangle((x1 + 1, top - 14, x1 + 4, top - 8), fill=LENOV)
        d.line((x1 + 1, top - 11, x1 + 4, top - 11), fill=WHITE_D)
    return img


def tent(seed):
    r = random.Random(seed)
    c = r.choice(TARP)
    img, d = canvas(30, 22)
    d.polygon([(2, 20), (15, 3), (28, 20)], fill=c, outline=INK)
    d.polygon([(12, 20), (15, 10), (18, 20)], fill=shade(c, -40), outline=INK)
    d.line((15, 3, 26, 18), fill=shade(c, 20))
    d.line((5, 15, 22, 7), fill=(190, 186, 182))
    return img


def soup_kitchen():
    """A long tarp shelter where food is handed out, with a queue in front."""
    img, d = canvas(90, 44)
    for x in (6, 44, 82):
        d.line((x, 14, x, 42), fill=WOOD_DARK, width=2)
    d.polygon([(0, 16), (8, 4), (82, 4), (90, 16)], fill=TARP[1], outline=INK)
    d.line((10, 6, 80, 6), fill=(190, 186, 182))
    d.rectangle((14, 28, 76, 34), fill=WOOD, outline=INK)
    for x in (20, 40, 60):
        d.ellipse((x, 22, x + 10, 30), fill=STEEL_DARK, outline=INK)
        d.line((x + 3, 20, x + 3, 14), fill=(220, 220, 224))
    return img


# ---------- props ----------

def flagpole(h=34):
    img, d = canvas(14, h + 2)
    d.line((2, 2, 2, h + 1), fill=INK, width=2)
    d.rectangle((3, 2, 13, 9), fill=FLAG, outline=INK)
    d.rectangle((4, 5, 12, 6), fill=WHITE)
    return img


def brazier():
    img, d = canvas(12, 20)
    d.line((6, 10, 6, 19), fill=INK, width=2)
    d.polygon([(1, 8), (11, 8), (9, 12), (3, 12)], fill=OBSIDIAN, outline=INK)
    d.ellipse((2, 1, 10, 10), fill=LAVA)
    d.ellipse((4, 4, 8, 9), fill=LAVA_HOT)
    img.info["fire"] = (6, 6)
    return img


def obsidian_block(seed):
    r = random.Random(seed)
    w, h = r.choice((10, 14, 18)), r.choice((8, 10, 12))
    img, d = canvas(w + 2, h + 2)
    d.rectangle((0, 2, w, h + 1), fill=OBSIDIAN, outline=INK)
    d.rectangle((0, 0, w, 3), fill=OBS_MID, outline=INK)
    d.line((2, h - 1, 5, 4), fill=OBS_SHEEN)
    return img


def cart():
    img, d = canvas(24, 16)
    d.rectangle((2, 3, 21, 10), fill=WOOD, outline=INK)
    d.rectangle((4, 0, 18, 4), fill=OBSIDIAN, outline=INK)
    d.point((8, 1), fill=OBS_LIGHT)
    for x in (5, 16):
        d.ellipse((x - 3, 9, x + 3, 15), fill=WOOD_DARK, outline=INK)
    return img


def crane():
    img, d = canvas(60, 70)
    d.line((10, 68, 10, 6), fill=WOOD_DARK, width=3)
    d.line((10, 8, 56, 8), fill=WOOD_DARK, width=3)
    d.line((10, 30, 30, 8), fill=WOOD_DARK, width=2)
    d.line((50, 9, 50, 40), fill=INK)
    d.rectangle((44, 40, 56, 50), fill=OBSIDIAN, outline=INK)
    d.line((46, 48, 50, 42), fill=OBS_SHEEN)
    return img


def statue():
    """Gregorio as a winged hussar, in black obsidian on a red plinth."""
    img, d = canvas(30, 50)
    d.rectangle((4, 34, 26, 49), fill=REDS[3], outline=INK)
    folk_band(d, 5, 25, 38)
    d.rectangle((11, 14, 19, 34), fill=OBSIDIAN, outline=INK)
    d.ellipse((11, 6, 19, 14), fill=OBSIDIAN, outline=INK)
    for k in range(5):   # the hussar wings
        d.line((10 - k, 30 - k * 5, 10 - k, 14 - k * 4), fill=OBS_SHEEN)
    d.line((22, 34, 26, 8), fill=OBS_LIGHT)  # lance
    d.point((15, 9), fill=OBS_LIGHT)
    return img


def stall(color):
    r = random.Random(sum(color))
    img, d = canvas(26, 24)
    d.rectangle((3, 12, 23, 22), fill=WOOD, outline=INK)
    d.line((3, 4, 3, 12), fill=INK)
    d.line((23, 4, 23, 12), fill=INK)
    for i, x in enumerate(range(1, 25, 4)):
        d.rectangle((x, 2, x + 4, 7), fill=color if i % 2 else WHITE, outline=INK)
    for x in range(5, 22, 4):
        d.rectangle((x, 10, x + 2, 12), fill=r.choice(((214, 120, 60), (120, 170, 90), (180, 60, 60), OBSIDIAN)))
    return img


def steam_vent(seed):
    r = random.Random(seed)
    img, d = canvas(20, 30)
    d.ellipse((4, 24, 16, 29), fill=BASALT_DARK, outline=INK)
    d.ellipse((7, 25, 13, 28), fill=LAVA_DEEP)
    for k in range(4):
        rr = 3 + k
        d.ellipse((10 - rr + r.randint(-1, 1), 22 - k * 6 - rr, 10 + rr, 22 - k * 6 + rr), fill=(206, 202, 204, 170 - k * 30))
    return img


def hornito(seed):
    """A small spatter cone on the lava field, glowing at the top."""
    r = random.Random(seed)
    s = r.choice((16, 20, 26))
    img, d = canvas(s + 4, s)
    d.polygon([(1, s - 1), (s // 2 - 2, 3), (s // 2 + 4, 3), (s + 2, s - 1)], fill=BASALT, outline=INK)
    d.line((s // 2 - 1, 5, 4, s - 2), fill=BASALT_LIGHT)
    d.ellipse((s // 2 - 2, 1, s // 2 + 4, 6), fill=LAVA, outline=CRUST)
    img.info["fire"] = (s // 2 + 1, 3)
    return img


# ---------- people ----------

def citizen(seed):
    """A Breecian in the street: plain clothes in red, white and dark colours."""
    r = random.Random(seed)
    hair = r.choice(((60, 40, 30), (30, 26, 30), (140, 96, 60), (200, 196, 190), (180, 130, 70)))
    shirt = r.choice((FLAG, WHITE, (150, 60, 60), (70, 60, 70), WHITE, (110, 40, 40)))
    trousers = r.choice(((50, 44, 52), (90, 40, 40), (70, 64, 60), (40, 36, 44)))
    return person(hair, shirt, trousers)


def refugee(seed):
    r = random.Random(seed)
    hair = r.choice(((60, 40, 30), (30, 26, 30), (160, 156, 150), (110, 80, 60)))
    shirt = r.choice(((110, 110, 100), LENOV, (120, 100, 80), (90, 96, 110), (130, 120, 104)))
    trousers = r.choice(((70, 66, 60), (60, 60, 70), (84, 76, 66)))
    return person(hair, shirt, trousers)


def figure(fn):
    """An approved Breecian figure (24x36 canvas) cropped to what is drawn."""
    img = fn()
    return img.crop(img.getbbox())


def worker(seed):
    r = random.Random(seed)
    img = person(r.choice(((60, 40, 30), (30, 26, 30))), (90, 70, 56), (60, 56, 52))
    ImageDraw.Draw(img).rectangle((4, 0, 11, 2), fill=(200, 160, 60))  # hard hat
    return img


# ---------- the city layout ----------

VOLCANO = (1610, 150)
QUARRY = blob(1300, 250, 120, 66, 71, jag=0.12, n=18)
LAVA_FIELD = [(1262, 410), (1400, 360), (1560, 336), (1792, 344), (1792, 1000), (1620, 1012), (1460, 994),
              (1300, 968), (1262, 820), (1262, 620)]
GHETTO = [(1262, 1022), (1420, 1004), (1600, 1032), (1792, 1022), (1792, 1280), (1252, 1280), (1240, 1160)]
CITY = wobble([(-10, 50), (300, 30), (700, 44), (1000, 30), (1240, 50), (1250, 400), (1204, 520), (1184, 640),
               (1214, 760), (1206, 880), (1166, 1000), (1156, 1120), (1174, 1290), (660, 1290), (640, 920),
               (-10, 910), (-10, 50)], 10, 30, 7)
# lava channels: points, width
MAIN_CHANNEL = ([(1540, 196), (1470, 270), (1380, 340), (1290, 420), (1222, 520), (1200, 640), (1232, 760),
                 (1226, 880), (1192, 1000), (1182, 1120), (1204, 1280)], 22)
WEST_CHANNEL = ([(1228, 850), (1100, 862), (940, 880), (760, 882), (600, 868), (420, 880), (240, 872), (60, 890), (-10, 894)], 16)
CHANNELS = [MAIN_CHANNEL, WEST_CHANNEL]
ARENA = (330, 300, 220, 140)  # centre, radii of the crater floor and stands
PALACE_AT = (680, 330)        # left edge and bottom of the palace sprite
GROUNDS = (650, 56, 1150, 344)
PALACE_SQUARE = blob(900, 404, 186, 52, 31, jag=0.06, n=20)
SPACEPORT = [(30, 924), (620, 924), (650, 1000), (660, 1270), (30, 1270)]
PADS = [(200, 1100, 120, 62), (470, 1116, 150, 70)]
TRADE_SQUARE = blob(900, 796, 110, 34, 41, jag=0.08, n=18)
BAZAAR_AT = (604, 752)
EXCHANGE_AT = (950, 740)

AVENUE = [(620, 962), (700, 924), (745, 880), (790, 834), (900, 796), (900, 640), (900, 470), (900, 440)]
STREETS = [
    (AVENUE, 30, "pave"),
    ([(560, 330), (640, 420), (760, 470), (900, 470), (1060, 472), (1180, 482), (1262, 420), (1300, 330)], 22, "pave"),
    ([(330, 446), (400, 520), (520, 560), (588, 618), (590, 730), (620, 764)], 18, "pave"),
    ([(40, 720), (200, 704), (380, 730), (560, 722), (620, 764), (700, 806), (790, 834)], 16, "pave"),
    ([(40, 500), (170, 482), (250, 440)], 14, "pave"),
    ([(900, 796), (1050, 806), (1190, 782)], 18, "pave"),
    ([(745, 900), (900, 934), (1060, 964), (1150, 1062), (1240, 1082), (1300, 1092)], 18, "pave"),
    ([(900, 934), (880, 1080), (860, 1280)], 12, "pave"),
    ([(1060, 964), (1050, 1120), (1010, 1280)], 12, "pave"),
    ([(690, 990), (720, 1100), (760, 1280)], 12, "pave"),
    ([(630, 40), (624, 250), (640, 420)], 12, "pave"),
    ([(1170, 40), (1172, 250), (1150, 472)], 12, "pave"),
    ([(440, 70), (560, 120), (626, 150)], 10, "pave"),
    ([(560, 560), (600, 480), (640, 420)], 10, "pave"),
    ([(1020, 472), (1044, 600), (1120, 690), (1190, 782)], 10, "pave"),
    ([(760, 470), (724, 560), (650, 600)], 10, "pave"),
    ([(40, 640), (120, 660)], 10, "pave"),
    ([(250, 160), (150, 120), (40, 110)], 12, "pave"),
    # the ghetto: beaten ash, no paving
    ([(1300, 1092), (1420, 1102), (1560, 1142), (1700, 1122), (1792, 1132)], 14, "ash"),
    ([(1420, 1102), (1440, 1200), (1400, 1280)], 10, "ash"),
    ([(1560, 1142), (1600, 1230), (1640, 1280)], 10, "ash"),
    ([(1500, 1120), (1520, 1040)], 8, "ash"),
    ([(1700, 1122), (1720, 1050)], 8, "ash"),
]


def channel_mask(extra=0):
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    for pts, width in CHANNELS:
        d.line(pts, fill=255, width=width + extra, joint="curve")
    return m


def blocked_mask():
    """255 where no house may stand."""
    m = Image.new("L", (W, H), 255)
    d = ImageDraw.Draw(m)
    d.polygon(CITY, fill=0)
    cx, cy, rx, ry = ARENA
    d.ellipse((cx - rx - 40, cy - ry - 36, cx + rx + 40, cy + ry + 30), fill=255)
    d.rectangle((GROUNDS[0] - 6, GROUNDS[1] - 20, GROUNDS[2] + 6, GROUNDS[3] + 10), fill=255)
    d.polygon(blob(900, 404, 196, 62, 31, jag=0.06, n=20), fill=255)
    d.polygon(SPACEPORT, fill=255)
    d.rectangle((590, 600, 1170, 830), fill=255)   # the Trade Centers and their square
    d.polygon(QUARRY, fill=255)
    for pts, width in CHANNELS:
        d.line(pts, fill=255, width=width + 22, joint="curve")
    for pts, width, _ in STREETS:
        d.line(pts, fill=255, width=width + 3, joint="curve")
        for p in pts:
            d.ellipse((p[0] - width / 2 - 1, p[1] - width / 2 - 1, p[0] + width / 2 + 1, p[1] + width / 2 + 1), fill=255)
    return m


def pack(mask, region_x, rows, options, seed, make):
    """Fill free space with sprites row by row from the south up, wall to wall. Each row stands on
    the north side of whatever is south of it. make(w, floors, kind, r) returns a spec or sprite;
    options is a list of (widths, floors, kinds). Returns the placed specs."""
    import numpy as np
    arr = np.array(mask) > 0
    r = random.Random(seed)
    out = []
    for bottom in rows:
        x = region_x[0]
        while x < region_x[1]:
            if arr[bottom, x] or arr[bottom, min(W - 1, x + 18)]:
                x += 2
                continue
            for widths, floors, kinds in options:
                w, kind = r.choice(widths), r.choice(kinds)
                hgt = 10 + ROOF_H[kind] + floors * FH + (24 if kind == "onion" else 0)
                y0 = max(0, bottom - hgt + 10)
                if x + w < W and not arr[y0:bottom + 1, x - 1:x + w + 1].any():
                    out.append(make(x, bottom, w, floors, kind, r))
                    arr[y0:bottom + 1, x - 1:x + w + 1] = True
                    x += w + r.choice([0, 0, 1, 4])
                    break
            else:
                x += 2
    return out


def make_house(x, bottom, w, floors, kind, r):
    feat = set() if floors == 1 else set(r.sample(["balcony", "banner", "arcade", "stair", "awning"], r.choice([0, 1, 1, 2])))
    return dict(x=x, bottom=bottom, w=w, floors=floors, roof=kind,
                wall=r.choice(REDS + REDS + ["obsidian"]), seed=r.randrange(10 ** 6), feat=feat)


def city_houses():
    mask = blocked_mask()
    tall = [(widths, floors, ["tile", "tile", "stepped", "flat", "onion"])
            for floors in (4, 3, 3, 2) for widths in ([40, 44, 50, 56], [28, 32, 36])]
    low = [([20, 24, 28], floors, ["tile", "stepped"]) for floors in (2, 1)]
    houses = pack(mask, (24, 1250), range(1276, 60, -2), tall, 41, make_house)
    for h in houses:
        mask.paste(255, (h["x"] - 1, h["bottom"] - house_height(h) + 10, h["x"] + h["w"] + 1, h["bottom"] + 1))
    houses += pack(mask, (24, 1250), range(1276, 60, -2), low, 42, make_house)
    return houses


def ghetto_shacks():
    m = Image.new("L", (W, H), 255)
    d = ImageDraw.Draw(m)
    d.polygon(GHETTO, fill=0)
    for pts, width, kind in STREETS:
        d.line(pts, fill=255, width=width + 3, joint="curve")
    d.line(MAIN_CHANNEL[0], fill=255, width=50)
    d.rectangle((1430, 1146, 1546, 1224), fill=255)  # soup kitchen and its queue
    rows = range(1278, 1000, -3)
    import numpy as np
    arr = np.array(m) > 0
    r = random.Random(77)
    out = []
    for bottom in rows:
        x = 1250
        while x < W - 30:
            seed = r.randrange(10 ** 6)
            sp = tent(seed) if r.random() < .22 else shack(seed)
            y0 = max(0, bottom - sp.height + 14)
            if not arr[y0:bottom + 1, x:x + sp.width].any():
                out.append((x, bottom, sp))
                arr[y0:bottom + 1, x:x + sp.width - 3] = True
                x += sp.width - 3
            else:
                x += 3
    return out


# ---------- ground ----------

def speckle(img, poly, colors, count, seed):
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).polygon(poly, fill=255)
    d = ImageDraw.Draw(img)
    r = random.Random(seed)
    xs = [p[0] for p in poly]
    ys = [p[1] for p in poly]
    for _ in range(count):
        x, y = r.randint(int(max(0, min(xs))), int(min(W - 1, max(xs)))), r.randint(int(max(0, min(ys))), int(min(H - 1, max(ys))))
        if m.getpixel((x, y)):
            d.rectangle((x, y, x + r.randint(1, 3), y + r.randint(0, 2)), fill=r.choice(colors))


def crack(d, r, x, y, n, step=9):
    """A glowing crack in cooled lava: a jagged line, hot in the middle."""
    pts = [(x, y)]
    a = r.uniform(0, 2 * math.pi)
    for _ in range(n):
        a += r.uniform(-.7, .7)
        x, y = x + math.cos(a) * step, y + math.sin(a) * step * .7
        pts.append((x, y))
    d.line(pts, fill=CRUST, width=4)
    d.line(pts, fill=LAVA_DEEP, width=2)
    d.line(pts[1:-1], fill=LAVA, width=1)
    return pts


def volcano(d, img):
    cx, cy = VOLCANO
    for k, (rx, ry, c) in enumerate(((300, 200, ASH_DARK), (250, 166, (78, 68, 70)), (190, 124, (66, 56, 60)),
                                       (130, 84, BASALT_LIGHT), (80, 52, BASALT))):
        d.polygon(blob(cx, cy + 20 - k * 8, rx, ry, 500 + k, jag=0.08, n=24), fill=c)
    r = random.Random(501)
    for _ in range(40):  # gullies down the slopes
        a = r.uniform(0, 2 * math.pi)
        x0, y0 = cx + math.cos(a) * 70, cy + math.sin(a) * 40
        x1, y1 = cx + math.cos(a) * r.uniform(170, 260), cy + 20 + math.sin(a) * r.uniform(110, 170)
        d.line((x0, y0, (x0 + x1) / 2 + r.randint(-8, 8), (y0 + y1) / 2, x1, y1), fill=(60, 52, 58), width=3)
    # crater with a lava lake
    d.ellipse((cx - 62, cy - 52, cx + 62, cy - 6), fill=BASALT_DARK, outline=INK)
    d.ellipse((cx - 48, cy - 44, cx + 48, cy - 12), fill=LAVA_DEEP)
    d.ellipse((cx - 38, cy - 38, cx + 34, cy - 16), fill=LAVA)
    for _ in range(14):
        x, y = cx + r.randint(-30, 26), cy + r.randint(-34, -20)
        d.ellipse((x, y, x + r.randint(3, 8), y + 3), fill=LAVA_HOT)
    # lava flows from the crater rim down the slope to the channel and the lava field
    for pts in ([(cx - 50, cy - 18), (cx - 80, cy + 20), (1540, 196)],
                [(cx + 10, cy - 8), (cx + 30, cy + 70), (cx + 10, cy + 150), (cx - 20, 360)],
                [(cx + 46, cy - 20), (cx + 110, cy + 40), (cx + 150, cy + 130)]):
        d.line(pts, fill=CRUST, width=12, joint="curve")
        d.line(pts, fill=LAVA_DEEP, width=8, joint="curve")
        d.line(pts, fill=LAVA, width=4, joint="curve")


def quarry(d, img):
    """Terraced cuts into the black glass, stepping down into the slope."""
    d.polygon(QUARRY, fill=BASALT_DARK, outline=INK)
    for k in range(5):
        p = blob(1300, 250 + k * 4, 112 - k * 20, 60 - k * 11, 71, jag=0.12, n=18)
        d.polygon(p, fill=(OBSIDIAN if k % 2 else OBS_MID), outline=INK)
        for x, y in p[::3]:
            d.line((x, y, x + 3, y - 4), fill=OBS_SHEEN)
    r = random.Random(72)
    for _ in range(30):
        x, y = 1300 + r.randint(-90, 90), 250 + r.randint(-44, 44)
        d.point((x, y), fill=OBS_LIGHT)
    d.line([(1300, 250), (1250, 300), (1270, 370)], fill=ASH_LIGHT, width=6)  # the ramp out, to the quarry road


def arena(d, img):
    """The Sport Arena in an old crater: the rim, red stone stands in rings, a field of crushed red stone."""
    cx, cy, rx, ry = ARENA
    d.polygon(blob(cx, cy, rx + 44, ry + 36, 601, jag=0.06, n=26), fill=BASALT, outline=INK)
    d.polygon(blob(cx, cy, rx + 30, ry + 24, 602, jag=0.04, n=26), fill=BASALT_LIGHT)
    for k in range(10):
        c = REDS[k % 3] if k % 2 else WHITE_D if k == 9 else shade(REDS[3], -10)
        d.ellipse((cx - rx - 24 + k * 6, cy - ry - 20 + k * 5, cx + rx + 24 - k * 6, cy + ry + 18 - k * 5), fill=c, outline=shade(c, -30))
    fx, fy = rx - 40, ry - 36
    d.ellipse((cx - fx, cy - fy, cx + fx, cy + fy), fill=WHITE, outline=INK)
    d.ellipse((cx - fx + 3, cy - fy + 3, cx + fx - 3, cy + fy - 3), fill=SAND)
    d.line((cx, cy - fy + 3, cx, cy + fy - 3), fill=WHITE)
    d.ellipse((cx - 20, cy - 14, cx + 20, cy + 14), outline=WHITE)
    for gx in (cx - fx + 14, cx + fx - 22):   # goals
        d.rectangle((gx, cy - 12, gx + 8, cy + 12), outline=WHITE)
    r = random.Random(603)
    for _ in range(900):   # the crowd in the stands
        a = r.uniform(0, 2 * math.pi)
        t = r.uniform(1.04, 1.32)
        x, y = cx + math.cos(a) * fx * t, cy + math.sin(a) * fy * t
        d.point((x, y), fill=r.choice((FLAG, WHITE, (70, 60, 70), (230, 180, 140), FLAG)))
    for a in (0, 90, 180, 270):  # tunnels through the stands
        x, y = cx + math.cos(math.radians(a)) * (rx + 10), cy + math.sin(math.radians(a)) * (ry + 8)
        d.rectangle((x - 9, y - 7, x + 9, y + 7), fill=BASALT_DARK, outline=INK)


def channels(d):
    for pts, width in CHANNELS:
        d.line(pts, fill=CRUST, width=width + 10, joint="curve")
        d.line(pts, fill=(110, 50, 40), width=width + 6, joint="curve")
        d.line(pts, fill=LAVA_DEEP, width=width + 1, joint="curve")
        d.line(pts, fill=LAVA, width=width - 5, joint="curve")
        d.line(pts, fill=LAVA_HOT, width=max(2, width // 4), joint="curve")
    r = random.Random(801)
    for pts, width in CHANNELS:   # crust floating on the lava
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            for _ in range(int(math.hypot(x1 - x0, y1 - y0) / 14)):
                t = r.random()
                x, y = x0 + (x1 - x0) * t + r.randint(-width // 3, width // 3), y0 + (y1 - y0) * t + r.randint(-width // 4, width // 4)
                d.ellipse((x - 3, y - 2, x + r.randint(2, 5), y + 2), fill=CRUST)


def lava_field(d, img):
    d.polygon(LAVA_FIELD, fill=BASALT)
    speckle(img, LAVA_FIELD, (BASALT_LIGHT, BASALT_DARK, BASALT_DARK), 5000, 902)
    r = random.Random(903)
    for _ in range(140):   # ropy folds of cooled lava
        x, y = r.randint(1270, 1790), r.randint(360, 990)
        if ImageDraw.ImageDraw.__name__ and point_in(LAVA_FIELD, x, y):
            d.arc((x - 14, y - 6, x + 14, y + 6), 200, 340, fill=BASALT_LIGHT)
    for _ in range(26):
        x, y = r.randint(1290, 1770), r.randint(380, 960)
        if point_in(LAVA_FIELD, x, y):
            crack(d, r, x, y, r.randint(4, 9))
    # a pool of open lava in the field, fed by the volcano flow
    d.polygon(blob(1600, 560, 70, 36, 904), fill=CRUST)
    d.polygon(blob(1600, 560, 58, 28, 905), fill=LAVA_DEEP)
    d.polygon(blob(1596, 558, 44, 20, 906), fill=LAVA)


def point_in(poly, x, y):
    inside = False
    for (x0, y0), (x1, y1) in zip(poly, poly[1:] + poly[:1]):
        if (y0 > y) != (y1 > y) and x < x0 + (y - y0) * (x1 - x0) / (y1 - y0):
            inside = not inside
    return inside


def ground(img):
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, W, H), fill=ASH)
    speckle(img, [(0, 0), (W, 0), (W, H), (0, H)], (ASH_LIGHT, ASH_DARK, ASH_DARK, (124, 100, 96)), 22000, 1)
    volcano(d, img)
    d.polygon(CITY, fill=FLOOR)
    speckle(img, CITY, ((90, 64, 62), (114, 86, 82), (84, 60, 60)), 16000, 2)
    arena(d, img)
    quarry(d, img)
    lava_field(d, img)
    d.polygon(GHETTO, fill=ASH_DARK)
    speckle(img, GHETTO, ((70, 66, 68), (100, 96, 96), (150, 146, 144)), 6000, 3)
    # the spaceport: a basalt apron with two pads
    d.polygon(SPACEPORT, fill=PAD, outline=INK)
    for x in range(40, 650, 24):
        d.line((x, 926, x, 1268), fill=(58, 54, 60))
    for cx, cy, rx, ry in PADS:
        d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=(78, 74, 80), outline=INK)
        d.ellipse((cx - rx + 8, cy - ry + 6, cx + rx - 8, cy + ry - 6), outline=WHITE, width=2)
        for k in range(12):
            a = 2 * math.pi * k / 12
            d.rectangle((cx + math.cos(a) * (rx - 3) - 2, cy + math.sin(a) * (ry - 3) - 2,
                         cx + math.cos(a) * (rx - 3) + 2, cy + math.sin(a) * (ry - 3) + 2), fill=FLAG if k % 2 else WHITE)
    # the palace grounds: an obsidian wall round red paving and black-sand gardens
    x0, y0, x1, y1 = GROUNDS
    d.rectangle(GROUNDS, fill=PAVE_DARK)
    for gx in (x0 + 16, x1 - 106):
        d.rectangle((gx, y1 - 90, gx + 90, y1 - 20), fill=(40, 36, 40), outline=INK)
        for yy in range(y1 - 86, y1 - 22, 4):
            d.line((gx + 3, yy, gx + 87, yy), fill=(56, 50, 56))
        for k in range(10):
            fx, fy = gx + 10 + (k % 5) * 17, y1 - 76 + (k // 5) * 36
            d.ellipse((fx - 4, fy - 3, fx + 4, fy + 3), fill=FLAG, outline=INK)
    d.rectangle(GROUNDS, outline=OBSIDIAN, width=6)
    d.rectangle(GROUNDS, outline=INK)
    d.rectangle((870, y1 - 6, 930, y1 + 1), fill=PAVE)  # the gate
    # the palace square with the eternal flame
    d.polygon(blob(900, 404, 192, 58, 31, jag=0.06, n=20), fill=PAVE_EDGE)
    d.polygon(PALACE_SQUARE, fill=PAVE)
    for rr in range(16, 190, 14):
        d.ellipse((900 - rr, 404 - rr * .28, 900 + rr, 404 + rr * .28), outline=PAVE_DARK)
    d.ellipse((870, 392, 930, 416), fill=OBSIDIAN, outline=INK)
    d.ellipse((876, 395, 924, 413), fill=LAVA_DEEP)
    d.ellipse((884, 398, 916, 410), fill=LAVA)
    # trade square
    d.polygon(TRADE_SQUARE, fill=PAVE)
    for rr in range(12, 110, 12):
        d.ellipse((900 - rr, 796 - rr * .3, 900 + rr, 796 + rr * .3), outline=PAVE_DARK)
    # lava channels, then the streets over them (where a street crosses a channel it is a bridge)
    channels(d)
    lava = channel_mask()
    for pts, width, kind in STREETS:
        if kind == "ash":
            d.line(pts, fill=(124, 118, 116), width=width, joint="curve")
            continue
        d.line(pts, fill=PAVE_EDGE, width=width + 3, joint="curve")
        d.line(pts, fill=PAVE, width=width, joint="curve")
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):   # setts
            n = int(math.hypot(bx - ax, by - ay) / 5)
            for i in range(n):
                x, y = ax + (bx - ax) * i / n, ay + (by - ay) * i / n
                if i % 2:
                    d.point((x + (i % 3) - 1, y), fill=PAVE_DARK)
    bridges(d, lava)


def bridges(d, lava):
    """A stone bridge wherever a street runs over a lava channel: the deck, red and white
    parapets along both sides, and a post at each corner."""
    for pts, width, kind in STREETS:
        run = []
        samples = []
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            ln = math.hypot(bx - ax, by - ay)
            for i in range(int(ln)):
                x, y = ax + (bx - ax) * i / ln, ay + (by - ay) * i / ln
                samples.append((x, y, (bx - ax) / ln, (by - ay) / ln))
        for x, y, ux, uy in samples + [(-1, -1, 0, 0)]:
            wet = 0 <= x < W and 0 <= y < H and lava.getpixel((int(x), int(y)))
            if wet:
                run.append((x, y, ux, uy))
            elif run:
                (x0, y0, ux, uy), (x1, y1, _, _) = run[0], run[-1]
                x0, y0, x1, y1 = x0 - ux * 14, y0 - uy * 14, x1 + ux * 14, y1 + uy * 14
                nx, ny = -uy, ux
                h = width / 2 + 3
                d.polygon([(x0 + nx * h, y0 + ny * h), (x1 + nx * h, y1 + ny * h), (x1 - nx * h, y1 - ny * h), (x0 - nx * h, y0 - ny * h)],
                          fill=PAVE_DARK, outline=INK)
                d.polygon([(x0 + nx * (h - 3), y0 + ny * (h - 3)), (x1 + nx * (h - 3), y1 + ny * (h - 3)),
                           (x1 - nx * (h - 3), y1 - ny * (h - 3)), (x0 - nx * (h - 3), y0 - ny * (h - 3))], fill=PAVE)
                for s in (-1, 1):
                    ax, ay, bx, by = x0 + nx * s * h, y0 + ny * s * h, x1 + nx * s * h, y1 + ny * s * h
                    d.line((ax, ay, bx, by), fill=INK, width=6)
                    d.line((ax, ay, bx, by), fill=WHITE, width=4)
                    n = max(1, int(math.hypot(bx - ax, by - ay) / 4))
                    for i in range(0, n, 2):
                        t = i / n
                        px, py = ax + (bx - ax) * t, ay + (by - ay) * t
                        d.rectangle((px - 1, py - 1, px + 1, py + 1), fill=FLAG)
                    for px, py in ((ax, ay), (bx, by)):
                        d.rectangle((px - 4, py - 4, px + 4, py + 4), fill=REDS[2], outline=INK)
                run = []


# ---------- the whole city ----------

PARTY = (150, 1196)   # where the Lastans stand by the Lasta
MARKERS = {1: (900, 344), 2: (330, 452), 3: (1066, 752), 4: (736, 764), 5: (444, 1192)}


def exterior():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    ground(img)
    sprites = []

    def put(sprite, x, bottom):
        if sprite is not None:
            sprites.append((bottom, sprite, int(x)))

    houses = city_houses()
    for hs in houses:
        put(house(hs), hs["x"] - M, hs["bottom"])
    for x, bottom, sp in ghetto_shacks():
        put(sp, x, bottom)
    pal = palace()
    put(pal, PALACE_AT[0], PALACE_AT[1])
    put(bazaar(), *BAZAAR_AT)
    put(exchange(), *EXCHANGE_AT)
    put(tower(), 200, 1012)
    put(hangar(), 40, 1012)
    put(lasta(), 118, 1140)
    put(warship(), 320, 1176)
    put(soup_kitchen(), 1440, 1196)
    r = random.Random(5)
    # the palace square: statues, soldiers along the edge, the balcony with Gregorio
    for x in (780, 1020):
        put(statue(), x - 15, 412)
    soldiers = [figure(cossack), figure(chokha)]
    for i, x in enumerate(range(752, 1060, 26)):
        if abs(x - 900) > 30:
            put(soldiers[i % 2], x - 8, 452)
    g = figure(gregorio)
    bx, by = pal.info["balcony"]
    put(g, PALACE_AT[0] + bx - g.width // 2, PALACE_AT[1] - pal.height + by + 1)
    for x in (684, 1116):
        put(brazier(), x - 6, 352)
    # the Grand Avenue: flags and braziers on both sides, the crowd behind them
    for (ax, ay), (bx2, by2) in zip(AVENUE, AVENUE[1:]):
        ln = math.hypot(bx2 - ax, by2 - ay)
        nx, ny = -(by2 - ay) / ln, (bx2 - ax) / ln
        for i in range(0, int(ln), 34):
            x, y = ax + (bx2 - ax) * i / ln, ay + (by2 - ay) * i / ln
            for sgn in (-1, 1):
                px, py = x + nx * sgn * 22, y + ny * sgn * 22
                put(flagpole() if (i // 34) % 2 else brazier(), px - 3, py)
                for k in range(2):
                    cx, cy = px + nx * sgn * (8 + 8 * k) + r.randint(-6, 6), py + ny * sgn * (8 + 8 * k) + r.randint(-3, 3)
                    if r.random() < .8:
                        c = citizen(r.randrange(10 ** 6))
                        put(c, cx - 8, cy)
    # the trade square
    for i, (x, y) in enumerate(((830, 790), (960, 808), (870, 818), (1000, 790))):
        put(stall((FLAG, (70, 60, 70), FLAG, (120, 150, 100))[i]), x, y)
    for x, y in ((800, 812), (930, 822), (1040, 818), (980, 770)):
        put(citizen(r.randrange(10 ** 6)), x, y)
    # the arena: a match on the field
    cx, cy = ARENA[0], ARENA[1]
    for k in range(8):
        hair = (40, 30, 30)
        sp = person(hair, FLAG if k < 4 else WHITE, (40, 36, 44))
        put(sp, cx - 120 + k * 32 + r.randint(-6, 6), cy - 30 + r.randint(-30, 60))
    # the quarry: crane, blocks, carts, workers
    put(crane(), 1196, 300)
    for k in range(7):
        put(obsidian_block(k), 1200 + (k % 4) * 20, 330 + (k // 4) * 12)
    put(cart(), 1258, 340)
    put(cart(), 1322, 310)
    for k, (x, y) in enumerate(((1280, 230), (1320, 270), (1250, 290), (1350, 240))):
        put(worker(k), x, y)
    # the lava field: spatter cones and steam vents
    for k in range(18):
        x, y = r.randint(1290, 1760), r.randint(400, 960)
        if point_in(LAVA_FIELD, x, y) and not (1520 < x < 1680 and 520 < y < 600):
            put(hornito(k) if k % 3 else steam_vent(k), x, y)
    # the checkpoint on the bridge to the ghetto
    for x in (1238, 1262):
        put(figure(chokha), x - 8, 1072)
    put(flagpole(30), 1276, 1066)
    # the ghetto: people in the lanes and the queue at the soup kitchen
    for k in range(10):
        put(refugee(k), 1440 + k * 9, 1214 + (k % 2) * 3)
    for k, (x, y) in enumerate(((1330, 1100), (1380, 1150), (1600, 1150), (1660, 1128), (1520, 1080), (1700, 1240), (1300, 1250))):
        put(refugee(20 + k), x, y)
    # citizens in the streets
    for pts, width, kind in STREETS[1:18]:
        for (ax, ay), (bx2, by2) in zip(pts, pts[1:]):
            if r.random() < .7:
                t = r.random()
                put(citizen(r.randrange(10 ** 6)), ax + (bx2 - ax) * t - 8, ay + (by2 - ay) * t + 6)
    # the Lastans and Malko with an honour guard
    for k, path in enumerate(("player_blue.png", "smokva/donat.png", "skamp/opto.png", "iskra/npcs/veki.png")):
        put(load_sprite(ROOT / "assets/art" / path), PARTY[0] + k * 22, PARTY[1])
    put(figure(highlander), PARTY[0] + 110, PARTY[1] + 2)
    for k, x in enumerate(range(300, 620, 24)):
        put(soldiers[k % 2], x, 1224)

    sprites.sort(key=lambda s: s[0])
    fires = []
    chimneys = []
    for bottom, sprite, x in sprites:
        if sprite.width < 60:
            shadow(img, x + 3, bottom - 3, x + sprite.width + 3, bottom + 3)
        top = int(bottom - sprite.height + 1)
        img.alpha_composite(sprite, (x, top))
        if "fire" in sprite.info:
            fx, fy = sprite.info["fire"]
            fires.append((x + fx, top + fy))
        if "chimney" in sprite.info:
            cx2, cy2 = sprite.info["chimney"]
            chimneys.append((x + cx2, top + cy2))
    smoke(img, chimneys)
    light(img, fires)
    overlays(img)
    return img


def smoke(img, chimneys):
    layer = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(layer)
    r = random.Random(23)
    for cx, cy in chimneys:
        if r.random() < .4:
            for k in range(4, -1, -1):
                rr = 2 + k
                d.ellipse((cx + k * 3 - rr, cy - k * 5 - rr, cx + k * 3 + rr, cy - k * 5 + rr), fill=(170, 164, 166, 200 - k * 34))
    img.alpha_composite(layer)


def light(img, fires):
    """Dim the whole scene under the ash sky, then let the lava and the fires glow."""
    import numpy as np
    img.alpha_composite(Image.new("RGBA", (W, H), (40, 12, 24, 54)))
    a = np.array(img)
    hot = ((a[..., 0] > 200) & (a[..., 1] > 70) & (a[..., 1] < 230) & (a[..., 2] < 90)).astype("uint8") * 255
    m = Image.fromarray(hot, "L")
    md = ImageDraw.Draw(m)
    for x, y in fires:
        md.ellipse((x - 3, y - 3, x + 3, y + 3), fill=255)
    glow = m.filter(ImageFilter.GaussianBlur(10)).point(lambda v: min(150, v * 2))
    layer = Image.new("RGBA", (W, H), (255, 120, 40, 0))
    layer.putalpha(glow)
    img.alpha_composite(layer)


def overlays(img):
    """The volcano's plume drifting south over the lava field, and the ash that falls from it,
    heaviest on the ghetto."""
    layer = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(layer)
    r = random.Random(61)
    path = [(1610, 70), (1640, 260), (1620, 520), (1580, 800), (1540, 1080), (1520, 1280)]
    for (x0, y0), (x1, y1) in zip(path, path[1:]):
        for i in range(12):
            t = i / 12
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            rr = 30 + (y / H) * 90
            for _ in range(2):
                ox, oy = r.randint(-30, 30), r.randint(-20, 20)
                d.ellipse((x + ox - rr, y + oy - rr * .6, x + ox + rr, y + oy + rr * .6), fill=(90, 84, 88, 16))
    img.alpha_composite(layer)
    d = ImageDraw.Draw(img)
    for _ in range(9000):
        x, y = r.randrange(W), r.randrange(H)
        heavy = point_in(GHETTO, x, y) or point_in(LAVA_FIELD, x, y)
        if heavy or r.random() < .25:
            c = r.choice(((200, 196, 196), (170, 166, 168), (226, 222, 220)))
            d.point((x, y), fill=c)
            if heavy and r.random() < .3:
                d.point((x + 1, y + 1), fill=c)


def labels(img):
    d = ImageDraw.Draw(img)
    parade = [(PARTY[0] + 40, PARTY[1] + 10), (280, 1242), (636, 1242), (640, 1000)] + AVENUE[:-1] + [(900, 350)]
    dashed(d, parade, WHITE, 6, 3, 4)
    dashed(d, parade, ROUTE, 6, 3, 2)
    for n, (x, y) in MARKERS.items():
        marker(d, x, y, n)
    for text, x, y in (("LANDING: the Lasta, Malko waits", 230, 1012), ("BREECIAN WARSHIP", 470, 1030),
                       ("SPACEPORT", 330, 934), ("GRAND AVENUE (parade)", 960, 600), ("GREAT BRIDGE", 660, 846),
                       ("TRADE CENTER: THE BAZAAR", 734, 640), ("TRADE CENTER: THE EXCHANGE", 1060, 576),
                       ("PALACE of Gregorio", 900, 64), ("PALACE SQUARE (eternal flame)", 900, 462),
                       ("SPORT ARENA (old crater)", 330, 140), ("OBSIDIAN QUARRY", 1300, 176), ("VOLCANO", 1610, 18), ("LAVA FIELD", 1520, 460),
                       ("LENOVIJAN GHETTO (under the ash)", 1520, 1250), ("CHECKPOINT BRIDGE", 1200, 1030),
                       ("LOWER TOWN", 950, 1000), ("OLD TOWN", 420, 820)):
        sign(img, x, y, text, bg=GOLD, fg=INK)
    sign(img, 60, 10, "PHOENIX", bg=INK)


# ---------- separate areas (rooms at 1x; the levels sheet shows them at 2x) ----------

def room(w, h, floor="red"):
    """A room seen from straight above: the floor, a strip of back wall and a thick outline."""
    img, d = canvas(w, h)
    r = random.Random(w * 31 + h)
    if floor == "red":
        for y in range(0, h, 6):
            for x in range(-(y % 12) // 2, w, 10):
                d.rectangle((x, y, x + 8, y + 4), fill=shade(REDS[3], r.choice((-26, -16, -8))))
    elif floor == "obsidian":
        for y in range(0, h, 8):
            for x in range(0, w, 8):
                d.rectangle((x, y, x + 7, y + 7), fill=OBSIDIAN if (x + y) // 8 % 2 else OBS_MID)
        for _ in range(w * h // 120):
            d.point((r.randrange(w), r.randrange(h)), fill=OBS_SHEEN)
    elif floor == "wood":
        for y in range(0, h, 4):
            d.rectangle((0, y, w, y + 3), fill=WOOD_LIGHT if (y // 4) % 2 else (140, 96, 62))
            d.line(((y * 7) % w, y, (y * 7) % w, y + 3), fill=WOOD)
    elif floor == "metal":
        d.rectangle((0, 0, w, h), fill=STEEL_DARK)
        for y in range(0, h, 10):
            d.line((0, y, w, y), fill=(84, 88, 100))
        for x in range(0, w, 14):
            d.line((x, 0, x, h), fill=(84, 88, 100))
        for y in range(5, h, 10):
            for x in range(4, w, 14):
                d.point((x, y), fill=STEEL)
    else:  # sand: the arena floor and the tunnels under it
        d.rectangle((0, 0, w, h), fill=SAND)
        for _ in range(w * h // 30):
            d.point((r.randrange(w), r.randrange(h)), fill=shade(SAND, r.choice((-20, 14))))
    wall = OBSIDIAN if floor in ("obsidian", "metal") else REDS[1]
    d.rectangle((0, 0, w - 1, 7), fill=wall)
    folk_band(d, 1, w - 2, 4) if floor != "metal" else d.line((0, 6, w, 6), fill=FLAG)
    d.rectangle((0, 0, w - 1, h - 1), outline=INK, width=2)
    return img, d


def rug(d, b):
    x0, y0, x1, y1 = b
    d.rectangle(b, fill=FLAG, outline=INK)
    d.rectangle((x0 + 2, y0 + 2, x1 - 2, y1 - 2), outline=WHITE)
    for y in range(y0 + 5, y1 - 3, 6):
        d.point(((x0 + x1) // 2, y), fill=WHITE)


def stairs(d, b, down=False):
    x0, y0, x1, y1 = b
    d.rectangle(b, fill=INK if down else REDS[2])
    for i, y in enumerate(range(y0 + 1, y1, 3)):
        c = shade(WHITE_D, -i * 14) if down else shade(REDS[3], i * 5)
        d.rectangle((x0 + 1, y, x1 - 1, y + 1), fill=c)
    d.rectangle(b, outline=INK)


def ladder_v(d, x, y0, y1):
    d.line((x, y0, x, y1), fill=STEEL_DARK)
    d.line((x + 5, y0, x + 5, y1), fill=STEEL_DARK)
    for y in range(y0 + 1, y1, 3):
        d.line((x, y, x + 5, y), fill=STEEL)


def door_gap(d, x, y, w=10):
    d.rectangle((x, y - 3, x + w, y), fill=DOOR)


def column(d, x, y):
    d.ellipse((x - 3, y - 3, x + 3, y + 3), fill=WHITE, outline=INK)


def tbl(d, x, y, w=12, h=8, chairs=True):
    if chairs:
        for cx, cy in ((x - 4, y + 2), (x + w + 1, y + 2), (x + w // 2 - 1, y - 4), (x + w // 2 - 1, y + h + 1)):
            d.rectangle((cx, cy, cx + 3, cy + 3), fill=WOOD_DARK, outline=INK)
    d.rectangle((x, y, x + w, y + h), fill=WOOD, outline=INK)


def place(img, who, x, y):
    img.alpha_composite(who, (int(x), int(y - who.height)))


def great_hall():
    """Palace, ground floor: the great hall with the throne, columns, banners and the grand stairs."""
    img, d = room(150, 90, "obsidian")
    rug(d, (64, 14, 86, 86))
    for y in (22, 44, 66):
        for x in (40, 110):
            column(d, x, y)
    d.rectangle((62, 8, 88, 16), fill=REDS[2], outline=INK)    # the dais
    d.rectangle((70, 9, 80, 15), fill=FLAG, outline=INK)       # throne
    d.rectangle((72, 8, 78, 10), fill=WHITE)
    for x in (20, 50, 100, 130):
        banner(d, x, 8, 10)
    for x in (12, 138):
        img.alpha_composite(brazier(), (x - 6, 30))
    stairs(d, (4, 50, 26, 80))                                 # grand stairs up, west side
    door_gap(d, 66, 89, 18)
    place(img, figure(gregorio), 67, 24)
    for k, fn in enumerate((highlander, cossack)):
        place(img, figure(fn), 44 + k * 52, 40)
    return img, [(75, 82, 1), (15, 66, 6)], "PALACE GROUND FLOOR: GREAT HALL"


def palace_upper():
    """Palace, first floor: Gregorio's study, the council room and the balcony over the doors."""
    img, d = room(150, 90, "red")
    d.rectangle((54, 8, 56, 70), fill=REDS[1], outline=INK)    # walls between the rooms
    d.rectangle((94, 8, 96, 70), fill=REDS[1], outline=INK)
    d.rectangle((54, 36, 56, 46), fill=shade(REDS[3], -16))
    d.rectangle((94, 36, 96, 46), fill=shade(REDS[3], -16))
    # the council room (west): a long table for Gregorio and his four Admins
    tbl(d, 14, 26, 28, 12)
    for x in (16, 24, 32, 40):
        d.rectangle((x, 20, x + 3, 23), fill=WOOD_DARK, outline=INK)
    d.rectangle((6, 46, 42, 54), fill=WHITE_D, outline=INK)   # front map; leave room to pass below it
    d.line((10, 52, 38, 50), fill=FLAG)
    # the study (east): desk, a cabinet of papers, the strongbox
    d.rectangle((104, 20, 132, 30), fill=WOOD, outline=INK)
    d.rectangle((108, 22, 116, 26), fill=WHITE)
    d.rectangle((134, 10, 144, 40), fill=WOOD_DARK, outline=INK)
    d.rectangle((120, 52, 134, 62), fill=STEEL_DARK, outline=INK)
    d.point((127, 57), fill=FLAG)
    # the balcony room (middle) and the balcony itself
    rug(d, (64, 14, 86, 70))
    d.rectangle((40, 70, 110, 88), fill=WHITE_D, outline=INK)
    for x in range(42, 110, 4):
        d.line((x, 84, x, 87), fill=INK)
    d.rectangle((68, 68, 82, 72), fill=DOOR)
    stairs(d, (4, 64, 26, 86), down=True)
    place(img, figure(gregorio), 67, 86)
    return img, [(15, 76, 6), (75, 64, 7)], "PALACE 1ST FLOOR: STUDY, COUNCIL, BALCONY"


def palace_section():
    """The palace cut through from the side: the great hall, the first floor, the balcony over
    the portal, the roof and the dome; the grand stairs inside."""
    img, d = canvas(230, 170)
    d.rectangle((0, 0, 230, 170), fill=(70, 52, 60))           # ash sky
    d.rectangle((0, 150, 230, 170), fill=PAVE)                 # the palace square
    d.line((0, 150, 230, 150), fill=PAVE_EDGE)
    x0, x1 = 50, 200
    rng = random.Random(3)
    red_wall(d, (x0 - 4, 54, x1 + 4, 150), REDS[1], rng)
    for (yb, yt), col in zip(((150, 104), (104, 60)), ((60, 50, 66), shade(REDS[3], -30))):
        d.rectangle((x0, yt + 3, x1, yb - 1), fill=col)
        d.rectangle((x0 - 4, yb - 2, x1 + 4, yb + 1), fill=OBSIDIAN)
    obsidian_roof(d, x0 - 4, x1 + 4, 58, 20, rng)
    onion(d, 125, 38, 10, FLAG)
    # great hall: columns, the throne at the back, banners
    for x in (70, 100, 150, 180):
        d.rectangle((x, 108, x + 4, 148), fill=WHITE, outline=INK)
    d.rectangle((180, 136, 194, 148), fill=FLAG, outline=INK)
    banner(d, 120, 108, 14)
    banner(d, 160, 108, 14)
    # grand stairs, hall -> first floor
    for i in range(10):
        d.rectangle((x0 + 4 + i * 4, 146 - i * 4, x0 + 10 + i * 4, 148 - i * 4), fill=REDS[3], outline=INK)
    # first floor: the balcony room at the front, the council room, the study at the back
    for x in (96, 150):
        d.rectangle((x, 63, x + 2, 102), fill=REDS[2], outline=INK)
        d.rectangle((x, 84, x + 2, 102), fill=DOOR)
    for x in (62, 112, 128, 170, 186):
        d.rectangle((x, 70, x + 6, 82), fill=GLOW, outline=WHITE)
    banner(d, 80, 66, 12)
    d.rectangle((104, 92, 144, 96), fill=WOOD, outline=INK)          # the council table
    for x in (108, 118, 128, 138):
        d.rectangle((x, 88, x + 3, 91), fill=WOOD_DARK, outline=INK)
    d.rectangle((160, 92, 180, 96), fill=WOOD, outline=INK)          # the study desk and the strongbox
    d.line((164, 96, 164, 102), fill=WOOD_DARK)
    d.line((176, 96, 176, 102), fill=WOOD_DARK)
    d.rectangle((186, 92, 196, 102), fill=STEEL_DARK, outline=INK)
    d.point((191, 97), fill=FLAG)
    d.rectangle((x0 - 4, 70, x0, 102), fill=DOOR, outline=INK)
    # the balcony out over the portal
    d.rectangle((x0 - 30, 100, x0 - 4, 104), fill=WHITE, outline=INK)
    for x in range(x0 - 30, x0 - 4, 4):
        d.line((x, 92, x, 100), fill=WHITE_D)
    d.line((x0 - 30, 92, x0 - 4, 92), fill=INK)
    # the portal on the ground floor
    d.rectangle((x0 - 4, 118, x0, 150), fill=(110, 30, 30), outline=INK)
    for i in range(4):
        d.rectangle((x0 - 14 - i * 6, 150 - 3 * i - 3, x0 - 4, 150 - 3 * i), fill=shade(REDS[3], -i * 8), outline=INK)
    place(img, figure(gregorio), x0 - 26, 100)
    marks = [(x0 - 10, 158, 1), (x0 + 30, 126, 6), (x0 - 16, 84, 7)]
    return img, marks


def under_arena():
    """Under the stands: the tunnel from the street, changing rooms, a weapons and kit store,
    and the ramp up onto the field."""
    img, d = room(150, 70, "sand")
    d.rectangle((0, 28, 150, 44), fill=shade(SAND, -24))         # the main tunnel
    for x in range(10, 150, 24):
        d.arc((x - 8, 24, x + 8, 48), 180, 360, fill=REDS[2], width=2)
    for k, x0 in enumerate((6, 52, 98)):                         # rooms off the tunnel
        d.rectangle((x0, 8, x0 + 40, 26), fill=shade(REDS[3], -34), outline=INK)
        d.rectangle((x0 + 16, 24, x0 + 26, 28), fill=DOOR)
        if k < 2:
            for bx in range(x0 + 3, x0 + 38, 7):                 # benches and lockers
                d.rectangle((bx, 10, bx + 4, 14), fill=(FLAG if k == 0 else WHITE), outline=INK)
            d.rectangle((x0 + 4, 18, x0 + 36, 21), fill=WOOD, outline=INK)
        else:
            for bx in range(x0 + 3, x0 + 38, 6):                 # racks of practice spears and balls
                d.line((bx, 10, bx + 2, 22), fill=WOOD_LIGHT)
            d.ellipse((x0 + 28, 16, x0 + 34, 22), fill=WHITE, outline=INK)
    stairs(d, (120, 48, 146, 66))                                # ramp up to the field
    d.rectangle((0, 30, 3, 42), fill=DOOR)                       # the street tunnel
    for k, sp in enumerate((person((40, 30, 30), FLAG, (40, 36, 44)), person((40, 30, 30), WHITE, (40, 36, 44)))):
        place(img, sp, 40 + k * 40, 44)
    return img, [(8, 50, 2), (133, 58, 8)], "UNDER THE ARENA (tunnels and rooms)"


def bazaar_ground():
    img, d = room(150, 60, "red")
    r = random.Random(4)
    for row, y in enumerate((14, 34)):
        for x in range(8, 112, 20):
            c = r.choice((FLAG, (70, 60, 70), (120, 150, 100), WHITE_D))
            d.rectangle((x, y, x + 14, y + 8), fill=WOOD, outline=INK)
            for i, xx in enumerate(range(x, x + 14, 4)):
                d.rectangle((xx, y - 3, xx + 4, y), fill=c if i % 2 else WHITE, outline=INK)
            for xx in range(x + 2, x + 13, 3):
                d.point((xx, y + 4), fill=r.choice(((214, 120, 60), (120, 170, 90), (180, 60, 60), OBSIDIAN)))
    stairs(d, (132, 10, 146, 30))
    for x in range(10, 140, 12):
        door_gap(d, x, 59, 8)
    for k in range(4):
        place(img, citizen(300 + k), 16 + k * 34, 52)
    return img, [(60, 52, 4), (139, 22, 9)], "BAZAAR: GROUND FLOOR (stalls)"


def bazaar_gallery():
    img, d = room(150, 60, "wood")
    # The open well over the stalls stops 14 px short of the stairs, so there is room to walk
    # from the stairs up to the cloth bales (the walk grid needs more than 8 px between them).
    d.rectangle((20, 26, 116, 44), fill=(54, 40, 40), outline=INK)
    for x in range(22, 116, 6):
        d.line((x, 26, x, 44), fill=WHITE_D)
    for x in range(26, 114, 16):                                     # the stall roofs seen from above
        d.rectangle((x, 30, x + 10, 40), fill=FLAG if x % 32 else WHITE, outline=INK)
    tbl(d, 8, 48, 10, 6)                                             # a tea room on the gallery
    tbl(d, 32, 48, 10, 6)
    d.rectangle((60, 9, 100, 14), fill=WOOD_DARK, outline=INK)       # bales of cloth
    for x in range(62, 100, 6):
        d.rectangle((x, 10, x + 4, 13), fill=(FLAG, WHITE_D, (120, 150, 100))[x % 3])
    stairs(d, (132, 10, 146, 30), down=True)
    return img, [(139, 22, 9)], "BAZAAR: UPPER GALLERY"


def exchange_floor():
    """The trading floor under the dome: a ring counter, the price boards, the money changers."""
    img, d = room(120, 90, "obsidian")
    d.ellipse((20, 18, 100, 82), fill=REDS[3], outline=INK)
    d.ellipse((34, 30, 86, 70), fill=OBSIDIAN, outline=WHITE)
    d.ellipse((50, 42, 70, 58), fill=WHITE, outline=INK)             # the Breecian seal in the floor
    d.ellipse((55, 46, 65, 54), fill=FLAG)
    for a in range(0, 360, 30):
        x, y = 60 + math.cos(math.radians(a)) * 34, 50 + math.sin(math.radians(a)) * 26
        d.rectangle((x - 3, y - 2, x + 3, y + 2), fill=WOOD, outline=INK)
    d.rectangle((10, 8, 110, 14), fill=INK)                          # the price boards on the back wall
    for x in range(12, 108, 6):
        d.point((x, 10), fill=GLOW)
        d.point((x + 2, 12), fill=FLAG)
    stairs(d, (4, 60, 16, 84))
    door_gap(d, 52, 89, 16)
    for k in range(3):
        place(img, citizen(400 + k), 30 + k * 28, 30 + (k % 2) * 40)
    return img, [(60, 82, 3), (10, 72, 10)], "EXCHANGE: TRADING FLOOR"


def exchange_ring():
    img, d = room(120, 90, "red")
    d.ellipse((10, 12, 110, 86), fill=(48, 40, 48), outline=INK)     # the open well down to the floor
    d.ellipse((22, 22, 98, 76), fill=OBSIDIAN)
    d.ellipse((50, 42, 70, 58), fill=WHITE)
    d.ellipse((55, 46, 65, 54), fill=FLAG)
    d.arc((10, 12, 110, 86), 0, 360, fill=WHITE, width=2)            # the railing of the ring gallery
    for (x, y) in ((14, 14), (100, 14), (100, 74)):                  # offices in the corners
        d.rectangle((x - 4, y - 4, x + 8, y + 6), fill=WOOD, outline=INK)
    stairs(d, (4, 60, 16, 84), down=True)
    return img, [(10, 72, 10)], "EXCHANGE: RING GALLERY"


def warship_hold():
    img, d = room(160, 60, "metal")
    for x in range(10, 90, 16):                                     # crates of supplies
        for y in (12, 26):
            d.rectangle((x, y, x + 12, y + 10), fill=WOOD, outline=INK)
            d.line((x, y, x + 12, y + 10), fill=WOOD_DARK)
    d.rectangle((100, 12, 130, 40), fill=STEEL, outline=INK)        # a landing craft
    d.polygon([(130, 14), (140, 26), (130, 38)], fill=STEEL, outline=INK)
    d.line((104, 26, 128, 26), fill=FLAG)
    d.polygon([(60, 59), (96, 59), (90, 48), (66, 48)], fill=STEEL, outline=INK)   # the ramp
    ladder_v(d, 146, 10, 50)
    place(img, figure(chokha), 40, 54)
    return img, [(78, 54, 5), (149, 30, 11)], "WARSHIP: HOLD (ramp down to the pad)"


def warship_bridge():
    img, d = room(160, 60, "metal")
    d.rectangle((10, 10, 150, 18), fill=GLASS, outline=INK)         # the window band
    for x in range(14, 150, 8):
        d.line((x, 11, x + 3, 17), fill=OBS_SHEEN)
    for x in range(20, 140, 24):                                    # consoles
        d.rectangle((x, 22, x + 14, 28), fill=OBSIDIAN, outline=INK)
        d.point((x + 4, 24), fill=GLOW)
        d.point((x + 9, 25), fill=FLAG)
    d.ellipse((70, 34, 90, 50), fill=FLAG, outline=INK)              # the captain's chair
    d.ellipse((75, 38, 85, 46), fill=WHITE)
    ladder_v(d, 146, 30, 54)
    place(img, figure(highlander), 64, 56)
    return img, [(149, 44, 11)], "WARSHIP: BRIDGE"


# ---------- the levels sheet ----------

def plan_view(houses):
    """The ground level from straight above at half size: floor, streets, lava, buildings."""
    img = Image.new("RGBA", (W, H), ASH + (255,))
    d = ImageDraw.Draw(img)
    cx, cy = VOLCANO
    d.polygon(blob(cx, cy + 20, 300, 200, 500, jag=0.08, n=24), fill=ASH_DARK)
    d.polygon(CITY, fill=FLOOR)
    d.polygon(LAVA_FIELD, fill=BASALT)
    d.polygon(GHETTO, fill=(96, 92, 94))
    d.polygon(QUARRY, fill=OBSIDIAN)
    d.polygon(SPACEPORT, fill=PAD)
    for pts, width in CHANNELS:
        d.line(pts, fill=LAVA, width=width, joint="curve")
    ax, ay, rx, ry = ARENA
    d.ellipse((ax - rx - 24, ay - ry - 20, ax + rx + 24, ay + ry + 18), fill=(150, 90, 120), outline=INK, width=2)
    d.ellipse((ax - rx + 40, ay - ry + 36, ax + rx - 40, ay + ry - 36), fill=SAND, outline=INK, width=2)
    for pts, width, kind in STREETS:
        d.line(pts, fill=(124, 118, 116) if kind == "ash" else PAVE, width=width, joint="curve")
    d.polygon(PALACE_SQUARE, fill=PAVE)
    d.polygon(TRADE_SQUARE, fill=PAVE)
    for hs in houses:
        d.rectangle((hs["x"], hs["bottom"] - house_height(hs) + 10, hs["x"] + hs["w"], hs["bottom"]), fill=(120, 70, 60), outline=INK, width=2)
    for x, bottom, sp in ghetto_shacks():
        d.rectangle((x + 2, bottom - sp.height + 14, x + sp.width - 4, bottom), fill=(130, 126, 120), outline=INK)
    d.rectangle((PALACE_AT[0] + 14, PALACE_AT[1] - 180, PALACE_AT[0] + 426, PALACE_AT[1]), fill=GOLD, outline=INK, width=3)
    bx, bb = BAZAAR_AT
    d.rectangle((bx + 10, bb - 66, bx + 250, bb), fill=(110, 170, 200), outline=INK, width=3)
    ex, eb = EXCHANGE_AT
    d.rectangle((ex + 20, eb - 80, ex + 200, eb), fill=(110, 170, 200), outline=INK, width=3)
    d.rectangle((326, 1046, 614, 1170), fill=FLAG, outline=INK, width=3)    # the warship
    d.rectangle((126, 1060, 280, 1136), fill=(170, 170, 180), outline=INK, width=2)  # the Lasta
    return img.resize((W // 2, H // 2), Image.BOX)


LEGEND = [
    "1  Palace doors: palace square -> great hall",
    "2  Arena tunnel: street -> under the arena",
    "3  Exchange doors: trade square -> trading floor",
    "4  Bazaar arcade: trade square -> stalls (ground floor)",
    "5  Warship ramp: landing pad -> hold",
    "6  Grand stairs: great hall <-> 1st floor",
    "7  Balcony door: balcony room -> balcony over the doors",
    "8  Ramp: under the arena -> the field",
    "9  Bazaar stairs: stalls <-> upper gallery",
    "10 Exchange stairs: trading floor <-> ring gallery",
    "11 Ladder: hold <-> bridge",
]


def levels_sheet(concept):
    sheet = Image.new("RGBA", (1700, 1300), (40, 34, 58, 255))
    d = ImageDraw.Draw(sheet)

    def label(x, y, title):
        d.rectangle((x, y, x + int(d.textlength(title, font=FONT)) + 8, y + 13), fill=GOLD, outline=INK)
        d.text((x + 4, y + 1), title, font=FONT, fill=INK)

    def panel(img, x, y, title, marks=(), note=""):
        big = img.resize((img.width * 2, img.height * 2), Image.NEAREST)
        sheet.alpha_composite(big, (x, y + 18))
        label(x, y, title)
        for mx, my, n in marks:
            marker(d, x + mx * 2, y + 18 + my * 2, n, 8)
        if note:
            d.text((x, y + 22 + big.height), note, font=FONT, fill=CREAM, spacing=3)

    # left: the ground plan at half size and the connections
    sheet.alpha_composite(plan_view(city_houses()), (20, 28))
    label(20, 10, "GROUND LEVEL (plan, half size)")
    for text, x, y in (("PALACE", 900, 200), ("ARENA", 330, 300), ("BAZAAR", 734, 690), ("EXCHANGE", 1060, 680),
                       ("SPACEPORT", 330, 960), ("WARSHIP", 470, 1090), ("LAVA FIELD", 1520, 600), ("GHETTO", 1520, 1150),
                       ("VOLCANO", 1610, 60), ("QUARRY", 1300, 250)):
        sign(sheet, 20 + x // 2, 28 + y // 2, text)
    for n, (x, y) in MARKERS.items():
        marker(d, 20 + x // 2, 28 + y // 2, n, 7)
    d.text((20, 674), "Gold: the palace. Blue: the two Trade Centers. Red: the warship. Pink: the arena stands round the field.\n"
                      "Brown: houses; grey: the ghetto shacks. Numbers 1-5 are the doors from the city into separate areas.",
           font=FONT, fill=CREAM, spacing=3)
    label(20, 712, "CONNECTIONS (numbers on both sheets)")
    d.text((20, 732), "\n".join(LEGEND), font=FONT, fill=CREAM, spacing=3)
    # bottom left: the ghetto at 2x, and under the arena
    panel(concept.crop((1160, 1000, 1460, 1150)), 20, 905, "A STREET, CLOSER: the checkpoint bridge and the ghetto (2x)", (),
          "Two soldiers hold the only bridge over the lava into the ghetto. Shacks of scrap sheet and tarps,\n"
          "tents in the gaps, old green-white Lenovijan flags, ash on every roof.")
    img, marks, title = under_arena()
    panel(img, 640, 905, title, marks,
          "The tunnel (2) from the street runs under the\nstands past the changing rooms and the kit store\nto the ramp (8) up onto the field.")
    # right: the palace
    sec, sec_marks = palace_section()
    panel(sec, 960, 10, "PALACE, CUT THROUGH", sec_marks,
          "Great hall on the ground floor; the grand stairs (6) up to the study, the council room\n"
          "and the balcony room; the balcony (7) over the doors, where Gregorio watches the parade.")
    for k, fn in enumerate((great_hall, palace_upper)):
        img, marks, title = fn()
        panel(img, 960 + k * 330, 432, title, marks)
    for k, fn in enumerate((exchange_floor, exchange_ring)):
        img, marks, title = fn()
        panel(img, 1440, 10 + k * 205, title, marks)
    for k, fn in enumerate((warship_hold, warship_bridge)):
        img, marks, title = fn()
        panel(img, 960 + k * 340, 660, title, marks)
    for k, fn in enumerate((bazaar_ground, bazaar_gallery)):
        img, marks, title = fn()
        panel(img, 960 + k * 330, 830, title, marks)
    panel(concept.crop((700, 640, 1040, 780)), 960, 1000, "A STREET, CLOSER: the Grand Avenue at the trade square (2x)", (),
          "")
    return sheet


def main():
    img = exterior()
    plain = img.copy()   # the close-ups on the levels sheet are cut from the map without labels
    labels(img)
    sheet = Image.new("RGBA", (W, H + 70), (40, 34, 58, 255))
    sheet.alpha_composite(img, (0, 0))
    d = ImageDraw.Draw(sheet)
    d.text((12, H + 8),
           "Phoenix, capital of Breecia, on a volcanic planet: red stone and black obsidian from the quarry on the volcano. South-west: the spaceport, the Lasta lands beside the warship and Malko waits.\n"
           "Red line: the parade, over the Great Bridge, through the trade square between the two Trade Centers, up the Grand Avenue to the palace square, Gregorio on the balcony. North-west: the Arena in an old crater.\n"
           "East: the lava field; past the checkpoint bridge at its south end, the Lenovijan ghetto under the falling ash. Numbers: doors to separate areas (levels sheet).",
           font=FONT, fill=CREAM, spacing=4)
    sheet.convert("RGB").save(OUT)
    levels_sheet(plain).convert("RGB").save(LEVELS_OUT)
    print(OUT.relative_to(ROOT), LEVELS_OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
