#!/usr/bin/python3
"""The map of Dijkhaven, a canal city of the New Republic on Nizina, in the game's town style.

Layout: four islands inside a ring canal, joined by ten bridges.
- west: the Lasta's landing, the West Gate checkpoint, Mill Lane along the crescent;
- middle: the market square under the town hall;
- south-west: the tavern De Natte Eend (the Wet Duck) and its terrace on the water;
- east: the engine works (the coil Veki needs), the workers' rows and the harbour;
- north: the sea dyke with its mills and the sea locks; outside the ring, tulips and pasture.

The drawing follows docs/art_style.md and the Bavarin and Otpornik maps, whose helpers it uses:
16-pixel checkered ground, facades seen from the front, ink outlines, two or three flat tones a
surface, sprites sorted by their feet. create_dijkhaven_quay.py is only the mood picture.

Writes art/concepts/dijkhaven_map.png (labelled), dijkhaven_map_clean.png (without the labels)
and dijkhaven_map_close.png (two 2x close-ups).
"""

from pathlib import Path
import math
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter

import create_otpornik_concept as base
from create_otpornik_concept import (INK, WINDOW, WINDOW_LIGHT, WHITE,
                                     canvas, box, windows, door, sign, shadow, wobble, blob as wobble_blob, tree, load_sprite)
from create_bavarin_concept import (NAVY, NAVY_DARK, NAVY_LIGHT, GOLD, GOLD_DARK, WINDOW_LIT, WOOD, WOOD_DARK,
                                    STONE, STONE_SHADE, STONE_DARK, lantern_post, lasta)
from create_dijkhaven_concept import cow, police, townsfolk

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts"
W, H = 1536, 1024
TILE = 16

# the summer meadow: fresher than Otpornik's grass
GRASS, GRASS_2, GRASS_LIGHT = (142, 196, 94), (132, 187, 88), (190, 224, 122)
WATER = (84, 156, 204)
WATER_DARK = (68, 138, 188)
WATER_LIGHT = (176, 220, 238)
PAVE = (234, 190, 162)
PAVE_2 = (226, 179, 150)
PAVE_DARK = (192, 136, 112)
STREET = (252, 230, 198)
QUAY = (192, 112, 82)
QUAY_DARK = (154, 84, 66)
DYKE_FACE = (124, 184, 84)
DYKE_DARK = (102, 162, 72)
SOIL = (160, 114, 74)
ROAD = (228, 190, 132)
ROAD_DARK = (188, 146, 96)
PLANK = (206, 150, 92)
COPPER = (88, 178, 150)
COPPER_DARK = (56, 136, 116)
COPPER_LIGHT = (158, 220, 190)
SLATE, SLATE_DARK = (82, 104, 156), (60, 78, 124)
TILES, TILES_DARK = (226, 88, 60), (178, 62, 48)
BROWN, BROWN_DARK = (170, 104, 66), (122, 72, 50)
ROOFS = [(TILES, TILES_DARK), (SLATE, SLATE_DARK), (BROWN, BROWN_DARK)]
WALLS = [(255, 232, 168), (248, 190, 86), (232, 118, 84), (160, 212, 150), (134, 184, 230),
         (250, 178, 170), (252, 246, 228), (196, 122, 96)]
BRICK, BRICK_DARK = (216, 112, 78), (178, 84, 64)
TULIPS = [(236, 58, 56), (255, 208, 60), (250, 130, 170), (255, 246, 226), (174, 98, 196), (255, 142, 52)]
LEAF, LEAF_DARK = (98, 168, 70), (64, 126, 58)
CHEESE = (255, 212, 82)

rng = random.Random(75)


def dark(c, k=0.8):
    return tuple(int(v * k) for v in c)


def light(c, k=0.35):
    return tuple(int(v + (255 - v) * k) for v in c)


# ---------- houses ----------

def canal_house(w, floors, gable, wall, roof, shop=None, lit=False):
    """A narrow canal house: tall plain front, a shaped gable with white coping, a hoist beam."""
    gh = 26
    fh = 20
    h = floors * fh + 6
    img, d = canvas(w + 8, h + gh + 12)
    x0, x1, bs = 4, w + 3, h + gh + 9
    cx, top = (x0 + x1) // 2, bs - h
    color, shade = roof
    # the roof shows behind the gable
    d.polygon([(x0 - 2, top), (x0 + 5, top - 17), (x1 - 5, top - 17), (x1 + 2, top)], fill=color, outline=INK)
    for y in range(top - 12, top, 5):
        d.line((x0 + 3, y, x1 - 3, y), fill=shade)
    half = w // 2 - 3
    if gable == "step":
        left = []
        for i in range(4):
            a = half - i * (half - 4) // 3
            left += [(cx - a, top - i * 6), (cx - a, top - i * 6 - 6)]
    elif gable == "bell":
        left = [(cx - half, top), (cx - half, top - 4), (cx - half + 3, top - 9), (cx - 8, top - 13),
                (cx - 6, top - 19), (cx - 3, top - 23)]
    elif gable == "neck":
        left = [(cx - half, top), (cx - half, top - 4), (cx - 7, top - 9), (cx - 7, top - 20), (cx, top - 26)]
    else:  # spout
        left = [(cx - half, top), (cx - half, top - 3), (cx - 4, top - 19), (cx - 4, top - 24)]
    poly = left + [(2 * cx - x, y) for x, y in reversed(left)]
    d.rectangle((x0, top, x1, bs), fill=wall, outline=INK)
    d.polygon(poly, fill=wall)
    d.line(poly, fill=INK, width=3)
    d.line(poly, fill=WHITE, width=1)
    d.line((x0 + 1, top + 1, x1 - 1, top + 1), fill=WHITE)
    d.rectangle((x1 - 3, top + 2, x1 - 1, bs - 1), fill=dark(wall, 0.88))
    d.rectangle((cx - 2, top - 13, cx + 2, top - 6), fill=WINDOW_LIT if lit else WINDOW, outline=INK)
    d.line((cx, top - 17, cx, top - 15), fill=INK)
    n = 2 if w < 42 else 3
    for f in range(floors - 1):
        windows(d, x0 + 2, x1 - 2, top + 5 + f * fh, n, 11, WINDOW_LIT if lit and f == 0 else WINDOW, WINDOW_LIGHT)
    if shop:
        for i, x in enumerate(range(x0 + 1, x1 - 4, 6)):
            d.rectangle((x, bs - 23, min(x1, x + 6), bs - 17), fill=shop if i % 2 == 0 else WHITE, outline=INK)
        d.rectangle((x0 + 4, bs - 15, cx - 1, bs - 5), fill=WINDOW_LIT, outline=INK)
        door(d, x1 - 10, bs, 10, 15)
    else:
        door(d, cx, bs, 11, 16, rng.choice([(104, 62, 44), (66, 92, 78), NAVY]))
        d.line((cx - 8, bs, cx + 8, bs), fill=STONE_DARK, width=2)
    return img


def town_hall():
    """The Republic's town hall: a long pale front with two bell gables and a clock tower."""
    img, d = canvas(184, 196)
    bs = 192
    box(d, (6, 116, 177, bs), (250, 236, 200))
    d.rectangle((7, bs - 20, 176, bs - 1), fill=(226, 196, 146))
    d.polygon([(2, 118), (14, 92), (169, 92), (181, 118)], fill=NAVY, outline=INK)
    for y in range(98, 116, 5):
        d.line((12, y, 171, y), fill=NAVY_DARK)
    for cx in (34, 149):
        g = [(cx - 24, 118), (cx - 24, 110), (cx - 16, 104), (cx - 10, 90), (cx - 4, 84), (cx + 4, 84),
             (cx + 10, 90), (cx + 16, 104), (cx + 24, 110), (cx + 24, 118)]
        d.polygon(g, fill=(250, 236, 200))
        d.line(g, fill=INK, width=3)
        d.line(g, fill=GOLD, width=1)
        d.ellipse((cx - 5, 96, cx + 5, 106), fill=WINDOW, outline=INK)
        windows(d, cx - 24, cx + 24, 124, 3, 14)
        windows(d, cx - 24, cx + 24, 150, 3, 14)
        for x in (cx - 13, cx + 4):   # banners with the Republic's triangle
            d.rectangle((x, 141, x + 8, 163), fill=NAVY, outline=INK)
            d.polygon([(x + 2, 154), (x + 4, 148), (x + 6, 154)], fill=GOLD)
    box(d, (68, 58, 115, bs), (255, 246, 222))
    d.line((69, 116, 114, 116), fill=GOLD_DARK, width=2)
    d.ellipse((75, 68, 108, 101), fill=GOLD, outline=INK)
    d.ellipse((79, 72, 104, 97), fill=WHITE, outline=INK)
    d.line([(91, 76), (91, 85), (98, 88)], fill=INK, width=2)
    windows(d, 70, 114, 124, 3, 16, WINDOW_LIT, WHITE)
    d.ellipse((80, 152, 103, 176), fill=NAVY_DARK, outline=INK)
    d.rectangle((80, 164, 103, bs), fill=NAVY_DARK, outline=INK)
    d.rectangle((81, 163, 102, 168), fill=NAVY_DARK)
    d.line((91, 156, 91, bs), fill=GOLD_DARK)
    # the lantern, copper on two tiers
    d.polygon([(62, 60), (74, 46), (109, 46), (121, 60)], fill=COPPER, outline=INK)
    d.line((70, 55, 113, 55), fill=COPPER_DARK)
    box(d, (80, 26, 103, 46), STONE)
    for x in (84, 94):
        d.rectangle((x, 31, x + 5, 45), fill=NAVY_DARK, outline=INK)
    d.polygon([(76, 28), (82, 18), (88, 14), (91, 3), (95, 14), (101, 18), (107, 28)], fill=COPPER, outline=INK)
    d.line((84, 20, 90, 14), fill=COPPER_LIGHT)
    d.line((62, 60, 121, 60), fill=GOLD)
    d.rectangle((90, 0, 92, 4), fill=GOLD, outline=INK)
    for i in range(3):
        d.rectangle((72 - i * 3, bs - 5 + i * 2, 111 + i * 3, bs - 3 + i * 2), fill=STONE, outline=INK)
    return img


