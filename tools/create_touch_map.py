#!/usr/bin/env python3
"""The walkable Touch, drawn for tools/build_touch_world.py from the pieces of the approved
concept (tools/create_touch_concept.py), and the art of its people.

The concept's layout is kept, but the ground is K times as large while houses and people keep their
size, so that there is room to walk and fight between the houses. Every place below is written in
the concept's coordinates; `k()` turns them into the map's.
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).parent))
import create_touch_concept as tc  # noqa: E402
from create_otpornik_concept import INK, canvas, blob, wobble  # noqa: E402
from create_skamp_concept import person, shade  # noqa: E402

ROOT = tc.ROOT
K = 1.4
W, H = int(tc.W * K), int(tc.H * K)
OPEN = 255


def k(p):
    return tuple(v * K for v in p)


def ks(points):
    return [k(p) for p in points]


TOWN = ks(tc.TOWN)
SQUARE = k(tc.SQUARE)
ROADS = [(ks(pts), w * 1.35) for pts, w in tc.ROADS]
CLEARINGS = [k(c) for c in tc.CLEARINGS]
LAKE, BROOK = ks(tc.LAKE), ks(tc.BROOK)
POND = blob(*k((560, 806, 74, 34)), 4, .14)
WHEAT = ks([(-10, 456), (70, 448), (170, 430), (290, 438), (376, 480), (392, 560), (396, 650), (330, 700), (270, 745), (150, 720), (40, 680), (-10, 650)])
YARD = k((112, 226, 318, 322))
QUAY = ks([(1000, 318), (1104, 300), (1132, 330), (1132, 520), (1100, 540), (1010, 530), (984, 440)])
LANE = 34                    # wide enough that the wheat in front hides feet, not people
BRIDGE = k((888, 664))
GATE_CARTS = ((417, 458), (417, 520))
WELL = (650, 440)

# marker -> place, in the concept's coordinates
POINTS = {
    "mc": (176, 840), "donat": (196, 846), "opto": (156, 846), "veki": (140, 836), "escort": (112, 846),
    "wheat": (232, 588), "wheat_edge": (214, 690),
    "gate": (384, 494), "sergeant": (428, 491), "guard_1": (440, 474), "guard_2": (446, 508), "guard_3": (462, 484), "guard_4": (470, 500), "gate_in": (494, 484),
    "school": (214, 254), "yard": (214, 284), "school_road": (330, 282), "hatch": (262, 306),
    "inn": (596, 545), "bakery": (678, 320), "tax": (800, 424), "well": (650, 455), "mill": (756, 772), "star": (168, 262),
    "donat_home": (420, 796), "davor_home": (954, 303), "pond": (540, 768), "road_end": (880, 424), "soldier_look": (872, 440), "ship_look": (906, 420),
    # townspeople
    "miller": (720, 778), "miller_2": (690, 760), "smith": (560, 402), "widow": (704, 462), "boy": (600, 470), "boy_2": (690, 420), "boy_3": (620, 408),
    "baker": (662, 326), "clerk": (776, 430), "old_man": (506, 502), "carter": (640, 590), "carter_2": (600, 700), "neighbour_yard": (470, 772),
}
HALL_POINTS = {"mc": (224, 226), "donat": (204, 230), "opto": (244, 230), "door": (224, 246), "stairs": (238, 66), "table": (70, 118), "master": (112, 142),
               "pirate_1": (200, 168), "pirate_2": (240, 160), "pirate_3": (276, 172), "pirate_4": (222, 192), "strip": (250, 158), "racks": (140, 60),
               "helper_1": (96, 154), "helper_2": (130, 154)}
GALLERY_POINTS = {"mc": (196, 66), "donat": (176, 66), "opto": (214, 66), "stairs": (196, 58), "bunks": (62, 112), "desk": (330, 118), "roll": (318, 60), "rail": (196, 80)}
INN_POINTS = {"mc": (132, 146), "donat": (116, 150), "opto": (148, 150), "door": (132, 162), "keeper": (66, 62), "bar": (66, 92), "guest_1": (60, 124), "guest_2": (186, 92), "guest_3": (212, 142),
              "oven": (210, 64)}
DONAT_POINTS = {"mc": (100, 124), "donat": (84, 128), "opto": (116, 128), "door": (100, 138), "beds": (44, 88), "neighbour": (142, 82), "oven": (164, 64), "bread": (108, 98)}
DAVOR_POINTS = {"mc": (100, 124), "donat": (84, 128), "opto": (116, 128), "door": (100, 138), "hook": (100, 58), "stove": (42, 78), "post": (150, 78)}


# ---------- people ----------

def people():
    """Everyone of Touch whose sprite is new: file name -> image."""
    gold, steel = tc.GOLD, (206, 212, 222)
    apron = lambda c: lambda d: d.rectangle((6, 14, 9, 19), fill=c)
    hat = lambda c: lambda d: (d.rectangle((2, 3, 13, 4), fill=c, outline=INK), d.rectangle((4, 0, 11, 3), fill=c, outline=INK))
    out = {
        "sergeant": tc.sergeant(), "fencer": tc.fencer(), "master": tc.MASTER(),
        "miller": person((226, 220, 206), (236, 230, 216), (130, 110, 90), hat((222, 210, 180))),
        "smith": person((70, 50, 42), (120, 92, 74), (60, 58, 70), apron((78, 60, 50))),
        "widow": person((150, 146, 150), (70, 66, 92), (52, 48, 66), lambda d: d.point((8, 12), fill=gold)),
        "boy": person((212, 170, 90), (120, 150, 96), (110, 84, 62), None),
        "baker": person((96, 60, 40), (240, 232, 214), (150, 96, 66), apron((226, 200, 150))),
        "clerk": person((90, 74, 60), (62, 76, 132), (44, 48, 72), lambda d: (d.line((5, 8, 10, 8), fill=INK), d.rectangle((11, 14, 14, 18), fill=(238, 230, 206), outline=INK))),
        "old_man": person((222, 222, 216), (150, 118, 80), (96, 84, 72), lambda d: d.line((14, 11, 14, 22), fill=tc.WOOD_D)),
        "carter": person((130, 70, 40), (176, 98, 64), (74, 66, 60), hat(tc.THATCH_L)),
        "innkeeper": person((60, 44, 40), (170, 70, 70), (70, 60, 60), apron((236, 230, 216))),
        "neighbour": person((206, 200, 196), (146, 96, 120), (92, 76, 84), apron((214, 196, 160))),
        "guest": person((104, 70, 44), (92, 124, 110), (80, 72, 66), None),
    }
    out["boy"] = out["boy"].resize((14, 20), Image.NEAREST)
    return out


# ---------- the ground ----------

def clear_noise(sigma, seed):
    return tc.noise((H, W), sigma * K, seed)


def ground():
    """Golden fields between hedges. Returns the drawing, what the locusts ate, and the hedges
    nobody walks through (each has gaps)."""
    rng = np.random.default_rng(4)
    y, x = np.mgrid[0:H, 0:W].astype(float)
    wx, wy = x + 60 * clear_noise(38, 1), y + 60 * clear_noise(38, 2)
    n = 74
    seeds = np.column_stack([rng.uniform(-40, W + 40, n), rng.uniform(-40, H + 40, n)])
    d = np.stack([np.hypot(wx - sx, (wy - sy) * 1.25) for sx, sy in seeds]).astype(np.float32)
    order = np.argsort(d, axis=0)[:2]
    cell = order[0]
    near = np.take_along_axis(d, order[:1], 0)[0]
    gap = np.take_along_axis(d, order[1:], 0)[0] - near
    golds = np.array([(228, 180, 76), (216, 164, 62), (238, 198, 98), (206, 152, 58), (222, 186, 92), (198, 178, 84), (232, 190, 70)], float)
    img = golds[rng.integers(0, len(golds), n)][cell]
    ang = rng.uniform(0, math.pi, n)[cell]
    row = (wx * np.cos(ang) + wy * np.sin(ang)) % 6
    img[row < 2] -= (22, 20, 14)
    img[(row >= 3) & (row < 4)] += (10, 10, 8)
    speck = rng.random((H, W))
    img[speck > .985] += (24, 26, 34)
    img[speck < .02] -= (30, 28, 16)
    r = np.hypot(x - 1130 * K, (y - 420 * K) * 1.05)
    eat = r < K * (285 + 80 * clear_noise(26, 5) + 26 * clear_noise(6, 6))
    grey = np.array(tc.EATEN, float) + (rng.random((H, W, 1)) - .5) * 14
    grey[row < 1.5] -= 14
    grey[speck > .99] = (176, 150, 96)
    img[eat] = grey[eat]
    shut = clear_noise(30, 11) > -.22                 # where not, the hedge has a gap
    hedge = (gap < 7) & shut
    leaf = rng.random((H, W))
    img[hedge & ~eat] = (122, 112, 54)
    img[hedge & ~eat & (leaf > .72)] = (152, 142, 72)
    img[hedge & ~eat & (leaf < .2)] = (92, 88, 44)
    img[hedge & eat] = (92, 80, 72)
    img[(gap < 10) & ~hedge & shut & ~eat] -= 20
    image = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).convert("RGBA")
    return image, eat, Image.fromarray((hedge * 255).astype(np.uint8))


def wheat_masks():
    """(everything that is wheat country, the wheat that stands, the lanes through it)."""
    edge = wobble(WHEAT + WHEAT[:1], 9, 20, 2)
    big = Image.new("L", (W, H), 0)
    ImageDraw.Draw(big).polygon(edge, fill=255)
    tall = big.copy()
    m = ImageDraw.Draw(tall)
    for i, (x, y, rx, ry) in enumerate(CLEARINGS):
        m.polygon(blob(x, y, rx * 1.02, ry * 1.1, i + 40, .12), fill=0)
    ways = [([CLEARINGS[a][:2], CLEARINGS[b][:2]], a * 9 + b) for a, b in tc.LANES]
    ways += [(ks([(330, 528), (404, 492)]), 3), (ks([(150, 800), (180, 740), (214, 700)]), 4), (ks([(244, 474), (262, 420), (258, 340)]), 5)]
    lanes = Image.new("L", (W, H), 0)
    for pts, seed in ways:
        line = wobble(pts, 7, 20, seed)
        for m, c in ((ImageDraw.Draw(tall), 0), (ImageDraw.Draw(lanes), 255)):
            m.line(line, fill=c, width=LANE, joint="curve")
            for x, y in line:
                m.ellipse((x - LANE / 2, y - LANE / 2, x + LANE / 2, y + LANE / 2), fill=c)
    return big, tall, lanes


def standing_wheat(img, tall, big):
    """The stubble goes on the ground; the wheat itself is returned as rows of sprites, so that
    whoever walks behind a row is hidden by it up to the chest."""
    rng = random.Random(21)
    floor = Image.new("RGBA", img.size, (232, 206, 138, 255))
    img.paste(floor, (0, 0), big)
    d = ImageDraw.Draw(img)
    bp, tp = big.load(), tall.load()
    for _ in range(3400):
        x, y = rng.randint(0, int(405 * K)), rng.randint(int(420 * K), int(800 * K))
        if bp[x, y]:
            d.point((x, y), fill=rng.choice(((206, 176, 108), (246, 224, 164))))
    # Under the wheat it is dark, so the rows never show bright ground between them.
    img.paste(Image.new("RGBA", img.size, (150, 106, 40, 255)), (0, 0), tall)
    rows, step = [], 12
    x1 = int(405 * K)
    for top in range(int(424 * K), int(750 * K), step):
        band, bd = canvas(x1, step + 22)
        some = False
        for y in range(top, top + step, 3):
            for x in range(0, x1 - 2, 3):
                xx, yy = x + rng.randint(0, 2), min(H - 1, y + rng.randint(-1, 1))
                if not tp[xx, yy]:
                    continue
                some = True
                front = not tp[xx, min(H - 1, yy + 8)]
                h = rng.randint(13, 18)
                b = yy - top + 22
                bd.line((xx, b, xx + rng.choice((-1, 0, 1)), b - h), fill=(134, 92, 34) if front else rng.choice(((176, 124, 42), (196, 140, 48), (160, 108, 38))))
                bd.line((xx, b - h, xx, b - h + 4), fill=rng.choice(((240, 196, 88), (228, 178, 70), (250, 214, 120))))
        if some:
            box = band.getbbox()
            rows.append((top + step, box[0], band.crop((box[0], box[1], box[2], step + 22))))
    return rows


def road_mask():
    mask = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(mask)
    for i, (pts, w) in enumerate(ROADS):
        d.line(wobble(pts, 4, 20, i), fill=255, width=int(w), joint="curve")
        for p in pts:
            d.ellipse((p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2), fill=255)
    # The paths to the escort, the two homes and the mill.
    for pts, w in ((ks([(120, 846), (160, 820), (180, 780), (204, 734), (214, 690)]), 26), (ks([(468, 778), (450, 796), (420, 800)]), 28), (ks([(694, 768), (726, 777), (786, 779)]), 32), (ks([(955, 296), (955, 312)]), 24), (ks([(300, 262), (330, 278)]), 30)):
        d.line(pts, fill=255, width=w)
    x, y, rx, ry = SQUARE
    d.polygon(blob(x, y, rx, ry, 9, .08, 20), fill=255)
    return mask


def terrain():
    img, eat, hedge = ground()
    big, tall, lanes = wheat_masks()
    wheat = standing_wheat(img, tall, big)
    d = ImageDraw.Draw(img)
    water = Image.new("L", img.size, 0)
    wd = ImageDraw.Draw(water)
    brook = wobble(BROOK, 7, 24, 2)
    lake = wobble(LAKE, 8, 24, 8) + [k((1290, 640))]
    d.line(brook, fill=(150, 142, 84), width=34, joint="curve")
    for pts in (lake, POND):
        d.line(pts + pts[:1], fill=(154, 140, 96), width=16, joint="curve")
    wd.line(brook, fill=255, width=24, joint="curve")
    for x, y in brook:
        wd.ellipse((x - 12, y - 12, x + 12, y + 12), fill=255)
    for pts in (lake, POND):
        wd.polygon(pts, fill=255)
    x, y = k((444, 800))
    ImageDraw.Draw(img).polygon(blob(x, y, 84, 24, 12, .1), fill=(214, 184, 120))
    img.paste(Image.new("RGBA", img.size, tc.WATER + (255,)), (0, 0), water)
    r = random.Random(1)
    wp = water.load()
    for _ in range(3000):
        x, y = r.randrange(W - 10), r.randrange(H)
        if wp[x, y] and wp[x + 9, y]:
            d.line((x, y, x + r.randint(4, 9), y), fill=tc.WATER_L if r.random() < .6 else (54, 104, 130))
    town = Image.new("L", img.size, 0)
    town_edge = wobble(TOWN + TOWN[:1], 7, 24, 6)
    ImageDraw.Draw(town).polygon(town_edge, fill=255)
    tc.brick_floor(img, town_edge, (206, 180, 134), 2)
    mask = road_mask()
    img.paste(Image.new("RGBA", img.size, tc.ROAD_D + (255,)), (0, 0), mask.filter(ImageFilter.MaxFilter(5)))
    img.paste(Image.new("RGBA", img.size, tc.ROAD + (255,)), (0, 0), mask)
    px = mask.load()
    d = ImageDraw.Draw(img)
    for _ in range(8000):
        x, y = r.randrange(W), r.randrange(H)
        if px[x, y]:
            d.line((x, y, x + r.randint(0, 3), y), fill=r.choice(((210, 190, 144), (238, 224, 186))))
    x, y, rx, ry = SQUARE
    for i, q in enumerate((1, .8, .6, .4, .2)):
        d.ellipse((x - rx * .82 * q, y - ry * .82 * q, x + rx * .82 * q, y + ry * .82 * q), fill=((214, 200, 168), (226, 212, 180))[i % 2], outline=(176, 158, 124))
    for i in range(16):
        a = i * math.pi / 8
        d.line((x + math.cos(a) * 20, y + math.sin(a) * 13, x + math.cos(a) * 92, y + math.sin(a) * 56), fill=(184, 166, 132))
    # The plank bridge over the brook.
    bx, by = BRIDGE
    plank = [(bx - 34, by - 20), (bx - 10, by - 40), (bx + 34, by + 18), (bx + 10, by + 38)]
    d.polygon(plank, fill=tc.WOOD_L, outline=INK)
    for i in range(1, 10):
        q = i / 10
        d.line((bx - 34 + 44 * q, by - 20 + 58 * q, bx - 10 + 44 * q, by - 40 + 58 * q), fill=tc.WOOD_D)
    tc.brick_floor(img, QUAY, (170, 160, 152), 5, 7)
    for y0 in (344 * K, 498 * K):
        d.rectangle((1120 * K, y0, 1216 * K, y0 + 20), fill=tc.WOOD, outline=INK)
        for x in range(int(1124 * K), int(1216 * K), 6):
            d.line((x, y0 + 1, x, y0 + 19), fill=tc.WOOD_D)
    # The school yard.
    x0, y0, x1, y1 = YARD
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2 + 9
    d.ellipse(YARD, fill=tc.HONEY, outline=INK)
    d.ellipse((x0 + 7, y0 + 4, x1 - 7, y1 - 9), fill=(214, 196, 150), outline=tc.HONEY_D)
    for q, c in ((1, (196, 180, 148)), (.7, (222, 208, 176)), (.34, (196, 180, 148))):
        d.ellipse((cx - 74 * q, cy - 34 * q, cx + 74 * q, cy + 34 * q), fill=c, outline=(150, 132, 100))
    d.line((cx - 50, cy, cx + 50, cy), fill=(150, 132, 100))
    # Its gates: to the town road and, south, to the field.
    d.polygon(ks([(284, 250), (326, 262), (322, 286), (288, 280)]), fill=tc.ROAD)
    d.polygon(ks([(240, 306), (270, 304), (266, 330), (246, 330)]), fill=tc.ROAD)
    hx, hy = k(POINTS["hatch"])
    d.rectangle((hx - 10, hy - 14, hx + 10, hy - 2), fill=tc.WOOD, outline=INK)
    d.line((hx - 9, hy - 8, hx + 9, hy - 8), fill=tc.WOOD_D)
    d.rectangle((hx - 2, hy - 7, hx + 2, hy - 4), fill=(120, 122, 136), outline=INK)
    return img, eat, mask, dict(hedge=hedge, tall=tall, water=water, town=town, big=big, plank=plank, lanes=lanes), wheat


# ---------- what stands on it ----------

def inside(pts, x, y):
    return tc.inside(pts, x, y)


def town_houses(mask):
    """The inn, the bakery and the tax office, then odd and plain houses wherever one fits off the
    road with room to walk round it."""
    made = {"inn": tc.inn(), "bakery": tc.bakery(), "tax": tc.tax_house()}
    placed = [(made[n], *k(tc.KEY[n]), n) for n in made]
    m = np.array(mask) > 0
    rng = random.Random(77)
    odd = [tc.loaf_house(1), tc.horreo(2), tc.granary(3), tc.loaf_house(4), tc.granary(6, 13, 26), tc.horreo(7), tc.granary(9, 18, 40), tc.loaf_house(9)]
    pool = [tc.cottage(i) for i in range(100, 150)]
    n = 0
    for y in range(int(300 * K), int(630 * K), 6):
        xs = list(range(int(414 * K), int(896 * K), 7))
        rng.shuffle(xs)
        for x in xs:
            for t in range(3):
                s = odd[n // 4 % len(odd)] if n % 4 == 2 and not t else pool[(n * 7 + t * 11) % len(pool)]
                foot = (x - s.width / 2, y - 26, x + s.width / 2, y)
                if not all(inside(TOWN, px, py) for px, py in ((foot[0] + 4, y), (foot[2] - 4, y), (x, y - 20))):
                    continue
                if m[int(foot[1]):y + 6, int(foot[0]) - 3:int(foot[2]) + 3].any():
                    continue
                # 12 px between two houses side by side; one behind another keeps its door free.
                if any(tc.hit((foot[0] - 6, y - s.height * .72, foot[2] + 6, y + 12), (ox - o.width / 2 - 6, oy - o.height * .72, ox + o.width / 2 + 6, oy + 12)) for o, ox, oy, _ in placed):
                    continue
                if any(math.hypot(x - k(p)[0], y - k(p)[1]) < 34 for name, p in POINTS.items() if name not in ("inn", "bakery", "tax")):
                    continue
                placed.append((s, x, y, ""))
                n += 1
                break
    return placed


def cart():
    img, d = canvas(40, 26)
    d.rectangle((4, 9, 36, 18), fill=tc.WOOD, outline=INK)
    d.line((5, 13, 35, 13), fill=tc.WOOD_L)
    d.line((6, 4, 14, 9, 24, 3, 34, 9), fill=tc.WOOD_D, width=2)
    for x in (10, 30):
        d.ellipse((x - 5, 13, x + 5, 23), fill=tc.WOOD_L, outline=INK)
        d.point((x, 18), fill=INK)
    return img


def well():
    img, d = canvas(32, 34)
    d.rectangle((4, 20, 27, 29), fill=tc.HONEY_D, outline=INK)
    d.ellipse((4, 14, 27, 25), fill=tc.HONEY, outline=INK)
    d.ellipse((8, 16, 23, 23), fill=INK)
    for x in (4, 26):
        d.line((x, 4, x, 20), fill=tc.WOOD_D, width=2)
    d.polygon([(0, 6), (15, 0), (31, 6)], fill=tc.THATCH, outline=INK)
    return img


def stripped(s):
    """A cottage whose thatch the locusts have eaten: bare rafters over the walls."""
    out = s.copy()
    d = ImageDraw.Draw(out)
    for x in range(6, s.width - 4, 6):
        d.line((x, 8, x - 2, 26), fill=INK, width=2)
    return out


def scenery(mask, eat, masks):
    """[(sprite, x, foot, solid)]; solid: (width share, depth) of the ground it takes."""
    rng = random.Random(9)
    things = []
    house = (.94, 20)
    for s, x, y, name in town_houses(mask):
        things.append((s, x, y, house))
    add = lambda s, p, solid=house: things.append((s, *k(p), solid))
    add(tc.school(), (214, 250), (.96, 74))
    add(tc.watermill(), (742, 762))
    add(tc.cottage(203), (420, 786))
    add(stripped(tc.cottage(211)), (958, 292))
    for i, p in enumerate(((1006, 98), (1090, 120), (952, 150), (1040, 178))):
        add(tc.straw_barn(i), p)
    for i, p in enumerate(((952, 776), (1046, 748), (1010, 838))):
        add(tc.straw_barn(i + 9, True), p)
    great = tc.silo(56, 178, 1)
    tc.door(ImageDraw.Draw(great), 31, great.height - 2, 18, 24, tc.NAVY_L)
    add(great, (1044, 432))
    for i, (x, y, w, h, b) in enumerate(((1008, 370, 36, 84, False), (1086, 366, 36, 92, True), (1010, 520, 38, 88, True), (1068, 530, 36, 74, False))):
        add(tc.silo(w, h, i + 5, b), (x, y))
    add(tc.pirate_ship(), (1173, 474), (.8, 30))
    add(tc.escort(), (112, 838), (.92, 22))
    for p in GATE_CARTS:
        add(cart(), p, (.9, 10))
    add(well(), (WELL[0], WELL[1] + 4), (.86, 12))
    taken = [k(p) for p in POINTS.values()]
    hedge = masks["hedge"].load()
    img_w = masks["water"].load()
    for i in range(520):
        x, y = rng.randint(14, W - 14), rng.randint(36, H - 8)
        if mask.getpixel((x, y)) or masks["town"].getpixel((x, y)) or masks["big"].getpixel((x, y)) or img_w[x, y] or hedge[x, y]:
            continue
        s = tc.tree(i, bool(eat[y, x])) if i % 6 == 0 else tc.stook()
        if eat[y, x] and i % 6:
            continue
        if any(tc.hit(tc.rect(s, x, y, 1), tc.rect(o, ox, oy, 1), 8) for o, ox, oy, _ in things) or any(math.hypot(x - a, y - b) < 34 for a, b in taken):
            continue
        if YARD[0] - 20 < x < YARD[2] + 20 and YARD[1] - 150 < y < YARD[3] + 20:
            continue
        things.append((s, x, y, (.4, 6) if i % 6 == 0 else (.7, 7)))
    return things


BODIES = {
    "soldiers": ((872, 424), (930, 412), (958, 436), (996, 452), (1040, 470), (1090, 384), (1092, 520), (914, 440)),
    "fencers": ((158, 282), (230, 296), (282, 268)),
}


def lay_bodies(img):
    for i, p in enumerate(BODIES["soldiers"]):
        x, y = k(p)
        tc.fallen(img, tc.soldiers()[i % 5], int(x), int(y), bool(i % 2))
    for i, p in enumerate(BODIES["fencers"]):
        x, y = k(p)
        tc.fallen(img, tc.fencer(), int(x), int(y), bool(i % 2))


# ---------- the rooms ----------

def room(w, h, wall, seed, wood=tc.WOOD_L, plaster=(222, 212, 192)):
    """A plank floor under a back wall `wall` high, and the walk mask of its floor."""
    img, d = canvas(w, h)
    rng = random.Random(seed)
    d.rectangle((0, 0, w - 1, h - 1), fill=wood)
    for y in range(wall, h, 8):
        d.line((0, y, w, y), fill=shade(wood, -26))
        for _ in range(w // 46 + 1):
            x = rng.randint(0, w)
            d.line((x, y, x, y + 7), fill=shade(wood, -26))
    d.rectangle((0, 0, w - 1, wall - 1), fill=plaster)
    for _ in range(w * wall // 60):
        x, y = rng.randint(2, w - 6), rng.randint(2, wall - 6)
        d.line((x, y, x + rng.randint(1, 4), y), fill=shade(plaster, rng.choice((-10, 8))))
    d.rectangle((0, wall - 6, w - 1, wall - 1), fill=tc.WOOD_D)
    d.line((0, wall, w, wall), fill=INK)
    d.rectangle((0, 0, w - 1, h - 1), outline=INK, width=4)
    walk = Image.new("L", (w, h), 0)
    ImageDraw.Draw(walk).rectangle((7, wall + 4, w - 8, h - 8), fill=OPEN)
    return img, walk


def doorway(img, walk, x, half=12):
    w, h = img.size
    d = ImageDraw.Draw(img)
    d.rectangle((x - half, h - 6, x + half, h - 1), fill=(236, 206, 140), outline=INK)
    ImageDraw.Draw(walk).rectangle((x - half, h - 20, x + half, h - 2), fill=OPEN)


def pane(d, x, y, w=22, h=22):
    d.pieslice((x, y - w // 2, x + w, y + w // 2), 180, 360, fill=(118, 168, 196), outline=INK)
    d.rectangle((x, y, x + w, y + h), fill=(118, 168, 196), outline=INK)
    d.line((x + w // 2, y - w // 2 + 1, x + w // 2, y + h - 1), fill=(222, 212, 192))
    d.line((x + 1, y + h // 2, x + w - 1, y + h // 2), fill=(222, 212, 192))
    d.line((x + 3, y + 4, x + 7, y), fill=(196, 226, 236))


def heap(w, h, seed):
    img, d = canvas(w + 2, h + 3)
    tc.grain(d, 1, w, h + 1, h - 2, seed)
    return img


def thing(w, h, draw):
    img, d = canvas(w, h)
    draw(d)
    return img


def table_sprite(w=34, h=15, extra=None, short=False):
    def draw(d):
        tc.table(d, 0, 8, w, h)
        if short:                                         # its left front leg is short
            d.rectangle((0, 8 + h + 1, 4, 8 + h + 5), fill=(0, 0, 0, 0))
        if extra:
            extra(d)
    return thing(w + 1, h + 14, draw)


def bed(blanket):
    def draw(d):
        d.rectangle((0, 0, 19, 37), fill=tc.WOOD, outline=INK)
        d.rectangle((2, 3, 17, 12), fill=(240, 234, 220), outline=INK)
        d.rectangle((2, 13, 17, 35), fill=blanket, outline=INK)
        d.line((3, 16, 16, 16), fill=shade(blanket, 26))
    return thing(20, 38, draw)


def oven(lit=True):
    def draw(d):
        d.rectangle((2, 0, 37, 35), fill=tc.BRICK, outline=INK)
        for y in range(3, 34, 5):
            for x in range(4 + y % 2 * 4, 35, 9):
                d.line((x, y, x + 5, y), fill=tc.BRICK_D)
        d.pieslice((9, 12, 31, 34), 180, 360, fill=INK)
        d.rectangle((9, 23, 31, 33), fill=INK)
        if lit:
            d.polygon([(12, 33), (15, 24), (18, 29), (21, 20), (24, 28), (27, 25), (29, 33)], fill=(255, 150, 50))
            d.polygon([(17, 33), (21, 26), (25, 33)], fill=(255, 226, 120))
    return thing(40, 37, draw)


def dummy_sprite():
    return thing(19, 26, lambda d: tc.dummy(d, 9, 24))


def book_sprite():
    return thing(16, 12, lambda d: (d.rectangle((1, 2, 13, 8), fill=(110, 48, 44), outline=INK), d.line((2, 7, 12, 7), fill=(236, 226, 196)), d.line((3, 4, 11, 4), fill=tc.GOLD)))


def furnish(img, walk, pieces):
    """pieces: (sprite, x left, foot, depth on the floor). Returns the area's scenery."""
    d = ImageDraw.Draw(walk)
    out = []
    for s, x, foot, depth in pieces:
        if depth:
            d.rectangle((x + 1, foot - depth, x + s.width - 2, foot), fill=0)
        out.append((foot, x, s))
    return out


