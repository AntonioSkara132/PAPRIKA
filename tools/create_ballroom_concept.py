#!/usr/bin/python3
"""Concept sheet: the ballroom in Julius's palace on Ambar, the meeting, and Nikola's charge through the wall.

A) The ballroom as a top-down plan (game pixels, shown at 3x): an organic outline with a stage bay,
   alcoves, an orchestra corner, a balcony, columns, chandeliers, tables, curtains and a dance floor.
   One outer wall (east) faces the street and is marked.
B) The meeting drawn on the room: Julius on the stage with Flasta, Pjeskers and Cena around him, Nikola
   standing a little apart, and the party (MC, Donat, Opto, Pumpoo) coming in from the service
   stairs. Numbered markers 1-4 point at the speech captions in the right column.
C) Nikola's charge, six frames at 3x and at game size: he flies at the MC, grabs him, and carries him
   through the outer wall. Then the wall as it stays, seen from inside the ballroom and from the street.
D) A note on who the player controls in the ballroom fight and the order of the two fights.

Colour rules: Julius's colours are cream, bottle green, wine red and silver. No navy and gold (that is
the Republic). The only black coat is Nikola's.

Deterministic: the only randomness is seeded random.Random. Run with /usr/bin/python3.
Writes art/concepts/ballroom_concept.png.
"""

from pathlib import Path
import math
import random

from PIL import Image, ImageDraw, ImageFilter

from create_skamp_cast_concept import over, place, flash, squash, stars, wrap, label, sprite, W, H
from create_otpornik_ship_art import INK, CREAM, FONT
from create_ambar_concept import stairs_icon
from create_palace_phase2_concept import (BG, PANEL, BIG, CREAM_C, CREAM_D, BOTTLE, BOTTLE_D, BOTTLE_L, WINE,
                                          WINE_D, WINE_LT, SILVER, SILVER_D, SILVER_L, WOOD, circle_mark)
from create_sokoli_concept import cena, pjeskers, flasta_a, nikola, fade, air
from create_julius_concept import julius_a

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/ballroom_concept.png"

S = 3                      # scale of the plan and the frame strip
RW, RH = 480, 300          # plan size in game pixels (ballroom plus the street strip)
WALL_X = 420               # the east wall: the one that faces the street
SHEET_W = 1900
STONE = (200, 188, 160)
STONE_D = (160, 148, 122)
STONE_L = (224, 214, 188)
MORTAR = (120, 110, 92)
IRONLAMP = (52, 52, 60)
COBBLE = (132, 120, 108)
COBBLE_D = (98, 88, 80)
GRASS = (92, 150, 70)
AMBER = (255, 214, 120)
HOLE_RED = (230, 60, 52)
HOLE_Y0, HOLE_Y1 = 156, 198   # where the wall breaks on the plan


# ---------------------------------------------------------------- plan: outline, floor

def room_mask():
    m = Image.new("L", (RW, RH), 0)
    d = ImageDraw.Draw(m)
    d.ellipse((40, 30, 400, 270), fill=255)                 # main hall
    d.rounded_rectangle((300, 50, WALL_X, 252), 26, fill=255)  # straight east wall on the street
    d.ellipse((14, 68, 74, 134), fill=255)                  # west alcove, orchestra
    d.ellipse((14, 168, 74, 234), fill=255)                 # west alcove, tables
    d.ellipse((150, 6, 290, 84), fill=255)                  # stage bay
    d.rounded_rectangle((188, 250, 292, 294), 12, fill=255) # foyer with the service stairs
    d.ellipse((330, 22, 400, 70), fill=255)                 # north-east nook
    return m


def street(img, rng):
    d = ImageDraw.Draw(img)
    d.rectangle((WALL_X, 0, RW, RH), fill=GRASS)
    d.rectangle((WALL_X + 12, 0, RW - 8, RH), fill=COBBLE)
    for _ in range(420):
        x, y = rng.randrange(WALL_X + 12, RW - 8), rng.randrange(RH)
        d.rectangle((x, y, x + 2, y + 1), fill=rng.choice([COBBLE_D, (150, 138, 124), (112, 100, 90)]))
    for y in (30, 120, 214, 280):                           # lamp posts
        d.rectangle((RW - 12, y, RW - 11, y + 5), fill=IRONLAMP)
        d.ellipse((RW - 14, y - 3, RW - 9, y + 2), fill=AMBER, outline=INK)
    for y, c in ((14, (214, 90, 64)), (262, (120, 80, 170)), (90, (230, 170, 60))):   # mushroom caps seen from above
        d.ellipse((RW - 28, y - 9, RW - 6, y + 9), fill=c, outline=INK)
        d.ellipse((RW - 22, y - 5, RW - 18, y - 1), fill=CREAM_C)
    for y in range(8, RH, 40):
        d.ellipse((WALL_X + 2, y, WALL_X + 9, y + 6), fill=(60, 120, 56))


GARDEN = (66, 118, 60)


