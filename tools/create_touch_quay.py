#!/usr/bin/env python3
"""The harbour quay of Touch as an area of its own, large enough for BugBeard's ship to walk about
on, and the pictures of the ship and of the big locusts (tools/build_touch_world.py puts both into
the game). The shapes are those of the approved concept, art/concepts/bugbeard_fight_ship.png.

The ship is drawn from above with its head to the left. Its legs, feelers and eye lights are drawn by
the game (LocustShip), because they move. All places are in pixels of the area.
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).parent))
import create_touch_concept as tc  # noqa: E402
from create_otpornik_concept import INK, canvas  # noqa: E402
from create_skamp_concept import shade  # noqa: E402

W, H = 920, 640
EDGE = 690                                  # where the quay ends and the water begins
SILO = (24, 284, 316, 24)                   # left, right, foot, how far the foot bulges
FLOOR = [(286, 44), (EDGE, 34), (EDGE + 4, 604), (566, 618), (120, 604), (52, 486), (44, 352), (30, 300), (286, 300)]
GLOW = (120, 226, 96)
PLATE, PLATE_D, PLATE_L = (96, 108, 52), (66, 76, 40), (136, 150, 74)
BRASS, BRASS_L = (176, 128, 56), (232, 190, 96)
SAIL, SAIL_D, SAIL_L = (150, 146, 104), (104, 100, 66), (176, 172, 128)
IRON, IRON_L = (58, 56, 64), (92, 90, 102)
RED = (230, 60, 50)

# The three places the ship stands at are its middle; "crash" is where it ends up.
POINTS = {
    "mc": (604, 560), "opto": (582, 566), "steps": (622, 572), "ship_1": (556, 290), "ship_2": (436, 196), "ship_3": (430, 432),
    "crash": (412, 236), "silo_door": (150, 356), "tail": (560, 338), "north": (500, 70), "west": (200, 420), "south": (330, 590),
}


def silo_wall(img):
    """The great silo from the ground: too wide and too high for the picture."""
    x0, x1, foot, bulge = SILO
    w = x1 - x0
    mask = Image.new("L", img.size, 0)
    md = ImageDraw.Draw(mask)
    md.rectangle((x0, 0, x1, foot), fill=255)
    md.ellipse((x0, foot - bulge, x1, foot + bulge), fill=255)
    brick = Image.new("RGBA", img.size, tc.BRICK + (255,))
    d = ImageDraw.Draw(brick)
    rng = random.Random(3)
    sag = lambda x: bulge * math.sqrt(max(0.0, 1 - ((x - x0) / w * 2 - 1) ** 2))
    for row, y in enumerate(range(-30, foot + 4, 6)):
        for i in range(-1, 27):
            # Bricks get narrower towards the sides of the round wall.
            a0, a1 = (i + row % 2 * .5) / 26 * math.pi, (i + 1 + row % 2 * .5) / 26 * math.pi
            bx0, bx1 = x0 + w * (1 - math.cos(max(0, min(math.pi, a0)))) / 2, x0 + w * (1 - math.cos(max(0, min(math.pi, a1)))) / 2
            light = 1 - abs((bx0 + bx1) / 2 - (x0 + w * .36)) / w * 1.15
            c = shade(tc.BRICK, int(light * 34) - 24 + rng.choice((-6, -3, 0, 0, 3, 7)))
            y0, y1 = y + sag(bx0), y + sag(bx1)
            d.polygon([(bx0, y0), (bx1, y1), (bx1, y1 + 5), (bx0, y0 + 5)], fill=c)
            d.line((bx0, y0 + 5, bx1, y1 + 5), fill=shade(tc.BRICK_D, int(light * 20) - 16))
            d.line((bx0, y0, bx0, y0 + 5), fill=shade(tc.BRICK_D, int(light * 20) - 16))
    for y in (52, 176, 286):                                        # iron bands
        for x in range(x0, x1):
            yy = y + sag(x)
            light = int((1 - abs(x - (x0 + w * .36)) / w * 1.15) * 40) - 22
            d.line((x, yy, x, yy + 8), fill=shade((104, 100, 110), light))
            d.point((x, yy), fill=INK)
            d.point((x, yy + 8), fill=INK)
        for i in range(1, 14):
            x = x0 + w * (1 - math.cos(i / 14 * math.pi)) / 2
            d.rectangle((x - 1, y + sag(x) + 3, x + 1, y + sag(x) + 5), fill=(186, 180, 186))
    # The ladder Donat went up by.
    for x in (66, 78):
        d.line((x, 0, x, foot + sag(x) - 8), fill=INK, width=3)
        d.line((x, 0, x, foot + sag(x) - 8), fill=(150, 146, 152), width=1)
    for y in range(4, foot + 6, 8):
        d.line((66, y, 78, y), fill=(150, 146, 152))
    # The door, and the painted sheaf over it.
    d.rectangle((126, 288, 176, 350), fill=INK)
    d.rectangle((130, 292, 172, 350), fill=tc.NAVY)
    d.line((151, 292, 151, 350), fill=INK)
    for y in (300, 320):
        d.line((131, y, 171, y), fill=tc.NAVY_L)
    d.ellipse((128, 214, 174, 260), fill=tc.NAVY, outline=INK)
    d.ellipse((131, 217, 171, 257), outline=tc.GOLD)
    for i in range(-3, 4):
        d.line((151, 250, 151 + i * 4, 224 + abs(i) * 2), fill=tc.GOLD, width=2)
    d.line((144, 242, 158, 242), fill=INK, width=2)
    img.paste(brick, (0, 0), mask)
    d = ImageDraw.Draw(img)
    d.line((x0, 0, x0, foot), fill=INK, width=2)
    d.line((x1, 0, x1, foot), fill=INK, width=2)
    d.arc((x0, foot - bulge, x1, foot + bulge), 0, 180, fill=INK, width=2)


def quay():
    rng = random.Random(8)
    img, d = canvas(W, H)
    d.rectangle((0, 0, W, H), fill=(124, 108, 90))                  # the fields behind, eaten bare
    for _ in range(3600):
        x, y = rng.randint(0, 360), rng.randint(0, H)
        d.line((x, y, x + rng.randint(3, 7), y - 1), fill=rng.choice(((108, 94, 80), (136, 120, 98), (116, 100, 84))))
    for _ in range(700):
        x, y = rng.randint(280, EDGE), rng.choice((rng.randint(0, 34), rng.randint(612, H)))
        d.line((x, y, x + 5, y - 1), fill=rng.choice(((108, 94, 80), (136, 120, 98))))
    d.rectangle((EDGE, 0, W, H), fill=tc.WATER)
    for _ in range(420):
        x, y = rng.randint(EDGE + 4, W), rng.randint(0, H)
        d.line((x, y, x + rng.randint(4, 12), y), fill=tc.WATER_L if rng.random() < .55 else (54, 104, 130))
    tc.brick_floor(img, FLOOR, (170, 160, 152), 5, 9)
    d = ImageDraw.Draw(img)
    # The stone lip along the water, and its wall going down.
    d.rectangle((EDGE - 10, 34, EDGE, 606), fill=(150, 142, 138), outline=INK)
    d.rectangle((EDGE + 1, 36, EDGE + 7, 606), fill=(104, 96, 100))
    for y in range(44, 606, 18):
        d.line((EDGE - 9, y, EDGE - 1, y), fill=(120, 112, 112))
        d.line((EDGE + 1, y + 7, EDGE + 7, y + 7), fill=(82, 76, 84))
    for _ in range(120):                                            # weed on the wall
        x, y = EDGE + rng.randint(2, 8), rng.randint(38, 604)
        d.line((x, y, x, y + rng.randint(1, 4)), fill=rng.choice(((82, 112, 76), (66, 94, 72))))
    # Piers, both broken off, so nobody can hide from the ship on them.
    for y, end in ((118, 836), (506, 856)):
        layer, l = canvas(W, H)
        l.rectangle((EDGE + 4, y + 8, end + 4, y + 34), fill=(30, 40, 60, 90))
        img.alpha_composite(layer)
        d = ImageDraw.Draw(img)
        for x in range(EDGE + 8, end, 8):
            if (x // 8) % 9 == 4 or x > end - 40 and rng.random() < .35:
                continue
            top, low = y + rng.randint(-1, 1), y + 24 + rng.randint(-2, 2)
            d.rectangle((x, top, x + 7, low), fill=shade(tc.WOOD_L, rng.choice((-14, -6, 0, 6))), outline=INK)
            d.point([(x + 3, y + 3), (x + 3, y + 20)], fill=INK)
        for x in range(EDGE + 24, end, 44):
            for yy in (y - 3, y + 23):
                d.ellipse((x - 4, yy - 3, x + 4, yy + 4), fill=tc.WOOD_D, outline=INK)
    # What the fight yesterday left: scorched stone, cracks, spilt grain, ropes.
    layer, l = canvas(W, H)
    for x, y, r in ((360, 110, 30), (610, 180, 22), (250, 500, 34), (520, 500, 26), (440, 330, 20)):
        for i in range(5):
            l.ellipse((x - r + i * 5, y - (r - i * 5) * .6, x + r - i * 5, y + (r - i * 5) * .6), fill=(44, 38, 44, 20 + i * 14))
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(2)))
    d = ImageDraw.Draw(img)
    for _ in range(34):
        x, y = rng.randint(120, EDGE - 40), rng.randint(70, 590)
        if not tc.inside(FLOOR, x, y) or y < 350 and x < 310:
            continue
        pts = [(x, y)]
        for _ in range(rng.randint(2, 4)):
            pts.append((pts[-1][0] + rng.randint(-12, 12), pts[-1][1] + rng.randint(-7, 7)))
        d.line(pts, fill=(116, 108, 108))
        if rng.random() < .4:
            for i in range(4):
                d.line((x + i * 2, y, x + i * 2 + rng.randint(-2, 2), y - rng.randint(2, 5)), fill=rng.choice(((112, 130, 70), (138, 150, 84))))
    for cx, cy, n, sx, sy in ((160, 372, 260, 34, 12), (330, 560, 130, 30, 12), (610, 90, 90, 22, 10), (100, 520, 160, 22, 14)):
        for _ in range(n):
            x, y = rng.gauss(cx, sx), rng.gauss(cy, sy)
            d.point((x, y), fill=rng.choice(((250, 220, 130), (216, 168, 70), (196, 150, 62))))
    for pts in ([(676, 232), (650, 246), (632, 236), (600, 252)], [(676, 372), (652, 360), (640, 372), (612, 362)]):
        d.line(pts, fill=INK, width=3, joint="curve")
        d.line(pts, fill=(206, 176, 120), width=1, joint="curve")
    # The steps from the barge dock.
    sx, sy = 612, 574
    d.rectangle((sx, sy, sx + 38, sy + 24), fill=tc.WOOD_D, outline=INK)
    for i in range(5):
        d.rectangle((sx + 3 + i * 6, sy + 3, sx + 8 + i * 6, sy + 21), fill=shade((150, 142, 138), -i * 24), outline=INK)
    silo_wall(img)

    walk = Image.new("L", img.size, 0)
    w = ImageDraw.Draw(walk)
    w.polygon(FLOOR, fill=255)
    w.rectangle((0, 0, 292, 346), fill=0)
    w.rectangle((EDGE - 10, 0, W, H), fill=0)
    w.rectangle((0, 0, W, 50), fill=0)
    w.rectangle((sx - 1, sy - 1, sx + 40, sy + 26), fill=0)

    out = []

    def add(s, x, foot, depth=8):
        left = int(x - s.width / 2)
        tc.shadow(img, left, foot - 4, left + s.width, foot + 4)
        w.rectangle((left + 1, foot - depth, left + s.width - 2, foot), fill=0)
        out.append((foot, left, s))
    add(tc.silo(38, 88, 21, True), 86, 462, 16)
    add(tc.silo(36, 74, 22), 118, 548, 16)
    add(tc.silo(38, 82, 23), 176, 594, 16)
    add(rubble(110, 40, 5), 152, 366, 12)
    add(crates(3, 1), 322, 92, 10)
    add(crates(2, 2), 640, 74, 10)
    add(crates(3, 4), 262, 600, 10)
    add(crates(2, 7), 668, 446, 10)
    add(barrel(), 306, 112, 6)
    add(barrel(), 296, 594, 6)
    add(barrel(), 660, 462, 6)
    add(sacks(), 474, 602, 8)
    add(sacks(), 226, 380, 8)
    for y in (90, 222, 390, 560):
        add(bollard(), 672, y, 6)
    add(crane(), 566, 84, 8)
    return img, walk, out


def thing(w, h, draw):
    s, d = canvas(w + 1, h + 1)
    draw(d)
    return s


def crates(n, seed):
    rng = random.Random(seed)

    def one(s, x, y):
        s.rectangle((x, y + 4, x + 21, y + 20), fill=tc.WOOD, outline=INK)
        s.rectangle((x, y, x + 21, y + 6), fill=tc.WOOD_L, outline=INK)
        s.line((x + 2, y + 19, x + 19, y + 8), fill=tc.WOOD_D, width=2)
        for k in (7, 14):
            s.line((x + k, y + 1, x + k, y + 5), fill=tc.WOOD_D)

    def draw(s):
        for i in range(n):
            one(s, i * 20 + rng.randint(0, 1), 16)
        if n > 2:
            one(s, 11, 1)
    return thing(20 * n + 3, 37, draw)


def barrel():
    return thing(15, 19, lambda s: (s.rectangle((1, 2, 13, 17), fill=tc.WOOD_L, outline=INK), s.ellipse((1, 0, 13, 5), fill=tc.WOOD, outline=INK), s.line((1, 12, 13, 12), fill=INK)))


def sacks():
    def draw(s):
        for x, y in ((0, 9), (15, 9), (8, 0)):
            s.ellipse((x, y + 1, x + 16, y + 14), fill=(206, 184, 138), outline=INK)
            s.arc((x + 2, y + 3, x + 13, y + 13), 190, 260, fill=(232, 214, 172))
            s.line((x + 6, y + 1, x + 10, y + 1), fill=INK, width=2)
    return thing(32, 24, draw)


def bollard():
    return thing(13, 16, lambda s: (s.rectangle((3, 5, 9, 15), fill=IRON, outline=INK), s.ellipse((0, 0, 12, 7), fill=IRON_L, outline=INK), s.arc((1, 6, 11, 14), 0, 180, fill=(206, 176, 120), width=2)))


def crane():
    """A small hand crane for grain sacks, its hook over the water side."""
    def draw(s):
        s.rectangle((4, 58, 28, 66), fill=tc.WOOD_D, outline=INK)
        s.rectangle((12, 8, 18, 60), fill=tc.WOOD, outline=INK)
        s.line((15, 12, 58, 4), fill=INK, width=6)
        s.line((15, 12, 58, 4), fill=tc.WOOD_L, width=4)
        s.line((17, 34, 40, 9), fill=INK, width=4)
        s.line((17, 34, 40, 9), fill=tc.WOOD, width=2)
        s.line((57, 6, 57, 36), fill=(206, 176, 120))
        s.arc((53, 34, 61, 43), 330, 200, fill=(196, 200, 210), width=2)
        s.ellipse((8, 40, 22, 54), fill=IRON, outline=INK)
        s.ellipse((13, 45, 17, 49), fill=IRON_L)
    return thing(64, 67, draw)


def rubble(w, h, seed):
    rng = random.Random(seed)

    def draw(s):
        for i in range(int(w * h / 46)):
            t = rng.random()
            y = h - 3 - t * (h - 12)
            half = (w / 2 - 6) * (1 - t * .8)
            x = w / 2 + rng.uniform(-half, half)
            a, b = rng.randint(5, 10), rng.randint(3, 6)
            c = rng.choice((tc.BRICK, tc.BRICK_D, shade(tc.BRICK, -14), (124, 116, 118)))
            s.polygon([(x - a / 2, y), (x - a / 3, y - b), (x + a / 2, y - b + 1), (x + a / 2 - 1, y + 2)], fill=c, outline=INK)
            s.line((x - a / 3 + 1, y - b + 1, x + a / 3, y - b + 1), fill=shade(c, 26))
        s.line((w * .3, h * .5, w * .62, h * .2), fill=INK, width=5)      # a roof beam in it
        s.line((w * .3, h * .5, w * .62, h * .2), fill=tc.WOOD, width=3)
    return thing(w, h, draw)


# ---------- the ship ----------

def hull():
    """The ship from above without its legs, wings and feelers, head to the left. 330 x 110; the middle
    of the picture is the ship's middle."""
    img, d = canvas(330, 110)
    cy = 55
    rng = random.Random(4)
    body = [(76, 32), (110, 26), (200, 28), (280, 44), (312, cy), (280, 66), (200, 82), (110, 84), (76, 78)]
    d.polygon([(296, 46), (328, 34), (320, cy), (328, 76), (296, 64)], fill=BRASS, outline=INK)          # rudder tail
    for y in (43, 51, 59, 67):
        d.line((304, cy + (y - cy) * .5, 323, y), fill=shade(BRASS, -34))
    d.polygon(body, fill=PLATE, outline=INK)
    for x in range(82, 300, 2):                                     # the plates' round back: light north, dark south
        top = 28 if x < 200 else 28 + (x - 200) * .22
        d.line((x, top + 2, x, top + 5), fill=PLATE_L)
        d.line((x, 110 - top - 6, x, 110 - top - 2), fill=PLATE_D)
    for x in (120, 146, 172, 198, 222):
        top = 28 if x < 200 else 28 + (x - 200) * .22
        d.line((x, top, x - 3, 39), fill=INK)
        d.line((x, 110 - top, x - 3, 71), fill=INK)
        d.point([(x + 4, top + 5), (x + 4, 105 - top)], fill=BRASS_L)
    d.line(body + body[:1], fill=INK, width=2)
    # The deck, with its rail.
    deck = [(98, 38), (190, 38), (236, 47), (246, cy), (236, 63), (190, 72), (98, 72)]
    d.polygon(deck, fill=tc.WOOD_L, outline=INK)
    for row, y in enumerate(range(43, 72, 5)):
        inset = 0 if 47 < y < 63 else 24
        d.line((100, y, 236 - inset, y), fill=tc.WOOD)
        for x in range(110 + row * 13 % 30, 226 - inset, 34):
            d.line((x, y, x, y - 4), fill=tc.WOOD)
            d.point((x + 2, y - 2), fill=tc.WOOD_D)
    d.line(deck + deck[:1], fill=BRASS, width=1)
    for x in (252, 266, 280, 294):                                  # the abdomen's rings
        r = 27 - (x - 252) * .34
        d.arc((x - 9, cy - r, x + 9, cy + r), 270, 90, fill=INK, width=2)
        d.arc((x - 7, cy - r + 2, x + 11, cy + r - 2), 275, 340, fill=PLATE_L, width=1)
    # Mast, brood hatch, a wheel, a coil, his mug.
    d.ellipse((128, 45, 148, 65), fill=tc.WOOD_D, outline=INK, width=2)
    d.ellipse((133, 50, 143, 60), fill=tc.WOOD, outline=INK)
    d.rectangle((166, 44, 198, 66), fill=INK, outline=BRASS)
    for x in range(171, 198, 5):
        d.line((x, 45, x, 65), fill=BRASS)
    for x, y in ((174, 50), (184, 59), (190, 49)):
        d.rectangle((x, y, x + 1, y), fill=GLOW)
    d.ellipse((104, 47, 120, 63), outline=INK, width=2)
    d.ellipse((106, 49, 118, 61), outline=tc.WOOD)
    for a in range(0, 360, 45):
        d.line((112, cy, 112 + 9 * math.cos(math.radians(a)), cy + 9 * math.sin(math.radians(a))), fill=tc.WOOD_D)
    for i in range(3):
        d.ellipse((210 + i * 2, 50 + i * 2, 224 - i * 2, 62 - i * 2), outline=(206, 176, 120) if i % 2 == 0 else INK)
    # Head: plates, his hat in iron, brass jaws, the rope beard with its rings under them.
    for i, y in enumerate(range(cy - 15, cy + 16, 6)):
        x = 14 + abs(i - 2.5) * 3 + rng.randint(-2, 2)
        d.line((38, cy + (y - cy) * .8, x, y), fill=INK, width=4)
        d.line((38, cy + (y - cy) * .8, x + 1, y), fill=(74, 62, 58), width=1)
        d.rectangle((x + 5, y - 2, x + 7, y + 2), fill=tc.GOLD, outline=INK)
    for s in (-1, 1):
        d.polygon([(38, cy + s * 11), (20, cy + s * 16), (6, cy + s * 9), (4, cy + s * 2), (14, cy + s * 6), (34, cy + s * 4)], fill=BRASS, outline=INK)
        d.line((34, cy + s * 9, 18, cy + s * 12), fill=BRASS_L)
    d.polygon([(82, 30), (56, 30), (36, 41), (31, cy), (36, 69), (56, 80), (82, 80)], fill=PLATE, outline=INK)
    d.line([(80, 33), (57, 33), (39, 43)], fill=PLATE_L, width=2)
    d.line([(80, 77), (57, 77), (40, 67)], fill=PLATE_D, width=2)
    d.polygon([(74, 20), (50, 34), (45, cy), (50, 76), (74, 90), (86, 76), (90, cy), (86, 34)], fill=IRON, outline=INK)
    d.polygon([(72, 27), (56, 38), (52, cy), (56, 72), (72, 83), (66, cy)], fill=IRON_L)
    d.line([(74, 22), (87, 35), (90, cy), (87, 75), (74, 88)], fill=INK, width=2)
    d.rectangle((70, 49, 78, 61), fill=GLOW, outline=INK)
    for s in (-1, 1):                                               # the eyes' rims; the game draws the light in them
        d.ellipse((35, cy + s * 18 - 7, 49, cy + s * 18 + 7), fill=BRASS, outline=INK)
        d.ellipse((38, cy + s * 18 - 4, 46, cy + s * 18 + 4), fill=(46, 58, 44), outline=INK)
    return img