def hall():
    img, walk = room(440, 256, 56, 1)
    d = ImageDraw.Draw(img)
    for x in (22, 68, 270, 316, 362, 404):
        pane(d, x, 20)
    tc.rack(d, 104, 14, 14)
    tc.rack(d, 104, 34, 14)
    # Stairs up to the gallery.
    d.rectangle((222, 4, 254, 58), fill=INK)
    for i in range(9):
        d.rectangle((224, 52 - i * 6, 252, 57 - i * 6), fill=shade(tc.WOOD_L, -i * 9), outline=INK)
    # The fencing strip, half under wheat.
    d.rectangle((96, 126, 372, 182), fill=(196, 180, 148), outline=(236, 226, 200))
    for x in (165, 234, 303):
        d.line((x, 127, x, 181), fill=(236, 226, 200), width=2)
    for x, y in ((284, 144), (340, 168)):
        tc.fallen(img, tc.fencer(), x, y, x > 300)
    rng = random.Random(4)
    for _ in range(420):                                   # spilt grain
        x, y = rng.randint(8, 430), rng.randint(62, 246)
        if rng.random() < abs(x - 210) / 240:
            d.point((x, y), fill=rng.choice(((250, 220, 130), (216, 168, 70))))
    doorway(img, walk, 224, 16)
    pieces = [(heap(104, 66, 3), 6, 248, 34), (heap(120, 56, 4), 316, 112, 30), (heap(112, 72, 5), 322, 248, 38), (heap(54, 26, 6), 276, 98, 14),
              (dummy_sprite(), 148, 226, 7), (dummy_sprite(), 284, 226, 7), (table_sprite(38, 16, short=True), 48, 108, 15)]
    return img, walk, furnish(img, walk, pieces)


