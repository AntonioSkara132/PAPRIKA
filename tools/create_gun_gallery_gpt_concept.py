#!/usr/bin/env python3
"""The Gun Gallery aboard Sevina's flagship. Render at one pixel per game pixel."""

from pathlib import Path

from PIL import Image, ImageDraw


OUT = Path(__file__).resolve().parents[1] / 'art/concepts'
W, H = 640, 260
# Embedded copy of game_palette.txt so the concept can be regenerated alone.
PALETTE = [bytes.fromhex(s) for s in '''
1c1730 2c345c 465284 1e2240 f6c840 b28022 fffade f6f4ec
3a5460 7a5a56 423840 963e30 221c28 684e4e 4a4048 986c64
2e8464 704f4a 77574f 221c26 c8a292 8e625c 565052 422c2e
5c3e3c 694844 164838 543626 604c50 287a5c 54484c a2766c
6d4d48 845a54 646874 61423e 422c2b 442d2c 368e6c 247056
821a20 545862 80848c 7a4842 6e403c 664642 ba5a42 3c3238
584042 362e40 76544e eee6da 966846 969aa6 682822 7a5034
464250 b04234 9e342c 8a5e3e 9c928a 6e4c47 8e847e 5f403c
'''.split()]
PALETTE = [tuple(c) for c in PALETTE]
INK, NAVY, BLUE, DEEP, GOLD, BRASS, LIGHT, WHITE = PALETTE[:8]
SOOT, SHADE, SEAM, IRON, STEEL, TIN, SILVER = [PALETTE[i] for i in (12, 49, 56, 41, 34, 42, 53)]
WINE, RED, CORAL, GREEN, IVORY = [PALETTE[i] for i in (40, 57, 46, 38, 51)]
BROWN, WOOD, TAN, SAND, LEATHER, RUST = [PALETTE[i] for i in (27, 55, 52, 20, 9, 54)]
GUNS = (104, 248, 392, 536)
img = Image.new('RGB', (W, H), INK)
d = ImageDraw.Draw(img)


def box(l, t, r, b, color, edge=None):
    d.rectangle((l, t, r, b), color, edge)


def dot(x, y, color):
    d.point((x, y), color)


def line(color, *pts, width=1):
    d.line(pts, color, width, joint='curve')


def oval(x, y, rx, ry, color, edge=None):
    d.ellipse((x-rx, y-ry, x+rx, y+ry), color, edge)


def disc(x, y, r, color, edge=None):
    oval(x, y, r, r, color, edge)


def poly(color, *pts, edge=None):
    d.polygon(pts, color, edge)


def plate(l, t, r, b, cut, color, edge=INK):
    poly(color, (l+cut, t), (r-cut, t), (r, t+cut), (r, b-cut),
         (r-cut, b), (l+cut, b), (l, b-cut), (l, t+cut), edge=edge)


def block(l, t, r, b, depth, top=STEEL, face=IRON):
    """Squared machine with a top plane receding depth pixels into the room."""
    box(l, t, r, b, face, INK)
    box(l+1, t+1, r-1, t+depth, top)
    line(INK, (l, t+depth+1), (r, t+depth+1))


def stamp(x, y, rows, key):
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            if c != '.':
                dot(x+i, y+j, key[c])


def lamp(x, y):
    disc(x, y+1, 6, INK)
    disc(x, y, 5, BRASS)
    disc(x, y, 4, GOLD)
    disc(x-1, y-1, 2, LIGHT)


def grating(l, t, r, b):
    box(l, t, r, b, SEAM, SHADE)
    for x in range(l+2, r, 3):
        line(INK, (x, t+1), (x, b-1))
    for y in range(t+8, b, 8):
        line(STEEL, (l, y), (r, y))


def stripes(l, y, r, h=5):
    box(l, y, r, y+h-1, INK)
    for j in range(h):
        for x in range(l, r+1):
            if (x+j-l) % 8 < 4:
                dot(x, y+j, BRASS if j == h-1 else GOLD)


def rose(x, y, r, color):
    disc(x, y, r, None, color)
    a = r*2//3
    for dx, dy in ((a, a), (-a, a)):
        line(color, (x-dx, y-dy), (x+dx, y+dy))
    poly(color, (x, y-r-2), (x+2, y-2), (x+r+2, y), (x+2, y+2),
         (x, y+r+2), (x-2, y+2), (x-r-2, y), (x-2, y-2))