def floor_tile(x, y, cx=230, cy=150, rx=108, ry=80):
    """Dance floor: cream and green diamonds in a wine border with a silver line. Elsewhere cream marble."""
    k = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
    if k <= 1.0:
        if k > 0.88:
            return WINE
        if k > 0.80:
            return SILVER
        if k < 0.04:
            return WINE_D if k > 0.02 else SILVER
        return CREAM_C if ((x + y) // 12 + (x - y) // 12) % 2 == 0 else BOTTLE_L
    return CREAM_D if (x // 16 + y // 16) % 2 == 0 else CREAM_C


def plan_base(rng):
    img = Image.new("RGB", (RW, RH), GARDEN)
    street(img, rng)
    m = room_mask()
    wall = Image.new("RGB", (RW, RH), STONE)
    img.paste(Image.new("RGB", (RW, RH), INK), (0, 0), m)
    img.paste(wall, (0, 0), m.filter(ImageFilter.MinFilter(3)))
    fl = Image.new("RGB", (RW, RH))
    px = fl.load()
    for y in range(RH):
        for x in range(RW):
            px[x, y] = floor_tile(x, y)
    img.paste(fl, (0, 0), m.filter(ImageFilter.MinFilter(11)))
    return img, m


# ---------------------------------------------------------------- plan: furniture

def column(d, x, y):
    d.ellipse((x - 4, y - 3, x + 5, y + 5), fill=(60, 50, 60, 90))
    d.ellipse((x - 4, y - 5, x + 4, y + 3), fill=SILVER, outline=INK)
    d.ellipse((x - 2, y - 4, x, y - 2), fill=SILVER_L)


def plant(d, x, y):
    d.ellipse((x - 5, y - 4, x + 5, y + 6), fill=BOTTLE_D, outline=INK)
    d.ellipse((x - 3, y - 4, x + 3, y + 2), fill=BOTTLE_L)
    d.point((x, y - 1), fill=WINE_LT)


def table(d, x, y, r=9):
    for a in range(0, 360, 60):
        cx, cy = x + (r + 5) * math.cos(math.radians(a)), y + (r + 5) * math.sin(math.radians(a))
        d.ellipse((cx - 2, cy - 2, cx + 2, cy + 2), fill=BOTTLE, outline=INK)
    d.ellipse((x - r, y - r + 2, x + r, y + r + 2), fill=(60, 40, 50, 120))
    d.ellipse((x - r, y - r, x + r, y + r), fill=WINE, outline=INK)
    d.ellipse((x - r + 2, y - r + 2, x + r - 2, y + r - 2), outline=CREAM_C)
    d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=SILVER, outline=INK)
    d.point((x + 5, y - 3), fill=SILVER_L)
    d.point((x - 5, y + 3), fill=SILVER_L)


def long_table(d, x0, y0, x1, y1, seed):
    rng = random.Random(seed)
    d.rectangle((x0 + 1, y0 + 2, x1 + 1, y1 + 2), fill=(60, 40, 50, 120))
    d.rectangle((x0, y0, x1, y1), fill=WINE, outline=INK)
    d.line((x0 + 1, y0 + 1, x1 - 1, y0 + 1), fill=CREAM_C)
    for x in range(x0 + 4, x1 - 2, 6):
        d.ellipse((x - 2, (y0 + y1) // 2 - 2, x + 2, (y0 + y1) // 2 + 2),
                  fill=rng.choice([SILVER, (214, 160, 90), (222, 100, 80), CREAM_C]), outline=INK)


def chandelier(d, x, y, r=8):
    d.ellipse((x - 26, y - 22, x + 26, y + 22), fill=(255, 220, 140, 34))
    d.ellipse((x - 16, y - 13, x + 16, y + 13), fill=(255, 220, 140, 40))
    d.ellipse((x - r - 1, y - r - 1, x + r + 1, y + r + 1), outline=INK)
    d.ellipse((x - r, y - r, x + r, y + r), outline=SILVER, width=2)
    d.ellipse((x - 3, y - 3, x + 3, y + 3), fill=SILVER, outline=INK)
    for a in range(0, 360, 45):
        cx, cy = x + r * math.cos(math.radians(a)), y + r * math.sin(math.radians(a))
        d.rectangle((cx - 1, cy - 1, cx + 1, cy + 1), fill=AMBER, outline=INK)


def curtain_v(d, x, y0, y1, w=4):
    """A wine drape on a wall seen from above: a strip with a fold line and a silver tie."""
    d.rectangle((x, y0, x + w, y1), fill=WINE, outline=INK)
    d.line((x + w // 2, y0 + 1, x + w // 2, y1 - 1), fill=WINE_D)
    d.point((x + w // 2, (y0 + y1) // 2), fill=SILVER)


def window_v(d, x, y):
    d.rectangle((x, y, x + 4, y + 13), fill=(190, 226, 236), outline=SILVER_D)
    d.line((x + 2, y, x + 2, y + 13), fill=SILVER_D)


def stage(d):
    d.ellipse((158, 10, 282, 76), fill=SILVER_D, outline=INK)             # steps
    d.ellipse((164, 13, 276, 72), fill=SILVER, outline=INK)
    d.ellipse((168, 15, 272, 68), fill=BOTTLE, outline=INK)               # green carpet
    d.ellipse((184, 24, 256, 60), outline=WINE, width=2)
    d.arc((158, 10, 282, 76), 20, 160, fill=SILVER_L)
    # the back curtain
    for x in range(176, 266, 9):
        d.polygon([(x, 14), (x + 9, 14), (x + 8, 24), (x + 4, 21), (x + 1, 24)], fill=WINE, outline=INK)
        d.line((x + 4, 14, x + 4, 21), fill=WINE_D)
        d.point((x + 4, 22), fill=SILVER)
    # Julius's armchair
    d.rounded_rectangle((220, 26, 240, 42), 4, fill=WINE_D, outline=INK)
    d.rounded_rectangle((222, 30, 238, 41), 3, fill=WINE, outline=INK)
    d.rectangle((225, 36, 235, 40), fill=CREAM_C)
    d.rectangle((219, 33, 222, 41), fill=SILVER, outline=INK)
    d.rectangle((238, 33, 241, 41), fill=SILVER, outline=INK)
    # flower stands at the stage mouth
    for x in (178, 262):
        plant(d, x, 58)


def orchestra(d):
    d.rounded_rectangle((20, 86, 60, 118), 6, fill=WOOD, outline=INK)      # low platform
    d.polygon([(26, 96), (46, 96), (52, 104), (44, 110), (26, 110)], fill=INK)   # grand piano
    d.polygon([(27, 97), (45, 97), (50, 104), (43, 109), (27, 109)], fill=(40, 40, 52))
    d.rectangle((28, 99, 40, 100), fill=SILVER_L)
    d.rectangle((26, 112, 32, 115), fill=WINE, outline=INK)                # stools
    d.rectangle((38, 112, 44, 115), fill=WINE, outline=INK)
    d.line((52, 90, 52, 106), fill=SILVER, width=2)                        # harp
    d.arc((46, 88, 58, 106), 270, 90, fill=SILVER_L)


def balcony(d):
    """A curved upper gallery along the south-west wall, drawn as a darker band with a railing."""
    pts_o, pts_i = [], []
    for a in range(106, 142, 3):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        pts_o.append((220 + 170 * c, 150 + 110 * s))
        pts_i.append((220 + 158 * c, 150 + 98 * s))
    d.polygon(pts_o + pts_i[::-1], fill=(176, 142, 100), outline=INK)
    d.line(pts_i, fill=SILVER, width=2)
    for x, y in pts_i[::2]:
        d.rectangle((x - 1, y - 1, x + 1, y + 1), fill=SILVER_L, outline=INK)
    x0, y0 = pts_o[-1]
    stairs_icon(d, int(x0) - 2, int(y0) - 22, 10, 12, True)


def carpet(d):
    """A wine runner from the service stairs to the stage, with silver edges."""
    d.rectangle((221, 72, 239, 252), fill=WINE, outline=SILVER)
    d.rectangle((224, 72, 236, 252), outline=WINE_D)
    for y in range(80, 250, 14):
        d.rectangle((228, y, 232, y + 3), fill=SILVER_D)


def pedestal(d, x, y):
    d.rectangle((x - 3, y - 3, x + 3, y + 5), fill=CREAM_C, outline=INK)
    d.ellipse((x - 3, y - 9, x + 3, y - 3), fill=SILVER, outline=INK)


def east_wall_dressing(d):
    for y in (68, 96, 124, 214, 240):
        window_v(d, WALL_X - 7, y)
    for y in (66, 94, 122, 212, 238):
        curtain_v(d, WALL_X - 14, y, y + 3 + 14, 3)
    # two silver wall lamps on either side of the break
    for y in (146, 208):
        d.ellipse((WALL_X - 12, y - 2, WALL_X - 8, y + 2), fill=AMBER, outline=INK)


def west_wall_dressing(d):
    for y in (160, 178, 194):
        pass
    for x, y in ((62, 150), ):
        pass


def build_plan():
    rng = random.Random(5)
    img, mask = plan_base(rng)
    d = ImageDraw.Draw(img, "RGBA")

    carpet(d)
    stage(d)
    orchestra(d)
    balcony(d)
    east_wall_dressing(d)

    # tables and buffet
    table(d, 44, 201)
    table(d, 96, 204)
    table(d, 364, 80)
    table(d, 376, 232)
    long_table(d, 278, 242, 322, 252, 11)
    long_table(d, 330, 252, 388, 258, 12)
    for x, y in ((78, 52), (368, 36)):
        plant(d, x, y)
    for x, y in ((24, 148), (24, 156), (84, 148)):
        plant(d, x, y) if x == 24 and y == 148 else None
    pedestal(d, 66, 152)
    pedestal(d, 386, 150)

    # chandeliers (seen from above), plus a ring of columns
    for x, y in ((135, 150), (325, 150), (230, 150)):
        chandelier(d, x, y)
    for x, y in ((146, 72), (294, 72), (80, 128), (80, 172), (130, 232), (330, 236), (178, 252), (284, 252),
                 (402, 130), (402, 226), (402, 78), (355, 52), (112, 100), (108, 218)):
        column(d, x, y)
    return img.convert("RGBA")


# ---------------------------------------------------------------- plan: people

def tag(d, x, y, text, fill=INK, ink=CREAM):
    w = d.textlength(text, font=FONT)
    d.rectangle((x - w / 2 - 3, y, x + w / 2 + 3, y + 12), fill=fill)
    d.text((x - w / 2, y), text, font=FONT, fill=ink)


def people():
    return {
        "julius": julius_a(), "flasta": flasta_a(), "pjeskers": pjeskers(), "cena": cena(),
        "nikola": nikola(),
        "mc": sprite("assets/art/player_blue.png"),
        "donat": sprite("assets/art/smokva/donat.png"), "opto": sprite("assets/art/skamp/opto.png"),
        "pumpoo": sprite("assets/art/turtles/pumpoo.png"),
    }


POS = {   # feet position on the plan, game pixels
    "julius": (230, 60), "flasta": (190, 90), "cena": (272, 90), "pjeskers": (231, 100),
    "nikola": (340, 108),
    "pumpoo": (172, 232), "opto": (203, 224), "donat": (236, 218), "mc": (290, 228),
}


def add_people(img, ppl):
    order = sorted(POS, key=lambda k: POS[k][1])
    for k in order:
        x, y = POS[k]
        if k == "nikola":
            air(img, ppl[k], x, y, 4)
        else:
            place(img, ppl[k], x, y)


def charge_path(img):
    """The red warning line of Nikola's charge, as the Parrots' powers show theirs: dashed, ground level."""
    def draw(d):
        nx, ny = POS["nikola"]
        mx, my = POS["mc"]
        pts = [(nx, ny - 4), (mx + 4, my - 8), (WALL_X - 6, (HOLE_Y0 + HOLE_Y1) // 2)]
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = int(math.hypot(x1 - x0, y1 - y0) // 6)
            for i in range(n):
                t0, t1 = i / n, (i + 0.55) / n
                d.line((x0 + (x1 - x0) * t0, y0 + (y1 - y0) * t0, x0 + (x1 - x0) * t1, y0 + (y1 - y0) * t1),
                       fill=(255, 64, 64, 200), width=2)
        ax, ay = pts[-1]
        d.polygon([(ax + 6, ay), (ax - 3, ay - 5), (ax - 3, ay + 5)], fill=(255, 64, 64, 230))
    over(img, draw)


def hole_marker(img):
    def draw(d):
        for y in range(HOLE_Y0, HOLE_Y1, 6):
            d.line((WALL_X - 8, y, WALL_X - 8, y + 3), fill=(255, 64, 64, 255), width=1)
            d.line((WALL_X + 3, y, WALL_X + 3, y + 3), fill=(255, 64, 64, 255), width=1)
        d.line((WALL_X - 8, HOLE_Y0, WALL_X + 3, HOLE_Y0), fill=(255, 64, 64, 255))
        d.line((WALL_X - 8, HOLE_Y1, WALL_X + 3, HOLE_Y1), fill=(255, 64, 64, 255))
    over(img, draw)


def plan_sheet(sheet, d, x0, y0):
    plan = build_plan()
    ppl = people()
    charge_path(plan)
    hole_marker(plan)
    add_people(plan, ppl)
    big = plan.resize((RW * S, RH * S), Image.NEAREST)
    sheet.alpha_composite(big, (x0, y0))
    d.rectangle((x0 - 1, y0 - 1, x0 + big.width, y0 + big.height), outline=INK)
    bd = ImageDraw.Draw(sheet)

    def at(gx, gy):
        return x0 + gx * S, y0 + gy * S

    # names
    names = {"julius": "JULIUS", "flasta": "FLASTA", "cena": "CENA", "pjeskers": "PJESKERS", "nikola": "NIKOLA",
             "pumpoo": "PUMPOO", "opto": "OPTO", "donat": "DONAT", "mc": "MC"}
    for k, (x, y) in POS.items():
        px_, py_ = at(x, y)
        tag(bd, px_, py_ + 4, names[k], fill=INK if k in ("julius", "flasta", "cena", "pjeskers", "nikola") else (30, 60, 100))
    # area labels
    def lab(gx, gy, text):
        px_, py_ = at(gx, gy)
        label(bd, px_, py_, text)

    lab(110, 34, "STAGE (Julius's end)")
    sgx, sgy = at(150, 44)
    bd.line(sgx - 6, sgy, sgx + 30, sgy + 6) if False else bd.line((sgx - 6, sgy, sgx + 36, sgy + 6), fill=(246, 200, 64), width=3)
    lab(16, 84, "ORCHESTRA CORNER")
    lab(14, 236, "TABLE ALCOVE")
    lab(60, 268, "BALCONY (upper gallery)")
    lab(96, 148, "CHANDELIER")
    lab(240, 156, "DANCE FLOOR")
    lab(206, 278, "SERVICE STAIRS (way in)")
    lab(262, 262, "BUFFET")
    lab(330, 28, "NORTH-EAST NOOK")
    lab(196, 194, "WINE RUNNER")
    # the street wall
    sx, sy = at(WALL_X, 258)
    label(bd, sx - 330, sy + 14, "STREET WALL: the outer wall of the ballroom faces the street")
    bd.line((sx - 40, sy + 14, sx - 10, sy - 6), fill=(246, 200, 64), width=3)
    hx, hy = at(WALL_X - 14, HOLE_Y1 + 4)
    label(bd, hx - 150, hy + 6, "WALL BREAKS HERE (strip C)")
    bd.line((hx - 20, hy + 6, hx + 14, hy - 8), fill=HOLE_RED, width=2)
    sx2, sy2 = at(WALL_X + 14, 116)
    label(bd, sx2 - 6, sy2, "STREET")
    # numbered speech markers
    for num, gx, gy in ((1, 214, 34), (4, 252, 34), (2, 172, 62), (3, 150, 214)):
        px_, py_ = at(gx, gy)
        circle_mark(bd, px_, py_, str(num), (246, 200, 64), r=11)
    return plan


# ---------------------------------------------------------------- charge frames

FW, FH = 96, 56
WX0, WX1 = 52, 60            # the wall band in a frame


def frame_ground(seed):
    rng = random.Random(seed)
    img = Image.new("RGBA", (FW, FH), CREAM_C + (255,))
    px = img.load()
    for y in range(FH):
        for x in range(WX0):
            px[x, y] = (CREAM_D if ((x + y) // 12 + (x - y) // 12) % 2 == 0 else BOTTLE_L) + (255,)
        for x in range(WX1, FW):
            px[x, y] = COBBLE + (255,)
    d = ImageDraw.Draw(img)
    for _ in range(90):
        x, y = rng.randrange(WX1, FW - 1), rng.randrange(FH)
        d.rectangle((x, y, x + 2, y + 1), fill=rng.choice([COBBLE_D, (150, 138, 124)]))
    return img


def wall_band(img, hole=None, seed=3):
    """The wall as a band of bricks. hole = (y0, y1) is a ragged gap that goes right through."""
    d = ImageDraw.Draw(img)
    d.rectangle((WX0, 0, WX1, FH), fill=STONE, outline=INK)
    for y in range(0, FH, 4):
        d.line((WX0, y, WX1, y), fill=MORTAR)
        off = 2 if (y // 4) % 2 else 0
        for x in range(WX0 + 2 + off, WX1, 4):
            d.line((x, y, x, y + 3), fill=MORTAR)
    d.line((WX0 + 1, 0, WX0 + 1, FH), fill=STONE_L)
    if hole:
        rng = random.Random(seed)
        y0, y1 = hole
        pts_l, pts_r = [], []
        for y in range(y0, y1 + 1, 2):
            pts_l.append((WX0 - 1 - rng.randrange(0, 3), y))
            pts_r.append((WX1 + 1 + rng.randrange(0, 3), y))
        edge = [(WX0 - 2, y0 - 2)] + pts_l[1:] + [(WX0 - 2, y1 + 2), (WX1 + 2, y1 + 2)] + pts_r[::-1][:-1] + [(WX1 + 2, y0 - 2)]
        d.polygon(edge, fill=(110, 100, 92), outline=INK)
        # rubble on the threshold, and floor light
        for _ in range(8):
            x, yy = rng.randrange(WX0, WX1), rng.randrange(y0 + 2, y1 - 1)
            d.rectangle((x, yy, x + 2, yy + 1), fill=rng.choice([STONE, STONE_D, STONE_L]))


def cracks(img, cx, cy, n, length, seed):
    d = ImageDraw.Draw(img)
    rng = random.Random(seed)
    for i in range(n):
        a = i * 2 * math.pi / n + rng.uniform(-0.3, 0.3)
        x, y = cx, cy
        for _ in range(3):
            nx = x + math.cos(a) * length / 3 + rng.uniform(-1.5, 1.5)
            ny = y + math.sin(a) * length / 3 + rng.uniform(-1.5, 1.5)
            d.line((x, y, nx, ny), fill=INK)
            x, y = nx, ny


def bricks(img, items, seed):
    """Flying bricks and plaster: (x, y, dx, dy, n). Each brick is a small rect with a trail."""
    d = ImageDraw.Draw(img)
    rng = random.Random(seed)
    for x, y, dx, dy, n in items:
        for i in range(n):
            t = rng.uniform(0.4, 1.6)
            bx, by = x + dx * t + rng.uniform(-3, 3), y + dy * t + rng.uniform(-5, 5)
            col = rng.choice([STONE, STONE_D, STONE_L, (172, 120, 96)])
            d.line((bx - dx * 0.25, by - dy * 0.25, bx, by), fill=(246, 244, 236, 255))
            d.rectangle((bx, by, bx + 2, by + 1), fill=col, outline=INK)
        for i in range(n):
            t = rng.uniform(0.2, 1.2)
            d.point((int(x + dx * t * 0.8 + rng.uniform(-4, 4)), int(y + dy * t * 0.8 + rng.uniform(-6, 6))), fill=(250, 246, 236, 255))


def dust(img, x, y, r, a=110):
    over(img, lambda d: d.ellipse((x - r, y - r, x + r, y + r), fill=(246, 240, 226, a)))


def speed(d, x0, x1, ys, col=(255, 255, 255, 200)):
    for y in ys:
        d.line((x0, y, x1, y), fill=col)


def frames(ppl):
    nik, mc = ppl["nikola"], ppl["mc"]
    mc_side = mc.rotate(90, expand=True)           # carried: lying across his arm
    out = []

    # 1. the charge: afterimages, the red path on the floor
    f = frame_ground(1)
    wall_band(f)
    over(f, lambda d: [d.line((14, 46, 40, 46), fill=(255, 64, 64, 120), width=3)])
    for x, a in ((8, 0.25), (15, 0.45)):
        air(f, fade(nik, a), x, 48, 3)
    air(f, nik, 24, 48, 3)
    over(f, lambda d: speed(d, 2, 10, (30, 36, 42)))
    place(f, mc, 42, 50)
    out.append((f, "Nikola dashes at the MC. A red line on the floor shows his path and he leaves afterimages."))

    # 2. the grab
    f = frame_ground(2)
    wall_band(f)
    air(f, nik, 34, 50, 3)
    place(f, flash(mc), 42, 51)
    dust(f, 28, 48, 5)
    stars(ImageDraw.Draw(f), 44, 22)
    out.append((f, "He reaches the MC before he can move and grabs him. The MC flashes white."))

    # 3. carried into the wall: cracks start
    f = frame_ground(3)
    wall_band(f)
    cracks(f, WX0 + 4, 32, 7, 15, 3)
    over(f, lambda d: speed(d, 4, 22, (24, 31, 38, 45), (255, 255, 255, 170)))
    air(f, nik, 46, 51, 5)
    f.alpha_composite(mc_side, (38, 20))
    dust(f, 55, 34, 5)
    out.append((f, "Still carrying him, Nikola hits the wall. Cracks run out from the point of impact."))

    # 4. the wall bursts
    f = frame_ground(4)
    wall_band(f, hole=(22, 42), seed=4)
    cracks(f, WX0 + 4, 32, 9, 20, 4)
    bricks(f, [(56, 30, 8, -6, 6), (56, 32, 10, 5, 6), (54, 30, -9, -2, 5)], 4)
    dust(f, 50, 28, 8)
    dust(f, 66, 34, 8)
    air(f, nik, 54, 52, 5)
    f.alpha_composite(mc_side, (46, 22))
    stars(ImageDraw.Draw(f), 56, 16)
    out.append((f, "The wall bursts. Bricks and plaster fly out in both directions and the hole opens around them."))

    # 5. both go through
    f = frame_ground(5)
    wall_band(f, hole=(18, 46), seed=5)
    cracks(f, WX0 + 4, 32, 6, 18, 5)
    bricks(f, [(58, 22, 10, -8, 5), (58, 44, 12, 6, 5), (60, 32, 16, 0, 6)], 5)
    dust(f, 62, 20, 7)
    dust(f, 62, 46, 7)
    over(f, lambda d: speed(d, 38, 52, (26, 32, 38, 44), (255, 255, 255, 150)))
    air(f, nik, 66, 52, 5)
    f.alpha_composite(mc_side, (58, 24))
    out.append((f, "Both go out through the wall and into the street. The hole is as wide as a person with room to spare."))

    # 6. the hole stays, the two are gone
    f = frame_ground(6)
    wall_band(f, hole=(18, 46), seed=5)
    cracks(f, WX0 + 4, 32, 6, 18, 5)
    for k, (x, y) in enumerate(((WX0 - 4, 20), (WX0 - 8, 44), (WX1 + 3, 16), (WX1 + 9, 48), (WX1 + 15, 22), (WX1 + 6, 30),
                                (WX0 - 12, 30), (WX1 + 20, 40))):
        ImageDraw.Draw(f).rectangle((x, y, x + 2 + k % 2, y + 1), fill=[STONE, STONE_D, STONE_L][k % 3], outline=INK)
    dust(f, 64, 32, 9, 70)
    dust(f, 74, 30, 6, 50)
    dust(f, 84, 31, 4, 35)
    over(f, lambda d: speed(d, 70, 94, (28, 32, 36), (255, 255, 255, 90)))
    out.append((f, "Frame 6: the MC and Nikola are already gone down the street, past the right edge of the frame. "
                   "Only the hole, the dust and the last falling bricks are left. The camera stays in the ballroom."))
    return out


# ---------------------------------------------------------------- the wall afterwards

EW, EH = 104, 64


def hole_shape(rng, cx, y0, y1):
    """A ragged hole: narrow at the top, wider toward the floor, a person and a half wide."""
    n = 12
    left, right = [], []
    for i in range(n + 1):
        t = i / n
        half = 12 + 14 * t ** 0.6
        y = y0 + (y1 - y0) * t
        left.append((cx - half + rng.uniform(-3, 3), y + rng.uniform(-1.5, 1.5)))
        right.append((cx + half + rng.uniform(-3, 3), y + rng.uniform(-1.5, 1.5)))
    return left + right[::-1]


def wall_view(inside, seed=8):
    rng = random.Random(seed)
    img = Image.new("RGBA", (EW, EH), STONE + (255,))
    d = ImageDraw.Draw(img)
    floor_y = EH - 12
    cx = 52
    if inside:
        d.rectangle((0, 0, EW, floor_y), fill=CREAM_C)                    # plaster
        d.rectangle((0, floor_y - 18, EW, floor_y), fill=BOTTLE)          # wainscot
        for x in range(0, EW, 13):
            d.rectangle((x + 1, floor_y - 16, x + 11, floor_y - 2), outline=BOTTLE_L)
        d.rectangle((0, floor_y - 19, EW, floor_y - 18), fill=SILVER)
        d.rectangle((0, floor_y, EW, EH), fill=CREAM_D)
        for x in range(0, EW, 16):
            d.line((x, floor_y, x - 8, EH), fill=CREAM_C)
        for wx in (6, 82):                                                # windows with curtains
            d.rectangle((wx, 8, wx + 14, 30), fill=(190, 226, 236), outline=SILVER_D)
            d.line((wx + 7, 8, wx + 7, 30), fill=SILVER_D)
            d.polygon([(wx - 3, 5), (wx + 4, 5), (wx + 3, 34), (wx - 3, 34)], fill=WINE, outline=INK)
            d.polygon([(wx + 11, 5), (wx + 18, 5), (wx + 18, 34), (wx + 12, 34)], fill=WINE, outline=INK)
            d.rectangle((wx - 4, 4, wx + 18, 5), fill=SILVER, outline=INK)
    else:
        d.rectangle((0, 0, EW, EH), fill=STONE)
        for y in range(0, floor_y, 5):                                    # bricks
            d.line((0, y, EW, y), fill=MORTAR)
            for x in range(3 if (y // 5) % 2 else 0, EW, 8):
                d.line((x, y, x, y + 4), fill=MORTAR)
        for wx in (6, 82):                                                # arched windows, lit
            d.rectangle((wx, 12, wx + 14, 32), fill=(250, 214, 140), outline=SILVER)
            d.pieslice((wx, 5, wx + 14, 19), 180, 360, fill=(250, 214, 140), outline=SILVER)
            d.line((wx + 7, 5, wx + 7, 32), fill=SILVER_D)
        d.rectangle((0, floor_y - 2, EW, floor_y), fill=SILVER)           # silver plinth
        d.rectangle((0, floor_y, EW, EH), fill=COBBLE)
        for _ in range(90):
            x, y = rng.randrange(EW), rng.randrange(floor_y, EH)
            d.rectangle((x, y, x + 3, y + 1), fill=rng.choice([COBBLE_D, (150, 138, 124)]))

    hx = cx if inside else EW - cx
    poly = hole_shape(random.Random(seed + 1), hx, 14, floor_y + 2)
    # what you see through the hole
    mask = Image.new("L", (EW, EH), 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)
    through = Image.new("RGBA", (EW, EH))
    td = ImageDraw.Draw(through)
    if inside:
        # the street: sky, a mushroom-cap house at the edge, a lamp post, cobbles
        td.rectangle((0, 0, EW, floor_y), fill=(176, 214, 230))
        td.rectangle((0, floor_y - 12, EW, EH), fill=COBBLE)
        for _ in range(60):
            x, y = rng.randrange(EW), rng.randrange(floor_y - 12, EH)
            td.rectangle((x, y, x + 3, y + 1), fill=rng.choice([COBBLE_D, (150, 138, 124)]))
        td.rectangle((hx - 30, 26, hx - 12, floor_y - 12), fill=CREAM_C, outline=INK)       # stalk of the house
        td.rectangle((hx - 24, 34, hx - 19, 42), fill=(70, 60, 80), outline=INK)             # its window
        td.rectangle((hx - 24, floor_y - 24, hx - 19, floor_y - 12), fill=WOOD, outline=INK)  # its door
        td.pieslice((hx - 42, 4, hx, 50), 180, 360, fill=(214, 90, 64), outline=INK)        # the cap
        for dx, dy in ((-34, 18), (-22, 12), (-10, 20)):
            td.ellipse((hx + dx, dy, hx + dx + 4, dy + 3), fill=CREAM_C)
        td.rectangle((hx + 10, 20, hx + 11, floor_y - 10), fill=IRONLAMP)                    # lamp post
        td.rectangle((hx + 7, 14, hx + 14, 21), fill=AMBER, outline=INK)
        td.rectangle((hx + 8, floor_y - 12, hx + 13, floor_y - 10), fill=IRONLAMP)
    else:
        # the ballroom: cream wall, a wine curtain, chandelier light, checked floor
        td.rectangle((0, 0, EW, floor_y), fill=(244, 232, 200))
        td.rectangle((0, floor_y - 16, EW, floor_y), fill=BOTTLE)
        td.rectangle((0, floor_y - 17, EW, floor_y - 16), fill=SILVER)
        for row in range(5):
            for col in range(-2, EW // 8 + 2):
                x0, y0 = col * 8 + (4 if row % 2 else 0), floor_y + row * 3
                td.rectangle((x0, y0, x0 + 7, y0 + 2), fill=CREAM_C if (col + row) % 2 == 0 else BOTTLE_L)
        td.ellipse((hx - 8, 8, hx + 12, 30), fill=(255, 240, 190))                          # chandelier glow
        td.ellipse((hx - 8, 15, hx + 8, 25), outline=SILVER, width=2)
        td.line((hx, 4, hx, 14), fill=SILVER)
        for a in range(0, 360, 60):
            td.rectangle((hx + 7 * math.cos(math.radians(a)) - 1, 20 + 5 * math.sin(math.radians(a)) - 1,
                          hx + 7 * math.cos(math.radians(a)) + 1, 20 + 5 * math.sin(math.radians(a)) + 1), fill=AMBER, outline=INK)
        td.polygon([(hx - 26, 8), (hx - 14, 8), (hx - 15, floor_y - 10), (hx - 25, floor_y - 10)], fill=WINE, outline=INK)  # curtain
        td.line((hx - 20, 9, hx - 20, floor_y - 11), fill=WINE_D)
        td.line((hx - 28, 8, hx - 12, 8), fill=SILVER, width=2)
        td.ellipse((hx + 16, floor_y - 32, hx + 24, floor_y - 18), fill=SILVER, outline=INK)  # a column
        td.rectangle((hx + 17, floor_y - 18, hx + 23, floor_y - 2), fill=SILVER, outline=INK)
    img.paste(through, (0, 0), mask)
    d = ImageDraw.Draw(img)
    d.line(poly + [poly[0]], fill=INK, width=1)
    # cracks around the hole
    rng2 = random.Random(seed + 2)
    for sx, sy in ((hx - 22, 24), (hx + 22, 30), (hx - 20, floor_y - 14), (hx + 20, floor_y - 20), (hx, 8)):
        x, y = sx, sy
        for _ in range(3):
            nx, ny = x + rng2.uniform(-5, 5), y + rng2.uniform(-4, 6)
            d.line((x, y, nx, ny), fill=INK)
            x, y = nx, ny
    # ragged brick teeth around the edge
    for x, y in poly[::3]:
        d.rectangle((x - 1, y, x + 1, y + 1), fill=STONE_D, outline=INK)
    # rubble: mostly on the street side
    n = 7 if inside else 20
    for _ in range(n):
        x = hx + rng2.uniform(-24, 24)
        y = floor_y + rng2.uniform(1, EH - floor_y - 3)
        d.rectangle((x, y, x + 3, y + 2), fill=rng2.choice([STONE, STONE_D, STONE_L, (172, 120, 96)]), outline=INK)
    if not inside:
        for x in range(hx - 16, hx + 17, 5):                       # a heap right under the hole
            d.rectangle((x, floor_y - 2 - abs(x - hx) // 6, x + 3, floor_y + 1), fill=STONE_D, outline=INK)
    else:
        d.rectangle((hx - 26, floor_y + 1, hx - 16, floor_y + 4), fill=STONE_L, outline=INK)
    # plaster dust hanging in the air
    over(img, lambda dd: [dd.ellipse((hx - 14 + i * 9, floor_y - 6 - (i % 2) * 6, hx - 6 + i * 9, floor_y + 2 - (i % 2) * 6),
                                     fill=(246, 240, 226, 60)) for i in range(4)])
    return img


# ---------------------------------------------------------------- sheet

def text_block(d, x, y, width, paras, fill=CREAM, gap=6):
    for p in paras:
        for ln in wrap(d, p, width):
            d.text((x, y), ln, font=FONT, fill=fill)
            y += 12
        y += gap
    return y


def build():
    SHEET_H = 1560
    sheet = Image.new("RGBA", (SHEET_W, SHEET_H), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 8), "JULIUS'S PALACE, AMBAR - the ballroom, the meeting, and Nikola's charge through the street wall",
           font=BIG, fill=CREAM)
    d.text((14, 28), "Julius's colours: cream, bottle green, wine red, silver. No navy and gold (Republic). The only black coat is "
           "Nikola's. Plan and frames use game-size sprites, shown at 3x.", font=FONT, fill=CREAM)

    top = 50
    label(d, 14, top, "A + B) THE BALLROOM (plan, 3x) AND THE MEETING STAGING")
    plan_sheet(sheet, d, 14, top + 22)

    # ---- right column
    rx = 14 + RW * S + 24
    cw = SHEET_W - rx - 14
    y = top
    label(d, rx, y, "B) WHAT THEY SAY, IN ORDER (markers 1-4 on the plan)")
    y += 24
    speech = [
        ("1", "JULIUS, to the party",
         "They have come far. They could have been a valuable asset to him. A shame he has to finish them."),
        ("2", "FLASTA, to the party",
         "\"I heard you beat Nikola's brother Roko back on Iskra. He is furious now. I would not want to be in your place.\""),
        ("3", "PUMPOO",
         "\"Julius, give up. This is the end of your schemes.\""),
        ("4", "JULIUS",
         "\"Did you really think you could replace me?\""),
    ]
    for num, who, text in speech:
        lines = wrap(d, text, cw - 60)
        h = 22 + len(lines) * 12 + 10
        d.rounded_rectangle((rx, y, rx + cw, y + h), 8, fill=PANEL, outline=INK, width=2)
        circle_mark(d, rx + 18, y + 20, num, (246, 200, 64), r=11)
        d.text((rx + 40, y + 6), who, font=FONT, fill=(246, 200, 64))
        for i, ln in enumerate(lines):
            d.text((rx + 40, y + 22 + i * 12), ln, font=FONT, fill=CREAM)
        y += h + 10
    y += 6
    label(d, rx, y, "WHO STANDS WHERE")
    y += 22
    y = text_block(d, rx, y, cw, [
        "Julius stands on the stage in front of his chair. Flasta, Pjeskers and Cena stand in a half circle around the stage "
        "steps. Nikola waits apart at the east side, near the street wall, so his charge starts close to the wall it breaks.",
        "The party comes in from the service stairs in the south, up the wine runner, and stops at the edge of the dance floor "
        "facing the stage. The MC is on the east end of the line, closest to Nikola. Pumpoo is at the west end, ready to speak. Davor is not here: he stayed outside keeping the palace door with the Snow Turtles CarrotNose and Shelly. Sandro and Fidger are not here either: Cena killed them in the gallery before the ballroom.",
        "The red dashed line is the warning of Nikola's charge, like the red warnings of the Parrots' powers: first to the MC, "
        "then on to the wall.",
    ])
    y += 4
    label(d, rx, y, "ROOM FEATURES")
    y += 22
    y = text_block(d, rx, y, cw, [
        "Organic outline: round hall, a stage bay, two west alcoves, a north-east nook, a foyer. Only the east wall is flat, "
        "because it is the street wall.",
        "Dance floor: cream and green diamonds in a wine ring with a silver line and a medallion. Marble tiles elsewhere.",
        "Three chandeliers on the long axis, silver columns around the edge, wine curtains with silver ties at the east "
        "windows and over the stage, round tables with green chairs, a buffet, an orchestra corner with a piano and a harp, "
        "a balcony gallery on the south-west with its own stairs, plants and pedestals.",
    ])
    y += 4
    label(d, rx, y, "D) AFTER THE WALL BREAKS")
    y += 22
    d.rounded_rectangle((rx, y, rx + cw, y + 140), 8, fill=PANEL, outline=(246, 200, 64), width=2)
    text_block(d, rx + 10, y + 8, cw - 20, [
        "The camera stays in the ballroom. After the wall breaks the player controls DONAT in the ballroom fight: Donat (player), Opto and Pumpoo against Flasta, Pjeskers and Cena.",
        "When that fight ends, the scene cuts to the city market, where the MC fights Nikola and Davor joins him from the city. The street outside the hole is never shown as a fight.",
        "The wall stays broken for the rest of the scene.",
    ], gap=4)

    # ---- C) charge strip
    cy = top + 22 + RH * S + 24
    label(d, 14, cy, "C) NIKOLA'S CHARGE: six frames at 3x (96x56 game pixels each). Plan view, the wall is the stone band.")
    fy = cy + 22
    ppl = people()
    fr = frames(ppl)
    gap = 14
    for k, (img, cap) in enumerate(fr):
        fx = 14 + k * (FW * S + gap)
        sheet.alpha_composite(img.resize((FW * S, FH * S), Image.NEAREST), (fx, fy))
        d.rectangle((fx - 1, fy - 1, fx + FW * S, fy + FH * S), outline=INK)
        for j, ln in enumerate(wrap(d, f"{k + 1}. {cap}", FW * S)):
            d.text((fx, fy + FH * S + 4 + j * 12), ln, font=FONT, fill=CREAM)
    # ---- game size row and the wall afterwards
    gy = fy + FH * S + 74
    label(d, 14, gy, "SAME SIX FRAMES AT GAME SIZE (1x)")
    for k, (img, cap) in enumerate(fr):
        fx = 14 + k * (FW + 8)
        sheet.alpha_composite(img, (fx, gy + 22))
        d.rectangle((fx - 1, gy + 21, fx + FW, gy + 22 + FH), outline=INK)
    ny = gy + 22 + FH + 14
    text_block(d, 14, ny, 6 * (FW + 8) - 10, [
        "Timing: about 1.5 seconds from the first dash to the frame where they are gone. The dash, the grab and the impact are short; the "
        "bursting frames carry the hit. The red path shows on the floor before he moves, so the player can read it.",
        "The camera does not follow them out. While the wall breaks the party is in a cutscene. Debris is only animation; it does not hurt anyone.",
    ], gap=4)

    wx = 14 + 6 * (FW + 8) + 24
    label(d, wx, gy, "THE WALL AS IT STAYS: inside (left) and street side (right), 3x")
    ins, out = wall_view(True), wall_view(False)
    for k, (img, cap) in enumerate(((ins, "From inside the ballroom: a ragged hole with brick teeth and cracks in the plaster around it. "
                                         "Through it you see the street: cobbles, a lamp post and the edge of a mushroom-cap house."),
                                    (out, "From the street: the same hole seen from outside, a big heap of bricks and plaster on the cobbles. "
                                          "Through it you see the ballroom: checked floor, a wine curtain and chandelier light."))):
        ex = wx + k * (EW * S + 40)
        sheet.alpha_composite(img.resize((EW * S, EH * S), Image.NEAREST), (ex, gy + 22))
        d.rectangle((ex - 1, gy + 21, ex + EW * S, gy + 22 + EH * S), outline=INK)
        for j, ln in enumerate(wrap(d, cap, EW * S)):
            d.text((ex, gy + 22 + EH * S + 6 + j * 12), ln, font=FONT, fill=CREAM)
    return sheet.crop((0, 0, SHEET_W, gy + 22 + EH * S + 84))


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img = build().convert("RGB")
    img.save(OUT)
    print(OUT.relative_to(ROOT), img.size)


if __name__ == "__main__":
    main()
