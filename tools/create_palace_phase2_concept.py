#!/usr/bin/python3
"""Concept sheet: Julius's palace in Pajser, the entrance hall guards and the basement kitchen.

A) Palace guards, three outfit options (A, B, C). Each option is shown twice, with its main
   weapon and with a second weapon, as 24x36 sprites at 4x with the game-size sprite beside.
B) Colonel Pjeskers: first as a plain cook (white apron, plain cap, a ladle), then revealed
   (olive colonel jacket, chef's toque, medals, a cleaver, a sabre at his belt).
C) The basement kitchen from the approved plan (ambar_concept_levels.png, room 3) at 4x, with his
   four trap kinds, the spot where he stands while disguised and the tables where his healing
   dishes appear. Beside it, two-frame close-ups of each trap: the warning, then the trap going off.

Colour rules: navy and gold belong to the Republic and are not used on the guards. Julius's colours
are cream, bottle green, wine red and silver. No black coats. Weapons are half-medieval only:
swords, spears, halberds, bows, crossbows.

Deterministic: the only randomness is seeded random.Random. Run with /usr/bin/python3.
Writes art/concepts/palace_phase2_concept.png.
"""

from pathlib import Path
import random

from PIL import Image, ImageDraw, ImageFont

from create_skamp_cast_concept import Fig, body, over, wrap, label, OUTLINE, W, H
from create_otpornik_ship_art import INK, CREAM, FONT
from create_ambar_concept import (shaped_floor, stairs_icon, barrel, PLW, PLH, IRON, COPPER, COPPER_L,
                                  SILVER_D, WOOD_D, WOOD_L, RED, ORANGE, YELLOW, KIWI_G, WINE_L, sprite)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/palace_phase2_concept.png"
BIG = ImageFont.load_default(size=14)

# ---------- palette ----------
SKIN = (222, 166, 124)
SKIN_D = (188, 132, 96)
HAIR = (70, 48, 36)
GREY_HAIR = (176, 172, 164)
CREAM_C = (236, 226, 200)
CREAM_D = (196, 184, 152)
BOTTLE = (36, 104, 66)
BOTTLE_D = (22, 70, 44)
BOTTLE_L = (64, 140, 92)
WINE = (128, 28, 50)
WINE_D = (86, 18, 34)
WINE_LT = (170, 60, 82)
SILVER = (206, 212, 222)
SILVER_D = (136, 144, 158)
SILVER_L = (240, 244, 250)
LEATHER = (112, 74, 46)
LEATHER_D = (78, 50, 30)
WOOD = (138, 96, 58)
BOOT = (66, 50, 40)
WHITE = (246, 244, 238)
WHITE_D = (210, 208, 200)
APRON_STAIN = (196, 168, 120)
SHIRT_GREY = (184, 178, 166)
SHIRT_GREY_D = (150, 144, 132)
COOK_TROUSERS = (108, 98, 88)
OLIVE = (108, 116, 60)
OLIVE_D = (76, 82, 40)
OLIVE_L = (140, 150, 84)
BRONZE = (184, 128, 72)
FLOOR = (206, 202, 192)
FIRE = (255, 140, 40)
FIRE_L = (255, 220, 110)
HEAL = (110, 230, 120)

BG = (40, 34, 58, 255)
PANEL = (52, 46, 72)
TRAP_RED = (230, 60, 52)
GOLD_MARK = (246, 200, 64)   # door markers, the same as on the levels sheet


# ---------- shared sprite parts ----------

def face(f, eyes=True):
    if eyes:
        f.pt(6, 6, INK)
        f.pt(8, 6, INK)


def sleeves(f, c, cd, top=10, bottom=14):
    """Cover the bare arms with sleeves; row 15 stays skin for the hands."""
    for y in range(top, bottom + 1):
        for x in (3, 12):
            f.pt(x, y, cd)
        for x in (4, 11):
            f.pt(x, y, c)


def boots(f, c, top=19):
    f.box(4, top, 7, 23, c, OUTLINE)
    f.box(8, top, 11, 23, c, OUTLINE)
    f.line(5, top + 1, 6, top + 1, tuple(min(255, v + 30) for v in c))
    f.line(9, top + 1, 10, top + 1, tuple(min(255, v + 30) for v in c))


def halberd(f, x=14):
    f.line(x, -9, x, 22, WOOD)
    f.line(x + 1, -8, x + 1, 22, LEATHER_D)
    f.pt(x, -11, SILVER_L)  # top spike
    f.pt(x, -10, SILVER)
    f.box(x + 2, -7, x + 4, -3, SILVER, OUTLINE)  # axe blade
    f.line(x + 5, -6, x + 5, -4, OUTLINE)
    f.line(x + 4, -6, x + 4, -4, SILVER_L)
    f.pt(x - 1, -6, SILVER_D)  # back hook
    f.pt(x - 2, -7, SILVER_D)
    f.pt(x, 14, SKIN)  # hand on the shaft


def crossbow(f):
    """Held across the chest, the bow arm pointing up and to the left."""
    f.line(3, 14, 12, 11, WOOD)  # stock
    f.line(4, 15, 12, 12, LEATHER_D)
    f.line(1, 9, 5, 15, SILVER)  # steel bow
    f.pt(0, 8, SILVER_D)
    f.pt(6, 16, SILVER_D)
    f.line(1, 9, 6, 16, SILVER_D)
    f.pt(4, 13, CREAM_C)  # bolt tip
    f.pt(3, 13, SILVER_L)


