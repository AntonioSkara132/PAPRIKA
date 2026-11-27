#!/usr/bin/python3
"""Art for Skrapa, the old KinderYouth school on a grey granite plateau at the edge of the sea
(panel D of art/concepts/ky_school_concept.png, made by tools/create_ky_school_concept.py).
This module draws the pieces; tools/build_skrapa_world.py places them and writes the map.

Three places, one map:
- OUTSIDE (1024 x 704): the plateau, with the sea and the grey rock stacks along the north.
  From west to east: the watchtower, the hall under the phoenix flag, the dormitory, and the
  fenced drill yard with its gate in front of them. The Needle's landing patch is south-east
  of the yard.
- RECORDS (320 x 192) and DORM (320 x 192): two rooms far below the plateau on the map, entered
  through the hall's side door and the dormitory's door.

The school was not a happy home, and the props say so: slogans and a portrait of Gregorio on
the hall wall, a catechism on a chalkboard, practice spears and straw targets in the yard,
barred windows and bolted cubicles, a punishment ledger, a child's scratched wall.

Run on its own it also writes the letters' pile (assets/art/skrapa/letters_pile.png) and the two
inventory icons (assets/art/items/ky_letters.png and ky_transfer_list.png).
Veki (assets/art/iskra/npcs/veki.png), the guards (assets/art/phoenix/ky_guard.png, a black
helmet and a spear) and the Needle (assets/art/phoenix/needle.png) are reused as they are.

Deterministic. Run with /usr/bin/python3.
"""
from __future__ import annotations

from pathlib import Path
import math
import random

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/art/skrapa"

INK = (28, 23, 48)
W, H = 1024, 704
# The records room: on the map, far below the plateau (so the camera never shows the plateau).
ROOM = (352, 1040, 320, 192)
DORMROOM = (352, 1296, 320, 192)
HALLROOM = (688, 1040, 320, 192)
SHEDROOM = (688, 1296, 320, 192)
MAP_H = 1552

SEA = (104, 122, 144)
SEA_DARK = (80, 98, 122)
SEA_LIGHT = (150, 168, 188)
FOAM = (214, 222, 230)
ROCK = (128, 130, 138)
ROCK_DARK = (84, 86, 98)
ROCK_LIGHT = (170, 172, 178)
LICHEN = (150, 168, 110)
LICHEN_DARK = (112, 132, 84)
HEATHER = (140, 80, 140)
HEATHER_DARK = (104, 58, 108)
GORSE = (226, 190, 52)
PLATEAU = (108, 120, 94)
PLATEAU_DARK = (92, 104, 82)
GRAVEL = (140, 142, 138)
PATH = (150, 148, 136)
WALL = (150, 152, 160)
WALL_DARK = (122, 124, 134)
ROOF = (70, 60, 72)
ROOF_LIGHT = (98, 86, 100)
GLOW = (255, 188, 96)
GLASS = (44, 38, 58)
FLAG = (196, 40, 44)
FLAG_DARK = (130, 26, 32)
GOLD = (236, 192, 56)
WOOD = (120, 84, 60)
WOOD_DARK = (86, 60, 44)
PINE = (40, 80, 64)
PINE_LIGHT = (62, 108, 84)
CREAM = (238, 228, 204)
STEEL = (150, 154, 166)
STEEL_DARK = (100, 104, 116)
PATCH = (70, 70, 76)

# Where things stand on the plateau (x of the left edge, bottom y), shared with the builder.
CLIFF_Y = 130                      # the plateau starts here, walkable from WALK_TOP
WALK_TOP = 160
TOWER = (118, 330)
HALL = (230, 330)
DORM = (490, 330)
COMPOUND = (88, 214, 664, 568)    # the palisade round the whole school: left, top, right, bottom
GATE_Y = (420, 468)               # the gap in the east side, where Ivo stands
YARD = (96, 372, 656, 560)        # the gravel drill yard inside it
SHED = (150, 506)                 # the drill store: left x, bottom y
PATCH_AT = (870, 612)
PATCH_R = (112, 46)
STACKS = [(104, 114, 34, 92), (156, 117, 26, 62), (640, 115, 28, 56), (848, 114, 40, 100), (930, 117, 28, 68)]


