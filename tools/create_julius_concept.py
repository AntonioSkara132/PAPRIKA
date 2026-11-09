"""Concept sheet: Hacker Lord Julius, three outfit variants side by side.

Julius is one of the Republic's three Hacker Lords and runs the largest criminal organisation in
the world. He pays independent hacker groups as his force; his own elite group is the Sokoli.
Each variant has a caption, a 4x enlargement, the sprite at game size and a three-frame sketch of
his teleport.

Colour rules: no navy and gold together (Republic colours), and no black coat (that belongs to
his right hand, Nikola). Metal on him is silver, so there is no gold at all. Half-medieval: no guns.

Deterministic: no randomness except seeded random.Random. Run with /usr/bin/python3.
Writes art/concepts/julius_concept.png.
"""

from pathlib import Path
import random

from PIL import Image, ImageDraw

from create_skamp_cast_concept import (Fig, body, over, place, ground, party, wrap, label,
                                       OUTLINE, WHITE, W, H)
from create_otpornik_ship_art import INK, CREAM, FONT

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/julius_concept.png"

SKIN = (206, 152, 112)
HAIR = (46, 34, 30)
SILVER = (206, 212, 220)
SILVER_DARK = (132, 140, 152)
WINE = (128, 26, 52)
WINE_DARK = (88, 16, 36)
FUR = (238, 232, 218)
SUIT = (232, 224, 200)
SUIT_DARK = (190, 180, 152)
BOTTLE = (36, 104, 66)
EMERALD = (30, 128, 94)
EMERALD_DARK = (18, 86, 62)
PLUM = (104, 48, 96)
PLUM_LIGHT = (156, 90, 146)
LEATHER = (120, 76, 44)
LEATHER_DARK = (82, 50, 28)
CYAN = (90, 255, 255)
MAGENTA = (255, 76, 230)


def face(f, glasses=False, beard=False):
    """Julius's head: dark hair slicked back off the forehead, a trimmed moustache, a smirk."""
    f.line(5, 2, 10, 2, HAIR)
    f.line(5, 3, 10, 3, HAIR)
    f.line(6, 4, 9, 4, SKIN)  # forehead: the hair is combed back
    f.pt(5, 4, HAIR)
    f.pt(10, 4, HAIR)
    f.pt(5, 5, OUTLINE)
    if glasses:  # two round dark lenses on a silver bridge
        f.pt(6, 6, (34, 34, 46))
        f.pt(9, 6, (34, 34, 46))
        f.pt(7, 6, SILVER)
        f.pt(8, 6, SILVER)
    else:
        f.pt(6, 6, INK)
        f.pt(8, 6, INK)
    f.line(6, 7, 9, 7, SKIN)
    f.pt(7, 7, HAIR)  # moustache
    f.pt(8, 7, HAIR)
    f.pt(9, 8, (150, 80, 70))  # smirk on one side
    if beard:
        f.pt(6, 8, HAIR)
        f.pt(7, 8, HAIR)
        f.pt(8, 8, HAIR)


def rings(f, x, y):
    f.pt(x, y, SILVER)


def dotted(f, cells, base, dot, step=3, shift=0):
    """Fill cells with a base colour and a regular dot pattern (the hacker dots)."""
    f.blob(cells, lambda x, y: dot if (x + 2 * y + shift) % step == 0 and y % 2 == 0 else base, outline=None)


# ---------- A: flashy ----------

