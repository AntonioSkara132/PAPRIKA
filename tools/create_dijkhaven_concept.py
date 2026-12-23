#!/usr/bin/python3
"""Concept sheet for Dijkhaven, a canal city of the New Republic on Nizina, a flat green planet
that lies below its own sea (Nizina is Croatian for lowland). The Lastans come here for a new
engine coil for the Lasta (docs/story/after_the_flagship.md, part 4), and BuboBrad burns it.

The look is a Dutch polder town:
- north: the grey sea, higher than the land, held back by the great sea dyke; windmills stand
  along the dyke, and the sluice gates where the Grand Canal meets the sea are the city's life
  (whoever holds them can drown it);
- the city inside its moat: rows of tall narrow brick canal houses with stepped, bell, neck
  and spout gables, white window frames and hoist beams, facing the canals; white drawbridges;
  linden trees along the quays;
- the middle: the market square (cheese, herring, tulips) under the Republic's town hall with
  its gold-triangle banners, and the old church tower;
- by the sluice: the pumping station with its chimney and the engine works, where the coils for
  the pumps are made (what Veki needs);
- south-west, on the canal: the tavern, Herberg De Natte Eend (the Wet Duck), with a terrace on
  posts over the water;
- west: the field where the Lasta lands, and the West Gate over the moat with a Republic
  checkpoint and the Police Fleet post;
- south: the harbour basin with barges, and outside the moat the tulip fields in stripes,
  pasture with ditches and more windmills.
Republic touches: gold-triangle banners, navy and gold police, posters on the gate.

Writes art/concepts/dijkhaven_concept.png (the city at 1x, the size people are drawn at, with
labels and a caption).
"""

from pathlib import Path
import math
import random
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
from create_otpornik_concept import INK, canvas, load_sprite  # noqa: E402
from create_bavarin_concept import lasta  # noqa: E402
from create_skamp_concept import person  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/dijkhaven_concept.png"
W, H = 1280, 896
CAPTION = 74

# ---------- palette ----------
SEA = (70, 98, 124)
SEA_DARK = (56, 80, 106)
FOAM = (196, 210, 214)
CANAL = (58, 90, 92)
CANAL_DARK = (44, 70, 74)
CANAL_LIGHT = (96, 132, 128)
GRASS = (96, 150, 70)
GRASS_LIGHT = (124, 174, 84)
GRASS_DARK = (70, 118, 56)
DYKE = (84, 136, 64)
DYKE_DARK = (62, 104, 52)
PAVE = (178, 150, 130)       # brick paving
PAVE_DARK = (148, 118, 100)
PAVE_LINE = (160, 132, 114)
QUAY = (120, 112, 110)
QUAY_LIGHT = (150, 142, 136)
BRICKS = [(150, 62, 44), (120, 50, 40), (170, 84, 52), (96, 50, 44), (136, 78, 60), (74, 52, 50)]
PLASTER = [(232, 226, 210), (214, 200, 168)]
WHITE = (240, 238, 230)
GLASS = (46, 56, 78)
GLASS_LIGHT = (150, 186, 208)
SHUTTER = (40, 92, 62)
SLATE = (66, 66, 80)
SLATE_LIGHT = (92, 92, 108)
WOOD = (122, 86, 56)
WOOD_LIGHT = (156, 116, 76)
WOOD_DARK = (84, 58, 40)
LEAF = (64, 120, 62)
LEAF_LIGHT = (96, 150, 76)
LEAF_DARK = (44, 88, 50)
TULIPS = [(212, 44, 52), (240, 196, 48), (232, 120, 168), (244, 240, 226), (142, 70, 160), (236, 120, 40)]
NAVY = (44, 52, 92)
NAVY_LIGHT = (70, 82, 132)
GOLD = (246, 200, 64)
GOLD_DARK = (178, 128, 34)
CHEESE = (240, 196, 72)
CHEESE_RED = (196, 60, 48)
SMOKE = (210, 210, 218)
LABEL = (236, 192, 56)
TEXT = (238, 228, 204)
BG = (40, 34, 58)


def shade(c, k):
    return tuple(max(0, min(255, v + k)) for v in c[:3])


def font(size):
    for name in ("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf"):
        if Path(name).exists():
            return ImageFont.truetype(name, size)
    return ImageFont.load_default()


# ---------- buildings ----------

FH = 14   # one floor


def window(d, x, y, light=False, shutters=False):
    d.rectangle((x - 1, y - 1, x + 5, y + 7), fill=WHITE)
    d.rectangle((x, y, x + 4, y + 6), fill=GLASS_LIGHT if light else GLASS)
    d.line((x, y + 3, x + 4, y + 3), fill=WHITE)
    d.line((x + 2, y, x + 2, y + 6), fill=WHITE)
    if shutters:
        d.rectangle((x - 3, y, x - 2, y + 6), fill=SHUTTER)
        d.rectangle((x + 6, y, x + 7, y + 6), fill=SHUTTER)


def gable_points(kind, x0, x1, top, ft):
    """The outline of a gable over the facade from x0 to x1 (top of the facade at ft, peak at top)."""
    w = x1 - x0
    cx = (x0 + x1) / 2
    if kind == "step":
        pts, steps = [], 4
        sw, sh = w / (2 * steps + 1), (ft - top) / steps
        for i in range(steps):
            y = ft - i * sh
            pts += [(x0 + i * sw, y), (x0 + i * sw, y - sh), ]
            pts[-1] = (x0 + i * sw, y - sh)
            pts.append((x0 + (i + 1) * sw, y - sh))
        pts.append((x1 - steps * sw, top))
        right = [(x1 - (x - x0), y) for x, y in reversed(pts)]
        return [(x0, ft)] + pts + right + [(x1, ft)]
    if kind == "bell":
        pts = [(x0, ft)]
        for i in range(13):
            t = i / 12
            a = math.pi * t
            x = cx - math.cos(a) * w / 2 * (0.55 + 0.45 * (1 - math.sin(a)))
            y = ft - math.sin(a) * (ft - top) - (4 if 0.3 < t < 0.7 else 0)
            pts.append((x, y))
        pts.append((x1, ft))
        return pts
    if kind == "neck":
        n = w * 0.28
        return [(x0, ft), (x0, ft - 3), (cx - n, ft - (ft - top) * 0.45), (cx - n, top + 2), (cx, top - 2),
                (cx + n, top + 2), (cx + n, ft - (ft - top) * 0.45), (x1, ft - 3), (x1, ft)]
    return [(x0, ft), (cx, top), (x1, ft)]   # spout