def wings():
    """The sail wings folded back over the hull's sides, in the hull's place. 330 x 130."""
    img, d = canvas(330, 130)
    cy = 65
    for s in (-1, 1):
        at = lambda x, y: (x, cy + s * y)
        d.polygon([at(118, 14), at(296, 58), at(324, 38), at(300, 26), at(240, 10)], fill=SAIL, outline=INK)
        d.polygon([at(122, 15), at(292, 55), at(304, 47)], fill=SAIL_L if s < 0 else shade(SAIL, -12))
        for t in (.12, .38, .64, .9):
            x, y = 296 + 28 * t, 58 - 20 * t
            d.line((*at(118, 13), *at(x, y)), fill=SAIL_D, width=1)
        for x, y in ((214, 28), (262, 40), (276, 28)):              # patches
            d.rectangle((x, cy + s * y - 4, x + 12, cy + s * y + 4), fill=(176, 140, 96), outline=SAIL_D)
            d.point([(x + 2, cy + s * y - 5), (x + 9, cy + s * y + 5)], fill=INK)
        d.polygon([at(300, 57), at(306, 47), at(316, 52), at(309, 60)], fill=(0, 0, 0, 0))      # a tear
        d.line((*at(118, 13), *at(296, 58)), fill=tc.WOOD_D, width=3)
        d.line((*at(118, 13), *at(296, 58)), fill=INK, width=1)
    return img