def julius_a():
    """Wine-red long coat covered in cream dots, a thick cream fur collar, open over a cream
    shirt with silver chains, round dark glasses, silver rings, a cane topped with a big
    silver coin."""
    f = body(skin=SKIN, hair=HAIR, shirt=FUR, trousers=WINE_DARK)
    face(f, glasses=True)
    coat = {(x, y) for y in range(10, 21) for x in range(3, 13) if not (6 <= x <= 9 and y >= 10)}
    coat |= {(x, y) for y in range(17, 21) for x in range(4, 12)} - {(x, y) for y in range(17, 21) for x in (7, 8)}
    dotted(f, coat, WINE, FUR, step=3)
    for x, y in coat:  # outline the coat on the outside only
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1)):
            if (nx, ny) not in coat and not (6 <= nx <= 9 and 10 <= ny <= 16):
                f.pt(nx, ny, OUTLINE)
    for x in range(2, 14):  # fur collar, wider than the shoulders
        f.pt(x, 9, FUR)
    for x in (2, 3, 4, 11, 12, 13):
        f.pt(x, 10, FUR)
    f.pt(1, 9, OUTLINE)
    f.pt(14, 9, OUTLINE)
    f.pt(4, 9, (214, 206, 190))
    f.pt(11, 9, (214, 206, 190))
    for x in (6, 7, 8, 9):  # two silver chains on the shirt
        f.pt(x, 11 + (1 if x in (7, 8) else 0), SILVER)
        f.pt(x, 13 + (1 if x in (7, 8) else 0), SILVER_DARK)
    f.pt(7, 15, SILVER)  # pendant
    f.pt(3, 16, SKIN)
    f.pt(12, 16, SKIN)
    rings(f, 12, 16)
    rings(f, 3, 16)
    f.line(14, 5, 14, 23, (60, 40, 36))  # cane
    f.blob({(x, y) for x in range(13, 16) for y in range(1, 5)} | {(12, 2), (12, 3), (16, 2), (16, 3)},
           lambda x, y: SILVER_DARK if (x, y) == (14, 2) or (x, y) == (14, 3) else SILVER)  # its silver coin top
    f.line(12, 16, 13, 16, SKIN)
    f.box(4, 21, 7, 23, WINE, OUTLINE)  # wine shoes
    f.box(8, 21, 11, 23, WINE, OUTLINE)
    f.line(4, 23, 7, 23, FUR)
    f.line(8, 23, 11, 23, FUR)
    return f.img


# ---------- B: sharp ----------

def julius_b():
    """A cream double-breasted suit, bottle-green shirt, a wine tie with cream dots, a dotted
    magenta pocket square, a wide-brimmed cream hat with a green band, a leather coin purse
    swinging from one hand."""
    f = body(skin=SKIN, hair=HAIR, shirt=SUIT, trousers=SUIT)
    face(f)
    f.box(3, 1, 12, 1, SUIT, OUTLINE)  # brim
    f.line(3, 2, 12, 2, OUTLINE)
    f.line(4, 1, 11, 1, SUIT)
    f.box(5, -2, 10, 0, SUIT, OUTLINE)  # crown
    f.line(6, 0, 9, 0, BOTTLE)  # band
    f.line(3, 2, 12, 2, SUIT_DARK)  # brim underside
    f.pt(2, 2, OUTLINE)
    f.pt(13, 2, OUTLINE)
    for y in range(10, 17):  # jacket shading down the front edge
        f.pt(9, y, SUIT_DARK)
    f.line(6, 9, 9, 9, BOTTLE)  # shirt collar
    f.pt(7, 10, BOTTLE)
    f.pt(8, 10, WINE)  # tie
    f.pt(8, 11, WINE)
    f.pt(8, 12, FUR)
    f.pt(8, 13, WINE)
    f.pt(6, 10, SUIT_DARK)  # lapels
    f.pt(6, 11, SUIT_DARK)
    f.pt(9, 10, SUIT_DARK)
    for y in (13, 15):  # two rows of buttons
        f.pt(6, y, SILVER_DARK)
        f.pt(9, y, SILVER_DARK)
    f.pt(5, 11, MAGENTA)  # pocket square
    f.pt(5, 10, (255, 200, 245))
    for y in range(10, 16):  # sleeves
        for x in (3, 4, 11, 12):
            f.pt(x, y, SUIT if x in (4, 11) else SUIT_DARK)
    f.pt(3, 16, SKIN)
    f.pt(12, 16, SKIN)
    rings(f, 3, 16)
    f.line(8, 17, 8, 20, SUIT_DARK)  # crease between legs
    f.box(4, 21, 7, 23, WINE_DARK, OUTLINE)  # oxblood shoes
    f.box(8, 21, 11, 23, WINE_DARK, OUTLINE)
    f.line(13, 17, 13, 18, LEATHER_DARK)  # purse string from his hand
    f.box(12, 19, 15, 22, LEATHER, OUTLINE)  # coin purse
    f.pt(13, 20, SILVER)
    f.pt(14, 19, LEATHER_DARK)
    return f.img


