#!/usr/bin/python3
"""Concept sheet: the rooms inside Sevina's flagship, top-down at game size (1 px = 1 game px),
in the style of the area art (assets/art/kalafat/area_*.png): a wall band along the top, floors
of navy steel plates with rivets, gold-framed doors and props.

The Republic's colours run through the ship: navy plating, gold trim, white for markings.
The layout and the story steps are on art/concepts/flagship_interior_concept.png (approved
flow, 2026-12-20). The fight rooms are arena-sized, as on the Kizaru ship (about 500 x 280).

Rooms: the hangar (step 2, both hooks), the crew quarters (3), the gun gallery (4), the
armoury (5), the server halls and the Brain (6), and the bridge (7-8).

Writes art/concepts/flagship_rooms_concept.png. Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import random

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/flagship_rooms_concept.png"

OUTLINE = (28, 23, 48)
WALL = (36, 40, 70)
WALL_L = (52, 58, 96)
PLATE = (60, 68, 108)
PLATE_D = (52, 60, 98)
SEAM = (40, 46, 80)
RIVET = (96, 106, 150)
GOLD = (246, 200, 64)
GOLD_D = (178, 128, 34)
WHITE = (236, 232, 222)
STEEL = (170, 178, 196)
STEEL_D = (112, 120, 140)
IRON = (70, 74, 86)
RED = (190, 60, 48)
RED_D = (130, 40, 34)
CYAN = (110, 220, 240)
CYAN_D = (40, 120, 150)
GREEN = (120, 220, 120)
WOOD = (120, 78, 46)
WOOD_D = (86, 56, 34)
CLOTH = (196, 200, 214)
SPACE = (16, 18, 30)
BG = (36, 40, 54)
TEXT = (236, 232, 222)
TEXT_D = (160, 164, 180)


def font(size):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


class Room:
    def __init__(self, w, h, wall=18):
        self.img = Image.new("RGB", (w, h), OUTLINE)
        self.d = ImageDraw.Draw(self.img)
        self.w, self.h, self.wall = w, h, wall
        d = self.d
        # Floor: 16 px steel plates, alternate shades, seams and corner rivets.
        for y in range(wall, h - 4, 16):
            for x in range(4, w - 4, 16):
                c = PLATE if (x // 16 + y // 16) % 2 == 0 else PLATE_D
                d.rectangle((x, y, x + 15, y + 15), fill=c)
                d.line((x, y + 15, x + 15, y + 15), fill=SEAM)
                d.line((x + 15, y, x + 15, y + 15), fill=SEAM)
                d.point((x + 2, y + 2), fill=RIVET)
                d.point((x + 13, y + 2), fill=RIVET)
        # The wall band along the top, with a gold stripe and panel seams.
        d.rectangle((0, 0, w - 1, wall), fill=WALL)
        d.rectangle((0, wall - 4, w - 1, wall - 3), fill=GOLD_D)
        for x in range(10, w, 40):
            d.line((x, 2, x, wall - 6), fill=WALL_L)
        d.rectangle((0, 0, w - 1, h - 1), outline=OUTLINE, width=4)

    def box(self, x0, y0, x1, y1, fill, outline=OUTLINE):
        self.d.rectangle((x0, y0, x1, y1), fill=fill, outline=outline)

    def door(self, x, side="bottom", w=28):
        d = self.d
        if side == "bottom":
            d.rectangle((x, self.h - 6, x + w, self.h - 1), fill=GOLD_D, outline=OUTLINE)
            d.rectangle((x + 3, self.h - 5, x + w - 3, self.h - 2), fill=IRON)
        elif side == "top":
            d.rectangle((x, 2, x + w, self.wall), fill=GOLD_D, outline=OUTLINE)
            d.rectangle((x + 3, 4, x + w - 3, self.wall - 2), fill=IRON)
        elif side == "left":
            d.rectangle((0, x, 6, x + w), fill=GOLD_D, outline=OUTLINE)
        elif side == "right":
            d.rectangle((self.w - 7, x, self.w - 1, x + w), fill=GOLD_D, outline=OUTLINE)

    def stairs(self, x, y, w=30, h=24, label_up=True):
        for i in range(0, h, 4):
            self.box(x, y + i, x + w, y + i + 3, STEEL_D if i % 8 else STEEL, None)
        self.d.rectangle((x, y, x + w, y + h), outline=GOLD)

    def crate(self, x, y, s=14):
        self.box(x, y, x + s, y + s, WOOD)
        self.d.line((x + 2, y + 2, x + s - 2, y + s - 2), fill=WOOD_D)
        self.d.line((x + s - 2, y + 2, x + 2, y + s - 2), fill=WOOD_D)

    def rack(self, x, y, w, kind="spear"):
        self.box(x, y, x + w, y + 8, WOOD_D)
        for i in range(x + 3, x + w - 1, 5):
            if kind == "spear":
                self.d.line((i, y - 10, i, y + 6), fill=STEEL)
                self.d.point((i, y - 11), fill=WHITE)
            elif kind == "shield":
                self.d.ellipse((i - 2, y - 6, i + 3, y + 1), fill=GOLD if (i // 5) % 2 else WALL_L, outline=OUTLINE)

    def turret(self, x, y, r=14, aim=(1, 0)):
        d = self.d
        d.ellipse((x - r, y - r, x + r, y + r), fill=IRON, outline=OUTLINE, width=2)
        d.ellipse((x - r + 5, y - r + 5, x + r - 5, y + r - 5), fill=STEEL_D, outline=GOLD_D)
        ax, ay = aim
        d.line((x, y, x + ax * (r + 16), y + ay * (r + 16)), fill=OUTLINE, width=6)
        d.line((x, y, x + ax * (r + 15), y + ay * (r + 15)), fill=STEEL, width=3)

    def shells(self, x, y, n=5):
        self.box(x, y, x + n * 6 + 2, y + 10, WOOD_D)
        for i in range(n):
            self.d.ellipse((x + 2 + i * 6, y + 2, x + 6 + i * 6, y + 8), fill=GOLD, outline=OUTLINE)

    def server(self, x, y, w=20, h=34, seed=0):
        self.box(x, y, x + w, y + h, (26, 28, 44))
        rnd = random.Random(seed)
        for yy in range(y + 3, y + h - 2, 4):
            self.d.line((x + 2, yy, x + w - 2, yy), fill=(46, 50, 74))
            for xx in range(x + 3, x + w - 2, 4):
                if rnd.random() < 0.35:
                    self.d.point((xx, yy + 1), fill=rnd.choice((CYAN, GREEN, GOLD)))

    def bunk(self, x, y):
        self.box(x, y, x + 20, y + 34, IRON)
        self.box(x + 2, y + 2, x + 18, y + 32, CLOTH, None)
        self.box(x + 2, y + 2, x + 18, y + 8, WHITE, None)
        self.box(x + 2, y + 18, x + 18, y + 32, (70, 82, 132), None)

    def locker(self, x, y):
        self.box(x, y, x + 12, y + 16, STEEL_D)
        self.d.line((x + 6, y + 2, x + 6, y + 14), fill=OUTLINE)
        self.d.point((x + 4, y + 8), fill=GOLD)
        self.d.point((x + 8, y + 8), fill=GOLD)

    def console(self, x, y, w=40):
        self.box(x, y, x + w, y + 12, (26, 28, 44))
        for i in range(x + 3, x + w - 3, 6):
            self.d.rectangle((i, y + 3, i + 3, y + 5), fill=CYAN)
            self.d.point((i + 1, y + 8), fill=GOLD)

    def hook_breach(self, x, y, colour):
        """A hook's hole bitten through the deck, the chain running off it."""
        d = self.d
        pts = [(x - 18, y), (x - 10, y - 12), (x, y - 16), (x + 12, y - 10), (x + 18, y + 2),
               (x + 10, y + 14), (x - 6, y + 16), (x - 16, y + 10)]
        d.polygon(pts, fill=SPACE, outline=RED_D)
        for i in range(-20, 21, 7):
            d.point((x + i, y + 20 - abs(i) // 3), fill=STEEL_D)     # torn plate
        d.line((x, y, x, y - 30), fill=colour, width=3)
        for yy in range(y - 30, y, 6):
            d.ellipse((x - 3, yy, x + 3, yy + 5), outline=colour)
        d.polygon([(x - 7, y - 30), (x + 7, y - 30), (x, y - 40)], fill=colour, outline=OUTLINE)


# --- the rooms --------------------------------------------------------------------------------
def hangar():
    r = Room(560, 300)
    d = r.d
    # Landing pads with gold rings.
    for cx in (150, 420):
        d.ellipse((cx - 70, 110, cx + 70, 250), outline=GOLD, width=3)
        d.ellipse((cx - 50, 130, cx + 50, 230), outline=GOLD_D)
    # A parked Republic fighter on the right pad.
    d.polygon([(420, 140), (450, 210), (420, 196), (390, 210)], fill=(70, 82, 132), outline=OUTLINE)
    d.polygon([(420, 150), (428, 184), (412, 184)], fill=CYAN_D)
    # Hook breaches: the Lasta's (gold) and the Breecian escort's (red).
    r.hook_breach(150, 180, GOLD)
    r.hook_breach(300, 250, RED)
    # Crates and fuel drums along the walls.
    for x in (20, 36, 52, 500, 516):
        r.crate(x, 26)
    for x in (24, 40):
        r.crate(x, 266)
    for x in (480, 500, 520):
        d.ellipse((x, 262, x + 14, 276), fill=RED, outline=OUTLINE)
    # Hazard stripes on the bay door in the top wall.
    for x in range(200, 360, 10):
        d.polygon([(x, 2), (x + 5, 2), (x + 1, 14), (x - 4, 14)], fill=GOLD)
    r.door(530, "right", 30)       # to the crew quarters
    r.stairs(260, 24, 30, 26)      # L1, up to the gun gallery
    return r.img


def crew_quarters():
    r = Room(300, 220)
    for i, x in enumerate(range(16, 160, 28)):
        r.bunk(x, 26)
    for x in range(180, 280, 16):
        r.locker(x, 26)
    r.box(70, 120, 230, 150, WOOD)               # mess table
    for x in range(78, 226, 18):
        r.box(x, 112, x + 10, 118, WOOD_D)
        r.box(x, 152, x + 10, 158, WOOD_D)
        r.d.ellipse((x + 2, 126, x + 8, 132), fill=WHITE, outline=OUTLINE)   # mugs and plates
    r.door(100, "left", 30)
    r.door(100, "right", 30)
    return r.img


def gun_gallery():
    r = Room(640, 220)
    d = r.d
    for i, x in enumerate(range(80, 620, 140)):
        d.rectangle((x - 50, 150, x + 50, 162), fill=RED_D)                 # firing lane
        for xx in range(x - 48, x + 48, 8):
            d.line((xx, 151, xx + 4, 161), fill=RED)
        r.turret(x, 90, 16, (0, -1))
        r.shells(x - 50, 180)
        r.shells(x + 18, 180)
    for x in range(30, 620, 60):                                           # gun ports in the wall
        d.rectangle((x, 4, x + 18, 12), fill=SPACE, outline=GOLD_D)
    r.stairs(20, 180, 30, 26)      # L1 from the hangar
    r.stairs(590, 180, 30, 26)     # L3 up to the server halls
    return r.img


def armoury():
    r = Room(300, 220)
    r.rack(14, 40, 90, "spear")
    r.rack(120, 40, 70, "shield")
    r.rack(206, 40, 80, "spear")
    r.box(110, 110, 190, 140, IRON)          # whetstone bench
    r.d.ellipse((140, 114, 160, 134), fill=STEEL_D, outline=OUTLINE)
    for x in (20, 36):
        r.crate(x, 186)
    r.box(250, 160, 290, 210, (26, 28, 44))  # the lift, gold-framed
    r.d.rectangle((250, 160, 290, 210), outline=GOLD, width=2)
    r.d.line((270, 162, 270, 208), fill=GOLD_D)
    r.door(100, "left", 30)
    return r.img


def server_halls():
    r = Room(420, 220)
    for row, y in enumerate((40, 110, 170)):
        for i, x in enumerate(range(20, 380, 26)):
            if row == 1 and 150 < x < 250:
                continue                      # an aisle through the middle row
            r.server(x, y, 20, 34 if row < 2 else 30, seed=row * 50 + i)
    for y in (88, 158):                       # cable trunks on the floor
        r.d.line((10, y, 410, y), fill=OUTLINE, width=4)
        r.d.line((10, y, 410, y), fill=CYAN_D, width=2)
    r.stairs(20, 186, 30, 26)                 # L3 from the gun gallery
    r.door(90, "right", 30)                   # into the Brain
    return r.img


BRASS = (206, 160, 72)
BRASS_L = (240, 206, 120)
BRASS_D = (140, 100, 40)
COPPER = (184, 104, 60)
COPPER_D = (120, 64, 38)
AMBER = (255, 190, 80)
AMBER_L = (255, 236, 170)


def gear(d, cx, cy, r, teeth, fill=BRASS, spokes=5, phase=0.0):
    """A brass gear: teeth round the rim, a rim ring, spokes and a hub."""
    import math
    for i in range(teeth):
        a = phase + i * 2 * math.pi / teeth
        w = math.pi / teeth * 0.55
        pts = []
        for ang, rad in ((a - w, r - 2), (a - w * 0.7, r + 9), (a + w * 0.7, r + 9), (a + w, r - 2)):
            pts.append((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad))
        d.polygon(pts, fill=fill, outline=OUTLINE)
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=fill, outline=OUTLINE, width=2)
    d.ellipse((cx - r + 7, cy - r + 7, cx + r - 7, cy + r - 7), fill=BRASS_D, outline=OUTLINE)
    for i in range(spokes):
        a = phase + i * 2 * math.pi / spokes
        d.line((cx, cy, cx + math.cos(a) * (r - 8), cy + math.sin(a) * (r - 8)), fill=fill, width=max(4, r // 8))
    d.arc((cx - r + 3, cy - r + 3, cx + r - 3, cy + r - 3), 200, 290, fill=BRASS_L, width=2)
    h = max(6, r // 5)
    d.ellipse((cx - h, cy - h, cx + h, cy + h), fill=BRASS_L, outline=OUTLINE, width=2)
    d.ellipse((cx - h // 3, cy - h // 3, cx + h // 3, cy + h // 3), fill=OUTLINE)


def piston(d, x, y0, y1, w=18):
    """An upright piston from the machine to the floor: housing, shiny rod, foot plate."""
    mid = y0 + (y1 - y0) * 3 // 5
    d.rectangle((x - w // 2, y0, x + w // 2, mid), fill=IRON, outline=OUTLINE, width=2)
    for yy in range(y0 + 6, mid - 2, 8):
        d.line((x - w // 2 + 2, yy, x + w // 2 - 2, yy), fill=STEEL_D)
    d.rectangle((x - 4, mid, x + 4, y1 - 6), fill=STEEL, outline=OUTLINE)
    d.line((x - 2, mid + 2, x - 2, y1 - 8), fill=WHITE)
    d.rectangle((x - w // 2 - 4, y1 - 6, x + w // 2 + 4, y1), fill=BRASS_D, outline=OUTLINE, width=2)
    for xx in (x - w // 2 - 1, x + w // 2 + 1):
        d.point((xx, y1 - 3), fill=BRASS_L)


def cable(d, pts, colour, width=6):
    d.line(pts, fill=OUTLINE, width=width + 4, joint="curve")
    d.line(pts, fill=colour, width=width, joint="curve")
    for x, y in pts[1:-1:2]:                  # clamps along the bundle
        d.rectangle((x - 4, y - 4, x + 4, y + 4), fill=BRASS, outline=OUTLINE)


def lamp(d, x, y, colour=AMBER, core=AMBER_L):
    d.ellipse((x - 5, y - 5, x + 5, y + 5), fill=OUTLINE)
    d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=colour)
    d.ellipse((x - 2, y - 3, x + 1, y), fill=core)


def gauge(d, x, y, r=9, needle=35):
    import math
    d.ellipse((x - r - 2, y - r - 2, x + r + 2, y + r + 2), fill=BRASS, outline=OUTLINE, width=2)
    d.ellipse((x - r, y - r, x + r, y + r), fill=WHITE)
    a = math.radians(needle - 90)
    d.line((x, y, x + math.cos(a) * (r - 2), y + math.sin(a) * (r - 2)), fill=RED, width=2)
    d.point((x, y), fill=OUTLINE)


# --- Skoljka-style building blocks: stepped rooms, ledge walls, grating and panel floors ----
LEDGE = (150, 158, 184)       # the wall's light top face
LEDGE_D = (96, 104, 136)
HULL_OUT = (22, 24, 40)       # outside the rooms: the ship's dark innards
GRATE = (58, 64, 96)
GRATE_D = (40, 44, 70)
PANEL = (70, 78, 116)
PANEL_D = (56, 62, 96)


def stepped(rects):
    """The set of pixels covered by a union of rectangles (x0, y0, x1, y1)."""
    cells = set()
    for x0, y0, x1, y1 in rects:
        for y in range(y0, y1):
            for x in range(x0, x1):
                cells.add((x, y))
    return cells


def sk_room(w, h, rects):
    """A Skoljka-style room: the shape is a union of rects, its floor plain panels, and a
    ledge wall round it (thick on top edges, thin on the sides) with a gold stripe and
    portholes. Returns (img, draw, cells)."""
    img = Image.new("RGB", (w, h), HULL_OUT)
    d = ImageDraw.Draw(img)
    rnd = random.Random(w * 31 + h)
    for y in range(0, h, 8):                       # mottled dark innards
        for x in range(0, w, 8):
            if rnd.random() < 0.25:
                d.rectangle((x, y, x + 7, y + 7), fill=(28, 30, 50))
    cells = stepped(rects)
    px = img.load()
    for x, y in cells:
        px[x, y] = PANEL if ((x // 16) + (y // 16)) % 2 == 0 else PANEL_D
        if x % 16 == 0 or y % 16 == 0:
            px[x, y] = SEAM
    # Ledge walls: a floor pixel with outside above it starts a top wall 10 px tall; the
    # sides and the bottom get a 4 px rim.
    for x, y in list(cells):
        if (x, y - 1) not in cells:
            for k in range(10):
                if (x, y + k) in cells:
                    c = OUTLINE if k == 0 else LEDGE if k < 4 else LEDGE_D if k < 7 else GOLD if k == 7 else WALL
                    px[x, y + k] = c
        for dx, dy in ((-1, 0), (1, 0), (0, 1)):
            if (x + dx, y + dy) not in cells:
                for k in range(4):
                    X, Y = x - dx * k, y - dy * k
                    if (X, Y) in cells:
                        px[X, Y] = OUTLINE if k == 0 else LEDGE_D if k < 3 else GOLD
    return img, d, cells


def grating(d, x0, y0, x1, y1):
    d.rectangle((x0, y0, x1, y1), fill=GRATE_D)
    for x in range(x0 + 1, x1, 3):
        d.line((x, y0 + 1, x, y1 - 1), fill=GRATE)
    d.rectangle((x0, y0, x1, y1), outline=OUTLINE)


def portholes(d, x0, x1, y, every=34):
    for x in range(x0, x1, every):
        d.ellipse((x - 3, y - 3, x + 3, y + 3), fill=CYAN_D, outline=OUTLINE)
        d.point((x - 1, y - 1), fill=WHITE)


def gauge_board(d, x, y):
    d.rectangle((x, y, x + 22, y + 22), fill=STEEL_D, outline=OUTLINE)
    for gx, gy in ((x + 6, y + 6), (x + 16, y + 6), (x + 6, y + 16), (x + 16, y + 16)):
        d.ellipse((gx - 4, gy - 4, gx + 4, gy + 4), fill=WHITE, outline=OUTLINE)
        d.line((gx, gy, gx + 2, gy - 3), fill=RED)


def lamp_post(d, x, y):
    d.line((x, y - 18, x, y), fill=OUTLINE, width=2)
    d.rectangle((x - 3, y - 22, x + 3, y - 17), fill=CYAN, outline=OUTLINE)
    d.rectangle((x - 3, y, x + 3, y + 2), fill=IRON)


def barrels(d, x, y):
    for i, c in enumerate((RED, (60, 80, 150))):
        d.rounded_rectangle((x + i * 12, y, x + i * 12 + 11, y + 14), 3, fill=c, outline=OUTLINE)
        d.line((x + i * 12 + 1, y + 5, x + i * 12 + 10, y + 5), fill=OUTLINE)
    d.rounded_rectangle((x + 6, y - 9, x + 17, y + 3), 3, fill=STEEL_D, outline=OUTLINE)


def valve_pipe(d, x0, x1, y):
    d.line((x0, y, x1, y), fill=OUTLINE, width=6)
    d.line((x0, y, x1, y), fill=STEEL, width=3)
    for x in (x0 + (x1 - x0) // 3, x0 + 2 * (x1 - x0) // 3):
        d.rectangle((x - 3, y - 5, x + 3, y + 5), fill=RED, outline=OUTLINE)


def lockers(d, x, y, n=3):
    for i in range(n):
        d.rectangle((x + i * 9, y, x + i * 9 + 8, y + 18), fill=STEEL, outline=OUTLINE)
        d.line((x + i * 9 + 2, y + 4, x + i * 9 + 6, y + 4), fill=STEEL_D)
        d.point((x + i * 9 + 6, y + 10), fill=GOLD)


def hazard(d, x0, y0, x1, y1):
    d.rectangle((x0, y0, x1, y1), fill=GOLD, outline=OUTLINE)
    for x in range(x0 - (y1 - y0), x1, 6):
        d.line((x, y1, x + (y1 - y0), y0), fill=OUTLINE, width=2)
    d.rectangle((x0, y0, x1, y1), outline=OUTLINE)


def glow_layer(size, lights):
    """Soft light: each (x, y, radius, colour, strength) drawn as stacked discs, blurred."""
    from PIL import ImageFilter
    layer = Image.new("RGB", size, (0, 0, 0))
    ld = ImageDraw.Draw(layer)
    for x, y, rad, col, k in lights:
        for i in range(4, 0, -1):
            r = rad * i / 4
            c = tuple(int(v * k * (5 - i) / 10) for v in col)
            ld.ellipse((x - r, y - r, x + r, y + r), fill=tuple(max(a, b) for a, b in zip(c, (0, 0, 0))))
    return layer.filter(ImageFilter.GaussianBlur(6))


def screen_add(base, light):
    from PIL import ImageChops
    return ImageChops.add(base, light)


def catenary(d, x0, x1, y, sag, colour, width=3):
    pts = []
    for i in range(21):
        t = i / 20
        x = x0 + (x1 - x0) * t
        pts.append((x, y + sag * 4 * t * (1 - t)))
    d.line(pts, fill=OUTLINE, width=width + 2)
    d.line(pts, fill=colour, width=width)
    d.line([(x, yy - 1) for x, yy in pts[3:-3]], fill=tuple(min(255, c + 40) for c in colour), width=1)


def crt(d, x, y, w, h, colour, seed):
    rnd = random.Random(seed)
    d.rectangle((x - 3, y - 3, x + w + 3, y + h + 5), fill=(48, 46, 52), outline=OUTLINE)
    d.rectangle((x, y, x + w, y + h), fill=(10, 30, 24) if colour == GREEN else (8, 26, 34))
    for yy in range(y + 3, y + h - 2, 3):
        n = rnd.randint(w // 4, w - 4)
        d.line((x + 2, yy, x + 2 + n, yy), fill=colour)
    d.point((x + w + 1, y + h + 2), fill=RED)


def dial(d, x, y, r, seed=0):
    d.ellipse((x - r - 3, y - r - 3, x + r + 3, y + r + 3), fill=BRASS_D, outline=OUTLINE, width=2)
    d.ellipse((x - r, y - r, x + r, y + r), fill=AMBER, outline=COPPER_D)
    d.ellipse((x - r + 3, y - r + 3, x + r - 3, y + r - 3), outline=AMBER_L)
    import math
    for i in range(8):
        a = i * math.pi / 4
        d.point((x + math.cos(a) * (r - 2), y + math.sin(a) * (r - 2)), fill=COPPER_D)
    a = math.radians(seed * 47 % 360)
    d.line((x, y, x + math.cos(a) * (r - 3), y + math.sin(a) * (r - 3)), fill=OUTLINE, width=2)
    d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=OUTLINE)


def pipe_v(d, x, y0, y1, w, col):
    d.rectangle((x, y0, x + w, y1), fill=col, outline=OUTLINE)
    d.line((x + 1, y0, x + 1, y1), fill=tuple(min(255, c + 50) for c in col))
    for y in range(y0 + 10, y1 - 4, 22):
        d.rectangle((x - 2, y, x + w + 2, y + 3), fill=BRASS_D, outline=OUTLINE)


def pipe_h(d, x0, x1, y, w, col):
    d.rectangle((x0, y, x1, y + w), fill=col, outline=OUTLINE)
    d.line((x0, y + 1, x1, y + 1), fill=tuple(min(255, c + 50) for c in col))
    for x in range(x0 + 12, x1 - 4, 30):
        d.rectangle((x, y - 2, x + 3, y + w + 2), fill=BRASS_D, outline=OUTLINE)


REDSTONE = (230, 40, 30)
REDSTONE_D = (120, 20, 18)
STONE = (40, 38, 46)
STONE_L = (52, 50, 58)


def redstone_logic(d, rnd, W, H):
    """The pit floor: Minecraft-style logic, seen from above: a grid of dark blocks with red
    wire buses, torches, repeaters and lamp blocks, laid out in modules."""
    for y in range(0, H, 8):
        for x in range(0, W, 8):
            d.rectangle((x, y, x + 7, y + 7), fill=STONE if rnd.random() < 0.7 else STONE_L)
            d.point((x, y), fill=(30, 28, 36))
    for y in range(4, H, 24):                                     # horizontal buses
        x = rnd.randint(-40, 0)
        while x < W:
            run = rnd.randint(24, 90)
            d.line((x, y, x + run, y), fill=REDSTONE if rnd.random() < 0.6 else REDSTONE_D, width=2)
            if rnd.random() < 0.5:                                # a repeater on the line
                d.rectangle((x + run // 2 - 3, y - 3, x + run // 2 + 3, y + 3), fill=(150, 150, 156), outline=OUTLINE)
                d.point((x + run // 2 - 1, y), fill=REDSTONE)
                d.point((x + run // 2 + 2, y), fill=REDSTONE)
            x += run + rnd.randint(8, 30)
    for x in range(12, W, 40):                                    # vertical buses
        y = rnd.randint(-30, 20)
        while y < H:
            run = rnd.randint(30, 100)
            d.line((x, y, x, y + run), fill=REDSTONE_D if rnd.random() < 0.5 else REDSTONE, width=2)
            y += run + rnd.randint(10, 40)
    for _ in range(70):                                           # torches and lamp blocks
        x, y = rnd.randrange(0, W, 8), rnd.randrange(0, H, 8)
        if rnd.random() < 0.6:
            d.rectangle((x + 2, y + 2, x + 5, y + 5), fill=REDSTONE, outline=REDSTONE_D)
        else:
            d.rectangle((x, y, x + 7, y + 7), fill=(200, 150, 60), outline=OUTLINE)
            d.rectangle((x + 2, y + 2, x + 5, y + 5), fill=AMBER_L)


def piston_head(d, x, y, s, extended):
    """A piston seen from above: a wooden face on a stone body; an extended one is bigger
    and paler (it rises toward the platform)."""
    if extended:
        s += 4
    d.rectangle((x, y, x + s, y + s), fill=(96, 92, 100), outline=OUTLINE)
    d.rectangle((x + 2, y + 2, x + s - 2, y + s - 2), fill=(176, 140, 90) if extended else (140, 108, 70))
    d.line((x + 2, y + s // 2, x + s - 2, y + s // 2), fill=(110, 84, 54))
    d.point((x + 3, y + 3), fill=(210, 180, 130))


def brain():
    """The Brain from its platform: the squad fights on a catwalk deck over a pit the machine
    fills, and sees only its top: a tangle of cables, gears and pistons over Minecraft-style
    redstone logic, running off every edge of the room. Steam from below comes up through the
    platform's grates (the Brain's hazards); Miško's console stands at the platform's edge."""
    W, H = 560, 330
    img = Image.new("RGB", (W, H), STONE)
    d = ImageDraw.Draw(img)
    rnd = random.Random(7)
    redstone_logic(d, rnd, W, H)
    lights = []
    # Big gears turning flat in the machine, cut by the edges.
    for cx, cy, r, n, col in ((40, 40, 70, 20, BRASS), (520, 300, 80, 22, COPPER), (500, 30, 50, 16, BRASS),
                              (60, 300, 46, 14, COPPER), (300, 330, 54, 16, BRASS), (300, -10, 40, 12, COPPER)):
        gear(d, cx, cy, r, n, col, 5, cx * 0.02)
    # Banks of pistons, some up, some down: the machine thinking.
    for bx, by, cols, rows in ((150, 6, 8, 2), (20, 130, 3, 5), (480, 110, 3, 5), (170, 290, 6, 2), (380, 4, 4, 2), (230, 260, 4, 3), (452, 250, 5, 3), (0, 60, 3, 2)):
        for j in range(rows):
            for i in range(cols):
                piston_head(d, bx + i * 14, by + j * 14, 10, rnd.random() < 0.35)
    # Cable spaghetti over all of it.
    cols = [(30, 30, 38), RED_D, CYAN_D, (52, 44, 40), COPPER_D, (40, 70, 40), (110, 96, 30)]
    for _ in range(48):
        x0, y0 = rnd.randint(-40, W + 40), rnd.choice((rnd.randint(-30, 0), rnd.randint(H, H + 30), rnd.randint(0, H)))
        pts = [(x0, y0)]
        for _ in range(rnd.randint(3, 6)):
            x0 += rnd.randint(-90, 90)
            y0 += rnd.randint(-60, 60)
            pts.append((x0, y0))
        w = rnd.choice((3, 4, 5, 7))
        c = rnd.choice(cols)
        d.line(pts, fill=OUTLINE, width=w + 3, joint="curve")
        d.line(pts, fill=c, width=w, joint="curve")
        if w >= 5:
            for x, y in pts[1:-1]:
                d.rectangle((x - 3, y - 3, x + 3, y + 3), fill=BRASS, outline=OUTLINE)
    # Lamps glowing in the tangle.
    for _ in range(26):
        x, y = rnd.randint(0, W), rnd.randint(0, H)
        c = rnd.choice((AMBER, AMBER, CYAN, REDSTONE))
        lamp(d, x, y, c, AMBER_L if c == AMBER else WHITE)
        lights.append((x, y, 14, c, 0.5))
    # Depth: the pit is far below the platform, so it is darker.
    px = img.load()
    for y in range(H):
        for x in range(W):
            r, g, b = px[x, y]
            px[x, y] = (int(r * 0.55), int(g * 0.52), int(b * 0.6))
    d = ImageDraw.Draw(img)
    for _ in range(12):                                           # steam drifting up
        x, y, s = rnd.randint(0, W), rnd.randint(0, H), rnd.randint(10, 24)
        d.ellipse((x - s, y - s // 2, x + s, y + s // 2), fill=(70, 74, 88))
    # The platform: a steel deck with chamfered corners, catwalks to the doors, a shadow.
    deck = [(130, 70), (430, 70), (450, 90), (450, 230), (430, 250), (130, 250), (110, 230), (110, 90)]
    d.polygon([(x + 8, y + 10) for x, y in deck], fill=(10, 10, 16))                  # shadow
    d.rectangle((0 + 6, 150 + 10, 110 + 6, 182 + 10), fill=(10, 10, 16))
    d.rectangle((450 + 6, 196 + 10, 560, 228 + 10), fill=(10, 10, 16))
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(deck, fill=255)
    plates = Image.new("RGB", (W, H), PLATE)
    pd = ImageDraw.Draw(plates)
    for y in range(70, 252, 16):
        for x in range(110, 452, 16):
            pd.rectangle((x, y, x + 15, y + 15), fill=PLATE if (x // 16 + y // 16) % 2 else PLATE_D, outline=SEAM)
            pd.point((x + 2, y + 2), fill=RIVET)
    img.paste(plates, (0, 0), mask)
    d = ImageDraw.Draw(img)
    d.polygon(deck, outline=OUTLINE)
    grating(d, 0, 150, 110, 182)                                  # catwalk to the server halls
    grating(d, 450, 196, 560, 228)                                # catwalk to the bridge stairs
    # Gold railings round the deck and along the catwalks, with posts.
    rail = deck + [deck[0]]
    d.line(rail, fill=GOLD, width=2)
    for x, y in deck:
        d.rectangle((x - 2, y - 2, x + 2, y + 2), fill=GOLD_D, outline=OUTLINE)
    for y in (150, 182):
        d.line((0, y, 110, y), fill=GOLD, width=2)
    for y in (196, 228):
        d.line((450, y, 560, y), fill=GOLD, width=2)
    for x in range(0, 110, 22):
        for y in (150, 182):
            d.rectangle((x - 1, y - 1, x + 1, y + 1), fill=GOLD_D)
    # Grates in the deck where the Brain's steam comes up (its hazards).
    for x, y in ((170, 110), (390, 110), (170, 210), (390, 210)):
        grating(d, x - 14, y - 9, x + 14, y + 9)
        d.ellipse((x - 10, y - 6, x + 10, y + 6), outline=RED, width=2)
        lights.append((x, y, 18, RED, 0.35))
    # Miško's console at the deck's edge, looking down into the machine.
    d.rectangle((256, 222, 304, 246), fill=BRASS_D, outline=OUTLINE)
    d.rectangle((260, 226, 300, 236), fill=(10, 30, 24), outline=OUTLINE)
    for x in range(263, 298, 6):
        d.rectangle((x, 229, x + 3, 231), fill=GREEN)
    d.ellipse((273, 206, 287, 220), fill=(70, 82, 132), outline=OUTLINE)
    hazard(d, 256, 246, 304, 249)
    lights.append((280, 232, 26, GREEN, 0.5))
    # Lamp posts on the deck, a gauge board and lockers by the catwalks.
    for x, y in ((136, 96), (424, 96)):
        lamp_post(d, x, y)
        lights.append((x, y - 18, 40, CYAN, 0.45))
    gauge_board(d, 120, 150)
    lockers(d, 400, 150, 3)
    d.rectangle((0, 152, 6, 180), fill=GOLD_D, outline=OUTLINE)    # the door to the server halls
    d.rectangle((552, 198, 559, 226), fill=GOLD_D, outline=OUTLINE)  # the stairs up to the bridge
    return screen_add(img, glow_layer((W, H), lights))


def bridge():
    r = Room(480, 260, wall=40)
    d = r.d
    d.rectangle((40, 6, 440, 34), fill=SPACE, outline=GOLD, width=2)       # the great window
    rnd = random.Random(7)
    for _ in range(60):
        d.point((rnd.randint(44, 436), rnd.randint(8, 32)), fill=WHITE)
    for x in range(80, 440, 80):
        d.line((x, 6, x, 34), fill=GOLD_D, width=2)
    r.console(60, 56, 120)                     # helm consoles under the window
    r.console(300, 56, 120)
    d.ellipse((222, 58, 258, 94), fill=WOOD, outline=GOLD, width=2)       # the wheel
    d.ellipse((234, 70, 246, 82), fill=GOLD, outline=OUTLINE)
    d.ellipse((190, 130, 290, 200), fill=(26, 28, 44), outline=GOLD, width=2)  # map table
    d.ellipse((215, 145, 265, 185), outline=CYAN)
    d.line((240, 140, 240, 190), fill=CYAN_D)
    r.box(226, 216, 254, 240, (70, 82, 132))   # Sevina's chair
    r.box(222, 238, 258, 246, GOLD)
    d.ellipse((420, 190, 460, 230), fill=GOLD, outline=OUTLINE, width=2)   # escape pod hatch
    d.ellipse((428, 198, 452, 222), fill=IRON, outline=GOLD_D)
    r.stairs(20, 220, 30, 26)                  # L4 from the Brain
    return r.img


ROOMS = [
    (hangar, "HANGAR  (2: three waves, both hooks)"),
    (brain, "THE BRAIN  (6: the platform over the machine)"),
    (bridge, "BRIDGE  (7-8: Sevina, escape pod)"),
    (gun_gallery, "GUN GALLERY  (4: turret lanes)"),
    (armoury, "ARMOURY  (5)"),
    (crew_quarters, "CREW QUARTERS  (3)"),
    (server_halls, "SERVER HALLS"),
]


def main():
    gap = 24
    rows = [ROOMS[:3], ROOMS[3:]]
    built = [[(f(), t) for f, t in row] for row in rows]
    width = max(sum(im.width for im, _ in row) + gap * (len(row) + 1) for row in built)
    height = 70 + sum(max(im.height for im, _ in row) + 40 for row in built)
    sheet = Image.new("RGB", (width, height), BG)
    d = ImageDraw.Draw(sheet)
    d.text((gap, 12), "SEVINA'S FLAGSHIP: THE ROOMS, top-down at game size", fill=TEXT, font=font(18))
    d.text((gap, 36), "navy steel plates, gold trim, gold-framed doors; numbers are the story steps on the interior sheet",
           fill=TEXT_D, font=font(13))
    y = 70
    for row in built:
        x = gap
        for im, title in row:
            d.text((x, y), title, fill=GOLD, font=font(13))
            sheet.paste(im, (x, y + 20))
            x += im.width + gap
        y += max(im.height for im, _ in row) + 40
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
