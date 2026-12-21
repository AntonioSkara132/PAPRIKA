#!/usr/bin/env python3
"""The Armoury aboard Sevina's flagship. Render at one pixel per game pixel."""

from pathlib import Path

from PIL import Image, ImageDraw


OUT = Path(__file__).resolve().parents[1] / 'art/concepts'
W, H = 560, 300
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
d: ImageDraw.ImageDraw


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
    box(0, 52, W-1, 288, SEAM)
    for y in range(56, 288, 16):
        for x in range(8, W, 24):
            box(x, y, x+22, y+14, IRON)
            dot(x+2, y+2, STEEL)
    rose(280, 174, 19, BRASS)
    disc(280, 174, 3, IRON, BRASS)
    dot(280, 174, GOLD)
    for dx, dy in ((0, 19), (19, 0), (0, -19), (-19, 0)):
        disc(280+dx, 174+dy, 1, GOLD)
    for x, y in ((269, 159), (260, 174), (285, 191), (293, 173)):
        line(IRON, (x, y), (x+3, y-1))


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
    oval(x+s, y, 4, 2, SOOT)
    line(TIN, (x-5, y+2), (x-3, y+3), (x, y+3))
    line(SEAM, (x-12*s, y+6), (x-16*s, y+8))


def casing(x, y, s):
    line(SHADE, (x, y+3), (x+7*s, y), width=3)
    for dy, color in ((1, WOOD), (0, BRASS), (-1, GOLD)):
        line(color, (x, y+dy), (x+6*s, y-3+dy))
    box(x-1, y-1, x+1, y+2, BROWN, BRASS)
    line(BRASS, (x+6*s, y-5), (x+8*s, y-2))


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


def wear():
    for x, y in ((98, 125), (211, 255), (498, 98), (329, 77), (458, 186)):
        oil(x, y)
    blast_scar(91, 178)
    blast_scar(209, 99, -1)
    blast_scar(367, 216)
    for x, y in ((49, 212), (167, 146), (236, 208), (325, 128), (464, 154),
                 (510, 176), (393, 264), (103, 273), (67, 144)):
        line(SEAM, (x, y), (x+8, y-4))
        line(STEEL, (x+1, y+1), (x+6, y-2))
    for x, y, s in ((129, 158, 1), (146, 155, -1), (138, 165, 1), (199, 175, -1),
                    (362, 107, -1), (425, 171, -1), (434, 166, 1), (448, 172, -1)):
        casing(x, y, s)
    # A missing sabre from the second rack.
    line(SHADE, (304, 232), (332, 232), (338, 229), width=3)
    poly(SILVER, (311, 227), (330, 227), (339, 224), (335, 229), (331, 231),
         (311, 231), edge=INK)
    line(WHITE, (312, 230), (330, 230), (336, 227))
    line(INK, (302, 229), (311, 229), width=4)
    line(TAN, (303, 228), (310, 228))
    line(INK, (302, 229), (305, 233), (311, 233), (311, 225), width=3)
    line(GOLD, (302, 229), (305, 233), (311, 233), (311, 225))


def hull():
    block(9, 2, W-10, 61, 6, BLUE, NAVY)
    line(GOLD, (12, 9), (W-13, 9))
    block(9, 54, W-10, 63, 3, BLUE, DEEP)
    line(BRASS, (11, 59), (W-12, 59))
    for x in (24, 126, 228, 332, 434, 536):
        block(x-6, 4, x+6, 64, 5, STEEL, DEEP)
        lamp(x, 30)


def sides():
    for x, top, end in ((0, 5, 146), (0, 187, 287), (W-16, 5, 287)):
        block(x, top, x+15, end, end-top-10, NAVY, DEEP)
        i = x+2 if x else x+13
        line(BRASS, (i, top), (i, end-10))
        for y in range(top+13, end-15, 22):
            line(DEEP, (x+1, y), (x+14, y))
        block(x, end-15, x+15, end, 6, BLUE, NAVY)
    for x in (7, W-8):
        lamp(x, 131)
    # Mirror the gun deck's starboard threshold about the join at x=0.
    for i in range(-4, 26, 5):
        box(i, 148, i+4, 185, TIN, INK)
        line(STEEL, (i+3, 149), (i+3, 184))
    for y in (146, 185):
        box(0, y, 26, y+2, BRASS, INK)
    for y in (138, 187):
        block(0, y, 21, y+9, 4, BLUE, DEEP)
        line(BRASS, (1, y+4), (20, y+4))
        box(8, y+1, 13, y+8, STEEL, INK)
    for x in (32, 38):
        line(BRASS, (x, 162), (x-4, 166), (x, 170), width=2)