# ---------- C: merchant prince ----------

def julius_c():
    """An emerald doublet with puffed sleeves slashed to show a dotted plum lining, a plum
    half-cape with white fur trim over one shoulder, a plum beret with a white feather, a
    short beard, silver rings, a fat ledger with a silver clasp under one arm."""
    f = body(skin=SKIN, hair=HAIR, shirt=EMERALD, trousers=EMERALD_DARK)
    face(f, beard=True)
    beret = {(x, y) for x in range(4, 12) for y in (0, 1, 2)} | {(x, 3) for x in range(3, 9)} - {(4, 0), (11, 0)}
    f.blob(beret, lambda x, y: PLUM_LIGHT if y == 0 or (x, y) == (5, 1) else PLUM)  # beret, tilted
    f.line(11, 0, 13, -2, WHITE)  # feather
    f.pt(12, -2, WHITE)
    f.pt(14, -3, WHITE)
    for y in range(10, 16):  # puffed, slashed sleeves
        for x in (2, 3, 4, 11, 12, 13):
            c = PLUM_LIGHT if (x + y) % 3 == 0 else EMERALD
            if (x in (3, 12)) and y % 2 == 0:
                c = (240, 220, 236)  # dots on the lining
            f.pt(x, y, c)
        f.pt(1, y, OUTLINE)
        f.pt(14, y, OUTLINE)
    f.line(5, 16, 10, 16, LEATHER)  # belt
    f.pt(7, 16, SILVER)
    for y in (11, 13, 15):  # doublet lacing
        f.pt(7, y, SILVER)
    f.pt(8, 12, SILVER_DARK)
    f.pt(8, 14, SILVER_DARK)
    cape = {(x, y) for y in range(9, 19) for x in (2, 3, 4) if not (y < 10 and x == 2)}
    f.blob(cape, lambda x, y: FUR if x == 4 or y == 18 else PLUM, outline=OUTLINE)
    f.pt(5, 9, FUR)
    f.pt(6, 9, FUR)
    f.pt(13, 16, SKIN)
    rings(f, 13, 16)
    f.box(11, 11, 14, 15, LEATHER, OUTLINE)  # ledger under his left arm
    f.line(11, 12, 14, 12, (236, 226, 196))
    f.pt(14, 13, SILVER)
    f.box(4, 21, 7, 23, PLUM, OUTLINE)  # soft shoes
    f.box(8, 21, 12, 23, PLUM, OUTLINE)
    f.pt(3, 23, OUTLINE)
    return f.img


# ---------- teleport sketches ----------

FW, FH = 52, 40


def tp_frame(seed):
    return ground(FW, FH, seed)


def fade(spr, k):
    out = spr.copy()
    a = out.getchannel("A").point(lambda v: round(v * k))
    out.putalpha(a)
    return out


def slices(spr, offsets):
    """Cut the sprite into horizontal bands and shift each band sideways."""
    out = Image.new("RGBA", spr.size)
    band = spr.height // len(offsets)
    for i, dx in enumerate(offsets):
        y0 = i * band
        out.alpha_composite(spr.crop((0, y0, spr.width, y0 + band)), (dx, y0))
    return out


