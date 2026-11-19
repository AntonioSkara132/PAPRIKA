#!/usr/bin/python3
"""Concept sheets for Ambar, a mushroom planet, and its city Pajser.

Ambar is independent and has a Mayor, but the Mayor takes orders from Julius, who had a huge
palace built in Pajser. Houses are carved into giant mushroom stalks with the caps as roofs; rope
bridges and stairs join them. Amber is only decoration (lamps, window panes, trinkets).
The palace is the one building that is not a mushroom: a symmetrical cream stone villa in Julius's
colours (bottle-green shutters and roofs, wine banners, curtains and carpets, silver edges, a few
magenta spots), inside walled grounds with a clipped garden.

Layout:
- west: the meadow where the Lasta lands;
- the main street climbs north-east through the market to the palace square;
- the palace grounds close the north of the square; an iron gate in the low front wall opens on it;
- the Mayor's house is up a lane behind a row of tall mushrooms whose caps are joined by rope
  bridges: the cap walk, a special route over the roofs;
- mushroom farms lie east and south; gates in the north, east and south let the gangs in.
The party meets the gangs in the streets, then the Purple Parrots and the Bordeu Kiwis on the
square. The Snow Turtles hold the line at the south mouth of the square and stay to hold the city.

The palace rooms in order: entrance hall, portrait gallery, kitchen (basement), ballroom (first
floor), roof terrace, office (a pavilion on the roof).

Writes art/concepts/ambar_concept.png (the city at 1x) and art/concepts/ambar_concept_levels.png.
Deterministic.
"""

from pathlib import Path
import math
import random

from PIL import Image, ImageDraw, ImageFont

from create_otpornik_concept import INK, canvas, sign, shadow, load_sprite, blob, wobble
from create_bavarin_concept import lasta
from create_skamp_concept import person, opto, kiwi, villagers, marker, dashed, shade, GOLD, CREAM, ROUTE, arched_door, DOOR

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/ambar_concept.png"
LEVELS_OUT = ROOT / "art/concepts/ambar_concept_levels.png"
FONT = ImageFont.load_default()

W, H = 1280, 896
FH = 22   # one storey of a stalk
M = 12    # side margin of a house sprite

# ---------- palette ----------
GRASS = (0x8D, 0xBB, 0x3C)
GRASS_L = (0xB8, 0xD9, 0x5A)
GRASS_S = (0x5E, 0x8F, 0x32)
GRASS_D = (0x3F, 0x6B, 0x34)
RED = (0xE0, 0x56, 0x3C)
ORANGE = (0xF2, 0xA0, 0x3D)
PURPLE = (150, 84, 176)
TEAL = (58, 164, 152)
PINK = (232, 128, 164)
BLUE = (80, 128, 208)
YELLOW = (240, 208, 74)
BROWNCAP = (156, 96, 62)
CAPS = [RED, RED, ORANGE, ORANGE, PURPLE, TEAL, PINK, BLUE, YELLOW, BROWNCAP]
AMBER = (0xE8, 0xA1, 0x2E)
AMBER_L = (0xFF, 0xD2, 0x7A)
AMBER_D = (176, 112, 30)
STALK = (238, 226, 196)
STALK_S = (208, 192, 158)
STALK_D = (170, 152, 122)
GILL = (222, 190, 170)
SILVER = (200, 208, 220)
SILVER_D = (138, 148, 168)
SILVER_L = (236, 240, 248)
STONE = (190, 184, 176)
STONE_D = (150, 144, 138)
STONE_L = (214, 210, 202)
PATH = (226, 204, 146)
PATH_D = (194, 168, 110)
PATH_L = (240, 224, 172)
PATH_E = (150, 124, 82)
SOIL = (120, 82, 54)
SOIL_D = (88, 58, 38)
WOOD = (132, 92, 58)
WOOD_L = (164, 120, 78)
WOOD_D = (92, 62, 40)
GLASS = (52, 70, 96)
GLASS_L = (150, 200, 214)
GLASS_AMBER = (250, 196, 90)
ROPE = (196, 164, 100)
WHITE = (244, 242, 232)
CYAN = (90, 200, 230)
GANG = (150, 40, 40)
PARROT = (150, 70, 190)
KIWI_G = (140, 190, 60)
# the palace is in Julius's colours: cream suit, bottle-green shirt, wine tie, magenta pocket square, silver
CREAM_ST = (236, 226, 200)
CREAM_STL = (248, 242, 224)
CREAM_STS = (214, 200, 168)
CREAM_STD = (178, 162, 128)
BOTTLE = (34, 96, 64)
BOTTLE_L = (60, 132, 90)
BOTTLE_D = (20, 62, 42)
WINE = (128, 30, 50)
WINE_L = (166, 54, 74)
WINE_D = (86, 18, 34)
MAGENTA = (226, 60, 164)
IRON = (52, 56, 64)
HEDGE = (74, 132, 58)
HEDGE_L = (108, 164, 76)
HEDGE_D = (46, 92, 44)
COPPER = (200, 112, 60)
COPPER_L = (240, 168, 110)


# ---------- mushroom pieces ----------

def glow(img, x, y, r, color=AMBER_L, a=70):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).ellipse((x - r, y - r, x + r, y + r), fill=color + (a,))
    img.alpha_composite(layer)


