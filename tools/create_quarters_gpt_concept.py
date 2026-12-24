#!/usr/bin/env python3
"""The Crew Quarters aboard Sevina's flagship. Render at one pixel per game pixel."""

from pathlib import Path

from PIL import Image, ImageDraw


OUT = Path(__file__).resolve().parents[1] / 'art/concepts'
W, H = 520, 280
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
BROWN, WOOD, TAN, SAND, LEATHER, COFFEE = [PALETTE[i] for i in (27, 55, 52, 20, 9, 23)]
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


def rose(x, y, r, color):
    disc(x, y, r, None, color)
    a = r*2//3
    for dx, dy in ((a, a), (-a, a)):
        line(color, (x-dx, y-dy), (x+dx, y+dy))
    poly(color, (x, y-r-2), (x+2, y-2), (x+r+2, y), (x+2, y+2),
         (x, y+r+2), (x-2, y+2), (x-r-2, y), (x-2, y-2))


def deck():
    # Broad, low-contrast riveted plates. Keep obstructions much darker than seams.
    box(0, 52, W-1, H-18, SEAM)
    for y in range(56, H-18, 16):
        for x in range(8, W, 24):
            box(x, y, x+22, y+14, IRON)
            dot(x+2, y+2, STEEL)
    rose(260, 156, 19, BRASS)
    disc(260, 156, 3, IRON, BRASS)
    dot(260, 156, GOLD)
    for dx, dy in ((0, 19), (19, 0), (0, -19), (-19, 0)):
        disc(260+dx, 156+dy, 1, GOLD)
    for x, y in ((249, 141), (240, 156), (265, 173), (273, 155)):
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


def hull():
    block(9, 2, W-10, 61, 6, BLUE, NAVY)
    line(GOLD, (12, 9), (W-13, 9))
    block(9, 54, W-10, 63, 3, BLUE, DEEP)
    line(BRASS, (11, 59), (W-12, 59))
    for x in (24, 118, 212, 308, 402, 496):
        block(x-6, 4, x+6, 64, 5, STEEL, DEEP)
        lamp(x, 30)


def sides():
    for x, top, end in ((0, 5, 146), (0, 187, H-13), (W-16, 5, H-13)):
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
    block(10, H-18, W-11, H-3, 6, BLUE, NAVY)
    line(GOLD, (11, H-10), (W-12, H-10))
    railing(143, H-31, True)
    for right in (False, True):
        for step in range(3):
            width = 32-step*8
            i = W-width if right else 0
            j = H-28+step*8
            block(i, j, i+width-1, j+15, 6, BLUE, NAVY)
            line(BRASS, (i+1, j+8), (i+width-2, j+8))
        lamp(W-19 if right else 18, H-25)
        for step in range(3):
            width = 8*(3-step)
            i = W-width if right else 0
            j = 2+step*8
            box(i, j, i+width-1, j+7, INK)
            u = i if right else i+width-1
            block(u-7 if right else u, j, u if right else u+7, j+13, 4, BLUE, DEEP)
            line(BRASS, (u-7 if right else u, j+6), (u if right else u+7, j+6))


def wear():
    for x, y in ((89, 143), (253, 80), (410, 94), (337, 185), (149, 233)):
        oil(x, y)
    blast_scar(174, 123, -1)
    blast_scar(385, 170)
    for x, y in ((62, 187), (113, 118), (182, 198), (210, 149), (279, 113),
                 (302, 172), (362, 82), (367, 151), (407, 251), (469, 183)):
        line(SEAM, (x, y), (x+8, y-4))
        line(STEEL, (x+1, y+1), (x+6, y-2))