def blast_door():
    plate(236, 4, 324, 64, 9, TIN)
    plate(238, 9, 322, 65, 8, IRON)
    plate(243, 14, 317, 64, 7, DEEP, BRASS)
    plate(247, 17, 313, 63, 6, STEEL)
    for s in (-1, 1):
        x = 280+24*s
        plate(x-6, 23, x+6, 57, 3, IRON, SEAM)
        for y in (25, 50):
            block(x-5, y, x+5, y+5, 1, SILVER, TIN)
        x = 280+6*s
        box(x-3, 18, x+3, 62, TIN, IRON)
        line(SILVER, (x-2, 19), (x-2, 61))
    box(279, 18, 281, 62, INK)
    block(265, 5, 295, 15, 3, BLUE, DEEP)
    for x, c in zip((271, 276, 282, 287), (RED, GREEN, GREEN, RED)):
        box(x, 11, x+2, 12, c)
    # Locking dogs and central handwheel.
    block(260, 37, 300, 44, 2, SILVER, IRON)
    line(IVORY, (261, 38), (299, 38))
    disc(280, 41, 13, NAVY, INK)
    disc(280, 41, 11, BRASS, INK)
    disc(280, 39, 11, GOLD, INK)
    disc(280, 39, 8, DEEP, BRASS)
    line(LIGHT, (276, 30), (283, 30))
    for s in (-1, 1):
        line(BRASS, (280-6*s, 33), (280+6*s, 45), width=2)
    disc(280, 39, 3, GOLD, INK)
    dot(279, 38, LIGHT)
    block(236, 60, 324, 69, 5, TIN, SEAM)
    stripes(246, 62, 314)
    for x in (239, 316):
        block(x, 53, x+5, 67, 3, SILVER, IRON)
    for y in (78, 84):
        line(BRASS, (276, y), (280, y-4), (284, y), width=2)


METAL = {'#': INK, 's': STEEL, 'a': SILVER, 'w': IVORY, 'g': GOLD, 'b': BRASS,
         't': TAN, 'l': WOOD, 'n': NAVY, 'u': BLUE, 'd': DEEP, 'r': RED}


def spear(x):
    box(x-1, 28, x+1, 61, TAN, INK)
    stamp(x-4, 17, (
        '....#....', '...#w#...', '...#w#...', '..#was#..', '..#was#..', '.#wwass#.',
        '.#wwass#.', '.#waass#.', '..#was#..', '...#s#...', '..#####..', '..#ggb#..',
        '..#bbb#..', '...#t#...'), METAL)
    box(x-1, 55, x+1, 58, BRASS, INK)


def sabre(x):
    # Flared tip, single bright cutting edge and a brass knuckle bow.
    poly(SILVER, (x-2, 48), (x+1, 29), (x+4, 23), (x+10, 18), (x+6, 29),
         (x+2, 49), edge=INK)
    line(IVORY, (x-1, 46), (x+2, 29), (x+5, 23), (x+8, 20))
    stamp(x-4, 46, (
        '#########', '#ggggggb#', '###bl####', '..#tl#.g#', '..#ll#.g#', '..#tl#.g#',
        '..#ll#.b#', '..#tl#b#.', '.#ggbb#..', '..####...'), METAL)


def rifle(x):
    line(INK, (x+11, 19), (x+6, 40), width=5)
    line(TIN, (x+11, 19), (x+6, 40), width=2)
    line(IVORY, (x+11, 19), (x+8, 31))
    box(x+9, 19, x+13, 21, SILVER, INK)
    poly(TAN, (x+5, 29), (x+9, 29), (x+5, 44), (x+5, 56), (x-3, 56),
         (x+1, 44), edge=INK)
    line(WOOD, (x+3, 47), (x+1, 55), width=2)
    box(x+5, 39, x+10, 45, INK)
    box(x+6, 41, x+9, 43, NAVY)
    box(x+2, 37, x+9, 41, TIN, INK)
    line(IVORY, (x+3, 38), (x+7, 38))
    line(BRASS, (x-1, 54), (x+4, 54))
    box(x+4, 31, x+10, 33, GOLD, INK)


def axe(x):
    box(x-2, 21, x+1, 57, WOOD, INK)
    line(TAN, (x-1, 35), (x-1, 51))
    box(x-2, 53, x+1, 56, BRASS, INK)
    stamp(x-9, 19, (
        '.......####........#..',
        '.......#wa#.......#w#.',
        '......######....##aw#.',
        '....##aaggb#####aaaww#',
        '..##aaasggbsaaaaaasaw#',
        '.#asssssggbssssssssaw#',
        '#ss####sggbssssssssaw#',
        '###....#sss####sssaaw#',
        '.......####...#sssaaw#',
        '.......#tl#...#ssaaww#',
        '.......#tl#..#aaaaww#.',
        '.......#tl#..#aaaww#..',
        '.......#tl#..#www##...',
        '.......#tl#..####.....'), METAL)