def deck():
    # Broad, low-contrast riveted plates. Keep obstructions much darker than seams.
    box(0, 52, W-1, 248, SEAM)
    for y in range(56, 248, 16):
        for x in range(8, W, 24):
            box(x, y, x+22, y+14, IRON)
            for i in (x+2, x+20):
                dot(i, y+2, STEEL)
    for x, y in ((32, 136), (128, 120), (200, 104), (224, 152), (344, 184),
                 (440, 104), (512, 168), (536, 168), (584, 136), (248, 224)):
        box(x, y, x+22, y+14, STEEL)
        for dx in (2, 20):
            for dy in (2, 12):
                dot(x+dx, y+dy, TIN)
    for x in (8, 584):
        grating(x, 72, x+47, 135)
    for x in (152, 296, 440):
        grating(x, 56, x+47, 87)
    rose(320, 166, 19, BRASS)
    disc(320, 166, 3, IRON, BRASS)
    dot(320, 166, GOLD)
    for dx, dy in ((0, 19), (19, 0), (0, -19), (-19, 0)):
        disc(320+dx, 166+dy, 1, GOLD)
    for x, y in ((309, 151), (300, 166), (325, 183), (333, 165)):
        line(IRON, (x, y), (x+3, y-1))
    # Magazine tramway, recessed so soldiers can cross it.
    grating(8, 200, 631, 223)
    for x in (80, 224, 368, 512):
        for i in range(x, x+48, 12):
            box(i, 200, i+10, 223, IRON)
            for j in (208, 214):
                dot(i+2, j, STEEL)
                dot(i+8, j, STEEL)
    for y in (202, 217):
        box(10, y, 629, y+3, STEEL, INK)
        line(TIN, (10, y+1), (629, y+1))
        for x in range(26, 626, 32):
            box(x, y, x+3, y+3, IRON)
            dot(x+1, y+1, SILVER)
    for x in (17, 613):
        block(x, 194, x+9, 223, 22, STEEL, SEAM)
        for y in (200, 215):
            box(x+1, y, x+8, y+4, RED, INK)


def oil(x, y):
    for dx, dy, rx, ry in ((0, 0, 9, 4), (7, -2, 6, 3), (-7, 3, 5, 2),
                           (14, 2, 2, 1), (-10, -3, 2, 1)):
        oval(x+dx, y+dy, rx, ry, SEAM)
    oval(x+3, y-1, 6, 2, SHADE)
    line(IRON, (x+3, y-2), (x+6, y-2))


def blast_scar(x, y, s=1):
    for dx, dy in ((-19, 4), (-11, -7), (-6, -8), (20, -3), (10, 6), (17, 5)):
        poly(SEAM, (x+dx*s, y+dy), (x, y-3), (x, y+3))
    oval(x, y, 9, 5, SEAM)
    oval(x, y, 6, 3, SHADE)
    oval(x+s, y, 4, 2, INK)
    line(TIN, (x-5, y+2), (x-3, y+3), (x, y+3))
    line(SEAM, (x-12*s, y+6), (x-16*s, y+8))


def casing(x, y, s):
    line(SHADE, (x, y+3), (x+7*s, y), width=3)
    for dy, color in ((1, WOOD), (0, BRASS), (-1, GOLD)):
        line(color, (x, y+dy), (x+6*s, y-3+dy))
    box(x-1, y-1, x+1, y+2, BROWN, BRASS)
    line(BRASS, (x+6*s, y-5), (x+8*s, y-2))


def wear():
    for x, y in ((75, 141), (280, 172), (581, 112), (361, 233), (135, 101)):
        oil(x, y)
    blast_scar(201, 120)
    blast_scar(519, 185, -1)
    blast_scar(91, 229)
    for x, y in ((44, 153), (142, 189), (220, 162), (299, 112), (435, 182),
                 (548, 164), (212, 234), (333, 128), (468, 232), (112, 165)):
        line(SEAM, (x, y), (x+8, y-4))
        line(STEEL, (x+1, y+1), (x+6, y-2))
        line(SEAM, (x+6, y), (x+11, y-2))
    for x, y, s in ((133, 158, 1), (149, 153, -1), (143, 163, 1), (67, 121, -1),
                    (179, 108, -1), (282, 151, 1), (295, 141, -1), (434, 128, 1),
                    (440, 131, 1), (579, 139, 1), (569, 155, -1), (96, 235, 1)):
        casing(x, y, s)