def foot():
    """One foot from above, on the ground."""
    def draw(s):
        s.ellipse((0, 1, 20, 15), fill=BRASS, outline=INK)
        s.ellipse((3, 3, 14, 10), fill=BRASS_L)
        s.ellipse((6, 4, 14, 10), fill=BRASS)
        for a in (20, 90, 160):
            x, y = 10 + 9 * math.cos(math.radians(a)), 8 + 6 * math.sin(math.radians(a))
            s.line((x, y, x + 3 * math.cos(math.radians(a)), y + 3 * math.sin(math.radians(a))), fill=INK, width=2)
    return thing(22, 18, draw)


def knee(broken=False):
    """A knee: a brass drum with the green light the Hammer has to reach. Broken, the light is out."""
    def draw(s):
        s.ellipse((0, 0, 15, 15), fill=BRASS, outline=INK, width=2)
        s.arc((2, 2, 13, 13), 180, 280, fill=BRASS_L)
        if broken:
            s.ellipse((4, 4, 11, 11), fill=(44, 40, 46), outline=INK)
            s.line((3, 4, 8, 8), fill=INK, width=2)
            s.line((8, 8, 6, 13), fill=INK)
        else:
            s.ellipse((4, 4, 11, 11), fill=GLOW, outline=INK)
            s.rectangle((5, 5, 7, 6), fill=(226, 255, 210))
    return thing(16, 16, draw)


