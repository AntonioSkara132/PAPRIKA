#!/usr/bin/python3
"""Concept sheet for the bombardment chapter: Krpa, a cheap independent dock (proposal).

Krpa replaces the sealed transfer station. It is a shanty dock on a small asteroid under
a patched dome: shipping containers stacked into houses, old hulls turned into bunkhouses,
one crooked quay from the west airlock to the east berth, and narrow alleys off it. The
Sokoli keep the children in the Hulk, an old ferry hull beached north of the quay.

Overview (1x, in the Skamp style): buildings drawn upright on a top-down ground, yellow
labels, the Lastans at their berth, the Sokoli at theirs, the empty Republic berth, the
numbered doors (the same numbers will mark both ends on the levels sheet) and the rooftop
way into the Hulk (red dashed line).

Writes art/concepts/krpa_dock_concept.png. Deterministic: only seeded random.Random.
Run with /usr/bin/python3.
"""

from pathlib import Path
import math
import random
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))

from create_otpornik_concept import INK, FONT, sign, load_sprite, wobble
from create_skamp_concept import marker, dashed, shade, person, GOLD
from create_rock77_concept import sblob, crater

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/krpa_dock_concept.png"
W, H = 1280, 896
CAPTION = 84

SPACE = (16, 13, 30)
STAR = (210, 206, 236)
ROCK = (112, 100, 98)
ROCK_LIGHT = (142, 128, 122)
ROCK_DARK = (82, 72, 74)
PLATES = [(118, 120, 126), (106, 110, 118), (128, 122, 112), (112, 104, 98), (98, 104, 108)]
QUAY = (150, 144, 132)
QUAY_EDGE = (84, 80, 82)
ALLEY = (132, 126, 118)
RUST = (150, 86, 56)
RUST_DARK = (104, 60, 44)
GLASS = (170, 210, 226)
DOME_WALL = (78, 92, 106)
LIGHT = (246, 214, 120)
DARK_WINDOW = (46, 54, 76)
CONTAINERS = [(150, 86, 56), (70, 120, 118), (176, 146, 70), (70, 86, 120), (150, 70, 64),
              (120, 124, 128), (96, 120, 86), (168, 110, 70)]

# The dome sits over the middle of the rock; the berths are outside it on bare rock.
ROCK_SHAPE = dict(cx=650, cy=470, rx=640, ry=430, seed=31)
DOME = dict(cx=660, cy=470, rx=440, ry=318, seed=5)

# Walkable ways inside the dome: (points, width, colour). The quay runs west to east.
QUAY_PTS = [(214, 468), (300, 478), (400, 462), (500, 470), (600, 500), (700, 484), (820, 470),
            (940, 452), (1104, 446)]
STREETS = [
    (QUAY_PTS, 40, QUAY),
    ([(600, 494), (588, 410), (610, 330), (632, 268), (640, 150)], 22, ALLEY),      # north alley
    ([(400, 466), (376, 560), (410, 650), (440, 760)], 18, ALLEY),                  # south alley
    ([(820, 474), (806, 560), (744, 630), (770, 700), (930, 702)], 18, ALLEY),      # scrap lane
    ([(632, 300), (740, 300), (836, 322), (902, 382), (940, 452)], 14, ALLEY),      # back lane
    ([(300, 480), (312, 384), (380, 330), (470, 318)], 12, ALLEY),                  # west lane
    ([(700, 486), (690, 590), (640, 680), (600, 760)], 14, ALLEY),                  # bunk lane
]
SQUARE = (600, 504, 92, 54)

AIRLOCKS = {"west": (214, 468), "north": (640, 152), "east": (1104, 446), "south": (440, 770)}


# ---------- helpers ----------

def rgba(c, a=255):
    return tuple(c[:3]) + (a,)


