"""Concept sheet: Dvornik, Kizaru of the Republic, with the two Admins who come with him to Smokva.

Dvornik is one of the Kizaru, the Republic's three top elite fighters (level 14). He comes to
Smokva with Republic soldiers and two Admins, holds the barman Krešo hostage, and loses; the squad
takes his Elite Armor and lets him go. He is a vain, mean aristocrat who cannot stand dirt.

The sheet shows three variants of Dvornik (4x and game size), the two Admins (one of them holding
Krešo on a chain), and small action sketches of Dvornik's powers and his weak points.

Colour rules: Republic navy and gold. His Elite Armor is mostly gold, polished like a mirror, with
navy underneath. White gloves. No black coat (that belongs to Nikola), not Julius's cream suit.
Half-medieval: a crossbow, no guns.

Deterministic: no randomness except seeded random.Random. Run with /usr/bin/python3.
Writes art/concepts/dvornik_concept.png.
"""

from pathlib import Path
import math
import random

from PIL import Image, ImageDraw, ImageFont

from create_skamp_cast_concept import (Fig, body, over, place, wrap, label, sprite, party,
                                       OUTLINE, WHITE, NAVY, GOLD, GOLD_DARK, W, H)
from create_otpornik_ship_art import INK, CREAM, FONT

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/dvornik_concept.png"
TITLE_FONT = ImageFont.load_default(size=18)

SKIN = (234, 190, 156)  # pale: he stays out of the sun
HAIR = (58, 38, 30)
HAIR_SHINE = (112, 80, 60)  # the oiled parting
NAVY_DARK = (30, 34, 64)
NAVY_LIGHT = (70, 82, 132)
GOLD_LIGHT = (255, 226, 120)
GOLD_HI = (255, 250, 222)  # mirror glint
WOOD = (120, 78, 46)
WOOD_DARK = (82, 52, 30)
LAVENDER = (196, 168, 255)  # Banishing bolt tips, as on assets/art/items/banishing_arrow.png
LAV_DARK = (140, 110, 220)
IRON = (128, 132, 146)
IRON_DARK = (84, 88, 102)
ROPE = (204, 170, 112)
OLD_SKIN = (212, 160, 124)
GREY = (176, 174, 170)
SCROLL = (236, 224, 190)
RED = (255, 64, 64)  # the warning colour powers use on the ground
BEER = (214, 150, 40)
MUD = (100, 72, 44)

GOLDS = {GOLD, GOLD_DARK, GOLD_LIGHT, GOLD_HI}


# ---------- drawing helpers ----------

def plate(f, cells, glints=(), outline=OUTLINE):
    """A polished gold plate: light on its left edge, dark on its right, bright glints."""
    cells = set(cells)
    rows = {}
    for x, y in cells:
        lo, hi = rows.get(y, (x, x))
        rows[y] = (min(lo, x), max(hi, x))

    def shade(x, y):
        if (x, y) in glints:
            return GOLD_HI
        lo, hi = rows[y]
        if x == hi and hi > lo:
            return GOLD_DARK
        if x == lo and hi > lo:
            return GOLD_LIGHT
        return GOLD

    f.blob(cells, shade, outline=outline)


def behind(f, cells, fill):
    """Paint only where the figure is still empty, so the shape sits behind the body."""
    px = f.img.load()
    for x, y in cells:
        ix, iy = f.at(x, y)
        if 0 <= ix < W and 0 <= iy < H and px[ix, iy][3] == 0:
            px[ix, iy] = (fill(x, y) if callable(fill) else fill) + (255,)


def gloves(f, left=True, right=True):
    if left:
        for p in ((3, 15), (4, 15), (3, 16)):
            f.pt(*p, WHITE)
    if right:
        for p in ((11, 15), (12, 15), (12, 16)):
            f.pt(*p, WHITE)


def greaves(f):
    """Gold shin plates and pointed gold sabatons over navy trousers."""
    plate(f, {(x, y) for x in (5, 6, 7) for y in (19, 20)}, glints={(5, 19)}, outline=None)
    plate(f, {(x, y) for x in (9, 10, 11) for y in (19, 20)}, glints={(9, 19)}, outline=None)
    f.box(4, 21, 7, 23, GOLD, OUTLINE)
    f.box(8, 21, 11, 23, GOLD, OUTLINE)
    f.line(5, 22, 6, 22, GOLD_LIGHT)
    f.line(9, 22, 10, 22, GOLD_LIGHT)
    f.pt(5, 22, GOLD_HI)


def cuirass(f, glints):
    """The breastplate over the chest, with a navy belt and a gold buckle."""
    plate(f, {(x, y) for x in range(5, 11) for y in range(10, 16)}, glints=glints, outline=None)
    f.line(7, 11, 7, 14, GOLD_LIGHT)  # the ridge down the middle
    f.line(5, 16, 10, 16, NAVY)
    f.pt(7, 16, GOLD_LIGHT)
    f.pt(8, 16, GOLD)