def bunk(x, y, reverse=False, rumpled=None):
    """Two berths, with a shared ladder at the foot and exposed steel frames."""
    def u(offset):
        return x+60-offset if reverse else x+offset

    box(x+2, y+42, x+62, y+56, SHADE)
    for i in (x+2, x+54):
        block(i, y, i+4, y+43, 3, TIN, IRON)
    box(x+5, y+1, x+55, y+4, STEEL, INK)
    for level in (1, 0):
        t = y+3+level*25
        plate(x+2, t, x+58, t+15, 2, SILVER)
        box(x+3, t+2, x+57, t+11, IVORY)
        # Short pillow and an exposed strip of sheet at the head.
        p = u(11)
        plate(p-6, t+1, p+6, t+11, 2, SILVER)
        plate(p-5, t+2, p+5, t+8, 1, WHITE, None)
        dot(p+4, t+7, IVORY)
        # One corner of the cover has been thrown back on some bunks.
        a, b = (31, 22) if level == rumpled else (20, 20)
        poly(NAVY, (u(a), t), (u(56), t), (u(58), t+2), (u(58), t+15),
             (u(b), t+15), (u(b), t+10), edge=INK)
        poly(BLUE, (u(a+1), t+1), (u(56), t+1), (u(57), t+2),
             (u(57), t+10), (u(b+1), t+10))
        line(SILVER, (u(a+1), t+1), (u(b+1), t+10))
        if level == rumpled:
            poly(NAVY, (u(a), t+2), (u(a+5), t+9), (u(b+3), t+9))
            line(BLUE, (u(b+6), t+8), (u(a), t+6))
        for k in (42, 44):
            line(GOLD if k == 44 else BRASS, (u(k), t+1), (u(k), t+10))
            line(BRASS, (u(k), t+11), (u(k), t+14))
        block(x+1, t+15, x+59, t+20, 1, SILVER, STEEL)
    for i in (x, x+56):
        block(i, y+9, i+4, y+54, 4, SILVER, STEEL)
        for j in (y+21, y+46):
            dot(i+2, j, IVORY)
    i = u(50)
    for j in range(y+24, y+51, 7):
        box(i-5, j, i+5, j+2, TIN, INK)
    for k in (i-5, i+5):
        block(k-1, y+15, k+1, y+54, 2, SILVER, TIN)


def jacket(x, y):
    # A uniform left over the side rail; one sleeve hangs below the hem.
    stamp(x, y, (
        '.....#####.......', '...##uuuub##.....', '..#gguuuuugg##...',
        '.#bbbnngnnbbbb#..', '.#uununbuuunnn#..', '.#uununbuun#un#..',
        '.#un#uuuuun#un#..', '.#un#uugnunn#un#.', '.#un#uunuuun#un#.',
        '#un#nuuguuun#un#.', '#gb#nuunuuun#un#.', '.###nuuguuun#un#.',
        '...#nuunuuun#un#.', '...#bbbbbbbb#un#.', '...##########un#.',
        '.............#gb#', '..............##.'),
          {'#': INK, 'g': GOLD, 'b': BRASS, 'u': BLUE, 'n': NAVY})


def boots(x, y):
    for i, j in ((x, y), (x+8, y+2)):
        oval(i, j+7, 5, 2, SHADE)
        plate(i-4, j+3, i+2, j+7, 1, BROWN)
        box(i-2, j, i+2, j+5, WOOD, INK)
        line(TAN, (i-1, j+1), (i+1, j+1))


def lockers():
    box(28, 110, 93, 136, SHADE)
    block(25, 94, 90, 133, 6, SILVER, IRON)
    for n in range(5):
        x = 25+n*13
        box(x, 101, x+13, 131, TIN if n%2 else STEEL, INK)
        for y in (104, 106):
            line(SEAM, (x+3, y), (x+10, y))
        box(x+9, 114, x+11, 118, BRASS, INK)
    # A locker left ajar, with a jacket inside.
    box(52, 102, 63, 130, DEEP)
    poly(BLUE, (54, 108), (58, 105), (62, 108), (62, 125), (54, 125), edge=INK)
    line(BRASS, (58, 108), (58, 120))
    poly(IRON, (51, 101), (56, 106), (56, 136), (51, 131), edge=INK)