def rack(x, weapon, slots):
    grating(x-40, 55, x+40, 73)
    plate(x-41, 12, x+41, 63, 6, IRON)
    plate(x-38, 15, x+38, 62, 5, DEEP)
    for y in ((26, 40) if weapon == sabre else (34, 49)):
        block(x-38, y, x+38, y+5, 1, TAN, WOOD)
    for dx in slots:
        weapon(x+dx)
    box(x-39, 64, x+39, 69, SHADE)
    block(x-40, 57, x+40, 67, 4, TIN, NAVY)
    line(SILVER, (x-37, 58), (x+37, 58))
    for dx in (-39, 33):
        block(x+dx, 54, x+dx+6, 68, 5, SILVER, BLUE)
        line(IVORY, (x+dx+1, 55), (x+dx+5, 55))
        dot(x+dx+3, 64, BRASS)
    box(x-6, 61, x+6, 66, BRASS, INK)
    box(x-5, 62, x+5, 63, GOLD)
    line(LIGHT, (x-5, 62), (x+5, 62))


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
    block(10, 282, W-11, 297, 6, BLUE, NAVY)
    line(GOLD, (11, 290), (W-12, 290))
    railing(284, 269, True)
    for right in (False, True):
        for step in range(3):
            width = 32-step*8
            i = W-width if right else 0
            j = 272+step*8
            block(i, j, i+width-1, j+15, 6, BLUE, NAVY)
            line(BRASS, (i+1, j+8), (i+width-2, j+8))
        lamp(W-19 if right else 18, 275)
        for step in range(3):
            width = 8*(3-step)
            i = W-width if right else 0
            j = 2+step*8
            box(i, j, i+width-1, j+7, INK)
            u = i if right else i+width-1
            block(u-7 if right else u, j, u if right else u+7, j+13, 4, BLUE, DEEP)
            line(BRASS, (u-7 if right else u, j+6), (u if right else u+7, j+6))


def cuirass(x, y):
    # The support remains visible below the breastplate, unlike a soldier's legs.
    oval(x, y+1, 12, 4, DEEP)
    plate(x-9, y-5, x+9, y+1, 2, IRON)
    box(x-6, y-4, x+6, y-2, TIN)
    box(x-2, y-30, x+2, y-3, WOOD, INK)
    line(TAN, (x-1, y-14), (x-1, y-4))
    stamp(x-12, y-30, (
        '.....#####.....#####.....',
        '...##uuuu#######uuuu##...',
        '..#auuuuungggggnuuuunn#..',
        '.#wwgggg#uuubuunn#gggggg#',
        '#bbbbbbu#nnuuunnn#ubbbbb#',
        '#uuuuun#unungnunnn#nuuun#',
        '#nnnnnn#unnbgbnnnn#nnnnn#',
        '#bbbbbb#unnngnnnnn#bbbbb#',
        '.######.#unnbnnnn#.#####.',
        '..#ndd#.#nuunnnnn#.#ddn#.',
        '..#####.#bnnunnnb#.#####.',
        '........#gbbdbbbg#.......',
        '........#dddbdddd#.......',
        '.......##bbgggbbb##......',
        '.......#unndddnnnn#......',
        '......#uundd#ddnnnn#.....',
        '......#uundd#ddnnnn#.....',
        '......#bbbbb#bbbbbb#.....',
        '......######.#######.....'), METAL)
    stamp(x-7, y-42, (
        '......###......', '....##gwb##....', '...#uuggbnn#...', '..#uuuggbnnn#..',
        '..#uuuggbnnn#..', '.#unnnggbnnnn#.', '.#gggggggggbb#.', '.#bbbbbbbbbbb#.',
        '..#n#######n#..', '..#ub#####bn#..', '..#ung###gnn#..', '..#dnnb#bnnd#..',
        '...###bbb###...', '......###......'), METAL)


def stands():
    plate(25, 107, 139, 132, 4, DEEP)
    plate(25, 104, 139, 128, 4, NAVY)
    plate(28, 106, 136, 126, 3, None, BRASS)
    for y in range(110, 126, 4):
        for x in range(31 + y % 8, 134, 8):
            dot(x, y, BRASS)
    for x in (47, 82, 117):
        cuirass(x, 121)