def pauldrons(f, wide=1):
    left = {(x, y) for x in range(3 - wide, 6) for y in (9, 10, 11)} - {(3 - wide, 9)}
    right = {(x, y) for x in range(10, 13 + wide) for y in (9, 10, 11)} - {(12 + wide, 9)}
    plate(f, left, glints={(3, 10), (4, 9)})
    plate(f, right, glints={(11, 9)})


def dvornik_face(f, visor=False):
    """Neat dark hair with a hard side parting, eyebrows up, eyes half shut, a thin waxed moustache
    and a small mouth turned down: he is looking down his nose at you."""
    f.pt(5, 5, OUTLINE)
    f.pt(10, 5, OUTLINE)
    f.line(6, 5, 9, 5, SKIN)
    if visor:
        f.box(5, 4, 10, 6, GOLD)
        f.line(6, 6, 9, 6, INK)  # the eye slit
        f.pt(5, 4, GOLD_LIGHT)
        f.pt(6, 5, GOLD_HI)
        f.pt(10, 5, GOLD_DARK)
        f.pt(10, 6, GOLD_DARK)
    else:
        f.pt(6, 5, HAIR)  # brows, the right one higher
        f.pt(9, 4, HAIR)
        f.pt(6, 6, INK)  # half-shut eyes: one dark pixel under a skin-coloured lid row
        f.pt(9, 6, INK)
        f.pt(7, 6, SKIN)
        f.pt(8, 6, (214, 164, 128))  # nose
    f.pt(6, 7, HAIR)  # thin waxed moustache with turned-up ends
    f.pt(9, 7, HAIR)
    f.pt(7, 7, (90, 60, 46))
    f.pt(8, 7, (90, 60, 46))
    f.pt(7, 8, (170, 100, 90))  # small mouth turned down
    f.line(6, 8, 9, 8, SKIN)
    f.pt(8, 8, (196, 140, 112))


def neat_hair(f):
    """Hair combed flat, parted hard on his left, one shine line along the parting."""
    f.box(5, 2, 10, 4, HAIR)
    f.line(5, 2, 7, 2, HAIR_SHINE)
    f.pt(8, 2, SKIN)  # the parting
    f.pt(8, 3, HAIR_SHINE)
    f.pt(10, 4, HAIR)


def bolt_tip(f, x, y):
    f.pt(x, y, LAVENDER)
    f.pt(x, y - 1, (236, 224, 255))


# ---------- Dvornik A: parade armor, open helmet, full cape ----------

def dvornik_a():
    """Full gold plate with an open-faced helmet and a navy-and-white crest, a long navy cape
    with a gold hem, white gloves, a gold-fitted crossbow held upright with a Banishing bolt."""
    f = body(skin=SKIN, hair=HAIR, shirt=GOLD, trousers=NAVY)
    cape = {(x, y) for x in range(1, 15) for y in range(9, 23)} - {(1, 9), (14, 9)}
    behind(f, cape, lambda x, y: GOLD if y == 22 else (NAVY_DARK if x in (1, 14) else NAVY))
    behind(f, {(x, 23) for x in range(1, 15)}, OUTLINE)
    behind(f, {(0, y) for y in range(10, 23)} | {(15, y) for y in range(10, 23)}, OUTLINE)
    dvornik_face(f)
    helm = {(x, y) for x in range(5, 11) for y in (0, 1, 2, 3)} | {(4, 2), (4, 3), (11, 2), (11, 3),
                                                                  (4, 4), (4, 5), (4, 6), (11, 4), (11, 5), (11, 6)}
    helm -= {(5, 0), (10, 0)}
    plate(f, helm, glints={(6, 1), (5, 2)})
    f.line(6, 4, 9, 4, HAIR)  # a fringe of hair under the brim
    f.pt(9, 4, HAIR)
    f.line(6, -1, 9, -1, WHITE)  # crest
    f.line(6, -2, 9, -2, NAVY)
    f.line(7, -3, 10, -3, NAVY_LIGHT)
    f.pt(10, -2, NAVY)
    f.line(6, -3, 6, -1, OUTLINE)
    pauldrons(f)
    cuirass(f, glints={(6, 10), (6, 11), (9, 13), (8, 14)})
    f.pt(6, 12, WHITE)
    for y in (12, 13, 14):  # gold vambraces
        plate(f, {(3, y), (4, y)}, outline=None)
        plate(f, {(11, y), (12, y)}, outline=None)
    gloves(f)
    f.box(4, 17, 11, 18, GOLD)  # tassets
    f.line(4, 18, 11, 18, GOLD_DARK)
    f.pt(5, 17, GOLD_HI)
    f.line(8, 17, 8, 18, GOLD_DARK)
    greaves(f)
    f.line(14, 9, 14, 19, WOOD)  # crossbow held upright in his right hand
    f.pt(14, 12, GOLD)
    f.pt(14, 17, GOLD)
    f.line(12, 9, 16, 9, GOLD_DARK)  # the prod (bow)
    f.pt(11, 10, GOLD_DARK)
    f.pt(17, 10, GOLD_DARK)
    f.line(12, 10, 16, 10, (230, 226, 210))  # string
    f.line(14, 6, 14, 8, (150, 120, 90))
    bolt_tip(f, 14, 5)
    f.pt(13, 15, WHITE)
    return f.img