def canal_house(seed, w, floors, gable, brick=None, door_right=False, shop=None):
    """A narrow brick canal house from the front: its gable to the street, white framed windows,
    a hoist beam under the peak, a door up two steps. Returns (sprite, foot_x_offset)."""
    rng = random.Random(seed)
    gh = {"step": 22, "bell": 22, "neck": 24, "spout": 18}[gable]
    hh = gh + floors * FH + 4
    img, d = canvas(w + 4, hh + 1)
    x0, x1 = 2, w + 1
    base = hh
    ft = base - floors * FH
    color = brick or rng.choice(BRICKS)
    # the roof's slope behind the gable, a sliver of slate
    d.polygon([(x0 + 2, ft), (x0 + w // 2, ft - gh + 2), (x1 - 2, ft)], fill=SLATE)
    pts = gable_points(gable, x0, x1, ft - gh, ft)
    d.polygon(pts, fill=color, outline=INK)
    d.rectangle((x0, ft, x1, base), fill=color, outline=INK)
    # brick courses
    for y in range(ft + 3, base, 4):
        d.line((x0 + 1, y, x1 - 1, y), fill=shade(color, -10))
    # white trim on the gable's edge, the cornice
    d.line((x0, ft, x1, ft), fill=WHITE)
    if gable in ("bell", "neck"):
        d.line(pts[1:-1], fill=WHITE)
    # hoist beam and a little window in the gable
    peak = min(p[1] for p in pts)
    d.rectangle((x0 + w // 2 - 1, peak + 4, x0 + w // 2 + 1, peak + 6), fill=WOOD_DARK)
    d.line((x0 + w // 2, peak + 6, x0 + w // 2 + 4, peak + 6), fill=WOOD_DARK)
    window(d, x0 + w // 2 - 2, ft - gh // 2 + 2, light=rng.random() < .15)
    # windows floor by floor
    n = max(1, (w - 4) // 9)
    for f in range(1, floors):
        y = base - (f + 1) * FH + 4
        for i in range(n):
            wx = int(x0 + (i + .5) * w / n) - 2
            window(d, wx, y, light=rng.random() < .12, shutters=w > 26 and rng.random() < .3)
    # ground floor: the door up two steps, a shop window or a plain window
    dx = x1 - 9 if door_right else x0 + 3
    d.rectangle((dx, base - 12, dx + 6, base - 2), fill=WOOD_DARK if rng.random() < .5 else SHUTTER, outline=INK)
    d.rectangle((dx + 1, base - 15, dx + 5, base - 13), fill=GLASS_LIGHT)
    d.rectangle((dx - 1, base - 2, dx + 7, base), fill=QUAY_LIGHT, outline=INK)
    if shop:
        sx0, sx1 = (x0 + 2, dx - 2) if door_right else (dx + 9, x1 - 2)
        if sx1 - sx0 > 6:
            d.rectangle((sx0, base - 11, sx1, base - 3), fill=GLASS_LIGHT, outline=INK)
            d.rectangle((sx0 - 1, base - 14, sx1 + 1, base - 12), fill=shop, outline=INK)
            for x in range(sx0, sx1, 3):
                d.point((x, base - 13), fill=WHITE)
    else:
        wx = x0 + 4 if door_right else x1 - 9
        window(d, wx, base - 11)
    return img


def town_hall():
    """The Republic's town hall: a wide brick hall with a white stone front, a stepped gable, a
    clock and gold-triangle banners."""
    w, hh = 130, 92
    img, d = canvas(w + 4, hh + 30)
    x0, x1, base = 2, w + 1, hh + 28
    ft = base - 60
    d.rectangle((x0, ft, x1, base), fill=BRICKS[0], outline=INK)
    for y in range(ft + 3, base, 4):
        d.line((x0 + 1, y, x1 - 1, y), fill=shade(BRICKS[0], -10))
    # the central white front with its stepped gable and clock
    cx0, cx1 = x0 + 40, x1 - 40
    pts = gable_points("step", cx0, cx1, ft - 46, ft)
    d.polygon(pts, fill=PLASTER[0], outline=INK)
    d.rectangle((cx0, ft, cx1, base), fill=PLASTER[0], outline=INK)
    d.ellipse(((cx0 + cx1) // 2 - 8, ft - 26, (cx0 + cx1) // 2 + 8, ft - 10), fill=WHITE, outline=INK)
    d.line(((cx0 + cx1) // 2, ft - 18, (cx0 + cx1) // 2, ft - 24), fill=INK)
    d.line(((cx0 + cx1) // 2, ft - 18, (cx0 + cx1) // 2 + 4, ft - 18), fill=INK)
    # the wings: roofs of slate along the street
    for a, b in ((x0, cx0), (cx1, x1)):
        d.polygon([(a, ft), (a + 4, ft - 14), (b - 4, ft - 14), (b, ft)], fill=SLATE, outline=INK)
        for x in range(a + 4, b - 4, 3):
            d.line((x, ft - 13, x, ft - 1), fill=SLATE_LIGHT)
    for f in range(2):
        y = base - (f + 2) * FH + 2
        for x in list(range(x0 + 6, cx0 - 4, 10)) + list(range(cx1 + 5, x1 - 4, 10)):
            window(d, x, y)
        for x in range(cx0 + 6, cx1 - 4, 10):
            window(d, x, y)
    # the door, steps, and the banners: navy with a gold triangle
    mx = (x0 + x1) // 2
    d.rectangle((mx - 7, base - 16, mx + 7, base - 2), fill=WOOD_DARK, outline=INK)
    d.arc((mx - 7, base - 22, mx + 7, base - 10), 180, 360, fill=INK)
    d.rectangle((mx - 12, base - 2, mx + 12, base), fill=QUAY_LIGHT, outline=INK)
    for bx in (x0 + 14, x0 + 28, x1 - 32, x1 - 18):
        banner(d, bx, ft + 4)
    # flagpole on the gable
    peak = min(p[1] for p in pts)
    d.line((mx, peak, mx, peak - 18), fill=INK)
    d.polygon([(mx + 1, peak - 18), (mx + 14, peak - 14), (mx + 1, peak - 10)], fill=NAVY, outline=INK)
    d.polygon([(mx + 4, peak - 12), (mx + 7, peak - 16), (mx + 10, peak - 12)], fill=GOLD)
    return img


def banner(d, x, y, h=22):
    """A navy Republic banner with a gold triangle."""
    d.rectangle((x, y, x + 9, y + h), fill=NAVY, outline=INK)
    d.line((x + 1, y + 1, x + 8, y + 1), fill=NAVY_LIGHT)
    d.polygon([(x + 2, y + h - 6), (x + 4.5, y + h - 12), (x + 7, y + h - 6)], fill=GOLD, outline=GOLD_DARK)
    d.polygon([(x, y + h), (x + 4.5, y + h + 4), (x + 9, y + h)], fill=NAVY, outline=INK)


def church():
    """The old church: a tall brick tower with a white lantern and an onion-less spire, and a long nave."""
    img, d = canvas(84, 170)
    base = 168
    # nave
    d.rectangle((30, base - 56, 82, base), fill=BRICKS[1], outline=INK)
    d.polygon([(28, base - 56), (36, base - 76), (76, base - 76), (84, base - 56)], fill=SLATE, outline=INK)
    for x in range(38, 78, 12):
        d.rectangle((x, base - 46, x + 6, base - 20), fill=GLASS, outline=INK)
        d.ellipse((x, base - 50, x + 6, base - 42), fill=GLASS, outline=INK)
    # tower
    d.rectangle((6, base - 110, 34, base), fill=BRICKS[0], outline=INK)
    for y in range(base - 106, base, 4):
        d.line((7, y, 33, y), fill=shade(BRICKS[0], -10))
    d.rectangle((12, base - 100, 28, base - 84), fill=GLASS, outline=INK)
    d.ellipse((12, base - 104, 28, base - 94), fill=GLASS, outline=INK)
    d.ellipse((13, base - 78, 27, base - 64), fill=WHITE, outline=INK)
    d.rectangle((14, base - 18, 26, base), fill=WOOD_DARK, outline=INK)
    # lantern and spire
    d.rectangle((10, base - 126, 30, base - 110), fill=WHITE, outline=INK)
    for x in (14, 19, 24):
        d.rectangle((x, base - 123, x + 2, base - 113), fill=GLASS)
    d.polygon([(8, base - 126), (20, base - 166), (32, base - 126)], fill=SLATE, outline=INK)
    d.line((20, base - 166, 20, base - 170), fill=GOLD)
    return img


def pumping_station():
    """The pumping station and engine works by the sluice: a big brick hall with tall arched
    windows, a slate roof, a tall chimney with smoke, and coils stacked by the yard door."""
    img, d = canvas(150, 150)
    base = 148
    x0, x1 = 4, 120
    ft = base - 60
    d.rectangle((x0, ft, x1, base), fill=BRICKS[2], outline=INK)
    for y in range(ft + 3, base, 4):
        d.line((x0 + 1, y, x1 - 1, y), fill=shade(BRICKS[2], -10))
    d.polygon([(x0 - 2, ft), (x0 + 10, ft - 24), (x1 - 10, ft - 24), (x1 + 2, ft)], fill=SLATE, outline=INK)
    for x in range(x0 + 10, x1 - 10, 3):
        d.line((x, ft - 23, x, ft - 1), fill=SLATE_LIGHT)
    for x in range(x0 + 8, x1 - 10, 18):
        d.rectangle((x, ft + 10, x + 10, base - 22), fill=GLASS, outline=INK)
        d.ellipse((x, ft + 5, x + 10, ft + 15), fill=GLASS, outline=INK)
        d.line((x + 5, ft + 6, x + 5, base - 22), fill=WHITE)
    d.rectangle((x0 + 40, base - 20, x0 + 70, base), fill=WOOD, outline=INK)
    d.line((x0 + 55, base - 20, x0 + 55, base), fill=INK)
    # the sign
    d.rectangle((x0 + 30, ft + 1, x1 - 30, ft + 8), fill=WHITE, outline=INK)
    # chimney and smoke
    d.rectangle((x1 + 8, base - 136, x1 + 20, base), fill=BRICKS[1], outline=INK)
    d.rectangle((x1 + 6, base - 140, x1 + 22, base - 134), fill=BRICKS[3], outline=INK)
    for k, (sx, sy, r) in enumerate(((x1 + 14, 6, 4), (x1 + 20, 2, 3), (x1 + 8, 4, 3))):
        d.ellipse((sx - r, sy - r + 4, sx + r, sy + r + 4), fill=SMOKE)
    # copper coils stacked in the yard
    for i, (cx, cy) in enumerate(((x1 + 32, base - 6), (x1 + 40, base - 6), (x1 + 36, base - 13))):
        d.ellipse((cx - 5, cy - 5, cx + 5, cy + 5), fill=(196, 120, 64), outline=INK)
        d.ellipse((cx - 2, cy - 2, cx + 2, cy + 2), fill=(120, 70, 40))
    return img


def tavern():
    """Herberg De Natte Eend: a wide old brick inn with a bell gable, green shutters, a hanging
    sign with a duck, lit windows and a lantern by the door."""
    img, d = canvas(100, 100)
    base = 98
    x0, x1 = 3, 96
    ft = base - 46
    pts = gable_points("bell", x0 + 10, x1 - 10, ft - 30, ft)
    d.polygon([(x0, ft), (x0 + 8, ft - 12), (x1 - 8, ft - 12), (x1, ft)], fill=SLATE, outline=INK)
    d.polygon(pts, fill=BRICKS[3], outline=INK)
    d.line(pts[1:-1], fill=WHITE)
    d.rectangle((x0, ft, x1, base), fill=BRICKS[3], outline=INK)
    for y in range(ft + 3, base, 4):
        d.line((x0 + 1, y, x1 - 1, y), fill=shade(BRICKS[3], -10))
    window(d, (x0 + x1) // 2 - 2, ft - 18, light=True)
    for x in range(x0 + 6, x1 - 4, 12):
        window(d, x, ft + 5, light=True, shutters=True)
    # the ground floor: wide warm windows and the door
    for x in (x0 + 5, x1 - 22):
        d.rectangle((x, base - 16, x + 16, base - 5), fill=(250, 204, 110), outline=INK)
        d.line((x + 8, base - 16, x + 8, base - 5), fill=WHITE)
    d.rectangle(((x0 + x1) // 2 - 6, base - 18, (x0 + x1) // 2 + 6, base - 2), fill=WOOD_DARK, outline=INK)
    d.rectangle(((x0 + x1) // 2 - 9, base - 2, (x0 + x1) // 2 + 9, base), fill=QUAY_LIGHT, outline=INK)
    # sign on an iron arm: a white board with a yellow duck
    d.line((x1 - 2, ft + 2, x1 + 2, ft + 2), fill=INK)
    d.rectangle((x1 - 14, ft + 3, x1 - 2, ft + 13), fill=WHITE, outline=INK)
    d.ellipse((x1 - 11, ft + 7, x1 - 5, ft + 11), fill=(240, 200, 50))
    d.point((x1 - 6, ft + 6), fill=(240, 200, 50))
    d.point((x1 - 5, ft + 7), fill=(230, 120, 40))
    # a lantern by the door
    lx = (x0 + x1) // 2 + 10
    d.rectangle((lx, base - 20, lx + 3, base - 16), fill=(255, 226, 120), outline=INK)
    return img


def police_post():
    """The Police Fleet post at the West Gate: a squat navy-and-white block, gold trim, a gold
    triangle over the door and a radio mast."""
    img, d = canvas(74, 70)
    base = 68
    x0, x1 = 3, 70
    ft = base - 34
    d.rectangle((x0, ft, x1, base), fill=WHITE, outline=INK)
    d.rectangle((x0, ft, x1, ft + 6), fill=NAVY, outline=INK)
    d.line((x0 + 1, ft + 6, x1 - 1, ft + 6), fill=GOLD)
    d.polygon([(x0 - 2, ft), (x0 + 6, ft - 10), (x1 - 6, ft - 10), (x1 + 2, ft)], fill=NAVY_LIGHT, outline=INK)
    for x in (x0 + 6, x0 + 18, x1 - 24, x1 - 12):
        d.rectangle((x, ft + 12, x + 6, ft + 20), fill=GLASS, outline=INK)
    mx = (x0 + x1) // 2
    d.rectangle((mx - 5, base - 16, mx + 5, base), fill=NAVY, outline=INK)
    d.polygon([(mx - 5, ft + 18), (mx, ft + 10), (mx + 5, ft + 18)], fill=GOLD, outline=GOLD_DARK)
    d.line((x1 - 8, ft - 10, x1 - 8, ft - 32), fill=INK)
    d.line((x1 - 12, ft - 28, x1 - 4, ft - 28), fill=INK)
    d.point((x1 - 8, ft - 33), fill=(240, 60, 50))
    return img


def gatehouse():
    """The West Gate: a brick gatehouse over the road, two round towers with slate cones, an arch,
    posters of the Republic beside it."""
    img, d = canvas(70, 74)
    base = 72
    d.rectangle((14, base - 40, 56, base), fill=BRICKS[1], outline=INK)
    for y in range(base - 38, base, 4):
        d.line((15, y, 55, y), fill=shade(BRICKS[1], -10))
    d.ellipse((24, base - 26, 46, base - 6), fill=(50, 44, 50), outline=INK)
    d.rectangle((24, base - 16, 46, base), fill=(50, 44, 50), outline=INK)
    d.line((25, base - 16, 45, base - 16), fill=(50, 44, 50))
    for tx in (2, 52):
        d.rectangle((tx, base - 50, tx + 16, base), fill=BRICKS[0], outline=INK)
        d.polygon([(tx - 2, base - 50), (tx + 8, base - 70), (tx + 18, base - 50)], fill=SLATE, outline=INK)
        d.rectangle((tx + 6, base - 40, tx + 10, base - 34), fill=GLASS, outline=INK)
    d.rectangle((16, base - 48, 54, base - 40), fill=SLATE, outline=INK)
    banner(d, 30, base - 38, 10)
    return img


def windmill(seed, sails_angle=None, h=62):
    """A polder mill: a tapering dark tower, a white cap, four lattice sails in an X."""
    rng = random.Random(seed)
    a0 = sails_angle if sails_angle is not None else rng.uniform(0, math.pi / 2)
    size = h + 40
    img, d = canvas(size, size)
    cx = size // 2
    base = size - 2
    top = base - h
    body = (rng.choice([(70, 62, 60), (90, 74, 62), (60, 70, 66)]))
    d.polygon([(cx - 13, base), (cx - 7, top + 8), (cx + 7, top + 8), (cx + 13, base)], fill=body, outline=INK)
    d.polygon([(cx - 13, base), (cx - 7, top + 8), (cx - 3, top + 8), (cx - 6, base)], fill=shade(body, 18))
    d.rectangle((cx - 16, base - 22, cx + 16, base - 19), fill=WOOD, outline=INK)    # the stage
    d.rectangle((cx - 3, base - 12, cx + 3, base), fill=WOOD_DARK, outline=INK)
    d.rectangle((cx - 2, top + 22, cx + 2, top + 27), fill=GLASS, outline=INK)
    d.polygon([(cx - 9, top + 9), (cx - 6, top + 2), (cx + 6, top + 2), (cx + 9, top + 9)], fill=WHITE, outline=INK)
    hub = (cx, top + 6)
    for k in range(4):
        a = a0 + k * math.pi / 2
        ux, uy = math.cos(a), math.sin(a)
        px, py = -uy, ux
        L = h * 0.62
        far = (hub[0] + ux * L, hub[1] + uy * L)
        near = (hub[0] + ux * 6, hub[1] + uy * 6)
        quad = [near, far, (far[0] + px * 6, far[1] + py * 6), (near[0] + px * 6, near[1] + py * 6)]
        d.polygon(quad, fill=(214, 206, 188), outline=INK)
        for t in (0.35, 0.6, 0.85):
            q0 = (near[0] + (far[0] - near[0]) * t, near[1] + (far[1] - near[1]) * t)
            d.line((q0, (q0[0] + px * 6, q0[1] + py * 6)), fill=WOOD_DARK)
        d.line((hub, far), fill=WOOD_DARK, width=2)
    d.ellipse((hub[0] - 2, hub[1] - 2, hub[0] + 2, hub[1] + 2), fill=INK)
    return img


def linden(seed, r=9):
    rng = random.Random(seed)
    img, d = canvas(r * 2 + 4, r * 2 + 10)
    cx = r + 2
    d.rectangle((cx - 1, r * 2 - 2, cx + 1, r * 2 + 8), fill=WOOD_DARK)
    d.ellipse((2, 2, r * 2 + 2, r * 2 + 2), fill=LEAF, outline=INK)
    d.ellipse((5, 4, r + 4, r + 2), fill=LEAF_LIGHT)
    for _ in range(6):
        x, y = rng.randint(5, r * 2 - 2), rng.randint(r, r * 2 - 1)
        d.point((x, y), fill=LEAF_DARK)
    return img


def drawbridge(length=26):
    """A white wooden bascule bridge seen from the front: a deck over the canal and the white
    frame with its balance beam."""
    img, d = canvas(28, length + 18)
    top = 16
    d.rectangle((4, top, 23, top + length), fill=WOOD_LIGHT, outline=INK)
    for y in range(top + 3, top + length, 4):
        d.line((5, y, 22, y), fill=WOOD)
    for x in (4, 23):
        d.line((x, top, x, top + length), fill=WHITE)
    d.rectangle((3, top - 14, 6, top + 2), fill=WHITE, outline=INK)
    d.rectangle((21, top - 14, 24, top + 2), fill=WHITE, outline=INK)
    d.rectangle((1, top - 16, 26, top - 13), fill=WHITE, outline=INK)
    return img


def barge(seed, length=46):
    rng = random.Random(seed)
    img, d = canvas(length + 4, 18)
    hull = rng.choice([(40, 60, 50), (60, 40, 40), (40, 50, 76)])
    d.polygon([(2, 8), (length + 1, 8), (length - 3, 15), (6, 15)], fill=hull, outline=INK)
    d.line((4, 9, length - 1, 9), fill=WHITE)
    d.rectangle((length - 16, 2, length - 5, 8), fill=WHITE, outline=INK)
    d.rectangle((length - 14, 4, length - 11, 6), fill=GLASS)
    for x in range(8, length - 20, 7):
        d.rectangle((x, 4, x + 5, 8), fill=rng.choice([CHEESE, (150, 110, 70), (200, 80, 60)]), outline=INK)
    return img


def stall(goods):
    img, d = canvas(30, 26)
    roof = {"cheese": (230, 200, 70), "herring": (90, 130, 170), "tulips": (212, 44, 52)}[goods]
    d.rectangle((3, 13, 26, 23), fill=WOOD, outline=INK)
    d.line((4, 4, 4, 23), fill=INK)
    d.line((25, 4, 25, 23), fill=INK)
    d.polygon([(1, 8), (4, 2), (25, 2), (28, 8)], fill=roof, outline=INK)
    for x in range(5, 25, 6):
        d.rectangle((x, 3, x + 2, 7), fill=WHITE)
    if goods == "cheese":
        for x in (6, 13, 20):
            d.ellipse((x - 3, 9, x + 3, 14), fill=CHEESE, outline=INK)
            d.line((x - 3, 12, x + 3, 12), fill=CHEESE_RED)
    elif goods == "herring":
        for x in range(6, 24, 4):
            d.line((x, 10, x + 2, 12), fill=(196, 210, 220), width=2)
    else:
        for i, x in enumerate(range(5, 25, 3)):
            d.line((x, 9, x, 13), fill=LEAF)
            d.point((x, 9), fill=TULIPS[i % len(TULIPS)])
            d.point((x, 8), fill=TULIPS[i % len(TULIPS)])
    return img


def cow():
    img, d = canvas(14, 9)
    d.rectangle((2, 2, 11, 6), fill=WHITE, outline=INK)
    d.rectangle((4, 3, 7, 5), fill=INK)
    d.rectangle((10, 1, 13, 4), fill=WHITE, outline=INK)
    for x in (3, 9):
        d.line((x, 7, x, 8), fill=INK)
    return img


def police():
    def extra(d):
        d.rectangle((5, 0, 10, 2), fill=NAVY)
        d.line((5, 2, 10, 2), fill=GOLD)
        d.point((7, 12), fill=GOLD)
    return person((60, 46, 40), NAVY, (40, 44, 70), extra)


def townsfolk():
    out = []
    for hair, shirt, trousers in (((214, 180, 110), (60, 90, 140), (70, 66, 64)), ((120, 80, 50), (220, 220, 210), (44, 52, 92)),
                                  ((230, 220, 190), (150, 50, 50), (70, 60, 56)), ((60, 40, 30), (236, 140, 40), (60, 70, 90)),
                                  ((90, 70, 60), (90, 130, 90), (52, 50, 60)), ((200, 160, 90), (160, 120, 170), (80, 70, 90))):
        out.append(person(hair, shirt, trousers))
    return out


def sprite(path):
    s = load_sprite(ROOT / "assets/art" / path)
    return s.crop(s.getbbox())


# ---------- the layout ----------

DYKE_TOP, DYKE_BOTTOM = 84, 132
CITY = (300, 150, 1180, 640)          # inside the moat
MOAT = 14
GRAND_X = (912, 944)                  # the Grand Canal, from the sluice to the harbour
# The canal bands: y of the street (house fronts stand on it), the canal under it.
BANDS = [(246, 262), (406, 422), (546, 562)]
CANAL_W = 16
SQUARE = (560, 288, 820, 394)         # the market square, under the town hall
HARBOUR = (820, 590, 1060, 636)
LANES = [430, 520, 860, 1010, 1110]   # north-south lanes between blocks, with drawbridges


def ground(img):
    d = ImageDraw.Draw(img)
    rng = random.Random(4)
    d.rectangle((0, 0, W, H), fill=GRASS)
    # the sea and the dyke
    d.rectangle((0, 0, W, DYKE_TOP + 6), fill=SEA)
    for _ in range(70):
        x, y = rng.randrange(W), rng.randrange(4, DYKE_TOP - 6)
        d.line((x, y, x + rng.randint(6, 18), y), fill=rng.choice((SEA_DARK, FOAM, shade(SEA, 14))))
    d.rectangle((0, DYKE_TOP - 4, W, DYKE_TOP + 4), fill=FOAM)
    d.polygon([(0, DYKE_TOP), (W, DYKE_TOP), (W, DYKE_TOP + 16), (0, DYKE_TOP + 16)], fill=DYKE_DARK)
    d.rectangle((0, DYKE_TOP + 16, W, DYKE_TOP + 28), fill=PAVE)                # the road on the crown
    d.line((0, DYKE_TOP + 22, W, DYKE_TOP + 22), fill=PAVE_LINE)
    d.rectangle((0, DYKE_TOP + 28, W, DYKE_BOTTOM), fill=DYKE)
    for x in range(0, W, 6):
        d.line((x, DYKE_TOP + 30, x + 3, DYKE_BOTTOM - 2), fill=shade(DYKE, 10))
    d.line((0, DYKE_BOTTOM, W, DYKE_BOTTOM), fill=DYKE_DARK)
    # the polder: pasture with ditches, tulip fields in stripes in the south
    for y in range(DYKE_BOTTOM + 30, H, 46):
        d.line((0, y, W, y), fill=CANAL)
    for x in range(40, W, 160):
        d.line((x, DYKE_BOTTOM + 4, x, H), fill=CANAL)
    for _ in range(900):
        x, y = rng.randrange(W), rng.randrange(DYKE_BOTTOM + 2, H)
        d.point((x, y), fill=rng.choice((GRASS_LIGHT, GRASS_DARK)))
    fields = [(40, 680, 300, 880), (360, 690, 620, 880), (700, 680, 900, 880), (1080, 660, 1270, 880), (40, 600, 240, 660)]
    for i, (x0, y0, x1, y1) in enumerate(fields):
        stripes = 7
        sw = (x1 - x0) / stripes
        for k in range(stripes):
            c = TULIPS[(k + i * 2) % len(TULIPS)] if k % 3 != 2 else GRASS_DARK
            sx = x0 + k * sw
            d.rectangle((sx + 1, y0, sx + sw - 2, y1), fill=GRASS_DARK)
            if c != GRASS_DARK:
                for yy in range(y0 + 2, y1 - 1, 3):
                    for xx in range(int(sx + 2), int(sx + sw - 2), 2):
                        d.point((xx, yy), fill=c if (xx + yy) % 4 else shade(c, -40))
        d.rectangle((x0, y0, x1, y1), outline=CANAL)
    # the moat round the city, and the city's brick ground inside
    x0, y0, x1, y1 = CITY
    d.rectangle((x0 - MOAT, y0 - MOAT, x1 + MOAT, y1 + MOAT), fill=CANAL)
    d.rectangle((x0 - MOAT, y0 - MOAT, x1 + MOAT, y1 + MOAT), outline=CANAL_DARK)
    d.rectangle((x0, y0, x1, y1), fill=PAVE, outline=QUAY)
    for y in range(y0 + 3, y1, 4):
        d.line((x0 + 1, y, x1 - 1, y), fill=PAVE_LINE)
    # the canals across the city, each with a stone quay
    for street, canal in BANDS:
        d.rectangle((x0, canal - 2, x1, canal + CANAL_W + 2), fill=QUAY)
        d.rectangle((x0, canal, x1, canal + CANAL_W), fill=CANAL)
        d.line((x0, canal + 1, x1, canal + 1), fill=CANAL_DARK)
        for _ in range(40):
            x = rng.randint(x0, x1 - 10)
            d.line((x, canal + rng.randint(5, CANAL_W - 3), x + rng.randint(4, 10), canal + rng.randint(5, CANAL_W - 3)), fill=CANAL_LIGHT)
    # the Grand Canal from the sluice down to the harbour basin
    gx0, gx1 = GRAND_X
    d.rectangle((gx0 - 2, DYKE_TOP + 20, gx1 + 2, HARBOUR[1]), fill=QUAY)
    d.rectangle((gx0, DYKE_TOP + 24, gx1, HARBOUR[1]), fill=CANAL)
    for y in range(DYKE_TOP + 40, HARBOUR[1], 18):
        d.line((gx0 + 6, y, gx0 + 14, y), fill=CANAL_LIGHT)
    hx0, hy0, hx1, hy1 = HARBOUR
    d.rectangle((hx0 - 2, hy0 - 2, hx1 + 2, y1 + MOAT), fill=QUAY)
    d.rectangle((hx0, hy0, hx1, y1 + MOAT), fill=CANAL)
    # the market square: lighter paving in a herringbone
    sx0, sy0, sx1, sy1 = SQUARE
    d.rectangle(SQUARE, fill=(196, 172, 150), outline=PAVE_DARK)
    for y in range(sy0 + 4, sy1, 6):
        for x in range(sx0 + (y // 6) % 2 * 3, sx1, 6):
            d.line((x, y, x + 2, y - 2), fill=PAVE_LINE)
    # the landing field in the west, by the road to the West Gate
    d.rectangle((40, 300, 260, 560), fill=GRASS_LIGHT, outline=GRASS_DARK)
    d.rectangle((60, 430, 300, 446), fill=PAVE)                  # the road to the gate
    d.line((60, 438, 300, 438), fill=PAVE_LINE)
    d.rectangle((CITY[2], 420, W, 436), fill=PAVE)               # the east road
    d.rectangle((700, CITY[3], 720, H), fill=PAVE)               # the south road between the fields
    return d


def houses(img, placed):
    """Rows of canal houses on each street, their fronts to the canal below them."""
    rng = random.Random(11)
    x0, _, x1, _ = CITY
    gables = ["step", "bell", "neck", "spout", "bell", "step"]
    seed = 0
    for bi, (street, canal) in enumerate(BANDS):
        x = x0 + 6
        while x < x1 - 20:
            if any(abs(x - lx) < 14 for lx in LANES) or GRAND_X[0] - 30 < x < GRAND_X[1] + 4:
                x += 16
                continue
            if bi == 1 and SQUARE[0] - 6 < x < SQUARE[2]:
                x = SQUARE[2] + 2
                continue
            if bi == 0 and 980 < x < 1130:          # the pumping station's yard
                x += 10
                continue
            if bi == 2 and 340 < x < 462:            # the tavern's corner
                x += 10
                continue
            if bi == 2 and HARBOUR[0] - 30 < x < HARBOUR[2]:
                x += 10
                continue
            w = rng.choice((18, 20, 22, 24, 26, 30))
            floors = rng.choice((3, 3, 4, 4, 5))
            shop = rng.choice((None, None, (200, 60, 50), (60, 110, 70), (60, 80, 140))) if bi == 1 else None
            s = canal_house(seed, w, floors, rng.choice(gables), door_right=rng.random() < .5, shop=shop)
            placed.append((street, x - 2, s))
            seed += 1
            x += w + rng.choice((0, 0, 1))


def trees(placed):
    rng = random.Random(21)
    for street, canal in BANDS:
        for x in range(CITY[0] + 20, CITY[2] - 10, 44):
            if GRAND_X[0] - 20 < x < GRAND_X[1] + 20 or any(abs(x - lx) < 16 for lx in LANES):
                continue
            t = linden(rng.randint(0, 999), rng.choice((7, 8, 9)))
            placed.append((canal + CANAL_W + 12, x, t))
    for x, y in ((80, 290), (250, 290), (60, 580), (270, 600), (1210, 380), (1240, 470), (1200, 560)):
        placed.append((y, x, linden(x + y, 10)))


def compose():
    img = Image.new("RGBA", (W, H + CAPTION), BG + (255,))
    d = ground(img)
    placed = []                      # (foot_y, x_left, sprite)
    houses(img, placed)
    trees(placed)
    # the windmills on the dyke and in the polder
    for i, (x, y, h) in enumerate(((70, DYKE_TOP + 30, 64), (230, DYKE_TOP + 30, 60), (520, DYKE_TOP + 30, 58),
                                    (1150, DYKE_TOP + 30, 64), (1240, DYKE_TOP + 30, 56),
                                    (180, 700, 62), (980, 760, 66), (660, 706, 54))):
        m = windmill(i * 7 + 3, h=h)
        placed.append((y, x - m.width // 2, m))
    # the sluice gates in the dyke at the top of the Grand Canal
    gx0, gx1 = GRAND_X
    sl, sd = canvas(70, 52)
    sd.rectangle((4, 20, 66, 50), fill=BRICKS[1], outline=INK)
    for y in range(22, 50, 4):
        sd.line((5, y, 65, y), fill=shade(BRICKS[1], -10))
    for gx in (12, 38):
        sd.rectangle((gx, 26, gx + 20, 50), fill=WOOD_DARK, outline=INK)
        for yy in range(30, 50, 5):
            sd.line((gx + 1, yy, gx + 19, yy), fill=WOOD)
        sd.rectangle((gx + 8, 4, gx + 12, 26), fill=(110, 110, 120), outline=INK)   # the gate's screw
        sd.ellipse((gx + 5, 2, gx + 15, 8), fill=(150, 150, 160), outline=INK)
    sd.rectangle((2, 16, 68, 22), fill=QUAY_LIGHT, outline=INK)
    placed.append((DYKE_TOP + 46, gx0 - 19, sl))
    # landmarks
    th = town_hall()
    placed.append((SQUARE[1] + 4, (SQUARE[0] + SQUARE[2]) // 2 - th.width // 2, th))
    ch = church()
    placed.append((BANDS[1][0] - 2, 470, ch))
    ps = pumping_station()
    placed.append((BANDS[0][0] + 2, 980, ps))
    tv = tavern()
    placed.append((BANDS[2][0], 356, tv))
    gh = gatehouse()
    placed.append((446, CITY[0] - MOAT - 28, gh))
    pp = police_post()
    placed.append((410, 214, pp))
    # the terrace of the tavern over the canal, and drawbridges on the lanes
    tx0 = 356
    d.rectangle((tx0, BANDS[2][1] - 1, tx0 + 100, BANDS[2][1] + CANAL_W - 2), fill=WOOD_LIGHT, outline=INK)
    for x in range(tx0 + 4, tx0 + 100, 5):
        d.line((x, BANDS[2][1], x, BANDS[2][1] + CANAL_W - 3), fill=WOOD)
    for x in (tx0 + 10, tx0 + 34, tx0 + 58, tx0 + 82):
        d.rectangle((x, BANDS[2][1] + 2, x + 10, BANDS[2][1] + 6), fill=WOOD_DARK, outline=INK)
        d.ellipse((x + 3, BANDS[2][1], x + 7, BANDS[2][1] + 3), fill=(250, 226, 150))
    for street, canal in BANDS:
        for lx in LANES:
            b = drawbridge(CANAL_W + 4)
            placed.append((canal + CANAL_W + 3, lx - 14, b))
    for lx in (300 - MOAT - 6,):
        d.rectangle((lx, 428, lx + MOAT + 8, 448), fill=WOOD_LIGHT, outline=INK)   # the West Gate's bridge
    # market stalls and barges
    for i, (x, goods) in enumerate(((580, "cheese"), (620, "tulips"), (660, "herring"), (720, "cheese"), (760, "tulips"))):
        s = stall(goods)
        placed.append((SQUARE[1] + 64 + (i % 2) * 16, x, s))
    for i, (x, y) in enumerate(((330, BANDS[0][1] + 13), (600, BANDS[1][1] + 13), (1040, BANDS[1][1] + 13),
                                (840, HARBOUR[1] + 16), (930, HARBOUR[1] + 34), (990, HARBOUR[1] + 18), (1070, BANDS[2][1] + 13))):
        b = barge(i, 40 if i < 4 else 50)
        placed.append((y, x, b))
    # cows in the eastern pasture
    for i, (x, y) in enumerate(((1200, 300), (1230, 320), (1215, 600), (1250, 620), (90, 620))):
        placed.append((y, x, cow()))
    # people: the Lastans by the Lasta, police at the gate, townsfolk in the square and the streets
    la = lasta()
    placed.append((470, 60, la))
    lastans = [sprite("player_blue.png"), sprite("smokva/donat.png"), sprite("skamp/opto.png"), sprite("iskra/npcs/veki.png")]
    for i, s in enumerate(lastans):
        placed.append((500, 200 + i * 14, s))
    for i, x in enumerate((254, 270, 232)):
        placed.append((452 + (i % 2) * 6, x, police()))
    folk = townsfolk()
    rng = random.Random(5)
    spots = [(600, 360), (650, 378), (700, 352), (740, 384), (790, 362), (380, 300), (480, 440), (1000, 300), (1060, 460),
             (400, 590), (820, 580), (1130, 300), (560, 440), (690, 600)]
    for i, (x, y) in enumerate(spots):
        placed.append((y, x, folk[i % len(folk)]))
    # everything that stands, sorted by its feet
    for foot, x, s in sorted(placed, key=lambda t: t[0]):
        img.alpha_composite(s, (int(x), int(foot - s.height)))
    return img


def labels(img):
    d = ImageDraw.Draw(img)
    f = font(11)

    def label(x, y, text):
        tw = d.textlength(text, font=f)
        d.rectangle((x - tw / 2 - 3, y - 7, x + tw / 2 + 3, y + 7), fill=LABEL, outline=INK)
        d.text((x - tw / 2, y - 7), text, fill=INK, font=f)

    for x, y, t in ((640, 30, "THE SEA (higher than the land)"), (360, DYKE_TOP + 22, "SEA DYKE"),
                    (928, DYKE_TOP + 4, "SLUICE GATES"), (1060, 140, "PUMPING STATION & ENGINE WORKS"),
                    (690, 200, "TOWN HALL (the Republic)"), (690, 398, "MARKET SQUARE"), (510, 250, "CHURCH"),
                    (406, 598, "TAVERN: Herberg De Natte Eend"), (150, 290, "LANDING (the Lasta)"),
                    (250, 352, "POLICE FLEET POST"), (270, 470, "WEST GATE: checkpoint"),
                    (940, 652, "HARBOUR BASIN"), (928, 330, "GRAND CANAL"), (170, 660, "TULIP FIELDS"),
                    (1100, 690, "TULIP FIELDS"), (980, 860, "WINDMILLS"), (1220, 260, "PASTURE")):
        label(x, y, t)
    d.rectangle((40, 6, 214, 22), fill=(28, 24, 44), outline=TEXT)
    d.text((46, 7), "DIJKHAVEN, on Nizina", fill=TEXT, font=f)
    caption = [
        "Dijkhaven, a canal city of the New Republic on Nizina, a flat green world below its own sea. North: the sea held back by the great dyke, windmills along it,",
        "and the sluice gates where the Grand Canal meets it (whoever holds them can drown the city). The city inside its moat: brick canal houses with stepped, bell, neck",
        "and spout gables, drawbridges, lindens. The middle: the market square under the Republic's town hall. By the sluice: the pumping station and engine works (the coil).",
        "South-west on the canal: the tavern, Herberg De Natte Eend. West: the Lasta's landing, the Police Fleet post and the West Gate checkpoint. South: the harbour, tulip fields.",
    ]
    fc = font(11)
    for i, line in enumerate(caption):
        d.text((12, H + 6 + i * 16), line, fill=TEXT, font=fc)


def main():
    img = compose()
    labels(img)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.convert("RGB").save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