def bench(x, y):
    box(x+3, y+19, x+130, y+39, SHADE)
    for i in (x+3, x+116):
        block(i, y+15, i+8, y+37, 4, TIN, IRON)
        box(i-1, y+34, i+9, y+38, STEEL, INK)
    block(x+64, y+17, x+115, y+35, 3, BLUE, NAVY)
    for i in (x+66, x+91):
        box(i, y+24, i+22, y+33, BLUE, INK)
        box(i+8, y+26, i+14, y+28, BRASS, INK)
    block(x, y, x+127, y+24, 18, TAN, WOOD)
    line(SAND, (x+1, y+1), (x+126, y+1))
    for i in (x+2, x+121):
        box(i, y, i+4, y+24, STEEL, INK)
        dot(i+2, y+22, SILVER)
    # Vice bolted over the lip and a blade being rehilted.
    block(x+13, y+7, x+30, y+21, 8, IRON, SEAM)
    for j in (y+5, y+13):
        block(x+11, j, x+32, j+5, 2, TIN, STEEL)
    line(INK, (x+14, y+26), (x+30, y+21), width=3)
    line(SILVER, (x+14, y+26), (x+30, y+21))
    disc(x+22, y+23, 3, TIN, INK)
    box(x+19, y+10, x+39, y+12, WOOD, INK)
    poly(SILVER, (x+38, y+9), (x+68, y+9), (x+74, y+11), (x+68, y+13),
         (x+38, y+13), edge=INK)
    line(IVORY, (x+40, y+10), (x+67, y+10))
    box(x+36, y+6, x+39, y+16, GOLD, INK)
    # Hammer, wrench and a tray of cartridges.
    line(INK, (x+78, y+16), (x+86, y+6), width=4)
    line(WOOD, (x+78, y+16), (x+86, y+6), width=2)
    poly(STEEL, (x+79, y+4), (x+82, y), (x+92, y+7), (x+89, y+11), edge=INK)
    line(SILVER, (x+82, y+1), (x+90, y+7))
    line(INK, (x+94, y+15), (x+99, y+6), width=4)
    line(TIN, (x+94, y+15), (x+99, y+6), width=2)
    disc(x+99, y+6, 3, SILVER, INK)
    box(x+99, y+3, x+100, y+6, TAN)
    block(x+104, y+5, x+118, y+16, 8, SEAM, LEATHER)
    for i in range(x+106, x+118, 3):
        box(i, y+7, i+1, y+12, BRASS)
        line(GOLD, (i, y+8), (i, y+11))
        dot(i, y+6, SILVER)


def grindstone(x, y):
    oval(x, y+21, 22, 5, SHADE)
    block(x-18, y+7, x+18, y+21, 7, STEEL, NAVY)
    stripes(x-13, y+16, x+13, 4)
    disc(x, y-5, 15, TIN, INK)
    disc(x, y, 15, STEEL, INK)
    disc(x, y, 12, TIN, IRON)
    for i in (-6, -2, 4):
        line(SILVER, (x+i, y-18), (x+i, y-16))
    poly(IRON, (x-7, y+15), (x-4, y), (x+4, y), (x+7, y+15), edge=INK)
    disc(x, y, 5, STEEL, INK)
    disc(x, y, 3, BRASS, INK)
    line(INK, (x, y), (x+11, y-6), width=4)
    line(SILVER, (x, y), (x+11, y-6), width=2)
    disc(x+11, y-6, 3, WOOD, INK)
    dot(x+10, y-7, TAN)
    block(x-22, y-6, x-14, y+2, 4, SILVER, STEEL)


def powder(x, y):
    # Red powder kegs with two iron hoops and a bung in the head.
    oval(x+1, y+19, 11, 5, SHADE)
    oval(x, y+16, 10, 5, WINE, INK)
    box(x-10, y, x+10, y+16, RED, INK)
    box(x+5, y+1, x+9, y+16, WINE)
    for j in (y+5, y+14):
        line(INK, (x-10, j), (x-6, j+2), (x+6, j+2), (x+10, j), width=4)
        line(STEEL, (x-10, j), (x-6, j+2), (x+6, j+2), (x+10, j), width=2)
    oval(x, y, 10, 4, CORAL, INK)
    oval(x+4, y, 2, 1, BRASS, INK)