# ---------- Dvornik B: half visor, one-shoulder cape, navy sash ----------

def dvornik_b():
    """A gold helmet with a half visor down to the nose, a short navy cape over one shoulder, a
    navy sash across the breastplate, a navy cloth skirt with gold trim, the crossbow levelled at
    the waist."""
    f = body(skin=SKIN, hair=HAIR, shirt=GOLD, trousers=NAVY)
    dvornik_face(f, visor=True)
    helm = {(x, y) for x in range(5, 11) for y in (0, 1, 2, 3)} | {(4, 2), (4, 3), (11, 2), (11, 3)}
    helm -= {(5, 0), (10, 0)}
    plate(f, helm, glints={(6, 1), (7, 1), (5, 2)})
    f.line(7, -1, 8, -1, GOLD_DARK)  # small gold spike on top
    f.pt(7, -2, GOLD_LIGHT)
    pauldrons(f, wide=0)
    cuirass(f, glints={(6, 10), (9, 12), (9, 13)})
    for i in range(6):  # navy sash from his right shoulder down to his left hip
        f.pt(10 - i, 10 + i, NAVY)
        f.pt(9 - i, 10 + i, NAVY_LIGHT)
    f.pt(5, 15, GOLD_LIGHT)  # sash knot
    cape = {(x, y) for x in (1, 2, 3) for y in range(9, 18)} | {(4, 9), (4, 10)}
    f.blob(cape, lambda x, y: GOLD if y == 17 else (NAVY_LIGHT if x == 3 else NAVY))
    for y in (12, 13, 14):  # navy sleeve on the open arm, gold vambrace over it
        plate(f, {(11, y), (12, y)}, outline=None)
    f.line(11, 12, 12, 12, NAVY)
    f.box(4, 17, 11, 19, NAVY)  # cloth skirt
    f.line(4, 19, 11, 19, GOLD)
    f.line(7, 17, 7, 19, NAVY_DARK)
    f.pt(4, 20, OUTLINE)
    f.pt(11, 20, OUTLINE)
    greaves(f)
    f.line(3, 15, 15, 15, WOOD)  # crossbow levelled across the waist, pointing right
    f.pt(9, 15, GOLD)
    f.line(15, 12, 15, 18, GOLD_DARK)  # prod
    f.pt(16, 11, GOLD_DARK)
    f.pt(16, 19, GOLD_DARK)
    f.line(14, 13, 14, 17, (230, 226, 210))
    f.line(16, 15, 17, 15, (150, 120, 90))
    f.pt(18, 15, LAVENDER)
    f.pt(19, 15, (236, 224, 255))
    gloves(f)
    return f.img


# ---------- Dvornik C: no helmet, gold gorget, navy coat ----------

def dvornik_c():
    """Bare head with his perfect parting on show, a tall gold gorget, a gold breastplate over a
    long navy coat with gold buttons (navy sleeves and coat tails), no cape. The crossbow hangs
    from his left hand, and a white handkerchief with a gold monogram from his right."""
    f = body(skin=SKIN, hair=HAIR, shirt=NAVY, trousers=NAVY_DARK)
    neat_hair(f)
    dvornik_face(f)
    tails = {(x, y) for x in range(3, 13) for y in range(16, 21)} - {(x, y) for x in (7, 8) for y in range(17, 21)}
    f.blob(tails, lambda x, y: NAVY_LIGHT if x in (3, 12) else NAVY)
    f.line(3, 20, 6, 20, GOLD_DARK)
    f.line(9, 20, 12, 20, GOLD_DARK)
    for y in range(10, 16):  # navy sleeves
        for x in (3, 4, 11, 12):
            f.pt(x, y, NAVY_LIGHT if x in (3, 12) else NAVY)
    f.line(3, 14, 4, 14, GOLD)  # gold cuffs
    f.line(11, 14, 12, 14, GOLD)
    plate(f, {(x, y) for x in range(5, 11) for y in range(11, 16)}, glints={(6, 11), (6, 12), (9, 14)},
          outline=None)
    f.pt(6, 13, WHITE)
    f.line(7, 12, 7, 14, GOLD_LIGHT)
    gorget = {(x, 9) for x in range(4, 12)} | {(x, 10) for x in range(4, 12)} | {(5, 8), (10, 8)}
    plate(f, gorget, glints={(5, 9), (6, 9), (5, 8)})
    f.line(5, 16, 10, 16, GOLD)  # gold belt
    f.pt(7, 16, GOLD_HI)
    for y in (17, 19):  # buttons on the coat
        f.pt(6, y, GOLD)
        f.pt(9, y, GOLD)
    greaves(f)
    gloves(f)
    f.line(2, 16, 0, 22, WOOD)  # crossbow hanging from his left hand, pointing down
    f.line(-2, 22, 2, 22, GOLD_DARK)
    f.pt(-3, 21, GOLD_DARK)
    f.pt(3, 21, GOLD_DARK)
    f.pt(1, 19, GOLD)
    f.box(12, 17, 14, 19, WHITE, None)  # handkerchief
    f.pt(13, 18, GOLD)
    f.pt(14, 19, (210, 208, 200))
    f.pt(12, 19, (210, 208, 200))
    return f.img