def laundry():
    cord = ((18, 66), (39, 72), (66, 76), (87, 76), (119, 68))
    line(INK, *cord, width=3)
    line(SAND, *cord)
    for x, y in (cord[0], cord[-1]):
        disc(x, y, 2, TIN, INK)
    # One sailor's shirt, two socks and a striped hand towel.
    poly(IVORY, (29, 75), (35, 70), (40, 71), (42, 74), (45, 72), (49, 73),
         (53, 80), (48, 82), (47, 80), (46, 91), (33, 89), (35, 78), (32, 80), edge=INK)
    line(BLUE, (37, 72), (42, 78), (47, 74), width=2)
    line(SILVER, (35, 87), (45, 89))
    for x, y in ((60, 75), (71, 76)):
        stamp(x, y, ('..#####', '..#www#', '..#uuu#', '..#www#', '..#www#', '..#www#',
                     '..#www#', '.#wwww#', '#wwwwa#', '#aaaaa#', '.#####.'),
              {'#': INK, 'w': IVORY, 'u': BLUE, 'a': SILVER})
    poly(RED, (87, 76), (103, 72), (104, 90), (88, 94), edge=INK)
    line(WINE, (89, 78), (90, 92), width=2)
    for y in (88, 90):
        line(SAND, (89, y), (103, y-3))
    for x, y in ((36, 70), (48, 73), (64, 75), (75, 76), (89, 76), (101, 73)):
        box(x, y-2, x+1, y+1, TAN)