def gallery():
    img, walk = room(392, 184, 48, 2, (150, 110, 72))
    d = ImageDraw.Draw(img)
    for x in (30, 80, 284, 350):
        pane(d, x, 18, 18, 18)
    d.rectangle((182, 4, 210, 52), fill=INK)
    for i in range(7):
        d.rectangle((184, 46 - i * 6, 208, 51 - i * 6), fill=shade(tc.WOOD_L, -40 + i * 5), outline=INK)
    # The opening over the hall, with the strip far below.
    d.rectangle((152, 84, 256, 180), fill=INK)
    d.rectangle((156, 92, 252, 180), fill=(126, 100, 74))
    d.rectangle((172, 118, 236, 150), fill=(150, 136, 112), outline=(170, 160, 140))
    for x in range(152, 258, 8):
        d.line((x, 78, x, 88), fill=tc.WOOD_D, width=2)
    d.line((150, 78, 258, 78), fill=tc.WOOD_L, width=2)
    for x in (150, 258):
        d.line((x, 78, x, 180), fill=tc.WOOD_L, width=3)
    ImageDraw.Draw(walk).rectangle((148, 78, 262, 183), fill=0)
    # The master's wall: a star of the Old Republic, and the pupils' roll.
    cx, cy = 318, 24
    star = [(cx + math.sin(i * math.pi / 5) * (12 if i % 2 == 0 else 5), cy - math.cos(i * math.pi / 5) * (12 if i % 2 == 0 else 5)) for i in range(10)]
    d.polygon(star, fill=tc.GOLD, outline=INK)
    d.rectangle((226, 12, 252, 38), fill=(236, 226, 196), outline=INK)
    for y in range(16, 36, 4):
        d.line((229, y, 229 + (y * 7) % 16 + 4, y), fill=(120, 96, 74))
    blues, reds = (92, 104, 140), (150, 84, 70)
    pieces = [(bed((blues, reds)[i % 2]), 10 + i * 30, 92, 30) for i in range(4)] + [(bed((reds, blues)[i % 2]), 10 + i * 30, 172, 30) for i in range(4)]
    shelf = thing(34, 34, lambda s: (s.rectangle((0, 0, 33, 33), fill=tc.WOOD_D, outline=INK), [s.rectangle((x, y, x + 2, y + 9), fill=((160, 70, 60), (70, 100, 130), (200, 170, 100))[(x + y) % 3]) for y in (3, 18) for x in range(3, 31, 4)]))
    papers = lambda s: (s.rectangle((8, 9, 18, 15), fill=(238, 230, 206), outline=INK), s.line((24, 14, 32, 8), fill=INK))
    pieces += [(shelf, 350, 176, 12), (shelf, 270, 176, 12), (table_sprite(40, 18, papers), 306, 144, 16)]
    return img, walk, furnish(img, walk, pieces)