# ---------- the Admins ----------

def clear(f, cells):
    px = f.img.load()
    for x, y in cells:
        ix, iy = f.at(x, y)
        if 0 <= ix < W and 0 <= iy < H:
            px[ix, iy] = (0, 0, 0, 0)


def zvonko():
    """The showman: a navy tailcoat with flared tails and gold trim, open over a white ruffled
    shirt, a wide navy hat with a gold rim and a big white feather, a wide grin with his eyes
    squeezed shut. His baton is raised to the crowd, and two juggling clubs (Mirko and Slavko)
    hang from his gold belt."""
    f = body(skin=(214, 160, 118), hair=(150, 64, 40), shirt=WHITE, trousers=NAVY)
    clear(f, {(x, y) for x in (11, 12) for y in range(10, 17)})
    coat = {(x, y) for x in range(2, 12) for y in range(9, 18)}
    coat |= {(x, y) for x in range(1, 13) for y in (18, 19)} | {(0, 20), (1, 20), (2, 20), (10, 20), (11, 20), (12, 20)}
    coat -= {(x, y) for x in (6, 7, 8, 9) for y in range(9, 14)}  # open front
    coat -= {(x, y) for x in range(3, 10) for y in (19, 20)}  # gap between the tails
    f.blob(coat, lambda x, y: NAVY_LIGHT if x in (2, 3) and y < 18 else NAVY)
    for y in range(9, 14):  # gold lapels
        f.pt(5, y, GOLD)
        f.pt(10, y, GOLD)
    for x, y in ((0, 20), (1, 20), (2, 20), (10, 20), (11, 20), (12, 20)):
        f.pt(x, y, GOLD)
    for y in (10, 12):  # ruffles
        f.line(7, y, 8, y, (214, 212, 204))
    f.line(3, 14, 11, 14, GOLD)  # belt
    f.pt(7, 14, GOLD_HI)
    for x in (4, 9):  # Mirko and Slavko, the juggling clubs
        f.line(x, 15, x, 17, WHITE)
        f.pt(x, 16, GOLD)
        f.pt(x, 18, OUTLINE)
    f.pt(2, 16, (214, 160, 118))  # left hand on his hip
    arm = {(12, 9), (12, 10), (13, 8), (13, 7), (14, 6)}  # right arm raised
    f.blob(arm, NAVY)
    f.pt(14, 6, GOLD)
    f.pt(15, 5, (214, 160, 118))
    f.line(15, 4, 17, 0, GOLD)  # baton
    f.pt(18, -1, WHITE)
    f.pt(16, 3, GOLD_DARK)
    f.pt(6, 5, INK)  # eyes squeezed shut, pink cheeks, wide grin
    f.pt(9, 5, INK)
    f.pt(6, 6, (232, 140, 120))
    f.pt(9, 6, (232, 140, 120))
    f.pt(6, 7, INK)
    f.line(7, 7, 8, 7, WHITE)
    f.pt(9, 7, INK)
    f.line(7, 8, 8, 8, (150, 70, 60))
    f.box(1, 1, 13, 2, NAVY, OUTLINE)  # wide hat
    f.line(1, 2, 13, 2, GOLD)
    f.box(5, -2, 10, 0, NAVY, OUTLINE)
    f.line(5, 0, 10, 0, GOLD_DARK)
    f.line(10, -1, 12, -3, WHITE)  # feather
    f.line(11, -1, 13, -4, WHITE)
    f.pt(14, -5, WHITE)
    f.pt(12, -2, (210, 208, 200))
    f.box(4, 21, 7, 23, NAVY_DARK, OUTLINE)  # pointed shoes with gold buckles
    f.box(8, 21, 11, 23, NAVY_DARK, OUTLINE)
    f.pt(5, 22, GOLD)
    f.pt(9, 22, GOLD)
    return f.img