# ---------- the big locusts ----------

def big_locust(kind):
    """The three kinds of the concept, 58 x 44, facing right."""
    img, d = canvas(58, 44)
    if kind == "jumper":
        g, light, dark = (112, 150, 52), (162, 190, 84), (70, 96, 40)
        d.line([(24, 26), (10, 6), (6, 40)], fill=INK, width=5)
        d.line([(24, 26), (10, 6), (6, 40)], fill=light, width=2)
        d.polygon([(4, 24), (16, 17), (38, 17), (44, 24), (38, 32), (14, 31)], fill=g, outline=INK)
        for x in (18, 24, 30):
            d.line((x, 25, x - 2, 31), fill=dark)
        d.polygon([(2, 20), (22, 13), (38, 17), (20, 23)], fill=(186, 148, 84), outline=INK)
        d.line((8, 20, 34, 17), fill=(214, 184, 120))
        for x in (28, 36):
            d.line([(x, 31), (x + 3, 36), (x + 1, 41)], fill=INK, width=2)
        d.ellipse((38, 13, 54, 30), fill=g, outline=INK)
        d.arc((40, 15, 51, 27), 190, 270, fill=light, width=2)
        d.rectangle((46, 17, 50, 21), fill=RED, outline=INK)
        d.point((47, 18), fill=(255, 190, 170))
        d.line([(48, 13), (52, 5), (57, 3)], fill=INK)
        d.line([(44, 13), (44, 4), (49, 0)], fill=INK)
        d.line((10, 29, 34, 29), fill=dark)
        d.line((41, 27, 50, 27), fill=dark)
    elif kind.startswith("shell"):
        d.line([(18, 30), (10, 18), (6, 42)], fill=INK, width=5)
        d.line([(18, 30), (10, 18), (6, 42)], fill=(112, 122, 66), width=1)
        for x in (18, 28, 38):
            d.line([(x, 34), (x + 2, 38), (x, 42)], fill=INK, width=3)
        d.ellipse((38, 18, 57, 38), fill=(84, 92, 48), outline=INK)
        d.arc((41, 20, 53, 34), 190, 260, fill=(122, 132, 72), width=2)
        d.pieslice((2, 4, 48, 52), 180, 360, fill=(74, 66, 84), outline=INK, width=2)
        d.arc((7, 8, 42, 46), 195, 275, fill=(134, 124, 146), width=2)
        d.line((25, 5, 25, 27), fill=INK, width=2)
        for x, y in ((14, 14), (36, 14), (25, 6)):
            d.polygon([(x - 4, y + 3), (x, y - 5), (x + 4, y + 3)], fill=BRASS_L, outline=INK)
        d.polygon([(48, 22), (57, 10), (55, 24)], fill=BRASS_L, outline=INK)
        d.rectangle((47, 25, 51, 29), fill=RED, outline=INK)
        d.line((46, 34, 55, 34), fill=INK)
        if kind == "shell_cracked":                                 # the soft green shows through
            for pts in ([(12, 18), (18, 12), (21, 18), (29, 14), (27, 22), (17, 24)], [(32, 20), (40, 18), (42, 26), (34, 27)]):
                d.polygon(pts, fill=(134, 160, 78), outline=INK)
            d.line([(21, 18), (24, 26)], fill=INK)
            d.line([(29, 14), (34, 9)], fill=INK)
    else:
        g = (150, 128, 60)
        for x in (20, 30, 38):
            d.line([(x, 32), (x + 2, 37), (x, 42)], fill=INK, width=2)
        d.ellipse((2, 8, 32, 37), fill=(158, 190, 82), outline=INK)
        d.ellipse((6, 11, 19, 22), fill=(206, 230, 130))
        for x in (13, 21):
            d.arc((x - 6, 8, x + 6, 36), 270, 90, fill=(104, 130, 50), width=2)
        d.ellipse((26, 13, 43, 33), fill=g, outline=INK)
        d.arc((29, 15, 40, 29), 190, 270, fill=(190, 168, 96), width=2)
        d.ellipse((38, 13, 53, 28), fill=g, outline=INK)
        d.rectangle((45, 16, 49, 20), fill=RED, outline=INK)
        d.polygon([(50, 22), (57, 20), (57, 28), (50, 27)], fill=INK)
        d.line([(47, 13), (50, 6), (55, 4)], fill=INK)
        d.polygon([(24, 12), (34, 2), (42, 10), (36, 15)], fill=SAIL, outline=INK)
        d.line((27, 11, 34, 4), fill=SAIL_D)
    return img