def quiver(f, x=12, y=15, c=LEATHER):
    f.box(x, y, x + 2, y + 4, c, OUTLINE)
    f.pt(x + 1, y - 1, CREAM_C)
    f.pt(x + 2, y - 1, WINE)


# ---------- A: cream livery ----------

def guard_a_base():
    """Cream livery coat with a bottle-green band down the front, a wine sash belt, silver kettle
    helmet with a wide brim, wine trousers."""
    f = body(skin=SKIN, hair=HAIR, shirt=CREAM_C, trousers=WINE_D)
    face(f)
    f.blob({(x, y) for x in range(6, 10) for y in range(-1, 2)}, lambda x, y: SILVER_L if (x, y) == (7, -1) else SILVER)
    f.line(3, 2, 12, 2, SILVER_D)  # wide brim
    f.pt(2, 2, OUTLINE)
    f.pt(13, 2, OUTLINE)
    f.line(4, 3, 11, 3, OUTLINE)
    f.line(5, 4, 10, 4, HAIR)
    f.line(5, 9, 10, 9, SILVER)  # silver gorget at the neck
    for y in range(10, 19):  # coat skirts over the thighs
        f.pt(7, y, BOTTLE)
        f.pt(8, y, BOTTLE)
    for y in range(17, 19):
        for x in (5, 6, 9, 10):
            f.pt(x, y, CREAM_C)
        f.pt(4, y, OUTLINE)
        f.pt(11, y, OUTLINE)
    f.line(5, 15, 10, 15, WINE)  # sash belt
    f.pt(10, 16, WINE)
    f.pt(10, 17, WINE_LT)
    f.pt(7, 15, SILVER)
    sleeves(f, CREAM_C, CREAM_D)
    f.pt(3, 14, BOTTLE)  # green cuffs
    f.pt(4, 14, BOTTLE)
    f.pt(11, 14, BOTTLE)
    f.pt(12, 14, BOTTLE)
    boots(f, BOOT, top=20)
    return f


def guard_a_halberd():
    f = guard_a_base()
    halberd(f)
    return f.img


def guard_a_crossbow():
    f = guard_a_base()
    quiver(f, 12, 15)
    crossbow(f)
    return f.img


# ---------- B: wine tabard and breastplate ----------

def guard_b_base():
    """A silver breastplate over a wine tabard, puffed cream sleeves, a bottle-green beret with a
    cream feather, bottle-green hose, wine boots."""
    f = body(skin=SKIN, hair=(120, 70, 40), shirt=WINE, trousers=BOTTLE_D)
    face(f)
    beret = {(x, y) for x in range(4, 11) for y in (1, 2)} | {(x, 3) for x in range(5, 12)}
    f.blob(beret, lambda x, y: BOTTLE_L if y == 1 else BOTTLE)
    f.line(10, 0, 12, -3, CREAM_C)  # feather
    f.pt(13, -4, CREAM_C)
    f.pt(11, -1, CREAM_D)
    for y in range(10, 14):  # breastplate
        for x in range(5, 11):
            f.pt(x, y, SILVER_L if (x == 6 and y < 12) else (SILVER_D if x in (5, 10) else SILVER))
    f.line(5, 14, 10, 14, SILVER_D)
    for y in range(15, 20):  # tabard hangs to the knees, a cream cross on it
        for x in range(5, 11):
            f.pt(x, y, WINE)
        f.pt(4, y, OUTLINE)
        f.pt(11, y, OUTLINE)
    f.line(7, 15, 7, 18, CREAM_C)
    f.line(6, 16, 8, 16, CREAM_C)
    for y in range(10, 15):  # puffed sleeves, slashed
        for x in (3, 4, 11, 12):
            f.pt(x, y, WINE if (x + y) % 3 == 0 else CREAM_C)
        f.pt(2, y, OUTLINE)
        f.pt(13, y, OUTLINE)
    boots(f, WINE_D, top=20)
    return f


def guard_b_sword():
    f = guard_b_base()
    f.line(14, 2, 14, 13, SILVER)  # arming sword held up
    f.line(15, 3, 15, 13, SILVER_D)
    f.pt(14, 1, SILVER_L)
    f.line(12, 14, 16, 14, SILVER_D)  # cross guard
    f.pt(14, 15, LEATHER)
    f.pt(13, 15, SKIN)
    buckler = {(x, y) for x in range(0, 5) for y in range(11, 16)} - {(0, 11), (4, 11), (0, 15), (4, 15)}
    f.blob(buckler, lambda x, y: SILVER_L if (x, y) == (1, 12) else (WINE if (x, y) == (2, 13) else SILVER))
    return f.img


def guard_b_spear():
    f = guard_b_base()
    f.line(14, -8, 14, 22, WOOD)
    f.blob({(14, -11), (13, -10), (14, -10), (15, -10), (13, -9), (14, -9), (15, -9)},
           lambda x, y: SILVER_L if x == 13 else SILVER)
    f.line(13, -8, 15, -8, WINE)  # a wine pennant knot under the head
    f.pt(16, -7, WINE)
    f.pt(13, 15, SKIN)
    return f.img


