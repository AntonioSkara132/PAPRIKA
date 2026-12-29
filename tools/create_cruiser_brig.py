#!/usr/bin/env python3
"""The brig aboard Greblo's cruiser, where the Lastans are held after Dijkhaven.

A cruiser is the second largest Republic warship (escort, battleship, cruiser, flagship), so it
is drawn with the flagship's plates, lamps and navy and gold (tools/create_armoury_gpt_concept.py),
but smaller and plainer, with portholes on the outer wall.

Left: the cell, barred along its front, two bunks against the hull. Next to it the guards'
alcove with the locker that holds the Lastans' weapons. Right: the interrogation room, a table
with a lamp, a chair on each side, Sevina's papers and a cabinet. Below runs the corridor.
One pixel per game pixel. room() is the floor and walls; props() are the pieces that draw over
whoever stands behind them; floor_mask() is where people can stand.
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw

import create_armoury_gpt_concept as ar
from create_armoury_gpt_concept import (INK, NAVY, BLUE, DEEP, GOLD, BRASS, LIGHT, WHITE, SOOT, SHADE, SEAM, IRON, STEEL,
                                         TIN, SILVER, WINE, RED, GREEN, IVORY, BROWN, WOOD, TAN, SAND, LEATHER)

OUT = Path(__file__).resolve().parents[1] / 'art/concepts'
W, H = 560, 300
WALL = 64          # the floor starts under the hull wall
CELL = (16, 228)   # the cell's x range; its bars stand at y BARS
BARS = 186
OFFICE = (312, 544)
FRONT = 186        # the interrogation room's low front wall
DOOR = (404, 444)  # the gap in it
ALCOVE = (240, 300)
CELL_DOOR = (154, BARS-6, 190, BARS+10)
TABLE = (372, 100, 488, 124)


def plates(l, t, r, b, plate=ar.IRON, seam=SEAM):
    box(l, t, r, b, seam)
    for y in range(t+2, b, 16):
        for x in range(l+4+(y // 16 % 2)*11, r, 24):
            box(x, y, min(x+22, r), min(y+14, b), plate)
            ar.dot(x+2, y+2, STEEL)


def box(l, t, r, b, color, edge=None):
    ar.box(l, t, r, b, color, edge)


def porthole(x, y):
    ar.disc(x, y, 9, INK)
    ar.disc(x, y, 8, BRASS, INK)
    ar.disc(x, y, 6, DEEP, INK)
    for i, j in ((-2, -3), (3, 1), (-1, 3)):
        ar.dot(x+i, y+j, WHITE if i > 0 else LIGHT)
    ar.line(BLUE, (x-4, y-1), (x-1, y-4))
    for a, b in ((0, -8), (8, 0), (0, 8), (-8, 0)):
        ar.disc(x+a, y+b, 1, GOLD)


def plaque(x, y):
    # The Republic's mark over the table: a gold star on navy, in a brass frame.
    ar.plate(x-17, y-15, x+17, y+15, 5, BRASS)
    ar.plate(x-14, y-12, x+14, y+12, 4, NAVY, BRASS)
    pts = []
    for k in range(10):
        a = -math.pi/2 + k*math.pi/5
        r = 9 if k % 2 == 0 else 4
        pts.append((x + r*math.cos(a), y + r*math.sin(a)))
    ar.poly(GOLD, *pts, edge=INK)
    ar.dot(x, y-5, LIGHT)


def hull():
    ar.block(9, 2, W-10, WALL-3, 6, BLUE, NAVY)
    ar.line(GOLD, (12, 9), (W-13, 9))
    ar.block(9, WALL-10, W-10, WALL-1, 3, BLUE, DEEP)
    ar.line(BRASS, (11, WALL-5), (W-12, WALL-5))
    for x in (60, 160, 268):
        porthole(x, 30)
    for x in (110, 214, 330, 534):
        ar.block(x-5, 4, x+5, WALL, 5, STEEL, DEEP)
        ar.lamp(x, 30)
    plaque(430, 32)
    # A noticeboard of orders beside it.
    ar.block(476, 16, 520, 48, 3, TIN, IRON)
    for i, j, c in ((480, 22, IVORY), (494, 20, WHITE), (507, 24, IVORY), (484, 34, WHITE), (500, 33, IVORY)):
        box(i, j, i+10, j+11, c, INK)
        ar.line(TIN, (i+2, j+4), (i+8, j+4))
        ar.line(TIN, (i+2, j+7), (i+7, j+7))
        ar.dot(i+5, j+1, RED)


def sides():
    for x in (0, W-16):
        ar.block(x, 5, x+15, H-13, H-30, NAVY, DEEP)
        i = x+2 if x else x+13
        ar.line(BRASS, (i, 5), (i, H-24))
        for y in range(20, H-30, 24):
            ar.line(DEEP, (x+1, y), (x+14, y))
    ar.block(10, H-14, W-11, H-2, 5, BLUE, NAVY)
    ar.line(GOLD, (11, H-7), (W-12, H-7))


def bunk(x, y):
    box(x+2, y+4, x+74, y+30, SHADE)
    ar.block(x, y, x+72, y+26, 14, TIN, IRON)
    box(x+3, y+3, x+69, y+13, NAVY, INK)
    box(x+4, y+4, x+68, y+6, BLUE)
    ar.plate(x+5, y+3, x+21, y+12, 3, IVORY)
    ar.line(TIN, (x+24, y+9), (x+66, y+9))
    for i in (x+1, x+68):
        box(i, y+14, i+3, y+26, STEEL, INK)


def bucket(x, y):
    ar.oval(x, y+7, 7, 3, SHADE)
    box(x-6, y-6, x+6, y+6, TIN, INK)
    ar.oval(x, y-6, 6, 2, SOOT, INK)
    ar.line(SILVER, (x-4, y-3), (x-4, y+4))
    ar.line(STEEL, (x-6, y-6), (x, y-11), (x+6, y-6))


def drain(x, y):
    box(x-8, y-4, x+8, y+4, SOOT, IRON)
    for i in range(x-6, x+7, 3):
        ar.line(INK, (i, y-3), (i, y+3))


def cell_floor():
    plates(CELL[0], WALL, CELL[1], BARS, SHADE, SOOT)
    drain(120, 150)
    for x, y in ((40, 118), (182, 160), (96, 172)):
        ar.line(SEAM, (x, y), (x+7, y-3))
    bunk(22, WALL+2)
    bunk(134, WALL+2)
    bucket(210, 104)
    # Scratched days on the partition.
    for k in range(7):
        ar.line(SILVER, (222-k*2, 132), (222-k*2, 138))
    ar.line(SILVER, (209, 137), (223, 131))


def partition(l, r, t, b):
    """A steel wall seen from above: its top face runs into the room."""
    box(l+2, t+4, r+2, b+4, SHADE)
    ar.block(l, t, r, b, b-t-12, STEEL, IRON)
    ar.line(TIN, (l+1, t+1), (l+1, b-13))
    for y in range(t+14, b-14, 20):
        ar.dot(l+3, y, SILVER)
        ar.dot(r-3, y, SILVER)


def locker(x, y):
    # Where Greblo's men lock the Lastans' weapons: a sword hilt and bow tip show through the grille.
    ar.block(x, y, x+44, y+40, 6, TIN, NAVY)
    box(x+4, y+10, x+40, y+36, DEEP, INK)
    for i in range(x+6, x+40, 4):
        ar.line(IRON, (i, y+11), (i, y+35))
    ar.line(SILVER, (x+12, y+14), (x+12, y+33), width=2)
    box(x+9, y+28, x+15, y+29, GOLD)
    ar.line(WOOD, (x+28, y+12), (x+33, y+34), width=2)
    box(x+19, y+20, x+25, y+26, BRASS, INK)
    ar.dot(x+22, y+23, INK)


def interrogation_floor():
    plates(OFFICE[0], WALL, OFFICE[1], FRONT, ar.IRON, SEAM)
    # A worn navy runner from the door to the table.
    box(DOOR[0]+2, TABLE[3]+4, DOOR[1]-2, FRONT, NAVY, DEEP)
    for y in range(TABLE[3]+8, FRONT, 6):
        ar.line(BLUE, (DOOR[0]+5, y), (DOOR[1]-5, y))
    ar.line(GOLD, (DOOR[0]+3, TABLE[3]+4), (DOOR[0]+3, FRONT))
    ar.line(GOLD, (DOOR[1]-3, TABLE[3]+4), (DOOR[1]-3, FRONT))


def corridor():
    plates(CELL[0], BARS, W-17, H-14)
    ar.stripes(CELL[0], BARS+2, W-17, 4)
    for x in range(30, W-30, 64):
        ar.dot(x, 250, GOLD)
    ar.oil(120, 254)
    ar.oil(470, 236)


# Floor pieces of the corridor nobody can stand on (l, t, r, b).
CORRIDOR_BLOCKS = [(250, 212, 304, 236), (24, 232, 92, 262), (170, 252, 196, 270), (16, 270, W-17, H-14),
                   (W-60, 196, W-17, 206)]


def desk(x, y):
    # The guards' desk: a logbook, a mug and the cell keys (CruiserEscape: the cuff keys are Greblo's).
    box(x+3, y+6, x+56, y+28, SHADE)
    ar.block(x, y, x+53, y+22, 10, BLUE, NAVY)
    ar.line(GOLD, (x+1, y+16), (x+52, y+16))
    box(x+6, y+2, x+22, y+9, IVORY, INK)
    ar.line(INK, (x+14, y+2), (x+14, y+9))
    ar.line(TIN, (x+8, y+5), (x+12, y+5))
    ar.disc(x+30, y+5, 3, WHITE, INK)
    ar.dot(x+30, y+5, BROWN)
    for i in range(3):
        ar.line(BRASS, (x+40+i*3, y+3), (x+40+i*3, y+8))
    ar.disc(x+43, y+3, 3, None, GOLD)
    ar.oval(x+27, y+32, 9, 3, SHADE)
    ar.block(x+19, y+24, x+35, y+31, 3, NAVY, DEEP)


def tank(x, y):
    ar.oval(x, y+8, 13, 4, SHADE)
    box(x-11, y-10, x+11, y+8, STEEL, INK)
    ar.line(SILVER, (x-8, y-9), (x-8, y+7))
    ar.oval(x, y-10, 11, 4, TIN, INK)
    ar.oval(x, y-10, 6, 2, IRON, INK)
    for j in (y-4, y+3):
        ar.line(BRASS, (x-11, j), (x+11, j))
    box(x+11, y+1, x+14, y+3, BRASS, INK)


def pipes():
    l, r = CELL[0], W-17
    for j, c in ((272, IRON), (277, STEEL), (282, TIN)):
        ar.line(INK, (l, j), (r, j), width=5)
        ar.line(c, (l, j), (r, j), width=3)
        ar.line(SILVER, (l, j-1), (r, j-1))
    for x in (92, 248, 404):
        ar.block(x-3, 268, x+3, 287, 2, BRASS, INK)
    for x in (150, 352):
        ar.disc(x, 276, 6, WINE, INK)
        ar.disc(x, 276, 4, RED)
        ar.line(INK, (x-4, 276), (x+4, 276))
        ar.line(INK, (x, 272), (x, 280))


def way_out():
    # The door further into the cruiser, at the corridor's east end.
    x = W-16
    box(x, 208, W-1, 262, INK)
    ar.plate(x+1, 210, W-2, 260, 3, DEEP, BRASS)
    for j in range(214, 258, 6):
        ar.line(IRON, (x+3, j), (W-4, j))
    for j, c in ((204, GREEN), (264, RED)):
        box(x+4, j, x+10, j+3, c, INK)
    ar.stripes(W-58, 198, W-18, 5)
    ar.stripes(x-14, 210, x-2, 5)


def crates():
    ar.case(30, 238, True)
    ar.case(60, 242)
    ar.case(40, 226)


def table():
    l, t, r, b = TABLE
    s = Image.new('RGBA', (r-l+6, b-t+18), (0, 0, 0, 0))
    with drawing(s, -l, -t+10):
        box(l+2, t+4, r+4, b+6, SHADE)
        for i in (l+3, r-9):
            box(i, t+10, i+6, b+4, IRON, INK)
        ar.block(l, t, r, b-4, 14, TAN, WOOD)
        ar.line(SAND, (l+1, t+1), (r-1, t+1))
        # Papers, a pen, a lamp, and the Lastans' wanted sheets.
        for i, j, c in ((l+12, t+3, IVORY), (l+28, t+5, WHITE), (r-38, t+4, IVORY)):
            box(i, j, i+12, j+8, c, INK)
            ar.line(TIN, (i+2, j+3), (i+9, j+3))
            ar.dot(i+3, j+5, RED)
        ar.line(INK, (l+48, t+10), (l+58, t+6))
        ar.dot(l+58, t+6, GOLD)
        x = (l+r)//2 + 8
        ar.disc(x, t-6, 6, BRASS, INK)
        ar.disc(x, t-7, 4, GOLD)
        ar.dot(x-1, t-8, LIGHT)
        box(x-1, t-1, x+1, t+6, BRASS, INK)
        ar.oval(x, t+7, 6, 2, BRASS, INK)
    return s


class drawing:
    """Draw with the armoury's helpers onto `image`, shifted by (dx, dy)."""

    def __init__(self, image, dx=0, dy=0):
        self.image, self.dx, self.dy = image, dx, dy

    def __enter__(self):
        self.saved = getattr(ar, "d", None)
        base = ImageDraw.Draw(self.image)
        dx, dy = self.dx, self.dy

        class Shifted:
            def rectangle(self, xy, fill=None, outline=None, width=1):
                l, t, r, b = xy
                base.rectangle((l+dx, t+dy, r+dx, b+dy), fill, outline, width)

            def point(self, xy, fill=None):
                base.point((xy[0]+dx, xy[1]+dy), fill)

            def line(self, xy, fill=None, width=0, joint=None):
                base.line([(x+dx, y+dy) for x, y in xy], fill, width, joint)

            def ellipse(self, xy, fill=None, outline=None, width=1):
                l, t, r, b = xy
                base.ellipse((l+dx, t+dy, r+dx, b+dy), fill, outline, width)

            def polygon(self, xy, fill=None, outline=None, width=1):
                base.polygon([(x+dx, y+dy) for x, y in xy], fill, outline, width)

        ar.d = Shifted()
        return self

    def __exit__(self, *_):
        ar.d = self.saved