def mladen():
    """The rule-follower: a plain navy robe with gold trim, thin combed-over hair, round
    spectacles, worried brows, a bead of sweat. A thick rulebook on his belt, a seal stamp in his
    right hand, and his left arm held straight out on the chain: Article 14, hostages are to be
    held at arm's length."""
    f = body(skin=(230, 186, 156), hair=(120, 98, 76), shirt=NAVY, trousers=NAVY)
    clear(f, {(x, y) for x in (3, 4) for y in range(10, 17)} | {(11, 16), (12, 16)})
    f.line(6, 4, 9, 4, (230, 186, 156))  # forehead under thin hair
    f.pt(7, 3, (230, 186, 156))
    f.pt(6, 5, (120, 98, 76))  # brows tilted up in the middle
    f.pt(9, 5, (120, 98, 76))
    f.pt(6, 6, (196, 226, 240))  # spectacles
    f.pt(9, 6, (196, 226, 240))
    f.pt(7, 6, GOLD_DARK)
    f.pt(8, 6, GOLD_DARK)
    f.line(6, 8, 9, 8, (230, 186, 156))
    f.pt(7, 8, (150, 80, 70))  # small tight mouth
    f.pt(11, 4, (170, 220, 250))  # sweat
    f.pt(11, 5, (120, 180, 230))
    robe = {(x, y) for x in range(4, 12) for y in range(9, 23)} | {(12, y) for y in range(10, 16)}
    f.blob(robe, lambda x, y: NAVY_LIGHT if x == 11 and y < 16 else NAVY)
    f.line(7, 10, 7, 22, GOLD)
    f.line(4, 22, 11, 22, GOLD)
    f.line(5, 9, 10, 9, GOLD_DARK)
    f.line(4, 15, 11, 15, NAVY_DARK)  # belt
    f.box(8, 15, 11, 18, (110, 70, 44), OUTLINE)  # the rulebook, thick
    f.line(8, 16, 10, 16, SCROLL)
    f.line(8, 17, 10, 17, SCROLL)
    f.pt(11, 15, GOLD)
    arm = {(x, 11) for x in range(-1, 4)} | {(x, 10) for x in range(1, 4)}  # left arm straight out
    f.blob(arm, NAVY)
    f.line(-1, 11, 0, 11, GOLD)
    f.pt(-2, 11, (230, 186, 156))
    f.pt(-2, 12, IRON)
    f.pt(13, 16, (230, 186, 156))  # seal stamp in his right hand
    f.line(13, 13, 13, 15, WOOD)
    f.box(12, 17, 14, 18, GOLD, OUTLINE)
    f.pt(13, 18, GOLD_DARK)
    return f.img


def kreso_bound():
    """Krešo from assets/art/smokva/kreso.png with his hands tied in front of him."""
    k = sprite("assets/art/smokva/kreso.png")
    px = k.load()
    sleeve = (40, 44, 70)
    for x, y in ((3, 14), (3, 15), (3, 16), (4, 14), (4, 15), (12, 12), (12, 13), (12, 14), (12, 15), (11, 16)):
        px[x, y] = sleeve + (255,)
    for x in range(5, 11):
        px[x, 14] = ROPE + (255,)
    px[7, 15] = (220, 167, 120, 255)
    px[8, 15] = (220, 167, 120, 255)
    px[6, 15] = ROPE + (255,)
    px[9, 15] = ROPE + (255,)
    px[6, 6] = (28, 23, 48, 255)  # worried eyes
    px[9, 6] = (28, 23, 48, 255)
    return k


def mladen_with_kreso():
    """Krešo on the left, Mladen on the right holding the chain at arm's length."""
    img = Image.new("RGBA", (40, H))
    k = kreso_bound()
    img.alpha_composite(k, (0, H - k.height))
    img.alpha_composite(mladen(), (16, 0))
    d = ImageDraw.Draw(img)
    pts = [(17, 24), (16, 25), (15, 26), (14, 27), (13, 27), (12, 27), (11, 26)]
    for i, (x, y) in enumerate(pts):
        d.point((x, y), fill=(IRON if i % 2 else IRON_DARK) + (255,))
    return img


# ---------- action sketches ----------

FW, FH = 84, 52
FS = 2
PLANK = (138, 96, 60)