# ---------- C: bottle-green greatcoat ----------

def guard_c_base():
    """A bottle-green greatcoat to the knees with two rows of silver buttons, a cream cross belt,
    a silver comb helmet with a wine plume, cream gaiters."""
    f = body(skin=SKIN, hair=HAIR, shirt=BOTTLE, trousers=CREAM_D)
    face(f)
    helm = {(x, y) for x in range(5, 11) for y in range(0, 4)}
    f.blob(helm, lambda x, y: SILVER_L if (x == 6 and y < 2) else SILVER)
    f.line(3, 4, 12, 4, SILVER_D)  # brim, turned up at the ends
    f.pt(3, 3, SILVER_D)
    f.pt(12, 3, SILVER_D)
    f.line(7, -3, 8, -1, WINE)  # plume
    f.line(6, -4, 9, -4, WINE_LT)
    f.pt(9, -3, WINE)
    for y in range(10, 20):  # the coat
        for x in range(4, 12):
            f.pt(x, y, BOTTLE if x not in (4, 11) else BOTTLE_D)
        f.pt(3, y, OUTLINE) if y > 15 else None
        f.pt(12, y, OUTLINE) if y > 15 else None
    f.line(7, 17, 7, 19, BOTTLE_D)  # the coat's split
    for y in (11, 13, 15):
        f.pt(6, y, SILVER)
        f.pt(9, y, SILVER)
    for k in range(6):  # cross belt from the right shoulder to the left hip
        f.pt(10 - k, 10 + k, CREAM_C)
    f.line(5, 9, 10, 9, CREAM_C)  # high collar
    sleeves(f, BOTTLE, BOTTLE_D)
    f.pt(3, 14, CREAM_C)
    f.pt(12, 14, CREAM_C)
    f.box(5, 20, 6, 21, CREAM_C)  # gaiters
    f.box(9, 20, 10, 21, CREAM_C)
    f.box(4, 22, 7, 23, BOOT, OUTLINE)
    f.box(8, 22, 11, 23, BOOT, OUTLINE)
    return f


def guard_c_greatsword():
    f = guard_c_base()
    f.line(14, -9, 14, 12, SILVER)  # two-handed sword held point up
    f.line(15, -8, 15, 12, SILVER_D)
    f.pt(14, -10, SILVER_L)
    f.line(11, 13, 17, 13, SILVER_D)  # long cross guard
    f.pt(11, 12, SILVER_D)
    f.pt(17, 12, SILVER_D)
    f.line(14, 14, 14, 17, LEATHER)
    f.pt(14, 18, SILVER)  # pommel
    f.pt(13, 15, SKIN)
    f.pt(15, 16, SKIN)
    return f.img


def guard_c_bow():
    f = guard_c_base()
    for y in range(-6, 23):  # longbow held on the left, bent away from him
        off = 0 if y < 0 or y > 16 else (1 if 2 < y < 14 else 0)
        f.pt(1 - off, y, WOOD)
    f.line(2, -6, 2, 22, CREAM_D)  # string
    f.pt(1, 8, LEATHER_D)
    quiver(f, 12, 9, LEATHER)
    f.pt(13, 8, CREAM_C)
    f.pt(14, 7, WINE)
    return f.img


# ---------- Pjeskers ----------

def pjeskers_head(f):
    """Grey hair, grey sideburns and a wide twirled moustache: the same face in both looks."""
    f.line(5, 4, 10, 4, GREY_HAIR)
    for y in (5, 6, 7):
        f.pt(5, y, GREY_HAIR)
        f.pt(10, y, GREY_HAIR)
    f.pt(6, 5, (150, 146, 140))  # bushy brows
    f.pt(8, 5, (150, 146, 140))
    f.pt(6, 6, INK)
    f.pt(8, 6, INK)
    f.line(5, 7, 10, 7, WHITE_D)  # moustache
    f.pt(4, 6, WHITE_D)
    f.pt(11, 6, WHITE_D)
    f.pt(7, 8, SKIN_D)


def cook():
    """The disguise: a plain round white cap, grey shirt with rolled sleeves, a long white apron with
    a few stains, brown trousers, wooden clogs, a ladle."""
    f = body(skin=SKIN, hair=GREY_HAIR, shirt=SHIRT_GREY, trousers=COOK_TROUSERS)
    cap = {(x, y) for x in range(5, 11) for y in (1, 2, 3)}
    f.blob(cap, lambda x, y: WHITE if y < 3 else WHITE_D)
    pjeskers_head(f)
    for y in range(10, 13):  # rolled sleeves, bare forearms below
        f.pt(3, y, SHIRT_GREY_D)
        f.pt(4, y, SHIRT_GREY)
        f.pt(11, y, SHIRT_GREY)
        f.pt(12, y, SHIRT_GREY_D)
    f.line(6, 9, 6, 10, WHITE_D)  # apron neck strap
    f.line(9, 9, 9, 10, WHITE_D)
    for y in range(11, 21):  # apron down to the shins
        for x in range(5, 11):
            f.pt(x, y, WHITE if x not in (5, 10) else WHITE_D)
    f.line(4, 14, 11, 14, WHITE_D)  # apron strings
    f.pt(6, 17, APRON_STAIN)
    f.pt(9, 13, APRON_STAIN)
    f.pt(8, 18, (200, 120, 90))
    f.box(4, 21, 7, 23, WOOD, OUTLINE)  # clogs
    f.box(8, 21, 11, 23, WOOD, OUTLINE)
    f.line(13, 4, 13, 15, SILVER_D)  # ladle, bowl up
    f.blob({(12, 2), (13, 2), (14, 2), (12, 3), (13, 3), (14, 3)}, lambda x, y: SILVER if y == 2 else SILVER_D)
    f.pt(12, 15, SKIN)
    return f.img