def chair(x, y, back_up):
    s = Image.new('RGBA', (22, 30), (0, 0, 0, 0))
    with drawing(s, -x+11, -y+26):
        ar.oval(x, y+1, 9, 3, SHADE)
        for i in (x-8, x+6):
            box(i, y-8, i+2, y, IRON, INK)
        ar.block(x-9, y-14, x+9, y-6, 4, NAVY, DEEP)
        if back_up:
            ar.block(x-9, y-26, x+9, y-14, 3, BLUE, NAVY)
            ar.line(GOLD, (x-7, y-22), (x+7, y-22))
        else:
            ar.block(x-9, y-12, x+9, y-6, 2, BLUE, NAVY)
    return s


def cabinet():
    s = Image.new('RGBA', (34, 52), (0, 0, 0, 0))
    with drawing(s, 0, 0):
        ar.block(0, 0, 31, 49, 6, TIN, NAVY)
        for j in (10, 23, 36):
            box(3, j, 28, j+10, DEEP, INK)
            box(12, j+4, 19, j+6, BRASS, INK)
            box(5, j+2, 9, j+5, IVORY)
    return s


def bars():
    """The front of the cell, with its door: drawn over whoever stands behind it."""
    l, r = CELL
    top = BARS - 36
    s = Image.new('RGBA', (r-l+14, 42), (0, 0, 0, 0))
    with drawing(s, -l, -top):
        for i in range(l+4, r, 7):
            ar.line(INK, (i, top+2), (i, BARS+2), width=3)
            ar.line(STEEL, (i, top+2), (i, BARS+1))
            ar.dot(i, top+4, SILVER)
        for j in (top, BARS-12, BARS):
            ar.block(l, j, r+12, j+4, 1, TIN, IRON)
        for i in (l, r):
            ar.block(i, top-2, i+8, BARS+5, 3, SILVER, IRON)
        # The door: hinges, a lock plate and the Old Republic's cuff mark.
        box(150, top+4, 152, BARS, BRASS, INK)
        box(192, top+4, 194, BARS, BRASS, INK)
        ar.block(176, BARS-24, 190, BARS-10, 2, GOLD, BRASS)
        ar.disc(183, BARS-15, 2, INK)
    return s, top