def cage(x, y):
    # Cutaway roof: see the locked stores behind the front rank of bars.
    box(x+3, y+34, x+115, y+72, SHADE)
    block(x, y, x+112, y+65, 5, TIN, DEEP)
    grating(x+2, y+44, x+110, y+66)
    for i in range(x+9, x+110, 9):
        line(IRON, (i, y+7), (i, y+44), width=2)
    case(x+8, y+23)
    case(x+9, y+10, True)
    case(x+75, y+10)
    for i, j in ((61, 21), (86, 35), (70, 38), (97, 40)):
        powder(x+i, y+j)
    case(x+9, y+40)
    for i in range(x+4, x+112, 8):
        box(i-1, y+23, i+1, y+65, STEEL, INK)
    for i in (x, x+106):
        block(i, y, i+6, y+68, 23, STEEL, IRON)
        line(TIN, (i+1, y+1), (i+1, y+22))
    for j in (y+19, y+60):
        block(x, j, x+112, j+7, 3, TIN, IRON)
        for i in (x+3, x+35, x+77, x+109):
            dot(i, j+5, SILVER)
    block(x+33, y+18, x+79, y+68, 5, SILVER, NAVY)
    line(IVORY, (x+36, y+19), (x+76, y+19))
    plate(x+37, y+26, x+75, y+64, 4, IRON)
    box(x+42, y+29, x+70, y+38, DEEP, INK)
    for i in range(x+46, x+70, 5):
        line(STEEL, (i, y+30), (i, y+37), width=2)
    for j in (y+31, y+54):
        block(x+30, j, x+41, j+6, 2, TIN, STEEL)
    block(x+45, y+47, x+83, y+54, 2, TIN, SEAM)
    disc(x+63, y+46, 6, SILVER, INK)
    disc(x+63, y+46, 3, IRON, INK)
    block(x+55, y+47, x+71, y+59, 2, GOLD, BRASS)
    disc(x+63, y+53, 2, INK)
    box(x+62, y+54, x+64, y+57, INK)
    stripes(x+34, y+69, x+78)


def ammo(x, y):
    # The same red-banded rounds as the gallery's tram, in an open transit case.
    box(x+2, y+10, x+41, y+30, SHADE)
    block(x, y+6, x+39, y+25, 3, BLUE, DEEP)
    for i in (x+4, x+15, x+26):
        stamp(i, y, (
            '....###....', '...#aas#...', '..#waass#..', '..#waass#..', '.#waaasss#.',
            '.#aaaasss#.', '.#rrrrrrd#.', '.#rrrrrrd#.', '.#aaassss#.', '.#########.',
            '.#ggbbbbd#.', '.#ggbbbbd#.', '.#ggbbbbd#.', '.#ggbbbbd#.', '.#ggbbbbd#.',
            '.#ggbbbbd#.', '.#ggbbbbd#.', '.#ggbbbbd#.', '###########', '#ggggbbbbd#',
            '###########'), METAL)
    block(x, y+17, x+39, y+28, 2, BLUE, NAVY)
    for i in (x+1, x+34):
        block(i, y+12, i+4, y+28, 3, TIN, STEEL)
    box(x+16, y+20, x+23, y+25, BRASS, INK)


def stores():
    case(462, 89)
    ammo(491, 83)
    powder(488, 106)
    powder(465, 109)
    # Two low islands of cover, off the route to the blast door.
    case(133, 186, True)
    case(160, 189)
    case(153, 175)
    oval(392, 150, 28, 4, SHADE)
    for x, y in ((364, 141), (383, 142), (402, 141), (372, 134), (391, 135)):
        sandbag(x, y)
    cage(421, 197)
    bench(46, 224)
    grindstone(211, 241)


def snap(image):
    # Exact nearest RGB; a lookup per distinct colour, not error diffusion.
    def nearest(rgb):
        return min(PALETTE, key=lambda p: sum((a-b)**2 for a, b in zip(rgb, p)))
    pixels = image.get_flattened_data() if hasattr(image, 'get_flattened_data') else image.getdata()
    table = {c: nearest(c) for c in set(pixels)}
    image.putdata([table[c] for c in pixels])
    return len(set(table.values()))


def build():
    global d
    img = Image.new('RGB', (W, H), INK)
    d = ImageDraw.Draw(img)
    deck()
    wear()
    hull()
    rack(75, spear, (-30, -20, -10, 0, 10, 20, 30))
    rack(177, sabre, (-30, -17, -4, 22))
    blast_door()
    rack(383, rifle, (-32, -19, -6, 7, 20))
    rack(485, axe, (-26, -2, 22))
    sides()
    stands()
    stores()
    sill()
    print(f'{snap(img)} distinct colours')
    return img


def main():
    img = build()
    img.save(OUT / 'armoury_gpt_concept.png')
    img.resize((2*W, 2*H), Image.Resampling.NEAREST).save(OUT / 'armoury_gpt_concept_x2.png')


if __name__ == '__main__':
    main()