def colonel():
    """Revealed: a tall chef's toque, the olive colonel jacket with a high collar, cream epaulettes,
    silver buttons and three medals, a wine sash, olive trousers with a wine stripe, tall boots,
    a big cleaver in one hand and a sabre on his belt."""
    f = body(skin=SKIN, hair=GREY_HAIR, shirt=OLIVE, trousers=OLIVE_D)
    toque = {(x, y) for x in range(5, 11) for y in range(-2, 4)} | {(x, y) for x in range(3, 13) for y in range(-6, -1)}
    toque -= {(3, -6), (12, -6), (3, -2), (12, -2)}
    f.blob(toque, lambda x, y: WHITE_D if (y in (-5, -3) and x % 3 == 0) or y == 3 else WHITE)
    f.line(5, 2, 10, 2, WHITE_D)  # toque band
    pjeskers_head(f)
    f.line(5, 9, 10, 9, OLIVE_D)  # high collar
    f.pt(7, 9, WINE)
    for y in range(10, 18):  # jacket with tails
        for x in range(5, 11):
            f.pt(x, y, OLIVE)
    f.line(8, 10, 8, 17, OLIVE_D)  # front edge
    for y in (11, 13):
        f.pt(9, y, SILVER)
    f.pt(9, 16, SILVER)
    for x, c in ((5, SILVER), (6, BRONZE), (7, SILVER_L)):  # medals on wine ribbons
        f.pt(x, 11, WINE_LT if x != 6 else BOTTLE_L)
        f.pt(x, 12, c)
    for k in range(5):  # wine sash over the shoulder
        f.pt(10 - k // 2, 10 + k, WINE)
    f.line(5, 15, 10, 15, LEATHER_D)  # belt
    f.pt(7, 15, SILVER)
    sleeves(f, OLIVE, OLIVE_D)
    f.pt(3, 14, WINE)  # cuffs
    f.pt(4, 14, WINE)
    f.pt(11, 14, WINE)
    f.pt(12, 14, WINE)
    for x in (2, 3, 4, 11, 12, 13):  # epaulettes with a cream fringe
        f.pt(x, 10, CREAM_C if x in (3, 4, 11, 12) else CREAM_D)
    f.pt(2, 11, CREAM_D)
    f.pt(13, 11, CREAM_D)
    f.line(6, 17, 6, 19, WINE)  # trouser stripe
    f.line(10, 17, 10, 19, WINE)
    boots(f, (58, 46, 40), top=19)
    f.line(3, 16, -1, 22, SILVER_D)  # sabre on the belt, hanging behind the left leg
    f.line(2, 16, -2, 22, LEATHER)
    f.pt(4, 15, SILVER)
    f.box(13, 9, 16, 12, SILVER, OUTLINE)  # cleaver
    f.line(13, 9, 16, 9, SILVER_L)
    f.pt(15, 10, SILVER_D)
    f.line(13, 13, 13, 15, LEATHER)
    f.pt(12, 15, SKIN)
    return f.img


# ---------- kitchen pieces ----------

def tile_floor(w, h):
    img = Image.new("RGBA", (w, h), FLOOR + (255,))
    d = ImageDraw.Draw(img)
    for x in range(0, w, 8):
        d.line((x, 0, x, h), fill=(186, 182, 172))
    for y in range(0, h, 8):
        d.line((0, y, w, y), fill=(186, 182, 172))
    return img


def puddle(d, cx, cy, glow):
    """A grease spill. When glow is set, the edge burns orange and sparks show before it lights."""
    pts = [(cx - 9, cy), (cx - 6, cy - 4), (cx, cy - 5), (cx + 7, cy - 3), (cx + 9, cy + 1),
           (cx + 4, cy + 4), (cx - 3, cy + 4), (cx - 8, cy + 3)]
    if glow:
        d.polygon([(x + (2 if x > cx else -2), y + (2 if y > cy else -2)) for x, y in pts], fill=FIRE + (110,))
    d.polygon(pts, fill=(170, 140, 60, 230), outline=(120, 96, 40, 255))
    d.line((cx - 4, cy - 2, cx + 1, cy - 2), fill=(246, 230, 150, 255))
    d.point((cx + 4, cy), fill=(246, 230, 150, 255))
    if glow:
        for x, y in ((cx - 7, cy - 5), (cx + 6, cy - 6), (cx + 10, cy + 3)):
            d.point((x, y), fill=FIRE_L + (255,))


def flames(d, cx, cy, n=6, seed=1, spread=9):
    rng = random.Random(seed)
    for k in range(n):
        x = cx - spread + k * (2 * spread) // max(1, n - 1)
        hgt = rng.randint(5, 9)
        d.polygon([(x - 2, cy + 2), (x, cy - hgt), (x + 2, cy + 2)], fill=FIRE + (255,))
        d.polygon([(x - 1, cy + 2), (x, cy - hgt // 2), (x + 1, cy + 2)], fill=FIRE_L + (255,))


def loose_tile(d, x, y, state):
    """An 8x8 floor tile. Warning: it sits crooked and rattles. Trap: spikes come up through it."""
    if state == "warn":
        d.rectangle((x + 1, y, x + 8, y + 7), fill=(196, 190, 176, 255), outline=(120, 112, 100, 255))
        for dx in (-3, 11):
            d.line((x + dx, y + 2, x + dx + 1, y + 1), fill=INK + (255,))
            d.line((x + dx, y + 5, x + dx + 1, y + 4), fill=INK + (255,))
        d.point((x - 1, y + 9), fill=(150, 140, 120, 255))
        d.point((x + 9, y - 2), fill=(150, 140, 120, 255))
    else:
        d.rectangle((x, y, x + 7, y + 7), fill=(60, 54, 50, 255), outline=INK + (255,))
        for sx, sy in ((x + 1, y + 6), (x + 4, y + 6), (x + 2, y + 3), (x + 5, y + 3)):
            d.polygon([(sx, sy), (sx + 1, sy - 8), (sx + 2, sy)], fill=SILVER + (255,), outline=SILVER_D + (255,))


def pan(d, x, y):
    d.ellipse((x, y, x + 5, y + 5), fill=COPPER + (255,), outline=INK + (255,))
    d.point((x + 1, y + 1), fill=COPPER_L + (255,))


def pot_rack(d, cx, cy, dx=0, shadow=True):
    """A ceiling rack of copper pans seen from above; dx shifts it sideways when it swings."""
    if shadow:
        d.ellipse((cx - 16, cy + 8, cx + 16, cy + 14), fill=(0, 0, 0, 50))
    x0 = cx - 14 + dx
    d.line((cx - 10, cy - 12, x0 + 4, cy - 3), fill=SILVER_D + (255,))   # chains to the ceiling hooks
    d.line((cx + 10, cy - 12, x0 + 24, cy - 3), fill=SILVER_D + (255,))
    d.rectangle((x0, cy - 3, x0 + 28, cy - 1), fill=LEATHER + (255,), outline=INK + (255,))
    for k in range(4):
        pan(d, x0 + 1 + k * 7, cy)


def burner(d, x, y, state):
    """One burner on the range. Warning: it glows white-hot and smokes. Trap: a flame jet."""
    hot = {"idle": ((30, 26, 30), ORANGE), "warn": ((120, 40, 30), FIRE_L), "fire": ((150, 50, 30), FIRE_L)}[state]
    d.ellipse((x, y, x + 8, y + 7), fill=hot[0] + (255,), outline=COPPER + (255,))
    d.point((x + 4, y + 3), fill=hot[1] + (255,))
    if state == "warn":
        d.ellipse((x - 2, y - 2, x + 10, y + 9), outline=FIRE + (200,))
        for k in range(3):
            d.point((x + 2 + 2 * k, y - 4 - k), fill=(120, 116, 112, 200))
    if state == "fire":
        d.polygon([(x + 1, y + 7), (x + 7, y + 7), (x + 12, y + 30), (x - 4, y + 30)], fill=FIRE + (200,))
        d.polygon([(x + 3, y + 7), (x + 5, y + 7), (x + 7, y + 24), (x + 1, y + 24)], fill=FIRE_L + (230,))


def range_strip(d, w, y=0):
    d.rectangle((0, y, w - 1, y + 11), fill=IRON + (255,), outline=INK + (255,))


def dish(d, x, y, kind):
    """A healing dish on a table: a pot of stew, a roast, a tray of pastries, each with green steam."""
    if kind == "stew":
        d.ellipse((x, y + 2, x + 9, y + 9), fill=COPPER + (255,), outline=INK + (255,))
        d.ellipse((x + 2, y + 3, x + 7, y + 6), fill=(150, 70, 40, 255))
        d.point((x + 3, y + 4), fill=KIWI_G + (255,))
    elif kind == "roast":
        d.ellipse((x - 1, y + 4, x + 10, y + 10), fill=WHITE + (255,), outline=INK + (255,))
        d.ellipse((x + 1, y + 3, x + 8, y + 8), fill=(170, 96, 50, 255), outline=(110, 60, 30, 255))
        d.line((x + 7, y + 3, x + 9, y + 1), fill=WHITE + (255,))
    else:
        d.rectangle((x - 1, y + 4, x + 10, y + 10), fill=SILVER + (255,), outline=INK + (255,))
        for k in range(3):
            d.ellipse((x + 3 * k, y + 5, x + 3 * k + 3, y + 8), fill=(230, 180, 100, 255), outline=(170, 120, 60, 255))
    for k in range(3):
        d.point((x + 2 + 3 * k, y - k % 2), fill=HEAL + (230,))
        d.point((x + 3 + 3 * k, y - 2 - k % 2), fill=HEAL + (160,))


# ---------- trap close-up frames ----------

TW, TH = 40, 28


def frame():
    return tile_floor(TW, TH)


def trap_grease():
    a, b = frame(), frame()
    over(a, lambda d: puddle(d, 20, 15, glow=True))
    over(b, lambda d: (puddle(d, 20, 15, glow=True), flames(d, 20, 16, n=7, seed=3, spread=10)))
    return a, b


def trap_tile():
    a, b = frame(), frame()
    over(a, lambda d: loose_tile(d, 16, 12, "warn"))
    over(b, lambda d: loose_tile(d, 16, 12, "fire"))
    return a, b


def trap_rack():
    a, b = frame(), frame()

    def warn(d):
        d.arc((4, 4, 36, 26), 200, 340, fill=TRAP_RED + (220,))
        pot_rack(d, 20, 15, dx=-2)
        d.point((5, 13), fill=TRAP_RED + (255,))
        d.point((35, 13), fill=TRAP_RED + (255,))

    def hit(d):
        pot_rack(d, 20, 15, dx=9, shadow=False)
        d.ellipse((6, 23, 38, 28), fill=(0, 0, 0, 50))
        for x, y in ((36, 10), (38, 16), (34, 20)):
            d.line((x, y, x + 2, y - 1), fill=FIRE_L + (255,))

    over(a, warn)
    over(b, hit)
    return a, b


def trap_stove():
    a, b = frame(), frame()

    def warn(d):
        range_strip(d, TW)
        for k, x in enumerate((2, 16, 30)):
            burner(d, x, 2, "warn" if k == 1 else "idle")

    def fire(d):
        range_strip(d, TW)
        for k, x in enumerate((2, 16, 30)):
            burner(d, x, 2, "fire" if k == 1 else "idle")

    over(a, warn)
    over(b, fire)
    return a, b


# ---------- the kitchen plan ----------

def kitchen_plan():
    """The approved kitchen (room 3) redrawn, with the traps, Pjeskers and the dishes on it.
    Returns the native-size image and the marker positions in native pixels."""
    poly = [(4, 4), (180, 4), (180, 120), (34, 120), (34, 104), (4, 104)]
    img = shaped_floor(PLW, PLH, poly, FLOOR, "tiles", seed=7)
    d = ImageDraw.Draw(img)
    d.rectangle((8, 8, 176, 20), fill=IRON, outline=INK)  # ranges along the back wall
    burners = list(range(12, 170, 14))
    flare = (burners[1], burners[10])
    for x in burners:
        burner(d, x, 10, "warn" if x in flare else "idle")
    d.line((10, 24, 174, 24), fill=SILVER_D)  # rail of hanging copper pans
    for x in range(14, 172, 10):
        d.line((x + 2, 24, x + 2, 26), fill=INK)
        d.ellipse((x, 26, x + 5, 31), fill=COPPER, outline=INK)
        d.point((x + 1, 27), fill=COPPER_L)
    d.rectangle((8, 36, 16, 96), fill=WOOD_D, outline=INK)  # plate racks on the west wall
    for y in range(40, 94, 6):
        d.line((9, y, 15, y), fill=WOOD_L)
        d.point((12, y - 2), fill=WHITE)
    for y in (36, 60):  # sinks on the east wall
        d.rectangle((166, y, 176, y + 18), fill=SILVER, outline=INK)
        d.rectangle((168, y + 2, 174, y + 16), fill=(90, 170, 210))
    islands = ((40, 48), (114, 48), (77, 82))
    for x0, y0 in islands:  # three short islands
        d.rectangle((x0, y0, x0 + 30, y0 + 10), fill=SILVER, outline=INK)
        rng = random.Random(x0 + y0)
        for x in range(x0 + 3, x0 + 12, 7):
            d.ellipse((x, y0 + 3, x + 5, y0 + 7), fill=WHITE, outline=INK)
            d.point((x + 2, y0 + 5), fill=rng.choice((RED, ORANGE, YELLOW, KIWI_G, WINE_L)))
    for x in (40, 52):
        img.alpha_composite(barrel(), (x, 108))
    stairs_icon(d, 6, 86, 16, 14)  # gallery stairs, the way in
    stairs_icon(d, 156, 102, 20, 14)  # service stairs, the way out

    def layer(dd):
        for x in flare:  # stove flare: the reach of the jet
            dd.polygon([(x + 1, 18), (x + 7, 18), (x + 13, 40), (x - 5, 40)], fill=FIRE + (70,))
        puddle(dd, 64, 72, glow=True)  # grease spills
        puddle(dd, 132, 72, glow=True)
        for tx, ty in ((22, 56), (120, 96), (144, 40)):  # loose tiles
            loose_tile(dd, tx, ty, "warn")
        dd.arc((70, 58, 114, 80), 200, 340, fill=TRAP_RED + (220,))  # pot rack over the middle lane
        pot_rack(dd, 92, 70, dx=-2)
        for (x0, y0), kind in zip(islands, ("stew", "roast", "pastry")):  # the dish spots
            dd.ellipse((x0 + 15, y0 - 3, x0 + 31, y0 + 13), fill=HEAL + (60,))
            dish(dd, x0 + 18, y0 + 1, kind)

    over(img, layer)
    pj = cook()
    img.alpha_composite(pj, (92 - W // 2, 46 - H))  # disguised, stirring at the middle of the range
    heroes = [sprite("assets/art/player_blue.png"), sprite("assets/art/smokva/donat.png"),
              sprite("assets/art/skamp/opto.png")]
    for spr, (x, y) in zip(heroes, ((24, 100), (42, 98), (60, 104))):
        over(img, lambda dd, x=x, y=y: dd.ellipse((x - 5, y - 2, x + 5, y + 1), fill=(0, 0, 0, 60)))
        img.alpha_composite(spr, (x - spr.width // 2, y - spr.height))

    marks = {
        "doors": [(14, 93, "3"), (166, 109, "4")],
        "traps": [(58, 64, "1"), (132, 84, "1"), (37, 60, "2"), (120 + 4, 108, "2"), (144 + 4, 52, "2"),
                  (106, 84, "3"), (flare[0] + 4, 44, "4"), (flare[1] + 4, 44, "4")],
        "pj": (104, 30),
        "dish": [(x0 + 23, y0 + 18) for x0, y0 in islands],
    }
    return img, marks


# ---------- sheet ----------

SCALE = 4
SHEET_W, SHEET_H = 1600, 1000


def circle_mark(d, x, y, text, fill, ink=INK, r=9):
    d.ellipse((x - r, y - r, x + r, y + r), fill=fill, outline=INK, width=2)
    d.text((x - d.textlength(text, font=FONT) / 2, y - 6), text, font=FONT, fill=ink)


def figure(sheet, d, img, x, y, tag):
    big = img.resize((W * SCALE, H * SCALE), Image.NEAREST)
    d.rectangle((x, y, x + big.width, y + big.height), fill=PANEL)
    sheet.alpha_composite(big, (x, y))
    sheet.alpha_composite(img, (x + big.width + 4, y + big.height - H))
    d.text((x, y + big.height + 4), tag, font=FONT, fill=CREAM)


GUARDS = [
    ("A: cream livery", guard_a_halberd, "halberd", guard_a_crossbow, "crossbow",
     "Cream coat with a bottle-green front band, wine sash, wide-brimmed silver kettle helmet, "
     "silver gorget, wine trousers. Reads as palace servants who also fight."),
    ("B: wine tabard", guard_b_sword, "sword + buckler", guard_b_spear, "spear",
     "Silver breastplate over a wine tabard with a cream cross, puffed and slashed cream sleeves, "
     "bottle-green beret with a cream feather. The showiest of the three."),
    ("C: green greatcoat", guard_c_greatsword, "two-handed sword", guard_c_bow, "longbow",
     "Bottle-green greatcoat to the knees, silver buttons, cream cross belt and gaiters, silver "
     "comb helmet with a wine plume. The most soldierly of the three."),
]

TRAPS = [
    (trap_grease, "1 GREASE SPILL",
     "Shiny puddles on the floor. The edge glows orange and throws sparks, then the puddle catches "
     "fire for a few seconds. He can tip a pan to make a new one."),
    (trap_tile, "2 LOOSE TILE",
     "The tile sits crooked and rattles with little dust puffs when someone steps near. A moment "
     "later steel spikes come up through it."),
    (trap_rack, "3 SWINGING POT RACK",
     "A rack of copper pans hangs over the middle lane. It creaks and starts to sway (red arc), "
     "then swings hard across the lane and knocks people back."),
    (trap_stove, "4 STOVE FLARE",
     "One burner turns white-hot and smokes. Then a flame jet shoots out from the range across the "
     "floor in front of it (orange cone on the plan)."),
]


def build():
    sheet = Image.new("RGBA", (SHEET_W, SHEET_H), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 8), "JULIUS'S PALACE, PAJSER - entrance hall guards and the basement kitchen (Colonel Pjeskers)",
           font=BIG, fill=CREAM)
    d.text((14, 28), "Julius's colours: cream, bottle green, wine red, silver. No navy and gold (Republic), no black coats, "
           "no guns. Figures at 4x with the game-size sprite beside.", font=FONT, fill=CREAM)

    # A) guards
    top = 52
    label(d, 14, top, "A) PALACE GUARDS: three options, each with two weapons")
    col = 338
    for i, (name, m1, t1, m2, t2, note) in enumerate(GUARDS):
        x = 14 + i * col
        label(d, x, top + 22, "GUARD " + name)
        y = top + 42
        figure(sheet, d, m1(), x, y, t1)
        figure(sheet, d, m2(), x + 140, y, t2)
        for j, ln in enumerate(wrap(d, note, col - 24)):
            d.text((x, y + H * SCALE + 22 + j * 12), ln, font=FONT, fill=CREAM)

    # B) Pjeskers
    bx = 14 + 3 * col + 8
    label(d, bx, top, "B) COLONEL PJESKERS: the disguise and the reveal")
    y = top + 42
    label(d, bx, top + 22, "as the cook")
    figure(sheet, d, cook(), bx, y, "plain cook, ladle")
    d.text((bx + 136, y + 62), "reveals", font=FONT, fill=CREAM)
    d.line((bx + 136, y + 76, bx + 178, y + 76), fill=CREAM, width=2)
    d.polygon([(bx + 178, y + 71), (bx + 186, y + 76), (bx + 178, y + 81)], fill=CREAM)
    label(d, bx + 196, top + 22, "revealed")
    figure(sheet, d, colonel(), bx + 196, y, "olive jacket, toque, cleaver")
    notes = ("Cook: plain round white cap, grey shirt with rolled sleeves, long stained apron, clogs. "
             "Only the grey moustache gives him away.",
             "Revealed: he throws off the apron. Olive colonel jacket, chef's toque, medals on wine ribbons, "
             "cream epaulettes, wine sash, a cleaver in hand and a sabre on his belt.")
    ty = y + H * SCALE + 22
    for para in notes:
        for ln in wrap(d, para, SHEET_W - bx - 20):
            d.text((bx, ty), ln, font=FONT, fill=CREAM)
            ty += 12
        ty += 4

    # C) kitchen
    cy = 340
    label(d, 14, cy, "C) BASEMENT KITCHEN: trap layout (room 3 of the approved plan, 4x)")
    plan, marks = kitchen_plan()
    px, py = 14, cy + 22
    sheet.alpha_composite(plan.resize((PLW * SCALE, PLH * SCALE), Image.NEAREST), (px, py))

    def at(x, y):
        return px + x * SCALE, py + y * SCALE

    for x, y, t in marks["doors"]:
        circle_mark(d, *at(x, y), t, GOLD_MARK, r=10)
    for x, y, t in marks["traps"]:
        circle_mark(d, *at(x, y), t, TRAP_RED, ink=WHITE)
    sx, sy = at(*marks["pj"])
    d.rectangle((sx - 10, sy - 9, sx + 10, sy + 9), fill=OLIVE, outline=INK, width=2)
    d.text((sx - d.textlength("P", font=FONT) / 2, sy - 6), "P", font=FONT, fill=WHITE)
    for x, y in marks["dish"]:
        circle_mark(d, *at(x, y), "D", HEAL)

    ly = py + PLH * SCALE + 8
    legend = [
        ((GOLD_MARK, INK, "3"), "Gallery stairs: the way in, from the portrait gallery."),
        ((GOLD_MARK, INK, "4"), "Service stairs: the way out, up to the ballroom."),
        ((OLIVE, WHITE, "P"), "Where he stands while disguised: stirring a pot at the middle of the range."),
        ((HEAL, INK, "D"), "Dish spots: he cooks, a dish appears here, and an ally who eats it heals (green steam)."),
        ((TRAP_RED, WHITE, "1-4"), "Trap kinds, see the close-ups on the right. The MC, Donat and Opto come in at 3."),
    ]
    for k, ((fill, ink, t), text) in enumerate(legend):
        yy = ly + k * 20 + 8
        if t == "P":
            d.rectangle((24 - 9, yy - 8, 24 + 9, yy + 8), fill=fill, outline=INK, width=2)
            d.text((24 - d.textlength(t, font=FONT) / 2, yy - 6), t, font=FONT, fill=ink)
        else:
            circle_mark(d, 24, yy, t, fill, ink=ink, r=12 if len(t) > 1 else 9)
        d.text((44, yy - 6), text, font=FONT, fill=CREAM)

    # trap close-ups
    tx0 = px + PLW * SCALE + 30
    label(d, tx0, cy, "TRAPS: the warning, then the trap going off (3x)")
    fs = 3
    for k, (make, name, text) in enumerate(TRAPS):
        a, b = make()
        y = cy + 26 + k * 122
        label(d, tx0, y, name)
        y += 18
        for j, (fr, cap) in enumerate(((a, "warning"), (b, "goes off"))):
            fx = tx0 + j * (TW * fs + 22)
            sheet.alpha_composite(fr.resize((TW * fs, TH * fs), Image.NEAREST), (fx, y))
            d.rectangle((fx - 1, y - 1, fx + TW * fs, y + TH * fs), outline=INK)
            d.text((fx, y + TH * fs + 2), cap, font=FONT, fill=CREAM)
        ax = tx0 + TW * fs + 4
        d.polygon([(ax, y + 36), (ax + 12, y + 42), (ax, y + 48)], fill=CREAM)
        wx = tx0 + 2 * (TW * fs + 22) + 4
        for j, ln in enumerate(wrap(d, text, SHEET_W - wx - 16)):
            d.text((wx, y + 4 + j * 12), ln, font=FONT, fill=CREAM)

    # healing dishes
    dy = cy + 26 + 4 * 122
    label(d, tx0, dy, "HEALING DISHES (4x)")
    dishes = Image.new("RGBA", (60, 16))
    over(dishes, lambda dd: [dish(dd, 4 + 20 * k, 4, kind) for k, kind in enumerate(("stew", "roast", "pastry"))])
    sheet.alpha_composite(dishes.resize((60 * 4, 16 * 4), Image.NEAREST), (tx0, dy + 22))
    for k, name in enumerate(("stew", "roast", "pastries")):
        d.text((tx0 + 20 + k * 80, dy + 22 + 66), name, font=FONT, fill=CREAM)
    note = ("A dish shows up on a table with green steam. One of his allies walks to it and eats to "
            "heal. Knocking the dish off the table or standing on the spot stops it.")
    for j, ln in enumerate(wrap(d, note, SHEET_W - (tx0 + 270) - 16)):
        d.text((tx0 + 270, dy + 30 + j * 12), ln, font=FONT, fill=CREAM)
    return sheet


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    build().convert("RGB").save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