def cap_dome(d, cx, cbot, rw, ch, color, rng, spots=True, spot=None, gill=GILL):
    """A cap seen from the front: a half ellipse over a gill band."""
    d.ellipse((cx - rw + 1, cbot - 3, cx + rw - 1, cbot + 4), fill=gill, outline=INK)
    for x in range(cx - rw + 4, cx + rw - 3, 3):
        d.line((x, cbot - 1, x, cbot + 2), fill=shade(gill, -34))
    d.pieslice((cx - rw, cbot - ch, cx + rw, cbot + ch), 180, 360, fill=color, outline=INK)
    d.line((cx - rw + 1, cbot - 1, cx + rw - 1, cbot - 1), fill=shade(color, -50))
    d.arc((cx - rw + 4, cbot - ch + 3, cx + rw - 4, cbot + ch - 3), 205, 255, fill=shade(color, 55))
    if spots:
        spot = spot or shade(color, 85)
        for _ in range(max(3, rw // 5)):
            sx = cx + rng.randint(-rw + 7, rw - 7)
            ymax = cbot - ch * math.sqrt(max(0.0, 1 - ((sx - cx) / rw) ** 2))
            sy = rng.randint(int(ymax) + 4, cbot - 5) if ymax + 4 < cbot - 5 else cbot - 6
            r = rng.randint(1, 3)
            d.ellipse((sx - r, sy - r + 1, sx + r, sy + r - 1), fill=spot)


def stalk(d, x0, x1, top, base, flare=5, bulb=False):
    if bulb:
        h = base - top
        d.ellipse((x0 - flare - 7, top + h // 5, x1 + flare + 7, base), fill=STALK, outline=INK)
        d.rectangle((x0 + 2, top, x1 - 2, top + h // 3), fill=STALK)
        d.line((x0 + 2, top, x0 + 2, top + h // 3), fill=INK)
        d.line((x1 - 2, top, x1 - 2, top + h // 3), fill=INK)
        d.arc((x0 - flare - 3, top + h // 5 + 3, x1 + flare + 3, base - 3), 300, 60, fill=STALK_S, width=4)
        return
    d.polygon([(x0 + 1, top), (x1 - 1, top), (x1 + flare, base), (x0 - flare, base)], fill=STALK, outline=INK)
    xm = x1 - (x1 - x0) // 3
    d.polygon([(xm, top + 1), (x1 - 2, top + 1), (x1 + flare - 1, base - 1), (xm + flare // 2, base - 1)], fill=STALK_S)
    d.line((x1 - 1, top, x1 + flare, base), fill=INK)
    d.line((x0 - flare + 1, base - 1, x1 + flare - 1, base - 1), fill=STALK_D)


def arch_window(d, x, y, lit=False):
    d.polygon([(x, y + 9), (x, y + 3), (x + 1, y + 1), (x + 3, y), (x + 5, y + 1), (x + 6, y + 3), (x + 6, y + 9)],
              fill=GLASS_AMBER if lit else GLASS, outline=INK)
    d.line((x + 3, y + 1, x + 3, y + 8), fill=INK)
    d.point((x + 1, y + 4), fill=GLASS_L)
    d.line((x - 1, y + 10, x + 7, y + 10), fill=STALK_D)


def shear(img, k):
    """Lean a sprite: each row moves |k| px per 20 rows sideways going up; the feet stay put."""
    total = int(abs(k) * img.height / 20) + 1
    out = Image.new("RGBA", (img.width + total, img.height), (0, 0, 0, 0))
    for y in range(img.height):
        s = int(abs(k) * (img.height - 1 - y) / 20)
        out.alpha_composite(img.crop((0, y, img.width, y + 1)), (s if k > 0 else total - s, y))
    return out


def mush(spec):
    """A mushroom house seen from the front: a stalk with carved windows and a door, a spotted cap on top.
    spec: w (stalk width), floors, cap (colour), over (cap overhang), ch (cap height), seed, lean,
    and feat, a set of extras: bulb, stairs, lamp, ladder, shelves, flowers, awning, smoke, wild, flag, sign."""
    rng = random.Random(spec["seed"])
    w, fl, capc = spec["w"], spec["floors"], spec["cap"]
    cw = w + spec.get("over", 18)
    ch = spec.get("ch", 18)
    feat = spec.get("feat", set())
    flare = 5
    sh = fl * FH
    hh = ch + sh + 8
    img, d = canvas(cw + 2 * M, hh)
    cx = img.width // 2
    base = hh - 1
    cbot = base - sh
    x0, x1 = cx - w // 2, cx + w // 2
    stalk(d, x0, x1, cbot, base, flare, "bulb" in feat)
    for _ in range(w // 4):  # grain
        gx = rng.randint(x0 + 2, x1 - 2)
        gy = rng.randint(cbot + 3, base - 8)
        d.line((gx, gy, gx, gy + rng.randint(3, 7)), fill=STALK_S)
    if "wild" not in feat:
        for f in range(fl):
            y = base - (f + 1) * FH + 6
            if f == 0:
                dx = x0 + 2 + rng.randint(0, max(0, w - 12))
                arched_door(d, dx, base, 9, 14, spec.get("door", DOOR))
                if "lamp" in feat:
                    d.line((dx + 4, base - 22, dx + 4, base - 18), fill=INK)
                    d.ellipse((dx + 2, base - 19, dx + 6, base - 15), fill=AMBER, outline=INK)
                    d.point((dx + 4, base - 17), fill=AMBER_L)
                    glow(img, dx + 4, base - 17, 7)
                    d = ImageDraw.Draw(img)
                if w > 26:
                    wx = x1 - 8 if dx < cx else x0 + 3
                    arch_window(d, wx, y - 2, rng.random() < .3)
                continue
            n = max(1, (w - 4) // 14)
            for i in range(n):
                wx = int(x0 + (i + .5) * w / n) - 3
                arch_window(d, wx, y, rng.random() < .35)
    if "shelves" in feat:
        for f in range(1, fl):
            sy = base - f * FH - 4
            side = x1 + 1 if f % 2 else x0 - 7
            d.pieslice((side, sy - 3, side + 8, sy + 5), 180, 360, fill=ORANGE, outline=INK)
    if "stairs" in feat and fl > 1:
        yb = base - FH
        d.polygon([(x1 + flare - 1, yb), (x1 + 4, yb), (x1 + 14, base), (x1 + flare + 4, base)], fill=WOOD, outline=INK)
        for y in range(yb + 3, base, 3):
            d.line((x1 + flare + 1, y, x1 + 8 + (y - yb) // 2, y), fill=WOOD_L)
        d.rectangle((x1 + flare - 4, yb - 2, x1 + 5, yb + 1), fill=WOOD_L, outline=INK)
    if "ladder" in feat:
        lx = x0 - flare - 5
        for xx in (lx, lx + 5):
            d.line((xx, cbot, xx, base), fill=WOOD_D)
        for y in range(cbot + 2, base, 3):
            d.line((lx, y, lx + 5, y), fill=WOOD_L)
    if "awning" in feat:
        y = base - FH + 1
        for i, x in enumerate(range(x0 - 2, x1 + 2, 4)):
            d.rectangle((x, y, x + 4, y + 4), fill=RED if i % 2 else WHITE, outline=INK)
    if "flowers" in feat:
        for _ in range(12):
            d.point((x0 + rng.randint(-4, w + 4), base - rng.randint(0, 3)), fill=rng.choice((PINK, YELLOW, WHITE)))
    cap_dome(d, cx, cbot, cw // 2, ch, capc, rng, spots="wild" not in feat or True)
    if "flag" in feat:
        d.line((cx, cbot - ch - 10, cx, cbot - ch + 3), fill=INK)
        d.polygon([(cx, cbot - ch - 10), (cx + 10, cbot - ch - 7), (cx, cbot - ch - 4)], fill=GOLD, outline=INK)
    if "smoke" in feat:
        px = cx + w // 4
        d.rectangle((px, cbot - ch - 2, px + 4, cbot - ch + 6), fill=STONE, outline=INK)
        img.info["chimney"] = (px + 2, cbot - ch - 3)
    if "sign" in feat:
        d.rectangle((x0 - 9, base - 20, x0 - 2, base - 13), fill=WOOD_L, outline=INK)
        d.point((x0 - 6, base - 17), fill=AMBER)
    lean = spec.get("lean", 0)
    if lean:
        img = shear(img, lean)
    img.info.setdefault("chimney", None)
    img.info["cap"] = (cbot, ch)
    return img


# ---------- props and odd buildings ----------

def lamp():
    img, d = canvas(11, 26)
    d.line((5, 8, 5, 25), fill=INK, width=2)
    d.rectangle((2, 3, 8, 10), fill=AMBER, outline=INK)
    d.rectangle((4, 5, 6, 8), fill=AMBER_L)
    d.polygon([(1, 3), (5, 0), (9, 3)], fill=STONE_D, outline=INK)
    glow(img, 5, 7, 6, a=60)
    return img


def puffball(burst=False):
    img, d = canvas(40 if burst else 22, 34 if burst else 18)
    ox = img.width // 2
    by = img.height - 1
    d.ellipse((ox - 9, by - 13, ox + 9, by), fill=(244, 238, 222), outline=INK)
    d.arc((ox - 6, by - 11, ox + 6, by - 2), 200, 260, fill=WHITE)
    d.ellipse((ox - 2, by - 14, ox + 2, by - 11), fill=(120, 100, 80), outline=INK)
    d.point((ox + 4, by - 5), fill=STALK_D)
    d.point((ox - 4, by - 3), fill=STALK_D)
    if burst:
        rng = random.Random(3)
        for _ in range(26):
            px, py = ox + rng.randint(-17, 17), by - 14 - rng.randint(0, 16)
            r = rng.randint(1, 3)
            d.ellipse((px - r, py - r, px + r, py + r), fill=(214, 232, 150, 200))
    return img


def bouncy():
    """A bouncy cap: a flat magenta cap on a spring ring; stepping on it launches you up."""
    img, d = canvas(34, 22)
    d.ellipse((3, 14, 31, 21), fill=(150, 40, 110), outline=INK)
    d.pieslice((2, 3, 32, 25), 180, 360, fill=(232, 60, 150), outline=INK)
    for x in (9, 15, 22):
        d.ellipse((x, 9, x + 3, 12), fill=(255, 190, 220))
    d.polygon([(17, 1), (13, 6), (16, 6), (16, 10), (18, 10), (18, 6), (21, 6)], fill=YELLOW, outline=INK)
    return img


def stall(color, trinkets=False):
    img, d = canvas(38, 34)
    d.rectangle((4, 18, 34, 30), fill=WOOD, outline=INK)
    d.rectangle((4, 18, 34, 21), fill=WOOD_L, outline=INK)
    for x in (5, 33):
        d.line((x, 6, x, 30), fill=INK)
    d.pieslice((1, 0, 37, 18), 180, 360, fill=color, outline=INK)
    for x in range(6, 34, 6):
        d.line((x, 8, x, 9), fill=WHITE)
        d.ellipse((x - 2, 3, x, 5), fill=shade(color, 70))
    for i in range(5):
        c = AMBER if trinkets else (YELLOW, PINK, ORANGE, RED, TEAL)[i]
        d.ellipse((8 + i * 5, 14, 12 + i * 5, 18), fill=c, outline=INK)
    if trinkets:
        d.point((10, 15), fill=AMBER_L)
        d.point((20, 15), fill=AMBER_L)
    return img


def fountain():
    """The stone fountain on the square: a round cream basin, a column and a small upper bowl."""
    img, d = canvas(60, 62)
    cx, by = 30, 61
    d.ellipse((cx - 28, by - 18, cx + 28, by), fill=CREAM_STS, outline=INK)
    d.ellipse((cx - 28, by - 18, cx + 28, by - 4), fill=CREAM_STL, outline=INK)
    d.ellipse((cx - 23, by - 16, cx + 23, by - 6), fill=(90, 170, 210), outline=INK)
    d.arc((cx - 18, by - 14, cx + 18, by - 8), 200, 340, fill=(190, 230, 250))
    d.rectangle((cx - 4, by - 40, cx + 4, by - 10), fill=CREAM_ST, outline=INK)
    d.rectangle((cx + 1, by - 40, cx + 4, by - 10), fill=CREAM_STS)
    d.line((cx - 4, by - 26, cx + 4, by - 26), fill=SILVER_D)
    d.ellipse((cx - 14, by - 46, cx + 14, by - 36), fill=CREAM_STL, outline=INK)
    d.ellipse((cx - 10, by - 45, cx + 10, by - 39), fill=(90, 170, 210))
    d.rectangle((cx - 2, by - 54, cx + 2, by - 45), fill=CREAM_ST, outline=INK)
    d.ellipse((cx - 3, by - 58, cx + 3, by - 53), fill=SILVER, outline=INK)
    for a, b in ((-1, 1), (1, -1)):
        d.arc((cx - 22 if a < 0 else cx + 8, by - 52, cx - 8 if a < 0 else cx + 22, by - 20), 200 if a < 0 else 270, 270 if a < 0 else 340,
              fill=(190, 230, 250))
    for x in (-13, 13):
        d.point((cx + x, by - 30), fill=(190, 230, 250))
        d.point((cx + x + (1 if x > 0 else -1), by - 24), fill=(190, 230, 250))
    return img


def small_mush(color):
    img, d = canvas(11, 12)
    d.rectangle((4, 6, 6, 11), fill=STALK, outline=INK)
    d.pieslice((0, 1, 10, 11), 180, 360, fill=color, outline=INK)
    d.point((3, 4), fill=WHITE)
    return img


def cluster(seed):
    r = random.Random(seed)
    img, d = canvas(30, 16)
    for _ in range(r.randint(3, 5)):
        img.alpha_composite(small_mush(r.choice(CAPS)), (r.randint(0, 19), r.randint(2, 4)))
    return img


def bush(seed):
    r = random.Random(seed)
    img, d = canvas(30, 18)
    for _ in range(5):
        x, y = r.randint(4, 18), r.randint(5, 9)
        d.ellipse((x, y, x + 10, y + 8), fill=GRASS_D, outline=INK)
    for _ in range(5):
        x, y = r.randint(5, 20), r.randint(5, 10)
        d.ellipse((x, y, x + 6, y + 4), fill=GRASS_S)
    for _ in range(4):
        d.point((r.randint(6, 24), r.randint(5, 12)), fill=r.choice((PINK, YELLOW, WHITE)))
    return img


def barrel():
    img, d = canvas(10, 12)
    d.rectangle((1, 1, 8, 11), fill=WOOD, outline=INK)
    d.line((1, 4, 8, 4), fill=WOOD_D)
    d.line((1, 8, 8, 8), fill=WOOD_D)
    return img


def crates():
    img, d = canvas(18, 14)
    d.rectangle((0, 6, 8, 13), fill=WOOD_L, outline=INK)
    d.rectangle((9, 7, 17, 13), fill=WOOD, outline=INK)
    d.rectangle((3, 0, 11, 6), fill=WOOD, outline=INK)
    d.line((0, 6, 8, 13), fill=WOOD_D)
    return img


def scarecrow():
    img, d = canvas(14, 30)
    d.line((7, 8, 7, 29), fill=WOOD_D, width=2)
    d.line((1, 12, 13, 12), fill=WOOD_D, width=2)
    d.ellipse((3, 0, 11, 8), fill=(240, 232, 210), outline=INK)
    d.pieslice((0, -3, 14, 5), 180, 360, fill=RED, outline=INK)
    d.rectangle((4, 13, 10, 20), fill=(90, 120, 170), outline=INK)
    return img


def barn():
    return mush({"w": 52, "floors": 1, "cap": ORANGE, "over": 36, "ch": 26, "seed": 71, "feat": {"lamp"}})


def banner(color=WINE):
    img, d = canvas(10, 28)
    d.line((5, 0, 5, 27), fill=INK, width=2)
    d.rectangle((1, 2, 9, 18), fill=color, outline=INK)
    d.polygon([(1, 18), (5, 22), (9, 18)], fill=color, outline=INK)
    d.line((2, 4, 8, 4), fill=SILVER)
    d.ellipse((3, 7, 7, 11), fill=SILVER_L)
    return img


def box_hedge():
    """A clipped square hedge in a cream stone box."""
    img, d = canvas(16, 16)
    d.rectangle((1, 9, 14, 15), fill=CREAM_ST, outline=INK)
    d.line((2, 10, 13, 10), fill=CREAM_STL)
    d.rectangle((2, 1, 13, 9), fill=HEDGE, outline=INK)
    d.rectangle((3, 2, 12, 4), fill=HEDGE_L)
    d.line((3, 8, 12, 8), fill=HEDGE_D)
    return img


def giant(seed):
    """A wild giant mushroom of the outskirts: no door, no windows."""
    r = random.Random(seed)
    return mush({"w": r.randint(34, 46), "floors": r.randint(4, 6), "cap": r.choice(CAPS), "over": r.randint(36, 56),
                 "ch": r.randint(24, 34), "seed": seed, "feat": {"wild"}})


def inn():
    a = mush({"w": 44, "floors": 2, "cap": TEAL, "over": 30, "ch": 22, "seed": 91, "feat": {"stairs", "lamp", "sign", "smoke"}})
    return a


def mayor_house():
    return mush({"w": 46, "floors": 4, "cap": RED, "over": 34, "ch": 26, "seed": 93, "feat": {"flag", "lamp", "stairs"}})


def puff_house():
    img, d = canvas(60, 62)
    d.ellipse((6, 10, 54, 61), fill=(244, 238, 222), outline=INK)
    d.arc((12, 16, 48, 56), 200, 260, fill=WHITE, width=3)
    d.ellipse((24, 4, 36, 14), fill=(120, 100, 80), outline=INK)
    arched_door(d, 25, 61, 9, 14)
    arch_window(d, 14, 32, True)
    arch_window(d, 40, 30)
    for p in ((20, 22), (44, 44), (12, 48), (46, 24)):
        d.point(p, fill=STALK_D)
    img.info["chimney"] = (30, 3)
    img.info["cap"] = (30, 20)
    return img


# ---------- the palace ----------

PW, PH = 440, 277   # the walled grounds; the sprite covers them all
PCX = 220
GB = 200            # foot of the facade inside the sprite


def hedge(d, x, y, w, h):
    """A clipped square hedge seen from the front and a little above."""
    t = max(3, h * 2 // 5)
    d.rectangle((x, y, x + w, y + h), fill=HEDGE_D, outline=INK)
    d.rectangle((x + 1, y + 1, x + w - 1, y + t), fill=HEDGE_L)
    d.line((x + 1, y + t + 1, x + w - 1, y + t + 1), fill=HEDGE)
    for xx in range(x + 3, x + w - 1, 4):
        d.point((xx, y + t + 3), fill=HEDGE)


def cone_tree(d, x, base, h):
    """A clipped cone of yew."""
    d.polygon([(x, base - h), (x + 6, base - 2), (x - 6, base - 2)], fill=HEDGE, outline=INK)
    d.line((x, base - h + 3, x + 4, base - 4), fill=HEDGE_D)
    d.line((x - 1, base - h + 4, x - 3, base - 8), fill=HEDGE_L)
    d.rectangle((x - 1, base - 2, x + 1, base), fill=WOOD_D)


def shutter_window(d, x, y, h, lit=False, w=10):
    """A tall window with a bottle-green shutter on each side; x is the left edge of the pane."""
    for sx in (x - 5, x + w + 1):
        d.rectangle((sx, y, sx + 4, y + h), fill=BOTTLE, outline=INK)
        for yy in range(y + 2, y + h - 1, 2):
            d.line((sx + 1, yy, sx + 3, yy), fill=BOTTLE_D)
    d.rectangle((x, y, x + w, y + h), fill=GLASS_AMBER if lit else GLASS, outline=INK)
    d.line((x + w // 2, y + 1, x + w // 2, y + h - 1), fill=CREAM_STL)
    d.line((x + 1, y + h // 3, x + w - 1, y + h // 3), fill=CREAM_STL)
    if not lit:
        d.point((x + 2, y + 2), fill=GLASS_L)
    d.rectangle((x - 6, y + h + 1, x + w + 6, y + h + 2), fill=SILVER, outline=INK)    # sill
    d.rectangle((x - 2, y - 3, x + w + 2, y - 1), fill=CREAM_STS, outline=INK)         # lintel


def arched_window(d, x, y, h, w=14):
    """A tall lit ballroom window with wine curtains tied back."""
    r = w // 2
    d.pieslice((x, y, x + w, y + w), 180, 360, fill=GLASS_AMBER, outline=INK)
    d.rectangle((x, y + r, x + w, y + h), fill=GLASS_AMBER, outline=INK)
    d.line((x + 1, y + r, x + w - 1, y + r), fill=GLASS_AMBER)
    d.polygon([(x + 1, y + r), (x + 4, y + r), (x + 2, y + h - 1), (x + 1, y + h - 1)], fill=WINE)
    d.polygon([(x + w - 1, y + r), (x + w - 4, y + r), (x + w - 2, y + h - 1), (x + w - 1, y + h - 1)], fill=WINE)
    d.line((x + 1, y + r + 1, x + w - 1, y + r + 1), fill=WINE_D)
    d.point((x + r, y + r + 4), fill=AMBER_L)
    d.rectangle((x - 2, y + h + 1, x + w + 2, y + h + 2), fill=SILVER, outline=INK)


def green_roof(d, x0, x1, top, bot, inset):
    """A hipped roof in bottle-green tiles with silver edges and ridge."""
    pts = [(x0, bot), (x1, bot), (x1 - inset, top), (x0 + inset, top)]
    d.polygon(pts, fill=BOTTLE)
    for i, y in enumerate(range(top + 3, bot, 3)):
        k = (y - top) / max(1, bot - top)
        lx, rx = x0 + inset * (1 - k), x1 - inset * (1 - k)
        d.line((lx + 1, y, rx - 1, y), fill=BOTTLE_D)
        for xx in range(int(lx) + 2 + (i % 2) * 2, int(rx) - 1, 4):
            d.point((xx, y - 1), fill=BOTTLE_L)
    d.polygon(pts, outline=INK)
    d.line((x0 + inset, top + 1, x1 - inset, top + 1), fill=SILVER)
    d.line((x0 + 1, bot - 1, x0 + inset + 1, top + 1), fill=SILVER)
    d.line((x1 - 1, bot - 1, x1 - inset - 1, top + 1), fill=SILVER)
    d.rectangle((x0 - 2, bot, x1 + 2, bot + 2), fill=SILVER, outline=INK)               # silver eaves
    for x in (x0 + inset, x1 - inset):
        d.ellipse((x - 2, top - 3, x + 2, top + 1), fill=SILVER_L, outline=INK)


def balustrade(d, x0, x1, y, h=7):
    d.rectangle((x0, y + h - 2, x1, y + h), fill=CREAM_STS, outline=INK)
    for x in range(x0 + 2, x1 - 1, 4):
        d.rectangle((x, y + 2, x + 1, y + h - 2), fill=SILVER)
    d.rectangle((x0, y, x1, y + 2), fill=SILVER, outline=INK)


def lantern(d, img, x, base, post=14):
    d.line((x, base - post, x, base), fill=IRON, width=2)
    d.rectangle((x - 3, base - post - 6, x + 3, base - post + 1), fill=AMBER, outline=INK)
    d.rectangle((x - 1, base - post - 4, x + 1, base - post - 1), fill=AMBER_L)
    d.polygon([(x - 4, base - post - 6), (x, base - post - 9), (x + 4, base - post - 6)], fill=IRON, outline=INK)
    glow(img, x, base - post - 3, 7, a=70)


def statue(d, x, base):
    """A white stone statue of Julius in his hat, on a cream plinth."""
    d.rectangle((x - 5, base - 7, x + 5, base), fill=CREAM_STS, outline=INK)
    d.rectangle((x - 6, base - 9, x + 6, base - 7), fill=CREAM_STL, outline=INK)
    d.rectangle((x - 3, base - 19, x + 3, base - 9), fill=STONE_L, outline=INK)
    d.rectangle((x - 2, base - 23, x + 2, base - 19), fill=STONE_L, outline=INK)
    d.rectangle((x - 4, base - 25, x + 4, base - 23), fill=WHITE, outline=INK)
    d.line((x + 2, base - 18, x + 2, base - 10), fill=STONE)


def topiary(d, x, base, r=5):
    d.rectangle((x - 3, base - 3, x + 3, base), fill=CREAM_ST, outline=INK)
    d.line((x, base - 3, x, base - 5), fill=WOOD_D)
    d.ellipse((x - r, base - 5 - 2 * r, x + r, base - 5), fill=HEDGE, outline=INK)
    d.arc((x - r + 2, base - 3 - 2 * r, x + r - 2, base - 7), 200, 280, fill=HEDGE_L)


def lawn(d, x0, y0, x1, y1):
    """A mown lawn panel inside a low clipped hedge border."""
    d.rectangle((x0, y0, x1, y1), fill=HEDGE_D, outline=INK)
    d.rectangle((x0 + 3, y0 + 3, x1 - 3, y1 - 3), fill=GRASS)
    for x in range(x0 + 3, x1 - 3, 8):
        d.rectangle((x, y0 + 3, min(x + 3, x1 - 3), y1 - 3), fill=GRASS_L)
    d.line((x0 + 1, y0 + 1, x1 - 1, y0 + 1), fill=HEDGE_L)


def flower_bed(d, x0, y0, x1, y1, seed):
    r = random.Random(seed)
    d.rectangle((x0, y0, x1, y1), fill=(96, 70, 50), outline=INK)
    cols = (WHITE, YELLOW, WINE_L, (170, 190, 240), WHITE)
    for j, y in enumerate(range(y0 + 2, y1 - 1, 3)):
        c = cols[(j + seed) % len(cols)]
        for x in range(x0 + 2 + j % 2, x1 - 1, 3):
            d.point((x, y), fill=c if r.random() < .85 else HEDGE)
            d.point((x, y + 1), fill=HEDGE_D)


def pool(d, x0, y0, x1, y1):
    d.rectangle((x0, y0, x1, y1), fill=CREAM_STL, outline=INK)
    d.rectangle((x0 + 3, y0 + 3, x1 - 3, y1 - 2), fill=(90, 170, 210), outline=CREAM_STD)
    for x in range(x0 + 8, x1 - 8, 14):
        d.line((x, y0 + 5, x + 5, y0 + 5), fill=(190, 230, 250))


def gazebo(d, x, base):
    """A small garden pavilion: cream columns under a green pointed roof."""
    d.ellipse((x - 16, base - 6, x + 16, base + 2), fill=CREAM_STL, outline=INK)
    for cx in (x - 12, x - 4, x + 4, x + 12):
        d.rectangle((cx - 1, base - 20, cx + 1, base - 2), fill=CREAM_ST, outline=INK)
    d.rectangle((x - 9, base - 8, x + 9, base - 4), fill=WINE)                    # a bench with a wine cushion
    d.polygon([(x - 17, base - 20), (x + 17, base - 20), (x, base - 34)], fill=BOTTLE, outline=INK)
    d.line((x - 15, base - 21, x, base - 33), fill=SILVER)
    d.line((x + 15, base - 21, x, base - 33), fill=SILVER)
    d.rectangle((x - 18, base - 21, x + 18, base - 19), fill=SILVER, outline=INK)
    d.ellipse((x - 2, base - 38, x + 2, base - 34), fill=SILVER_L, outline=INK)


DY = 16     # the house sits this far below the top of the grounds sprite


def house():
    """The villa itself, drawn with its facade foot at GB; palace() places it in the grounds."""
    img, d = canvas(PW, GB + 12)
    wl0, wl1, wr0, wr1 = PCX - 190, PCX - 78, PCX + 78, PCX + 190
    # wing roofs and chimneys
    for x0, x1 in ((wl0, wl1 + 6), (wr0 - 6, wr1)):
        green_roof(d, x0 - 3, x1 + 3, 78, 108, 22)
    chim = []
    for cx in (wl0 + 34, wr0 + 36, wr1 - 34):
        d.rectangle((cx - 4, 64, cx + 4, 92), fill=CREAM_ST, outline=INK)
        d.rectangle((cx + 1, 65, cx + 3, 91), fill=CREAM_STS)
        d.rectangle((cx - 6, 60, cx + 6, 64), fill=SILVER, outline=INK)
        chim.append((cx, 58))
    img.info["chimneys"] = chim[1:]          # the kitchen is under the east wing
    # walls of the wings and the middle block
    for x0, x1, top in ((wl0, wl1, 110), (wr0, wr1, 110), (wl1, wr0, 102)):
        d.rectangle((x0, top, x1, GB), fill=CREAM_ST, outline=INK)
        for y in range(top + 6, GB - 8, 6):                 # faint stone courses
            d.line((x0 + 1, y, x1 - 1, y), fill=shade(CREAM_ST, -8))
        for qx in (x0 + 1, x1 - 6):                          # quoins
            for k, y in enumerate(range(top + 2, GB - 8, 7)):
                d.rectangle((qx + (0 if k % 2 else 1), y, qx + 5, y + 5), fill=CREAM_STL if k % 2 else CREAM_STS)
        d.line((x0, top, x0, GB), fill=INK)
        d.line((x1, top, x1, GB), fill=INK)
    d.line((wl1, 102, wl1, GB), fill=INK, width=2)
    d.line((wr0, 102, wr0, GB), fill=INK, width=2)
    # the flat roof terrace over the middle block, with the office pavilion at its back
    d.rectangle((wl1 - 2, 80, wr0 + 2, 100), fill=BOTTLE, outline=INK)
    for y in range(83, 100, 4):
        d.line((wl1, y, wr0, y), fill=BOTTLE_D)
        for x in range(wl1 + (y // 4 % 2) * 3, wr0, 6):
            d.point((x, y - 1), fill=BOTTLE_L)
    px0, px1 = PCX - 40, PCX + 40
    green_roof(d, px0 - 4, px1 + 4, 24, 48, 14)
    d.rectangle((px0, 50, px1, 88), fill=CREAM_ST, outline=INK)
    d.rectangle((px0, 50, px1, 53), fill=CREAM_STS, outline=INK)
    d.rectangle((PCX - 22, 58, PCX + 22, 82), fill=GLASS_AMBER, outline=INK)       # the big office window
    for x in (PCX - 11, PCX, PCX + 11):
        d.line((x, 59, x, 81), fill=SILVER_D)
    d.polygon([(PCX - 21, 59), (PCX - 13, 59), (PCX - 18, 81), (PCX - 21, 81)], fill=WINE)
    d.polygon([(PCX + 21, 59), (PCX + 13, 59), (PCX + 18, 81), (PCX + 21, 81)], fill=WINE)
    d.rectangle((PCX - 24, 83, PCX + 24, 85), fill=SILVER, outline=INK)
    for x in (px0 + 7, px1 - 7):
        d.rectangle((x - 2, 56, x + 2, 86), fill=CREAM_STL, outline=INK)          # pilasters
    d.line((PCX, 24, PCX, 4), fill=INK, width=2)                                    # flag on the pavilion
    d.polygon([(PCX + 1, 5), (PCX + 17, 8), (PCX + 1, 13)], fill=WINE, outline=INK)
    d.line((PCX + 2, 9, PCX + 12, 9), fill=SILVER)
    d.rectangle((PCX + 2, 6, PCX + 4, 7), fill=MAGENTA)
    d.ellipse((PCX - 2, 1, PCX + 2, 5), fill=SILVER_L, outline=INK)
    for x in (wl1 + 6, wr0 - 6):                                                    # lamps on the terrace
        lantern(d, img, x, 92, 8)
        d = ImageDraw.Draw(img)
    balustrade(d, wl1 - 2, wr0 + 2, 94, 8)
    d.rectangle((wl1 - 4, 102, wr0 + 4, 105), fill=SILVER, outline=INK)            # cornice
    # cornice between the floors and the plinth
    d.rectangle((wl0 - 1, 152, wr1 + 1, 155), fill=CREAM_STL, outline=INK)
    d.line((wl0, 155, wr1, 155), fill=SILVER_D)
    d.rectangle((wl0 - 2, 190, wr1 + 2, GB), fill=CREAM_STS, outline=INK)
    for x in range(wl0 + 14, wr1 - 10, 28):                                         # basement windows; the kitchen glows
        if abs(x - PCX) > 40:
            d.rectangle((x, 193, x + 8, 197), fill=GLASS_AMBER if x > PCX else GLASS, outline=INK)
            d.line((x + 3, 193, x + 3, 197), fill=IRON)
            d.line((x + 6, 193, x + 6, 197), fill=IRON)
    # windows of the wings
    for x0 in (wl0, wr0):
        for k, x in enumerate((x0 + 16, x0 + 51, x0 + 86)):
            shutter_window(d, x, 118, 28, lit=(k + x0) % 3 == 1)
            shutter_window(d, x, 162, 24, lit=(k + x0) % 4 == 0)
    # the ballroom: five tall arched windows, wine banners between the outer ones
    for k, x in enumerate((-62, -32, 0, 32, 62)):
        arched_window(d, PCX + x - 7, 112, 36)
    for x in (-47, 47):
        d.rectangle((PCX + x - 4, 108, PCX + x + 4, 132), fill=WINE, outline=INK)
        d.polygon([(PCX + x - 4, 132), (PCX + x, 137), (PCX + x + 4, 132)], fill=WINE, outline=INK)
        d.line((PCX + x - 3, 111, PCX + x + 3, 111), fill=SILVER)
        d.ellipse((PCX + x - 2, 118, PCX + x + 2, 122), fill=SILVER_L)
    # ground floor of the middle block
    for x in (-60, 50):
        shutter_window(d, PCX + x, 162, 24, lit=True)
    # portico with a balcony over it
    d.rectangle((PCX - 38, 156, PCX + 38, GB), fill=CREAM_STS, outline=INK)
    d.rectangle((PCX - 9, 168, PCX + 9, GB), fill=BOTTLE_D, outline=INK)               # double door
    d.rectangle((PCX - 8, 172, PCX - 1, GB - 1), fill=BOTTLE, outline=INK)
    d.rectangle((PCX + 1, 172, PCX + 8, GB - 1), fill=BOTTLE, outline=INK)
    d.rectangle((PCX - 8, 168, PCX + 8, 171), fill=GLASS_AMBER, outline=INK)
    for x in (PCX - 3, PCX + 2):
        d.rectangle((x, 184, x + 1, 186), fill=SILVER_L)
    for x in (-34, -20, 15, 29):                                                        # columns
        d.rectangle((PCX + x, 160, PCX + x + 5, GB - 2), fill=CREAM_STL, outline=INK)
        d.line((PCX + x + 4, 161, PCX + x + 4, GB - 3), fill=CREAM_STS)
        d.rectangle((PCX + x - 1, 158, PCX + x + 6, 161), fill=SILVER, outline=INK)
        d.rectangle((PCX + x - 1, GB - 3, PCX + x + 6, GB), fill=CREAM_STS, outline=INK)
    d.rectangle((PCX - 40, 151, PCX + 40, 158), fill=CREAM_STL, outline=INK)          # entablature
    d.line((PCX - 39, 156, PCX + 39, 156), fill=SILVER)
    balustrade(d, PCX - 40, PCX + 40, 144, 7)
    for x in (-34, 30):                                                                 # urns of magenta flowers
        d.rectangle((PCX + x, GB + 1, PCX + x + 5, GB + 6), fill=SILVER, outline=INK)
        d.ellipse((PCX + x - 1, GB - 3, PCX + x + 6, GB + 2), fill=HEDGE_D, outline=INK)
        d.point((PCX + x + 1, GB - 2), fill=MAGENTA)
        d.point((PCX + x + 4, GB - 1), fill=MAGENTA)
    # steps and the wine carpet down to the gate
    for k in range(3):
        d.rectangle((PCX - 30 + k * 3, GB + 1 + k * 3, PCX + 30 - k * 3, GB + 4 + k * 3), fill=CREAM_STL, outline=INK)
    return img


def palace():
    """Julius's palace: the only building in Pajser that is not a mushroom. A symmetrical villa of cream
    stone with bottle-green shutters and roofs, inside walled grounds with a formal garden.
    Basement: kitchen. Ground floor: entrance hall and the portrait gallery. First floor: the ballroom.
    The middle block has a flat roof terrace, with the office in a small pavilion at its back."""
    rng = random.Random(11)
    img, d = canvas(PW, PH)
    back = 6
    G = GB + DY                     # foot of the facade in the sprite
    # the grounds: cream paving inside a low wall with cut front corners
    grounds = [(0, back), (PW - 1, back), (PW - 1, PH - 31), (PW - 31, PH - 1), (30, PH - 1), (0, PH - 31)]
    pave = Image.new("RGBA", (PW, PH), CREAM_ST)
    pd = ImageDraw.Draw(pave)
    for y in range(0, PH, 8):
        pd.line((0, y, PW, y), fill=CREAM_STS)
        for x in range((y // 8 % 2) * 8, PW, 16):
            pd.line((x, y, x, y + 8), fill=CREAM_STS)
    for _ in range(260):
        x, y = rng.randint(0, PW), rng.randint(0, PH)
        pd.rectangle((x, y, x + 2, y + 1), fill=rng.choice((CREAM_STL, CREAM_STL, CREAM_STS)))
    m = Image.new("L", (PW, PH), 0)
    ImageDraw.Draw(m).polygon(grounds, fill=255)
    img.paste(pave, (0, 0), m)
    d = ImageDraw.Draw(img)
    # back wall and side walls
    d.rectangle((0, back, PW - 1, back + 10), fill=CREAM_ST, outline=INK)
    d.rectangle((0, back, PW - 1, back + 3), fill=CREAM_STL, outline=INK)
    d.line((1, back + 1, PW - 2, back + 1), fill=SILVER)
    for x in range(10, PW - 4, 10):
        d.line((x, back + 4, x, back + 9), fill=CREAM_STS)
    for x in (0, PW - 7):
        d.rectangle((x, back, x + 6, PH - 31), fill=CREAM_STL, outline=INK)
        d.line((x + 3, back + 1, x + 3, PH - 32), fill=SILVER)
    # the back garden, west: two lawns with topiary, a long pool between statues, a flower border
    lawn(d, 22, 24, 78, 44)
    lawn(d, 88, 24, 146, 44)
    topiary(d, 50, 40)
    topiary(d, 117, 40)
    pool(d, 30, 54, 140, 66)
    statue(d, 20, 76)
    statue(d, 150, 76)
    flower_bed(d, 30, 72, 140, 80, 1)
    # the back garden, east: lawns, flower beds and a garden pavilion between the kitchen chimneys
    lawn(d, 294, 24, 350, 44)
    lawn(d, 360, 24, 418, 44)
    topiary(d, 322, 40)
    topiary(d, 389, 40)
    flower_bed(d, 294, 56, 330, 80, 2)
    flower_bed(d, 384, 56, 420, 80, 3)
    gazebo(d, 357, 80)
    # behind the office pavilion: a flower bed and two topiary balls
    flower_bed(d, 160, 22, 280, 30, 4)
    for x in (156, 284):
        topiary(d, x, 34, 4)
    for x in (16, PW - 16):                                                          # yew cones along the side walls
        for base in range(100, 250, 30):
            cone_tree(d, x, base, 18)
    # ----- the house -----
    h = house()
    img.alpha_composite(h, (0, DY))
    img.info["chimneys"] = [(x, y + DY) for x, y in h.info["chimneys"]]
    d = ImageDraw.Draw(img)
    # flower borders along the front of the wings
    flower_bed(d, 36, G + 2, 180, G + 7, 5)
    flower_bed(d, PW - 181, G + 2, PW - 37, G + 7, 6)
    # the wine carpet from the steps to the gate
    d.rectangle((PCX - 7, G + 9, PCX + 7, PH - 14), fill=WINE)
    d.line((PCX - 7, G + 9, PCX - 7, PH - 14), fill=WINE_D)
    d.line((PCX + 7, G + 9, PCX + 7, PH - 14), fill=WINE_D)
    d.line((PCX - 5, G + 10, PCX - 5, PH - 14), fill=SILVER_D)
    d.line((PCX + 5, G + 10, PCX + 5, PH - 14), fill=SILVER_D)
    # the front garden, either side of the carpet: a lawn with a statue, a flower bed, a hedge with topiary
    for side in (-1, 1):
        def X(a, b):
            return (PCX + side * a, PCX + side * b) if side > 0 else (PCX - b, PCX - a)
        xa, xb = X(112, 180)
        lawn(d, xa, G + 12, xb, PH - 18)
        statue(d, (xa + xb) // 2, PH - 22)
        xa, xb = X(32, 104)
        flower_bed(d, xa, G + 12, xb, G + 22, 7 + side)
        d.rectangle((xa, PH - 26, xb, PH - 20), fill=HEDGE_D, outline=INK)
        d.line((xa + 1, PH - 25, xb - 1, PH - 25), fill=HEDGE_L)
        for x in (xa + 8, (xa + xb) // 2, xb - 8):
            topiary(d, x, PH - 24, 4)
    for x in (-20, 20):
        for base in (G + 14, PH - 16):
            lantern(d, img, PCX + x, base, 10)
            d = ImageDraw.Draw(img)
    # the low wall along the front, with an iron gate
    d.rectangle((30, PH - 13, PW - 31, PH - 1), fill=CREAM_ST, outline=INK)
    d.rectangle((30, PH - 13, PW - 31, PH - 10), fill=CREAM_STL, outline=INK)
    d.line((31, PH - 12, PW - 32, PH - 12), fill=SILVER)
    for y in (PH - 6,):
        for x in range(34, PW - 31, 10):
            d.line((x, PH - 9, x, PH - 2), fill=CREAM_STS)
        d.line((31, y, PW - 32, y), fill=CREAM_STS)
    for sx, ex in ((0, 30), (PW - 1, PW - 31)):                                       # cut corners
        d.polygon([(sx, PH - 31), (ex, PH - 13), (ex, PH - 1), (sx, PH - 19)], fill=CREAM_ST, outline=INK)
        d.line((sx, PH - 30, ex, PH - 12), fill=SILVER)
    d.rectangle((PCX - 15, PH - 14, PCX + 15, PH - 1), fill=CREAM_ST)                 # gap for the gate
    d.rectangle((PCX - 13, PH - 14, PCX + 13, PH - 1), fill=CREAM_STS)
    for x in range(PCX - 13, PCX + 14, 6):
        d.line((x, PH - 14, x, PH - 1), fill=CREAM_ST)
    for x in (PCX - 23, PCX + 15):                                                    # gate pillars with lanterns
        d.rectangle((x, PH - 30, x + 8, PH - 1), fill=CREAM_ST, outline=INK)
        d.rectangle((x - 1, PH - 32, x + 9, PH - 29), fill=SILVER, outline=INK)
        d.rectangle((x + 6, PH - 29, x + 7, PH - 2), fill=CREAM_STS)
        lantern(d, img, x + 4, PH - 32, 2)
        d = ImageDraw.Draw(img)
    for side in (-1, 1):                                                              # the iron gate, standing open
        xa, xb = PCX + side * 15, PCX + side * 9
        for x in range(min(xa, xb), max(xa, xb) + 1, 2):
            d.line((x, PH - 26 + abs(x - xa) // 2, x, PH - 3), fill=IRON)
            d.point((x, PH - 27 + abs(x - xa) // 2), fill=SILVER_L)
        d.line((xa, PH - 20, xb, PH - 18), fill=IRON)
        d.line((xa, PH - 8, xb, PH - 7), fill=IRON)
    img.info["gate"] = (PCX, PH - 1)
    img.info["door"] = (PCX, G + 10)
    return img


def sokol(color, hat=None):
    """A placeholder elite fighter, recoloured from the plain player sprite."""
    def extra(d):
        d.rectangle((4, 0, 11, 2), fill=color)
        d.point((8, 7), fill=SILVER_L)
    return person((50, 40, 60), color, (50, 46, 64), extra)


# ---------- layout ----------

ROADS = [  # (points, width)
    ([(250, 705), (330, 668), (420, 622), (520, 566), (620, 520), (710, 484), (790, 446), (860, 428)], 38),   # main street
    ([(290, 352), (400, 356), (500, 352), (620, 352), (735, 356)], 26),                                      # Mayor street
    ([(430, 622), (392, 560), (350, 480), (318, 410), (304, 356)], 24),
    ([(500, 352), (500, 300), (500, 226)], 20),                                                              # Mayor's lane
    ([(1105, 335), (1160, 390), (1215, 470), (1272, 540)], 30),                                              # east gate road
    ([(1000, 430), (1030, 520), (1015, 620), (1050, 720), (1085, 800), (1110, 896)], 30),                    # south-east road
    ([(570, 566), (600, 660), (640, 760), (690, 896)], 30),                                                  # south gate road
    ([(290, 352), (268, 260), (290, 150), (320, 60), (310, 0)], 28),                                         # north gate road
    ([(1115, 300), (1170, 230), (1230, 160), (1280, 100)], 28),                                              # north-east road
    ([(620, 520), (740, 560), (850, 580), (1015, 620)], 26),                                                 # market to the farms
    ([(560, 660), (450, 700), (380, 760), (330, 820)], 20),
    ([(690, 800), (800, 830), (930, 800), (1050, 720)], 20),                                                 # south farm lane
    ([(1030, 520), (1130, 560), (1272, 600)], 20),                                                           # east farm lane
    ([(330, 560), (270, 520), (230, 480)], 12),                                                              # alleys
    ([(700, 600), (730, 680), (770, 740)], 12),
    ([(880, 520), (900, 470), (880, 440)], 12),
    ([(1200, 230), (1160, 300), (1130, 360)], 12),
]
PLAZA = blob(520, 548, 100, 50, 21, jag=0.1)
SQUARE = blob(920, 355, 196, 80, 22, jag=0.06, n=22)
PALACE_BOTTOM = 276   # front wall of the grounds
PALACE_X = 920 - PCX
LANDING = (8, 560, 262, 800)
FARM_E = blob(1185, 705, 100, 165, 23, jag=0.1)
FARM_S = blob(840, 840, 230, 54, 24, jag=0.1)
ALLOWED = [(6, 30, 1274, 890)]
OLD_ALLOWED = [(30, 40, 275, 540), (275, 60, 725, 720), (270, 720, 640, 892), (725, 440, 1090, 760), (1115, 20, 1272, 500)]
CAP_ROW_BOTTOM = 330
CAP_ROW = [(335, 28, 3, RED, 20), (395, 26, 4, PURPLE, 20), (450, 24, 3, ORANGE, 22),
           (560, 30, 4, TEAL, 22), (625, 28, 3, PINK, 22), (690, 26, 4, YELLOW, 20)]


def poly_mask(*polys):
    m = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(m)
    for p in polys:
        md.polygon(p, fill=255)
    return m


def road_paths():
    return [(wobble(p, amount=w / 8, seed=40 + i), w) for i, (p, w) in enumerate(ROADS)]


def road_mask():
    m = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(m)
    for pts, w in road_paths():
        md.line(pts, fill=255, width=w, joint="curve")
        for x, y in pts:
            md.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=255)
    md.polygon(PLAZA, fill=255)
    md.polygon(SQUARE, fill=255)
    return m


class Town:
    """Sprites placed on the map, with collision against the streets and each other."""

    def __init__(self):
        self.road = road_mask()
        block = self.road.copy()
        bd = ImageDraw.Draw(block)
        bd.rectangle((PALACE_X - 6, 0, PALACE_X + PW + 6, PALACE_BOTTOM - 30), fill=255)   # the palace grounds
        bd.rectangle((PALACE_X + 24, 0, PALACE_X + PW - 24, PALACE_BOTTOM + 2), fill=255)
        bd.rectangle(LANDING, fill=255)
        self.block = block
        self.allowed = Image.new("L", (W, H), 0)
        ad = ImageDraw.Draw(self.allowed)
        for r in ALLOWED:
            ad.rectangle(r, fill=255)
        ad.polygon(FARM_E, fill=0)
        ad.polygon(FARM_S, fill=0)
        self.items = []    # (bottom, sprite, x, kind, name)
        self.rects = []
        self.named = {}

    @staticmethod
    def rect_of(spr, x, bottom, pad=0):
        return (x + pad, bottom - spr.height + 1, x + spr.width - pad, bottom + 1)

    def free(self, r, grow=2, roads=True, within=False):
        r = (int(r[0]), int(r[1]), int(r[2]), int(r[3]))
        if r[0] < 0 or r[1] < 0 or r[2] > W or r[3] > H:
            return False
        g = (r[0] - grow, r[1] - grow, r[2] + grow, r[3] + grow)
        if roads and self.block.crop(g).getbbox():
            return False
        if within and self.allowed.crop(r).getextrema()[0] < 255:
            return False
        for q in self.rects:
            if g[0] < q[2] and g[2] > q[0] and g[1] < q[3] and g[3] > q[1]:
                return False
        return True

    def put(self, spr, x, bottom, kind="prop", name=None, pad=0, reserve=True):
        x, bottom = int(x), int(bottom)
        self.items.append((bottom, spr, x, kind, name))
        if reserve:
            self.rects.append(self.rect_of(spr, x, bottom, pad))
        if name:
            self.named[name] = (x + spr.width // 2, bottom - spr.height, bottom, x, spr)

    def put_near(self, spr, cx, bottom, kind="house", name=None, pad=M, radius=90, **kw):
        offs = sorted(((dx, dy) for dx in range(-radius, radius + 1, 6) for dy in range(-radius, radius + 1, 6)),
                      key=lambda o: o[0] ** 2 + o[1] ** 2)
        for dx, dy in offs:
            x = cx + dx - spr.width // 2
            b = bottom + dy
            if self.free(self.rect_of(spr, x, b, pad), **kw):
                self.put(spr, x, b, kind, name, pad)
                return True
        print("no room for", name or kind, "near", cx, bottom)
        return False


def rand_spec(rng):
    fl = rng.choices([1, 2, 3, 4], [4, 6, 4, 2])[0]
    feat = set(rng.sample(["stairs", "lamp", "shelves", "flowers", "awning", "smoke", "ladder", "sign", "lamp", "smoke"], rng.randint(0, 3)))
    if rng.random() < .1:
        feat.add("bulb")
    spec = {"w": rng.randint(18, 32), "floors": fl, "cap": rng.choice(CAPS), "over": rng.randint(12, 26),
            "ch": rng.randint(13, 21), "seed": rng.randint(0, 10 ** 6), "feat": feat}
    if rng.random() < .14:
        spec["lean"] = rng.choice((-4, -3, 3, 4))
    if fl == 1:
        spec["over"] = rng.randint(22, 32)
        spec["w"] = rng.randint(22, 30)
    return spec


def build_town():
    t = Town()
    rng = random.Random(2026)
    pal = palace()
    t.put(pal, PALACE_X, PALACE_BOTTOM, "special", "palace")
    # a few wild giant mushrooms outside the side walls lean over into the grounds
    for k, (cx, bottom, lean) in enumerate(((PALACE_X - 28, 112, 5), (PALACE_X - 16, 222, 3),
                                            (PALACE_X + PW + 26, 96, -5), (PALACE_X + PW + 18, 204, -4))):
        r = random.Random(880 + k)
        spr = mush({"w": r.randint(30, 36), "floors": 3 + k % 2, "cap": (TEAL, ORANGE, PURPLE, RED)[k], "over": r.randint(40, 50),
                    "ch": r.randint(26, 30), "seed": 880 + k, "feat": {"wild"}, "lean": lean})
        t.put(spr, cx - spr.width // 2, bottom, "giant", "lean%d" % k, M)
    # the row of tall mushrooms whose caps are joined by rope bridges
    row = []
    for i, (cx, w, fl, c, over) in enumerate(CAP_ROW):
        spec = {"w": w, "floors": fl, "cap": c, "over": over, "ch": 20, "seed": 300 + i,
                "feat": {"lamp"} | ({"stairs"} if i == 0 else set()) | ({"stairs", "shelves"} if i == 5 else {"shelves"} if i in (1, 3) else set())}
        if i == 5:
            spec["feat"] = {"lamp", "stairs"}
        spr = mush(spec)
        x = cx - spr.width // 2
        t.put(spr, x, CAP_ROW_BOTTOM, "house", "row%d" % i, M)
        row.append((cx, CAP_ROW_BOTTOM, spr))
    t.row = row
    t.put_near(mayor_house(), 500, 212, "house", "mayor", radius=8)
    t.put_near(fountain(), 920, 380, "special", "fountain", pad=0, radius=4, roads=False)
    # stalls on the plaza
    for i, (x, y, col, tr) in enumerate(((440, 520, RED, False), (480, 508, TEAL, False), (556, 512, PURPLE, False),
                                         (596, 526, ORANGE, True), (452, 590, YELLOW, False), (574, 596, PINK, False))):
        t.put(stall(col, tr), x - 19, y, "stall", "trinkets" if tr else None, reserve=False)
    # named places
    t.put_near(inn(), 760, 560, "house", "inn", radius=70)
    t.put_near(puff_house(), 300, 620, "house", "apothecary", pad=4, radius=90, within=True)
    t.put_near(mush({"w": 34, "floors": 3, "cap": PINK, "over": 28, "ch": 22, "seed": 5, "feat": {"awning", "lamp", "sign"}}),
               400, 470, "house", "trinket", radius=80, within=True)
    t.put_near(mush({"w": 36, "floors": 2, "cap": BROWNCAP, "over": 26, "ch": 20, "seed": 6, "feat": {"smoke", "sign", "stairs"}}),
               840, 700, "house", "bakery", radius=90, within=True)
    t.put_near(mush({"w": 30, "floors": 3, "cap": BLUE, "over": 24, "ch": 20, "seed": 7, "feat": {"lamp", "sign", "ladder"}}),
               1200, 190, "house", "watch", radius=140)
    t.put_near(barn(), 1150, 650, "house", "farm_e", radius=90, roads=False)
    t.put_near(barn(), 760, 850, "house", "farm_s", radius=40, roads=False)
    # filler houses
    placed = 0
    for _ in range(60000):
        spec = rand_spec(rng)
        spr = mush(spec)
        x = rng.randint(20, 1272 - spr.width)
        b = rng.randint(80, 880)
        if not t.allowed.getpixel((x + spr.width // 2, b)):
            continue
        if t.free(t.rect_of(spr, x, b, M), grow=2, within=True):
            t.put(spr, x, b, "house", None, M)
            placed += 1
    for _ in range(50000):
        spec = rand_spec(rng)
        spec.update({"w": rng.randint(14, 20), "floors": rng.choice((1, 1, 2, 2, 3)), "over": rng.randint(10, 18), "ch": rng.randint(11, 16)})
        spec["feat"] = set(f for f in spec["feat"] if f not in ("stairs", "shelves", "ladder"))
        spec.pop("lean", None)
        spr = mush(spec)
        x = rng.randint(20, 1272 - spr.width)
        b = rng.randint(60, 888)
        if not t.allowed.getpixel((x + spr.width // 2, b)):
            continue
        if t.free(t.rect_of(spr, x, b, M), grow=1, within=True):
            t.put(spr, x, b, "house", None, M)
            placed += 1
    t.placed = placed
    return t


# ---------- ground ----------

def ground(img, town):
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, W, H), fill=GRASS)
    rng = random.Random(5)
    for i in range(90):
        pts = blob(rng.randint(0, W), rng.randint(0, H), rng.randint(30, 100), rng.randint(18, 56), 100 + i)
        d.polygon(pts, fill=rng.choice((GRASS_L, GRASS_L, GRASS_S, GRASS_S, GRASS)))
    for i in range(14):  # deep shade in the outskirts
        pts = blob(rng.choice((rng.randint(0, 260), rng.randint(0, W))), rng.choice((rng.randint(0, 60), rng.randint(0, H))), rng.randint(30, 60), rng.randint(14, 28), 300 + i)
        d.polygon(pts, fill=GRASS_D)
    for _ in range(9000):
        x, y = rng.randint(0, W - 1), rng.randint(0, H - 1)
        c = rng.choice((GRASS_L, GRASS_S, GRASS_S, GRASS_D))
        d.line((x, y, x, y - 2), fill=c)
        d.point((x + 1, y - 1), fill=c)
    for _ in range(900):
        x, y = rng.randint(0, W - 1), rng.randint(0, H - 1)
        c = rng.choice((WHITE, YELLOW, PINK, WHITE, (200, 150, 240)))
        d.rectangle((x, y, x + 1, y + 1), fill=c)
    # mushroom farms: soil with rows of small mushrooms and a fence
    for poly, seed in ((FARM_E, 1), (FARM_S, 2)):
        d.polygon(poly, fill=SOIL, outline=SOIL_D)
        xs = [p[0] for p in poly]
        ys = [p[1] for p in poly]
        fm = poly_mask(poly)
        r = random.Random(seed)
        for y in range(int(min(ys)) + 8, int(max(ys)) - 4, 16):
            for x in range(int(min(xs)) + 6, int(max(xs)) - 4, 14):
                if x < W and y + 8 < H and fm.getpixel((x, y)) and fm.getpixel((x, y + 8)) and not town.road.getpixel((x, y)):
                    d.line((x - 6, y + 8, x + 6, y + 8), fill=SOIL_D)
                    c = r.choice(CAPS)
                    d.rectangle((x - 1, y + 1, x + 1, y + 7), fill=STALK, outline=INK)
                    d.pieslice((x - 5, y - 4, x + 5, y + 6), 180, 360, fill=c, outline=INK)
                    d.point((x - 2, y - 1), fill=WHITE)
        for p, q in zip(poly, poly[1:] + poly[:1]):
            n = int(math.hypot(q[0] - p[0], q[1] - p[1]) // 12)
            for k in range(n):
                px, py = p[0] + (q[0] - p[0]) * k / n, p[1] + (q[1] - p[1]) * k / n
                d.line((px, py - 5, px, py + 1), fill=WOOD_D, width=2)
        d.line(poly + poly[:1], fill=WOOD_L, width=1)
    # streets: sandy cobbles with a darker edge
    paths = road_paths()
    for extra, col in ((4, PATH_E), (0, PATH)):
        for pts, w in paths:
            d.line(pts, fill=col, width=w + extra, joint="curve")
            for x, y in pts:
                rr = (w + extra) / 2
                d.ellipse((x - rr, y - rr, x + rr, y + rr), fill=col)
        outline = PLAZA if extra else None
        d.polygon(PLAZA, fill=col)
    d.polygon(PLAZA, fill=PATH, outline=PATH_E)
    # cobbles
    rm = town.road
    for _ in range(9000):
        x, y = rng.randint(0, W - 3), rng.randint(0, H - 3)
        if rm.getpixel((x, y)):
            c = rng.choice((PATH_D, PATH_L, PATH_L, PATH_D, (210, 184, 126)))
            d.rectangle((x, y, x + rng.randint(1, 3), y + 1), fill=c)
    # the square before the palace gate: cream stone slabs with a bottle-green inlay
    tile = Image.new("RGBA", (W, H))
    td = ImageDraw.Draw(tile)
    td.rectangle((0, 0, W, H), fill=CREAM_ST)
    for y in range(0, H, 14):
        td.line((0, y, W, y), fill=CREAM_STS)
        for x in range((y // 14 % 2) * 10, W, 20):
            td.line((x, y, x, y + 14), fill=CREAM_STS)
    for x, y in ((920, 355),):
        for a in range(0, 360, 45):
            td.line((x, y, x + 170 * math.cos(math.radians(a)), y + 70 * math.sin(math.radians(a))), fill=CREAM_STD)
        for rx, ry in ((70, 28), (110, 44), (170, 70)):
            td.ellipse((x - rx, y - ry, x + rx, y + ry), outline=BOTTLE, width=2)
    for _ in range(500):
        x, y = rng.randint(0, W), rng.randint(0, H)
        td.rectangle((x, y, x + 3, y + 1), fill=rng.choice((CREAM_STL, CREAM_STL, CREAM_STS)))
    sm = poly_mask(SQUARE)
    img.paste(tile.convert("RGB"), (0, 0), sm)
    d.line(SQUARE + SQUARE[:1], fill=CREAM_STD, width=3)
    d.line(SQUARE + SQUARE[:1], fill=CREAM_STL, width=1)
    # a few flat stepping stones into the meadow
    for x in range(232, 262, 10):
        d.ellipse((x, 700 + (x % 7), x + 6, 704 + (x % 7)), fill=PATH_D)


# ---------- the city ----------

def put_decor(t):
    rng = random.Random(77)
    # lamps along the streets
    for pts, w in road_paths()[:10]:
        for k in range(2, len(pts) - 1, 4):
            x, y = pts[k]
            spr = lamp()
            sx = int(x + w / 2 + 4) if k % 8 == 2 else int(x - w / 2 - 12)
            if t.free(t.rect_of(spr, sx, int(y) + 12), grow=0, roads=False):
                t.put(spr, sx, int(y) + 12, "prop")
    for x, y in ((760, 300), (1080, 300), (790, 420), (1060, 420), (860, 285), (980, 285)):
        t.put(lamp(), x, y, "prop", reserve=False)
    for x, y in ((820, 300), (1020, 300), (780, 372), (1062, 372)):
        t.put(box_hedge(), x - 8, y, "prop", reserve=False)
    for x in (780, 1050):
        t.put(banner(), x, 330, "prop", reserve=False)
    # puffballs and bouncy caps in the streets
    for i, (x, y) in enumerate(((414, 590), (655, 520), (366, 368), (700, 420), (610, 640), (1040, 470))):
        t.put(puffball(burst=(i in (1, 4))), x - 10, y, "prop", reserve=False)
    for x, y in ((356, 432), (452, 632), (690, 368)):
        t.put(bouncy(), x - 17, y, "prop", "bounce%d" % x, reserve=False)
    # market crates, barrels, baskets
    for x, y in ((470, 602), (540, 530), (600, 560), (520, 610)):
        t.put(barrel(), x, y, "prop", reserve=False)
    for x, y in ((500, 535), (420, 570), (588, 600)):
        t.put(crates(), x, y, "prop", reserve=False)
    # scarecrows in the farms
    for x, y in ((1160, 650), (1215, 780), (760, 826), (900, 862)):
        t.put(scarecrow(), x, y, "prop", reserve=False)
    # bushes, clusters of small mushrooms, fairy rings on free grass
    for i in range(520):
        x, y = rng.randint(4, W - 40), rng.randint(30, H - 6)
        spr = bush(i) if i % 3 else cluster(i)
        if t.free(t.rect_of(spr, x, y), grow=1):
            t.put(spr, x, y, "prop")
    # giant mushrooms of the outskirts, in the shade at the edges
    for i in range(400):
        spr = giant(500 + i)
        x = rng.choice((rng.randint(-10, 250), rng.randint(0, W - 100), rng.randint(0, W - 100)))
        y = rng.choice((rng.randint(50, 150), rng.randint(200, 540), rng.randint(870, 892)))
        r = t.rect_of(spr, x, y, M)
        if (x < 260 or y < 70) and t.free(r, grow=0) and (r[1] >= -20 or True):
            if r[1] < 0:
                continue
            t.put(spr, x, y, "giant", None, M)


# ---------- people and overlays ----------

def sprite(path):
    return Image.open(ROOT / path).convert("RGBA")


def figure(img, spr, x, y):
    """Feet at (x, y), with a small shadow."""
    shadow(img, x - 6, y - 3, x + 6, y + 2)
    img.alpha_composite(spr, (int(x - spr.width // 2), int(y - spr.height)))


def gang_member(i=0):
    def extra(d):
        d.rectangle((4, 0, 11, 3), fill=(40, 30, 40))
    return person((40, 30, 40), (90 + 20 * (i % 3), 60, 60), (50, 44, 50), extra)


def parrot_member():
    def extra(d):
        d.line((7, -1, 8, 3), fill=(220, 120, 255))
        d.point((8, 0), fill=(255, 190, 255))
    return person((90, 40, 130), PARROT, (60, 40, 80), extra)


def mayor():
    def extra(d):
        d.line((5, 8, 10, 8), fill=GOLD)
        d.rectangle((6, 9, 9, 10), fill=GOLD)
        d.rectangle((4, 0, 11, 1), fill=(30, 60, 40))
    return person((220, 220, 220), (50, 110, 70), (60, 50, 60), extra)


def route_line(img, t):
    """The cap walk: planks and rope bridges between the caps, and the red line along them."""
    d = ImageDraw.Draw(img)
    pts = []
    for i, (cx, b, spr) in enumerate(t.row):
        cbot, ch = spr.info["cap"]
        top = b - spr.height + 1
        pts.append((cx, top + cbot - ch * 0.55))
    sprs = [r[2] for r in t.row]
    for (xa, ya), (xb, yb), sa, sb in zip(pts, pts[1:], sprs, sprs[1:]):
        ra, rb = xa + sa.width // 2 - M - 2, xb - sb.width // 2 + M + 2
        yy = (ya + yb) / 2 + 6
        d.line((ra, yy + 2, rb, yy + 2), fill=ROPE)
        d.line((ra, yy - 4, rb, yy - 4), fill=ROPE)
        n = max(2, int((rb - ra) // 3))
        for k in range(n):
            x = ra + (rb - ra) * k / n
            d.rectangle((x, yy - 1, x + 2, yy + 3), fill=WOOD_L, outline=WOOD_D)
    wp = [(pts[0][0] - 24, t.row[0][1] + 8)] + pts + [(pts[-1][0] + 24, t.row[-1][1] + 8)]
    dashed(d, wp, WHITE, 6, 3, 4)
    dashed(d, wp, ROUTE, 6, 3, 2)
    return wp


def exterior():
    t = build_town()
    put_decor(t)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    ground(img, t)
    d = ImageDraw.Draw(img)
    items = sorted(t.items, key=lambda i: (i[4] != "palace", i[0]))   # the grounds go down first
    chimneys = []
    for bottom, spr, x, kind, name in items:
        if kind in ("house", "special", "giant"):
            shadow(img, x + M - 2, bottom - 4, x + spr.width - M + 10, bottom + 4)
        top = bottom - spr.height + 1
        img.alpha_composite(spr, (x, top))
        if spr.info.get("chimney"):
            chimneys.append((x + spr.info["chimney"][0], top + spr.info["chimney"][1]))
    for cx, cy in chimneys[:40]:
        for k in range(4, -1, -1):
            r = 2 + k
            px, py = cx + k * 3, cy - k * 4
            d = ImageDraw.Draw(img)
            sm = Image.new("RGBA", img.size)
            ImageDraw.Draw(sm).ellipse((px - r, py - r, px + r, py + r), fill=(244, 244, 240, 200 - k * 30))
            img.alpha_composite(sm)
    d = ImageDraw.Draw(img)
    for cx, cy in [(PALACE_X + x, y) for x, y in t.named["palace"][4].info["chimneys"]]:
        for k in range(5):
            sm = Image.new("RGBA", img.size)
            ImageDraw.Draw(sm).ellipse((cx + k * 4 - 5, cy - k * 6 - 5, cx + k * 4 + 5, cy - k * 6 + 5), fill=(250, 250, 246, 210 - k * 35))
            img.alpha_composite(sm)
    wp = route_line(img, t)
    d = ImageDraw.Draw(img)
    # people
    lst = lasta()
    img.alpha_composite(lst, (46, 706 - lst.height))
    for i, (path, x, y) in enumerate((("assets/art/player_blue.png", 150, 722), ("assets/art/engineeria/davor.png", 170, 728),
                                      ("assets/art/smokva/donat.png", 190, 722), ("assets/art/skamp/opto.png", 210, 728),
                                      ("assets/art/iskra/npcs/veki.png", 110, 722))):
        figure(img, sprite(path), x, y)
    figure(img, mayor(), 500, 232)
    for i, (x, y) in enumerate(((700, 380), (780, 432))):
        pass
    # Turtles' line at the south mouth of the square
    tx = [(760, 478), (808, 456), (850, 432)]
    names = ["pumpoo", "sandro", "fidger", "carrotnose", "shelly"]
    for i, n in enumerate(names):
        px = 752 + i * 9
        py = 430 + i * 15
        figure(img, sprite("assets/art/turtles/%s.png" % n), px, py + 18)
    d = ImageDraw.Draw(img)
    dashed(d, [(762, 410), (800, 496)], WHITE, 7, 3, 4)
    dashed(d, [(762, 410), (800, 496)], CYAN, 7, 3, 2)
    # villagers
    vs = villagers()
    for i, (x, y) in enumerate(((470, 560), (545, 590), (430, 540), (610, 560), (340, 420), (840, 380), (960, 440), (1010, 330),
                                (620, 372), (440, 372), (680, 640), (900, 620), (1000, 560), (380, 690))):
        figure(img, vs[i % len(vs)], x, y)
    # gangs at the gates and their routes (green)
    gates = {"N": [(316, 20), (296, 120), (300, 250), (340, 352)], "E": [(1262, 540), (1210, 470), (1150, 400), (1100, 350)],
             "S": [(688, 880), (640, 760), (600, 660), (560, 590)]}
    for key, pts in gates.items():
        for k in range(3):
            figure(img, gang_member(k), pts[0][0] + (k - 1) * 14, pts[0][1] + 24 + (k % 2) * 6)
        dashed(d, pts, KIWI_G, 7, 4, 3)
        (x0, y0), (x1, y1) = pts[-2], pts[-1]
        a = math.atan2(y1 - y0, x1 - x0)
        d.polygon([(x1 + 10 * math.cos(a), y1 + 10 * math.sin(a)), (x1 + 8 * math.cos(a + 2.4), y1 + 8 * math.sin(a + 2.4)),
                   (x1 + 8 * math.cos(a - 2.4), y1 + 8 * math.sin(a - 2.4))], fill=KIWI_G, outline=INK)
    big = {"parrots": ([(1270, 84), (1230, 160), (1170, 228), (1118, 300)], parrot_member),
           "kiwis": ([(1112, 880), (1080, 780), (1040, 640), (1015, 540), (1000, 440)], kiwi)}
    for key, (pts, fn) in big.items():
        for k in range(4):
            figure(img, fn(), pts[0][0] + (k - 1) * 14 - 8, pts[0][1] + 28 + (k % 2) * 8)
        dashed(d, pts, KIWI_G, 7, 4, 3)
        (x0, y0), (x1, y1) = pts[-2], pts[-1]
        a = math.atan2(y1 - y0, x1 - x0)
        d.polygon([(x1 + 12 * math.cos(a), y1 + 12 * math.sin(a)), (x1 + 9 * math.cos(a + 2.4), y1 + 9 * math.sin(a + 2.4)),
                   (x1 + 9 * math.cos(a - 2.4), y1 + 9 * math.sin(a - 2.4))], fill=KIWI_G, outline=INK)
    return img, t, wp


def marks(t):
    """Connection points: number -> (x, y) on the map."""
    g = t.named["palace"]
    inn_ = t.named["inn"]
    fe = t.named["farm_e"]
    my = t.named["mayor"]
    return {1: (PALACE_X + PCX, PALACE_BOTTOM - PH + GB + DY + 16), 7: (CAP_ROW[0][0] + 26, CAP_ROW_BOTTOM + 10),
            8: (500, CAP_ROW_BOTTOM - 42), 9: (CAP_ROW[5][0] + 30, CAP_ROW_BOTTOM + 10),
            10: (inn_[3] + inn_[4].width // 2 - 8, inn_[2] + 10), 11: (inn_[3] + inn_[4].width - 8, inn_[2] + 10),
            12: (fe[0], fe[2] + 10), 13: (my[0] - 8, my[2] + 10), 14: (356, 438)}


PLACES = [("LANDING (the Lasta)", 140, 590), ("THE LASTANS", 150, 740), ("PALACE of Julius", 920, 3), ("PALACE SQUARE", 920, 420),
          ("CAP WALK (rope bridges)", 520, 222), ("MARKET", 520, 516),
          ("MUSHROOM FARM (east)", 1180, 560), ("MUSHROOM FARM (south)", 840, 770), ("BOUNCY CAPS", 356, 456),
          ("TURTLES' LINE (they hold the city)", 690, 478), ("NORTH GATE", 316, 14), ("EAST GATE", 1230, 524), ("SOUTH GATE", 700, 862),
          ("PURPLE PARROTS", 1215, 70), ("BORDEU KIWIS", 1090, 870), ("GANG WAVES (green)", 410, 770)]


def sheet_one():
    img, t, wp = exterior()
    d = ImageDraw.Draw(img)
    for n, (x, y) in marks(t).items():
        marker(d, x, y, n)
    clean = img.copy()
    for key, text in (("mayor", "MAYOR'S HOUSE"), ("inn", "INN"), ("trinket", "AMBER TRINKETS"), ("apothecary", "APOTHECARY (puffballs)"),
                      ("bakery", "BAKERY"), ("watch", "WATCH POST")):
        cx, top, bottom, _x, _s = t.named[key]
        sign(img, cx, max(2, top - 14), text, bg=GOLD, fg=INK)
    for text, x, y in PLACES:
        sign(img, x, y, text, bg=GOLD, fg=INK)
    sign(img, 40, 12, "AMBAR", bg=INK)
    sign(img, 130, 880, "PAJSER", bg=INK)
    for name, text in (("trinkets", None),):
        pass
    sheet = Image.new("RGBA", (W, H + 76), (40, 34, 58, 255))
    sheet.alpha_composite(img, (0, 0))
    ImageDraw.Draw(sheet).text((12, H + 8),
        "Ambar, an independent mushroom planet; its city Pajser has houses carved into mushroom stalks. The Mayor takes orders from Julius.\\n"
        "His palace in the north is the one building that is not a mushroom: a cream stone villa with bottle-green roofs inside walled grounds.\\n"
        "Green arrows: gang waves in the streets, then the Parrots and the Kiwis on the square; the Snow Turtles hold the cyan line and stay to defend the city.\\n"
        "Red line: the cap walk over the roofs. Puffballs burst into spores, bouncy caps launch you up. Numbers: see the levels sheet.".replace("\\n", "\n"),
        font=FONT, fill=CREAM, spacing=4)
    return sheet, clean, t, wp


# ---------- rooms and floors (separate areas, drawn at 1x, shown at 2x) ----------

DARK_FLOOR = (46, 40, 60)
MARBLE = (240, 236, 228)
MARBLE_D = (214, 208, 198)


def floor_pattern(w, h, fill, pattern, seed=1):
    img = Image.new("RGBA", (w, h), fill)
    d = ImageDraw.Draw(img)
    rng = random.Random(seed)
    if pattern == "marble":            # big slabs in two shades with grey veins
        for y in range(0, h, 10):
            for x in range(0, w, 10):
                if (x // 10 + y // 10) % 2:
                    d.rectangle((x, y, x + 9, y + 9), fill=shade(fill, -22))
        for _ in range(w * h // 260):
            x, y = rng.randint(0, w), rng.randint(0, h)
            d.line((x, y, x + rng.randint(3, 7), y + rng.randint(-3, 3)), fill=shade(fill, -48))
    elif pattern == "tiles":
        for y in range(0, h, 6):
            d.line((0, y, w, y), fill=shade(fill, -16))
            for x in range(0, w, 6):
                d.line((x, y, x, y + 6), fill=shade(fill, -16))
    elif pattern == "green":           # bottle-green roof tiles
        for y in range(0, h, 5):
            d.line((0, y, w, y), fill=BOTTLE_D)
            for x in range((y // 5 % 2) * 3, w, 6):
                d.line((x, y, x, y + 5), fill=BOTTLE_D)
                d.point((x + 2, y + 2), fill=BOTTLE_L)
    elif pattern == "boards":
        for y in range(0, h, 4):
            d.line((0, y, w, y), fill=shade(fill, -16))
            for x in range((y // 4 % 3) * 9, w, 27):
                d.line((x, y, x, y + 4), fill=shade(fill, -16))
    return img


def shaped_floor(w, h, poly, fill, pattern=None, wall=CREAM_STS, seed=1):
    """A room plan of any outline: an ink edge, a cream wall band, then the floor."""
    from PIL import ImageFilter
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).polygon(poly, fill=255)
    img.paste(Image.new("RGBA", (w, h), INK), (0, 0), m)
    img.paste(Image.new("RGBA", (w, h), wall), (0, 0), m.filter(ImageFilter.MinFilter(3)))
    img.paste(floor_pattern(w, h, fill, pattern, seed), (0, 0), m.filter(ImageFilter.MinFilter(7)))
    return img


def fig(img, spr, x, y):
    img.alpha_composite(spr, (int(x - spr.width // 2), int(y - spr.height)))


def dbl_door(d, x, y, horiz=True):
    if horiz:
        d.rectangle((x - 7, y - 2, x + 7, y + 2), fill=SILVER, outline=INK)
        d.line((x, y - 2, x, y + 2), fill=INK)
    else:
        d.rectangle((x - 2, y - 7, x + 2, y + 7), fill=SILVER, outline=INK)


def stairs_icon(d, x, y, w=14, h=10, up=True):
    d.rectangle((x, y, x + w, y + h), fill=WOOD_L, outline=INK)
    for i in range(1, 5):
        d.line((x + i * w // 5, y, x + i * w // 5, y + h), fill=WOOD_D)


def portrait(d, x, y):
    """A small framed portrait of Julius: cream suit and hat, green shirt, wine tie."""
    d.rectangle((x, y, x + 7, y + 9), fill=SILVER, outline=INK)
    d.rectangle((x + 1, y + 1, x + 6, y + 8), fill=(60, 50, 64))
    d.rectangle((x + 2, y + 2, x + 5, y + 2), fill=CREAM_ST)
    d.rectangle((x + 3, y + 3, x + 4, y + 4), fill=(222, 170, 130))
    d.rectangle((x + 2, y + 5, x + 5, y + 8), fill=CREAM_ST)
    d.point((x + 3, y + 5), fill=BOTTLE)
    d.point((x + 4, y + 6), fill=WINE)


def julius_fig():
    jul = load_sprite(ROOT / "assets/art/julius/julius.png")
    return jul if jul else sokol(PARROT)


def cook_fig():
    def cook(dd):
        dd.rectangle((4, -3, 11, 2), fill=WHITE, outline=INK)
    return person((90, 60, 40), WHITE, (60, 60, 70), cook)


def town_below(img, rng, area=None):
    """The mushroom town far below, as small caps seen from above."""
    d = ImageDraw.Draw(img)
    x0, y0, x1, y1 = area or (0, 0, img.width, img.height)
    d.rectangle((x0, y0, x1 - 1, y1 - 1), fill=GRASS_S)
    for _ in range((x1 - x0) * (y1 - y0) // 60):
        x, y = rng.randint(x0, x1 - 1), rng.randint(y0, y1 - 1)
        d.point((x, y), fill=rng.choice((GRASS, GRASS_D)))
    for _ in range((x1 - x0) * (y1 - y0) // 140):
        x, y, r = rng.randint(x0 + 2, x1 - 3), rng.randint(y0 + 2, y1 - 3), rng.randint(2, 4)
        c = rng.choice(CAPS)
        d.ellipse((x - r, y - r, x + r, y + r), fill=c, outline=shade(c, -60))
        d.point((x - 1, y - 1), fill=shade(c, 70))


PLW, PLH = 184, 124     # palace room plans: big open floors where a group of four fights up to four
PARTY = ("assets/art/player_blue.png", "assets/art/engineeria/davor.png", "assets/art/smokva/donat.png",
         "assets/art/skamp/opto.png")


def party(img, x, y):
    """The party of four, feet around (x, y)."""
    for k, path in enumerate(PARTY):
        fig(img, sprite(path), x + (k % 2) * 20 - 10 + (k // 2) * 8, y - (k // 2) * 14)


def pillar(d, x, y, r=6):
    """A round cream pillar seen from above."""
    d.ellipse((x - r - 1, y - r - 1, x + r + 1, y + r + 1), fill=CREAM_STS, outline=INK)
    d.ellipse((x - r + 1, y - r + 1, x + r - 1, y + r - 1), fill=CREAM_STL)
    d.arc((x - r + 2, y - r + 2, x + r - 2, y + r - 2), 20, 120, fill=CREAM_STS)


def statue_top(d, x, y):
    d.rectangle((x - 6, y - 6, x + 6, y + 6), fill=CREAM_STS, outline=INK)
    d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=STONE_L, outline=INK)
    d.ellipse((x - 3, y - 3, x + 3, y + 3), fill=WHITE)


def pl_hall():
    """Entrance hall: an open marble floor, the double staircase along the side walls."""
    poly = [(6, 30), (30, 6), (154, 6), (178, 30), (178, 120), (6, 120)]
    img = shaped_floor(PLW, PLH, poly, MARBLE, "marble", seed=3)
    d = ImageDraw.Draw(img)
    d.rectangle((84, 24, 100, 120), fill=WINE)                                 # carpet runner
    d.line((84, 24, 84, 119), fill=WINE_D)
    d.line((100, 24, 100, 119), fill=WINE_D)
    d.rectangle((40, 9, 144, 24), fill=MARBLE_D, outline=INK)                  # landing
    d.rectangle((82, 8, 102, 10), fill=BOTTLE_D, outline=INK)                  # ballroom doors, barred
    d.line((80, 9, 104, 9), fill=IRON, width=2)
    for side in (-1, 1):                                                       # the two flights, along the walls
        xa, xb = (10, 32) if side < 0 else (152, 174)
        for k in range(13):
            y = 26 + k * 5
            d.rectangle((xa, y, xb, y + 4), fill=CREAM_STL if k % 2 else MARBLE_D, outline=CREAM_STD)
        rail = xb + 1 if side < 0 else xa - 1
        d.line((rail, 22, rail, 92), fill=SILVER, width=2)
        d.line((rail, 24, 40 if side < 0 else 144, 24), fill=SILVER)
    for x in (22, 162):                                                        # statues at the foot of the stairs
        statue_top(d, x, 106)
    for x in (44, 140):                                                        # urns by the walls
        d.ellipse((x - 4, 108, x + 4, 116), fill=SILVER, outline=INK)
        d.point((x, 111), fill=MAGENTA)
        d.point((x + 1, 113), fill=MAGENTA)
    d.rectangle((5, 62, 8, 78), fill=BOTTLE, outline=INK)                     # door to the gallery
    dbl_door(d, 92, 120)
    for x in (70, 114):
        fig(img, gang_member(1), x, 52)
    party(img, 92, 108)
    return img, [(92, 120, 1), (6, 70, 2)]


def pl_gallery():
    """Portrait gallery: a wide, dim hall, portraits on the walls, four pillars to hide behind;
    the invisible fighter shows only as footprints."""
    poly = [(4, 12), (180, 12), (180, 120), (150, 120), (150, 106), (4, 106)]
    img = shaped_floor(PLW, PLH, poly, (150, 144, 150), "marble", wall=(110, 100, 96), seed=5)
    d = ImageDraw.Draw(img)
    for x in range(14, 172, 18):                                               # portraits on the long walls
        portrait(d, x, 7)
        if x < 140:
            portrait(d, x + 6, 100)
    for y in (34, 64):                                                         # and on the end wall
        portrait(d, 176, y)
    for x in range(22, 176, 36):                                               # dim sconces
        glow(img, x, 19, 5, a=50)
        d = ImageDraw.Draw(img)
        d.rectangle((x - 1, 15, x + 1, 17), fill=AMBER, outline=INK)
    for x, y in ((58, 40), (126, 40), (58, 78), (126, 78)):
        pillar(d, x, y)
    trail = [(16, 58), (40, 60), (70, 58), (92, 46), (110, 56), (126, 60), (142, 58)]
    for k in range(len(trail) - 1):                                            # footprints on the marble
        (xa, ya), (xb, yb) = trail[k], trail[k + 1]
        for j in range(3):
            x, y = xa + (xb - xa) * j / 3, ya + (yb - ya) * j / 3 + (3 if (k * 3 + j) % 2 else -2)
            d.ellipse((x, y, x + 3, y + 2), fill=(36, 30, 44))
            d.point((x + 4, y + 1), fill=(36, 30, 44))
    d.rectangle((144, 50, 150, 66), outline=(190, 190, 220))                   # where the footprints stop
    d.text((145, 52), "?", font=FONT, fill=(190, 190, 220))
    stairs_icon(d, 154, 104, 22, 12)                                           # stairs down to the kitchen
    d.rectangle((3, 50, 6, 66), fill=BOTTLE, outline=INK)
    party(img, 26, 78)
    return img, [(4, 58, 2), (165, 112, 3)]


def pl_kitchen():
    """Kitchen: a big open restaurant kitchen. Ranges and pans along the walls, three short islands."""
    poly = [(4, 4), (180, 4), (180, 120), (34, 120), (34, 104), (4, 104)]
    img = shaped_floor(PLW, PLH, poly, (206, 202, 192), "tiles", seed=7)
    d = ImageDraw.Draw(img)
    d.rectangle((8, 8, 176, 20), fill=IRON, outline=INK)                       # ranges along the back wall
    for x in range(12, 170, 14):
        d.ellipse((x, 10, x + 8, 17), fill=(30, 26, 30))
        d.point((x + 4, 13), fill=ORANGE)
        d.ellipse((x + 1, 9, x + 7, 16), outline=COPPER)
    d.line((10, 24, 174, 24), fill=SILVER_D)                                   # rail of hanging copper pans
    for x in range(14, 172, 10):
        d.line((x + 2, 24, x + 2, 26), fill=INK)
        d.ellipse((x, 26, x + 5, 31), fill=COPPER, outline=INK)
        d.point((x + 1, 27), fill=COPPER_L)
    d.rectangle((8, 36, 16, 96), fill=WOOD_D, outline=INK)                     # plate racks on the west wall
    for y in range(40, 94, 6):
        d.line((9, y, 15, y), fill=WOOD_L)
        d.point((12, y - 2), fill=WHITE)
    for y in (36, 60):                                                         # sinks on the east wall
        d.rectangle((166, y, 176, y + 18), fill=SILVER, outline=INK)
        d.rectangle((168, y + 2, 174, y + 16), fill=(90, 170, 210))
    for x0, y0 in ((40, 48), (114, 48), (77, 82)):                             # three short islands
        d.rectangle((x0, y0, x0 + 30, y0 + 10), fill=SILVER, outline=INK)
        rng = random.Random(x0 + y0)
        for x in range(x0 + 3, x0 + 26, 7):
            d.ellipse((x, y0 + 3, x + 5, y0 + 7), fill=WHITE, outline=INK)
            d.point((x + 2, y0 + 5), fill=rng.choice((RED, ORANGE, YELLOW, KIWI_G, WINE_L)))
    for x in (40, 52):
        img.alpha_composite(barrel(), (x, 108))
    stairs_icon(d, 6, 86, 16, 14)                                              # from the gallery
    stairs_icon(d, 156, 102, 20, 14)                                           # service stairs up
    fig(img, cook_fig(), 92, 44)
    party(img, 128, 114)
    return img, [(14, 93, 3), (166, 109, 4)]


def pl_ballroom():
    """Ballroom: wide, a chandelier over the dance floor, tall windows with wine curtains."""
    poly = [(2, 12), (182, 12), (182, 100), (112, 100), (106, 116), (78, 116), (72, 100), (2, 100)]
    img = shaped_floor(PLW, PLH, poly, (190, 150, 102), "boards", seed=9)
    d = ImageDraw.Draw(img)
    for x in range(10, 176, 18):                                               # windows on the front wall
        d.rectangle((x, 98, x + 10, 100), fill=GLASS_AMBER)
        d.rectangle((x - 1, 96, x + 1, 101), fill=WINE)
        d.rectangle((x + 9, 96, x + 11, 101), fill=WINE)
    d.rectangle((36, 28, 148, 84), fill=CREAM_STL, outline=INK)                # dance floor: cream and green squares
    for y in range(28, 84, 8):
        for x in range(36, 148, 8):
            if ((x - 36) // 8 + (y - 28) // 8) % 2:
                d.rectangle((x + 1, y + 1, x + 7, y + 7), fill=BOTTLE)
    glow(img, 92, 56, 26, a=55)
    d = ImageDraw.Draw(img)
    d.ellipse((76, 44, 108, 68), outline=SILVER, width=2)                      # chandelier from above
    d.ellipse((84, 50, 100, 62), outline=SILVER_L)
    for a in range(0, 360, 30):
        x, y = 92 + 15 * math.cos(math.radians(a)), 56 + 11 * math.sin(math.radians(a))
        d.ellipse((x - 1, y - 1, x + 1, y + 1), fill=AMBER_L)
    d.ellipse((90, 54, 94, 58), fill=SILVER_L, outline=INK)
    for x in range(10, 176, 10):                                               # silver chairs along the walls
        for y in (16, 90):
            if not (y == 16 and x > 144):
                d.rectangle((x, y, x + 4, y + 4), fill=SILVER, outline=INK)
                d.point((x + 2, y + 2), fill=WINE)
    d.rectangle((150, 15, 176, 30), fill=(30, 26, 30), outline=INK)            # piano
    d.line((151, 28, 175, 28), fill=WHITE)
    stairs_icon(d, 4, 44, 14, 16)                                              # service stairs from the kitchen
    stairs_icon(d, 166, 56, 14, 16)                                            # stairs up to the roof
    for x in (52, 76, 110):
        d.line((x, 66, x + 12, 66), fill=SILVER_D)
    fig(img, sokol((90, 150, 220)), 70, 70)
    party(img, 30, 80)
    return img, [(11, 52, 4), (173, 64, 5)]


def pl_terrace():
    """Roof terrace: the flat green-tiled roof of the middle block, open to the sky, the town below."""
    img = Image.new("RGBA", (PLW, PLH), (0, 0, 0, 0))
    town_below(img, random.Random(12), (0, 0, PLW, PLH))
    img.alpha_composite(Image.new("RGBA", img.size, (220, 236, 244, 70)))
    poly = [(10, 2), (174, 2), (174, 104), (158, 120), (26, 120), (10, 104)]
    img.alpha_composite(shaped_floor(PLW, PLH, poly, BOTTLE, "green", wall=SILVER, seed=12))
    d = ImageDraw.Draw(img)
    for k in range(len(poly)):                                                 # balustrade posts
        (xa, ya), (xb, yb) = poly[k], poly[(k + 1) % len(poly)]
        n = int(math.hypot(xb - xa, yb - ya) // 6)
        for j in range(n):
            x, y = xa + (xb - xa) * j / n, ya + (yb - ya) * j / n
            if y > 4:
                d.point((x, y), fill=SILVER_L)
    d.rectangle((44, 2, 140, 18), fill=CREAM_ST, outline=INK)                  # front of the office pavilion
    d.rectangle((58, 6, 126, 15), fill=GLASS_AMBER, outline=INK)
    d.rectangle((84, 13, 100, 19), fill=BOTTLE, outline=INK)
    for x, y in ((22, 30), (162, 30), (22, 96), (162, 96)):
        img.alpha_composite(box_hedge(), (x - 8, y - 8))
    for x in (40, 144):
        d.line((x, 34, x, 42), fill=IRON)
        d.rectangle((x - 2, 30, x + 2, 34), fill=AMBER, outline=INK)
    d.ellipse((78, 76, 106, 84), fill=(20, 54, 38))                            # shadow of the flier
    d.polygon([(66, 52), (82, 42), (86, 50)], fill=(240, 240, 250), outline=INK)
    d.polygon([(118, 52), (102, 42), (98, 50)], fill=(240, 240, 250), outline=INK)
    fig(img, sokol((230, 120, 80)), 92, 58)
    stairs_icon(d, 84, 104, 16, 12)
    party(img, 60, 112)
    return img, [(92, 110, 5), (92, 20, 6)]


def pl_office():
    """Office: a large office hall. The desk at the far end before a bay window over the town,
    open wine carpet in front of it, the safe and the shelves along the walls."""
    img = Image.new("RGBA", (PLW, PLH), (0, 0, 0, 0))
    town_below(img, random.Random(14), (62, 0, 122, 16))
    poly = [(8, 18), (70, 18), (76, 4), (108, 4), (114, 18), (176, 18), (176, 120), (8, 120)]
    img.alpha_composite(shaped_floor(PLW, PLH, poly, (150, 108, 76), "boards", seed=14))
    d = ImageDraw.Draw(img)
    d.line((77, 4, 107, 4), fill=GLASS_L, width=2)                             # the bay window
    d.line((70, 18, 76, 5), fill=GLASS_L, width=2)
    d.line((114, 18, 108, 5), fill=GLASS_L, width=2)
    d.rectangle((34, 42, 150, 114), fill=WINE, outline=WINE_D)                 # open wine carpet
    d.rectangle((38, 46, 146, 110), outline=WINE_L)
    fig(img, julius_fig(), 92, 34)
    d.rectangle((62, 28, 122, 40), fill=WOOD_D, outline=INK)                   # the big desk at the far end
    d.rectangle((63, 29, 121, 31), fill=WOOD)
    d.line((62, 40, 122, 40), fill=SILVER)
    d.rectangle((70, 32, 80, 36), fill=WHITE, outline=INK)                     # papers
    d.ellipse((108, 31, 112, 35), fill=SILVER, outline=INK)                    # vase with a magenta rose
    d.point((110, 32), fill=MAGENTA)
    d.rectangle((10, 46, 26, 62), fill=IRON, outline=INK)                      # the safe
    d.rectangle((12, 48, 24, 60), fill=(78, 84, 94))
    d.ellipse((15, 51, 21, 57), fill=SILVER, outline=INK)
    d.point((18, 54), fill=INK)
    for x0 in (10, 164):                                                       # shelves of ledgers along the walls
        y0 = 70 if x0 < 20 else 26
        d.rectangle((x0, y0, x0 + 10, 112), fill=WOOD_D, outline=INK)
        for y in range(y0 + 6, 110, 8):
            d.line((x0 + 1, y, x0 + 9, y), fill=WOOD_L)
            d.rectangle((x0 + 2, y - 4, x0 + 4, y - 1), fill=BOTTLE)
            d.rectangle((x0 + 6, y - 4, x0 + 8, y - 1), fill=WINE)
    for x in (12, 140):
        img.alpha_composite(box_hedge(), (x + (0 if x < 60 else 6), 22))
    dbl_door(d, 92, 120)
    party(img, 92, 112)
    return img, [(92, 120, 6)]


def palace_section():
    """The palace cut through along its length, at the scale of the room plans: basement kitchen,
    entrance hall and gallery, the ballroom across the first floor, the roof terrace and the office pavilion."""
    w, h = 200, 196
    img = Image.new("RGBA", (w, h), (196, 224, 236, 255))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 140, w, h), fill=SOIL)
    d.rectangle((0, 138, w, 141), fill=GRASS, outline=INK)
    d.rectangle((10, 60, 190, 186), fill=CREAM_ST, outline=INK)                # shell of the house
    # basement: kitchen
    d.rectangle((13, 144, 187, 183), fill=(206, 202, 192))
    for x in range(13, 187, 6):
        d.line((x, 181, x + 3, 181), fill=(180, 176, 166))
    d.line((16, 150, 184, 150), fill=SILVER_D)
    for x in range(30, 160, 10):                                               # copper pans
        d.ellipse((x, 151, x + 5, 156), fill=COPPER, outline=INK)
    for x in (52, 112):                                                        # two islands
        d.rectangle((x, 172, x + 22, 176), fill=SILVER, outline=INK)
        for xx in range(x + 2, x + 20, 5):
            d.point((xx, 171), fill=WHITE)
    d.rectangle((160, 166, 184, 182), fill=IRON, outline=INK)                  # range
    d.rectangle((163, 168, 181, 172), fill=ORANGE)
    # ground floor: gallery (dim, portraits, pillars), entrance hall (double staircase), service stair
    d.rectangle((13, 104, 86, 139), fill=(120, 112, 118))
    for x in range(18, 82, 12):
        portrait(d, x, 108)
    for x in (34, 64):
        d.rectangle((x, 112, x + 5, 139), fill=CREAM_STL, outline=INK)
    for x in range(20, 84, 6):
        d.point((x, 137), fill=(50, 42, 52))
    d.rectangle((90, 104, 150, 139), fill=MARBLE)
    for x in range(90, 150, 6):
        d.line((x, 137, x + 3, 137), fill=MARBLE_D)
    d.rectangle((108, 106, 132, 109), fill=MARBLE_D, outline=INK)              # landing
    for k in range(9):                                                         # two flights up to it
        d.rectangle((91 + k * 2, 135 - k * 3, 94 + k * 2, 137 - k * 3), fill=CREAM_STL, outline=CREAM_STD)
        d.rectangle((146 - k * 2, 135 - k * 3, 149 - k * 2, 137 - k * 3), fill=CREAM_STL, outline=CREAM_STD)
    d.line((92, 126, 108, 108), fill=SILVER)
    d.line((148, 126, 132, 108), fill=SILVER)
    d.rectangle((154, 104, 187, 139), fill=(214, 206, 188))
    # first floor: the ballroom across the whole house
    d.rectangle((13, 64, 187, 99), fill=(236, 226, 206))
    for x in range(22, 184, 16):                                               # tall windows with wine curtains
        d.rectangle((x, 68, x + 7, 92), fill=GLASS_AMBER, outline=AMBER_D)
        d.line((x, 68, x, 92), fill=WINE)
        d.line((x + 7, 68, x + 7, 92), fill=WINE)
    for x in range(50, 152, 6):                                                # dance floor
        d.rectangle((x, 97, x + 2, 99), fill=BOTTLE)
    d.line((100, 64, 100, 72), fill=INK)                                       # chandelier
    d.polygon([(90, 72), (110, 72), (105, 78), (95, 78)], fill=SILVER, outline=INK)
    for x in (92, 100, 108):
        d.point((x, 71), fill=AMBER_L)
    # floors between the storeys
    for y in (100, 140):
        d.rectangle((11, y, 189, y + 3), fill=CREAM_STS, outline=INK)
    d.rectangle((86, 104, 89, 139), fill=CREAM_STS)
    d.rectangle((150, 104, 153, 139), fill=CREAM_STS)
    d.rectangle((86, 122, 89, 139), fill=BOTTLE)                               # door hall -> gallery
    # service stairs: kitchen -> ballroom, through the east end
    for k in range(26):
        x, y = 184 - k * 1.2, 182 - k * 3.2
        if not 100 <= y <= 104 and not 139 <= y <= 144:
            d.line((x - 4, y, x, y), fill=WOOD_D)
    d.line((186, 182, 154, 99), fill=WOOD_L)
    # gallery stairs down to the kitchen at the west end
    for k in range(12):
        d.line((16 + k * 2, 140 + k * 3, 20 + k * 2, 140 + k * 3), fill=WOOD_D)
    # roofs: hipped wings, the flat terrace, the office pavilion
    for x0, x1 in ((8, 62), (138, 192)):
        d.polygon([(x0, 62), (x1, 62), (x1 - 16, 42), (x0 + 16, 42)], fill=BOTTLE, outline=INK)
        d.line((x0 + 16, 43, x1 - 16, 43), fill=SILVER)
        for y in (48, 54):
            d.line((x0 + 8, y, x1 - 8, y), fill=BOTTLE_D)
    d.rectangle((60, 56, 140, 62), fill=BOTTLE, outline=INK)                   # flat roof
    for x in range(60, 140, 4):
        d.line((x, 57, x, 61), fill=BOTTLE_D)
    d.line((60, 48, 140, 48), fill=SILVER)
    for x in range(60, 141, 4):
        d.line((x, 48, x, 56), fill=SILVER_D)
    d.rectangle((96, 18, 138, 56), fill=CREAM_ST, outline=INK)                 # pavilion: the office
    d.rectangle((99, 21, 135, 55), fill=(150, 108, 76))
    d.rectangle((99, 52, 135, 55), fill=WINE)
    d.rectangle((126, 24, 134, 38), fill=GLASS_AMBER, outline=INK)             # window over the town
    d.rectangle((100, 34, 106, 50), fill=IRON, outline=INK)                    # safe
    d.rectangle((110, 44, 124, 49), fill=WOOD_D, outline=INK)                  # desk
    d.polygon([(92, 18), (142, 18), (130, 4), (104, 4)], fill=BOTTLE, outline=INK)
    d.line((104, 5, 130, 5), fill=SILVER)
    d.line((117, 4, 117, -2), fill=INK)
    # ballroom stairs up to the terrace at the west end
    for k in range(12):
        d.line((30 + k * 2.4, 98 - k * 3.3, 34 + k * 2.4, 98 - k * 3.3), fill=WOOD_D)
    d.line((30, 99, 60, 56), fill=WOOD_L)
    # figures
    fig(img, sokol((230, 120, 80)), 76, 55)
    fig(img, julius_fig(), 118, 52)
    fig(img, sokol((90, 150, 220)), 128, 99)
    fig(img, cook_fig(), 92, 182)
    for k, path in enumerate(PARTY):
        fig(img, sprite(path), 104 + k * 9, 139)
    d.rectangle((48, 120, 53, 138), outline=(190, 190, 220))
    full = Image.new("RGBA", (w, h + 12), (196, 224, 236, 255))
    full.alpha_composite(img, (0, 12))
    img = full
    return img, [(x, y + 12, n) for x, y, n in [(96, 130, 1), (82, 116, 2), (20, 130, 3), (30, 162, 3), (178, 156, 4),
                                                (168, 84, 4), (38, 84, 5), (66, 42, 5), (92, 34, 6)]]


def room(w, h, floor, items=()):
    img = Image.new("RGBA", (w, h), floor)
    d = ImageDraw.Draw(img)
    for y in range(0, h, 4):
        d.line((0, y, w, y), fill=shade(floor, -12))
    d.rectangle((0, 0, w - 1, h - 1), outline=INK, width=2)
    return img, d


def inn_room(figures=True):
    img, d = room(90, 64, (186, 156, 116))
    d.rectangle((8, 6, 62, 14), fill=WOOD, outline=INK)                    # bar
    for x in (12, 24, 36):
        d.ellipse((x, 7, x + 4, 11), fill=AMBER, outline=INK)
    for x, y in ((14, 30), (40, 34), (64, 28), (20, 50), (56, 50)):
        d.ellipse((x, y, x + 10, y + 7), fill=WOOD_L, outline=INK)
    for y in (18, 28, 38):
        img.alpha_composite(barrel(), (74, y))
    stairs_icon(d, 68, 46, 14, 12)
    d.rectangle((38, 60, 50, 63), fill=DOOR)
    if figures:
        fig(img, villagers()[1], 30, 26)
    return img, [(44, 60, 10), (75, 52, 11)]


def inn_upper():
    img, d = room(90, 64, (176, 140, 104))
    for x in (8, 30, 52):
        d.rectangle((x, 8, x + 16, 24), fill=(80, 130, 150), outline=INK)
        d.rectangle((x + 2, 10, x + 14, 16), fill=WHITE)
    d.rectangle((4, 34, 30, 60), fill=(170, 60, 60), outline=INK)
    d.rectangle((62, 36, 84, 58), fill=WOOD_L, outline=INK)
    stairs_icon(d, 70, 4, 14, 12)
    return img, [(77, 10, 11)]


def farm_cellar():
    img, d = room(90, 64, (110, 96, 84))
    for y in (10, 26, 42):
        d.rectangle((10, y, 80, y + 8), fill=SOIL, outline=INK)
        for x in range(14, 78, 8):
            d.pieslice((x, y - 4, x + 6, y + 6), 180, 360, fill=random.Random(x + y).choice(CAPS), outline=INK)
    stairs_icon(d, 4, 52, 16, 9)
    for x in (60, 70):
        img.alpha_composite(barrel(), (x, 50))
    return img, [(12, 56, 12)]


def mayor_office(figures=True):
    img, d = room(90, 64, (150, 110, 84))
    d.rectangle((6, 6, 84, 10), fill=(150, 50, 70))
    d.rectangle((26, 20, 64, 32), fill=WOOD, outline=INK)                  # desk
    d.rectangle((38, 22, 44, 26), fill=PARROT, outline=INK)                # letter with a purple seal
    d.rectangle((70, 16, 84, 40), fill=WOOD_D, outline=INK)                # shelves
    for y in (18, 26, 34):
        d.line((71, y, 83, y), fill=WOOD_L)
    if figures:
        fig(img, mayor(), 45, 20)
    d.rectangle((16, 58, 28, 63), fill=DOOR)
    return img, [(22, 58, 13)]


def cap_level(t, figures=True):
    """The cap walk from straight above: caps joined by rope bridges, stairs at both ends.
    figures=False leaves out the people and the red route line (for the game map)."""
    wd, ht = 450, 110
    img = Image.new("RGBA", (wd, ht), (196, 224, 236, 255))
    d = ImageDraw.Draw(img)
    for x, y in ((40, 90), (200, 96), (330, 90), (420, 20)):               # the street far below, as patches
        d.ellipse((x - 30, y - 6, x + 30, y + 8), fill=GRASS_S)
    xs = []
    for i, (cx, w, fl, c, over) in enumerate(CAP_ROW):
        x = cx - 285
        y = 52 + (6 if i % 2 else -4)
        rw, rh = (w + over) // 2, 22
        xs.append((x, y, rw))
    for (xa, ya, ra), (xb, yb, rb) in zip(xs, xs[1:]):
        d.rectangle((xa + ra - 4, min(ya, yb) - 2, xb - rb + 4, max(ya, yb) + 2), fill=WOOD_L, outline=INK)
        for xx in range(xa + ra - 2, xb - rb + 3, 3):
            d.line((xx, min(ya, yb) - 1, xx, max(ya, yb) + 1), fill=WOOD_D)
        d.line((xa + ra - 4, ya - 8, xb - rb + 4, yb - 8), fill=ROPE)
        d.line((xa + ra - 4, ya + 8, xb - rb + 4, yb + 8), fill=ROPE)
    rng = random.Random(4)
    for (x, y, rw), (cx, w, fl, c, over) in zip(xs, CAP_ROW):
        d.ellipse((x - rw, y - 22, x + rw, y + 22), fill=c, outline=INK)
        d.ellipse((x - rw + 4, y - 18, x + rw - 4, y + 18), outline=shade(c, 40))
        for _ in range(4):
            sx, sy = x + rng.randint(-rw + 8, rw - 8), y + rng.randint(-12, 12)
            d.ellipse((sx - 2, sy - 2, sx + 2, sy + 2), fill=shade(c, 80))
    x0 = xs[0][0] - xs[0][2]
    d.rectangle((x0 - 16, 34, x0 + 2, 58), fill=WOOD_L, outline=INK)       # stairs 7
    for k in range(5):
        d.line((x0 - 16 + k * 3 + 2, 34, x0 - 16 + k * 3 + 2, 58), fill=WOOD_D)
    x1 = xs[-1][0] + xs[-1][2]
    d.rectangle((x1 - 2, 40, x1 + 18, 64), fill=WOOD_L, outline=INK)       # stairs 9
    for k in range(5):
        d.line((x1 + k * 3 + 2, 40, x1 + k * 3 + 2, 64), fill=WOOD_D)
    img.alpha_composite(bouncy(), (x0 - 40, 70))                           # bouncy cap, 14
    gx = (xs[2][0] + xs[3][0]) // 2
    if not figures:
        return img, [(x0 - 8, 46, 7), (gx, xs[2][1] - 2, 8), (x1 + 8, 52, 9), (x0 - 24, 78, 14)]
    figs = [sprite("assets/art/player_blue.png"), sprite("assets/art/engineeria/davor.png"), gang_member(1)]
    fig(img, figs[0], xs[0][0], xs[0][1] + 6)
    fig(img, figs[1], xs[1][0] + 4, xs[1][1] + 6)
    fig(img, figs[2], xs[4][0], xs[4][1] + 6)
    wp = [(x0 - 8, 46)] + [(x, y) for x, y, _ in xs] + [(x1 + 8, 52)]
    dashed(d, wp, WHITE, 6, 3, 4)
    dashed(d, wp, ROUTE, 6, 3, 2)
    return img, [(x0 - 8, 46, 7), (gx, xs[2][1] - 2, 8), (x1 + 8, 52, 9), (x0 - 24, 78, 14)]


def plan_view(t):
    """The ground plan at half size: streets, buildings by cap colour, special places in strong colours."""
    big = Image.new("RGBA", (W, H), GRASS)
    bd = ImageDraw.Draw(big)
    bd.polygon(FARM_E, fill=SOIL)
    bd.polygon(FARM_S, fill=SOIL)
    big.paste(Image.new("RGBA", (W, H), PATH), (0, 0), t.road)
    pal = t.named["palace"][4]
    gm = pal.split()[3].point(lambda v: 255 if v else 0)
    big.paste(Image.new("RGBA", pal.size, CREAM_STL), (PALACE_X, PALACE_BOTTOM - PH + 1), gm)
    bd.polygon(SQUARE, fill=CREAM_STS)
    bd.rectangle(LANDING, fill=(150, 190, 80))
    special = {"mayor": AMBER, "inn": TEAL, "palace": BOTTLE, "trinket": (240, 170, 60), "apothecary": (200, 200, 190),
               "bakery": BROWNCAP, "watch": BLUE, "farm_e": ORANGE, "farm_s": ORANGE, "fountain": (90, 170, 210)}
    for bottom, spr, x, kind, name in sorted(t.items, key=lambda i: i[0]):
        if kind in ("house", "special"):
            r = (x + M, bottom - spr.height + 1, x + spr.width - M, bottom)
            if name == "palace":
                r = (x + 30, bottom - PH + 80 + DY, x + spr.width - 30, bottom - PH + GB + DY)
            col = special.get(name)
            if name and name.startswith("row"):
                col = RED
            if col is None:
                col = shade(CAPS[(x + bottom) % len(CAPS)], -35)
            bd.rectangle(r, fill=col, outline=INK if name else shade(col, -40))
    half = big.resize((W // 2, H // 2), Image.NEAREST)
    return half


LEGEND = [
    "1 Palace front door: square -> through the iron gate and the garden -> entrance hall",
    "2 Hall side door: entrance hall -> portrait gallery (ground floor)",
    "3 Gallery stairs: portrait gallery -> kitchen (basement)",
    "4 Service stairs: kitchen -> ballroom (1st floor)",
    "5 Ballroom stairs: ballroom -> roof terrace",
    "6 Pavilion door: roof terrace -> office",
    "7 Cap stairs: Mayor street -> cap walk (west end)",
    "8 Rope bridge over the Mayor's lane: cap walk, middle",
    "9 Cap stairs: cap walk -> palace square (east end)",
    "10 Inn door: street -> inn room",
    "11 Inn outside stairs: street -> inn upper room",
    "12 Farm cellar hatch: east mushroom farm -> cellar",
    "13 Mayor's door: Mayor's lane -> Mayor's office",
    "14 Bouncy cap by the market: launches you onto the cap walk",
]


def levels_sheet(concept, t):
    sheet = Image.new("RGBA", (1600, 1890), (40, 34, 58, 255))
    d = ImageDraw.Draw(sheet)

    def label(x, y, title):
        d.rectangle((x, y, x + int(d.textlength(title, font=FONT)) + 8, y + 13), fill=GOLD, outline=INK)
        d.text((x + 4, y + 1), title, font=FONT, fill=INK)

    def panel(img, x, y, scale, title, mk=(), note=""):
        big = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
        sheet.alpha_composite(big, (x, y + 18))
        label(x, y, title)
        for mx, my, n in mk:
            marker(d, x + mx * scale, y + 18 + my * scale, n, 8)
        if note:
            d.text((x, y + 22 + big.height), note, font=FONT, fill=CREAM, spacing=3)
        return big

    plan = plan_view(t)
    sheet.alpha_composite(plan, (20, 28))
    label(20, 10, "GROUND LEVEL (plan, half size)")
    for text, x, y in (("LANDING", 135, 640), ("PALACE", 920, 150), ("SQUARE", 920, 330), ("MAYOR", 500, 120),
                       ("MARKET", 520, 520), ("INN", 800, 590), ("FARM E", 1185, 700), ("FARM S", 840, 850),
                       ("CAP WALK", 640, 276)):
        sign(sheet, 20 + x // 2, 28 + y // 2, text)
    for n, (x, y) in marks(t).items():
        marker(d, 20 + x // 2, 28 + y // 2, n, 7)
    d.text((20, 482), "Red: the cap-walk row. Gold: Mayor's house. Green: palace, cream: its walled grounds and the square. Teal: inn. Orange: farm barns.\n"
                      "Numbers are the doors, stairs and bridges that lead to separate areas.", font=FONT, fill=CREAM, spacing=3)
    label(20, 520, "CONNECTIONS (numbers on both sheets)")
    d.text((20, 540), "\n".join(LEGEND), font=FONT, fill=CREAM, spacing=3)

    cl, mk = cap_level(t)
    panel(cl, 700, 10, 2, "CAP LEVEL: the cap walk, seen from above (separate area)", mk,
          "Six tall mushrooms in a row, caps joined by rope bridges. Stairs (7) up from the Mayor street, bridge (8) over the lane,\n"
          "stairs (9) down to the palace square. Bouncy cap (14) at the west end is an optional way up.")
    for k, fn in enumerate((inn_room, inn_upper, farm_cellar, mayor_office)):
        img, mk = fn()
        title = ("INN: ROOM", "INN: UPPER ROOM", "FARM CELLAR", "MAYOR'S OFFICE")[k]
        panel(img, 700 + k * 200, 310, 2, title, mk)

    sec, mk = palace_section()
    panel(sec, 1010, 500, 2, "PALACE, CUT THROUGH (same scale as the rooms)", mk)
    d.text((1010, 500 + 22 + sec.height * 2),
           "Kitchen in the basement; entrance hall and portrait gallery on the ground floor;\n"
           "the ballroom across the first floor; the roof terrace on the flat roof, with the\n"
           "office in the pavilion at its back. The hall's double staircase ends at the ballroom\n"
           "doors, barred from inside, so the way up is the back way.", font=FONT, fill=CREAM, spacing=3)

    crop = concept.crop((290, 170, 760, 380))
    panel(crop, 20, 760, 2, "A STREET, CLOSER: the cap walk row and the Mayor street (2x)", (),
          "Tall mushrooms wall to wall, lamps by the doors. The red line follows the caps; rope bridges cross the gaps and the lane up to the Mayor.")

    plans = [(pl_hall, "1 GROUND FLOOR: entrance hall"), (pl_gallery, "2 GROUND FLOOR: portrait gallery"),
             (pl_kitchen, "3 BASEMENT: kitchen"), (pl_ballroom, "4 1ST FLOOR: ballroom"),
             (pl_terrace, "5 ROOF TERRACE (open to the sky)"), (pl_office, "6 ROOF PAVILION: office hall")]
    y0 = 1250
    label(20, y0, "PALACE ROOMS, in the order the party goes through them (2x). Each is an open floor for a group fight.")
    for k, (fn, title) in enumerate(plans):
        img, mk = fn()
        panel(img, 20 + (k % 3) * 530, y0 + 26 + (k // 3) * 290, 2, title, mk)
    d.text((20, y0 + 26 + 2 * 290), "Enemies: two guards in the hall, the invisible fighter in the gallery (only his footprints show), the cook in the kitchen,\n"
                                    "the fast rusher in the ballroom, the flying fighter on the roof terrace, Julius in the office. The party of four is shown in each room.",
           font=FONT, fill=CREAM, spacing=3)
    return sheet


def main():
    sheet, img, t, wp = sheet_one()
    sheet.convert("RGB").save(OUT)
    levels_sheet(img, t).convert("RGB").save(LEVELS_OUT)
    print(OUT.relative_to(ROOT), LEVELS_OUT.relative_to(ROOT), t.placed, "filler houses")


if __name__ == "__main__":
    main()