def floor(seed):
    """The plank floor of Krešo's bar."""
    rng = random.Random(seed)
    img = Image.new("RGBA", (FW, FH), PLANK + (255,))
    d = ImageDraw.Draw(img)
    for y in range(0, FH, 6):
        d.line((0, y, FW, y), fill=(104, 70, 42))
        off = rng.randrange(20)
        for x in range(off, FW, 22):
            d.line((x, y, x, y + 5), fill=(112, 76, 46))
    for _ in range(FW * FH // 30):
        d.point((rng.randrange(FW), rng.randrange(FH)), fill=rng.choice([(128, 88, 54), (150, 106, 68)]))
    return img


def fade(spr, k, tint=None):
    out = spr.copy()
    if tint:
        px = out.load()
        for y in range(out.height):
            for x in range(out.width):
                r, g, b, a = px[x, y]
                if a:
                    px[x, y] = ((r + tint[0]) // 2, (g + tint[1]) // 2, (b + tint[2]) // 2, a)
    out.putalpha(out.getchannel("A").point(lambda v: round(v * k)))
    return out


def barrel(d, x, y):
    d.rectangle((x, y, x + 7, y + 9), fill=(186, 128, 72, 255), outline=OUTLINE + (255,))
    d.line((x + 1, y + 2, x + 6, y + 2), fill=IRON + (255,))
    d.line((x + 1, y + 7, x + 6, y + 7), fill=IRON + (255,))
    d.line((x + 3, y + 1, x + 3, y + 8), fill=(150, 100, 56, 255))


def bolt(d, x, y, ang, length=7, banish=True):
    """A crossbow bolt with its tip at (x, y), flying at angle ang (radians)."""
    ux, uy = math.cos(ang), math.sin(ang)
    tx, ty = x - ux * length, y - uy * length
    d.line((tx, ty, x, y), fill=(232, 216, 176, 255))
    d.point((round(x), round(y)), fill=(LAVENDER if banish else (230, 230, 236)) + (255,))
    d.point((round(x + uy), round(y - ux)), fill=(LAV_DARK if banish else (200, 200, 210)) + (255,))
    d.point((round(x - ux), round(y - uy)), fill=(LAV_DARK if banish else (200, 200, 210)) + (255,))
    d.point((round(tx - uy), round(ty + ux)), fill=WHITE + (255,))
    d.point((round(tx + uy), round(ty - ux)), fill=WHITE + (255,))


def dotted_path(d, pts, color, every=2):
    """Dots along a polyline."""
    n = 0
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        steps = max(1, round(math.hypot(x1 - x0, y1 - y0)))
        for i in range(steps):
            if n % every == 0:
                t = i / steps
                d.point((round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t)), fill=color)
            n += 1


def ring(d, x, y, r, a=70):
    d.ellipse((x - r, y - r // 2, x + r, y + r // 2), fill=RED + (a,), outline=RED + (230,))


def is_gold(c):
    return c[3] and c[:3] in GOLDS


def dirty(spr):
    """Beer and mud splashed over the gold, in fixed spots."""
    out = spr.copy()
    px = out.load()
    rng = random.Random(7)
    spots = [(x, y) for y in range(H) for x in range(W) if is_gold(px[x, y])]
    for x, y in rng.sample(spots, len(spots) // 4):
        px[x, y] = (BEER if (x + y) % 3 else MUD) + (255,)
    return out


def cracked(spr):
    """Plates gone (navy shows), dark cracks across what is left."""
    out = spr.copy()
    px = out.load()
    rng = random.Random(11)
    for x, y in [(x, y) for y in range(H) for x in range(W) if is_gold(px[x, y])]:
        if rng.random() < 0.3:
            px[x, y] = NAVY + (255,)
    for x, y in ((10, 22), (11, 23), (11, 24), (12, 25), (13, 26), (13, 27), (15, 23), (16, 24), (8, 32), (9, 33)):
        if px[x, y][3]:
            px[x, y] = INK + (255,)
    return out


def shards(d, pts):
    for i, (x, y) in enumerate(pts):
        d.rectangle((x, y, x + 1 + i % 2, y + 1), fill=(GOLD if i % 3 else GOLD_LIGHT) + (255,),
                    outline=GOLD_DARK + (255,))


def sk_strength(dv):
    fr = floor(1)
    mc = party()["mc"]
    place(fr, dv, 16, 46)
    place(fr, mc, 70, 46)
    over(fr, lambda d: (barrel(d, 12, 9), d.point((11, 18), fill=WHITE + (255,)), d.point((20, 18), fill=WHITE + (255,)),
                        dotted_path(d, [(21, 9), (34, 3), (48, 4), (60, 16), (66, 32)], CREAM + (255,)),
                        ring(d, 68, 42, 10)))
    return fr, "Super strength: he lifts a barrel or a table and throws it. A red ring shows where it lands."


def sk_speed(dv):
    fr = floor(2)
    mc = party()["mc"]
    over(fr, lambda d: [d.line((8, y, 58, y), fill=GOLD + (a,)) for y, a in ((22, 120), (28, 180), (34, 120), (40, 90))])
    for x, k in ((14, 0.2), (26, 0.35), (38, 0.5)):
        place(fr, fade(dv, k, GOLD), x, 46)
    place(fr, dv, 54, 46)
    place(fr, mc, 74, 46)
    return fr, "Super speed: a gold streak with fading afterimages, and he is next to you."


def sk_explode(dv):
    fr = floor(3)
    mc = party()["mc"]
    place(fr, dv, 14, 46)
    place(fr, mc, 64, 46)
    over(fr, lambda d: (ring(d, 64, 42, 14, 60), dotted_path(d, [(24, 30), (40, 34)], WHITE + (160,)),
                        bolt(d, 44, 35, 0.25, banish=False), d.point((44, 34), fill=RED + (255,))))
    return fr, "Exploding bolt: the red ring marks where it lands; it bursts a second later."


def sk_volley(dv):
    fr = floor(4)
    place(fr, dv, 14, 46)
    over(fr, lambda d: [(dotted_path(d, [(24, 30), (24 + 32 * math.cos(a), 30 + 32 * math.sin(a))], CREAM + (200,), 2),
                         bolt(d, 24 + 44 * math.cos(a), 30 + 44 * math.sin(a), a, length=10))
                        for a in (-0.44, -0.22, 0.0, 0.22, 0.44)])
    return fr, "Volley: five Banishing bolts in a fan. The gaps between them are where you stand."


def sk_curve(dv):
    fr = floor(5)
    mc = party()["mc"]
    place(fr, dv, 12, 46)
    over(fr, lambda d: (d.rectangle((38, 26, 48, 44), fill=WOOD + (255,), outline=OUTLINE + (255,)),
                        d.line((39, 30, 47, 30), fill=WOOD_DARK + (255,)),
                        d.line((39, 37, 47, 37), fill=WOOD_DARK + (255,))))
    place(fr, mc, 66, 46)
    over(fr, lambda d: (dotted_path(d, [(22, 30), (46, 10), (64, 26)], RED + (230,)),
                        d.point((46, 10), fill=WHITE + (255,)),
                        bolt(d, 64, 27, math.atan2(16, 18))))
    return fr, "Curving bolt: the dotted line bends once, so hiding behind a table is not enough."


def sk_dirt(dv):
    fr = floor(6)
    mc = party()["mc"]
    dd = dirty(dv)
    px = dd.load()
    for x, y in ((12, 23), (13, 23), (14, 23), (12, 24), (13, 24), (14, 24)):  # cloth on his chest
        px[x, y] = WHITE + (255,)
    px[14, 25] = (210, 208, 200, 255)
    place(fr, dd, 20, 46)
    place(fr, mc, 66, 46)
    over(fr, lambda d: (d.rectangle((36, 42, 40, 46), fill=(200, 200, 210, 255), outline=OUTLINE + (255,)),
                        [d.point(p, fill=BEER + (255,)) for p in ((34, 40), (42, 41), (38, 39), (31, 44), (44, 45))],
                        d.line((10, 10, 13, 8), fill=WHITE + (200,)), d.line((27, 8, 30, 10), fill=WHITE + (200,)),
                        d.text((22, 2), "!", font=FONT, fill=WHITE + (255,))))
    return fr, ("Dirt: hit him with beer or mud and he stops to wipe his armor with a cloth. "
                "That is the opening.")


def sk_crack(dv):
    fr = floor(7)
    place(fr, cracked(dv), 30, 46)
    over(fr, lambda d: shards(d, [(18, 44), (40, 45), (24, 47), (44, 41), (38, 30), (20, 34), (45, 22)]))
    over(fr, lambda d: (d.line((52, 44, 62, 40), fill=WOOD + (255,)), d.line((60, 38, 64, 42), fill=GOLD_DARK + (255,))))
    return fr, "Armor cracking: gold plates fall off and the navy underneath shows. He drops the crossbow."


SKETCHES = [sk_strength, sk_speed, sk_explode, sk_volley, sk_curve, sk_dirt, sk_crack]


# ---------- the sheet ----------

BG = (40, 34, 58, 255)
PANEL = (52, 46, 72)
SCALE = 4
SW = 1300

VARIANTS = [
    (dvornik_a, "DVORNIK  A: parade armor",
     "Full gold plate polished like a mirror, an open-faced gold helmet with a navy and white crest, "
     "wide gold pauldrons, gold vambraces and greaves. A long navy cape with a gold hem behind him.",
     "Navy: least of the three, only the cape and the trousers.",
     "Crossbow: held upright, gold fittings, a Banishing bolt loaded."),
    (dvornik_b, "DVORNIK  B: half visor",
     "A gold helmet whose visor comes down to the nose, so you see only the moustache and the "
     "turned-down mouth. A short navy cape over one shoulder, a navy sash across the breastplate, "
     "a navy cloth skirt with a gold hem.",
     "Navy: about half. The sash and skirt make him read as an officer.",
     "Crossbow: levelled at the waist, pointing at you."),
    (dvornik_c, "DVORNIK  C: gold gorget",
     "No helmet: his perfect side parting and thin waxed moustache are on show. A tall gold gorget "
     "and a gold breastplate over a long navy coat with navy sleeves, gold cuffs and coat tails.",
     "Navy: the most of the three. No cape.",
     "Crossbow: hangs from one hand, pointing down. A white handkerchief with a gold monogram in "
     "the other, for wiping."),
]

ADMINS = [
    (zvonko, "ADMIN ZVONKO: the showman",
     "A joker who plays to the room. A navy tailcoat with gold lapels over a white ruffled shirt, a "
     "wide hat with a big white feather, a wide grin, his baton up. He keeps score out loud (\"Ten "
     "points for the Brine!\"), comments on everything the squad does, and has named his two "
     "juggling clubs Mirko and Slavko.",
     "Power, TRICK CLUBS: he throws Mirko and Slavko so they bounce once off the floor; a red dot "
     "marks each bounce, and a hit knocks you down for a second.",
     "Drawback: after a good hit he stops for 2 seconds to bow and call the score. He does not "
     "block while he gloats."),
    (mladen_with_kreso, "ADMIN MLADEN: the rule-follower, with Krešo",
     "Nervous, does everything by the book. A plain navy robe with gold trim, round spectacles, "
     "worried brows, a bead of sweat, a thick rulebook on his belt. He holds Krešo's chain at "
     "arm's length (\"Article 14: hostages are to be held at arm's length\").",
     "Power, SEAL: he presses his seal stamp on a door or on one companion, and it is locked (the "
     "door shut, the companion's power off) for 4 seconds.",
     "Drawback: when something breaks the rules (Krešo talks back, the squad does something \"not "
     "allowed\") he stops for 3 seconds to look it up in the rulebook."),
]


def txt(d, xy, s, fill, font=FONT):
    """Draw text; the default font has no "š", so draw "s" and add the caron by hand."""
    x, y = xy
    d.text((x, y), s.replace("š", "s"), font=font, fill=fill)
    _, top, _, _ = font.getbbox("s")
    for i, ch in enumerate(s):
        if ch == "š":
            cx = x + d.textlength(s[:i].replace("š", "s"), font=font) + d.textlength("s", font=font) / 2
            cx, cy = round(cx - 0.5), y + top - 3
            for dx, dy in ((-1, 0), (0, 1), (1, 0)):
                d.point((cx + dx, cy + dy), fill=fill)


def tag(d, x, y, text):
    """label() with the caron fix."""
    label(d, x, y, text.replace("š", "s"))
    txt(d, (x + 4, y + 1), text, INK)


def notes(d, paras, x, y, width):
    for para in paras:
        for ln in wrap(d, para, width):
            txt(d, (x, y), ln, CREAM)
            y += 12
        y += 5
    return y


def figure(sheet, d, img, x, y):
    """Label sits above; panel at 4x with the game-size figure beside it. Returns its right edge."""
    big = img.resize((img.width * SCALE, img.height * SCALE), Image.NEAREST)
    d.rectangle((x, y, x + big.width, y + big.height), fill=PANEL)
    sheet.alpha_composite(big, (x, y))
    sheet.alpha_composite(img, (x + big.width + 6, y + big.height - img.height))
    return x + big.width + 6 + img.width, y + big.height


def build():
    sheet = Image.new("RGBA", (SW, 760), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 8), "DVORNIK, KIZARU OF THE REPUBLIC", font=TITLE_FONT, fill=CREAM)
    txt(d, (14, 32), "One of the Republic's three Kizaru, level 14. Comes to Smokva with Republic soldiers and two "
           "Admins and holds Krešo hostage. Vain, mean, and he cannot stand dirt: he wipes every bolt before "
           "he loads it and puts a cloth down before he sits.", CREAM)
    d.text((14, 46), "Elite Armor: gold, polished like a mirror, navy underneath, white gloves. Figures at 4x, game "
           "size beside. The squad takes his armor in the end.", font=FONT, fill=CREAM)

    top = 70
    col = (SW - 14) // 3
    bottom = top
    for i, (make, name, *paras) in enumerate(VARIANTS):
        x = 14 + i * col
        label(d, x, top, name)
        right, fy = figure(sheet, d, make(), x, top + 18)
        ty = notes(d, paras, right + 12, top + 18, x + col - right - 30)
        bottom = max(bottom, fy, ty)

    top = bottom + 18
    d.line((14, top - 9, SW - 14, top - 9), fill=PANEL)
    widths = [(SW - 14) * 9 // 20, (SW - 14) * 11 // 20]
    x = 14
    for (make, name, *paras), wcol in zip(ADMINS, widths):
        tag(d, x, top, name)
        right, fy = figure(sheet, d, make(), x, top + 18)
        ty = notes(d, paras, right + 12, top + 18, x + wcol - right - 30)
        bottom = max(bottom, fy, ty)
        x += wcol

    top = bottom + 18
    d.line((14, top - 9, SW - 14, top - 9), fill=PANEL)
    d.text((14, top), "Action sketches at 2x (variant A). Red on the floor is the warning before a hit.",
           font=FONT, fill=CREAM)
    sy = top + 16
    gap = (SW - 28 - 7 * FW * FS) // 6
    low = sy
    for k, sk in enumerate(SKETCHES):
        fr, cap = sk(dvornik_a())
        fx = 14 + k * (FW * FS + gap)
        sheet.alpha_composite(fr.resize((FW * FS, FH * FS), Image.NEAREST), (fx, sy))
        d.rectangle((fx - 1, sy - 1, fx + FW * FS, sy + FH * FS), outline=INK)
        for j, ln in enumerate(wrap(d, cap, FW * FS)):
            d.text((fx, sy + FH * FS + 4 + j * 12), ln, font=FONT, fill=CREAM)
            low = max(low, sy + FH * FS + 16 + j * 12)
    return sheet.crop((0, 0, SW, low + 12))


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    build().convert("RGB").save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
