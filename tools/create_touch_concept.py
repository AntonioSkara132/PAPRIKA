#!/usr/bin/env python3
"""Concept sheets for Touch, the New Republic's grain planet that BugBeard besieges.

Writes art/concepts/touch_concept.png (labelled overview) and
art/concepts/touch_concept_levels.png (every level and how they connect).
The same numbers mark the same doors, stairs and ladders on both sheets.
Run with: /usr/bin/python3 tools/create_touch_concept.py
"""
from pathlib import Path
import math
import random
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter

sys.path.insert(0, str(Path(__file__).parent))
from create_otpornik_concept import INK, FONT, canvas, shadow, load_sprite, blob, wobble  # noqa: E402
from create_skamp_concept import person, marker, dashed, ladder_v, stairs, shade  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/concepts"
W, H, NOTE = 1280, 896, 74
GOLD = (240, 192, 56)
NAVY, NAVY_L = (38, 48, 92), (62, 76, 132)
HONEY, HONEY_D = (222, 196, 144), (184, 154, 106)
THATCH, THATCH_D, THATCH_L = (190, 146, 70), (146, 106, 50), (222, 182, 98)
WOOD, WOOD_D, WOOD_L = (126, 86, 52), (84, 56, 36), (164, 118, 74)
BRICK, BRICK_D = (178, 100, 66), (134, 70, 50)
ROAD, ROAD_D = (226, 208, 164), (200, 178, 130)
WATER, WATER_L = (70, 126, 150), (126, 176, 188)
EATEN = (124, 108, 90)
DARK = (40, 35, 58)
TOWN = [(440, 330), (520, 268), (640, 246), (770, 262), (868, 330), (896, 430), (872, 530), (790, 606),
        (660, 636), (530, 616), (440, 550), (408, 450)]
SQUARE = (650, 440, 82, 50)
ROADS = [([(300, 262), (380, 300), (470, 352), (560, 400), (600, 420)], 20),
         ([(396, 490), (480, 482), (570, 455)], 24),
         ([(730, 440), (830, 432), (930, 420), (1030, 424)], 24),
         ([(690, 402), (740, 330), (820, 250), (900, 196), (960, 176)], 18),
         ([(650, 488), (640, 560), (612, 640), (590, 720)], 18),
         ([(700, 480), (770, 540), (850, 620), (930, 706)], 18),
         ([(590, 720), (540, 742), (480, 756), (440, 796)], 13),
         ([(590, 720), (660, 742), (750, 772)], 13),
         ([(900, 196), (940, 250), (962, 300)], 12),
         ([(470, 352), (540, 330), (640, 318), (740, 330)], 14),
         ([(480, 482), (540, 550), (640, 560), (770, 540)], 14)]
# The mown lanes and clearings in the tall wheat: small rooms between the landing and the gate.
CLEARINGS = [(214, 700, 44, 30), (120, 610, 40, 28), (232, 588, 34, 26), (330, 640, 38, 28), (330, 528, 34, 24),
             (150, 500, 38, 26), (244, 474, 32, 22), (62, 520, 28, 22)]
LANES = [(0, 1), (0, 3), (1, 2), (2, 3), (2, 4), (1, 5), (5, 6), (6, 4), (5, 7)]
STORE = random.Random(7)


def sprite(path, k=1):
    s = load_sprite(ROOT / "assets/art" / path)
    return s if k == 1 else s.resize((s.width * k, s.height * k), Image.NEAREST)


def text(d, xy, t, fill):
    """The pixel font has no Ž, so its caron is drawn over a Z."""
    d.text(xy, t.replace("Ž", "Z"), font=FONT, fill=fill)
    for i, c in enumerate(t):
        if c == "Ž":
            x = round(xy[0] + d.textlength(t[:i].replace("Ž", "Z"), font=FONT)) + 2
            d.line([(x, xy[1]), (x + 1, xy[1] + 1), (x + 2, xy[1])], fill=fill)