def inn_room():
    img, walk = room(264, 172, 46, 5)
    d = ImageDraw.Draw(img)
    for x in range(20, 116, 10):
        d.rectangle((x, 16, x + 5, 26), fill=((190, 90, 60), (90, 130, 90), (230, 200, 120))[x // 10 % 3], outline=INK)
    d.line((16, 28, 118, 28), fill=tc.WOOD_D, width=2)
    pane(d, 146, 18, 18, 18)
    doorway(img, walk, 132)
    counter = thing(108, 22, lambda s: (s.rectangle((0, 0, 107, 21), fill=tc.WOOD, outline=INK), s.rectangle((1, 1, 106, 6), fill=tc.WOOD_L), [s.line((x, 8, x, 20), fill=tc.WOOD_D) for x in range(10, 106, 12)]))
    mug = lambda s: (s.rectangle((8, 7, 12, 12), fill=(230, 200, 120), outline=INK), s.rectangle((22, 6, 27, 10), fill=(196, 134, 76), outline=INK))
    stool = thing(9, 10, lambda s: (s.rectangle((0, 0, 8, 4), fill=tc.WOOD_L, outline=INK), s.line((1, 5, 1, 9), fill=INK), s.line((7, 5, 7, 9), fill=INK)))
    pieces = [(counter, 12, 84, 18), (oven(), 190, 58, 8), (table_sprite(36, 15, mug), 76, 128, 14), (table_sprite(36, 15, mug), 146, 100, 14), (table_sprite(36, 15, mug), 168, 142, 14)]
    pieces += [(stool, x, y, 0) for x, y in ((66, 126), (114, 126), (136, 98), (158, 140))]
    return img, walk, furnish(img, walk, pieces)


def donat_home():
    img, walk = room(200, 146, 44, 7)
    d = ImageDraw.Draw(img)
    pane(d, 88, 18, 18, 16)
    d.rectangle((22, 14, 46, 28), fill=tc.WOOD_L, outline=INK)                    # a shelf with a wooden ship
    d.polygon([(26, 23), (42, 23), (39, 27), (29, 27)], fill=tc.WOOD_D)
    d.polygon([(34, 15), (34, 22), (40, 22)], fill=(240, 234, 220))
    doorway(img, walk, 100)
    loaf = lambda s: (s.ellipse((9, 6, 24, 15), fill=(196, 134, 76), outline=INK), s.line((13, 8, 15, 12), fill=(236, 190, 120)), s.line((18, 8, 20, 12), fill=(236, 190, 120)))
    pieces = [(bed((92, 104, 140)), 14, 86, 30), (bed((150, 84, 70)), 40, 86, 30), (oven(), 152, 58, 8), (table_sprite(36, 15, loaf), 92, 88, 14)]
    return img, walk, furnish(img, walk, pieces)


def davor_home():
    img, walk = room(200, 146, 44, 8, (138, 120, 104), (184, 176, 164))
    d = ImageDraw.Draw(img)
    rng = random.Random(4)
    for _ in range(150):
        d.point((rng.randint(6, 194), rng.randint(48, 140)), fill=(92, 78, 70))
    for x in range(12, 192, 18):                                                   # the rafters' shadows: there is no roof
        d.line((x, 48, x - 14, 140), fill=(124, 106, 92), width=2)
    d.rectangle((92, 14, 108, 17), fill=(120, 122, 136), outline=INK)              # one sword hook
    d.line((96, 17, 96, 24, 99, 24), fill=(206, 212, 222), width=2)
    for i, y in enumerate(range(20, 40, 3)):                                       # notches: a child's height
        d.line((154, y, 158 + i % 2 * 2, y), fill=INK)
    d.line((153, 8, 153, 38), fill=tc.WOOD_D, width=2)
    doorway(img, walk, 100)
    stove = thing(30, 34, lambda s: (s.rectangle((1, 6, 28, 31), fill=(88, 90, 104), outline=INK), s.ellipse((8, 12, 21, 25), fill=INK), s.rectangle((11, 0, 17, 7), fill=(70, 72, 86), outline=INK)))
    frame = thing(26, 24, lambda s: (s.rectangle((0, 0, 25, 3), fill=(120, 122, 136), outline=INK), s.line((2, 3, 2, 23), fill=(120, 122, 136), width=2), s.line((23, 3, 23, 23), fill=(120, 122, 136), width=2)))
    return img, walk, furnish(img, walk, [(stove, 26, 72, 12), (frame, 148, 100, 6)])


# ---------- the grain tunnels ----------

TUNNEL_W, TUNNEL_H = int(1420 * K), int(412 * K)      # no higher: the map's depth sorting stops at 3990
SOIL_FLOOR, SOIL_FLOOR_D, SOIL_FLOOR_L = (166, 126, 94), (142, 104, 78), (186, 146, 110)
# Room -> x, y, rx, ry, in the coordinates of the approved plan (bugbeard_fight_tunnels.png); k() makes them the map's.
TUNNEL_ROOMS = {
    "threshing": (150, 226, 92, 62), "stores": (330, 118, 66, 42), "old_bins": (322, 344, 62, 40), "crossing": (500, 228, 62, 46),
    "flour": (676, 116, 68, 44), "sieve": (690, 342, 60, 40), "long_bin": (872, 226, 86, 54), "under_silo": (1066, 122, 74, 50),
    "rope_store": (1070, 346, 58, 38), "dock": (1270, 226, 112, 88)}
TUNNEL_WAYS = [("threshing", "stores"), ("threshing", "old_bins"), ("stores", "crossing"), ("old_bins", "crossing"), ("crossing", "flour"), ("crossing", "sieve"),
               ("flour", "long_bin"), ("sieve", "long_bin"), ("long_bin", "under_silo"), ("long_bin", "rope_store"), ("under_silo", "dock"), ("rope_store", "dock")]
# The passages the locusts gnaw through: from the room to the edge of the map.
TUNNEL_HOLES = {
    "stores": [(330, 118), (348, 44), (354, 4)], "old_bins": [(322, 344), (244, 374), (200, 408)],
    "crossing_n": [(500, 228), (502, 130), (490, 50), (496, 4)], "crossing_s": [(500, 228), (516, 330), (506, 408)],
    "sieve": [(690, 342), (614, 376), (580, 408)],
    "long_bin_n": [(872, 226), (866, 110), (880, 4)], "long_bin_s": [(872, 226), (896, 330), (884, 408)]}
TUNNEL_POINTS = {
    "mc": (142, 206), "donat": (128, 212), "opto": (160, 210), "well_ladder": (150, 188), "school_way": (66, 222),
    **{room: (x, y) for room, (x, y, _, _) in TUNNEL_ROOMS.items()},
    "crossing_way": (590, 172), "bin_way": (780, 158), "rope_way": (990, 268),
    "lamp_threshing": (214, 244), "lamp_crossing": (548, 240), "lamp_flour": (722, 134), "lamp_bin_west": (822, 246), "lamp_bin": (930, 236), "lamp_silo": (1112, 142),
    # the mouth of a hole is where its passage meets the room; its end is where the locusts come in
    **{f"mouth_{name}": at for name, at in (("stores", (342, 70)), ("old_bins", (262, 367)), ("crossing_n", (502, 172)), ("crossing_s", (509, 284)), ("sieve", (630, 369)),
                                            ("long_bin_n", (868, 160)), ("long_bin_s", (886, 288)))},
    **{f"hole_{name}": (pts[-1][0], 18 if pts[-1][1] < 200 else 398) for name, pts in TUNNEL_HOLES.items()},
    "bakery_hatch": (676, 92), "silo_trapdoor": (1090, 92), "quay_steps": (1218, 172), "ceiling": (1150, 160),
    "barge_1": (1284, 174), "barge_2": (1284, 226), "barge_3": (1284, 280), "smith": (1236, 206), "sergeant": (1248, 252),
    **{f"wait_{i + 1}": p for i, p in enumerate(((104, 232), (120, 248), (142, 258), (166, 252), (186, 238), (112, 214), (180, 220), (92, 244)))},
    **{f"meet_{i + 1}": p for i, p in enumerate(((474, 214), (482, 238), (466, 230), (490, 252), (512, 246)))}}


def tunnel_barge():
    """A grain barge at the quay under the town, seen from the side it is boarded on."""
    def draw(d):
        w, h = 98, 34
        d.polygon([(0, 6), (10, 1), (w - 18, 1), (w - 1, h / 2), (w - 18, h - 2), (10, h - 2), (0, h - 7)], fill=tc.WOOD, outline=INK)
        d.polygon([(6, 9), (12, 5), (w - 20, 5), (w - 9, h / 2), (w - 20, h - 7), (12, h - 7), (6, h - 10)], fill=tc.WOOD_L, outline=tc.WOOD_D)
        for x in range(20, w - 20, 14):
            d.line((x, 6, x, h - 8), fill=tc.WOOD_D)
        for x in (70, 78):
            d.ellipse((x - 5, 11, x + 5, 21), fill=(206, 184, 138), outline=INK)
    return thing(98, 34, draw)


def tunnel_lamp():
    def draw(d):
        d.line((6, 8, 6, 24), fill=tc.WOOD_D, width=2)
        d.line((4, 24, 9, 24), fill=INK)
        d.rectangle((3, 4, 9, 12), fill=(96, 84, 78), outline=INK)
        d.arc((3, 0, 9, 7), 180, 360, fill=INK)
    return thing(13, 25, draw)


def tunnel_floor():
    """The floor's mask: rooms, passages and the gnawed holes, drawn `grow` pixels wider each way."""
    def mask(grow, width):
        m = Image.new("L", (TUNNEL_W, TUNNEL_H), 0)
        d = ImageDraw.Draw(m)
        for i, (x, y, rx, ry) in enumerate(TUNNEL_ROOMS.values()):
            d.polygon(blob(*k((x, y, rx)), ry * K, i + 3, .07, 22), fill=255)
        lines = [wobble(ks([TUNNEL_ROOMS[a][:2], TUNNEL_ROOMS[b][:2]]), 5, 22, i + 20) for i, (a, b) in enumerate(TUNNEL_WAYS)]
        lines += [wobble(ks(pts), 3, 22, 90 + i) for i, pts in enumerate(TUNNEL_HOLES.values())]
        lines.append(wobble(ks([(150, 226), (60, 218), (4, 224)]), 4, 22, 99))
        for pts in lines:
            d.line(pts, fill=255, width=width, joint="curve")
            for x, y in pts:
                d.ellipse((x - width / 2, y - width / 2, x + width / 2, y + width / 2), fill=255)
        return m.filter(ImageFilter.MaxFilter(grow * 2 + 1)) if grow else m
    return mask


def tunnels():
    """The grain tunnels under the town, from the well to the barge dock under the quay."""
    rng = random.Random(6)
    img, d = canvas(TUNNEL_W, TUNNEL_H)
    d.rectangle((0, 0, TUNNEL_W, TUNNEL_H), fill=tc.SOIL_D)
    for _ in range(9000):
        x, y = rng.randint(0, TUNNEL_W), rng.randint(0, TUNNEL_H)
        d.point((x, y), fill=rng.choice((tc.SOIL, (72, 52, 44))))
    for _ in range(170):                                             # stones and roots in the earth
        x, y = rng.randint(0, TUNNEL_W), rng.randint(0, TUNNEL_H)
        r = rng.randint(2, 6)
        d.ellipse((x - r, y - r * .7, x + r, y + r * .7), fill=(84, 66, 62), outline=(48, 36, 40))
    masks = tunnel_floor()
    floor = masks(0, 36)
    a = np.array(floor) > 0
    face = np.zeros_like(a)                                          # the back wall over every edge of the floor, 16 px high
    for i in range(1, 17):
        face[:-i] |= a[i:]
    face &= ~a
    out = Image.fromarray((np.array(Image.fromarray(((a | face) * 255).astype("uint8")).filter(ImageFilter.MaxFilter(5)))).astype("uint8"))
    img.paste(INK, (0, 0), out)
    texture = Image.new("RGBA", img.size, (118, 84, 66, 255))
    td = ImageDraw.Draw(texture)
    for _ in range(26000):
        x, y = rng.randint(0, TUNNEL_W), rng.randint(0, TUNNEL_H)
        td.line((x, y, x + rng.randint(1, 5), y), fill=rng.choice(((104, 72, 58), (130, 94, 74), (96, 68, 56))))
    dock_x = int(1190 * K)
    td.rectangle((dock_x, 0, TUNNEL_W, TUNNEL_H), fill=tc.BRICK)      # the dock is a brick vault
    for row, y in enumerate(range(0, TUNNEL_H, 5)):
        td.line((dock_x, y, TUNNEL_W, y), fill=tc.BRICK_D)
        for x in range(dock_x + row % 2 * 5, TUNNEL_W, 10):
            td.line((x, y, x, y + 4), fill=tc.BRICK_D)
    img.paste(texture, (0, 0), Image.fromarray((face * 255).astype("uint8")))
    ground = Image.new("RGBA", img.size, SOIL_FLOOR + (255,))
    gd = ImageDraw.Draw(ground)
    for _ in range(15000):
        x, y = rng.randint(0, TUNNEL_W), rng.randint(0, TUNNEL_H)
        gd.line((x, y, x + rng.randint(2, 7), y), fill=rng.choice((SOIL_FLOOR_D, SOIL_FLOOR_D, SOIL_FLOOR_L)))
    for _ in range(5200):                                            # grain has been carried here for two hundred years
        x, y = rng.randint(0, dock_x), rng.randint(0, TUNNEL_H)
        gd.point((x, y), fill=rng.choice(((250, 220, 130), (216, 168, 70))))
    gd.rectangle((dock_x + 14, 0, TUNNEL_W, TUNNEL_H), fill=(158, 146, 140))
    for row, y in enumerate(range(0, TUNNEL_H, 11)):
        gd.line((dock_x + 14, y, TUNNEL_W, y), fill=(134, 124, 122))
        for x in range(dock_x + 14 + row % 2 * 10, TUNNEL_W, 20):
            gd.line((x, y, x, y + 10), fill=(134, 124, 122))
    # The floor is darker towards its edges.
    soft = np.array(floor.filter(ImageFilter.GaussianBlur(9))).astype(float) / 255
    g = np.array(ground).astype(float)
    g[..., :3] *= (np.clip(.5 + soft * .55, .55, 1))[..., None]
    img.paste(Image.fromarray(g.astype("uint8")), (0, 0), floor)
    d = ImageDraw.Draw(img)
    under = a & ~np.roll(a, 1, axis=0)                               # a dark line where the back wall stands on the floor
    px = img.load()
    for y, x in zip(*np.nonzero(under)):
        px[int(x), int(y)] = INK + (255,) if len(INK) == 3 else INK
    # Timber: a post on the back wall now and then, and a beam over it.
    tops = {}
    ys, xs = np.nonzero(under)
    for y, x in zip(ys, xs):
        tops.setdefault(int(x), []).append(int(y))
    for x in range(30, dock_x, 58):
        for y in tops.get(x, []):
            if y > 22 and abs(tops.get(x + 5, [0])[0] - tops.get(x, [0])[0]) < 6:
                d.rectangle((x - 2, y - 17, x + 2, y + 1), fill=tc.WOOD, outline=INK)
                d.rectangle((x - 9, y - 19, x + 9, y - 15), fill=tc.WOOD_L, outline=INK)

    # The water of the dock, east of the quay's edge, with its gate to the harbour.
    water = Image.new("L", img.size, 0)
    wd = ImageDraw.Draw(water)
    wd.polygon(ks([(1302, 120), (1420, 120), (1420, 330), (1302, 330), (1300, 226)]), fill=255)
    wet = ImageChops.multiply(water, floor)
    wet.paste(255, (int(1330 * K), int(150 * K), TUNNEL_W, int(306 * K)))
    sea = Image.new("RGBA", img.size, tc.WATER + (255,) if len(tc.WATER) == 3 else tc.WATER)
    sd = ImageDraw.Draw(sea)
    for _ in range(900):
        x, y = rng.randint(1290 * 14 // 10, TUNNEL_W), rng.randint(0, TUNNEL_H)
        sd.line((x, y, x + rng.randint(4, 9), y), fill=tc.WATER_L)
    img.paste(sea, (0, 0), wet)
    ex = int(1300 * K)
    for y in range(int(144 * K), int(312 * K), 9):
        d.rectangle((ex - 4, y, ex + 3, y + 8), fill=(186, 176, 168), outline=INK)
    for y in (int(150 * K), int(306 * K)):
        d.rectangle((int(1360 * K), y - 5, TUNNEL_W, y + 5), fill=tc.BRICK, outline=INK)

    # Ladders and stairs.
    def ladder(x, y0, y1):
        d.rectangle((x - 9, y0 - 3, x + 9, y0 + 4), fill=(226, 206, 150), outline=INK)
        for lx in (x - 6, x + 6):
            d.line((lx, y0, lx, y1), fill=tc.WOOD_D, width=2)
        for y in range(y0 + 4, y1, 5):
            d.line((x - 5, y, x + 5, y), fill=tc.WOOD_L, width=2)
    for x, y in ((150, 172), (676, 76), (1090, 78)):
        ladder(*map(int, (x * K, y * K - 22, y * K + 8)))
    sx, sy = map(int, k((1218, 160)))
    for i in range(6):
        d.rectangle((sx - 14, sy - i * 5, sx + 14, sy + 5 - i * 5), fill=shade((186, 176, 168), -i * 14), outline=INK)

    walk = Image.new("L", img.size, 0)
    walk.paste(OPEN, (0, 0), floor.filter(ImageFilter.MinFilter(5)))
    w = ImageDraw.Draw(walk)
    w.rectangle((ex - 6, 0, TUNNEL_W, TUNNEL_H), fill=0)
    w.rectangle((0, 0, int(34 * K), TUNNEL_H), fill=0)                # the way to the school is blocked with sacks
    # The wheat that runs down out of the silo.
    fx, fy = map(int, k((1052, 100)))
    d.rectangle((fx - 2, fy - 36, fx + 2, fy - 4), fill=(240, 200, 100))
    d.line((fx, fy - 36, fx, fy - 4), fill=(255, 232, 150))
    for x, y, r in ((690, 128, 34), (720, 122, 18)):                  # flour on the floor
        for _ in range(420):
            px_, py_ = rng.gauss(x * K, r * .7), rng.gauss(y * K, r * .3)
            if 0 < px_ < TUNNEL_W and floor.getpixel((int(px_), int(py_))):
                d.point((px_, py_), fill=(246, 242, 230))

    sack = lambda c=(206, 184, 138): thing(15, 15, lambda s: (s.ellipse((0, 2, 14, 14), fill=c, outline=INK), s.line((5, 2, 9, 2), fill=INK, width=2)))
    crate = lambda: thing(19, 16, lambda s: (s.rectangle((0, 0, 18, 15), fill=tc.WOOD, outline=INK), s.rectangle((1, 1, 17, 4), fill=tc.WOOD_L), s.line((1, 14, 17, 5), fill=tc.WOOD_D)))
    barrel = lambda: thing(15, 19, lambda s: (s.rectangle((1, 2, 13, 17), fill=tc.WOOD_L, outline=INK), s.ellipse((1, 0, 13, 5), fill=tc.WOOD, outline=INK), s.line((1, 12, 13, 12), fill=INK)))
    coil = lambda: thing(23, 15, lambda s: [s.ellipse((i, i, 22 - i, 14 - i), outline=c) for i, c in ((0, INK), (1, (206, 176, 120)), (2, (170, 138, 90)), (3, (206, 176, 120)), (4, INK))])
    sieve = lambda: thing(38, 24, lambda s: (s.polygon([(1, 10), (34, 1), (36, 7), (3, 17)], fill=tc.WOOD_L, outline=INK), s.line((6, 13, 32, 5), fill=(232, 188, 84), width=2), s.line((6, 16, 6, 23), fill=INK), s.line((31, 9, 31, 23), fill=INK)))
    rack = lambda: thing(40, 30, lambda s: (s.rectangle((0, 0, 39, 3), fill=tc.WOOD_L, outline=INK), s.rectangle((0, 14, 39, 17), fill=tc.WOOD_L, outline=INK), s.line((1, 0, 1, 29), fill=INK, width=2), s.line((38, 0, 38, 29), fill=INK, width=2),
                                            [s.ellipse((x, 6, x + 8, 14), fill=(206, 184, 138), outline=INK) for x in (4, 14, 25)], [s.ellipse((x, 20, x + 8, 28), fill=(190, 160, 112), outline=INK) for x in (6, 20)]))
    bench = lambda: thing(34, 12, lambda s: (s.rectangle((0, 0, 33, 5), fill=tc.WOOD_L, outline=INK), s.line((3, 6, 3, 11), fill=INK), s.line((30, 6, 30, 11), fill=INK)))
    pot = lambda: thing(17, 17, lambda s: (s.ellipse((0, 4, 16, 16), fill=(88, 90, 104), outline=INK), s.ellipse((2, 2, 14, 7), fill=(214, 130, 70), outline=INK)))
    at = lambda s, x, y, depth: (s, int(x * K - s.width / 2), int(y * K), depth)
    pieces = [
        at(heap(70, 30, 1), 84, 206, 10), at(bench(), 190, 206, 5), at(bench(), 116, 276, 5), at(pot(), 166, 274, 6), at(sack(), 54, 232, 9), at(sack(), 48, 222, 9), at(sack(), 50, 214, 9), at(sack(), 60, 242, 9), at(barrel(), 222, 212, 8),
        at(sack(), 294, 100, 6), at(sack(), 304, 97, 6), at(sack(), 286, 108, 6), at(crate(), 370, 110, 8), at(crate(), 380, 119, 8), at(rack(), 312, 146, 6),
        at(heap(62, 28, 2), 290, 330, 9), at(heap(48, 22, 3), 352, 362, 8), at(barrel(), 364, 330, 8),
        at(crate(), 477, 199, 8), at(barrel(), 534, 203, 8), at(sack(), 478, 262, 6),
        at(sack((238, 232, 216)), 640, 98, 7), at(sack((238, 232, 216)), 650, 94, 7), at(sack((238, 232, 216)), 710, 96, 7), at(sack((238, 232, 216)), 720, 101, 7), at(sack((238, 232, 216)), 632, 130, 7), at(rack(), 652, 150, 6),
        at(sieve(), 664, 330, 7), at(sieve(), 716, 332, 7), at(crate(), 658, 364, 8), at(sack(), 742, 350, 6),
        at(heap(46, 20, 5), 818, 228, 8), at(heap(64, 26, 6), 920, 206, 9), at(heap(70, 24, 7), 846, 274, 8),
        at(heap(104, 44, 4), 1052, 112, 14), at(barrel(), 1120, 112, 8), at(crate(), 1062, 164, 8), at(crate(), 1076, 166, 8),
        at(coil(), 1042, 332, 6), at(coil(), 1054, 326, 6), at(coil(), 1102, 330, 6), at(crate(), 1096, 368, 8), at(barrel(), 1032, 362, 8),
        at(crate(), 1196, 196, 8), at(crate(), 1206, 190, 8), at(coil(), 1212, 276, 6), at(barrel(), 1226, 288, 8), at(sack(), 1190, 252, 6)]
    for s, x, foot, _ in pieces:
        tc.shadow(img, x, foot - 4, x + s.width, foot + 4)
    return img, walk, furnish(img, walk, pieces)


# ---------- the roof of the great silo ----------

ROOF_W, ROOF_H = 720, 500
ROOF_MIDDLE = (360, 240)
ROOF_RIM, ROOF_FLOOR = (204, 178), (182, 157)      # radii: the wall's outer edge, and the floor inside it
SHAFT = (40, 31)
ROOF_POINTS = {
    "middle": (360, 300), "donat": (452, 262), "hatch": (478, 246), "bugbeard": (352, 146), "bugbeard_near": (404, 190),
    "crate_1": (268, 178), "crate_2": (462, 330), "crate_3": (262, 306), "crate_4": (440, 158),
}


def silo_roof(below, broken=False):
    """The great silo's roof from above, with an open grain shaft in the middle. `below`: the harbour
    and the town as they look from up there, ROOF_W x ROOF_H. `broken`: without the hatch and what
    stood on the east side, where BugBeard's ship has come through (create_touch_top.py draws it)."""
    rng = random.Random(12)
    img = below.convert("RGBA").filter(ImageFilter.GaussianBlur(.6))
    img = Image.blend(img, Image.new("RGBA", img.size, (150, 158, 150, 255)), .42)      # the air between
    cx, cy = ROOF_MIDDLE
    ring = lambda rx, ry, dy=0: (cx - rx, cy - ry + dy, cx + rx, cy + ry + dy)
    layer, d = canvas(*img.size)
    d.ellipse(ring(ROOF_RIM[0] + 26, ROOF_RIM[1] + 20, 58), fill=(30, 26, 44, 90))      # its shadow on the quay
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(9)))
    # The brick wall going down on the near side, darker the lower it is.
    wall = Image.new("L", img.size, 0)
    wd = ImageDraw.Draw(wall)
    for dy in range(0, 47):
        wd.ellipse(ring(ROOF_RIM[0] - dy * .32, ROOF_RIM[1] - dy * .2, dy), fill=255)
    brick = Image.new("RGBA", img.size, tc.BRICK + (255,))
    bd = ImageDraw.Draw(brick)
    for row, dy in enumerate(range(0, 64, 5)):
        bd.arc(ring(ROOF_RIM[0], ROOF_RIM[1], dy), 0, 180, fill=tc.BRICK_D)
        for a in range(row % 2 * 2, 180, 4):
            x, y = cx + ROOF_RIM[0] * math.cos(math.radians(a)), cy + ROOF_RIM[1] * math.sin(math.radians(a)) + dy
            bd.line((x, y, x, y + 4), fill=tc.BRICK_D)
    img.paste(brick, (0, 0), wall)
    d = ImageDraw.Draw(img)
    # The low wall round the roof, with its teeth.
    d.ellipse(ring(*ROOF_RIM), fill=(134, 128, 138), outline=INK, width=3)
    for i in range(44):
        a = i * math.tau / 44
        x, y = cx + (ROOF_RIM[0] - 10) * math.cos(a), cy + (ROOF_RIM[1] - 10) * math.sin(a)
        d.rectangle((x - 6, y - 6, x + 6, y + 5), fill=(120, 114, 126), outline=INK)
        d.rectangle((x - 5, y - 5, x + 5, y), fill=(164, 160, 166))
    # Flagstones laid in rings.
    floor = Image.new("RGBA", img.size, (178, 170, 164, 255))
    fd = ImageDraw.Draw(floor)
    for i in range(9):
        k_ = 1 - i * .092
        rx, ry = ROOF_FLOOR[0] * k_, ROOF_FLOOR[1] * k_
        for j in range(max(10, 44 - i * 4)):
            a0 = j * 360 / max(10, 44 - i * 4) + i * 7
            fd.pieslice(ring(rx, ry), a0, a0 + 360 / max(10, 44 - i * 4), fill=shade((178, 170, 164), rng.choice((-9, -5, 0, 0, 4, 7))))
    for i in range(9):
        k_ = 1 - i * .092
        n = max(10, 44 - i * 4)
        fd.ellipse(ring(ROOF_FLOOR[0] * k_, ROOF_FLOOR[1] * k_), outline=(150, 142, 138))
        for j in range(n):
            a = math.radians(j * 360 / n + i * 7)
            fd.line((cx + ROOF_FLOOR[0] * k_ * math.cos(a), cy + ROOF_FLOOR[1] * k_ * math.sin(a),
                     cx + ROOF_FLOOR[0] * (k_ - .092) * math.cos(a), cy + ROOF_FLOOR[1] * (k_ - .092) * math.sin(a)), fill=(152, 144, 140))
    for _ in range(26):                                              # cracks, and weeds in some of them
        a, r = rng.random() * math.tau, .35 + rng.random() * .6
        x, y = cx + ROOF_FLOOR[0] * r * math.cos(a), cy + ROOF_FLOOR[1] * r * math.sin(a)
        pts = [(x, y)]
        for _ in range(3):
            pts.append((pts[-1][0] + rng.randint(-8, 8), pts[-1][1] + rng.randint(-5, 5)))
        fd.line(pts, fill=(128, 120, 120))
        if rng.random() < .5:
            for i in range(4):
                fd.line((x + i * 2, y, x + i * 2 + rng.randint(-2, 2), y - rng.randint(2, 5)), fill=rng.choice(((112, 130, 70), (138, 150, 84))))
    for _ in range(900):                                             # grain spilt round the shaft
        a, r = rng.random() * math.tau, abs(rng.gauss(0, .34))
        x, y = cx + (SHAFT[0] + r * 150) * math.cos(a), cy + (SHAFT[1] + r * 128) * math.sin(a)
        fd.point((x, y), fill=rng.choice(((250, 220, 130), (216, 168, 70), (196, 150, 62))))
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).ellipse(ring(*ROOF_FLOOR), fill=255)
    img.paste(floor, (0, 0), mask)
    d = ImageDraw.Draw(img)
    d.ellipse(ring(*ROOF_FLOOR), outline=INK)
    d.arc(ring(ROOF_FLOOR[0] - 1, ROOF_FLOOR[1] - 1), 180, 360, fill=(120, 112, 116), width=5)      # the wall's shade
    # The shaft: a kerb, the dark, and the grain far down.
    d.ellipse(ring(SHAFT[0] + 7, SHAFT[1] + 6), fill=(150, 146, 152), outline=INK)
    d.ellipse(ring(*SHAFT), fill=INK)
    d.ellipse(ring(SHAFT[0] - 7, SHAFT[1] - 8, 6), fill=(120, 88, 44))
    d.ellipse(ring(SHAFT[0] - 12, SHAFT[1] - 12, 9), fill=(196, 150, 62))
    for _ in range(90):
        a, r = rng.random() * math.tau, rng.random() ** .5
        d.point((cx + r * (SHAFT[0] - 13) * math.cos(a), cy + 9 + r * (SHAFT[1] - 13) * math.sin(a)), fill=rng.choice(((250, 220, 130), (216, 168, 70))))
    # The hatch with its lid thrown back, and the top of the ladder.
    if not broken:
        d.rectangle((492, 230, 520, 256), fill=tc.WOOD_D, outline=INK)
        d.rectangle((495, 233, 517, 253), fill=INK)
        for y in range(238, 253, 5):
            d.line((499, y, 513, y), fill=tc.WOOD_L, width=2)
        for x in (499, 513):
            d.line((x, 236, x, 253), fill=tc.WOOD, width=2)

    walk = Image.new("L", img.size, 0)
    w = ImageDraw.Draw(walk)
    w.ellipse(ring(ROOF_FLOOR[0] - 7, ROOF_FLOOR[1] - 8), fill=OPEN)
    w.ellipse(ring(SHAFT[0] + 9, SHAFT[1] + 8), fill=0)
    if not broken:
        w.rectangle((490, 226, 540, 258), fill=0)

    def lid(s):
        s.polygon([(2, 0), (31, 0), (29, 15), (0, 15)], fill=tc.WOOD_L, outline=INK)
        for x in (9, 17, 24):
            s.line((x, 1, x - 2, 14), fill=tc.WOOD_D)

    def winch(s):                                                    # stands on the kerb; its arm reaches over the shaft
        s.line((8, 92, 8, 30), fill=INK, width=7)
        s.line((8, 92, 8, 30), fill=tc.WOOD, width=5)
        s.line((8, 64, 34, 30), fill=INK, width=5)
        s.line((8, 64, 34, 30), fill=tc.WOOD, width=3)
        s.line((2, 32, 62, 14), fill=INK, width=7)
        s.line((2, 32, 62, 14), fill=tc.WOOD_L, width=5)
        s.ellipse((53, 7, 69, 23), fill=tc.WOOD, outline=INK)
        s.ellipse((58, 12, 64, 18), fill=INK)
        s.line((67, 16, 67, 60), fill=(206, 176, 120), width=1)
        s.arc((62, 58, 70, 68), 330, 200, fill=(196, 200, 210), width=2)

    def chair(s):                                                    # the captain's chair he has had carried up
        s.rectangle((3, 0, 38, 32), fill=(112, 30, 40), outline=INK)
        s.rectangle((6, 3, 35, 30), fill=(150, 44, 50))
        for x in (12, 20, 28):
            for y in (8, 16, 24):
                s.point((x, y), fill=tc.GOLD)
        s.line((3, 0, 38, 0), fill=tc.GOLD, width=2)
        s.ellipse((0, -3, 7, 4), fill=tc.GOLD, outline=INK)
        s.ellipse((34, -3, 41, 4), fill=tc.GOLD, outline=INK)
        s.rectangle((5, 28, 36, 38), fill=(132, 36, 44), outline=INK)
        for x in (0, 34):
            s.rectangle((x, 20, x + 7, 40), fill=tc.WOOD, outline=INK)
            s.line((x + 1, 21, x + 6, 21), fill=tc.GOLD)

    def flag(s):
        s.line((3, 0, 3, 74), fill=INK, width=4)
        s.line((3, 1, 3, 74), fill=tc.WOOD_L, width=2)
        s.polygon([(5, 4), (30, 7), (46, 4), (43, 16), (47, 28), (28, 31), (5, 28)], fill=(34, 30, 44), outline=INK)
        s.ellipse((15, 12, 33, 21), fill=(134, 196, 78))                # a locust where the skull would be
        s.ellipse((30, 12, 37, 19), fill=(134, 196, 78))
        s.point((35, 14), fill=(230, 60, 50))
        for x in (18, 23, 28):
            s.line((x, 21, x - 3, 26), fill=(134, 196, 78))
        s.line((17, 11, 30, 9), fill=(206, 226, 140), width=2)

    def table(s):                                                    # the baker's loaf, a mug, a spyglass
        s.rectangle((0, 8, 31, 14), fill=tc.WOOD_L, outline=INK)
        s.line((3, 15, 3, 21), fill=INK, width=2)
        s.line((28, 15, 28, 21), fill=INK, width=2)
        s.ellipse((2, 2, 16, 10), fill=(214, 150, 80), outline=INK)
        s.rectangle((19, 3, 24, 9), fill=(150, 146, 152), outline=INK)
        s.line((23, 11, 31, 7), fill=tc.GOLD, width=2)

    sack = lambda: thing(15, 15, lambda s: (s.ellipse((0, 2, 14, 14), fill=(206, 184, 138), outline=INK), s.line((5, 2, 9, 2), fill=INK, width=2)))
    barrel = lambda: thing(15, 19, lambda s: (s.rectangle((1, 2, 13, 17), fill=tc.WOOD_L, outline=INK), s.ellipse((1, 0, 13, 5), fill=tc.WOOD, outline=INK), s.line((1, 12, 13, 12), fill=INK)))
    coil = lambda: thing(23, 15, lambda s: [s.ellipse((i, i, 22 - i, 14 - i), outline=c) for i, c in ((0, INK), (1, (206, 176, 120)), (2, (170, 138, 90)), (3, (206, 176, 120)), (4, INK))])
    at = lambda s, x, foot, depth: (s, int(x - s.width / 2), foot, depth)
    pieces = [at(thing(42, 42, chair), 350, 126, 14), at(thing(48, 76, flag), 412, 122, 4), at(thing(33, 22, table), 306, 134, 8),
              at(thing(33, 16, lid), 508, 230, 8), at(thing(72, 94, winch), 338, 275, 0),
              at(sack(), 208, 212, 6), at(sack(), 220, 206, 6), at(sack(), 206, 222, 6), at(barrel(), 514, 292, 7), at(coil(), 502, 306, 5),
              at(barrel(), 262, 352, 7), at(sack(), 276, 358, 6), at(coil(), 404, 372, 5)]
    if broken:
        pieces = [piece for piece in pieces if piece[1] + piece[0].width / 2 < 480]
    for s, x, foot, depth in pieces:
        if depth:
            tc.shadow(img, x, foot - 4, x + s.width, foot + 4)
    return img, walk, furnish(img, walk, pieces)


def small_art():
    """Pictures the game puts down itself: file name -> image."""
    crate = lambda s: (s.rectangle((0, 4, 22, 21), fill=tc.WOOD, outline=INK), s.rectangle((0, 0, 22, 7), fill=tc.WOOD_L, outline=INK), s.line((2, 20, 20, 9), fill=tc.WOOD_D, width=2), s.line((7, 1, 7, 6), fill=tc.WOOD_D), s.line((15, 1, 15, 6), fill=tc.WOOD_D))
    return {"crate": thing(23, 22, crate), "book": book_sprite(), "barge": tunnel_barge(), "lamp": tunnel_lamp(), "duck": thing(12, 10, lambda d: (d.ellipse((0, 3, 8, 8), fill=(240, 236, 224), outline=INK), d.rectangle((6, 0, 9, 3), fill=(70, 120, 80), outline=INK), d.point((11, 2), fill=(240, 150, 50))))}