def dots_burst(d, cx, cy, seed, colors, n=26, r=12):
    rng = random.Random(seed)
    for _ in range(n):
        x, y = cx + rng.randint(-r, r), cy + rng.randint(-r - 6, r // 2)
        d.point((x, y), fill=rng.choice(colors) + (255,))


def coin(d, x, y):
    d.ellipse((x - 1, y - 1, x + 1, y + 1), fill=SILVER + (255,), outline=SILVER_DARK + (255,))


def tp_a(make):
    """Flashy: he bursts into wine and cream dots and a few silver coins drop where he stood;
    the dots gather where he lands, coat first."""
    mc = party()["mc"]
    j = make()
    f1 = tp_frame(61)
    place(f1, fade(j, 0.35), 14, 34)
    over(f1, lambda d: (dots_burst(d, 14, 20, 1, [WINE, FUR, (200, 60, 90)]),
                        coin(d, 10, 34), coin(d, 18, 35), coin(d, 15, 32)))
    f2 = tp_frame(62)
    over(f2, lambda d: (coin(d, 10, 34), coin(d, 18, 35), coin(d, 15, 32),
                        dots_burst(d, 38, 22, 2, [WINE, FUR, (200, 60, 90)], n=34, r=8)))
    place(f2, mc, 20, 36)
    f3 = tp_frame(63)
    over(f3, lambda d: (coin(d, 10, 34), coin(d, 18, 35), coin(d, 15, 32)))
    place(f3, mc, 20, 36)
    place(f3, j, 38, 34)
    return [(f1, "Wine and cream dots burst off him, and a few silver coins drop."),
            (f2, "The dots gather next to the party."),
            (f3, "He steps out of them, and the coins stay behind.")]


def tp_b(make):
    """Sharp: a clean glitch. He splits into shifted bands in the glitch colours and is gone;
    he arrives the same way in reverse."""
    mc = party()["mc"]
    j = make()
    f1 = tp_frame(71)
    place(f1, slices(j, [0, 2, -2, 3, -1, 2]), 14, 34)
    over(f1, lambda d: [d.line((4, y, 26, y), fill=(CYAN if i % 2 else MAGENTA) + (150,))
                        for i, y in enumerate((8, 14, 21, 27))])
    f2 = tp_frame(72)
    place(f2, mc, 20, 36)
    over(f2, lambda d: ([d.line((30, y, 48, y), fill=(CYAN if i % 2 else MAGENTA) + (200,))
                         for i, y in enumerate(range(6, 34, 3))],
                        d.rectangle((36, 32, 42, 34), fill=(255, 255, 255, 120))))
    f3 = tp_frame(73)
    place(f3, mc, 20, 36)
    place(f3, j, 38, 34)
    over(f3, lambda d: [d.point((x, 32), fill=(CYAN if x % 2 else MAGENTA) + (200,)) for x in range(31, 46, 3)])
    return [(f1, "He splits into shifted bands in cyan and magenta."),
            (f2, "Bands of light stack up next to the party."),
            (f3, "He is standing there; a few glitch dots are left at his feet.")]


def tp_c(make):
    """Merchant prince: loose ledger pages spin around him and he is gone; at the other end
    the pages spin into a ring on the ground and he rises out of it."""
    mc = party()["mc"]
    j = make()
    page = (236, 226, 196)

    def pages(d, cx, cy, r, seed):
        rng = random.Random(seed)
        for k in range(7):
            x, y = cx + rng.randint(-r, r), cy + rng.randint(-r, r // 2)
            d.rectangle((x, y, x + 2, y + 1), fill=page + (255,))
            d.point((x, y + 2), fill=LEATHER_DARK + (200,))

    f1 = tp_frame(81)
    place(f1, fade(j, 0.5), 14, 34)
    over(f1, lambda d: pages(d, 14, 18, 11, 1))
    f2 = tp_frame(82)
    place(f2, mc, 20, 36)
    over(f2, lambda d: (d.ellipse((30, 30, 46, 36), outline=PLUM_LIGHT + (255,)),
                        d.ellipse((32, 31, 44, 35), fill=PLUM + (160,)), pages(d, 38, 26, 8, 2)))
    f3 = tp_frame(83)
    place(f3, mc, 20, 36)
    over(f3, lambda d: d.ellipse((30, 30, 46, 36), outline=PLUM_LIGHT + (120,)))
    place(f3, j, 38, 34)
    return [(f1, "Ledger pages spin around him and he fades."),
            (f2, "A plum ring opens on the ground next to the party, and the pages spin over it."),
            (f3, "He rises out of the ring, already holding the ledger.")]


# ---------- the sheet ----------

BG = (40, 34, 58, 255)
PANEL = (52, 46, 72)
COL = 500
SCALE = 4
FS = 3

VARIANTS = [
    (julius_a, tp_a, "JULIUS  A: flashy",
     "A wine-red long coat covered in cream dots, a thick cream fur collar, open over a cream shirt "
     "with two silver chains. Round dark glasses, silver rings, wine shoes.",
     "Colours: wine, cream and silver. Loud on purpose: he wants the room to know who is paying.",
     "Prop: a cane topped with a big silver coin."),
    (julius_b, tp_b, "JULIUS  B: sharp",
     "A cream double-breasted suit, bottle-green shirt, a wine tie with one cream dot, a magenta "
     "pocket square, a wide-brimmed cream hat with a green band, oxblood shoes.",
     "Colours: cream, bottle green and wine. The tidiest man in any room, and the dots are only on "
     "the tie and pocket square.",
     "Prop: a leather coin purse hanging from one hand for the bribes."),
    (julius_c, tp_c, "JULIUS  C: merchant prince",
     "An emerald doublet with silver lacing and puffed sleeves slashed to show a dotted plum "
     "lining. A plum half-cape with white fur trim, a plum beret with a white feather, a short beard.",
     "Colours: emerald, plum and white. The most half-medieval of the three: a rich merchant.",
     "Prop: a fat ledger with a silver clasp under his arm, every debt in it."),
]


def build():
    sheet = Image.new("RGBA", (14 + COL * 3, 420), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 10), "HACKER LORD JULIUS - one of the Republic's three Hacker Lords, boss of the largest criminal "
           "organisation in the world. Pays hacker groups as his force; his elite group is the Sokoli.",
           font=FONT, fill=CREAM)
    d.text((14, 24), "Powers: teleport, someone else takes the hit (a nearby ally takes the damage meant for him), "
           "bribe. No navy and gold, no black coat (that is Nikola's). Figures at 4x, game size beside.",
           font=FONT, fill=CREAM)
    top = 48
    for i, (make, tp, name, *notes) in enumerate(VARIANTS):
        x = 14 + i * COL
        img = make()
        big = img.resize((W * SCALE, H * SCALE), Image.NEAREST)
        label(d, x, top, name)
        y0 = top + 18
        d.rectangle((x, y0, x + big.width, y0 + big.height), fill=PANEL)
        sheet.alpha_composite(big, (x, y0))
        sheet.alpha_composite(img, (x + big.width + 6, y0 + big.height - H))
        tx, ty = x + big.width + 40, y0
        for para in notes:
            for ln in wrap(d, para, COL - (tx - x) - 20):
                d.text((tx, ty), ln, font=FONT, fill=CREAM)
                ty += 12
            ty += 6
        sy = y0 + big.height + 14
        d.text((x, sy), "Teleport sketch:", font=FONT, fill=CREAM)
        sy += 16
        for k, (fr, cap) in enumerate(tp(make)):
            fx = x + k * (FW * FS + 8)
            sheet.alpha_composite(fr.resize((FW * FS, FH * FS), Image.NEAREST), (fx, sy))
            d.rectangle((fx - 1, sy - 1, fx + FW * FS, sy + FH * FS), outline=INK)
            for j, ln in enumerate(wrap(d, f"{k + 1}. {cap}", FW * FS)):
                d.text((fx, sy + FH * FS + 4 + j * 12), ln, font=FONT, fill=CREAM)
    return sheet


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    build().convert("RGB").save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