# ---------- the crash ----------

def silo_hole():
    """Laid over the silo's east side where the ship's head goes in. 150 x 190."""
    rng = random.Random(6)
    img, d = canvas(150, 190)
    edge = []
    for i in range(22):
        a = i / 22 * math.tau
        r = 1 + rng.uniform(-.16, .12)
        edge.append((78 + 62 * r * math.cos(a), 92 + 78 * r * math.sin(a)))
    d.polygon(edge, fill=(40, 28, 34), outline=INK)
    d.polygon([(78 + (x - 78) * .8 + 6, 92 + (y - 92) * .8 + 8) for x, y in edge], fill=(26, 18, 28))
    for i, (x, y) in enumerate(edge):                               # torn brick round it
        for k in range(3):
            bx, by = x + rng.randint(-9, 9), y + rng.randint(-7, 7)
            c = rng.choice((tc.BRICK, tc.BRICK_D, shade(tc.BRICK, 14)))
            d.rectangle((bx - 5, by - 2, bx + 5, by + 2), fill=c, outline=INK)
    for x0, y0, x1, y1 in ((20, 40, -4 + 6, 18), (124, 30, 146, 12), (22, 140, 4, 168)):
        d.line([(x0, y0), ((x0 + x1) / 2 + 4, (y0 + y1) / 2), (x1, y1)], fill=INK, width=2)
    return img