def canvas(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def shade(c, k):
    return tuple(max(0, min(255, v + k)) for v in c[:3])


def text(d, xy, string, fill, size=8):
    """Small crisp lettering (no smoothing, so it stays pixel art)."""
    d.fontmode = "1"
    d.text(xy, string, fill=fill, font=ImageFont.load_default(size=size))


# ---------- the ground ----------

def granite(d, r, x, y, w, h):
    """A flat slab of granite with a crack through it."""
    pts = [(x, y + h // 2), (x + w // 4, y), (x + w - w // 5, y + 2), (x + w, y + h // 2), (x + w - w // 4, y + h), (x + w // 5, y + h - 2)]
    d.polygon(pts, fill=shade(ROCK, r.randint(-8, 10)))
    d.line([pts[0], pts[1], pts[2], pts[3]], fill=ROCK_LIGHT)
    d.line((x + w // 3, y + 3, x + w // 2, y + h // 2, x + w - w // 3, y + h - 3), fill=ROCK_DARK)


def ground() -> Image.Image:
    """The whole plateau and the sea, 1024 x 704, then the void below it with the records room."""
    img = Image.new("RGBA", (W, MAP_H), (14, 12, 18, 255))
    d = ImageDraw.Draw(img)
    r = random.Random(14)
    # The sky, the sea with its horizon, and the low grey band of rock where the plateau ends
    # (panel D of the concept). The stacks stand in the sea, drawn over this by the builder.
    for y in range(0, 52):
        d.line((0, y, W, y), fill=mix((138, 146, 166), (196, 200, 212), y / 52))
    d.rectangle((0, 52, W, 120), fill=SEA)
    for y in range(52, 121):
        d.line((0, y, W, y), fill=mix(mix(SEA_LIGHT, SEA, 0.5), SEA_DARK, (y - 52) / 68))
    for x in range(0, W, 26):                                      # the horizon's broken white line
        d.line((x, 61, x + 14, 61), fill=FOAM)
    for _ in range(150):
        x, y = r.randrange(W), r.randrange(66, 116)
        d.line((x, y, x + r.randint(6, 18), y), fill=SEA_LIGHT)
    d.rectangle((0, 120, W, CLIFF_Y), fill=mix(ROCK_DARK, SEA_DARK, 0.4))   # the grey band
    d.line((0, 120, W, 120), fill=FOAM)
    d.line((0, CLIFF_Y - 1, W, CLIFF_Y - 1), fill=ROCK_DARK)
    # The plateau.
    d.rectangle((0, CLIFF_Y, W, H), fill=PLATEAU)
    for _ in range(1500):
        x, y = r.randrange(W), r.randrange(CLIFF_Y, H)
        d.point((x, y), fill=r.choice((LICHEN, LICHEN_DARK, PLATEAU_DARK, PLATEAU_DARK, ROCK)))
    for _ in range(60):
        granite(d, r, r.randrange(0, W - 60), r.randrange(CLIFF_Y + 8, H - 30), r.randint(26, 58), r.randint(10, 18))
    for _ in range(46):                                            # lichen blotches
        x, y = r.randrange(W), r.randrange(CLIFF_Y + 4, H)
        d.ellipse((x, y, x + r.randint(8, 22), y + r.randint(4, 9)), fill=r.choice((LICHEN, LICHEN_DARK)))
    # Worn paths: along the north, from the yard's gate to the hall, east round the yard to the patch.
    gy0, gy1 = GATE_Y
    for rect in ((8, 164, 1016, 190), (120, 336, 656, 366), (600, 366, 656, gy1), (656, gy0, 712, gy1),
                 (680, gy0, 724, 660), (700, 596, 800, 660)):
        d.rectangle(rect, fill=PATH)
    d.rectangle((8, 164, 1016, 166), fill=shade(PATH, -14))
    for _ in range(300):
        x, y = r.randrange(8, 1016), r.randrange(166, 190)
        d.point((x, y), fill=shade(PATH, r.randint(-14, 8)))
    # The drill yard: grey gravel, white lines for the rows.
    fx0, fy0, fx1, fy1 = YARD
    d.rectangle((fx0, fy0, fx1, fy1), fill=GRAVEL)
    for _ in range(500):
        x, y = r.randrange(fx0, fx1), r.randrange(fy0, fy1)
        d.point((x, y), fill=shade(GRAVEL, r.randint(-16, 14)))
    for y in (410, 438, 466):
        d.line((fx0 + 220, y, fx0 + 380, y), fill=(206, 206, 200))
    for x in range(fx0 + 220, fx0 + 381, 40):
        d.line((x, 404, x, 474), fill=(176, 176, 170))
    # The Needle's landing patch.
    px, py = PATCH_AT
    rx, ry = PATCH_R
    d.ellipse((px - rx - 6, py - ry - 4, px + rx + 6, py + ry + 4), fill=PLATEAU_DARK, outline=INK)
    d.ellipse((px - rx, py - ry, px + rx, py + ry), fill=PATCH, outline=INK)
    d.ellipse((px - rx + 10, py - ry + 6, px + rx - 10, py + ry - 6), outline=(200, 190, 120))
    d.line((px - rx + 4, py, px + rx - 4, py), fill=(200, 190, 120))
    d.line((px, py - ry + 4, px, py + ry - 4), fill=(200, 190, 120))
    # A little heather and gorse baked into the ground.
    for _ in range(90):
        x, y = r.randrange(10, W - 10), r.randrange(CLIFF_Y + 40, H - 8)
        d.line((x, y, x, y - 3), fill=r.choice((HEATHER, HEATHER_DARK, LICHEN_DARK)))
    # The void below the plateau, then the records room.
    d.rectangle((0, H, W, MAP_H), fill=(14, 12, 18))
    for which in ("records", "dorm", "hall", "shed"):
        room(img, which)
    return img


ROOMS = {"records": ROOM, "dorm": DORMROOM, "hall": HALLROOM, "shed": SHEDROOM}


def room(img, which="records"):
    """A room far below the plateau: a stone or plank floor, a back wall, the door gap in the
    south wall.
    - records: panelled wall, a window, a framed rule board;
    - dorm: bare stained plaster, scuffed drag marks on the floor from the cells to the door;
    - hall: the assembly room, the slogans painted across the back wall and the president's
      portrait in the middle;
    - shed: rough planks, a row of pegs."""
    x0, y0, w, h = ROOMS[which]
    d = ImageDraw.Draw(img)
    r = random.Random({"records": 77, "dorm": 78, "hall": 79, "shed": 80}[which])
    d.rectangle((x0 - 8, y0 - 8, x0 + w + 8, y0 + h + 8), fill=(40, 38, 48), outline=INK)
    floor = {"records": (122, 120, 124), "dorm": (112, 112, 118), "hall": (126, 110, 92), "shed": (118, 96, 74)}[which]
    d.rectangle((x0, y0, x0 + w, y0 + h), fill=floor)
    line = shade(floor, -22)
    if which in ("hall", "shed"):                                    # floorboards
        for y in range(y0 + 52, y0 + h, 8):
            d.line((x0, y, x0 + w, y), fill=line)
            for x in range(x0 + ((y // 8) % 3) * 30, x0 + w, 90):
                d.line((x, y, x, y + 8), fill=line)
    else:                                                            # flagstones
        for y in range(y0 + 52, y0 + h, 16):
            d.line((x0, y, x0 + w, y), fill=line)
            for x in range(x0 + ((y // 16) % 2) * 20, x0 + w, 40):
                d.line((x, y, x, y + 16), fill=line)
    for _ in range(160):
        d.point((r.randrange(x0, x0 + w), r.randrange(y0 + 52, y0 + h)), fill=r.choice((shade(floor, -14), shade(floor, 12))))
    if which == "records":
        d.rectangle((x0, y0, x0 + w, y0 + 52), fill=(92, 82, 76))      # the back wall
        for x in range(x0, x0 + w, 12):
            d.line((x, y0, x, y0 + 52), fill=(80, 70, 66))
    elif which == "dorm":
        d.rectangle((x0, y0, x0 + w, y0 + 52), fill=(150, 146, 138))   # bare plaster, stained
        for _ in range(60):
            x, y = r.randrange(x0, x0 + w), r.randrange(y0, y0 + 50)
            d.line((x, y, x + r.randint(-2, 2), y + r.randint(3, 10)), fill=(132, 128, 120))
    elif which == "hall":
        d.rectangle((x0, y0, x0 + w, y0 + 52), fill=(168, 160, 146))  # whitewash
        d.rectangle((x0, y0 + 40, x0 + w, y0 + 52), fill=(116, 92, 70))
    else:
        d.rectangle((x0, y0, x0 + w, y0 + 52), fill=(104, 80, 60))    # rough planks
        for x in range(x0, x0 + w, 10):
            d.line((x, y0, x, y0 + 52), fill=(86, 64, 48))
        for x in range(x0 + 16, x0 + w - 10, 24):                     # pegs
            d.rectangle((x, y0 + 14, x + 3, y0 + 17), fill=WOOD_DARK, outline=INK)
    d.line((x0, y0 + 52, x0 + w, y0 + 52), fill=INK, width=2)
    if which == "records":
        d.rectangle((x0 + 214, y0 + 8, x0 + 262, y0 + 38), fill=(168, 178, 190), outline=INK, width=2)   # window, grey sky
        d.line((x0 + 238, y0 + 8, x0 + 238, y0 + 38), fill=INK)
        d.line((x0 + 214, y0 + 23, x0 + 262, y0 + 23), fill=INK)
        d.rectangle((x0 + 128, y0 + 6, x0 + 170, y0 + 34), fill=CREAM, outline=INK)      # a framed rule board
        for k in range(4):
            d.line((x0 + 134, y0 + 12 + k * 6, x0 + 162, y0 + 12 + k * 6), fill=WOOD)
        d.rectangle((x0 + 128, y0 + 6, x0 + 170, y0 + 10), fill=FLAG)
    elif which == "dorm":
        # The night the men came for the children: two furrows of scuffed dust from the cells
        # to the door, where small heels dragged, and a torn strip of grey blanket.
        for k, (ox, oy) in enumerate(((0, 0), (6, 2))):
            pts = [(x0 + 120 + ox, y0 + 66 + oy), (x0 + 136 + ox, y0 + 110 + oy), (x0 + 150 + ox, y0 + 150 + oy), (x0 + 160 + ox, y0 + h - 6)]
            d.line(pts, fill=shade(floor, -30), width=2)
        for x, y in ((122, 74), (130, 92), (138, 118), (146, 140), (154, 162)):
            d.rectangle((x0 + x, y0 + y, x0 + x + 3, y0 + y + 1), fill=shade(floor, -44))
        d.polygon([(x0 + 196, y0 + 138), (x0 + 214, y0 + 134), (x0 + 218, y0 + 142), (x0 + 200, y0 + 146)], fill=(104, 108, 122), outline=INK)
    elif which == "hall":
        # The back wall of the assembly room: the slogans either side of the portrait.
        for bx, words in ((x0 + 10, ("BREECIA IS", "YOUR MOTHER")), (x0 + 206, ("OBEY AND", "BE STRONG"))):
            d.rectangle((bx, y0 + 4, bx + 104, y0 + 36), fill=FLAG_DARK, outline=INK)
            d.line((bx + 2, y0 + 33, bx + 102, y0 + 33), fill=(214, 120, 110))
            text(d, (bx + 8, y0 + 6), words[0], CREAM, 9)
            text(d, (bx + 8, y0 + 19), words[1], CREAM, 9)
        px0, py0 = x0 + w // 2 - 22, y0 + 2
        d.rectangle((px0, py0, px0 + 44, py0 + 48), fill=GOLD, outline=INK)
        d.rectangle((px0 + 4, py0 + 4, px0 + 40, py0 + 44), fill=(46, 40, 62))
        d.ellipse((px0 + 13, py0 + 8, px0 + 31, py0 + 28), fill=(214, 168, 126), outline=INK)
        d.rectangle((px0 + 13, py0 + 7, px0 + 31, py0 + 11), fill=(150, 150, 156))           # grey hair
        d.rectangle((px0 + 15, py0 + 22, px0 + 29, py0 + 29), fill=(150, 150, 156))          # grey beard
        d.polygon([(px0 + 6, py0 + 44), (px0 + 10, py0 + 30), (px0 + 34, py0 + 30), (px0 + 38, py0 + 44)], fill=(30, 26, 40), outline=INK)
        d.line((px0 + 12, py0 + 31, px0 + 32, py0 + 44), fill=FLAG, width=3)                  # the red sash
        d.point((px0 + 18, py0 + 16), fill=INK)
        d.point((px0 + 26, py0 + 16), fill=INK)
    d.rectangle((x0 + 140, y0 + h - 4, x0 + 188, y0 + h + 4), fill=(40, 38, 48))   # the door gap in the south wall
    d.rectangle((x0 + 140, y0 + h - 2, x0 + 188, y0 + h), fill=shade(floor, -20))


# ---------- the buildings ----------

def windows(d, x, top, w, rows, every, wh=10, ww=7, lit=0.8, seed=1):
    r = random.Random(seed)
    for row in range(rows):
        for wx in range(x + 9, x + w - ww - 6, every):
            d.rectangle((wx, top + 8 + row * 22, wx + ww, top + 8 + row * 22 + wh), fill=GLOW if r.random() < lit else GLASS, outline=INK)
            d.line((wx + ww // 2, top + 8 + row * 22, wx + ww // 2, top + 8 + row * 22 + wh), fill=INK)


def hall() -> Image.Image:
    """The hall: a long grey building under a dark roof, the red phoenix flag over the middle,
    the main door in the centre and a smaller side door, marked RECORDS, to its east. Nothing
    on the outside says what was taught in it; the slogans are inside (room "hall")."""
    w, wall, roof = 240, 68, 46
    img, d = canvas(w + 12, wall + roof + 40)
    x, base = 6, wall + roof + 40 - 1
    top = base - wall
    d.rectangle((x, top, x + w, base), fill=WALL, outline=INK)
    d.rectangle((x, top, x + w, top + 3), fill=WALL_DARK)
    for gx in range(x, x + w, 20):
        d.line((gx, top + 4, gx, base - 1), fill=shade(WALL, -8))
    d.line((x + 1, base - 5, x + w - 1, base - 5), fill=WALL_DARK)
    peak = top - roof
    d.polygon([(x - 6, top), (x + w // 2, peak), (x + w + 6, top)], fill=ROOF, outline=INK)
    d.polygon([(x - 6, top), (x + w // 2, peak), (x + w // 2, peak + 4), (x - 2, top)], fill=ROOF_LIGHT)
    for k in range(5):                                              # roof tiles
        yy = peak + 12 + k * 8
        d.line((x + w // 2 - (yy - peak) * 2 + 12, yy, x + w // 2 + (yy - peak) * 2 - 12, yy), fill=shade(ROOF, 14))
    d.rectangle((x + w // 2 + 40, peak + 14, x + w // 2 + 48, peak + 30), fill=STEEL_DARK, outline=INK)   # chimney
    cx = x + w // 2
    d.line((cx, peak, cx, peak - 34), fill=INK, width=2)           # the flag
    d.rectangle((cx + 1, peak - 34, cx + 26, peak - 20), fill=FLAG, outline=INK)
    d.ellipse((cx + 9, peak - 31, cx + 18, peak - 23), fill=GOLD)
    windows(d, x, top, w, 2, 22, wh=11, ww=8, seed=5)
    d.rectangle((cx - 9, base - 24, cx + 9, base), fill=(34, 28, 40), outline=INK)         # the main door
    d.rectangle((cx - 12, base - 30, cx + 12, base - 25), fill=ROOF, outline=INK)
    d.rectangle((cx - 8, base - 40, cx + 8, base - 31), fill=CREAM, outline=INK)
    d.text((cx - 7, base - 40), "K Y", fill=INK)
    sx = x + 200                                                    # the side door: RECORDS
    d.rectangle((sx - 6, base - 20, sx + 6, base), fill=WOOD_DARK, outline=INK)
    d.ellipse((sx + 2, base - 11, sx + 4, base - 9), fill=GOLD)
    d.rectangle((sx - 25, base - 34, sx + 25, base - 24), fill=CREAM, outline=INK)
    d.text((sx - 22, base - 34), "RECORDS", fill=INK)
    return img


def dormitory() -> Image.Image:
    w, wall, roof = 150, 50, 30
    img, d = canvas(w + 12, wall + roof + 36)
    x, base = 6, wall + roof + 36 - 1
    top = base - wall
    d.rectangle((x, top, x + w, base), fill=WALL, outline=INK)
    d.rectangle((x, top, x + w, top + 3), fill=WALL_DARK)
    peak = top - roof
    d.polygon([(x - 6, top), (x + w // 2, peak), (x + w + 6, top)], fill=ROOF, outline=INK)
    d.polygon([(x - 6, top), (x + w // 2, peak), (x + w // 2, peak + 4), (x - 2, top)], fill=ROOF_LIGHT)
    for wx in range(x + 12, x + w - 14, 18):
        d.rectangle((wx, top + 12, wx + 8, top + 26), fill=GLOW, outline=INK)
        d.line((wx, top + 19, wx + 8, top + 19), fill=INK)
        for bxx in (wx + 2, wx + 4, wx + 6):                                       # iron bars
            d.line((bxx, top + 12, bxx, top + 26), fill=(60, 60, 70))
        if wx == x + 12 + 18 * 2:                                                  # a broken pane
            d.rectangle((wx + 1, top + 13, wx + 7, top + 25), fill=GLASS)
            d.polygon([(wx + 1, top + 13), (wx + 4, top + 18), (wx + 7, top + 14), (wx + 5, top + 21), (wx + 7, top + 25), (wx + 3, top + 22), (wx + 1, top + 25)], fill=(176, 198, 214))
    d.rectangle((x + w // 2 - 8, base - 20, x + w // 2 + 8, base), fill=WOOD_DARK, outline=INK)
    dx = x + w // 2                                                                 # the door: a bolt and a padlock outside, a peephole
    d.rectangle((dx - 10, base - 12, dx + 10, base - 9), fill=STEEL, outline=INK)
    d.rectangle((dx + 6, base - 14, dx + 10, base - 8), fill=GOLD, outline=INK)
    d.ellipse((dx - 2, base - 17, dx + 1, base - 14), fill=INK)
    d.rectangle((x + w // 2 - 16, base - 32, x + w // 2 + 16, base - 22), fill=CREAM, outline=INK)
    d.text((x + w // 2 - 12, base - 33), "DORM", fill=INK)
    d.rectangle((x + w - 24, peak + 8, x + w - 17, peak + 22), fill=STEEL_DARK, outline=INK)
    return img


def watchtower() -> Image.Image:
    """A square stone tower on the school's west end, a lit lookout under a small roof."""
    img, d = canvas(48, 138)
    base = 137
    d.rectangle((9, 50, 39, base), fill=WALL, outline=INK)
    for yy in range(58, base, 14):
        d.line((10, yy, 38, yy), fill=WALL_DARK)
    d.rectangle((3, 36, 45, 50), fill=WALL_DARK, outline=INK)                       # the lookout floor
    d.rectangle((6, 18, 42, 36), fill=(150, 156, 170), outline=INK)
    d.rectangle((10, 22, 38, 32), fill=GLOW, outline=INK)
    for x in (16, 24, 32):
        d.line((x, 22, x, 32), fill=INK)
    d.polygon([(0, 18), (24, 0), (47, 18)], fill=ROOF, outline=INK)
    d.line((24, 0, 24, -1), fill=INK)
    d.rectangle((19, base - 24, 29, base), fill=WOOD_DARK, outline=INK)               # the door at its foot
    d.rectangle((22, 62, 26, 74), fill=GLASS, outline=INK)                            # arrow slit
    d.rectangle((17, base - 14, 31, base - 11), fill=STEEL, outline=INK)                  # bolted from outside
    d.rectangle((28, base - 16, 32, base - 9), fill=GOLD, outline=INK)
    for k in range(4):                                                                # tally scratches on the wall
        d.line((12 + k * 2, 80, 12 + k * 2, 90), fill=WALL_DARK)
    d.line((11, 90, 19, 80), fill=WALL_DARK)
    return img


def palisade(length: int, vertical: bool = False) -> Image.Image:
    """The school's palisade: close-set sharpened stakes taller than a grown man, with a rail of
    iron spikes along the top. Horizontal: `length` wide, 30 high, the stakes' feet on the bottom
    row. Vertical (the west and east sides, seen from above): 8 wide, `length` tall."""
    if not vertical:
        img, d = canvas(length, 30)
        for x in range(0, length, 5):
            top = 4 + (x // 5) % 2
            d.rectangle((x, top, x + 4, 29), fill=WOOD if (x // 5) % 3 else shade(WOOD, -10), outline=INK)
            d.polygon([(x, top), (x + 2, top - 4), (x + 4, top)], fill=WOOD_DARK, outline=INK)
        d.line((0, 10, length, 10), fill=STEEL_DARK, width=2)
        d.line((0, 22, length, 22), fill=WOOD_DARK, width=2)
        return img
    img, d = canvas(8, length)
    d.rectangle((0, 0, 7, length - 1), fill=WOOD_DARK, outline=INK)
    for y in range(0, length, 5):
        d.line((1, y, 6, y), fill=WOOD)
        d.point((3, y + 2), fill=INK)
    d.line((3, 0, 3, length), fill=STEEL_DARK)
    return img


def gate_post() -> Image.Image:
    """One post of the school's gate in the east palisade: a tall squared post with a lamp,
    the gate leaf swung back against the palisade beside it."""
    img, d = canvas(14, 44)
    d.rectangle((3, 6, 10, 43), fill=WOOD_DARK, outline=INK)
    d.rectangle((1, 2, 12, 7), fill=ROOF, outline=INK)
    d.rectangle((5, 0, 8, 3), fill=GLOW, outline=INK)
    d.line((4, 14, 9, 14), fill=STEEL)
    d.line((4, 30, 9, 30), fill=STEEL)
    return img


def shed() -> Image.Image:
    """The drill store: a long low plank shed in the yard, a padlock hanging open on its door."""
    w, wall, roof = 130, 32, 20
    img, d = canvas(w + 12, wall + roof + 4)
    x, base = 6, wall + roof + 3
    top = base - wall
    d.rectangle((x, top, x + w, base), fill=WOOD, outline=INK)
    for gx in range(x + 4, x + w, 8):
        d.line((gx, top + 1, gx, base - 1), fill=WOOD_DARK)
    d.polygon([(x - 5, top), (x + 6, top - roof), (x + w - 6, top - roof), (x + w + 5, top)], fill=ROOF, outline=INK)
    d.line((x + 6, top - roof + 6, x + w - 6, top - roof + 6), fill=ROOF_LIGHT)
    dx = x + 62
    d.rectangle((dx, base - 22, dx + 16, base), fill=WOOD_DARK, outline=INK)
    d.rectangle((dx + 13, base - 13, dx + 16, base - 8), fill=GOLD, outline=INK)
    d.rectangle((dx - 10, top + 2, dx + 26, top + 10), fill=CREAM, outline=INK)
    d.text((dx - 8, top + 1), "STORE", fill=INK)
    return img


def benches() -> Image.Image:
    """Four rows of low children's benches, facing the portrait."""
    img, d = canvas(200, 70)
    for row in range(4):
        y = 6 + row * 16
        for col in range(2):
            x = 2 + col * 104
            d.rectangle((x, y, x + 92, y + 5), fill=WOOD, outline=INK)
            d.rectangle((x, y, x + 92, y + 1), fill=shade(WOOD, 22))
            for lx in (x + 4, x + 86):
                d.line((lx, y + 5, lx, y + 10), fill=WOOD_DARK, width=2)
    return img


def key_board() -> Image.Image:
    """The warden's board by the hall door: three hooks under painted labels, and his duty
    roster pinned below. The DORM key hangs on its hook (the world draws it, key.png, until
    Veki takes it); the STORE key is drawn here; the RECORDS hook is empty."""
    img, d = canvas(92, 54)
    d.rectangle((1, 1, 90, 32), fill=WOOD, outline=INK)
    for k, label in enumerate(("DORM", "STORE", "RECS")):
        x = 3 + k * 30
        d.rectangle((x, 3, x + 28, 12), fill=CREAM, outline=INK)
        text(d, (x + 2, 3), label, INK, 6)
        d.rectangle((x + 13, 15, x + 15, 17), fill=STEEL_DARK)
    d.ellipse((44, 17, 49, 22), outline=INK, fill=STEEL)               # the STORE key
    d.rectangle((46, 22, 47, 29), fill=STEEL, outline=INK)
    d.rectangle((10, 34, 82, 53), fill=CREAM, outline=INK)             # the duty roster
    d.rectangle((10, 34, 82, 38), fill=FLAG)
    for k in range(4):
        d.line((14, 41 + k * 3, 78, 41 + k * 3), fill=(130, 120, 110))
    return img


def key_sprite() -> Image.Image:
    """A big iron key on a ring, for the DORM hook and the night warden's stool."""
    img, d = canvas(8, 14)
    d.ellipse((1, 0, 6, 5), outline=INK, fill=STEEL)
    d.point((3, 2), fill=INK)
    d.rectangle((3, 5, 4, 12), fill=STEEL, outline=INK)
    d.rectangle((4, 10, 6, 11), fill=STEEL_DARK)
    d.rectangle((4, 8, 6, 9), fill=STEEL_DARK)
    return img


def stool() -> Image.Image:
    """The night warden's stool by the dormitory door, a lamp on the floor beside it."""
    img, d = canvas(30, 22)
    d.rectangle((2, 6, 18, 9), fill=WOOD, outline=INK)
    for x in (3, 16):
        d.line((x, 9, x, 21), fill=WOOD_DARK, width=2)
    d.rectangle((22, 12, 28, 21), fill=STEEL_DARK, outline=INK)
    d.rectangle((23, 14, 27, 19), fill=GLOW)
    return img


# ---------- the sea stacks ----------

def sea_stack(w, h, seed) -> Image.Image:
    """A pillar of grey rock standing in the sea, foam round its foot."""
    r = random.Random(seed)
    img, d = canvas(w + 12, h + 8)
    pts = [(4, h + 4)]
    for k in range(1, 6):
        pts.append((4 + int(w * 0.1) + r.randint(0, 5), h + 4 - int(h * k / 6)))
    pts += [(w // 2 + r.randint(-3, 3), 0), (w - 4, 6 + r.randint(0, 5))]
    for k in range(5, 0, -1):
        pts.append((w + 4 - int(w * 0.08) - r.randint(0, 5), h + 4 - int(h * k / 6)))
    pts.append((w + 8, h + 4))
    d.polygon(pts, fill=ROCK, outline=INK)
    d.polygon([pts[0], pts[1], pts[2], pts[3], (w // 2, h // 2), (w // 3, h + 4)], fill=ROCK_LIGHT)
    for yy in range(14, h, 11):
        d.line((8, yy, w, yy + 2), fill=ROCK_DARK)
    d.arc((0, h - 2, w + 10, h + 8), 0, 360, fill=FOAM)
    for x in range(2, w + 8, 5):
        d.point((x, h + 3 + (x % 3)), fill=FOAM)
    return img


# ---------- flora and stones ----------

def pine(seed: int, height: int = 64) -> Image.Image:
    """A wind-bent Scots pine: a thin trunk leaning east and flat tufts of needles streaming east."""
    r = random.Random(seed)
    w = height * 3 // 4 + 16
    img, d = canvas(w, height)
    base = height - 1
    lean = height // 4
    pts = [(8, base), (8 + lean // 4, base - height // 3), (8 + lean // 2, base - height * 2 // 3), (8 + lean, base - height + 12)]
    d.line(pts, fill=INK, width=4)
    d.line(pts, fill=WOOD_DARK, width=2)
    for k in range(4):
        t = 0.38 + k * 0.2
        cy = base - int(height * t) + 4
        cx = 8 + int(lean * t) + 6 + (3 - k) * 2
        rw, rh = 11 + (3 - abs(k - 1)) * 2 + r.randint(0, 2), 5 + r.randint(0, 2)
        d.ellipse((cx - rw, cy - rh, cx + rw, cy + rh), fill=PINE, outline=INK)
        d.ellipse((cx - rw + 3, cy - rh + 1, cx + rw - 5, cy), fill=PINE_LIGHT)
        for q in range(3):
            d.line((cx + r.randint(-rw, rw // 2), cy + rh - 1, cx + r.randint(-rw, rw), cy + rh + 2), fill=PINE)
    d.ellipse((3, base - 3, 15, base), fill=PLATEAU_DARK)
    d.line((8, base - 2, 8, base), fill=WOOD_DARK, width=3)
    return img


def gorse(seed: int) -> Image.Image:
    r = random.Random(seed)
    img, d = canvas(30, 18)
    d.ellipse((1, 4, 28, 17), fill=(54, 84, 60), outline=INK)
    d.ellipse((5, 2, 24, 12), fill=(70, 104, 70))
    for _ in range(16):
        x, y = r.randint(4, 25), r.randint(3, 13)
        d.rectangle((x, y, x + 1, y + 1), fill=GORSE)
    return img


def heather(seed: int) -> Image.Image:
    r = random.Random(seed)
    img, d = canvas(26, 14)
    for k in range(9):
        x = 2 + k * 2 + r.randint(-1, 1)
        h = 5 + r.randint(0, 6)
        d.line((x, 13, x + r.randint(-1, 1), 13 - h), fill=HEATHER if k % 2 else HEATHER_DARK, width=2)
    d.line((0, 13, 25, 13), fill=PLATEAU_DARK)
    return img


def boulder(w: int, h: int, seed: int) -> Image.Image:
    r = random.Random(seed)
    img, d = canvas(w + 4, h + 4)
    pts = [(2, h + 2), (3 + r.randint(0, 3), h // 2 + 2), (w // 4, 4 + r.randint(0, 3)), (w // 2 + 2, 2), (w - 3, 5 + r.randint(0, 4)), (w + 1, h // 2 + 2), (w + 1, h + 2)]
    d.polygon(pts, fill=ROCK, outline=INK)
    d.polygon([pts[0], pts[1], pts[2], pts[3], (w // 2, h // 2 + 2), (w // 3, h + 2)], fill=ROCK_LIGHT)
    d.line((w // 4, h // 2, w // 2 + 4, h // 3 + 1), fill=LICHEN, width=2)
    d.line((w // 2, h - 4, w - 6, h // 2 + 4), fill=ROCK_DARK)
    d.point((w // 3, h // 3), fill=LICHEN)
    return img


def wind_sock() -> Image.Image:
    img, d = canvas(26, 36)
    d.line((3, 35, 3, 2), fill=INK, width=2)
    for k, c in enumerate(((236, 120, 52), CREAM, (236, 120, 52), CREAM)):
        d.rectangle((4 + k * 4, 2 + k // 2, 7 + k * 4, 9 - k), fill=c, outline=INK)
    return img


# ---------- the records room ----------

def cabinet(seed: int) -> Image.Image:
    img, d = canvas(36, 50)
    d.rectangle((1, 4, 34, 49), fill=(96, 100, 112), outline=INK)
    d.rectangle((1, 1, 34, 6), fill=(116, 120, 132), outline=INK)
    for k in range(4):
        y = 9 + k * 10
        d.rectangle((4, y, 31, y + 8), fill=(120, 124, 136), outline=INK)
        d.rectangle((13, y + 2, 22, y + 5), fill=CREAM, outline=INK)
        d.point((17, y + 6), fill=INK)
    return img


def desk() -> Image.Image:
    img, d = canvas(84, 40)
    d.rectangle((2, 12, 81, 20), fill=WOOD, outline=INK)
    d.rectangle((2, 12, 81, 15), fill=shade(WOOD, 22))
    for x in (4, 74):
        d.rectangle((x, 20, x + 5, 39), fill=WOOD_DARK, outline=INK)
    d.rectangle((24, 20, 58, 34), fill=WOOD_DARK, outline=INK)
    d.rectangle((38, 24, 44, 26), fill=GOLD)
    d.rectangle((8, 4, 20, 12), fill=CREAM, outline=INK)                              # an open ledger
    d.line((14, 4, 14, 12), fill=INK)
    d.rectangle((64, 2, 66, 12), fill=STEEL_DARK)                                       # a lamp
    d.polygon([(60, 2), (70, 2), (67, 0), (63, 0)], fill=GLOW, outline=INK)
    return img


def letters_pile() -> Image.Image:
    """The tray of unsent letters on the desk: a stack of folded envelopes with red HELD stamps,
    on a shallow wooden tray with OUT on the front."""
    r = random.Random(31)
    img, d = canvas(40, 26)
    d.rectangle((1, 14, 38, 24), fill=WOOD, outline=INK)
    d.rectangle((13, 16, 26, 22), fill=CREAM, outline=INK)
    d.text((15, 14), "OUT", fill=INK)
    for k in range(12):
        x = 3 + r.randint(0, 22)
        y = 8 - (k // 3) * 2 + r.randint(0, 2)
        d.rectangle((x, y, x + 13, y + 8), fill=mix(CREAM, (255, 255, 255), r.random() * .4), outline=INK)
        d.line((x, y, x + 6, y + 4, x + 13, y), fill=(190, 180, 160))
        if k % 3 == 0:
            d.rectangle((x + 8, y + 4, x + 11, y + 7), fill=FLAG)
    return img


def stove() -> Image.Image:
    img, d = canvas(24, 36)
    d.rectangle((2, 8, 21, 35), fill=(60, 58, 68), outline=INK)
    d.rectangle((6, 20, 17, 30), fill=(30, 28, 34), outline=INK)
    d.rectangle((8, 24, 15, 29), fill=GLOW)
    d.rectangle((9, 0, 14, 10), fill=STEEL_DARK, outline=INK)
    return img


def sacks() -> Image.Image:
    img, d = canvas(40, 26)
    for x, y in ((2, 8), (18, 10), (10, 0)):
        d.ellipse((x, y, x + 20, y + 16), fill=(176, 160, 124), outline=INK)
        d.line((x + 6, y + 3, x + 14, y + 3), fill=INK)
    return img


# ---------- the school's props: how it was run ----------

def bench_overturned() -> Image.Image:
    """A long bench on its back, its legs in the air."""
    img, d = canvas(46, 20)
    d.rectangle((2, 12, 43, 17), fill=WOOD, outline=INK)
    d.rectangle((2, 12, 43, 13), fill=shade(WOOD, 22))
    for x in (6, 36):
        d.line((x, 12, x - 2, 2), fill=INK, width=3)
        d.line((x, 12, x - 2, 2), fill=WOOD_DARK, width=1)
    d.line((4, 6, 38, 5), fill=WOOD_DARK, width=2)
    return img


def shoe() -> Image.Image:
    img, d = canvas(9, 6)
    d.rectangle((0, 1, 7, 4), fill=(70, 56, 52), outline=INK)
    d.rectangle((0, 4, 8, 5), fill=INK)
    d.point((5, 2), fill=(150, 150, 156))
    return img


def lesson_board() -> Image.Image:
    """A chalkboard on an easel: the lesson's question and its answer."""
    img, d = canvas(64, 58)
    d.line((12, 57, 26, 38), fill=WOOD_DARK, width=2)
    d.line((52, 57, 38, 38), fill=WOOD_DARK, width=2)
    d.rectangle((2, 2, 61, 40), fill=WOOD, outline=INK)
    d.rectangle((5, 5, 58, 37), fill=(38, 62, 54), outline=INK)
    text(d, (8, 5), "WHO FEEDS", (230, 232, 226), 8)
    text(d, (8, 14), "YOU?", (230, 232, 226), 8)
    text(d, (8, 25), "BREECIA.", (236, 200, 120), 8)
    return img


def drill_board() -> Image.Image:
    """The marching orders, pinned on a board at the yard's gate."""
    img, d = canvas(60, 58)
    d.rectangle((8, 42, 12, 57), fill=WOOD_DARK, outline=INK)
    d.rectangle((47, 42, 51, 57), fill=WOOD_DARK, outline=INK)
    d.rectangle((1, 1, 58, 45), fill=CREAM, outline=INK)
    d.rectangle((1, 1, 58, 11), fill=FLAG, outline=INK)
    text(d, (11, 1), "ORDERS", CREAM, 9)
    for k, line in enumerate(("1 RISE", "2 DRILL", "3 EAT", "4 HUSH")):
        text(d, (5, 12 + k * 8), line, INK, 8)
    return img


def spear_rack() -> Image.Image:
    """Child-sized wooden practice spears and round shields on a rack."""
    img, d = canvas(60, 44)
    d.rectangle((2, 12, 5, 43), fill=WOOD_DARK, outline=INK)
    d.rectangle((54, 12, 57, 43), fill=WOOD_DARK, outline=INK)
    d.rectangle((2, 14, 57, 17), fill=WOOD, outline=INK)
    d.rectangle((2, 30, 57, 33), fill=WOOD, outline=INK)
    for k in range(6):
        x = 9 + k * 8
        d.line((x, 5, x + 1, 32), fill=WOOD, width=2)
        d.polygon([(x - 1, 6), (x + 1, 0), (x + 3, 6)], fill=STEEL, outline=INK)
    for k in range(3):
        cx = 14 + k * 16
        d.ellipse((cx - 7, 34, cx + 7, 44), fill=WOOD, outline=INK)
        d.ellipse((cx - 2, 37, cx + 2, 41), fill=FLAG, outline=INK)
    return img


def uniform_rail() -> Image.Image:
    """A rail of small grey jackets, each with the red phoenix badge."""
    img, d = canvas(64, 44)
    d.rectangle((2, 4, 5, 43), fill=WOOD_DARK, outline=INK)
    d.rectangle((58, 4, 61, 43), fill=WOOD_DARK, outline=INK)
    d.rectangle((2, 4, 61, 6), fill=WOOD, outline=INK)
    for k in range(5):
        cx = 12 + k * 10
        d.polygon([(cx - 5, 8), (cx + 5, 8), (cx + 6, 28), (cx - 6, 28)], fill=(96, 102, 120), outline=INK)
        d.line((cx, 8, cx, 28), fill=INK)
        d.rectangle((cx + 1, 12, cx + 3, 14), fill=FLAG)
        d.rectangle((cx - 4, 28, cx - 1, 38), fill=(54, 56, 68), outline=INK)
        d.rectangle((cx + 1, 28, cx + 4, 38), fill=(54, 56, 68), outline=INK)
    return img


def straw_target(seed: int) -> Image.Image:
    """A round straw target on a tripod, arrows in it."""
    r = random.Random(seed)
    img, d = canvas(34, 46)
    d.line((17, 20, 6, 45), fill=INK, width=3)
    d.line((17, 20, 28, 45), fill=INK, width=3)
    d.line((17, 20, 17, 45), fill=WOOD_DARK, width=2)
    d.ellipse((2, 2, 31, 31), fill=(206, 176, 92), outline=INK)
    d.ellipse((7, 7, 26, 26), fill=(176, 140, 70), outline=INK)
    d.ellipse((12, 12, 21, 21), fill=FLAG, outline=INK)
    for k in range(4):
        x, y = r.randint(8, 25), r.randint(8, 25)
        d.line((x, y, x - 7, y - 4), fill=WOOD_DARK, width=1)
        d.line((x - 7, y - 4, x - 9, y - 7), fill=CREAM)
        d.line((x - 7, y - 4, x - 10, y - 3), fill=CREAM)
    return img


# ---------- the dormitory room ----------

def cubicle() -> Image.Image:
    """A narrow cell in the dormitory: a barred front, an iron cot and a bucket inside, a
    solid door with a peephole, bolted from the outside."""
    img, d = canvas(62, 58)
    d.rectangle((0, 0, 61, 57), fill=(44, 42, 52), outline=INK)
    d.rectangle((3, 4, 33, 52), fill=(30, 28, 38))
    d.rectangle((6, 34, 30, 40), fill=(90, 92, 104), outline=INK)                       # the cot
    d.rectangle((6, 30, 12, 34), fill=CREAM, outline=INK)                              # its pillow
    d.rectangle((13, 32, 30, 38), fill=(104, 108, 122), outline=INK)                   # a grey blanket
    d.line((7, 40, 7, 48), fill=STEEL_DARK)
    d.line((29, 40, 29, 48), fill=STEEL_DARK)
    d.rectangle((24, 44, 31, 51), fill=STEEL_DARK, outline=INK)                         # the bucket
    for x in range(4, 33, 5):                                                          # bars
        d.line((x, 3, x, 53), fill=STEEL)
    d.line((3, 3, 33, 3), fill=STEEL_DARK, width=2)
    d.line((3, 53, 33, 53), fill=STEEL_DARK, width=2)
    d.rectangle((36, 3, 58, 55), fill=WOOD_DARK, outline=INK)                           # the door
    d.ellipse((44, 12, 50, 18), fill=INK, outline=STEEL)                                # the peephole
    d.rectangle((38, 30, 58, 34), fill=STEEL, outline=INK)                              # the bolt, outside
    d.rectangle((52, 34, 57, 42), fill=GOLD, outline=INK)
    return img


def quiet_door() -> Image.Image:
    """The quiet room: a heavy riveted door with a hatch, two bolts and a padlock."""
    img, d = canvas(50, 62)
    d.rectangle((0, 0, 49, 61), fill=(44, 42, 52), outline=INK)
    d.rectangle((5, 8, 44, 61), fill=(86, 88, 100), outline=INK)
    for y in range(14, 60, 10):
        for x in (9, 40):
            d.point((x, y), fill=INK)
    d.rectangle((17, 14, 32, 22), fill=INK, outline=STEEL)                              # the hatch
    for x in (21, 25, 29):
        d.line((x, 15, x, 21), fill=STEEL)
    for y in (32, 46):
        d.rectangle((5, y, 44, y + 3), fill=STEEL, outline=INK)
    d.rectangle((38, 36, 43, 46), fill=GOLD, outline=INK)
    d.rectangle((9, 0, 40, 7), fill=CREAM, outline=INK)
    text(d, (11, -1), "QUIET", INK, 8)
    return img


def graffiti_wall() -> Image.Image:
    """A bare plaster partition, scratched over by the children."""
    img, d = canvas(100, 62)
    d.rectangle((0, 0, 99, 61), fill=(166, 160, 150), outline=INK)
    d.rectangle((0, 56, 99, 61), fill=(122, 118, 112), outline=INK)
    scratch = (96, 90, 84)
    chalk = (236, 232, 220)
    text(d, (5, 3), "I WANT", scratch, 9)
    text(d, (5, 13), "TO GO HOME", scratch, 9)
    for row in range(3):                                                               # days, in fives
        for g in range(4):
            gx, gy = 6 + g * 12, 28 + row * 9
            for k in range(4):
                d.line((gx + k * 2, gy, gx + k * 2, gy + 6), fill=scratch)
            d.line((gx - 1, gy + 5, gx + 7, gy + 1), fill=scratch)
    hx, hy = 62, 28                                                                    # a house, and a mother
    d.rectangle((hx, hy + 8, hx + 14, hy + 22), outline=chalk)
    d.polygon([(hx - 2, hy + 8), (hx + 7, hy), (hx + 16, hy + 8)], outline=chalk)
    d.rectangle((hx + 5, hy + 14, hx + 9, hy + 22), outline=chalk)
    mx = hx + 24
    d.ellipse((mx, hy + 6, mx + 6, hy + 12), outline=chalk)
    d.polygon([(mx + 3, hy + 12), (mx - 3, hy + 24), (mx + 9, hy + 24)], outline=chalk)
    d.line((mx + 8, hy + 16, mx + 14, hy + 12), fill=chalk)
    for k, (nx, ny, nw) in enumerate(((62, 4, 18), (62, 12, 14), (62, 20, 20))):       # names, crossed out
        d.line((nx, ny + 4, nx + nw, ny + 4), fill=scratch)
        d.line((nx, ny + 1, nx + nw, ny + 7), fill=scratch)
    return img


def ledger_stand() -> Image.Image:
    """A lectern with the punishment ledger open on it: columns of names, red entries."""
    img, d = canvas(44, 52)
    d.rectangle((18, 22, 26, 51), fill=WOOD_DARK, outline=INK)
    d.rectangle((10, 48, 34, 51), fill=WOOD_DARK, outline=INK)
    d.polygon([(2, 10), (42, 10), (44, 22), (0, 22)], fill=WOOD, outline=INK)
    d.rectangle((4, 2, 21, 20), fill=CREAM, outline=INK)
    d.rectangle((22, 2, 39, 20), fill=CREAM, outline=INK)
    for k in range(5):
        d.line((6, 5 + k * 3, 19, 5 + k * 3), fill=(120, 110, 100))
        d.line((24, 5 + k * 3, 37, 5 + k * 3), fill=(120, 110, 100))
        d.rectangle((31, 5 + k * 3, 37, 6 + k * 3), fill=FLAG)
    d.line((21, 2, 21, 20), fill=INK)
    return img


def icon_letters() -> Image.Image:
    img, d = canvas(16, 16)
    for x, y, c in ((2, 6, (222, 212, 188)), (3, 4, (236, 228, 206)), (1, 8, (210, 200, 176))):
        d.rectangle((x, y, x + 11, y + 7), fill=c, outline=INK)
        d.line((x, y, x + 5, y + 4, x + 11, y), fill=(160, 150, 130))
    d.rectangle((9, 6, 12, 9), fill=FLAG, outline=INK)
    d.line((2, 14, 13, 14), fill=WOOD_DARK)
    return img


def icon_transfer_list() -> Image.Image:
    """The transfer records: a long sheet of names with a red seal."""
    img, d = canvas(16, 16)
    d.rectangle((3, 1, 12, 14), fill=(236, 228, 206), outline=INK)
    for y in (4, 6, 8, 10):
        d.line((5, y, 10, y), fill=(130, 120, 110))
    d.ellipse((8, 10, 13, 15), fill=FLAG, outline=INK)
    d.point((10, 12), fill=GOLD)
    return img


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    letters_pile().save(OUT / "letters_pile.png")
    key_sprite().save(OUT / "key.png")
    icon_letters().save(ROOT / "assets/art/items/ky_letters.png")
    icon_transfer_list().save(ROOT / "assets/art/items/ky_transfer_list.png")
    print("Skrapa sprites written to", OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