def label(img, cx, y, t, bg=INK, fg=(236, 230, 214)):
    d = ImageDraw.Draw(img)
    w = int(d.textlength(t.replace("Ž", "Z"), font=FONT))
    d.rectangle((cx - w // 2 - 4, y, cx + w // 2 + 3, y + 12), fill=bg, outline=fg if bg == INK else INK)
    text(d, (cx - w // 2, y + 1), t, fg)


def put(img, s, x, base, shade_=True):
    if shade_:
        shadow(img, int(x - s.width * .48), base - 4, int(x + s.width * .5), base + 4)
    img.alpha_composite(s, (int(x - s.width / 2), int(base - s.height)))


# ---------- buildings ----------

def masonry(d, b, base, rng, brick=False):
    x0, y0, x1, y1 = b
    d.rectangle(b, fill=base)
    step, wide = (3, 5) if brick else (5, 8)
    for row, y in enumerate(range(y0 + 1, y1, step)):
        for x in range(x0 + 1 - (row % 2) * wide // 2, x1, wide):
            if rng.random() < .55:
                d.rectangle((max(x0 + 1, x), y, min(x1 - 1, x + wide - 2), min(y1 - 1, y + step - 2)),
                            fill=shade(base, rng.choice((-14, -8, 7))))
    d.rectangle(b, outline=INK)


def straw(d, poly, rng, n):
    """A thatched shape: outline, vertical strands and a ragged lower edge."""
    d.polygon(poly, fill=THATCH, outline=INK)
    x0, x1 = min(p[0] for p in poly), max(p[0] for p in poly)
    y0, y1 = min(p[1] for p in poly), max(p[1] for p in poly)
    mask = Image.new("L", (int(x1) + 2, int(y1) + 2), 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)
    for _ in range(n):
        x, y = rng.randint(int(x0), int(x1)), rng.randint(int(y0) + 1, int(y1) - 2)
        if mask.getpixel((x, y)) and mask.getpixel((x, min(int(y1), y + 4))):
            d.line((x, y, x + rng.choice((-1, 0, 1)), y + 3), fill=rng.choice((THATCH_D, THATCH_L, THATCH_L)))


def window(d, x, y, lit):
    d.rectangle((x, y, x + 6, y + 8), fill=(250, 212, 110) if lit else (58, 74, 98), outline=INK)
    d.line((x + 3, y + 1, x + 3, y + 7), fill=INK)
    d.line((x - 1, y + 9, x + 7, y + 9), fill=HONEY_D)


def door(d, x, base, w=10, h=16, c=WOOD):
    d.pieslice((x - w // 2, base - h, x + w // 2, base - h + w), 180, 360, fill=c, outline=INK)
    d.rectangle((x - w // 2, base - h + w // 2, x + w // 2, base), fill=c, outline=INK)
    d.line((x - w // 2 + 1, base - h + w // 2, x + w // 2 - 1, base - h + w // 2), fill=c)
    d.point((x + w // 2 - 2, base - h // 2 + 2), fill=GOLD)


def cottage(seed):
    rng = random.Random(seed)
    w, floors = rng.randint(32, 50), rng.choice((1, 1, 2, 2, 3))
    wall, roof = 20 + (floors - 1) * 14, rng.randint(18, 26)
    img, d = canvas(w + 10, wall + roof + 6)
    base, top = wall + roof + 3, roof + 3
    color = rng.choice((HONEY, (232, 214, 172), (214, 178, 122), (226, 186, 150), (204, 192, 156)))
    masonry(d, (5, top, w + 4, base), color, rng)
    n = max(1, w // 15)
    for f in range(floors):
        y = base - 16 - f * 14
        for i in range(n):
            x = 5 + int((i + .5) * w / n) - 3
            if f or i != n // 2:
                window(d, x, y, rng.random() < .3)
    door(d, 5 + int((n // 2 + .5) * w / n), base, 10, 15, rng.choice((WOOD, NAVY_L, BRICK_D, (92, 110, 66))))
    if rng.random() < .5:
        straw(d, [(1, top + 4), (9, 4), (w, 4), (w + 8, top + 4), (w // 2 + 5, top + 6)], rng, 80)
        d.line((9, 4, w, 4), fill=THATCH_L, width=2)
    else:
        straw(d, [(1, top + 5), (w // 2 + 5, 2), (w + 8, top + 5), (w // 2 + 5, top - 3)], rng, 70)
        d.polygon([(8, top + 1), (w // 2 + 5, 9), (w + 2, top + 1)], fill=color, outline=INK)
        d.ellipse((w // 2 + 2, top - 8, w // 2 + 8, top - 2), fill=(58, 74, 98), outline=INK)
        d.line([(1, top + 5), (w // 2 + 5, 2), (w + 8, top + 5)], fill=THATCH, width=4)
    if rng.random() < .5:
        x = rng.randint(10, w - 8)
        d.rectangle((x, 0, x + 6, 10), fill=BRICK, outline=INK)
    return img


def loaf_house(seed):
    """A house under one round straw dome, like a loaf."""
    rng = random.Random(seed)
    img, d = canvas(48, 46)
    pts = [(24 + math.cos(a) * 22, 38 + math.sin(a) * 35) for a in np.linspace(math.pi, 2 * math.pi, 18)]
    straw(d, [(int(x), int(y)) for x, y in pts], rng, 170)
    d.rectangle((3, 37, 45, 43), fill=HONEY_D, outline=INK)
    for x in (12, 24, 36):
        d.arc((x - 6, 10, x + 6, 26), 200, 340, fill=THATCH_D)
    door(d, 24, 43, 12, 17, NAVY_L)
    window(d, 8, 26, True)
    window(d, 34, 26, False)
    return img


def horreo(seed):
    """A grain store on mushroom-shaped stones, so mice can't climb in."""
    rng = random.Random(seed)
    img, d = canvas(52, 48)
    for x in (9, 25, 41):
        d.rectangle((x - 2, 36, x + 2, 46), fill=HONEY_D, outline=INK)
        d.ellipse((x - 6, 33, x + 6, 38), fill=HONEY, outline=INK)
    d.rectangle((5, 16, 46, 33), fill=WOOD_L, outline=INK)
    for x in range(8, 46, 3):
        d.line((x, 17, x, 32), fill=WOOD if x % 2 else WOOD_D)
    straw(d, [(1, 18), (10, 3), (41, 3), (50, 18)], rng, 80)
    ladder_v(d, 23, 30, 46)
    return img


def granary(seed, r=16, h=34):
    """A round stone granary with a pointed straw hat."""
    rng = random.Random(seed)
    img, d = canvas(r * 2 + 10, h + 34)
    cx, base = r + 5, h + 30
    masonry(d, (5, 26, r * 2 + 5, base), HONEY if seed % 2 else (232, 214, 172), rng)
    d.rectangle((r * 2 - 1, 27, r * 2 + 4, base - 1), fill=HONEY_D)
    d.rectangle((6, base - 20, r * 2 + 4, base - 18), fill=WOOD_D)
    door(d, cx, base, 10, 14)
    d.rectangle((cx - 3, 33, cx + 3, 39), fill=INK)
    straw(d, [(0, 30), (cx, 0), (r * 2 + 9, 30), (cx, 34)], rng, 120)
    return img


def silo(w, h, seed, broken=False):
    rng = random.Random(seed)
    img, d = canvas(w + 6, h + 26)
    base = h + 24
    masonry(d, (3, 24, w + 3, base), BRICK, rng, True)
    d.rectangle((w - 5, 25, w + 2, base - 1), fill=BRICK_D)
    for y in range(44, base - 14, 26):
        d.rectangle((2, y, w + 4, y + 3), fill=(96, 92, 100), outline=INK)
    d.pieslice((3, 4, w + 3, 46), 180, 360, fill=NAVY, outline=INK)
    d.arc((8, 8, w - 4, 42), 200, 260, fill=NAVY_L, width=2)
    d.rectangle((2, 23, w + 4, 28), fill=GOLD, outline=INK)
    if broken:
        d.polygon([(w // 2, 0), (w + 6, 0), (w + 6, 66), (w - 4, 58), (w - 9, 44), (w // 2 + 6, 40), (w // 2 + 8, 26)],
                  fill=(0, 0, 0, 0))
        d.line([(w // 2, 5), (w // 2 + 8, 26), (w // 2 + 6, 40), (w - 9, 44), (w - 4, 58), (w + 3, 64)], fill=INK, width=2)
        for _ in range(60):
            x = rng.randint(w // 2 + 4, w + 4)
            y = rng.randint(60, base)
            d.point((x, y), fill=THATCH_L)
    return img


def inn():
    rng = random.Random(31)
    img, d = canvas(104, 74)
    masonry(d, (6, 30, 97, 70), (232, 214, 172), rng)
    for x in range(14, 96, 16):
        window(d, x, 34, x % 32 < 20)
    for x in (14, 30, 72, 86):
        window(d, x, 53, True)
    door(d, 52, 70, 14, 19)
    straw(d, [(0, 34), (14, 6), (88, 6), (103, 34)], rng, 260)
    for x in (30, 68):
        d.polygon([(x - 8, 26), (x, 14), (x + 8, 26)], fill=THATCH_D, outline=INK)
        window(d, x - 3, 18, True)
    d.rectangle((44, 45, 60, 50), fill=INK)
    d.line((47, 48, 57, 48), fill=GOLD)
    return img


def bakery():
    rng = random.Random(8)
    img, d = canvas(66, 64)
    masonry(d, (4, 26, 44, 60), (226, 186, 150), rng)
    straw(d, [(0, 30), (24, 6), (48, 30), (24, 33)], rng, 110)
    d.ellipse((36, 30, 65, 70), fill=BRICK, outline=INK)
    d.rectangle((36, 60, 65, 64), fill=(0, 0, 0, 0))
    d.line((38, 60, 64, 60), fill=INK)
    d.pieslice((44, 44, 58, 64), 180, 360, fill=(255, 150, 50), outline=INK)
    d.rectangle((47, 14, 53, 32), fill=BRICK_D, outline=INK)
    door(d, 18, 60, 12, 17)
    window(d, 29, 42, True)
    return img


def tax_house():
    """The Republic's grain office: square, blue and gold, the only slate roof in town."""
    rng = random.Random(3)
    img, d = canvas(78, 78)
    masonry(d, (5, 30, 72, 74), (206, 204, 206), rng)
    d.polygon([(1, 32), (38, 8), (77, 32)], fill=NAVY, outline=INK)
    d.polygon([(33, 25), (38, 15), (43, 25)], fill=GOLD, outline=INK)
    for x in (12, 26, 46, 60):
        window(d, x, 37, False)
    for x in (12, 58):
        d.rectangle((x, 50, x + 9, 66), fill=NAVY, outline=INK)
        d.polygon([(x + 2, 59), (x + 4, 54), (x + 7, 59)], fill=GOLD)
    door(d, 38, 74, 16, 22, NAVY_L)
    return img


def watermill():
    rng = random.Random(5)
    img, d = canvas(84, 74)
    masonry(d, (20, 28, 78, 70), HONEY, rng)
    straw(d, [(14, 32), (28, 5), (70, 5), (83, 32)], rng, 200)
    for x in (32, 48, 64):
        window(d, x, 37, x == 48)
    door(d, 58, 70, 12, 17)
    d.ellipse((1, 26, 43, 68), outline=INK, width=5)
    d.ellipse((2, 27, 42, 67), outline=WOOD_L, width=3)
    for i in range(8):
        a = i * math.pi / 4 + .2
        d.line((22, 47, 22 + math.cos(a) * 19, 47 + math.sin(a) * 19), fill=WOOD_D, width=2)
    d.ellipse((18, 43, 26, 51), fill=WOOD, outline=INK)
    return img


def school():
    """The Admins' fencing school, now full of the town's wheat."""
    rng = random.Random(12)
    img, d = canvas(178, 118)
    base = 114
    stone = (214, 206, 190)
    masonry(d, (6, 50, 171, base), stone, rng)
    d.polygon([(0, 54), (14, 26), (164, 26), (177, 54)], fill=(84, 92, 108), outline=INK)
    for y in range(30, 54, 5):
        d.line((8, y, 170, y), fill=(66, 74, 92))
    # Patches of thatch where the slates have gone.
    straw(d, [(26, 52), (31, 33), (52, 33), (50, 52)], rng, 50)
    straw(d, [(132, 46), (136, 30), (154, 30), (156, 46)], rng, 40)
    for x in (18, 42, 120, 146):
        d.pieslice((x, 62, x + 16, 78), 180, 360, fill=(58, 74, 98), outline=INK)
        d.rectangle((x, 70, x + 16, 98), fill=(58, 74, 98), outline=INK)
        d.line((x + 8, 63, x + 8, 97), fill=stone)
        d.line((x + 1, 82, x + 15, 82), fill=stone)
        d.rectangle((x + 1, 90, x + 15, 97), fill=GOLD)
    masonry(d, (66, 20, 111, base), shade(stone, 12), rng)
    d.polygon([(61, 24), (88, 2), (116, 24)], fill=(84, 92, 108), outline=INK)
    # The Old Republic's star: five pale points, two of them chiselled off.
    cx, cy = 88, 42
    star = [(cx + math.sin(i * math.pi / 5) * (13 if i % 2 == 0 else 5), cy - math.cos(i * math.pi / 5) * (13 if i % 2 == 0 else 5)) for i in range(10)]
    d.polygon(star, fill=(188, 178, 160), outline=shade(stone, -60))
    d.polygon([star[1], star[2], star[3]], fill=GOLD)
    d.polygon([star[9], star[0], star[1]], fill=GOLD)
    # Crossed practice swords over the door.
    d.line((74, 78, 102, 62), fill=WOOD_L, width=2)
    d.line((102, 78, 74, 62), fill=WOOD_L, width=2)
    door(d, 88, base, 24, 30, WOOD)
    d.line((88, base - 28, 88, base), fill=INK)
    # Sacks by the door.
    for x, y in ((112, base), (122, base), (117, base - 7), (62, base), (54, base)):
        d.ellipse((x - 6, y - 10, x + 6, y), fill=(206, 184, 138), outline=INK)
        d.line((x - 2, y - 9, x + 2, y - 9), fill=WOOD_D)
    return img


def escort():
    """The stolen escort on its legs: a stubby navy hull with a gold band."""
    img, d = canvas(130, 62)
    for x in (34, 92):
        d.line((x, 44, x - 6, 59), fill=(120, 122, 136), width=3)
        d.line((x - 12, 60, x + 2, 60), fill=INK, width=3)
    d.polygon([(4, 22), (20, 12), (98, 12), (122, 26), (126, 34), (114, 46), (20, 48), (4, 40)], fill=NAVY, outline=INK)
    d.polygon([(22, 14), (97, 14), (114, 24), (20, 24)], fill=NAVY_L)
    d.rectangle((14, 28, 112, 32), fill=GOLD, outline=INK)
    d.polygon([(96, 15), (108, 21), (120, 28), (100, 28)], fill=(142, 200, 226), outline=INK)
    d.rectangle((0, 24, 8, 38), fill=(92, 94, 110), outline=INK)
    d.polygon([(10, 14), (4, 0), (22, 2), (30, 13)], fill=NAVY, outline=INK)
    d.line((8, 2, 21, 4), fill=GOLD, width=2)
    for x in (36, 50, 64):
        d.ellipse((x, 16, x + 6, 22), fill=(250, 212, 110), outline=INK)
    # A mended hole and the ramp.
    d.rectangle((72, 35, 88, 44), fill=(150, 110, 78), outline=INK)
    d.polygon([(48, 46), (62, 46), (58, 61), (38, 61)], fill=(92, 94, 110), outline=INK)
    return img


def pirate_ship():
    """BugBeard's ship, a proposal: a fat black hull on folded locust legs, with ragged wing sails."""
    img, d = canvas(212, 132)
    leg = (74, 84, 44)
    for x, k in ((58, -1), (96, -1), (132, 1), (164, 1)):
        d.line([(x, 88), (x + 20 * k, 70), (x + 32 * k, 126)], fill=INK, width=7)
        d.line([(x, 88), (x + 20 * k, 70), (x + 32 * k, 126)], fill=leg, width=4)
    for pts in ([(74, 66), (20, 4), (6, 40), (30, 62)], [(118, 62), (86, 0), (50, 18), (72, 62)]):
        d.polygon(pts, fill=(150, 146, 104), outline=INK)
        for t in (.25, .5, .75):
            a, b = pts[1], pts[2]
            d.line((pts[0], (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)), fill=(96, 94, 62))
    d.polygon([(12, 66), (40, 58), (150, 56), (186, 62), (206, 80), (194, 98), (150, 108), (52, 106), (20, 92)], fill=(48, 38, 46), outline=INK)
    for y in (68, 78, 88, 98):
        d.line((26, y, 188, y), fill=(74, 56, 58))
    d.polygon([(12, 66), (40, 58), (150, 56), (186, 62), (180, 66), (40, 68)], fill=(96, 108, 52), outline=INK)
    for x in range(52, 150, 20):
        d.rectangle((x, 82, x + 10, 92), fill=INK, outline=(170, 120, 60))
        d.rectangle((x + 3, 85, x + 7, 89), fill=(120, 226, 96))
    # Head: two green eyes, jaws and a beard of ropes.
    d.ellipse((180, 66, 194, 80), fill=(120, 226, 96), outline=INK)
    d.rectangle((186, 71, 190, 76), fill=INK)
    d.line([(196, 62), (210, 40)], fill=INK, width=2)
    d.line([(188, 60), (196, 36)], fill=INK, width=2)
    for i, x in enumerate(range(156, 202, 5)):
        d.line((x, 98 - i % 2 * 3, x - 4 + i % 3 * 3, 116 + i % 3 * 4), fill=INK, width=3)
    d.line((112, 56, 112, 22), fill=WOOD_D, width=3)
    d.polygon([(114, 22), (146, 28), (138, 34), (146, 42), (114, 40)], fill=INK)
    d.ellipse((122, 26, 132, 35), fill=(230, 226, 210))
    return img


def stook():
    img, d = canvas(15, 17)
    d.polygon([(1, 15), (6, 5), (9, 5), (14, 15)], fill=THATCH, outline=INK)
    for x in (4, 7, 10):
        d.line((x, 14, 7, 6), fill=THATCH_L)
    d.line((5, 8, 10, 8), fill=WOOD_D)
    for x in (4, 7, 11):
        d.line((7, 5, x, 0), fill=THATCH_L)
    return img


def straw_barn(seed, burnt=False):
    rng = random.Random(seed)
    img, d = canvas(74, 58)
    c = (58, 48, 50) if burnt else (156, 74, 54)
    d.rectangle((6, 24, 67, 54), fill=c, outline=INK)
    for x in range(10, 67, 5):
        d.line((x, 25, x, 53), fill=shade(c, -18))
    d.rectangle((26, 32, 48, 54), fill=INK)
    if burnt:
        d.line([(3, 26), (18, 8), (30, 14), (44, 5), (70, 26)], fill=INK, width=3)
        for x in (18, 34, 52, 60):
            h = rng.randint(14, 26)
            d.polygon([(x - 8, 34), (x - 3, 34 - h), (x, 24), (x + 4, 30 - h), (x + 9, 34)], fill=(240, 110, 40))
            d.polygon([(x - 4, 34), (x, 34 - h // 2), (x + 5, 34)], fill=(255, 220, 90))
    else:
        straw(d, [(0, 28), (14, 5), (60, 5), (73, 28)], rng, 170)
        for x, y in ((31, 53), (42, 53), (37, 45)):
            d.rectangle((x - 5, y - 7, x + 5, y), fill=THATCH_L, outline=INK)
    return img


def tree(seed, eaten=False):
    rng = random.Random(seed)
    img, d = canvas(28, 34)
    d.line((14, 33, 14, 16), fill=WOOD_D, width=3)
    if eaten:
        for x, y in ((5, 8), (22, 5), (10, 2), (24, 14), (3, 15)):
            d.line((14, 20, x, y), fill=WOOD_D)
        return img
    for x, y in ((9, 14), (19, 14), (14, 8)):
        c = rng.choice(((112, 130, 62), (128, 142, 66), (150, 146, 62)))
        d.ellipse((x - 8, y - 8, x + 8, y + 8), fill=c, outline=INK)
        d.arc((x - 6, y - 6, x + 4, y + 4), 180, 270, fill=shade(c, 30))
    return img


# ---------- the ground ----------

def noise(shape, sigma, seed):
    n = gaussian_filter(np.random.default_rng(seed).standard_normal(shape), sigma)
    return n / np.abs(n).max()


LAKE = [(1290, 232), (1190, 246), (1142, 300), (1128, 372), (1138, 452), (1126, 530), (1150, 590), (1218, 622), (1290, 630)]
BROOK = [(1140, 560), (1060, 604), (960, 622), (880, 672), (780, 742), (700, 770), (600, 790), (480, 820), (360, 850), (300, 896)]
POND = blob(560, 806, 74, 34, 4, .14)


def eaten_field(k=1):
    """How far the locusts have got, 0 or 1 for each pixel, spreading from the harbour."""
    y, x = np.mgrid[0:H, 0:W].astype(float)
    r = np.hypot((x - 1130) * 1.0, (y - 420) * 1.05)
    return r < 285 + 80 * noise((H, W), 26, 5) + 26 * noise((H, W), 6, 6)


def ground():
    rng = np.random.default_rng(4)
    y, x = np.mgrid[0:H, 0:W].astype(float)
    wx, wy = x + 46 * noise((H, W), 38, 1), y + 46 * noise((H, W), 38, 2)
    seeds = np.column_stack([rng.uniform(-40, W + 40, 74), rng.uniform(-40, H + 40, 74)])
    d = np.stack([np.hypot(wx - sx, (wy - sy) * 1.25) for sx, sy in seeds])
    order = np.argsort(d, axis=0)[:2]
    cell = order[0]
    near = np.take_along_axis(d, order[:1], 0)[0]
    gap = np.take_along_axis(d, order[1:], 0)[0] - near
    golds = np.array([(228, 180, 76), (216, 164, 62), (238, 198, 98), (206, 152, 58), (222, 186, 92), (198, 178, 84), (232, 190, 70)], float)
    pick = rng.integers(0, len(golds), 74)
    img = golds[pick][cell]
    ang = rng.uniform(0, math.pi, 74)[cell]
    row = (wx * np.cos(ang) + wy * np.sin(ang)) % 6
    img[row < 2] -= (22, 20, 14)
    img[(row >= 3) & (row < 4)] += (10, 10, 8)
    speck = rng.random((H, W))
    img[speck > .985] += (24, 26, 34)
    img[speck < .02] -= (30, 28, 16)
    eat = eaten_field()
    grey = np.array(EATEN, float) + (rng.random((H, W, 1)) - .5) * 14
    grey[row < 1.5] -= 14
    grey[speck > .99] = (176, 150, 96)
    img[eat] = grey[eat]
    hedge = gap < 3.2
    img[hedge & ~eat] = (134, 122, 58)
    img[hedge & eat] = (96, 84, 76)
    img[(gap < 5) & ~hedge & ~eat] -= 18
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).convert("RGBA"), eat


def tall_wheat(img):
    """Wheat higher than a person, with mown lanes and clearings."""
    rng = random.Random(21)
    area = [(-10, 456), (70, 448), (170, 430), (290, 438), (376, 480), (392, 560), (396, 650), (330, 700), (270, 745), (150, 720), (40, 680), (-10, 650)]
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).polygon(wobble(area + area[:1], 7, 16, 2), fill=255)
    m = ImageDraw.Draw(mask)
    for i, (x, y, rx, ry) in enumerate(CLEARINGS):
        m.polygon(blob(x, y, rx, ry, i + 40, .14), fill=0)
    for a, b in LANES:
        m.line(wobble([CLEARINGS[a][:2], CLEARINGS[b][:2]], 6, 16, a * 9 + b), fill=0, width=17, joint="curve")
    m.line(wobble([(330, 528), (400, 492)], 3, 14, 3), fill=0, width=20)
    m.line(wobble([(150, 790), (180, 740), (214, 700)], 4, 14, 3), fill=0, width=20)
    m.line(wobble([(244, 474), (262, 420), (250, 340)], 4, 14, 3), fill=0, width=15)
    d = ImageDraw.Draw(img)
    px = mask.load()
    # Lanes and clearings are pale stubble.
    floor = Image.new("RGBA", img.size, (232, 206, 138, 255))
    big = Image.new("L", img.size, 0)
    ImageDraw.Draw(big).polygon(wobble(area + area[:1], 7, 16, 2), fill=255)
    ImageDraw.Draw(big).line([(150, 790), (180, 740), (214, 700)], fill=255, width=20)
    img.paste(floor, (0, 0), big)
    for _ in range(1500):
        x, y = rng.randint(0, 400), rng.randint(430, 800)
        if big.getpixel((x, y)):
            d.point((x, y), fill=rng.choice(((206, 176, 108), (246, 224, 164))))
    for y in range(430, 790, 3):
        for x in range(-2, 402, 3):
            xx, yy = x + rng.randint(-1, 1), y + rng.randint(-1, 1)
            if 0 <= xx < W and 0 <= yy < H and px[xx, yy]:
                edge = not px[xx, min(H - 1, yy + 7)]
                h = rng.randint(8, 12)
                d.line((xx, yy + 2, xx + rng.choice((-1, 0, 1)), yy - h + 4), fill=(134, 92, 34) if edge else rng.choice(((176, 124, 42), (196, 140, 48), (160, 108, 38))))
                d.line((xx, yy - h + 3, xx, yy - h + 6), fill=rng.choice(((240, 196, 88), (228, 178, 70))))


def road_mask():
    mask = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(mask)
    for i, (pts, w) in enumerate(ROADS):
        d.line(wobble(pts, 3, 16, i), fill=255, width=w, joint="curve")
        for p in pts:
            d.ellipse((p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2), fill=255)
    x, y, rx, ry = SQUARE
    d.polygon(blob(x, y, rx, ry, 9, .08, 20), fill=255)
    return mask


def brick_floor(img, poly, base, seed, step=6):
    rng = random.Random(seed)
    m = Image.new("L", img.size, 0)
    ImageDraw.Draw(m).polygon(poly, fill=255)
    tex = Image.new("RGBA", img.size, base + (255,))
    t = ImageDraw.Draw(tex)
    x0, x1 = int(min(p[0] for p in poly)), int(max(p[0] for p in poly))
    y0, y1 = int(min(p[1] for p in poly)), int(max(p[1] for p in poly))
    for r, y in enumerate(range(y0, y1, step)):
        for x in range(x0 - r % 2 * step, x1, step * 2):
            if rng.random() < .6:
                t.rectangle((x, y, x + step * 2 - 2, y + step - 2), fill=shade(base, rng.choice((-10, -5, 7))))
    img.paste(tex, (0, 0), m)


def terrain():
    img, eat = ground()
    tall_wheat(img)
    d = ImageDraw.Draw(img)
    # Lake, brook and duck pond.
    for w, c in ((26, (150, 142, 84)), (18, WATER)):
        d.line(wobble(BROOK, 5, 18, 2), fill=c, width=w, joint="curve")
    for pts in (wobble(LAKE, 6, 18, 8) + [(1290, 640)], POND):
        d.line(pts + pts[:1], fill=(154, 140, 96), width=12, joint="curve")
        d.polygon(pts, fill=WATER)
    r = random.Random(1)
    for _ in range(150):
        x, y = r.randint(1140, 1270), r.randint(250, 620)
        if img.getpixel((x, y))[:3] == WATER:
            d.line((x, y, x + r.randint(4, 9), y), fill=WATER_L if r.random() < .6 else (54, 104, 130))
    for _ in range(40):
        x, y = r.randint(490, 630), r.randint(778, 836)
        if img.getpixel((x, y))[:3] == WATER:
            d.line((x, y, x + 5, y), fill=WATER_L)
    # The town's trodden earth, the roads, the round threshing floor.
    brick_floor(img, wobble(TOWN + TOWN[:1], 5, 18, 6), (206, 180, 134), 2)
    mask = road_mask()
    edge = mask.filter(__import__("PIL.ImageFilter", fromlist=["x"]).MaxFilter(3))
    img.paste(Image.new("RGBA", img.size, ROAD_D + (255,)), (0, 0), edge)
    img.paste(Image.new("RGBA", img.size, ROAD + (255,)), (0, 0), mask)
    px = mask.load()
    for _ in range(4200):
        x, y = r.randrange(W), r.randrange(H)
        if px[x, y]:
            d.line((x, y, x + r.randint(0, 3), y), fill=r.choice(((210, 190, 144), (238, 224, 186))))
    x, y, rx, ry = SQUARE
    for i, k in enumerate((1, .8, .6, .4, .2)):
        d.ellipse((x - rx * .82 * k, y - ry * .82 * k, x + rx * .82 * k, y + ry * .82 * k), fill=((214, 200, 168), (226, 212, 180))[i % 2], outline=(176, 158, 124))
    for i in range(16):
        a = i * math.pi / 8
        d.line((x + math.cos(a) * 14, y + math.sin(a) * 9, x + math.cos(a) * 66, y + math.sin(a) * 40), fill=(184, 166, 132))
    # Plank bridges where the roads cross the brook.
    for x, y, hw in ((888, 664, 13), ):
        d.polygon([(x - 26, y - 14), (x - 8, y - 28), (x + 24, y + 12), (x + 6, y + 26)], fill=WOOD_L, outline=INK)
        for i in range(7):
            k = i / 7
            d.line((x - 26 + 32 * k, y - 14 + 40 * k, x - 8 + 32 * k, y - 28 + 40 * k), fill=WOOD_D)
    # The harbour quay.
    brick_floor(img, [(1000, 318), (1104, 300), (1132, 330), (1132, 520), (1100, 540), (1010, 530), (984, 440)], (170, 160, 152), 5, 7)
    for y0 in (344, 498):
        d.rectangle((1120, y0, 1216, y0 + 15), fill=WOOD, outline=INK)
        for x in range(1124, 1216, 5):
            d.line((x, y0 + 1, x, y0 + 14), fill=WOOD_D)
    d.polygon([(1180, 343), (1190, 350), (1184, 356), (1196, 360), (1217, 360), (1217, 343)], fill=WATER)
    return img, eat, mask


# ---------- the overview ----------

def inside(pts, x, y):
    m = False
    for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]):
        if (y0 > y) != (y1 > y) and x < (x1 - x0) * (y - y0) / (y1 - y0) + x0:
            m = not m
    return m


def rect(s, x, base, k=.8):
    return (x - s.width / 2, base - s.height * k, x + s.width / 2, base)


def hit(a, b, gap=0):
    return a[0] < b[2] + gap and b[0] < a[2] + gap and a[1] < b[3] + gap and b[1] < a[3] + gap


KEY = {"inn": (596, 538), "bakery": (690, 312), "tax": (800, 416)}


def town_houses(mask):
    """Special houses first, then odd and plain ones wherever a house fits off the road."""
    made = {"inn": inn(), "bakery": bakery(), "tax": tax_house()}
    placed = [(made[k], x, y, k) for k, (x, y) in KEY.items()]
    m = np.array(mask) > 0
    rng = random.Random(77)
    odd = [loaf_house(1), horreo(2), granary(3), loaf_house(4), granary(6, 13, 26), horreo(7), granary(9, 18, 40), loaf_house(9)]
    pool = [cottage(i) for i in range(100, 150)]
    small = sorted(pool, key=lambda c: c.width * c.height)[:16] + [granary(12, 11, 22), granary(14, 12, 26)]
    n = 0
    for sizes, tries, k in ((pool, 3, .62), (small, 5, .55)):
        for y in range(284, 632, 5):
            xs = list(range(414, 896, 6))
            rng.shuffle(xs)
            for x in xs:
                for t in range(tries):
                    s = odd[n // 5 % len(odd)] if n % 5 == 2 and not t else sizes[(n * 7 + t * 11) % len(sizes)]
                    r = rect(s, x, y, k)
                    if not all(inside(TOWN, px, py) for px, py in ((r[0] + 6, y), (r[2] - 6, y), (x, y - 14))):
                        continue
                    if m[int(r[1]) + 4:y + 3, int(r[0]):int(r[2])].any():
                        continue
                    if any(hit(r, rect(o, ox, oy, .97 if kind else k), 1) for o, ox, oy, kind in placed):
                        continue
                    if hit(r, (392, 440, 474, 530)):
                        continue
                    if any(hit(rect(s, x, y, 1), rect(o, ox, oy, .5)) and y > oy for o, ox, oy, kind in placed if kind):
                        continue
                    placed.append((s, x, y, ""))
                    n += 1
                    break
    return placed


def swarm(img, pts, n, spread, seed):
    """Locusts: a dark drifting cloud whose specks show green up close."""
    rng = random.Random(seed)
    haze = Image.new("RGBA", img.size, (0, 0, 0, 0))
    h = ImageDraw.Draw(haze)
    dots = []
    for _ in range(n):
        i = rng.randrange(len(pts) - 1)
        t = rng.random()
        x = pts[i][0] + (pts[i + 1][0] - pts[i][0]) * t + rng.gauss(0, spread)
        y = pts[i][1] + (pts[i + 1][1] - pts[i][1]) * t + rng.gauss(0, spread * .5)
        dots.append((x, y))
        if rng.random() < .3:
            h.ellipse((x - 9, y - 5, x + 9, y + 5), fill=(44, 44, 36, 40))
    img.alpha_composite(haze)
    d = ImageDraw.Draw(img)
    for x, y in dots:
        d.line((x, y, x + rng.choice((1, 2)), y - rng.choice((0, 1))), fill=rng.choice((INK, INK, (62, 70, 34), (134, 196, 78))))


def smoke(img, x, y, n, seed, c=(92, 84, 92)):
    rng = random.Random(seed)
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for i in range(n):
        r = 4 + i * 1.1
        px, py = x + i * 4 + rng.randint(-3, 3), y - i * 7
        d.ellipse((px - r, py - r, px + r, py + r), fill=shade(c, i * 5) + (190 - i * 8,))
    img.alpha_composite(layer)


def book(d, x, y):
    d.polygon([(x - 7, y - 4), (x, y - 2), (x + 7, y - 4), (x + 7, y + 5), (x, y + 7), (x - 7, y + 5)], fill=(236, 226, 196), outline=INK)
    d.line((x, y - 2, x, y + 7), fill=INK)
    for k in (0, 3):
        d.line((x - 5, y + k - 1, x - 2, y + k), fill=(150, 120, 90))
        d.line((x + 2, y + k, x + 5, y + k - 1), fill=(150, 120, 90))


def soldiers():
    return [sprite(f"artichoke/objects/republic_soldier{n}.png") for n in ("", "_2", "_3", "_4", "_5")]


def sergeant():
    return person((206, 206, 204), NAVY, (70, 72, 92), lambda d: (d.line((3, 13, 12, 13), fill=GOLD), d.line((14, 9, 14, 20), fill=(226, 230, 236)), d.point((14, 17), fill=WOOD_D)))


def folk():
    return [person(*c) for c in (((120, 82, 40), (196, 92, 70), (88, 74, 60)), ((212, 176, 96), (110, 140, 90), (76, 70, 84)),
                                 ((80, 60, 48), (226, 210, 170), (120, 86, 56)), ((160, 150, 140), (120, 100, 150), (70, 62, 60)),
                                 ((60, 44, 40), (214, 160, 60), (64, 78, 110)))]


def fencer():
    """A pupil of the school: white jacket, navy trousers."""
    return person((110, 76, 46), (238, 234, 224), NAVY, lambda d: d.line((8, 11, 8, 17), fill=GOLD))


def fallen(img, s, x, y, left=False):
    """Somebody lying where they fell, their sword beside them. No blood."""
    lying = s.crop((0, 0, s.width, s.height - 3)).rotate(90 if left else -90, expand=True)
    shadow(img, x - 13, y - 3, x + 13, y + 7)
    img.alpha_composite(lying, (int(x - lying.width / 2), int(y - lying.height / 2)))
    d = ImageDraw.Draw(img)
    k = -1 if left else 1
    d.line((x - 8 * k, y + 11, x + 4 * k, y + 8), fill=(226, 230, 236))
    d.line((x - 10 * k, y + 11, x - 8 * k, y + 11), fill=WOOD_D, width=2)


def overview():
    img, eat, mask = terrain()
    d = ImageDraw.Draw(img)
    rng = random.Random(9)
    # School yard: an oval wall, the round fencing floor and straw dummies.
    d.ellipse((112, 226, 318, 322), fill=HONEY, outline=INK)
    d.ellipse((117, 229, 313, 316), fill=(214, 196, 150), outline=HONEY_D)
    for k, c in ((1, (196, 180, 148)), (.7, (222, 208, 176)), (.34, (196, 180, 148))):
        d.ellipse((214 - 52 * k, 281 - 24 * k, 214 + 52 * k, 281 + 24 * k), fill=c, outline=(150, 132, 100))
    d.line((178, 281, 250, 281), fill=(150, 132, 100))
    d.polygon([(286, 254), (322, 262), (318, 282), (290, 274)], fill=ROAD)
    d.polygon([(236, 308), (262, 306), (260, 326), (240, 326)], fill=ROAD)
    things = town_houses(mask)
    PLACED[:] = things
    add = lambda s, x, y: things.append((s, x, y, ""))
    add(school(), 214, 250)
    add(watermill(), 742, 762)
    donat_home, davor_home = cottage(203), cottage(211)
    add(donat_home, 440, 786)
    add(davor_home, 958, 292)
    for i, (x, y) in enumerate(((1006, 98), (1090, 120), (952, 150), (1040, 178))):
        add(straw_barn(i), x, y)
    for i, (x, y) in enumerate(((952, 776), (1046, 748), (1010, 838))):
        add(straw_barn(i + 9, True), x, y)
    add(silo(56, 178, 1), 1044, 432)
    for i, (x, y, w, h, b) in enumerate(((1008, 370, 36, 84, False), (1086, 366, 36, 92, True), (1010, 520, 38, 88, True), (1068, 530, 36, 74, False))):
        add(silo(w, h, i + 5, b), x, y)
    add(pirate_ship(), 1173, 474)
    add(escort(), 116, 838)
    # Trees and stooks in the open fields.
    for i in range(400):
        x, y = rng.randint(6, W - 6), rng.randint(20, H - 8)
        if mask.getpixel((x, y)) or inside(TOWN, x, y) or (x < 410 and 420 < y < 850) or img.getpixel((x, y))[2] > 125:
            continue
        s = tree(i, bool(eat[y, x])) if i % 6 == 0 else stook()
        if (eat[y, x] and i % 6) or any(hit(rect(s, x, y, 1), rect(o, ox, oy, 1), 6) for o, ox, oy, _ in things) or hit((x, y, x, y), (100, 110, 330, 330)):
            continue
        add(s, x, y)
    # People, each where they stand in the story.
    people = [("player_blue.png", 176, 846), ("smokva/donat.png", 196, 850), ("skamp/opto.png", 214, 844), ("iskra/npcs/veki.png", 160, 852)]
    for f, x, y in people:
        add(sprite(f), x, y)
    for s, (x, y) in zip(soldiers(), ((396, 474), (398, 524), (446, 500), (836, 436), (886, 412))):
        add(s, x, y)
    add(sergeant(), 424, 498)
    for s, (x, y) in zip(folk() * 2, ((610, 470), (700, 452), (560, 412), (650, 590), (726, 350), (506, 502), (820, 590), (520, 340))):
        add(s, x, y)
    for f, x, y in (("bugbeard/bugbeard.png", 1112, 506), ("bugbeard/hank.png", 1046, 204), ("bugbeard/raja.png", 640, 800), ("bugbeard/zeravica.png", 990, 790)):
        add(sprite(f), x, y)
    for s, x, y, _ in sorted(things, key=lambda t: t[2]):
        put(img, s, x, y)
    d = ImageDraw.Draw(img)
    for i, (x, y) in enumerate(((866, 424), (930, 412), (958, 436), (996, 452), (1040, 470), (1090, 384), (1092, 520), (914, 440))):
        fallen(img, soldiers()[i % 5], x, y, bool(i % 2))
    for i, (x, y) in enumerate(((160, 278), (228, 294), (290, 266))):
        fallen(img, fencer(), x, y, bool(i % 2))
    d = ImageDraw.Draw(img)
    # Davor's old house has lost its thatch to the swarm: bare rafters.
    for x in range(int(958 - davor_home.width / 2) + 6, int(958 + davor_home.width / 2) - 4, 6):
        d.line((x, 292 - davor_home.height + 8, x - 2, 292 - davor_home.height + 24), fill=INK, width=2)
    door(d, 1046, 431, 18, 24, NAVY_L)
    # Well in the threshing floor, carts as a barricade, ducks.
    d.ellipse((640, 432, 660, 445), fill=HONEY_D, outline=INK)
    d.ellipse((643, 434, 657, 442), fill=INK)
    for y in (452, 512):
        d.rectangle((402, y - 8, 432, y), fill=WOOD, outline=INK)
        d.line((404, y - 12, 412, y - 8, 422, y - 13, 430, y - 8), fill=WOOD_D, width=2)
        for x in (408, 426):
            d.ellipse((x - 4, y - 3, x + 4, y + 5), fill=WOOD_L, outline=INK)
    for x, y in ((590, 800), (572, 812), (606, 814), (548, 796)):
        d.ellipse((x - 4, y - 3, x + 3, y + 2), fill=(240, 236, 224), outline=INK)
        d.rectangle((x + 2, y - 6, x + 5, y - 3), fill=(70, 120, 80), outline=INK)
        d.point((x + 7, y - 4), fill=(240, 150, 50))
    smoke(img, 960, 730, 15, 1)
    smoke(img, 1056, 700, 14, 2)
    smoke(img, 1100, 280, 11, 3)
    smoke(img, 1040, 172, 7, 4, (190, 186, 190))
    swarm(img, [(1200, 330), (1080, 250), (960, 220), (880, 330), (900, 470)], 1500, 24, 3)
    swarm(img, [(1160, 560), (1040, 590), (930, 640)], 620, 18, 4)
    swarm(img, [(1210, 390), (1160, 250), (1220, 120), (1280, 60)], 700, 20, 5)
    d = ImageDraw.Draw(img)
    for pts, c in (([(150, 790), (214, 700), (232, 588), (330, 528), (424, 492), (600, 440)], (236, 70, 70)),
                   ([(1100, 482), (1052, 448), (1000, 428), (900, 424), (850, 432)], (124, 226, 96))):
        dashed(d, pts, INK, 7, 4, 4)
        dashed(d, pts, c, 7, 4, 2)
        (x0, y0), (x1, y1) = pts[-2:]
        a = math.atan2(y1 - y0, x1 - x0)
        d.polygon([(x1 + math.cos(a + t) * r, y1 + math.sin(a + t) * r) for t, r in ((0, 9), (2.4, 7), (-2.4, 7))], fill=c, outline=INK)
    labels = [(116, 762, "LANDING (the escort)"), (94, 562, "TALL WHEAT: lanes and clearings"), (470, 518, "WEST GATE: the sergeant"),
              (214, 114, "FENCING SCHOOL: the Fencing Master"), (650, 380, "THRESHING FLOOR"), (596, 468, "INN"), (690, 236, "BAKERY"),
              (800, 322, "GRAIN TAX OFFICE"), (776, 688, "WATERMILL"), (572, 842, "DUCK POND: Raja"), (440, 712, "DONAT'S HOME"),
              (946, 222, "DAVOR'S HOME"), (1040, 30, "STRAW BARNS: Hank"), (1010, 862, "BURNING FARM: Žeravica"),
              (1044, 210, "GREAT SILO"), (1180, 556, "GRAIN HARBOUR: BugBeard"), (1196, 318, "HIS SHIP")]
    for x, y, t in labels:
        label(img, x, y, t, GOLD, INK)
    label(img, 34, 10, "TOUCH")
    for x, y, n in ((214, 262, 1), (262, 306, 3), (628, 440, 4), (716, 318, 5), (1026, 444, 6), (622, 530, 9)):
        marker(d, x, y, n)
    return img


def with_note(img, lines):
    out = Image.new("RGBA", (img.width, img.height + NOTE), DARK + (255,))
    out.paste(img, (0, 0))
    d = ImageDraw.Draw(out)
    for i, t in enumerate(lines):
        text(d, (12, img.height + 9 + i * 15), t, (236, 230, 214))
    return out


NOTES = [
    "Touch, the New Republic's grain planet. Red line: the Lastans' way in, through wheat taller than they are, to the west gate where the sergeant's squad stops them.",
    "North-west: the Admins' old fencing school, with the beaten Fencing Master and Davor's book. Soldiers lie along the harbour road, fencers in the school yard. ",
    "South: Donat's home by the brook. East of town: Davor's old home, its thatch eaten. Grey: stripped by the locusts. Green line: BugBeard's push into town.",
    "His crew: Hank among the straw barns, Raja at the duck pond (he wants the ducks and won't touch the water), Žeravica at the burning farm. Numbers: see the levels sheet.",
]


# ---------- the levels sheet ----------

SOIL, SOIL_D = (112, 82, 60), (88, 64, 50)


def grain(d, x0, x1, base, h, seed):
    """A heap of wheat."""
    rng = random.Random(seed)
    pts = [(x0, base)] + [(x0 + (x1 - x0) * t, base - h * math.sin(math.pi * t) ** .8 + rng.uniform(-1, 1)) for t in np.linspace(.04, .96, 14)] + [(x1, base)]
    d.polygon(pts, fill=(232, 188, 84), outline=INK)
    for _ in range(int((x1 - x0) * h / 14)):
        t = rng.random()
        x, y = x0 + (x1 - x0) * t, base - rng.random() * max(0, h * math.sin(math.pi * t) ** .8 - 3)
        d.point((x, y), fill=rng.choice(((250, 220, 130), (188, 136, 48))))


def planks(w, h, seed, c=WOOD_L):
    img, d = canvas(w, h)
    rng = random.Random(seed)
    d.rectangle((0, 0, w - 1, h - 1), fill=c)
    for y in range(0, h, 7):
        d.line((0, y, w, y), fill=shade(c, -26))
        for _ in range(w // 50 + 1):
            x = rng.randint(0, w)
            d.line((x, y, x, y + 6), fill=shade(c, -26))
    d.rectangle((0, 0, w - 1, 15), fill=(222, 212, 192))
    d.line((0, 16, w, 16), fill=INK)
    d.rectangle((0, 0, w - 1, h - 1), outline=INK, width=3)
    return img, d


def table(d, x, y, w=26, h=13):
    d.rectangle((x, y, x + w, y + h), fill=WOOD, outline=INK)
    d.line((x + 2, y + 2, x + w - 2, y + 2), fill=WOOD_L)
    d.rectangle((x + 1, y + h, x + 3, y + h + 5), fill=WOOD_D)
    d.rectangle((x + w - 3, y + h, x + w - 1, y + h + 5), fill=WOOD_D)


def rack(d, x, y, n):
    d.rectangle((x, y, x + n * 6 + 2, y + 3), fill=WOOD_D, outline=INK)
    for i in range(n):
        d.line((x + 4 + i * 6, y + 1, x + 4 + i * 6, y + 12), fill=(214, 184, 130) if i % 3 else (206, 212, 222), width=2)
        d.line((x + 2 + i * 6, y + 9, x + 6 + i * 6, y + 9), fill=INK)


def dummy(d, x, y):
    d.line((x, y, x, y - 18), fill=WOOD_D, width=2)
    d.line((x - 8, y - 12, x + 8, y - 12), fill=WOOD_D, width=2)
    d.ellipse((x - 5, y - 15, x + 5, y - 3), fill=THATCH, outline=INK)
    d.ellipse((x - 4, y - 23, x + 4, y - 15), fill=THATCH_L, outline=INK)


def MASTER():
    """The Fencing Master lying on his side on the floor, wounded, his two sabres beside him."""
    s = sprite("flagship/admins/fencer.png")
    lying = s.rotate(90, expand=True)
    img = Image.new("RGBA", (lying.width + 6, lying.height + 10), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse((2, lying.height - 6, img.width - 2, lying.height + 4), fill=(0, 0, 0, 70))
    img.alpha_composite(lying, (3, 2))
    d = ImageDraw.Draw(img)
    for y in (lying.height + 4, lying.height + 7):
        d.line((8, y, img.width - 10, y - 1), fill=(226, 230, 236))
        d.line((4, y, 8, y), fill=WOOD_D, width=2)
    return img


def hall_plan():
    img, d = planks(290, 150, 1)
    for x in (24, 66, 200, 244):
        d.rectangle((x, 3, x + 18, 13), fill=(118, 168, 196), outline=INK)
    rack(d, 98, 4, 14)
    # The painted fencing strip, half under wheat.
    d.rectangle((52, 64, 238, 98), fill=(196, 180, 148), outline=(236, 226, 200))
    for x in (98, 145, 192):
        d.line((x, 65, x, 97), fill=(236, 226, 200), width=2)
    grain(d, 6, 92, 142, 48, 3)
    grain(d, 196, 284, 60, 34, 4)
    grain(d, 214, 284, 144, 40, 5)
    dummy(d, 118, 134)
    dummy(d, 180, 134)
    table(d, 30, 40)
    book(d, 55, 58)
    fallen(img, fencer(), 170, 80)
    fallen(img, fencer(), 226, 78, True)
    img.alpha_composite(MASTER(), (24, 60))
    d = ImageDraw.Draw(img)
    label(img, 58, 100, "FENCING MASTER", GOLD, INK)
    stairs(d, (122, 24, 142, 48))
    marker(d, 132, 36, 2)
    d.rectangle((136, 146, 160, 149), fill=WOOD_D)
    marker(d, 148, 136, 1)
    label(img, 84, 24, "THE BOOK", GOLD, INK)
    d.line((62, 36, 57, 50), fill=GOLD, width=2)
    img.alpha_composite(sprite("player_blue.png"), (84, 50))
    return img


def gallery_plan():
    img, d = planks(290, 128, 2, (150, 110, 72))
    d.rectangle((108, 40, 196, 124), fill=INK)
    d.rectangle((112, 44, 192, 124), fill=(196, 180, 148))
    d.line((112, 84, 192, 84), fill=(150, 132, 100))
    for x in range(108, 198, 8):
        d.line((x, 38, x, 44), fill=WOOD_D, width=2)
    d.line((108, 38, 196, 38), fill=WOOD_L, width=2)
    for x in (96, 208):
        d.line((x, 17, x, 74), fill=INK, width=5)
        d.line((x, 104, x, 125), fill=INK, width=5)
    for i, x in enumerate((8, 30, 52, 74)):
        for y in (24, 90):
            d.rectangle((x, y, x + 13, y + 24), fill=((92, 104, 140), (150, 84, 70))[i % 2], outline=INK)
            d.rectangle((x + 1, y + 1, x + 12, y + 6), fill=(240, 234, 220))
    table(d, 226, 50, 34, 16)
    for y in (22, 100):
        d.rectangle((254, y, 284, y + 14), fill=WOOD_D, outline=INK)
        for x in range(256, 282, 4):
            d.rectangle((x, y + 2, x + 2, y + 11), fill=((160, 70, 60), (70, 100, 130), (200, 170, 100))[x // 4 % 3])
    d.polygon([(236, 6), (240, 1), (244, 6), (250, 7), (245, 10), (240, 13), (235, 10), (230, 7)], fill=GOLD, outline=INK)
    stairs(d, (142, 20, 162, 36), True)
    marker(d, 152, 28, 2)
    return img


def school_section():
    img, d = canvas(420, 268)
    d.rectangle((0, 0, 419, 267), fill=(206, 214, 214))
    d.rectangle((0, 196, 419, 267), fill=SOIL)
    rng = random.Random(3)
    for _ in range(240):
        x, y = rng.randint(0, 418), rng.randint(198, 266)
        d.point((x, y), fill=rng.choice((SOIL_D, (136, 102, 74))))
    stone = (214, 206, 190)
    d.polygon([(28, 78), (52, 34), (332, 34), (356, 78)], fill=(84, 92, 108), outline=INK)
    d.polygon([(150, 34), (192, 6), (234, 34)], fill=(84, 92, 108), outline=INK)
    d.rectangle((36, 76, 348, 196), fill=stone, outline=INK, width=3)
    d.rectangle((41, 80, 343, 126), fill=(222, 206, 172))
    d.rectangle((41, 130, 343, 192), fill=(204, 188, 158))
    # Gallery on both sides, open to the hall in the middle.
    d.rectangle((134, 80, 250, 192), fill=(204, 188, 158))
    for x0, x1 in ((39, 134), (250, 345)):
        d.rectangle((x0, 125, x1, 131), fill=WOOD, outline=INK)
    for x in (134, 250):
        for i in range(4):
            xx = x - i * 6 if x == 134 else x + i * 6
            d.line((xx, 114, xx, 125), fill=WOOD_D)
        d.line((x, 114, x - 18 if x == 134 else x + 18, 114), fill=WOOD_D, width=2)
    d.rectangle((38, 192, 346, 198), fill=WOOD_D, outline=INK)
    for x in (168, 204):
        d.pieslice((x, 86, x + 18, 104), 180, 360, fill=(118, 168, 196), outline=INK)
        d.rectangle((x, 95, x + 18, 122), fill=(118, 168, 196), outline=INK)
    for x in (48, 74, 100):
        d.rectangle((x, 113, x + 20, 124), fill=(92, 104, 140), outline=INK)
        d.rectangle((x, 110, x + 6, 118), fill=(240, 234, 220), outline=INK)
    table(d, 290, 107, 32, 11)
    d.rectangle((326, 88, 342, 124), fill=WOOD_D, outline=INK)
    grain(d, 258, 342, 192, 54, 1)
    grain(d, 206, 270, 192, 26, 2)
    table(d, 54, 174)
    book(d, 78, 185)
    dummy(d, 158, 192)
    rack(d, 48, 140, 11)
    for i in range(10):
        d.rectangle((94 + i * 5, 186 - i * 6, 100 + i * 5, 189 - i * 6), fill=WOOD, outline=INK)
    marker(d, 128, 166, 2)
    marker(d, 192, 208, 1)
    # Cellar and tunnel mouth, reached from the hatch in the yard.
    d.rectangle((352, 192, 378, 197), fill=WOOD, outline=INK)
    d.rectangle((300, 222, 419, 256), fill=(74, 58, 54), outline=INK)
    ladder_v(d, 362, 196, 255)
    grain(d, 304, 346, 256, 16, 6)
    marker(d, 390, 188, 3)
    img.alpha_composite(MASTER(), (36, 193 - MASTER().height))
    img.alpha_composite(sprite("player_blue.png"), (102, 169))
    fallen(img, fencer(), 188, 187)
    img.alpha_composite(sprite("smokva/donat.png"), (222, 144))
    return img


def tunnels():
    """Plan of the grain tunnels: round brick bins joined by low passages."""
    img, d = canvas(740, 268)
    d.rectangle((0, 0, 739, 267), fill=SOIL_D)
    rng = random.Random(6)
    for _ in range(1500):
        d.point((rng.randint(0, 739), rng.randint(0, 267)), fill=rng.choice((SOIL, (72, 52, 44))))
    rooms = [(66, 62, 46, 34), (180, 96, 34, 26), (150, 196, 44, 32), (290, 60, 40, 30), (312, 162, 58, 42), (430, 86, 38, 28),
             (450, 212, 44, 30), (560, 140, 42, 34), (668, 90, 52, 44)]
    ways = [(0, 1), (1, 2), (1, 3), (3, 5), (1, 4), (2, 4), (4, 6), (5, 7), (6, 7), (7, 8)]
    lines = [wobble([rooms[a][:2], rooms[b][:2]], 5, 16, a * 10 + b) for a, b in ways]
    for w, c in ((26, INK), (21, (146, 110, 84))):
        for pts in lines:
            d.line(pts, fill=c, width=w, joint="curve")
    for i, (x, y, rx, ry) in enumerate(rooms):
        p = blob(x, y, rx, ry, i + 3, .09, 16)
        d.polygon(p, fill=(166, 126, 94), outline=INK)
        d.line(p + p[:1], fill=INK, width=5)
        for k in range(20):
            a, r = rng.random() * 6.28, rng.random() * .75
            xx, yy = x + math.cos(a) * rx * r, y + math.sin(a) * ry * r
            d.line((xx, yy, xx + 5, yy), fill=(142, 104, 78))
    for pts in lines:
        d.line(pts, fill=(166, 126, 94), width=19, joint="curve")
    grain(d, 160, 206, 104, 18, 1)
    grain(d, 412, 462, 104, 26, 2)
    grain(d, 118, 160, 218, 18, 3)
    for x, y in ((466, 206), (478, 214), (460, 222)):
        d.ellipse((x - 7, y - 9, x + 7, y + 3), fill=(206, 184, 138), outline=INK)
    # Townspeople hiding round a lamp below the threshing floor.
    d.ellipse((306, 170, 318, 178), fill=(255, 214, 110), outline=INK)
    for s, (x, y) in zip(folk(), ((276, 150), (294, 140), (334, 142), (350, 156), (280, 172))):
        img.alpha_composite(s, (x - 8, y - 12))
    for x, y in ((420, 214), (430, 226)):
        d.rectangle((x, y - 8, x + 12, y), fill=WOOD, outline=INK)
    # One passage the locusts have found.
    swarm(img, [(520, 140), (560, 140), (600, 122)], 170, 9, 2)
    d = ImageDraw.Draw(img)
    for x, y in ((66, 44), (668, 66), (312, 132), (290, 46)):
        ladder_v(d, x - 2, y - 8, y + 10)
    for x, y, n in ((86, 48, 3), (330, 128, 4), (308, 44, 5), (688, 70, 7)):
        marker(d, x, y, n)
    for x, y, t in ((66, 84, "SCHOOL CELLAR"), (150, 226, "OLD BINS"), (312, 200, "THE TOWN HIDES HERE"), (290, 86, "FLOUR ROOM"), (450, 238, "STORES"),
                    (560, 170, "LOCUSTS"), (668, 126, "UNDER THE SILO")):
        label(img, x, y, t)
    return img


def silo_section():
    img, d = canvas(300, 424)
    d.rectangle((0, 0, 299, 423), fill=(192, 190, 182))
    d.rectangle((0, 370, 299, 423), fill=SOIL)
    swarm(img, [(0, 80), (80, 30), (220, 24), (299, 90)], 420, 20, 9)
    d = ImageDraw.Draw(img)
    d.rectangle((58, 74, 242, 370), fill=BRICK, outline=INK, width=3)
    d.rectangle((70, 78, 230, 366), fill=(150, 92, 68))
    for y in range(80, 366, 6):
        for x in range(72 + y % 12, 228, 14):
            d.point((x, y), fill=(128, 76, 58))
    d.rectangle((50, 66, 250, 76), fill=(150, 146, 152), outline=INK)
    for x in range(52, 250, 16):
        d.rectangle((x, 58, x + 8, 67), fill=(150, 146, 152), outline=INK)
    for y in (172, 272):
        d.rectangle((70, y, 230, y + 6), fill=WOOD, outline=INK)
    # Bottom: the wheat still pouring down; middle: sieves; top floor: the winch.
    grain(d, 92, 206, 366, 58, 1)
    d.line((150, 278, 150, 312), fill=(240, 200, 100), width=5)
    for x in (92, 134):
        d.polygon([(x, 236), (x + 34, 230), (x + 34, 238), (x, 244)], fill=WOOD_L, outline=INK)
        d.line((x + 4, 244, x + 4, 271), fill=WOOD_D, width=2)
        d.line((x + 30, 238, x + 30, 271), fill=WOOD_D, width=2)
    d.ellipse((94, 118, 138, 162), outline=INK, width=6)
    d.ellipse((96, 120, 136, 160), outline=WOOD_L, width=2)
    d.line((116, 120, 116, 160), fill=WOOD_D, width=2)
    d.line((96, 140, 136, 140), fill=WOOD_D, width=2)
    for i in range(15):
        d.rectangle((174 + i * 3, 360 - i * 6, 184 + i * 3, 363 - i * 6), fill=WOOD_L, outline=INK)
    for i in range(16):
        d.rectangle((214 - i * 3, 266 - i * 6, 224 - i * 3, 269 - i * 6), fill=WOOD_L, outline=INK)
    ladder_v(d, 200, 68, 171)
    ladder_v(d, 80, 368, 410)
    d.rectangle((60, 408, 120, 423), fill=(74, 58, 54), outline=INK)
    door(d, 64, 369, 14, 28, NAVY_L)
    put(img, sprite("bugbeard/bugbeard.png"), 150, 66, False)
    put(img, sprite("player_blue.png"), 90, 66, False)
    put(img, sprite("smokva/donat.png"), 212, 66, False)
    d = ImageDraw.Draw(img)
    for x, y, n in ((44, 354, 6), (100, 388, 7), (214, 318, 8), (188, 206, 8), (220, 120, 10)):
        marker(d, x, y, n)
    return img


def silo_roof():
    img, d = canvas(212, 172)
    d.rectangle((0, 0, 211, 171), fill=(192, 190, 182))
    d.ellipse((8, 6, 204, 166), fill=(134, 128, 138), outline=INK, width=3)
    d.ellipse((18, 14, 194, 158), fill=(178, 170, 164), outline=INK)
    for k in (.8, .55, .3):
        d.ellipse((106 - 88 * k, 86 - 72 * k, 106 + 88 * k, 86 + 72 * k), outline=(152, 144, 140))
    d.ellipse((86, 70, 126, 102), fill=INK, outline=GOLD)
    d.ellipse((92, 75, 120, 97), fill=(196, 150, 62))
    d.rectangle((160, 104, 172, 114), fill=INK, outline=WOOD_D)
    swarm(img, [(30, 40), (106, 22), (180, 44)], 240, 10, 1)
    d = ImageDraw.Draw(img)
    put(img, sprite("bugbeard/bugbeard.png"), 106, 62)
    put(img, sprite("player_blue.png"), 66, 130)
    put(img, sprite("smokva/donat.png"), 140, 138)
    marker(ImageDraw.Draw(img), 166, 122, 10)
    return img


def inn_plan():
    img, d = planks(176, 112, 5)
    d.rectangle((10, 26, 78, 38), fill=WOOD, outline=INK)
    for x in range(12, 76, 9):
        d.rectangle((x, 4, x + 5, 12), fill=((190, 90, 60), (90, 130, 90), (230, 200, 120))[x % 3], outline=INK)
    for x, y in ((24, 60), (76, 72), (128, 56)):
        table(d, x, y, 24, 12)
        for k in (-7, 27):
            d.rectangle((x + k, y + 3, x + k + 4, y + 9), fill=WOOD_D, outline=INK)
    d.rectangle((128, 3, 160, 20), fill=BRICK, outline=INK)
    d.rectangle((136, 8, 152, 19), fill=(255, 150, 50), outline=INK)
    d.rectangle((80, 108, 104, 111), fill=WOOD_D)
    marker(d, 92, 99, 9)
    return img


def home_plan(eaten):
    img, d = planks(130, 104, 7 + eaten, (138, 120, 104) if eaten else WOOD_L)
    if eaten:
        # No roof and nothing left that locusts can chew: iron and stone only.
        rng = random.Random(4)
        for _ in range(70):
            d.point((rng.randint(5, 125), rng.randint(20, 100)), fill=(92, 78, 70))
        d.rectangle((12, 24, 34, 46), fill=(88, 90, 104), outline=INK)
        d.ellipse((16, 27, 30, 40), fill=INK)
        d.line((66, 4, 66, 14), fill=(206, 212, 222), width=2)
        d.rectangle((60, 2, 72, 4), fill=(120, 122, 136))
        d.rectangle((92, 58, 114, 60), fill=(120, 122, 136), outline=INK)
        for x in (92, 112):
            d.line((x, 58, x, 86), fill=(120, 122, 136), width=2)
        swarm(img, [(20, 80), (70, 60), (110, 34)], 40, 8, 3)
    else:
        d.rectangle((10, 26, 26, 52), fill=(150, 84, 70), outline=INK)
        d.rectangle((11, 27, 25, 33), fill=(240, 234, 220))
        d.rectangle((32, 26, 48, 52), fill=(92, 104, 140), outline=INK)
        d.rectangle((33, 27, 47, 33), fill=(240, 234, 220))
        table(d, 70, 54, 28, 14)
        d.rectangle((98, 3, 122, 20), fill=BRICK, outline=INK)
        d.rectangle((104, 8, 116, 19), fill=(255, 150, 50), outline=INK)
        d.ellipse((74, 50, 82, 56), fill=(214, 160, 84), outline=INK)
        put(img, person((190, 190, 186), (150, 90, 110), (90, 76, 80)), 110, 58)
        d = ImageDraw.Draw(img)
    d.rectangle((54, 100, 74, 103), fill=WOOD_D)
    return img


def plan():
    base, _, mask = terrain()
    small = Image.blend(base, Image.new("RGBA", base.size, (120, 96, 70, 255)), .35).resize((W // 2, H // 2), Image.LANCZOS)
    d = ImageDraw.Draw(small)
    spots = {"FENCING SCHOOL": (107, 104, 86, 44, GOLD), "INN": (298, 256, 48, 24, BRICK), "BAKERY": (345, 144, 30, 20, BRICK), "TAX OFFICE": (400, 196, 34, 24, NAVY_L),
             "DONAT": (220, 384, 18, 14, GOLD), "DAVOR": (479, 138, 24, 16, GOLD), "MILL": (376, 372, 30, 18, BRICK), "GREAT SILO": (522, 200, 28, 28, (226, 90, 70)),
             "HIS SHIP": (590, 212, 94, 26, (96, 108, 52)), "HANK": (512, 70, 76, 34, (156, 74, 54)), "ŽERAVICA": (502, 392, 58, 34, (240, 110, 40))}
    placed = [t for t in PLACED if not t[3] and t[0].height < 90 and inside(TOWN, t[1], t[2])]
    for s, x, y, _ in placed:
        d.rectangle((x / 2 - s.width / 4, y / 2 - 12, x / 2 + s.width / 4, y / 2), fill=(176, 128, 84), outline=INK)
    for t, (x, y, w, h, c) in spots.items():
        d.rectangle((x - w / 2, y - h / 2, x + w / 2, y + h / 2), fill=c, outline=INK, width=2)
    d.rectangle((30, 402, 86, 420), fill=NAVY_L, outline=INK, width=2)
    for t, (x, y, w, h, c) in spots.items():
        label(small, x, int(y - h / 2 - 14), t)
    for x, y, t in ((58, 424, "LANDING"), (90, 300, "TALL WHEAT"), (204, 262, "WEST GATE"), (280, 422, "RAJA")):
        label(small, x, y, t)
    for x, y, n in ((107, 132, 1), (133, 154, 3), (325, 220, 4), (364, 160, 5), (522, 222, 6), (298, 276, 9)):
        marker(d, x, y, n)
    return small


PLACED = []
CONNECTIONS = ["1  School front door: yard -> fencing hall", "2  School stairs: fencing hall <-> gallery, bunks and master's room", "3  Hatch in the school yard -> grain tunnels (west end)",
               "4  Well in the threshing floor -> tunnels, where the town hides", "5  Bakery floor hatch -> flour room in the tunnels", "6  Great silo door: harbour quay -> silo, bottom floor",
               "7  Trapdoor: tunnels (east end) <-> silo, bottom floor", "8  Winding stairs: bottom -> sieve floor -> winch floor", "9  Inn door: street -> inn", "10 Ladder: winch floor -> silo roof (the BugBeard fight)"]


def levels(over):
    out = Image.new("RGBA", (1460, 1216), DARK + (255,))
    d = ImageDraw.Draw(out)
    pale = (236, 230, 214)

    def panel(x, y, t, img, lines=()):
        w = int(d.textlength(t, font=FONT))
        label(out, x + w // 2 + 4, y, t, GOLD, INK)
        out.paste(img, (x, y + 18), img)
        for i, line in enumerate(lines):
            text(d, (x, y + 24 + img.height + i * 14), line, pale)

    panel(20, 10, "GROUND LEVEL (plan, half size)", plan(), ("Gold: the fencing school and the two homes. Red: the great silo. Numbers lead to separate areas.",))
    panel(700, 10, "BELOW GROUND: the grain tunnels (separate area)", tunnels(), (
        "Brick bins and low passages from the school to the harbour. The townspeople hide under the threshing floor.",
        "A way round BugBeard's men: in by the school, the well or the bakery, out under the great silo."))
    label(out, 60, 512, "CONNECTIONS (numbers on both sheets)".split(" (")[0], GOLD, INK)
    for i, t in enumerate(CONNECTIONS):
        text(d, (20, 530 + i * 14), t, pale)
    panel(700, 336, "FENCING SCHOOL, CUT THROUGH", school_section(), (
        "The Fencing Master sits beaten by the table; the book props up its short leg. His pupils lie",
        "where they fell. Half the hall is a wheat store. The cellar opens from the yard."))
    panel(1140, 336, "FENCING HALL", hall_plan())
    panel(1140, 514, "GALLERY: bunks (left), master's room (right)", gallery_plan())
    panel(20, 692, "THE SCHOOL, CLOSER (2x)", over.crop((104, 128, 332, 336)).resize((456, 416), Image.NEAREST), (
        "The Old Republic's star over the door has lost most of its gold.", "The yard is a round fencing floor inside a wall; the hatch (3) is on its right."))
    panel(500, 692, "GREAT SILO, CUT THROUGH", silo_section(), ("Bottom: pouring wheat. Middle: sieves.", "Above: the winch. Roof: BugBeard."))
    panel(830, 692, "SILO ROOF (from above)", silo_roof(), ("A round roof with the open grain", "shaft in the middle: don't fall in."))
    panel(1070, 692, "INN", inn_plan())
    panel(1270, 692, "THE HARBOUR ROAD (2x)", over.crop((856, 392, 940, 458)).resize((168, 132), Image.NEAREST))
    panel(1070, 862, "DONAT'S HOME", home_plan(False), ("Two beds, a warm oven, bread", "on the table and somebody in."))
    panel(1270, 862, "DAVOR'S HOME", home_plan(True), ("Empty for years, now stripped.", "Stone and iron are left, and one", "sword hook on the wall."))
    panel(830, 936, "THE SERGEANT AT THE WEST GATE (2x)", over.crop((386, 436, 486, 518)).resize((200, 164), Image.NEAREST))
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    over = overview()
    with_note(over, NOTES).save(OUT / "touch_concept.png")
    levels(over).save(OUT / "touch_concept_levels.png")


if __name__ == "__main__":
    main()