def grain_heap():
    """What runs out of the hole. 130 x 54."""
    rng = random.Random(9)
    img, d = canvas(130, 54)
    top = [(4, 50), (20, 36), (44, 18), (62, 8), (80, 14), (104, 34), (126, 50)]
    d.polygon(top, fill=(216, 168, 70), outline=INK)
    d.polygon([(22, 40), (46, 21), (62, 11), (66, 24), (48, 40)], fill=(240, 200, 100))
    for _ in range(420):
        x, y = rng.randint(6, 124), rng.randint(8, 50)
        if img.getpixel((x, y))[3]:
            d.point((x, y), fill=rng.choice(((250, 220, 130), (196, 150, 62), (240, 200, 100))))
    for _ in range(16):
        x, y = rng.randint(4, 118), rng.randint(40, 50)
        d.rectangle((x, y - 4, x + rng.randint(5, 9), y), fill=rng.choice((tc.BRICK, tc.BRICK_D)), outline=INK)
    return img


def small_art():
    """Pictures the game puts down itself: file name -> image."""
    out = {"ship_hull": hull(), "ship_wings": wings(), "ship_foot": foot(), "ship_knee": knee(), "ship_knee_broken": knee(True), "silo_hole": silo_hole(), "grain_heap": grain_heap()}
    for kind in ("jumper", "shell", "shell_cracked", "spitter"):
        out["locust_" + kind] = big_locust(kind)
    return out


if __name__ == "__main__":                                          # a look at everything: /tmp/touch_quay.png
    ground, open_ground, things = quay()
    for foot_y, x, s in sorted(things, key=lambda t: t[0]):
        ground.alpha_composite(s, (max(0, x), foot_y - s.height))
    view = Image.new("RGBA", (W, H + 420), (90, 84, 100, 255))
    view.alpha_composite(ground)
    x, y, row = 8, H + 8, 0
    for name, s in small_art().items():
        if x + s.width > W - 8:
            x, y, row = 8, y + row + 8, 0
        view.alpha_composite(s, (x, y))
        x, row = x + s.width + 12, max(row, s.height)
    p = POINTS["ship_1"]
    view.alpha_composite(wings(), (p[0] - 165, p[1] - 65))
    view.alpha_composite(hull(), (p[0] - 165, p[1] - 55))
    view.convert("RGB").save("/tmp/touch_quay.png")