def front_wall():
    """The interrogation room's low front wall, either side of its door."""
    l, r = OFFICE
    s = Image.new('RGBA', (r-l+14, 26), (0, 0, 0, 0))
    with drawing(s, -l+6, -FRONT+20):
        for a, b in ((l-6, DOOR[0]), (DOOR[1], r)):
            ar.block(a, FRONT-14, b, FRONT+4, 6, STEEL, NAVY)
            ar.line(GOLD, (a+1, FRONT-3), (b-1, FRONT-3))
        for x in (DOOR[0]-4, DOOR[1]):
            ar.block(x, FRONT-18, x+4, FRONT+4, 3, SILVER, IRON)
    return s


def room():
    img = Image.new('RGB', (W, H), INK)
    ar.d = ImageDraw.Draw(img)
    corridor()
    cell_floor()
    interrogation_floor()
    box(ALCOVE[0], WALL, ALCOVE[1], BARS, SEAM)
    ar.grating(ALCOVE[0]+6, WALL+30, ALCOVE[1]-6, WALL+90)
    desk(250, 212)
    crates()
    tank(183, 260)
    pipes()
    hull()
    locker(ALCOVE[0]+8, WALL-6)
    partition(CELL[1], ALCOVE[0], WALL-6, BARS+6)
    partition(ALCOVE[1], OFFICE[0], WALL-6, FRONT+6)
    sides()
    way_out()
    ar.snap(img)
    return img.convert('RGBA')