def new(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def sprite(path, scale=1.0):
    s = load_sprite(ROOT / "assets/art" / path)
    s = s.crop(s.getbbox())
    if scale != 1.0:
        s = s.resize((round(s.width * scale), round(s.height * scale)), Image.NEAREST)
    return s


# ---------- buildings (each returns an image whose bottom edge stands on the ground) ----------

def container(w, h, col, rng, door=True, window=True):
    """One shipping container seen from the side: ribbed walls, rust runs, a cut-in door."""
    img, d = new(w, h)
    d.rectangle((0, 0, w - 1, h - 1), fill=col, outline=INK)
    for x in range(3, w - 2, 3):
        d.line((x, 2, x, h - 3), fill=shade(col, -16))
    d.line((1, 1, w - 2, 1), fill=shade(col, 26))
    d.line((1, h - 2, w - 2, h - 2), fill=shade(col, -34))
    for _ in range(rng.randint(1, 3)):
        x = rng.randint(3, w - 4)
        d.line((x, 2, x, 2 + rng.randint(4, h - 6)), fill=RUST_DARK if col != RUST else shade(RUST, -30))
    taken = []
    if door:
        dx = rng.randint(4, max(4, w - 14))
        d.rectangle((dx, h - 16, dx + 8, h - 2), fill=(66, 58, 60), outline=INK)
        d.point((dx + 6, h - 9), fill=GOLD)
        taken.append((dx - 2, dx + 11))
    if window:
        for _ in range(8):
            wx = rng.randint(3, max(3, w - 12))
            if all(wx + 9 < a or wx > b for a, b in taken):
                lit = rng.random() < .55
                d.rectangle((wx, 5, wx + 8, 11), fill=LIGHT if lit else DARK_WINDOW, outline=INK)
                d.line((wx + 4, 5, wx + 4, 11), fill=INK)
                taken.append((wx, wx + 9))
                break
    return img


def container_stack(rng):
    """Two or three containers welded into a house, with a ladder, a stovepipe and odds and ends."""
    tiers = rng.choice((1, 2, 2, 2, 3))
    widths = [rng.randint(44, 64) for _ in range(tiers)]
    widths.sort(reverse=True)
    th = 26
    cw = max(widths) + 30
    ch = th * tiers + 26
    img, d = new(cw, ch)
    shifts = [0] + [rng.randint(-8, 8) for _ in range(tiers - 1)]
    base_x = 12
    for i, (w, sx) in enumerate(zip(widths, shifts)):
        top = ch - th * (i + 1)
        part = container(w, th, rng.choice(CONTAINERS), rng, door=True, window=True)
        img.alpha_composite(part, (base_x + sx + (widths[0] - w) // 2, top))
    if tiers > 1:                                                  # ladder up the side
        lx = base_x + widths[0] - 2 if rng.random() < .5 else base_x - 6
        d.line((lx, ch - th * tiers + 2, lx, ch - 1), fill=(70, 70, 78), width=1)
        d.line((lx + 5, ch - th * tiers + 2, lx + 5, ch - 1), fill=(70, 70, 78), width=1)
        for y in range(ch - th * tiers + 4, ch - 1, 4):
            d.line((lx, y, lx + 5, y), fill=(140, 140, 150))
    top_y = ch - th * tiers
    top_w = widths[-1]
    top_x = base_x + shifts[-1] + (widths[0] - top_w) // 2
    roll = rng.random()
    if roll < .45:                                                 # stovepipe with smoke
        px = top_x + rng.randint(6, top_w - 8)
        d.rectangle((px, top_y - 10, px + 3, top_y), fill=(70, 66, 70), outline=INK)
        for k, (ox, oy) in enumerate(((1, -14), (4, -19), (2, -24))):
            d.ellipse((px + ox - 3 + k, top_y + oy - 2, px + ox + 3 + k, top_y + oy + 2), fill=(160, 156, 166, 170))
    elif roll < .7:                                                # little dish
        dx = top_x + rng.randint(6, top_w - 10)
        d.line((dx + 4, top_y - 1, dx + 4, top_y - 6), fill=(90, 90, 100))
        d.pieslice((dx - 2, top_y - 14, dx + 10, top_y - 2), 180, 360, fill=(200, 204, 200), outline=INK)
    else:                                                          # bucket garden on the roof
        for k in range(rng.randint(2, 3)):
            gx = top_x + 6 + k * 10
            d.rectangle((gx, top_y - 5, gx + 6, top_y), fill=rng.choice(CONTAINERS), outline=INK)
            d.ellipse((gx - 1, top_y - 11, gx + 7, top_y - 4), fill=(92, 130, 84))
    if tiers > 1 and rng.random() < .6:                            # laundry along the upper tier
        y = ch - th * tiers + 6
        x0, x1 = top_x + 2, top_x + top_w - 2
        d.line((x0, y, x1, y), fill=(200, 200, 190))
        for x in range(x0 + 3, x1 - 6, 9):
            d.rectangle((x, y + 1, x + 5, y + 8), fill=rng.choice(((214, 200, 170), (176, 90, 80), (110, 150, 170), (230, 230, 220))))
    return img


def hull_house(w, h, col, rng, portholes=True, name=None):
    """An old ship hull lying on the rock, used as a building: plates, portholes, patches."""
    img, d = new(w, h + 22)
    top = 22
    pts = [(0, top + h * .5), (w * .12, top + h * .12), (w - 8, top + h * .1), (w - 1, top + h * .3),
           (w - 1, top + h - 1), (w * .1, top + h - 1)]
    d.polygon(pts, fill=col, outline=INK)
    d.line((w * .12, top + h * .12 + 2, w - 9, top + h * .1 + 2), fill=shade(col, 24), width=2)
    d.line((w * .06, top + h * .62, w - 2, top + h * .62), fill=shade(col, -26), width=2)
    for x in range(int(w * .14), w - 4, 12):
        d.line((x, top + h * .14, x, top + h - 2), fill=shade(col, -14))
    if portholes:
        for x in range(int(w * .18), w - 10, 16):
            d.ellipse((x, top + h * .26, x + 7, top + h * .26 + 7), fill=LIGHT if rng.random() < .5 else DARK_WINDOW, outline=INK)
    for _ in range(rng.randint(2, 4)):                             # welded patches
        px, py = rng.randint(int(w * .15), w - 14), rng.randint(int(top + h * .2), int(top + h - 12))
        pc = rng.choice((RUST, (126, 128, 120), (160, 150, 120)))
        d.rectangle((px, py, px + rng.randint(7, 12), py + rng.randint(6, 9)), fill=pc, outline=INK)
    if name:
        d.text((int(w * .2), int(top + h * .7)), name, font=FONT, fill=(236, 230, 214))
    # a tin shack on the deck
    sw = max(24, w // 4)
    sx = rng.randint(int(w * .3), w - sw - 10)
    d.rectangle((sx, top + h * .1 - 18, sx + sw, top + h * .1), fill=rng.choice(CONTAINERS), outline=INK)
    d.polygon([(sx - 3, top + h * .1 - 18), (sx + sw + 3, top + h * .1 - 18), (sx + sw, top + h * .1 - 22), (sx, top + h * .1 - 22)],
              fill=(120, 116, 110), outline=INK)
    d.rectangle((sx + 4, top + h * .1 - 13, sx + 10, top + h * .1 - 8), fill=LIGHT, outline=INK)
    return img


def hulk():
    """The Hulk: an old ferry where the Sokoli keep the children. From outside it is one more
    wreck; the only differences are fresh planks over its portholes and a closed cargo door."""
    rng = random.Random(9)
    w, h = 170, 60
    img = hull_house(w, h, (160, 150, 130), rng, portholes=False)
    d = ImageDraw.Draw(img)
    top = 22
    for x in range(int(w * .2), w - 12, 16):                       # portholes boarded over
        d.ellipse((x, top + h * .25, x + 8, top + h * .25 + 8), fill=(70, 60, 56), outline=INK)
        d.line((x, top + h * .25 + 4, x + 8, top + h * .25 + 4), fill=(150, 110, 70), width=2)
    d.rectangle((70, top + 30, 84, top + h - 1), fill=(52, 46, 52), outline=INK)  # the cargo door
    d.rectangle((24, top + 8, 36, top + 13), fill=(70, 66, 70), outline=INK)     # roof hatch (way 7)
    return img


def wreck(seed, w, h):
    """A dead hull in the scrapyard. Two of them look like the Hulk, so it does not stand out."""
    rng = random.Random(seed)
    img = hull_house(w, h, rng.choice(((186, 176, 156), (160, 150, 130), (140, 132, 120))), rng, portholes=False)
    d = ImageDraw.Draw(img)
    for x in range(int(w * .2), w - 12, 16):
        d.ellipse((x, 22 + h * .25, x + 8, 22 + h * .25 + 8), fill=(70, 60, 56), outline=INK)
    for _ in range(4):                                             # holes and missing plates
        x, y = rng.randint(int(w * .2), w - 16), rng.randint(int(22 + h * .45), int(22 + h - 10))
        d.rectangle((x, y, x + rng.randint(6, 12), y + rng.randint(4, 8)), fill=(40, 34, 40))
    return img


def tower():
    """The owner's crane cab on a lattice tower, with a boom over the quay."""
    img, d = new(120, 132)
    legs = [(40, 131), (70, 131)]
    for x, y in legs:
        d.line((x, y, x + (55 - x) * .4, 40), fill=(76, 78, 88), width=3)
    for y in range(50, 131, 14):
        d.line((44, y, 66, y + 12), fill=(96, 98, 108))
        d.line((66, y, 44, y + 12), fill=(96, 98, 108))
    for y in range(124, 46, -10):                                  # zigzag stair
        d.line((74, y, 82, y - 10), fill=(150, 140, 110))
    d.rectangle((34, 18, 80, 44), fill=(176, 146, 70), outline=INK)
    d.rectangle((38, 23, 76, 33), fill=(160, 200, 214), outline=INK)
    for x in (50, 63):
        d.line((x, 23, x, 33), fill=INK)
    d.rectangle((50, 34, 54, 42), fill=LIGHT)
    d.line((80, 24, 118, 30), fill=(176, 146, 70), width=3)        # boom
    d.line((116, 30, 116, 70), fill=(60, 60, 70))
    d.rectangle((112, 70, 120, 76), fill=(70, 70, 78), outline=INK)
    d.line((34, 18, 80, 18), fill=shade((176, 146, 70), 30))
    d.text((38, 7), "UPRAVA", font=FONT, fill=(236, 230, 214))
    return img


def tank(r, h, col, label=None):
    """A standing tank: a cylinder with a lid, bands and a side ladder."""
    img, d = new(r * 2 + 8, h + r)
    d.rectangle((2, r // 2, r * 2 + 2, h + r // 2), fill=col, outline=INK)
    for y in range(r // 2 + 8, h + r // 2, 10):
        d.line((3, y, r * 2 + 1, y), fill=shade(col, -22))
    d.line((5, r // 2 + 2, 5, h + r // 2 - 2), fill=shade(col, 30), width=2)
    d.ellipse((2, 0, r * 2 + 2, r), fill=shade(col, 18), outline=INK)
    d.line((r * 2 - 4, r // 2, r * 2 - 4, h + r // 2), fill=(70, 70, 78))
    d.line((r * 2 - 1, r // 2, r * 2 - 1, h + r // 2), fill=(70, 70, 78))
    if label:
        d.text((8, r + 6), label, font=FONT, fill=INK)
    return img


def pump_house():
    """The air plant: a squat brick-and-steel hall with fans and fat pipes."""
    img, d = new(110, 70)
    d.rectangle((4, 22, 106, 69), fill=(126, 104, 92), outline=INK)
    for y in range(26, 68, 5):
        for x in range(6 + (y // 5 % 2) * 5, 104, 10):
            d.rectangle((x, y, x + 8, y + 3), outline=shade((126, 104, 92), -18))
    d.rectangle((2, 16, 108, 23), fill=(96, 100, 108), outline=INK)
    for cx in (28, 62, 90):
        d.ellipse((cx - 10, 30, cx + 10, 50), fill=(70, 76, 86), outline=INK)
        d.line((cx - 8, 40, cx + 8, 40), fill=(150, 156, 160))
        d.line((cx, 32, cx, 48), fill=(150, 156, 160))
    d.rectangle((44, 52, 56, 69), fill=(60, 54, 58), outline=INK)
    d.text((6, 3), "ZRAK", font=FONT, fill=(236, 230, 214))
    return img


def bar():
    """Zadnja kap, the dock bar: a hull end with a neon sign and a tin awning."""
    rng = random.Random(4)
    img = hull_house(104, 52, (88, 104, 112), rng, portholes=True)
    d = ImageDraw.Draw(img)
    top = 22
    d.rectangle((36, top + 30, 50, top + 51), fill=(60, 44, 40), outline=INK)
    d.polygon([(24, top + 26), (66, top + 26), (70, top + 32), (20, top + 32)], fill=(176, 90, 80), outline=INK)
    for x in range(24, 66, 6):
        d.line((x, top + 27, x + 2, top + 31), fill=(230, 220, 200))
    d.rectangle((14, top + 4, 90, top + 15), fill=INK, outline=(240, 120, 160))
    d.text((19, top + 5), "ZADNJA KAP", font=FONT, fill=(255, 150, 190))
    return img


def workshop():
    """The repair shop by the west airlock: a wide container with a roll door and a hoist."""
    rng = random.Random(12)
    img, d = new(86, 52)
    body = container(80, 30, (70, 120, 118), rng, door=False, window=False)
    img.alpha_composite(body, (3, 22))
    d.rectangle((14, 32, 46, 51), fill=(84, 84, 92), outline=INK)
    for y in range(34, 50, 3):
        d.line((15, y, 45, y), fill=(120, 120, 130))
    d.line((60, 22, 60, 4), fill=(80, 80, 90), width=2)
    d.line((60, 4, 82, 4), fill=(80, 80, 90), width=2)
    d.line((80, 4, 80, 16), fill=(60, 60, 70))
    d.rectangle((76, 16, 84, 22), fill=(150, 86, 56), outline=INK)
    d.text((52, 26), "SERVIS", font=FONT, fill=(236, 230, 214))
    return img


def stall(color, rng):
    img, d = new(36, 30)
    d.rectangle((3, 14, 33, 29), fill=(120, 90, 62), outline=INK)
    d.line((4, 3, 4, 14), fill=(80, 70, 60))
    d.line((32, 3, 32, 14), fill=(80, 70, 60))
    d.polygon([(0, 2), (36, 2), (34, 9), (2, 9)], fill=color, outline=INK)
    for x in range(4, 33, 6):
        d.line((x, 3, x + 2, 8), fill=(240, 232, 214))
    for x in range(6, 30, 6):
        d.ellipse((x, 11, x + 4, 15), fill=rng.choice(((214, 120, 60), (120, 170, 90), (220, 200, 90), (170, 120, 200))))
    return img


def scrap_pile(seed, w=60, h=30):
    rng = random.Random(seed)
    img, d = new(w, h)
    d.polygon([(0, h - 1), (w * .3, h * .2), (w * .55, h * .05), (w * .8, h * .35), (w - 1, h - 1)], fill=(96, 88, 84), outline=INK)
    for _ in range(18):
        x, y = rng.randint(6, w - 10), rng.randint(int(h * .3), h - 6)
        d.rectangle((x, y, x + rng.randint(3, 8), y + rng.randint(2, 5)),
                    fill=rng.choice((RUST, (140, 144, 150), (176, 146, 70), (70, 86, 120), (60, 60, 66))))
    return img


def gantry_crane():
    img, d = new(80, 96)
    for x in (8, 66):
        d.line((x, 95, x + 6, 10), fill=(176, 146, 70), width=3)
    d.line((6, 10, 78, 10), fill=(176, 146, 70), width=4)
    for y in range(22, 92, 14):
        d.line((10, y, 14, y - 10), fill=(120, 100, 56))
        d.line((70, y, 68, y - 10), fill=(120, 100, 56))
    d.line((40, 12, 40, 50), fill=(60, 60, 70))
    d.rectangle((32, 50, 48, 58), fill=(70, 120, 118), outline=INK)
    return img


def crate_pile(rng):
    img, d = new(30, 24)
    for x, y in ((0, 12), (14, 12), (7, 1)):
        d.rectangle((x, y, x + 13, y + 11), fill=(150, 104, 66), outline=INK)
        d.line((x + 2, y + 2, x + 11, y + 9), fill=(196, 150, 96))
    return img


def barrels(rng):
    img, d = new(26, 18)
    for x in (0, 9, 17):
        c = rng.choice(((150, 70, 64), (70, 120, 118), (176, 146, 70)))
        d.rectangle((x, 4, x + 8, 17), fill=c, outline=INK)
        d.ellipse((x, 1, x + 8, 7), fill=shade(c, 20), outline=INK)
    return img


def lamp():
    img, d = new(14, 40)
    d.line((4, 39, 4, 6), fill=(70, 70, 80), width=2)
    d.line((4, 6, 11, 6), fill=(70, 70, 80), width=2)
    d.rectangle((8, 7, 13, 11), fill=LIGHT, outline=INK)
    return img


def airlock_gate(wide=False):
    """A squat airlock house with a round door; it sits where a way crosses the dome wall."""
    w = 58 if wide else 44
    img, d = new(w, 40)
    d.rectangle((2, 8, w - 3, 39), fill=(96, 104, 114), outline=INK)
    d.rectangle((0, 4, w - 1, 9), fill=(130, 138, 146), outline=INK)
    cx = w // 2
    d.ellipse((cx - 12, 14, cx + 12, 38), fill=(60, 66, 76), outline=INK)
    d.ellipse((cx - 8, 18, cx + 8, 34), fill=(120, 130, 140), outline=INK)
    d.line((cx - 8, 26, cx + 8, 26), fill=INK)
    for x in (6, w - 10):
        d.rectangle((x, 12, x + 4, 16), fill=(240, 120, 90))
    return img


def bunk_hull(rng):
    return hull_house(rng.randint(84, 110), rng.randint(38, 46), rng.choice(((140, 132, 120), (118, 124, 132), (150, 120, 96))), rng)


# ---------- ground ----------

def mask_of(poly):
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).polygon(poly, fill=255)
    return m


def ground(img):
    d = ImageDraw.Draw(img)
    rng = random.Random(77)
    for _ in range(900):
        d.point((rng.randrange(W), rng.randrange(H)), fill=rng.choice((STAR, (150, 146, 190), (120, 110, 170), (236, 220, 180))))
    rock = sblob(ROCK_SHAPE["cx"], ROCK_SHAPE["cy"], ROCK_SHAPE["rx"], ROCK_SHAPE["ry"], ROCK_SHAPE["seed"], amp=.06)
    d.polygon([(x, y + 14) for x, y in rock], fill=(54, 46, 52))
    d.polygon(rock, fill=ROCK)
    rmask = mask_of(rock)
    for _ in range(5000):
        x, y = rng.randrange(W), rng.randrange(H)
        if rmask.getpixel((x, y)):
            d.point((x, y), fill=rng.choice((ROCK_LIGHT, ROCK_DARK, shade(ROCK, 8))))
    dome = sblob(DOME["cx"], DOME["cy"], DOME["rx"], DOME["ry"], DOME["seed"], amp=.03)
    dmask = mask_of(dome)
    for seed, (x, y, r) in enumerate(((120, 220, 24), (1140, 700, 30), (300, 820, 18), (1180, 230, 20),
                                      (90, 640, 16), (980, 840, 22), (820, 90, 14))):
        crater(img, x, y, r, seed)
    # Plated floor under the dome: mismatched plates, a few rusted ones, rivets at the seams.
    floor = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fd = ImageDraw.Draw(floor)
    for ty in range(0, H, 20):
        off = rng.randint(0, 30)
        for tx in range(-36 + off, W, 36):
            c = rng.choice(PLATES) if rng.random() > .05 else RUST
            fd.rectangle((tx, ty, tx + 35, ty + 19), fill=c, outline=shade(c, -10))
            fd.point((tx + 2, ty + 2), fill=shade(c, 20))
            fd.point((tx + 33, ty + 2), fill=shade(c, 20))
    img.paste(floor, (0, 0), dmask)
    # Oil stains and grime.
    for _ in range(60):
        x, y = rng.randrange(260, 1080), rng.randrange(170, 770)
        if dmask.getpixel((x, y)):
            d.ellipse((x, y, x + rng.randint(6, 16), y + rng.randint(3, 7)), fill=(70, 66, 70))
    # Ways: the quay first, then the alleys.
    for pts, width, col in STREETS:
        ps = wobble(pts, amount=width / 8, step=16, seed=width)
        d.line(ps, fill=QUAY_EDGE, width=width + 6, joint="curve")
        d.line(ps, fill=col, width=width, joint="curve")
    cx, cy, rx, ry = SQUARE
    d.polygon(sblob(cx, cy, rx + 4, ry + 4, 3), fill=QUAY_EDGE)
    d.polygon(sblob(cx, cy, rx, ry, 3), fill=QUAY)
    for k in range(0, 360, 30):                                    # chalk circle where traders meet
        a = math.radians(k)
        d.point((cx + math.cos(a) * rx * .5, cy + math.sin(a) * ry * .5), fill=(220, 214, 200))
    # Yellow-black safety stripes along the quay's berth ends.
    for x0, y0 in ((228, 446), (1060, 424)):
        for k in range(0, 40, 6):
            d.line((x0 + k, y0, x0 + k + 4, y0), fill=GOLD, width=3)
    # The dome wall: a low steel ring with a glass rim, struts and welded patches.
    ring = dome + dome[:1]
    d.line(ring, fill=INK, width=10)
    d.line(ring, fill=DOME_WALL, width=7)
    d.line(ring, fill=GLASS, width=2)
    for i in range(0, len(dome), 4):
        x, y = dome[i]
        d.rectangle((x - 2, y - 6, x + 2, y + 2), fill=(140, 150, 160), outline=INK)
    for i in (7, 19, 33, 52, 70, 88):
        x, y = dome[i]
        d.rectangle((x - 6, y - 4, x + 6, y + 4), fill=RUST, outline=INK)
    return dmask


def pad(img, cx, cy, rx, ry, seed):
    """A berth on bare rock: steel plates with a painted ring and tyre bumpers."""
    d = ImageDraw.Draw(img)
    d.polygon(sblob(cx, cy + 5, rx + 5, ry + 4, seed), fill=(60, 56, 62))
    d.polygon(sblob(cx, cy, rx, ry, seed), fill=(104, 104, 112))
    d.ellipse((cx - rx * .7, cy - ry * .7, cx + rx * .7, cy + ry * .7), outline=(214, 206, 190))
    for k in range(0, 360, 40):
        a = math.radians(k)
        x, y = cx + math.cos(a) * (rx - 6), cy + math.sin(a) * (ry - 5)
        d.ellipse((x - 4, y - 3, x + 4, y + 3), fill=(40, 38, 44), outline=INK)


def tube(d, a, b):
    """A pressurised walkway from a berth to an airlock."""
    d.line((a, b), fill=INK, width=16)
    d.line((a, b), fill=(150, 156, 166), width=12)
    n = int(math.dist(a, b) // 8)
    for i in range(1, n):
        x = a[0] + (b[0] - a[0]) * i / n
        y = a[1] + (b[1] - a[1]) * i / n
        if abs(b[0] - a[0]) > abs(b[1] - a[1]):
            d.line((x, y - 6, x, y + 6), fill=(110, 116, 126))
        else:
            d.line((x - 6, y, x + 6, y), fill=(110, 116, 126))


# ---------- placement ----------

def way_mask():
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    for pts, width, _col in STREETS:
        d.line(pts, fill=255, width=width + 14, joint="curve")
    cx, cy, rx, ry = SQUARE
    d.ellipse((cx - rx - 8, cy - ry - 8, cx + rx + 8, cy + ry + 8), fill=255)
    return m


def footprint(x, bottom, w):
    """The ground a building covers: its width, and a shallow depth behind its front."""
    return (int(x - w / 2), int(bottom - 24), int(x + w / 2), int(bottom))


def free(m, box):
    x0, y0, x1, y1 = box
    for x in range(x0, x1, 4):
        for y in range(y0, y1, 4):
            if not (0 <= x < W and 0 <= y < H) or m.getpixel((x, y)):
                return False
    return True


def take(m, box):
    ImageDraw.Draw(m).rectangle((box[0] - 3, box[1] - 2, box[2] + 3, box[3] + 3), fill=255)


def main():
    img = Image.new("RGBA", (W, H + CAPTION), rgba(SPACE))
    dmask = ground(img)
    d = ImageDraw.Draw(img)

    # Berths outside the dome, joined to the airlocks by tubes.
    pad(img, 108, 470, 92, 50, 1)
    pad(img, 640, 66, 96, 46, 2)
    pad(img, 1192, 440, 82, 58, 3)
    pad(img, 470, 850, 110, 40, 4)
    tube(d, (180, 470), (214, 468))
    tube(d, (640, 104), (640, 152))
    tube(d, (1120, 446), (1150, 444))
    tube(d, (448, 770), (456, 820))

    blocked = way_mask()
    ImageDraw.Draw(blocked).bitmap((0, 0), Image.eval(dmask, lambda v: 255 - v), fill=255)
    placed = []                                                    # (image, centre x, bottom y)

    def put(im, x, bottom, solid=True):
        placed.append((im, x, bottom))
        if solid:
            take(blocked, footprint(x, bottom, im.width))

    rng = random.Random(21)
    # The scrapyard: the Hulk and its yard, kept clear of houses. Nobody guards it outside.
    ImageDraw.Draw(blocked).rectangle((680, 520, 1040, 770), fill=255)
    # The owner's crane cab stands clear so its tower can be seen from the quay.
    ImageDraw.Draw(blocked).rectangle((846, 200, 968, 380), fill=255)
    # Key places, by hand.
    put(hulk(), 860, 680)
    put(wreck(61, 150, 58), 970, 584)
    put(wreck(62, 140, 56), 850, 560)
    put(tower(), 900, 330)
    put(bar(), 470, 444)
    put(workshop(), 300, 444)
    put(pump_house(), 470, 710)
    put(tank(18, 46, (120, 140, 150), "O2"), 400, 720)
    put(tank(16, 40, (120, 140, 150)), 340, 700)
    put(tank(20, 40, (176, 146, 70), "GORIVO"), 1010, 424)
    put(tank(14, 34, (176, 146, 70)), 1050, 410)
    put(gantry_crane(), 720, 690)
    for seed, (x, y) in enumerate(((1000, 640), (950, 516), (760, 560), (1040, 520))):
        put(scrap_pile(seed + 40, rng.randint(50, 70), rng.randint(24, 34)), x, y)
    put(bunk_hull(rng), 700, 770)
    put(bunk_hull(rng), 560, 640)
    put(bunk_hull(rng), 600, 740)
    for k, (x, y) in enumerate(((556, 486), (650, 488), (560, 552), (650, 556))):
        put(stall(((176, 90, 80), (70, 120, 118), (176, 146, 70), (110, 90, 150))[k], rng), x, y)
    for gate, (x, y) in AIRLOCKS.items():
        put(airlock_gate(gate in ("west", "east")), x, y + (6 if gate != "north" else 2), solid=False)

    # Fill the rest of the dome with container houses, densest near the quay.
    tries = 0
    while tries < 9000:
        tries += 1
        x = rng.randint(250, 1080)
        y = rng.randint(190, 790)
        if not dmask.getpixel((x, y)):
            continue
        stack = container_stack(rng)
        box = footprint(x, y, stack.width - 16)
        if free(blocked, box) and all(dmask.getpixel((px, py)) for px, py in ((box[0], box[1]), (box[2], box[1]), (box[0], box[3]), (box[2], box[3]))):
            put(stack, x, y)

    # Props in the gaps along the ways.
    for _ in range(140):
        x, y = rng.randint(240, 1090), rng.randint(180, 790)
        if not dmask.getpixel((x, y)):
            continue
        prop = rng.choice((crate_pile, barrels, lambda r: lamp()))(rng)
        box = footprint(x, y, prop.width)
        box = (box[0], y - 10, box[2], y)
        if free(blocked, box):
            put(prop, x, y)

    # Ships at their berths.
    lasta = sprite("otpornik/lasta.png", .75)
    placed.append((lasta, 96, 496))
    sokoli = sprite("rock77/sokoli_ship.png")
    placed.append((sokoli, 640, 88))
    republic = sprite("smokva/kizaru_ship_side.png", .72)
    rep = republic.copy()
    rep.putalpha(Image.eval(republic.getchannel("A"), lambda v: v * 45 // 100))
    placed.append((rep, 1196, 470))

    # People: the Lastans at their airlock, the Sokoli at theirs, dockers about the quay.
    for path, x, y in (("player_plain.png", 236, 492), ("skamp/opto.png", 252, 496), ("rock77/olgra.png", 222, 498),
                       ("iskra/npcs/veki.png", 160, 500)):
        placed.append((sprite(path), x, y))
    # The Sokoli are about the dock, not at the Hulk: Flasta at the bar, Pjeskers buying at the market, Cena by their ship.
    for path, x, y in (("ambar/flasta.png", 500, 460), ("ambar/pjeskers.png", 676, 506), ("ambar/cena.png", 640, 206)):
        placed.append((sprite(path), x, y))
    pr = random.Random(5)
    for x, y in ((360, 490), (520, 520), (600, 470), (690, 520), (760, 470), (850, 460), (420, 600),
                 (900, 560), (980, 470), (640, 610), (330, 640), (560, 700)):
        hair = pr.choice(((60, 40, 30), (150, 120, 80), (30, 26, 30), (200, 196, 190)))
        shirt = pr.choice(((176, 146, 70), (70, 120, 118), (150, 86, 56), (120, 124, 128), (190, 110, 60)))
        trousers = pr.choice(((60, 66, 90), (70, 60, 52), (88, 84, 80)))
        placed.append((person(hair, shirt, trousers), x, y))

    for im, x, bottom in sorted(placed, key=lambda t: t[2]):
        img.alpha_composite(im, (int(x - im.width / 2), int(bottom - im.height)))

    d = ImageDraw.Draw(img)
    # The crane way into the Hulk: up the crane's leg, along its beam, down onto the roof hatch.
    dashed(d, [(690, 690), (694, 606), (740, 604), (805, 618)], (226, 56, 48), width=3)
    # Power cables strung over the quay between stacks.
    cable_rng = random.Random(8)
    for x0 in range(330, 1040, 70):
        x1 = x0 + cable_rng.randint(40, 70)
        y0, y1 = cable_rng.randint(420, 440), cable_rng.randint(420, 440)
        mid = ((x0 + x1) / 2, max(y0, y1) + 10)
        d.line([(x0, y0), mid, (x1, y1)], fill=(40, 36, 44), width=1, joint="curve")
    # Numbered doors; the levels sheet repeats each number at the room it leads to.
    for n, (x, y) in {1: (214, 446), 2: (282, 432), 3: (470, 432), 4: (530, 432), 5: (920, 326), 6: (852, 668),
                      7: (805, 626), 8: (640, 136), 9: (470, 700), 10: (520, 688), 11: (1104, 424),
                      12: (560, 628), 13: (450, 776)}.items():
        marker(d, x, y, n)

    labels = [
        (110, 400, "LASTA SERVICE BERTH"), (300, 456, "REPAIR SHOP"), (470, 456, "BAR"),
        (600, 586, "MARKET"), (880, 728, "THE HULK (one wreck of three)"), (640, 12, "SOKOLI BERTH"),
        (960, 186, "OWNER'S CRANE CAB"), (440, 728, "AIR PLANT"), (980, 490, "SCRAPYARD"),
        (1180, 362, "EAST BERTH (Republic, empty on arrival)"), (470, 600, "BUNK HULLS"),
        (470, 874, "SCRAP BERTH"), (1030, 434, "FUEL"), (660, 584, "CRANE WAY"),
    ]
    for x, y, text in labels:
        sign(img, x, y, text, bg=GOLD, fg=INK)
    sign(img, 52, 12, "KRPA", bg=INK)

    d = ImageDraw.Draw(img)
    d.rectangle((0, H, W, H + CAPTION), fill=(34, 30, 52))
    lines = [
        "Krpa (proposed name), a cheap independent dock on a small rock under a patched dome. Containers stacked into houses, old hulls",
        "for the bar and bunks, one crooked quay from the west airlock (1) to the east berth (11). West: the Lasta's cheap service berth.",
        "The children are in the Hulk, one of three wrecks in the scrapyard; nothing outside marks it. Clues: the market's food order, the owner's rent",
        "book (5), Sokoli talk in the bar, Olgra hearing children up close. Ways in: front door (6) or up the crane (red line) to the roof hatch (7).",
    ]
    for i, line in enumerate(lines):
        d.text((12, H + 10 + i * 17), line, font=FONT, fill=(236, 230, 214))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.convert("RGB").save(OUT)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