def orders():
    # Republic blue, with the ship's gold compass and a gold hem.
    block(221, 12, 251, 16, 1, GOLD, BRASS)
    poly(BLUE, (224, 15), (248, 15), (248, 51), (236, 58), (224, 51), edge=INK)
    for x in (226, 245):
        box(x, 16, x+1, 50, NAVY)
    line(GOLD, (225, 49), (236, 55), (247, 49), width=2)
    rose(236, 33, 8, GOLD)
    disc(236, 33, 2, BRASS, GOLD)
    # Overlapping watch lists and a small photograph pinned to the cork.
    block(254, 18, 299, 51, 2, TAN, WOOD)
    box(256, 22, 297, 49, TAN, BROWN)
    for x, y, w, h, c in ((259, 25, 12, 15, SAND), (274, 24, 10, 11, WHITE),
                          (284, 31, 10, 14, SAND), (266, 33, 13, 13, IVORY)):
        box(x, y, x+w, y+h, c, LEATHER)
        box(x+w//2, y, x+w//2+1, y+1, WINE)
        for dy in range(4, h-1, 3):
            line(LEATHER, (x+3, y+dy), (x+w-3-dy%2, y+dy))
    box(275, 27, 282, 32, BLUE)
    disc(279, 29, 1, SAND)
    box(277, 31, 281, 32, NAVY)


def mug(x, y):
    box(x+1, y+1, x+5, y+4, SILVER, INK)
    box(x-3, y, x+3, y+5, IVORY, INK)
    line(SILVER, (x+2, y+2), (x+2, y+4))
    oval(x, y, 3, 2, WHITE, INK)
    line(BROWN, (x-1, y), (x+1, y))


def pot(x, y, lid):
    box(x-10, y+1, x+10, y+4, STEEL, INK)
    plate(x-7, y, x+7, y+9, 2, TIN, INK)
    box(x+3, y+1, x+6, y+7, IRON)
    line(SILVER, (x-5, y+2), (x-5, y+7))
    oval(x, y, 7, 3, SILVER, INK)
    if lid:
        box(x-2, y-4, x+2, y-1, STEEL, INK)
    else:
        oval(x, y, 5, 2, CORAL, WINE)
        line(INK, (x+1, y), (x+5, y-8), width=3)
        line(TAN, (x+1, y), (x+5, y-8))


def galley():
    grating(411, 58, 488, 80)
    # Hood and duct over the hot end of the range.
    block(423, 7, 441, 23, 3, TIN, IRON)
    poly(STEEL, (413, 24), (422, 15), (442, 15), (451, 24), edge=INK)
    block(410, 23, 454, 30, 2, TIN, SEAM)
    for i, c in enumerate((RED, GREEN, GREEN, RED)):
        box(424+i*5, 27, 425+i*5, 28, c)
    block(410, 47, 489, 74, 11, SILVER, STEEL)
    block(410, 47, 454, 74, 11, IRON, STEEL)
    box(414, 63, 450, 72, SEAM, INK)
    line(TIN, (419, 65), (445, 65))
    for x in (421, 443):
        oval(x, 53, 9, 4, WINE, INK)
        for i in (-5, 0, 5):
            box(x+i-1, 60, x+i+1, 62, RED, INK)
    pot(421, 42, False)
    line(SILVER, (418, 38), (417, 36), (419, 34), (418, 32))
    line(TIN, (421, 37), (422, 35), (421, 34))
    pot(443, 43, True)
    for x in (455, 472):
        box(x, 59, x+17, 74, NAVY, INK)
        line(BRASS, (x+6, 62), (x+11, 62))
    # Tall coffee urn with side handles, lid and a brass tap.
    block(466, 48, 486, 55, 3, STEEL, SEAM)
    box(464, 33, 488, 38, TIN, INK)
    plate(468, 29, 484, 51, 3, TIN)
    box(479, 31, 483, 48, STEEL)
    line(IVORY, (470, 32), (470, 46))
    oval(476, 29, 8, 3, SILVER, INK)
    box(474, 25, 478, 28, BRASS, INK)
    box(472, 40, 480, 43, BRASS, INK)
    box(474, 42, 477, 47, GOLD, INK)
    mug(459, 49)


def table(x, y, width, depth):
    box(x+2, y+14, x+width+2, y+depth+16, SHADE)
    for i in (x+3, x+width-8):
        block(i, y+depth, i+5, y+depth+15, 2, TIN, IRON)
        box(i-1, y+depth+12, i+6, y+depth+15, STEEL, INK)
    block(x, y, x+width, y+depth+5, depth, TAN, WOOD)
    line(SAND, (x+1, y+1), (x+width-1, y+1))
    for i in (x+1, x+width-4):
        box(i, y, i+3, y+depth+5, STEEL, INK)
        dot(i+2, y+depth+3, SILVER)


def stool(x, y):
    oval(x+1, y+9, 10, 4, SHADE)
    for i in (x-6, x+3):
        box(i, y, i+3, y+10, STEEL, INK)
    oval(x, y+3, 9, 5, WOOD, INK)
    oval(x, y, 9, 5, TAN, INK)
    line(SAND, (x-4, y-3), (x+4, y-3))


def card_game():
    # A small off-duty patch of the Kizaru's dotted navy deck.
    plate(294, 85, 387, 143, 5, DEEP)
    plate(294, 83, 387, 141, 5, NAVY)
    plate(297, 85, 384, 139, 4, None, BRASS)
    for y in range(89, 138, 4):
        for x in range(301 + (y-89)%8, 382, 8):
            dot(x, y, BRASS)
    stool(334, 87)
    table(317, 94, 58, 24)
    mug(364, 99)
    for x, y, suit in ((327, 101, WINE), (332, 99, INK), (337, 100, WINE),
                       (351, 106, INK), (356, 108, WINE)):
        box(x, y, x+6, y+8, WHITE, INK)
        disc(x+3, y+4, 1, suit)
        dot(x+1, y+1, suit)
        dot(x+5, y+7, suit)
    for x, y in ((336, 114), (345, 111), (349, 101)):
        oval(x, y, 2, 1, GOLD, BROWN)
    block(324, 110, 331, 117, 5, RED, IVORY)
    stool(369, 130)
    stool(302, 113)
    # The last hand scattered off the edge of the mat.
    poly(IVORY, (280, 114), (287, 111), (290, 119), (283, 122), edge=INK)
    disc(285, 116, 1, WINE)
    poly(RED, (291, 124), (297, 126), (294, 134), (288, 132), edge=INK)
    line(SAND, (292, 125), (295, 126))
    for i, j in ((297, 132), (285, 127), (283, 132)):
        oval(i, j, 2, 1, GOLD, BROWN)


def bench(x, y, width):
    box(x+3, y+8, x+width, y+15, SHADE)
    for i in (x+5, x+width-9):
        box(i, y+6, i+4, y+14, STEEL, INK)
    block(x, y, x+width, y+9, 5, TAN, WOOD)
    line(SAND, (x+1, y+1), (x+width-1, y+1))
    for i in (x+6, x+width-8):
        dot(i, y+3, BROWN)


def bowl(x, y, full):
    oval(x, y+3, 7, 4, SILVER, INK)
    oval(x, y, 7, 4, IVORY, INK)
    oval(x, y, 5, 2, CORAL if full else SILVER, WINE if full else TIN)
    if full:
        dot(x-2, y+1, GOLD)
        dot(x+1, y, GREEN)


def mess():
    bench(227, 194, 134)
    table(220, 205, 146, 25)
    bench(217, 241, 134)
    for x, y, full in ((243, 220, True), (268, 211, False), (338, 218, True)):
        bowl(x, y, full)
        line(INK, (x+8, y+7), (x+12, y), width=3)
        line(SILVER, (x+8, y+7), (x+12, y))
        disc(x+12, y, 2, SILVER, INK)
    mug(234, 210)
    mug(322, 211)
    # Bread on a board, two slices cut and a knife abandoned next to it.
    plate(282, 218, 312, 228, 2, WOOD, BROWN)
    plate(285, 215, 301, 224, 4, TAN)
    for i in (289, 294, 299):
        line(SAND, (i, 217), (i-2, 220))
    for i in (302, 306):
        plate(i, 217, i+5, 225, 2, SAND, BROWN)
    line(INK, (297, 212), (312, 210), width=4)
    line(SILVER, (297, 212), (306, 211), width=2)
    line(WOOD, (307, 211), (312, 210))
    # Spilt coffee just off the end of the bench.
    for i, j, rx, ry in ((188, 219, 10, 4), (196, 217, 6, 3), (179, 216, 4, 2),
                         (172, 221, 2, 1), (185, 225, 2, 1)):
        oval(i, j, rx, ry, COFFEE)
    line(WOOD, (182, 219), (185, 219))
    stamp(194, 210, ('....####...', '...#a..a#..', '..########.', '.#awwwwwww#',
                     '#a#abwwwww#', '#a##baaaaa#', '#a##baaaa#.', '.########..'),
          {'#': INK, 'a': SILVER, 'w': IVORY, 'b': BROWN})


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
    sides()
    orders()
    galley()
    for x in (71, 165, 355):
        plate(x-37, 13, x+37, 66, 6, IRON)
        plate(x-34, 16, x+34, 64, 5, DEEP)
        bunk(x-30, 18, reverse=x == 165, rumpled=0 if x == 165 else None)
    case(128, 79, True)
    case(156, 80)
    boots(195, 79)
    lockers()
    laundry()
    bunk(25, 197, rumpled=1)
    jacket(47, 211)
    case(91, 225, True)
    boots(109, 211)
    for y in (105, 190):
        bunk(435, y, reverse=True, rumpled=0 if y == 190 else None)
    case(404, 142)
    case(403, 221, True)
    card_game()
    mess()
    sill()
    print(f'{snap(img)} distinct colours')
    return img


def main():
    img = build()
    img.save(OUT / 'quarters_gpt_concept.png')
    img.resize((2*W, 2*H), Image.Resampling.NEAREST).save(OUT / 'quarters_gpt_concept_x2.png')


if __name__ == '__main__':
    main()