def props():
    """[foot_y, sprite, left_x, solid_height] for build_dijkhaven_world.py."""
    s, top = bars()
    out = [[BARS+6, s, CELL[0], 0], [FRONT+6, front_wall(), OFFICE[0]-6, 0]]
    t = table()
    out.append([TABLE[3]+8, t, TABLE[0], 18])
    out.append([100, chair(430, 96, True), 419, 4])
    out.append([154, chair(430, 150, False), 419, 0])
    out.append([WALL+50, cabinet(), 500, 14])
    return out


def floor_mask():
    mask = Image.new('L', (W, H), 0)
    d = ImageDraw.Draw(mask)
    d.rectangle((CELL[0]+6, WALL+30, CELL[1]-4, BARS-2), fill=255)     # the cell, under the bunks
    d.rectangle((CELL[0]+6, BARS+8, W-22, H-18), fill=255)             # the corridor
    # The cell door's gap. The game shuts it with a blocker while the door is locked
    # (CruiserBrig), so that the cell stays joined to the rest for the map builder.
    d.rectangle(CELL_DOOR, fill=255)
    d.rectangle((ALCOVE[0]+4, WALL+44, ALCOVE[1]-4, BARS+8), fill=255)  # the guards' alcove
    d.rectangle((OFFICE[0]+4, WALL+4, OFFICE[1]-4, FRONT-16), fill=255)  # the interrogation room
    d.rectangle((DOOR[0]+2, FRONT-16, DOOR[1]-2, BARS+8), fill=255)    # its door
    d.rectangle((W-22, 214, W-6, 256), fill=255)                         # the door out
    for blocked in CORRIDOR_BLOCKS:
        d.rectangle(blocked, fill=0)
    return mask


def main():
    img = room()
    for foot, s, x, _ in sorted(props(), key=lambda p: p[0]):
        img.alpha_composite(s, (x, foot - s.height))
    img.save(OUT / 'cruiser_brig_concept.png')
    img.resize((2*W, 2*H), Image.Resampling.NEAREST).save(OUT / 'cruiser_brig_concept_x2.png')


if __name__ == '__main__':
    main()