def duck(d, x, y, s=1):
    """The Wet Duck itself, looking left."""
    d.ellipse((x - 2 * s, y, x + 9 * s, y + 6 * s), fill=WHITE, outline=INK)
    d.polygon([(x + 7 * s, y + s), (x + 11 * s, y - s), (x + 9 * s, y + 4 * s)], fill=WHITE, outline=INK)
    d.ellipse((x - 5 * s, y - 5 * s, x + s, y + s), fill=COPPER_DARK, outline=INK)
    d.rectangle((x - 8 * s, y - 2 * s, x - 5 * s, y - s), fill=TULIPS[5])
    d.line((x + s, y + 3 * s, x + 6 * s, y + 3 * s), fill=BROWN, width=s)
    d.point((x - 3 * s, y - 3 * s), fill=WHITE)


def tavern():
    """De Natte Eend: a boat hull turned over for a roof, a round window, a corner turret."""
    img, d = canvas(172, 142)
    bs = 138
    d.rectangle((118, 22, 131, 70), fill=BRICK, outline=INK)
    d.rectangle((115, 18, 134, 24), fill=BRICK_DARK, outline=INK)
    box(d, (22, 82, 134, bs), (255, 224, 160))
    for x in (22, 48, 104, 131):
        d.rectangle((x, 82, x + 3, bs), fill=BROWN_DARK)
    d.rectangle((23, bs - 10, 133, bs - 1), fill=BRICK)
    hull = [(6, 88), (20, 80), (30, 66), (36, 46), (48, 28), (66, 16), (78, 8), (90, 16), (108, 28), (120, 46),
            (126, 66), (136, 80), (150, 88)]
    d.polygon(hull, fill=COPPER, outline=INK)
    for k in (12, 24, 36):   # planks of the hull
        d.line([(6 + k, 88 - k // 6), (34 + k // 2, 66 - k // 5), (44 + k // 2, 34 + k // 5), (78, 12 + k // 3)], fill=COPPER_DARK)
        d.line([(150 - k, 88 - k // 6), (122 - k // 2, 66 - k // 5), (112 - k // 2, 34 + k // 5), (78, 12 + k // 3)], fill=COPPER_DARK)
    d.polygon([(46, 88), (50, 56), (62, 38), (78, 28), (94, 38), (106, 56), (110, 88)], fill=(255, 224, 160), outline=INK)
    d.line([(46, 88), (50, 56), (62, 38), (78, 28), (94, 38), (106, 56), (110, 88)], fill=BROWN_DARK, width=3)
    d.ellipse((63, 46, 93, 76), fill=GOLD_DARK, outline=INK)
    d.ellipse((66, 49, 90, 73), fill=WINDOW_LIT, outline=INK)
    d.line((78, 49, 78, 73), fill=INK)
    d.line((66, 61, 90, 61), fill=INK)
    d.line((6, 88, 150, 88), fill=INK, width=3)
    d.line((7, 88, 149, 88), fill=COPPER_LIGHT)
    # the name board: a painted duck between two gold lines, the words are on the sign below
    d.rectangle((52, 80, 104, 94), fill=NAVY, outline=INK)
    d.rectangle((54, 82, 102, 92), outline=GOLD_DARK)
    duck(d, 76, 86)
    for x in (30, 110):
        d.rectangle((x, 98, x + 15, 120), fill=WINDOW_LIT, outline=INK)
        d.line((x + 8, 98, x + 8, 120), fill=INK)
        d.line((x, 108, x + 15, 108), fill=INK)
        d.rectangle((x - 1, 121, x + 16, 125), fill=WOOD, outline=INK)
        for i, c in enumerate(TULIPS[:4]):
            d.rectangle((x + 1 + i * 4, 119, x + 2 + i * 4, 120), fill=c)
    d.ellipse((66, 100, 90, 124), fill=WOOD_DARK, outline=INK)
    d.rectangle((66, 112, 90, bs), fill=WOOD_DARK, outline=INK)
    d.rectangle((67, 111, 89, 114), fill=WOOD_DARK)
    d.line((78, 101, 78, bs), fill=INK)
    d.point((76, 122), fill=GOLD)
    d.point((80, 122), fill=GOLD)
    # turret on the corner
    box(d, (136, 84, 164, bs), (255, 224, 160))
    d.rectangle((137, bs - 10, 163, bs - 1), fill=BRICK)
    for x in (140, 152):
        d.rectangle((x, 94, x + 8, 118), fill=WINDOW_LIT, outline=INK)
        d.line((x, 106, x + 8, 106), fill=INK)
    d.polygon([(132, 86), (140, 72), (144, 58), (150, 46), (156, 58), (160, 72), (168, 86)], fill=COPPER, outline=INK)
    d.line([(150, 48), (150, 85)], fill=COPPER_DARK)
    d.line([(148, 54), (141, 76)], fill=COPPER_LIGHT)
    # weathervane and hanging sign
    d.line((78, 0, 78, 8), fill=INK, width=2)
    duck(d, 76, 5)
    d.line((22, 92, 4, 92), fill=INK, width=2)
    d.ellipse((0, 95, 22, 115), fill=NAVY, outline=GOLD)
    duck(d, 11, 105)
    return img


def engine_works():
    """The pump hall and engine works: a long brick hall, a flywheel in the wall, two chimneys."""
    img, d = canvas(200, 150)
    bs = 146
    for x, top in ((140, 14), (164, 28)):
        d.polygon([(x, 80), (x + 3, top), (x + 13, top), (x + 16, 80)], fill=BRICK, outline=INK)
        d.rectangle((x + 1, top - 3, x + 15, top + 3), fill=BRICK_DARK, outline=INK)
        d.line((x + 3, top + 14, x + 13, top + 14), fill=WHITE)
    box(d, (6, 78, 193, bs), BRICK)
    d.rectangle((7, bs - 12, 192, bs - 1), fill=BRICK_DARK)
    d.polygon([(1, 80), (14, 56), (185, 56), (198, 80)], fill=SLATE, outline=INK)
    for y in range(62, 78, 5):
        d.line((12, y, 187, y), fill=SLATE_DARK)
    d.rectangle((44, 42, 126, 58), fill=WINDOW, outline=INK)     # skylight along the ridge
    for x in range(54, 126, 10):
        d.line((x, 42, x, 58), fill=INK)
    d.line((46, 45, 124, 45), fill=WINDOW_LIGHT)
    d.rectangle((40, 38, 130, 43), fill=SLATE_DARK, outline=INK)
    d.line((7, 82, 192, 82), fill=WHITE)
    for x in (72, 90, 136, 154, 172):
        d.ellipse((x, 90, x + 11, 102), fill=WINDOW_LIT, outline=INK)
        d.rectangle((x, 96, x + 11, 122), fill=WINDOW_LIT, outline=INK)
        d.line((x + 1, 96, x + 10, 96), fill=WINDOW_LIT)
        d.line((x + 6, 91, x + 6, 121), fill=INK)
        d.line((x, 108, x + 11, 108), fill=INK)
    d.rectangle((106, 104, 130, bs), fill=WOOD, outline=INK)
    d.line((118, 104, 118, bs), fill=INK)
    d.line([(107, 105), (117, 145)], fill=WOOD_DARK)
    d.line([(129, 105), (119, 145)], fill=WOOD_DARK)
    # the flywheel
    d.ellipse((12, 84, 66, 138), fill=(118, 126, 150), outline=INK)
    d.ellipse((18, 90, 60, 132), fill=INK)
    for i in range(6):
        a = i * math.pi / 3 + 0.3
        d.line((39, 111, 39 + math.cos(a) * 22, 111 + math.sin(a) * 22), fill=(168, 176, 196), width=3)
    d.ellipse((33, 105, 45, 117), fill=(196, 116, 64), outline=INK)
    return img


def chapel():
    img, d = canvas(98, 112)
    bs = 108
    box(d, (34, 66, 92, bs), (244, 226, 188))
    d.polygon([(30, 68), (40, 44), (86, 44), (96, 68)], fill=SLATE, outline=INK)
    for y in (50, 56, 62):
        d.line((40, y, 88, y), fill=SLATE_DARK)
    for x in (46, 62, 78):
        d.ellipse((x, 74, x + 8, 84), fill=WINDOW, outline=INK)
        d.rectangle((x, 79, x + 8, 96), fill=WINDOW, outline=INK)
        d.line((x + 1, 79, x + 7, 79), fill=WINDOW)
        d.line((x + 2, 79, x + 2, 94), fill=WINDOW_LIGHT)
    box(d, (6, 40, 34, bs), (252, 238, 206))
    d.polygon([(2, 42), (12, 26), (20, 2), (28, 26), (38, 42)], fill=SLATE, outline=INK)
    d.line((19, 8, 12, 32), fill=light(SLATE, 0.25))
    d.ellipse((12, 48, 28, 64), fill=WHITE, outline=INK)
    d.line([(20, 51), (20, 56), (24, 57)], fill=INK)
    door(d, 20, bs, 14, 22)
    return img


def gatehouse():
    """The West Gate: two round-shouldered towers and an open arch under the Republic's triangle."""
    img, d = canvas(108, 92)
    bs = 88
    d.rectangle((26, 36, 81, bs), fill=(226, 196, 146), outline=INK)
    d.rectangle((26, 32, 81, 40), fill=NAVY, outline=INK)
    d.line((27, 40, 80, 40), fill=GOLD)
    d.ellipse((36, 46, 71, 78), fill=INK)
    d.rectangle((36, 62, 71, bs), fill=INK)
    for x in range(40, 70, 7):   # the raised portcullis
        d.line((x, 50, x, 58), fill=(118, 126, 150))
    for x in (3, 77):
        box(d, (x, 28, x + 27, bs), (250, 236, 200))
        d.rectangle((x + 1, bs - 12, x + 26, bs - 1), fill=(226, 196, 146))
        d.polygon([(x - 3, 30), (x + 4, 18), (x + 13, 4), (x + 23, 18), (x + 30, 30)], fill=NAVY, outline=INK)
        d.line((x + 11, 10, x + 4, 22), fill=NAVY_LIGHT)
        d.ellipse((x + 11, 0, x + 16, 5), fill=GOLD, outline=INK)
        d.rectangle((x + 9, 38, x + 18, 62), fill=NAVY, outline=INK)
        d.polygon([(x + 11, 53), (x + 13, 45), (x + 16, 53)], fill=GOLD)
    return img


def police_post():
    img, d = canvas(60, 62)
    bs = 58
    box(d, (4, 26, 55, bs), WHITE)
    d.rectangle((5, 27, 54, 32), fill=NAVY)
    d.line((5, 33, 54, 33), fill=GOLD)
    d.polygon([(0, 27), (8, 14), (51, 14), (59, 27)], fill=NAVY, outline=INK)
    d.line((8, 20, 51, 20), fill=NAVY_DARK)
    windows(d, 6, 24, 38, 1, 10)
    windows(d, 38, 54, 38, 1, 10)
    door(d, 31, bs, 13, 18, NAVY)
    d.line((46, 0, 46, 14), fill=INK)
    d.line((42, 4, 50, 4), fill=INK)
    d.point((46, 0), fill=(220, 60, 50))
    return img


def lock_tower():
    img, d = canvas(38, 92)
    bs = 88
    box(d, (5, 34, 32, bs), BRICK)
    d.rectangle((6, bs - 12, 31, bs - 1), fill=BRICK_DARK)
    for y in (44, 62):
        d.line((6, y + 14, 31, y + 14), fill=STONE)
        d.rectangle((15, y, 22, y + 10), fill=WINDOW_LIT, outline=INK)
    d.polygon([(1, 36), (8, 24), (19, 6), (30, 24), (36, 36)], fill=SLATE, outline=INK)
    d.line((17, 12, 9, 27), fill=light(SLATE, 0.25))
    d.ellipse((16, 2, 22, 8), fill=GOLD, outline=INK)
    return img


def lock_gate(w):
    img, d = canvas(w, 30)
    d.rectangle((0, 4, w - 1, 29), fill=WOOD, outline=INK)
    for x in range(6, w, 7):
        d.line((x, 5, x, 28), fill=WOOD_DARK)
    d.line([(2, 6), (w // 2, 26), (w - 3, 6)], fill=PLANK, width=3)
    d.rectangle((0, 0, w - 1, 5), fill=PLANK, outline=INK)
    d.line((w // 2, 4, w // 2, 28), fill=INK, width=2)
    return img


def mill(angle, s=1.0, body=BRICK, cap=SLATE, sails=True):
    """A tower mill from the front: tapering body, a stage, a boat-shaped cap and four sails
    (`sails` False: the mill without its sails and hub, which mill_sails draws apart)."""
    r = int(48 * s)
    bw, bh = int(17 * s), int(70 * s)
    w = 2 * r + 6
    img, d = canvas(w, r + bh + 6)
    cx, hub = w // 2, r + 2
    bs = hub + bh
    d.polygon([(cx - int(10 * s), hub), (cx + int(10 * s), hub), (cx + bw, bs), (cx - bw, bs)], fill=body, outline=INK)
    d.polygon([(cx + int(5 * s), hub + 1), (cx + int(10 * s) - 1, hub + 1), (cx + bw - 1, bs - 1), (cx + int(9 * s), bs - 1)], fill=dark(body, 0.84))
    for t in (0.34, 0.6):
        y = int(hub + bh * t)
        d.rectangle((cx - 3, y - 4, cx + 2, y + 3), fill=WINDOW_LIT, outline=INK)
    door(d, cx, bs, 11, 15)
    sy = int(hub + bh * 0.5)
    d.rectangle((cx - bw - 5, sy + 8, cx + bw + 5, sy + 11), fill=PLANK, outline=INK)
    d.line((cx - bw - 5, sy + 3, cx + bw + 5, sy + 3), fill=INK)
    for x in range(cx - bw - 5, cx + bw + 6, 6):
        d.line((x, sy + 3, x, sy + 8), fill=INK)
    c = int(13 * s)
    d.polygon([(cx - c, hub + 5), (cx - c + 2, hub - 6), (cx - 5, hub - c), (cx + 5, hub - c), (cx + c - 2, hub - 6), (cx + c, hub + 5)],
              fill=cap, outline=INK)
    if sails:
        _sails(d, cx, hub, r, s, angle)
    return img


def _sails(d, cx, hub, r, s, angle):
    for k in range(4):
        a = angle + k * math.pi / 2
        ux, uy = math.cos(a), math.sin(a)
        px, py = -uy, ux

        def at(t, o):
            return cx + ux * t + px * o, hub + uy * t + py * o
        d.polygon([at(r * 0.24, 1), at(r - 1, 1), at(r - 1, 9 * s), at(r * 0.24, 9 * s)], fill=(228, 216, 190), outline=INK)
        for t in (0.42, 0.6, 0.78):
            d.line((at(r * t, 1), at(r * t, 9 * s)), fill=BROWN)
        d.line((at(0, 0), at(r - 1, 0)), fill=BROWN_DARK, width=3)
    d.ellipse((cx - 4, hub - 4, cx + 4, hub + 4), fill=GOLD, outline=INK)


def mill_sails(angle, s=1.0):
    """Only the sails and hub of mill(angle, s), on a canvas of the same size, to lay over a
    mill drawn with sails=False."""
    r = int(48 * s)
    bh = int(70 * s)
    w = 2 * r + 6
    img, d = canvas(w, r + bh + 6)
    _sails(d, w // 2, r + 2, r, s, angle)
    return img


# Mill Lane's mill turns in the game (DijkhavenJobs), so the builder draws it without its sails.
MILL_LANE_SAILS = True


# ---------- the shops: whole buildings with their name over the door, as in every other town ----------

GLYPHS = {"F": "1111 1... 111. 1... 1...", "O": ".11. 1..1 1..1 1..1 .11.", "D": "111. 1..1 1..1 1..1 111.",
          "C": ".111 1... 1... 1... .111", "L": "1... 1... 1... 1... 1111", "T": "111. .1.. .1.. .1.. .1..",
          "H": "1..1 1..1 1111 1..1 1..1", "E": "1111 1... 111. 1... 1111", "S": ".111 1... .11. ...1 111.",
          "R": "111. 1..1 111. 1.1. 1..1", "G": ".111 1... 1.11 1..1 .111", "I": "111. .1.. .1.. .1.. 111."}


def name_board(d, cx, y, text, fg=(255, 246, 222), rim=GOLD):
    w = len(text) * 5 - 1
    x = cx - w // 2
    d.rectangle((x - 5, y, x + w + 4, y + 10), fill=INK, outline=rim)
    for i, ch in enumerate(text):
        for j, line in enumerate(GLYPHS[ch].split()):
            for k, bit in enumerate(line):
                if bit == "1":
                    d.point((x + i * 5 + k, y + 3 + j), fill=fg)


def shop_front(wall, roof, awning, text, gable="bell"):
    """The shared body of a shop: a broad front, a hipped roof with one shaped gable, an awning."""
    img, d = canvas(84, 92)
    color, shade = roof
    bs, cx = 88, 41
    box(d, (6, 44, 77, bs), wall)
    d.rectangle((7, bs - 7, 76, bs - 1), fill=dark(wall, 0.84))
    d.polygon([(1, 46), (12, 24), (71, 24), (82, 46)], fill=color, outline=INK)
    for y in range(29, 45, 5):
        d.line((9, y, 74, y), fill=shade)
    if gable == "bell":
        left = [(cx - 20, 45), (cx - 20, 36), (cx - 14, 28), (cx - 10, 16), (cx - 5, 9)]
    else:
        left = [(cx - 20, 45), (cx - 20, 34), (cx - 14, 34), (cx - 14, 25), (cx - 8, 25), (cx - 8, 16), (cx - 4, 16), (cx - 4, 9)]
    poly = left + [(2 * cx - x, y) for x, y in reversed(left)]
    d.polygon(poly, fill=wall)
    d.line(poly, fill=INK, width=3)
    d.line(poly, fill=WHITE, width=1)
    name_board(d, cx, 42, text)
    for i, x in enumerate(range(6, 78, 6)):
        d.rectangle((x, 55, min(77, x + 6), 61), fill=awning if i % 2 == 0 else WHITE, outline=INK)
    return img, d


def food_market():
    """The covered food market: cheese and herring in the windows, a cheese over the door."""
    img, d = shop_front((255, 232, 168), (TILES, TILES_DARK), TILES, "FOOD")
    d.ellipse((34, 20, 48, 34), fill=CHEESE, outline=INK)
    d.polygon([(41, 27), (48, 23), (48, 31)], fill=GOLD_DARK, outline=INK)
    for x in (11, 51):
        d.rectangle((x, 65, x + 21, 80), fill=WINDOW_LIT, outline=INK)
        d.line((x + 1, 73, x + 20, 73), fill=WOOD_DARK)
    for x, y in ((13, 67), (22, 67), (17, 74), (25, 74)):
        d.ellipse((x, y, x + 6, y + 5), fill=CHEESE, outline=INK)
    for x, y in ((53, 68), (62, 68), (57, 75), (65, 75)):
        d.ellipse((x, y, x + 6, y + 3), fill=(168, 176, 196), outline=INK)
    door(d, 42, 88, 13, 22)
    return img


def clothes_shop():
    """The Republic's outfitter: navy and gold in one window, Dijkhaven's tulip yellow in the other."""
    img, d = shop_front((252, 246, 228), (NAVY, NAVY_DARK), NAVY_LIGHT, "CLOTHES", "step")
    d.ellipse((37, 21, 45, 29), fill=GOLD, outline=INK)
    d.rectangle((39, 29, 43, 37), fill=TILES, outline=INK)     # a reel of thread
    for x, c, trim in ((11, NAVY, GOLD), (51, CHEESE, TILES)):
        d.rectangle((x, 64, x + 21, 81), fill=WINDOW_LIGHT, outline=INK)
        d.polygon([(x + 7, 67), (x + 14, 67), (x + 18, 71), (x + 15, 73), (x + 15, 79), (x + 6, 79), (x + 6, 73), (x + 3, 71)], fill=c, outline=INK)
        d.line((x + 10, 68, x + 10, 78), fill=trim)
        d.line((x + 7, 76, x + 14, 76), fill=trim)
    door(d, 42, 88, 13, 22, NAVY)
    return img


def gift_shop():
    """Mašnica's gift-wrapping shop (DijkhavenWorld, the headhunter's front): a canal house tied
    up like a present, a ribbon down the front and across it, a bow on the gable, wrapped boxes in
    the window."""
    ribbon, knot = (222, 52, 60), (150, 30, 40)
    img = canal_house(32, 3, "step", (236, 226, 246), ROOFS[2], ribbon)
    d = ImageDraw.Draw(img)
    w, h = img.size
    bs = h - 3
    cx = w // 2
    for x in (cx - 1, cx):                                        # the ribbon down the front
        d.line((x, bs - 66, x, bs - 24), fill=ribbon)
    d.line((5, bs - 45, w - 6, bs - 45), fill=ribbon)             # and across it
    d.line((5, bs - 44, w - 6, bs - 44), fill=knot)
    d.polygon([(cx, bs - 70), (cx - 9, bs - 76), (cx - 9, bs - 65)], fill=ribbon, outline=INK)
    d.polygon([(cx, bs - 70), (cx + 9, bs - 76), (cx + 9, bs - 65)], fill=ribbon, outline=INK)
    d.rectangle((cx - 2, bs - 72, cx + 2, bs - 68), fill=knot, outline=INK)
    for x, y, c, band in ((8, bs - 11, (90, 120, 220), GOLD), (12, bs - 13, (60, 150, 90), ribbon),
                          (16, bs - 10, GOLD, (90, 120, 220))):   # presents in the window
        d.rectangle((x, y, x + 4, bs - 6), fill=c, outline=INK)
        d.line((x + 2, y, x + 2, bs - 6), fill=band)
    name_board(d, cx, bs - 36, "GIFTS", rim=ribbon)
    return img


def forge():
    """The smith by the engine works: brick, a chimney, the open hearth and an anvil outside."""
    img, d = shop_front(BRICK, (SLATE, SLATE_DARK), COPPER, "FORGE", "step")
    d.rectangle((62, 4, 72, 34), fill=BRICK_DARK, outline=INK)
    d.rectangle((60, 2, 74, 7), fill=STONE_DARK, outline=INK)
    d.line([(37, 24), (45, 32)], fill=WOOD, width=2)           # hammer over the door
    d.rectangle((35, 21, 41, 25), fill=(168, 176, 196), outline=INK)
    d.rectangle((50, 64, 73, 87), fill=INK)
    d.polygon([(53, 86), (55, 73), (58, 79), (61, 68), (65, 78), (69, 72), (71, 86)], fill=(232, 98, 44))
    d.polygon([(57, 86), (59, 79), (62, 75), (65, 81), (67, 86)], fill=CHEESE)
    d.rectangle((9, 65, 27, 78), fill=WINDOW_LIT, outline=INK)
    d.line((13, 68, 13, 77), fill=(118, 126, 150), width=2)    # a sword and a shield for sale
    d.line((11, 74, 16, 74), fill=INK)
    d.ellipse((18, 68, 25, 76), fill=NAVY, outline=INK)
    door(d, 38, 88, 13, 22)
    d.polygon([(3, 78), (19, 78), (15, 82), (13, 82), (14, 88), (7, 88), (8, 82), (5, 82)], fill=(118, 126, 150), outline=INK)
    return img


def notice_board():
    """The town's notice board: the Republic's warning about the Lastans."""
    img, d = canvas(34, 34)
    for x in (4, 27):
        d.rectangle((x, 4, x + 2, 33), fill=WOOD_DARK, outline=INK)
    d.rectangle((1, 5, 32, 25), fill=WOOD, outline=INK)
    d.polygon([(0, 6), (16, 0), (33, 6)], fill=NAVY, outline=INK)
    d.rectangle((4, 8, 14, 22), fill=WHITE, outline=INK)
    d.rectangle((7, 11, 11, 15), fill=(220, 167, 120), outline=INK)
    d.line((6, 18, 12, 18), fill=TILES)
    d.line((6, 20, 12, 20), fill=INK)
    d.rectangle((18, 9, 29, 15), fill=WHITE, outline=INK)
    d.rectangle((19, 17, 27, 23), fill=CHEESE, outline=INK)
    return img


# ---------- small things ----------

def willow():
    img, d = canvas(44, 50)
    d.rectangle((19, 24, 24, 48), fill=WOOD, outline=INK)
    d.ellipse((2, 2, 41, 34), fill=(118, 180, 80), outline=INK)
    for x, y in ((3, 38), (9, 43), (15, 38), (27, 40), (33, 44), (38, 37)):
        d.rectangle((x - 2, 20, x + 2, y), fill=(118, 180, 80))
        d.line((x + 3, 24, x + 3, y), fill=LEAF_DARK)
        d.point((x, y + 1), fill=INK)
    d.ellipse((7, 5, 28, 20), fill=(174, 218, 106))
    return img


def tulip_row(w, color):
    img, d = canvas(w, 13)
    d.rectangle((0, 8, w - 1, 11), fill=LEAF_DARK)
    for x in range(1, w - 3, 6):
        d.line((x + 2, 4, x + 2, 10), fill=LEAF)
        d.line((x, 7, x + 1, 9), fill=LEAF)
        d.rectangle((x, 1, x + 3, 5), fill=color)
        d.line((x, 5, x + 3, 5), fill=dark(color, 0.72))
        d.point((x + 1, 1), fill=light(color))
    return img


def blossom(color):
    """A fruit tree in flower."""
    img, d = canvas(32, 46)
    d.rectangle((13, 26, 18, 44), fill=WOOD, outline=INK)
    d.ellipse((1, 1, 30, 30), fill=color, outline=INK)
    d.arc((2, 2, 29, 29), 20, 120, fill=dark(color, 0.84), width=3)
    d.ellipse((5, 4, 20, 18), fill=light(color, 0.5))
    for x, y in ((9, 21), (15, 25), (21, 19), (24, 12), (17, 15)):
        d.rectangle((x, y, x + 1, y + 1), fill=WHITE)
    return img


def bunting(length, sag=9):
    """A string of paper flags between two poles."""
    img, d = canvas(length, 46)
    for x in (0, length - 2):
        d.rectangle((x, 2, x + 1, 45), fill=INK)
    line = [(x, 4 + sag * 4 * (x / length) * (1 - x / length)) for x in range(0, length, 2)]
    d.line(line, fill=INK)
    for i, k in enumerate(range(2, len(line) - 4, 5)):
        x, y = line[k]
        d.polygon([(x, y), (x + 7, y), (x + 3, y + 8)], fill=TULIPS[(0, 3, 1, 4, 5)[i % 5]], outline=INK)
    return img


def flower_tub(color):
    img, d = canvas(18, 14)
    for x in range(2, 16, 4):
        d.line((x + 1, 4, x + 1, 8), fill=LEAF_DARK)
        d.rectangle((x, 1, x + 2, 4), fill=color)
    d.rectangle((1, 7, 16, 13), fill=WOOD, outline=INK)
    return img


def stall(color, goods):
    img, d = canvas(44, 40)
    d.rectangle((4, 18, 40, 38), fill=WOOD, outline=INK)
    d.rectangle((5, 18, 39, 23), fill=WOOD_DARK)
    for i, x in enumerate(range(2, 42, 8)):
        d.rectangle((x, 5, x + 8, 15), fill=color if i % 2 == 0 else WHITE, outline=INK)
    if goods == "cheese":
        for x in (7, 18, 29):
            d.ellipse((x, 18, x + 9, 27), fill=CHEESE, outline=INK)
            d.line((x + 2, 21, x + 6, 21), fill=light(CHEESE, 0.5))
    elif goods == "tulips":
        for i, x in enumerate(range(6, 38, 5)):
            d.line((x + 1, 22, x + 1, 27), fill=LEAF)
            d.rectangle((x, 18, x + 3, 22), fill=TULIPS[i % len(TULIPS)])
    else:
        for x in (8, 18, 28):
            d.ellipse((x, 20, x + 8, 25), fill=(168, 176, 196), outline=INK)
            d.point((x + 2, 22), fill=INK)
    return img


def fountain():
    """The market fountain: a stone basin and the Republic's gold triangle on a column."""
    img, d = canvas(64, 52)
    d.ellipse((0, 20, 63, 51), fill=STONE_SHADE, outline=INK)
    d.ellipse((5, 23, 58, 45), fill=(120, 170, 190), outline=STONE_DARK)
    d.ellipse((12, 27, 28, 34), fill=(190, 218, 226))
    d.rectangle((28, 14, 35, 36), fill=STONE, outline=INK)
    d.polygon([(22, 15), (32, 0), (41, 15)], fill=GOLD, outline=INK)
    return img


def bicycle(color):
    img, d = canvas(20, 14)
    for x in (1, 11):
        d.ellipse((x, 5, x + 7, 12), outline=INK)
    d.line([(4, 8), (8, 4), (13, 4), (15, 8)], fill=color, width=1)
    d.line([(8, 4), (10, 8), (13, 4)], fill=color)
    d.line((7, 2, 9, 2), fill=INK)
    d.line((13, 1, 15, 1), fill=INK)
    d.line((13, 1, 13, 4), fill=INK)
    return img


def barrel():
    img, d = canvas(14, 18)
    d.rectangle((1, 2, 12, 17), fill=WOOD, outline=INK)
    d.ellipse((1, 0, 12, 5), fill=PLANK, outline=INK)
    for y in (8, 13):
        d.line((1, y, 12, y), fill=INK)
    return img


def crate():
    img, d = canvas(20, 18)
    d.rectangle((0, 3, 19, 17), fill=PLANK, outline=INK)
    d.line((1, 4, 18, 16), fill=WOOD_DARK)
    d.rectangle((0, 0, 19, 5), fill=light(PLANK, 0.2), outline=INK)
    return img


def table():
    img, d = canvas(34, 22)
    for x in (2, 26):
        d.rectangle((x, 11, x + 6, 20), fill=WOOD_DARK, outline=INK)
    d.rectangle((15, 10, 18, 21), fill=WOOD_DARK, outline=INK)
    d.ellipse((6, 4, 27, 14), fill=PLANK, outline=INK)
    for x in (11, 19):
        d.rectangle((x, 2, x + 3, 7), fill=GOLD, outline=INK)
        d.line((x + 1, 2, x + 2, 2), fill=WHITE)
    return img


def parasol(color):
    img, d = canvas(40, 42)
    d.rectangle((19, 12, 20, 41), fill=INK)
    d.pieslice((1, 1, 38, 31), 180, 360, fill=color, outline=INK)
    d.pieslice((10, 1, 29, 31), 180, 360, fill=WHITE, outline=INK)
    d.line((1, 16, 38, 16), fill=INK)
    return img


def crane():
    """A wooden treadwheel crane, the harbour's pride."""
    img, d = canvas(84, 96)
    bs = 92
    d.line([(44, 24), (6, 4)], fill=INK, width=6)
    d.line([(44, 24), (6, 4)], fill=PLANK, width=4)
    d.line((8, 6, 8, 54), fill=INK)
    d.rectangle((1, 54, 15, 66), fill=PLANK, outline=INK)
    d.line((1, 54, 15, 66), fill=WOOD_DARK)
    box(d, (34, 30, 74, bs), WOOD)
    for x in range(42, 74, 8):
        d.line((x, 31, x, bs - 1), fill=WOOD_DARK)
    d.polygon([(29, 32), (40, 12), (68, 12), (79, 32)], fill=TILES, outline=INK)
    for y in (18, 24):
        d.line((36, y, 72, y), fill=TILES_DARK)
    d.ellipse((38, 42, 70, 74), fill=PLANK, outline=INK)
    d.ellipse((43, 47, 65, 69), fill=WOOD_DARK, outline=INK)
    for i in range(4):
        a = i * math.pi / 4
        d.line((54 - math.cos(a) * 13, 58 - math.sin(a) * 13, 54 + math.cos(a) * 13, 58 + math.sin(a) * 13), fill=PLANK)
    return img


def barge(hull, cargo):
    img, d = canvas(72, 44)
    d.rectangle((44, 14, 62, 26), fill=WHITE, outline=INK)
    d.rectangle((42, 11, 64, 15), fill=TILES, outline=INK)
    d.rectangle((48, 18, 52, 22), fill=WINDOW, outline=INK)
    d.rectangle((55, 18, 59, 22), fill=WINDOW, outline=INK)
    for x in range(12, 40, 8):
        if cargo == "tulips":
            d.rectangle((x, 21, x + 7, 27), fill=WOOD, outline=INK)
            d.rectangle((x + 1, 17, x + 2, 20), fill=TULIPS[x // 8 % 6])
            d.rectangle((x + 5, 17, x + 6, 20), fill=TULIPS[(x // 8 + 2) % 6])
        else:
            d.ellipse((x, 18, x + 8, 27), fill=CHEESE, outline=INK)
    d.polygon([(1, 22), (8, 26), (62, 26), (70, 20), (64, 38), (10, 38)], fill=hull, outline=INK)
    d.line([(7, 29), (65, 29)], fill=WHITE)
    d.line((12, 40, 60, 40), fill=WATER_LIGHT)
    return img


def coil():
    """An engine coil from the works: copper wound on an iron core, standing on a pallet."""
    img, d = canvas(26, 32)
    d.rectangle((1, 26, 24, 31), fill=WOOD, outline=INK)
    d.rectangle((10, 0, 15, 4), fill=(168, 176, 196), outline=INK)
    d.rectangle((4, 3, 21, 26), fill=(196, 116, 64), outline=INK)
    for y in range(7, 25, 4):
        d.line((5, y, 20, y), fill=(146, 80, 48))
    d.line((7, 5, 7, 24), fill=(232, 160, 96))
    d.rectangle((2, 3, 23, 6), fill=(118, 126, 150), outline=INK)
    d.rectangle((2, 23, 23, 26), fill=(118, 126, 150), outline=INK)
    return img


def clog_boat():
    """A wooden shoe somebody rows: the city's joke."""
    img, d = canvas(34, 20)
    d.polygon([(1, 5), (5, 8), (12, 7), (17, 4), (31, 4), (32, 14), (28, 17), (8, 17), (3, 12)], fill=CHEESE, outline=INK)
    d.ellipse((17, 3, 31, 9), fill=WOOD_DARK, outline=INK)
    d.line((8, 12, 14, 11), fill=TULIPS[0], width=2)
    d.line((6, 18, 28, 18), fill=WATER_LIGHT)
    return img


def ducks():
    img, d = canvas(48, 14)
    duck(d, 9, 6)
    for x in (24, 33, 42):
        d.ellipse((x, 6, x + 5, 10), fill=CHEESE, outline=INK)
        d.point((x - 1, 7), fill=TULIPS[5])
    return img


def across(length):
    """A stone bridge running east to west."""
    img, d = canvas(length, 50)
    d.rectangle((0, 10, length - 1, 40), fill=STREET, outline=INK)
    for x in range(8, length, 8):
        d.line((x, 11, x, 39), fill=PAVE)
    d.rectangle((0, 38, length - 1, 49), fill=STONE_SHADE, outline=INK)
    n = max(1, (length - 16) // 34)
    for i in range(n):
        cx = 8 + (length - 16) * (i + 0.5) / n
        d.pieslice((cx - 13, 41, cx + 13, 60), 180, 360, fill=WATER_DARK, outline=INK)
    for y in (4, 34):
        d.rectangle((0, y, length - 1, y + 6), fill=STONE, outline=INK)
        for x in range(12, length - 4, 12):
            d.line((x, y + 1, x, y + 5), fill=STONE_DARK)
        for x in (0, length - 9):
            d.rectangle((x, y - 4, x + 8, y + 7), fill=STONE, outline=INK)
    return img


def draw(length):
    """A white drawbridge running north to south, its balance beams up on a frame."""
    img, d = canvas(48, length + 30)
    top = 28
    d.rectangle((8, top, 39, top + length), fill=PLANK, outline=INK)
    for y in range(top + 5, top + length, 5):
        d.line((9, y, 38, y), fill=WOOD)
    for x in (7, 38):
        d.rectangle((x, top, x + 2, top + length), fill=WHITE, outline=INK)
    m = top + length // 2
    for x in (5, 38):
        d.rectangle((x, m - 38, x + 4, m + 4), fill=WHITE, outline=INK)
    d.rectangle((1, m - 42, 46, m - 36), fill=WHITE, outline=INK)
    d.line((7, m - 36, 7, top + 2), fill=INK)
    d.line((40, m - 36, 40, top + 2), fill=INK)
    d.line((9, m, 38, m), fill=INK)
    return img


# ---------- ground ----------

ISLANDS = {
    "crescent": [(236, 480), (246, 372), (318, 296), (420, 236), (552, 186), (768, 174), (948, 178), (974, 232), (928, 288),
                 (824, 294), (704, 280), (560, 310), (486, 376), (456, 462), (474, 552), (398, 602), (280, 590), (242, 546)],
    "market": [(500, 486), (522, 388), (592, 334), (697, 310), (828, 322), (922, 366), (964, 465), (912, 560), (822, 610),
               (732, 634), (596, 610), (508, 556)],
    "tavern": [(280, 716), (290, 636), (404, 626), (553, 644), (687, 654), (770, 626), (842, 640), (836, 732), (766, 824),
               (652, 872), (522, 880), (372, 838), (300, 796)],
    "works": [(1010, 280), (1062, 202), (1184, 212), (1300, 264), (1364, 350), (1334, 470), (1360, 600), (1306, 694),
              (1210, 770), (1096, 794), (992, 836), (884, 822), (890, 700), (950, 634), (1070, 596), (1086, 552), (1000, 512), (980, 440)],
}
# the ring canal's outer bank; outside it is polder
RING = [(204, 486), (214, 356), (292, 268), (400, 204), (540, 152), (770, 140), (990, 142), (1190, 170), (1328, 236),
        (1406, 346), (1378, 470), (1404, 606), (1342, 724), (1244, 832), (1120, 884), (1000, 926), (890, 962), (850, 1030),
        (770, 1030), (772, 930), (700, 912), (520, 922), (356, 876), (262, 814), (240, 716), (252, 620), (214, 560)]
DYKE_Y = 74        # the crest of the sea dyke
LOCK = (984, 1052)
STREETS = [
    ([(236, 498), (340, 500), (400, 486), (480, 486)], 30),
    ([(356, 590), (352, 480), (404, 390), (500, 312), (620, 262), (790, 256), (900, 262)], 28),
    ([(500, 486), (600, 496), (830, 490), (960, 452)], 30),
    ([(680, 630), (690, 540)], 26), ([(810, 330), (800, 440), (770, 490)], 26),
    ([(356, 630), (352, 740), (420, 782), (600, 780), (700, 744), (840, 736)], 28),
    ([(680, 650), (684, 750)], 26),
    ([(980, 456), (1130, 448), (1240, 460), (1350, 462)], 30),
    ([(1142, 210), (1110, 300), (1112, 400), (1130, 450), (1220, 500), (1246, 590), (1180, 706), (1040, 734), (890, 736)], 28),
]
ROADS = [([(-10, 548), (90, 532), (160, 506), (216, 500)], 26), ([(1384, 462), (1450, 476), (1550, 462)], 26),
         ([(-10, 870), (150, 866), (270, 892), (400, 946), (560, 976), (640, 1034)], 20)]
DITCHES = [[(-10, 270), (110, 284), (232, 296)], [(-10, 612), (110, 606), (246, 640)], [(196, 1034), (226, 930), (290, 836)],
           [(1390, 300), (1550, 262)], [(1378, 700), (1460, 716), (1550, 712)], [(1180, 1034), (1166, 830)]]
# tulip beds: x, y of the first row, row width, rows
BEDS = [(20, 176, 96, 6), (128, 176, 72, 6), (14, 660, 84, 7), (110, 660, 84, 7), (14, 916, 90, 6), (116, 916, 72, 6),
        (430, 984, 84, 3), (640, 950, 96, 4), (910, 960, 96, 4), (1016, 960, 96, 4), (1216, 850, 96, 9), (1322, 850, 96, 9),
        (1428, 850, 96, 9), (1428, 330, 96, 6), (1420, 520, 96, 9)]


def smooth(points, steps=2):
    p = points
    for _ in range(steps):
        p = [(a + (c - a) * t, b + (e - b) * t) for (a, b), (c, e) in zip(p, p[1:] + p[:1]) for t in (0.25, 0.75)]
    return p


def mask_of(points):
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).polygon(smooth(points), fill=255)
    return m


def checker(a, b):
    img = Image.new("RGB", (W, H), a)
    d = ImageDraw.Draw(img)
    for ty in range(0, H, TILE):
        for tx in range(0, W, TILE):
            if not (tx // TILE * 7 + ty // TILE * 3) % 5:
                d.rectangle((tx, ty, tx + TILE - 1, ty + TILE - 1), fill=b)
    return img


def outline(img, mask):
    img.paste(INK, (0, 0), ImageChops.subtract(mask.filter(ImageFilter.MaxFilter(3)), mask))


# little town gardens: centre and radii
GARDENS = [(284, 556, 34, 24), (270, 410, 26, 16), (548, 282, 34, 14), (934, 222, 24, 22), (636, 604, 40, 12), (770, 602, 40, 12),
           (930, 496, 20, 22), (326, 700, 26, 44), (650, 800, 24, 18), (1052, 512, 34, 28), (1326, 390, 22, 46),
           (1316, 500, 26, 16), (1190, 640, 44, 18), (1184, 748, 40, 16), (1062, 250, 22, 26), (780, 776, 24, 18), (390, 412, 34, 16)]
ISLAND_MASKS = {k: mask_of(p) for k, p in ISLANDS.items()}
LAND = Image.new("L", (W, H), 0)
for _m in ISLAND_MASKS.values():
    LAND = ImageChops.lighter(LAND, _m)


def ground():
    r = random.Random(4)
    img = checker(GRASS, GRASS_2)
    d = ImageDraw.Draw(img)
    for _ in range(900):
        x, y = r.randrange(W), r.randrange(DYKE_Y, H)
        d.line((x, y, x + 1, y - 2), fill=GRASS_LIGHT)
    for path in DITCHES:
        p = wobble(path, amount=3, seed=len(path))
        d.line(p, fill=INK, width=12, joint="curve")
        d.line(p, fill=WATER, width=9, joint="curve")
    for i, (path, width) in enumerate(ROADS):
        p = wobble(path, amount=width / 8, seed=40 + i)
        d.line(p, fill=ROAD_DARK, width=width + 6, joint="curve")
        d.line(p, fill=ROAD, width=width, joint="curve")
    for x, y, w, n in BEDS:
        d.rectangle((x - 5, y - 12, x + w + 4, y + (n - 1) * 15 + 5), fill=SOIL, outline=dark(SOIL))
    # the sea, and the dyke that holds it back
    d.rectangle((0, 0, W, DYKE_Y), fill=WATER)
    crest = wobble([(0, DYKE_Y), (400, DYKE_Y - 6), (800, DYKE_Y + 4), (1536, DYKE_Y - 2)], amount=2, step=40, seed=3)
    d.polygon(crest + [(W, 128), (0, 128)], fill=DYKE_FACE)
    for y in (96, 112):
        d.line((0, y, W, y), fill=DYKE_DARK)
    for _ in range(260):
        x, y = r.randrange(W), r.randrange(90, 126)
        d.line((x, y, x + 1, y - 2), fill=GRASS_LIGHT)
    d.line((0, 128, W, 128), fill=INK)
    d.line(crest, fill=INK, width=18, joint="curve")
    d.line(crest, fill=ROAD, width=14, joint="curve")
    d.line([(x, y - 6) for x, y in crest], fill=STONE_SHADE, width=3, joint="curve")
    # the ring canal and the lock channel
    ring = mask_of(RING)
    ImageDraw.Draw(ring).rectangle((LOCK[0], 0, LOCK[1], 200), fill=255)
    outline(img, ring)
    img.paste(WATER, (0, 0), ring)
    bank = ImageChops.subtract(ring, ImageChops.offset(ring, 0, 6))
    img.paste(QUAY_DARK, (0, 0), bank)
    img.paste(WATER, (LOCK[0] - 2, 0, LOCK[1] + 3, 62))
    img.paste(WATER, (LOCK[0], 0, LOCK[1] + 1, 90))
    for x in (LOCK[0], LOCK[1]):
        d.line((x, 60, x, 150), fill=INK)
    # the islands: a brick quay wall under each, then the paving
    wall = ImageChops.lighter(LAND, ImageChops.offset(LAND, 0, 5))
    wall = ImageChops.lighter(wall, ImageChops.offset(LAND, 0, 10))
    outline(img, wall)
    img.paste(QUAY, (0, 0), wall)
    img.paste(QUAY_DARK, (0, 0), ImageChops.subtract(wall, ImageChops.lighter(LAND, ImageChops.offset(LAND, 0, 5))))
    img.paste(checker(PAVE, PAVE_2), (0, 0), LAND)
    streets = img.copy()
    s = ImageDraw.Draw(streets)
    for i, (x, y, rx, ry) in enumerate(GARDENS):
        plot = wobble_blob(x, y, rx, ry, 60 + i)
        s.polygon(plot, fill=GRASS, outline=DYKE_DARK)
        for _ in range(rx * ry // 70):
            a, b = x + r.randint(-rx // 2, rx // 2), y + r.randint(-ry // 2, ry // 2)
            s.line((a, b, a + 1, b - 2), fill=GRASS_LIGHT)
            c = TULIPS[r.randrange(6)]
            a, b = x + r.randint(-rx // 2, rx // 2), y + r.randint(-ry // 2, ry // 2)
            s.rectangle((a, b, a + 1, b + 1), fill=c)
    paths = [(wobble(p, amount=w / 9, seed=20 + i), w) for i, (p, w) in enumerate(STREETS)]
    for p, w in paths:
        s.line(p, fill=PAVE_DARK, width=w + 4, joint="curve")
    for p, w in paths:
        s.line(p, fill=STREET, width=w, joint="curve")
    s.ellipse((606, 432, 822, 566), fill=STREET, outline=PAVE_DARK, width=2)
    s.ellipse((636, 450, 792, 548), outline=PAVE_2, width=2)
    img.paste(streets, (0, 0), LAND)
    coping = ImageChops.subtract(LAND, LAND.filter(ImageFilter.MinFilter(7)))
    img.paste(STONE_SHADE, (0, 0), coping)
    img.paste(INK, (0, 0), ImageChops.subtract(LAND, LAND.filter(ImageFilter.MinFilter(3))))
    for _ in range(1300):
        x, y = r.randrange(W), r.randrange(180, 880)
        if img.getpixel((x, y)) in (PAVE, PAVE_2, STREET):
            d.point((x, y), fill=PAVE_DARK)
    for _ in range(620):
        x, y = r.randrange(4, W - 16), r.randrange(4, H)
        n = r.randint(5, 11)
        if all(img.getpixel((x + k, y)) == WATER for k in range(-3, n + 4, 2)):
            d.line((x, y, x + n, y), fill=r.choice((WATER_DARK, WATER_DARK, WATER_LIGHT)))
    return img.convert("RGBA")


def deck(img, b):
    d = ImageDraw.Draw(img)
    x0, y0, x1, y1 = b
    d.rectangle((x0, y1, x1, y1 + 10), fill=WOOD_DARK, outline=INK)
    for x in range(x0 + 8, x1, 26):
        d.rectangle((x, y1 + 2, x + 5, y1 + 16), fill=WOOD, outline=INK)
    d.rectangle(b, fill=PLANK, outline=INK)
    for y in range(y0 + 6, y1, 6):
        d.line((x0 + 1, y, x1 - 1, y), fill=WOOD)


# ---------- the town ----------

def spans(x, y, horizontal):
    """The water between two banks around (x, y), so every bridge reaches both of them."""
    ring = mask_of(RING)
    solid = lambda px, py: LAND.getpixel((px, py)) or not ring.getpixel((px, py))
    a = b = x if horizontal else y
    while not (solid(a, y) if horizontal else solid(x, a)):
        a -= 1
    while not (solid(b, y) if horizontal else solid(x, b)):
        b += 1
    return a, b


def town():
    """The ground (with the decks and bridges on it) and everything standing on it, as
    [foot, sprite, left, label, flat, solid]. flat: True lies on the ground or floats, "air" hangs
    overhead. solid: how deep its base blocks the way (0: nothing), for build_dijkhaven_world.py;
    None: a person."""
    rng.seed(75)
    img = ground()
    deck(img, (384, 806, 610, 868))
    deck(img, (910, 790, 1120, 856))
    for x in (934, 1006, 1078):
        deck(img, (x, 856, x + 24, 902 if x != 1006 else 890))
    sprites = []

    def put(sprite, cx, foot, label=None, flat=False, solid=6):
        if sprite is not None:
            sprites.append((foot, sprite, int(cx - sprite.width / 2), label, flat, 0 if flat else solid))

    def keep_dice(houses):
        """The door colours of houses a shop replaced: the trees after them stay as approved."""
        for _ in range(houses):
            rng.choice((0, 1, 2))

    def row(x, foot, specs, slope=0):
        """Houses wall to wall, the way a canal row stands."""
        for width, floors, gable, wall, roof, *more in specs:
            house = canal_house(width, floors, gable, WALLS[wall], ROOFS[roof], *more)
            put(house, x + house.width / 2, foot, solid=house.height * 2 // 3)
            x += width - 1
            foot += slope

    # bridges lie flat: people and houses are drawn over them
    for x, y in ((220, 500), (488, 486), (972, 456), (864, 738), (1366, 462)):
        a, b = spans(x, y, True)
        img.alpha_composite(across(b - a + 20), (a - 10, y - 26))
    draws = []
    for x, y in ((356, 612), (680, 644), (810, 302), (560, 166), (1142, 188)):
        a, b = spans(x, y, False)
        draws.append((x, b + 8, draw(b - a + 16)))
    for x, foot, s in draws:
        img.alpha_composite(s, (x - 24, foot - s.height))

    # north: the dyke, the mills on it and the sea locks
    for x, a, s in ((250, .5, .76), (470, .9, .76), (720, .3, .76), (1230, .7, .76), (1420, .2, .76)):
        put(mill(a, s, rng.choice([BRICK, BROWN, (244, 226, 188)])), x, 97)
    put(lock_gate(LOCK[1] - LOCK[0] + 1), 1018, 88)
    put(lock_gate(LOCK[1] - LOCK[0] + 1), 1018, 136, "SEA LOCKS")
    put(lock_tower(), 970, 140)
    put(lock_tower(), 1067, 140)

    # west: the gate and Mill Lane
    put(gatehouse(), 300, 474, "WEST GATE", solid=56)
    put(police_post(), 412, 470, solid=40)
    row(262, 368, [(36, 3, "step", 2, 1), (38, 3, "bell", 0, 0)], -14)
    row(338, 332, [(34, 3, "neck", 4, 1), (38, 2, "spout", 1, 0)], -14)
    row(394, 574, [(38, 2, "bell", 5, 1, TILES), (30, 2, "step", 3, 0)])
    put(mill(.78, 1.15, (244, 226, 188), TILES, MILL_LANE_SAILS), 484, 284, "MILL LANE", solid=18)
    row(588, 232, [(38, 3, "step", 1, 1), (34, 2, "bell", 6, 0), (40, 3, "neck", 2, 1), (34, 3, "spout", 3, 2),
                   (44, 2, "bell", 0, 0, NAVY), (34, 3, "step", 4, 1)])
    put(chapel(), 894, 246, "CHAPEL", solid=60)

    # the market square
    put(town_hall(), 706, 436, "TOWN HALL", solid=96)
    keep_dice(1)
    put(food_market(), 566, 430, solid=54)
    keep_dice(1)
    put(clothes_shop(), 872, 428, solid=54)
    put(gift_shop(), 909 + 20, 428, solid=69)          # where a plain house stood, as solid as it was
    keep_dice(1)
    put(notice_board(), 588, 456)
    row(532, 584, [(36, 2, "spout", 6, 0), (38, 3, "neck", 2, 1), (34, 2, "bell", 0, 2, NAVY)])
    row(806, 580, [(40, 2, "step", 1, 1, TILES), (36, 3, "bell", 4, 0)])
    put(fountain(), 714, 522, "MARKET SQUARE", solid=26)
    for x, y, c, g in ((634, 478, GOLD_DARK, "cheese"), (650, 548, TILES, "tulips"), (786, 540, COPPER, "herring"), (806, 480, TILES, "cheese")):
        put(stall(c, g), x, y, solid=16)

    # the tavern island
    put(tavern(), 486, 776, "TAVERN DE NATTE EEND", solid=76)
    row(588, 726, [(40, 2, "bell", 2, 1), (34, 3, "step", 6, 0)])
    row(716, 718, [(34, 3, "neck", 1, 2), (40, 2, "spout", 5, 1, NAVY), (32, 3, "bell", 3, 0)])
    row(640, 838, [(38, 2, "step", 4, 0), (36, 3, "bell", 0, 1)])
    for x, y in ((430, 838), (496, 856), (560, 836)):
        put(table(), x, y)
    for x, y, c in ((430, 834, TILES), (560, 832, NAVY_LIGHT)):
        put(parasol(c), x, y - 4)
    for x, y in ((392, 780), (404, 786), (590, 778)):
        put(barrel(), x, y)

    # the east: engine works, the workers' rows, the harbour
    put(engine_works(), 1220, 392, "ENGINE WORKS", solid=84)
    for x, y in ((1052, 300), (1080, 304), (1060, 326), (1146, 414), (1172, 418)):
        put(coil(), x, y)
    keep_dice(2)
    put(forge(), 1046, 424, solid=54)
    row(1270, 594, [(38, 3, "bell", 5, 1), (34, 2, "neck", 6, 0)])
    row(1124, 580, [(34, 2, "step", 3, 2), (38, 3, "spout", 2, 1), (34, 2, "bell", 0, 0)])
    row(952, 712, [(38, 2, "neck", 4, 0), (34, 3, "step", 2, 1), (40, 2, "bell", 1, 2, TILES), (36, 3, "spout", 3, 0), (36, 2, "step", 5, 1)])
    row(1216, 700, [(36, 3, "bell", 0, 1), (36, 2, "step", 7, 0)])
    put(crane(), 966, 826, "HARBOUR", solid=34)
    put(crane(), 1088, 820, solid=34)
    for x, y in ((1010, 822), (1032, 826), (1021, 812), (1046, 808), (1296, 424), (1318, 420), (1306, 410)):
        put(crate(), x, y)
    for x, y in ((1122, 768), (1136, 772), (1286, 434), (930, 834)):
        put(barrel(), x, y)

    # polder: beds, mills, cows, the landing
    for x, y, w, n in BEDS:
        first = rng.randrange(len(TULIPS))
        for i in range(n):
            put(tulip_row(w, TULIPS[(first + i // 2) % len(TULIPS)]), x + w / 2, y + i * 15, flat=True)
    for x, y, a in ((230, 790, .2), (380, 1008, .6), (1140, 940, .35), (1476, 660 + 90, .7), (1360, 262, .5)):
        put(mill(a, .95, rng.choice([BRICK, BROWN, (244, 226, 188)]), rng.choice([SLATE, TILES])), x, y)
    for x, y in ((40, 322), (76, 340), (150, 330), (1420, 780), (1456, 800), (1500, 776), (40, 816), (170, 346)):
        put(cow(), x, y)
    put(lasta(), 100, 496, "LANDING (the Lasta)", solid=30)

    for x, y in ((258, 420), (372, 412), (470, 340), (552, 280), (850, 246), (940, 230), (268, 566), (524, 470), (930, 500),
                 (650, 600), (760, 600), (320, 690), (640, 790), (780, 770), (1040, 480), (1064, 520), (1320, 520), (1330, 380),
                 (1170, 746)):
        near = rng.random()
        put(blossom((250, 164, 190)) if near < 0.34 else blossom((255, 190, 92)) if near < 0.46 else tree(), x, y)
    for x, y, n in ((716, 596, 84), (560, 500, 96), (866, 500, 96), (470, 846, 96), (430, 500, 60), (700, 282, 100), (1170, 474, 110), (1010, 760, 100)):
        put(bunting(n), x, y, flat="air")
    for x, y in ((30, 420), (184, 420), (30, 600), (190, 600), (300, 260 - 20), (210, 330), (260, 850), (322, 920), (560, 960),
                 (880, 1010), (1236, 172), (1310, 196), (1500, 210), (1440, 240), (1400, 690), (1190, 880), (330, 770)):
        put(willow(), x, y)
    for x, y in ((330, 470), (446, 420), (610, 288), (790, 288), (620, 440), (800, 448), (630, 570), (790, 566), (380, 700),
                 (610, 800), (740, 780), (930, 722), (1080, 470), (1200, 480), (1150, 740), (1290, 480), (1100, 260)):
        put(lantern_post(), x, y)
    for i, (x, y) in enumerate(((272, 480), (330, 484), (560, 256), (690, 258), (640, 446), (774, 446), (690, 590), (726, 590),
                                (420, 780), (548, 782), (880, 540), (1140, 400), (1300, 400), (1010, 740), (1230, 720))):
        put(flower_tub(TULIPS[i % len(TULIPS)]), x, y)
    for i, (x, y) in enumerate(((410, 500 - 24), (662, 248), (536, 444), (842, 446), (1050, 440), (1180, 598), (1110, 730), (606, 742))):
        put(bicycle([TILES, NAVY, COPPER_DARK][i % 3]), x, y)
    for x, y, s in ((484, 432, clog_boat()), (992, 572, barge(COPPER_DARK, "cheese")), (812, 960, barge(TILES_DARK, "tulips")),
                    (560, 640, barge(BROWN_DARK, "cheese")), (1050, 186, clog_boat()), (840, 40, barge(TILES_DARK, "cheese")),
                    (330, 44, barge(NAVY, "tulips")), (1386, 560, clog_boat()), (940, 610, ducks()), (700, 900, ducks()),
                    (1200, 826, ducks()), (960, 330, ducks())):
        put(s, x, y, flat=True)

    # people, at the size they have in the game
    for i, name in enumerate(("player_blue.png", "smokva/donat.png", "skamp/opto.png", "iskra/npcs/veki.png")):
        put(load_sprite(ROOT / "assets/art" / name), 58 + 22 * i, 546, solid=None)
    for x, y in ((244, 506), (356, 506), (440, 486), (652, 452), (760, 452)):
        put(police(), x, y, solid=None)
    folk = townsfolk() + base.npc_pool()
    for i, (x, y) in enumerate(((388, 520), (420, 392), (520, 312), (650, 272), (760, 268), (850, 276), (660, 500), (764, 506), (690, 556),
                                (742, 560), (610, 514), (850, 500), (820, 430), (410, 850), (450, 850), (514, 868), (580, 850), (400, 730),
                                (690, 744), (760, 756), (1010, 462), (1120, 440), (1180, 470), (1240, 540), (1210, 640), (1100, 748), (980, 752),
                                (1056, 836), (944, 878), (1090, 420), (600, 1004), (1180, 430), (540, 812), (364, 660))):
        put(folk[i % len(folk)], x, y, solid=None)

    return img, sprites


def build(labels=True):
    img, sprites = town()

    # nothing but a boat or a duck may stand in the water, and no boat on land
    for foot, s, x, label, flat, _solid in sprites:
        cx, y = min(W - 1, x + s.width // 2), min(H - 1, int(foot))
        wet = img.getpixel((cx, y))[:3] in (WATER, WATER_DARK, WATER_LIGHT)
        boat = (flat is True and s.height != 13) or s.width == LOCK[1] - LOCK[0] + 1   # the lock gates too
        if wet != boat:
            print("misplaced:", (cx, y), s.size, "in the water" if wet else "on land")
    signs = []
    for foot, s, x, label, flat, _solid in sorted(sprites, key=lambda t: t[0]):
        if not flat:
            shadow(img, x + 2, foot - 4, x + s.width - 2, foot + 4)
        img.alpha_composite(s, (max(0, x), max(0, int(foot - s.height))), (max(0, -x), max(0, int(s.height - foot))))
        if label:
            signs.append((x + s.width // 2, foot + 4, label))
    if labels:
        for x, y, label in signs:
            sign(img, x, y, label)
        for text, x, y in (("DIJKHAVEN", 60, 8), ("SEA DYKE", 610, 104), ("TULIP FIELDS", 1366, 990), ("TULIP FIELDS", 108, 270), ("PASTURE", 1456, 806)):
            sign(img, x, y, text, bg=GOLD, fg=INK)
    return img.convert("RGB")


def main():
    img = build()
    img.save(OUT / "dijkhaven_map.png")
    build(labels=False).save(OUT / "dijkhaven_map_clean.png")
    close = Image.new("RGB", (1300, 1240), INK)
    for i, (x, y) in enumerate(((560, 280), (340, 610))):
        close.paste(img.crop((x, y, x + 650, y + 308)).resize((1300, 616), Image.NEAREST), (0, i * 624))
    close.save(OUT / "dijkhaven_map_close.png")


if __name__ == "__main__":
    main()