def explosion(x, y, big=False):
    r = 9 if big else 5
    for dx, dy in ((-2, -1), (1, -2), (2, 1), (-2, 1), (-1, 2)):
        poly(RED, (x, y-3), (x+dx*(r-1), y+dy*(r//2)), (x-2, y+5))
    for dx, dy, size in ((0, 0, r), (-r, 1, r//2), (r-2, -3, r//2+1), (2, r-2, r//2)):
        disc(x+dx, y+dy, size, RED)
        disc(x+dx, y+dy, size-1, CORAL)
    disc(x-1, y, r-2, GOLD)
    disc(x+2, y-2, r//2, LIGHT)
    line(LIGHT, (x-r-3, y), (x+r+2, y))
    if big:
        poly(GOLD, (x-4, y+5), (x+3, y-11), (x+3, y+2), (x-5, y+12))
        poly(LIGHT, (x-4, y), (x+1, y-9), (x+1, y-1), (x+7, y-4),
             (x+1, y+2), (x-4, y+9), (x-2, y+2), (x-10, y+4))
        for dx, dy in ((-9, -8), (9, -7), (10, 5), (0, 13), (-13, -2)):
            dot(x+dx, y+dy, GOLD)


def smoke(x, y):
    # The second port has just fired. Two billows peeling off the breech.
    for dx, dy, r in ((0, 0, 5), (-6, -2, 6), (-10, -7, 7), (-7, -13, 5),
                      (-14, -12, 6), (-17, -17, 3), (-22, -19, 2)):
        disc(x+dx, y+dy, r, SEAM)
    for dx, dy, r in ((-6, -4, 3), (-11, -9, 4), (-7, -14, 3), (-15, -13, 4)):
        disc(x+dx, y+dy, r, IRON)
    line(STEEL, (x-18, y-14), (x-16, y-16), (x-14, y-16))
    line(CORAL, (x-4, y-13), (x-5, y-10))
    for dx, dy in ((-5, -2), (-14, -7), (-18, -10), (-11, -20), (-23, -12)):
        dot(x+dx, y+dy, GOLD)


def port(x, n):
    # Blast-cut armour and a bevelled port. The neck of each gun crosses the sill.
    for s in (-1, 1):
        poly(DEEP, (x+s*32, 13), (x+s*44, 15), (x+s*41, 22), (x+s*50, 20),
             (x+s*43, 29), (x+s*46, 36), (x+s*43, 40), (x+s*50, 51), (x+s*32, 54))
    plate(x-41, 12, x+41, 55, 9, IRON)
    plate(x-38, 14, x+38, 52, 8, SEAM)
    plate(x-36, 16, x+36, 49, 7, INK)
    line(TIN, (x-36, 43), (x-29, 50), (x+29, 50), (x+36, 43))
    for s in (-1, 1):
        for yy in (25, 41):
            dot(x+s*39, yy, SILVER)
    for i, (dx, yy) in enumerate(((-30, 25), (-16, 21), (2, 19), (23, 23), (30, 35),
                                  (-32, 37), (15, 41), (19, 29), (-24, 43), (-21, 33))):
        dot(x+dx*(-1 if n%2 else 1), yy+n-1, (BLUE, SILVER, IVORY)[(i+n)%3])
    if n == 1:
        explosion(x+19, 28, True)
        explosion(x-20, 25)
        line(GOLD, (x-33, 40), (x-26, 47), (x+26, 47), (x+34, 39))
    elif n == 3:
        explosion(x-22, 28)
        line(CORAL, (x+16, 39), (x+29, 33))
    else:
        s = 1 if n == 0 else -1
        for dx, yy in ((17, 31), (-29, 37)):
            line(CORAL, (x+s*dx, yy), (x+s*(dx+9), yy-4))
            dot(x+s*(dx+10), yy-4, GOLD)
        for dx, dy in ((0, 1), (1, 0)):
            line(SILVER, (x+23*s-dx, 21-dy), (x+23*s+dx, 21+dy))
        dot(x+23*s, 21, LIGHT)
        if n == 2:
            stamp(x+14, 24, ('.....ss........', '......sss......', '...bb.ssssss...',
                             'gggbbbbbbbsssss', '...ddddbbbbb...', '......bb.......',
                             '.....bb........'), {'s': TIN, 'b': BLUE, 'd': NAVY, 'g': GOLD})


def chain(x, links):
    for i in range(links):
        y = 10+5*i
        oval(x, y, 2, 3, STEEL, INK)
        line(INK, (x, y-2), (x, y+2))
    y += 3
    line(INK, (x, y), (x, y+5), (x+3, y+8), (x+3, y+11), (x+1, y+13),
         (x-2, y+13), (x-4, y+11), (x-4, y+9), width=4)
    line(TIN, (x, y), (x, y+5), (x+3, y+8), (x+3, y+11), (x+1, y+13),
         (x-2, y+13), (x-4, y+11), (x-4, y+9), width=2)
    box(x-3, y-1, x+3, y+4, BRASS, INK)
    line(GOLD, (x-2, y), (x+2, y))


def switches(x, y):
    block(x, y, x+24, y+13, 6, DEEP, NAVY)
    for i, c in enumerate((RED, GREEN, GOLD, GREEN)):
        box(x+4+i*5, y+3, x+5+i*5, y+4, c)
    line(BLUE, (x+3, y+9), (x+21, y+9))


def torn_panel(x, y):
    box(x, y, x+23, y+19, INK, STEEL)
    for dx, col, sag in ((3, RED, 17), (8, STEEL, 22), (14, BRASS, 13)):
        line(col, (x+dx, y+4), (x+dx, y+sag-2), (x+dx+3, y+sag+1),
             (x+dx+6, y+sag+1), (x+dx+8, y+9))
    poly(IRON, (x-2, y), (x+17, y-3), (x+17, y+4), (x+12, y+8), (x+7, y+6),
         (x-1, y+11), edge=INK)
    line(TIN, (x-1, y+1), (x+16, y-2))
    dot(x+19, y+10, LIGHT)
    dot(x+21, y+8, GOLD)


def hull():
    box(9, 6, 630, 66, DEEP, INK)
    box(10, 10, 629, 55, NAVY)
    for x in range(32, 620, 24):
        line(DEEP, (x, 12), (x, 54))
        for y in (15, 52):
            dot(x+2, y, BLUE)
    block(9, 55, 630, 64, 3, BLUE, DEEP)
    line(BRASS, (11, 60), (628, 60))
    for x in (32, 176, 320, 464, 608):
        for s in (-1, 1):
            i = x+s*20
            block(i-4, 8, i+4, 65, 3, TIN, IRON)
            for y in (19, 49):
                box(i-4, y, i+4, y+4, SEAM, INK)
                dot(i, y+2, TIN)
            block(i-6, 56, i+6, 69, 6)
        if x == 320:
            poly(NAVY, (307, 10), (333, 10), (333, 50), (320, 59), (307, 50), edge=INK)
            line(BRASS, (309, 11), (309, 49), (320, 56), (331, 49), (331, 11))
            rose(320, 33, 8, GOLD)
        else:
            lamp(x, 24)
            if x == 464:
                torn_panel(x-11, 36)
            elif x == 32:
                for i in (24, 34):
                    block(i, 36, i+6, 65, 3, TIN, STEEL)
                    line(TIN, (i+1, 41), (i+1, 64))
                    box(i-1, 49, i+7, 53, RED, INK)
            else:
                switches(x-12, 40)
    for n, x in enumerate(GUNS):
        port(x, n)
    block(14, 2, 625, 11, 4, BLUE, DEEP)
    line(GOLD, (15, 7), (624, 7))
    for x in range(32, 620, 48):
        box(x-2, 2, x+2, 10, NAVY, INK)
        dot(x, 5, TIN)
    for x, n in ((151, 6), (197, 4), (438, 4), (586, 5)):
        chain(x, n)
    # The hit through the starboard port sheared the adjacent electrical box.
    poly(DEEP, (484, 41), (492, 31), (493, 36), (502, 32), (497, 46),
         (501, 51), (490, 49), (484, 53), (484, 46), (476, 45))
    poly(INK, (485, 42), (490, 39), (490, 41), (497, 37), (494, 44),
         (497, 47), (490, 46), (485, 49))
    line(STEEL, (485, 49), (490, 46), (495, 47))
    for i, j in ((479, 43), (486, 39), (493, 44), (491, 45)):
        dot(i, j, CORAL)
    line(INK, (491, 37), (497, 30), (496, 28), (499, 25))
    line(SILVER, (492, 37), (495, 34))


def recoil(x):
    for s in (-1, 1):
        i = x+s*21
        box(i-4, 69, i+4, 141, SHADE, INK)
        box(i-2, 70, i+2, 139, IRON)
        line(TIN, (i-1, 73), (i-1, 137))
        block(i-5, 135, i+5, 142, 3, STEEL, SEAM)
        for j in range(103, 140, 10):
            box(x+30*s-1, j, x+30*s+1, j+5, BRASS)
    for y in (121, 127):
        line(BRASS, (x-8, y), (x, y+4), (x+8, y), width=2)
    stripes(x-31, 143, x+31, 6)
    for dx, y in ((-25, 143), (-6, 146), (5, 148), (21, 144)):
        line(IRON, (x+dx, y), (x+dx+3, y-1))


def cylinder(x, y, end, r, ry, base, light, dark):
    """Receding cylinder: curved shoulder, broad flat highlight, visible round end."""
    oval(x, y, r, ry, base, INK)
    box(x-r, y, x+r, end, base, INK)
    line(base, (x-r+1, y), (x+r-1, y))
    for dx in range(-r+1, r):
        if dx >= r*0.55 or dx < -r*0.78:
            c = dark
        elif -r*0.58 <= dx <= -r*0.16:
            c = light
        else:
            continue
        top = y - int(ry*(1-(dx/r)**2)**0.5) + 1
        line(c, (x+dx, top), (x+dx, end))
    oval(x, end, r, ry, dark, INK)


def band(x, y, r, ry, length, base, light, dark):
    # Only the arched upper half of a reinforcing ring is visible around the tube.
    for dx in range(-r, r+1):
        top = y-round(ry*(1-(dx/r)**2)**0.5)
        c = base
        if dx >= r*0.58 or dx < -r*0.78:
            c = dark
        elif -r*0.58 <= dx <= -r*0.16:
            c = light
        if abs(dx) == r:
            c = INK
        line(c, (x+dx, top), (x+dx, top+length))
    for j in (y, y+length):
        d.arc((x-r, j-ry, x+r, j+ry), 180, 360, INK)


def gauge(x, y, s):
    disc(x, y, 5, IVORY, INK)
    line(RED, (x, y), (x+2*s, y-3))
    dot(x, y, INK)


def wheel(x, y, tilt):
    disc(x, y, 9, BRASS, INK)
    disc(x, y, 7, DEEP, INK)
    for dx, dy in ((5, 5), (5, -5)) if tilt else ((7, 0), (0, 7)):
        line(BRASS, (x-dx, y-dy), (x+dx, y+dy))
    d.arc((x-8, y-8, x+8, y+8), 190, 310, GOLD)
    disc(x, y, 3, BRASS, INK)
    dot(x-1, y-1, GOLD)
    disc(x+6, y+4, 2, TIN, INK)


def breech_cap(x, y, n):
    disc(x, y+2, 17, IRON, INK)
    disc(x, y, 17, STEEL, INK)
    d.arc((x-16, y-16, x+16, y+16), 185, 302, SILVER, 2)
    disc(x, y, 12, TIN, INK)
    d.arc((x-11, y-11, x+11, y+11), 0, 150, STEEL, 3)
    for dx, dy in ((0, 14), (10, 10), (14, 0), (10, -10)):
        for s in (-1, 1):
            i, j = x+s*dx, y+s*dy
            box(i-1, j-1, i+1, j+1, SEAM)
            dot(i, j-1, SILVER)
    disc(x, y, 7, SEAM, INK)
    angle = (-4, 0, 0, 4)[n]
    for width, c in ((6, INK), (4, BRASS)):
        line(c, (x-10, y-angle), (x+10, y+angle), width=width)
    disc(x, y, 4, BRASS, INK)
    disc(x-1, y-1, 1, GOLD)
    disc(x+10, y+angle, 3, RED, INK)
    line(CORAL, (x+9, y+angle-1), (x+10, y+angle-1))


def shell(x, y):
    stamp(x-5, y, (
        '....###....', '...#aas#...', '..#waass#..', '..#waass#..', '.#waaasss#.',
        '.#aaaasss#.', '.#rrrrrrd#.', '.#rrrrrrd#.', '.#aaassss#.', '.#########.',
        '.#ggbbbbd#.', '.#ggbbbbd#.', '.#ggbbbbd#.', '.#ggbbbbd#.', '.#ggbbbbd#.',
        '.#ggbbbbd#.', '.#ggbbbbd#.', '.#ggbbbbd#.', '###########', '#ggggbbbbd#',
        '###########'), {'#': INK, 'a': SILVER, 's': STEEL, 'w': IVORY, 'r': RED,
                         'g': GOLD, 'd': WOOD, 'b': BRASS})


def rack(x, y, count):
    box(x-3, y+12, x+11*count+3, y+26, SHADE)
    block(x-3, y+7, x+11*count+2, y+24, 12)
    for i in range(count):
        shell(x+5+i*11, y)
    box(x-2, y+14, x+11*count+1, y+17, IRON, INK)
    for i in (x, x+11*count-1):
        dot(i, y+15, SILVER)


def hoist(x, down):
    plate(x-15, 69, x+15, 99, 4, SEAM)
    box(x-11, 71, x+11, 93, INK)
    for i in (x-10, x+6):
        block(i, 50, i+4, 87, 4, STEEL, IRON)
        line(TIN, (i+1, 56), (i+1, 80))
    block(x-12, 46, x+12, 55, 4, TIN, IRON)
    disc(x, 53, 5, SEAM, INK)
    disc(x, 53, 2, BRASS, INK)
    y = 84 if down else 76
    block(x-10, y, x+10, y+8, 4, STEEL, SEAM)
    if down:
        for yy in range(58, 84, 5):
            oval(x, yy, 1, 2, INK, IRON)
        oval(x, 85, 6, 2, INK, STEEL)
    else:
        shell(x, y-17)
    box(x-8, y+6, x-6, y+7, RED if down else GREEN)
    stripes(x-10, 94, x+10, 4)


def rammer(x, y, open_gun):
    # Cranked arm, folding into the port cheek when the breech is locked.
    a = (x-42, 84)
    b = (x-36, y+23)
    c = (x if open_gun else x-18, y+23 if open_gun else y+13)
    for width, col in ((9, INK), (7, IRON), (3, TIN)):
        line(col, a, b, c, width=width)
    for i, j in (a, b, c):
        disc(i, j, 5, SEAM, INK)
        disc(i, j, 3, BRASS, INK)
        dot(i-1, j-1, GOLD)
    if open_gun:
        block(x-8, y+5, x+8, y+28, 19, IRON, SEAM)
        shell(x, y+3)


def gun(x, n):
    y = (81, 93, 80, 84)[n]
    open_gun = n == 2
    recoil(x)
    hoist(x-55, n == 2)
    if n == 3:
        blast_scar(x-11, 144, -1)
        line(IRON, (x+4, 146), (x+9, 144))
        oil(x+31, 112)
    if n == 1:
        for dx in (-15, 15):
            line(SEAM, (x+dx, 124), (x+dx, 137), width=2)
    plate(x-35, 67, x+37, y+33, 6, SHADE, None)
    plate(x-35, 61, x+35, y+29, 5, SEAM)
    plate(x-32, 62, x+32, y+25, 4, IRON)
    # The gun tube passes through the port. Two reinforcing hoops and a red collar.
    cylinder(x, 33, y-13, 12, 9, STEEL, SILVER, IRON)
    band(x, 39, 14, 11, 5, IRON, TIN, SEAM)
    band(x, y-25, 16, 13, 7, IRON, STEEL, SEAM)
    if n == 1:
        d.arc((x-11, 25, x+11, 41), 190, 345, GOLD, 2)
        line(CORAL, (x+10, 35), (x+10, 48))
    for s in (-1, 1):
        i = x+s*26
        cylinder(i, 59, y+7, 5, 5, TIN, SILVER, IRON)
        band(i, 56, 7, 6, 10, IRON, STEEL, SEAM)
        band(i, 63, 7, 5, 4, BRASS, GOLD, WOOD)
        block(i-8, y-6, i+8, y+22, 13, TIN, IRON)
        box(i-7, y-4, i+7, y, RED)
        line(CORAL, (i-7, y-4), (i+7, y-4))
        box(i-6, y+11, i+6, y+19, SEAM, INK)
        for dx in (-3, 0, 3):
            line(IRON, (i+dx, y+13), (i+dx, y+17))
        block(x+s*20-5, y+22, x+s*20+5, y+29, 3, STEEL, SEAM)
    block(x-13, y+21, x+13, y+27, 2, STEEL, SEAM)
    for dx in (-10, 10):
        dot(x+dx, y+25, SILVER)
    cylinder(x, y-13, y, 21, 18, TIN, SILVER, IRON)
    band(x, y-10, 21, 18, 5, RED, CORAL, WINE)
    if n == 1:
        d.arc((x-20, y-30, x+20, y+4), 255, 317, GOLD)
        line(CORAL, (x+24, 51), (x+28, 51), (x+31, 54))
        d.arc((x-15, y-37, x+15, y-11), 271, 319, CORAL)
    elif n == 3:
        for dx, dy in ((-9, -23), (-5, -24), (6, -23)):
            line(IRON, (x+dx, y+dy), (x+dx+3, y+dy-3))
        line(IRON, (x-32, y+3), (x-28, y-5), width=2)
    oval(x, y, 21, 19, SEAM, INK)
    if open_gun:
        disc(x, y, 17, BRASS, INK)
        disc(x, y, 15, SOOT, INK)
        disc(x, y+2, 11, INK, IRON)
        for dx, dy in ((0, -15), (-11, -11), (11, -11), (-15, 0), (15, 0)):
            box(x+dx-1, y+dy-1, x+dx+1, y+dy+1, BRASS)
        block(x+15, y-11, x+33, y+3, 5)
        breech_cap(x+40, y-6, n)
    else:
        breech_cap(x, y, n)
    gauge(x-27, y+3, -1 if n == 1 else 1)
    wheel(x+27, y+17, n%2)
    rammer(x, y, open_gun)


def case(x, y, steel=False):
    top, front, strap = (BLUE, NAVY, STEEL) if steel else (TAN, WOOD, LEATHER)
    box(x+2, y+3, x+29, y+21, SHADE)
    block(x, y, x+27, y+19, 8, top, front)
    line(BROWN if not steel else DEEP, (x+1, y+13), (x+26, y+13))
    for i in (x+4, x+20):
        box(i, y, i+3, y+19, strap, INK)
        dot(i+1, y+10, TIN)
    box(x+11, y+10, x+16, y+14, BRASS, INK)
    line(IVORY, (x+11, y+4), (x+16, y+4))


def sandbag(x, y):
    plate(x, y, x+18, y+10, 3, LEATHER)
    plate(x+1, y+1, x+17, y+6, 2, TAN, None)
    line(SAND, (x+3, y+2), (x+11, y+2))
    line(LEATHER, (x+14, y+4), (x+16, y+3))
    line(LEATHER, (x+2, y+4), (x+4, y+5))


def cover():
    rack(22, 104, 3)
    rack(587, 95, 3)
    rack(151, 74, 2)
    # The gunner's iron shot, piled at the edge of the magazine track.
    block(220, 224, 244, 241, 11, IRON, SEAM)
    for j in range(3):
        for i in range(3-j):
            x, y = 224+i*8+j*4, 233-j*6
            disc(x, y, 4, SEAM, INK)
            line(TIN, (x-2, y-1), (x-1, y-2))
    case(175, 160, True)
    oval(183, 190, 28, 4, SHADE)
    for x, y in ((155, 181), (174, 182), (193, 181), (163, 174), (182, 175)):
        sandbag(x, y)
    case(458, 133, True)
    rack(445, 139, 3)
    for x, y in ((34, 221), (62, 221), (37, 207), (546, 221), (574, 221), (562, 207)):
        case(x, y, x in (62, 562))


def cart(x):
    box(x-28, 207, x+30, 224, SHADE)
    line(INK, (x-27, 211), (x-32, 194), (x-38, 194), width=4)
    line(TIN, (x-27, 211), (x-32, 194), (x-38, 194), width=2)
    block(x-28, 193, x+28, 217, 14, IRON, SEAM)
    for i in (x-18, x+18):
        disc(i, 217, 6, STEEL, INK)
        disc(i, 217, 3, SEAM, INK)
        dot(i, 217, SILVER)
    for i in range(-2, 3):
        shell(x+i*10, 186)
    box(x-26, 202, x+26, 209, RED, INK)
    line(CORAL, (x-25, 203), (x+25, 203))
    for i in (x-24, x+20):
        box(i, 197, i+4, 212, STEEL, INK)
    for i in (-5, 0, 5):
        line(IVORY, (x+i-1, 207), (x+i+1, 204))


def sides():
    for right in (False, True):
        x = 624 if right else 0
        s = -1 if right else 1
        for top, end in ((5, 146), (187, 247)):
            block(x, top, x+15, end, end-top-10, NAVY, DEEP)
            i = x+2 if right else x+13
            line(BRASS, (i, top), (i, end-10))
            for y in range(top+13, end-15, 22):
                line(DEEP, (x+1, y), (x+14, y))
            block(x, end-15, x+15, end, 6, BLUE, NAVY)
            if top == 5:
                lamp(x+7, end-15)
        box(x, 147, x+15, 186, IRON)
        if right:
            for i in range(614, 640, 5):
                box(i, 148, i+4, 185, TIN, INK)
                line(STEEL, (i+1, 149), (i+1, 184))
            for y in (146, 185):
                box(613, y, 639, y+2, BRASS, INK)
        else:
            box(0, 147, 17, 186, STEEL)
            for yy in (150, 182):
                box(0, yy, 17, yy+2, SAND)
                line(IVORY, (0, yy+1), (12, yy+1))
            for yy in (157, 167, 177):
                line(IRON, (0, yy), (17, yy))
            box(15, 147, 19, 186, DEEP, INK)
            line(GOLD, (18, 148), (18, 185))
        # Cutaway door jambs. The near jamb hides the threshold's front edge.
        for yy in (138, 187):
            i = 618 if right else 0
            block(i, yy, i+21, yy+9, 4, BLUE, DEEP)
            line(BRASS, (i+1, yy+4), (i+20, yy+4))
            box(i+8, yy+1, i+13, yy+8, STEEL, INK)
        for i in (32, 38):
            a = 639-i if right else i
            line(BRASS, (a, 162), (a-4*s, 166), (a, 170), width=2)


def railing(x, y, bent=False):
    pts = [(x, y), (x+23, y), (x+46, y+7 if bent else y), (x+69, y)]
    for i, j in pts:
        line(INK, (i, j), (i, y+14), width=4)
        line(STEEL, (i, j), (i, y+14), width=2)
        box(i-3, y+11, i+3, y+15, IRON, INK)
    line(INK, *pts, width=4)
    line(TIN, *pts, width=2)
    for i, j in pts:
        box(i-2, j-2, i+2, j+2, BRASS, INK)


def sill():
    block(10, 242, 629, 257, 6, BLUE, NAVY)
    line(GOLD, (11, 250), (628, 250))
    for x in range(32, 630, 48):
        block(x-6, 240, x+6, 257, 7, STEEL, SEAM)
        dot(x, 252, TIN)
    for x in (115, 264, 453):
        railing(x, 229, x == 264)
    for right in (False, True):
        for step in range(3):
            width = 32-step*8
            i = W-width if right else 0
            j = 232+step*8
            block(i, j, i+width-1, j+15, 6, BLUE, NAVY)
            line(BRASS, (i+1, j+8), (i+width-2, j+8))
        lamp(621 if right else 18, 235)
        for step in range(3):
            width = 8*(3-step)
            i = W-width if right else 0
            j = 2+step*8
            box(i, j, i+width-1, j+7, INK)
            u = i if right else i+width-1
            block(u-7 if right else u, j, u if right else u+7, j+13, 4, BLUE, DEEP)
            line(BRASS, (u-7 if right else u, j+6), (u if right else u+7, j+6))


def snap(image):
    # Exact nearest RGB; a lookup per distinct colour, not error diffusion.
    def nearest(rgb):
        return min(PALETTE, key=lambda p: sum((a-b)**2 for a, b in zip(rgb, p)))
    pixels = image.get_flattened_data() if hasattr(image, 'get_flattened_data') else image.getdata()
    table = {c: nearest(c) for c in set(pixels)}
    image.putdata([table[c] for c in pixels])
    return len(set(table.values()))


def main():
    deck()
    wear()
    hull()
    for n, x in enumerate(GUNS):
        gun(x, n)
    smoke(235, 51)
    sides()
    cover()
    cart(381)
    sill()
    print(f'{snap(img)} distinct colours')
    img.save(OUT / 'gun_gallery_gpt_concept.png')
    img.resize((2*W, 2*H), Image.Resampling.NEAREST).save(OUT / 'gun_gallery_gpt_concept_x2.png')


if __name__ == '__main__':
    main()
