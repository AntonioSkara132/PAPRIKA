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
GUNS = (80, 200, 320, 440, 560)
CANNON = OUT.parents[1] / 'assets/art/artichoke/objects/republic_cannon.png'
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
            dot(x+2, y+2, STEEL)
    for x in GUNS:
        grating(x-40, 56, x+40, 87)
    rose(320, 166, 19, BRASS)
    disc(320, 166, 3, IRON, BRASS)
    dot(320, 166, GOLD)
    for dx, dy in ((0, 19), (19, 0), (0, -19), (-19, 0)):
        disc(320+dx, 166+dy, 1, GOLD)
    for x, y in ((309, 151), (300, 166), (325, 183), (333, 165)):
        line(IRON, (x, y), (x+3, y-1))
    # Magazine tramway, recessed so soldiers can cross it.
    box(8, 201, 631, 220, SEAM)
    for x in range(20, 625, 20):
        box(x, 201, x+4, 220, IRON)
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
    oval(x+s, y, 4, 2, SOOT)
    line(TIN, (x-5, y+2), (x-3, y+3), (x, y+3))
    line(SEAM, (x-12*s, y+6), (x-16*s, y+8))


def casing(x, y, s):
    line(SHADE, (x, y+3), (x+7*s, y), width=3)
    for dy, color in ((1, WOOD), (0, BRASS), (-1, GOLD)):
        line(color, (x, y+dy), (x+6*s, y-3+dy))
    box(x-1, y-1, x+1, y+2, BROWN, BRASS)
    line(BRASS, (x+6*s, y-5), (x+8*s, y-2))


def wear():
    for x, y in ((51, 91), (293, 101), (580, 81), (354, 230)):
        oil(x, y)
    blast_scar(151, 110)
    blast_scar(522, 178, -1)
    blast_scar(95, 231)
    for x, y in ((64, 154), (221, 175), (299, 112), (435, 182), (548, 164), (470, 232)):
        line(SEAM, (x, y), (x+8, y-4))
        line(STEEL, (x+1, y+1), (x+6, y-2))
    for x, y, s in ((108, 136, 1), (124, 132, -1), (118, 141, 1), (236, 117, 1),
                    (255, 108, -1), (365, 94, 1), (504, 114, -1), (512, 122, 1)):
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


def port(x, n):
    plate(x-41, 12, x+41, 55, 9, IRON)
    plate(x-38, 14, x+38, 52, 8, SEAM)
    plate(x-36, 16, x+36, 49, 7, INK)
    line(TIN, (x-36, 43), (x-29, 50), (x+29, 50), (x+36, 43))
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


def hull():
    block(9, 2, 630, 61, 6, BLUE, NAVY)
    line(GOLD, (12, 9), (627, 9))
    block(9, 54, 630, 63, 3, BLUE, DEEP)
    line(BRASS, (11, 59), (628, 59))
    for x in (24, 140, 260, 380, 500, 616):
        block(x-6, 4, x+6, 64, 5, STEEL, DEEP)
        lamp(x, 30)
    for n, x in enumerate(GUNS):
        port(x, n)


def cannon_sprite():
    """Keep the Artichoke sprite's exact pixel clusters, using the ship palette."""
    # Distinguish the blue armour from the metal trim when reducing the source
    # colours. A nearest-colour pass alone would flatten both to the same grey.
    groups = {
        INK: '1d2b38 202d37 25333f', DEEP: '2d3942 283a68',
        NAVY: '2f4377', BLUE: '3f5a9a', STEEL: '707b79', IRON: '4c5151',
        TIN: '8fa3cc 93a6cf', SILVER: '9fb0d6 a9bce4 a3b4dc',
        WHITE: 'f8fbfd', IVORY: 'c5cac0 c1c5b7', BRASS: 'b8862e',
        GOLD: 'f5c34c ffd17b ffd480 ffe08a', CORAL: 'd45c3c',
        RED: 'bd5c3e', SAND: 'ffbb72 f5ae64',
    }
    colors = {tuple(bytes.fromhex(c)): col for col, group in groups.items() for c in group.split()}
    source = Image.open(CANNON).convert('RGBA')
    sprite = Image.new('RGB', source.size, INK)
    mask = Image.new('1', source.size)
    for y in range(source.height):
        for x in range(source.width):
            r, g, b, a = source.getpixel((x, y))
            if a:
                sprite.putpixel((x, y), colors[r, g, b])
                mask.putpixel((x, y), 1)
    # Keep a thin lit edge where the two yellow tones collapse to palette gold.
    face = ImageDraw.Draw(sprite)
    face.line((28, 16, 35, 16), LIGHT)
    face.line((44, 17, 52, 17), LIGHT)
    face.line((35, 33, 44, 33), WINE)
    return sprite, mask


def gun(x, n, sprite, mask):
    # Short runners behind each mount. The second carriage is in recoil.
    y = 50 if n == 1 else 39
    for dx in (-25, 25):
        box(x+dx-2, 73, x+dx+2, 119, STEEL, SHADE)
        line(TIN, (x+dx-1, 73), (x+dx-1, 118))
    stripes(x-34, 120, x+34, 6)
    if n == 4:
        blast_scar(x-11, 121, -1)
    # Just the neck of the barrel is visible above the low housing.
    box(x-9, 29, x+9, y+6, STEEL, INK)
    box(x-5, 30, x-2, y+5, SILVER)
    plate(x-11, 26, x+11, 32, 2, IRON)
    line(GOLD if n == 1 else TIN, (x-8, 27), (x+8, 27))
    box(x-36, y+35, x+37, y+42, SHADE)
    left = x - sprite.width//2
    for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
        img.paste(INK, (left+dx, y+dy, left+dx+sprite.width, y+dy+sprite.height), mask)
    img.paste(sprite, (left, y), mask)


def shell(x, y):
    stamp(x-5, y, (
        '....###....', '...#aas#...', '..#waass#..', '..#waass#..', '.#waaasss#.',
        '.#aaaasss#.', '.#rrrrrrd#.', '.#rrrrrrd#.', '.#aaassss#.', '.#########.',
        '.#ggbbbbd#.', '.#ggbbbbd#.', '.#ggbbbbd#.', '.#ggbbbbd#.', '.#ggbbbbd#.',
        '.#ggbbbbd#.', '.#ggbbbbd#.', '.#ggbbbbd#.', '###########', '#ggggbbbbd#',
        '###########'), {'#': INK, 'a': SILVER, 's': STEEL, 'w': IVORY, 'r': RED,
                         'g': GOLD, 'd': WOOD, 'b': BRASS})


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
    oval(175, 172, 28, 4, SHADE)
    for x, y in ((147, 163), (166, 164), (185, 163), (155, 156), (174, 157)):
        sandbag(x, y)
    case(458, 137, True)
    case(435, 145)
    case(35, 221)
    case(63, 221, True)
    case(39, 207)
    case(573, 221)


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
    railing(265, 229, True)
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


def build():
    """Draws the room (once) and returns it; tools/build_flagship_world.py uses it as the area."""
    deck()
    wear()
    hull()
    sprite, mask = cannon_sprite()
    for n, x in enumerate(GUNS):
        gun(x, n, sprite, mask)
    sides()
    cover()
    cart(381)
    sill()
    print(f'{snap(img)} distinct colours')
    return img


def main():
    build()
    img.save(OUT / 'gun_gallery_gpt_concept.png')
    img.resize((2*W, 2*H), Image.Resampling.NEAREST).save(OUT / 'gun_gallery_gpt_concept_x2.png')


if __name__ == '__main__':
    main()
