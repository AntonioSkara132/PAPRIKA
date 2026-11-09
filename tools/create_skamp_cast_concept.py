#!/usr/bin/python3
"""Concept sheets for Skamp: Opto, his foster father Dalibor, the five Bordeu Kiwis, and the
powers of Opto and the Kiwis shown step by step in small top-down frames.

The people use the 16x24 player body on a 24x36 canvas, like create_hacker_designs.py. The
Kiwis use a body 3 pixels shorter (they are short, fast, flightless birds), with shaggy brown
feather coats, long thin beaks hanging over the chest, the hacker dots, and a kiwi-fruit badge
as the proposed gang mark. Every power is shown on the ground before it hits, like the
Purple Parrots' powers in scripts/actors/smokva_brawler.gd (a red line or area, alpha ~0.35).

Writes:
  art/concepts/skamp_cast_concept.png         Opto, Dalibor, the five Kiwis
  art/concepts/skamp_powers_concept.png       Opto's shield and 360-degree ring
  art/concepts/skamp_kiwi_powers_concept.png  each Kiwi's power, step by step
Deterministic: no unseeded randomness.
"""
from pathlib import Path
import math
import random

from PIL import Image, ImageDraw

from create_otpornik_ship_art import INK, CREAM, YELLOW, FONT

ROOT = Path(__file__).resolve().parent.parent
OUT_CAST = ROOT / "art/concepts/skamp_cast_concept.png"
OUT_POWERS = ROOT / "art/concepts/skamp_powers_concept.png"
OUT_KIWI = ROOT / "art/concepts/skamp_kiwi_powers_concept.png"

W, H = 24, 36
PLAIN = {"hair": (91, 57, 44), "outline": (28, 23, 48), "skin": (220, 167, 120), "shirt": (78, 131, 207),
         "shade": (174, 121, 85), "trousers": (65, 57, 71)}
OUTLINE = PLAIN["outline"]
GOLD = (246, 200, 64)
GOLD_DARK = (178, 128, 34)
WHITE = (246, 244, 236)
RED = (222, 52, 44)
OPTO_YELLOW = (250, 214, 60)
NAVY = (44, 52, 92)

SKIN = (226, 170, 128)
OLD_SKIN = (210, 156, 120)
OPTO_HAIR = (74, 46, 34)
GREY_HAIR = (172, 170, 164)

KIWI = (122, 88, 54)
KIWI_DARK = (84, 60, 38)
KIWI_LIGHT = (156, 118, 76)
BEAK = (228, 212, 172)
BEAK_DARK = (176, 156, 116)
FRUIT = (110, 170, 60)
FRUIT_DARK = (64, 110, 40)


class Fig:
    """A 24x36 canvas; drawing calls take body coordinates (the 16x24 sprite)."""

    def __init__(self, img, ox=4, oy=12):
        self.img, self.ox, self.oy = img, ox, oy
        self.d = ImageDraw.Draw(img)

    def at(self, x, y):
        return x + self.ox, y + self.oy

    def pt(self, x, y, c):
        self.d.point(self.at(x, y), fill=c)

    def box(self, x0, y0, x1, y1, fill, outline=None):
        self.d.rectangle((x0 + self.ox, y0 + self.oy, x1 + self.ox, y1 + self.oy), fill=fill, outline=outline)

    def line(self, x0, y0, x1, y1, c):
        self.d.line((x0 + self.ox, y0 + self.oy, x1 + self.ox, y1 + self.oy), fill=c)

    def blob(self, cells, fill, outline=OUTLINE):
        """Fill a set of body cells and outline it on the outside."""
        cells = set(cells)
        if outline:
            for x, y in cells:
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if (nx, ny) not in cells:
                        self.pt(nx, ny, outline)
        for x, y in cells:
            self.pt(x, y, fill(x, y) if callable(fill) else fill)


def body(skin=SKIN, hair=OPTO_HAIR, shirt=(120, 120, 120), trousers=(70, 64, 60), short=False):
    """The plain player body, recoloured. A short body drops leg rows 18-20, so its feet are
    body rows 18-20 and everything above stays at the usual rows."""
    src = Image.open(ROOT / "assets/art/player_plain.png").convert("RGBA")
    px = src.load()
    dark_skin = tuple(max(0, c - 34) for c in skin)
    swap = {PLAIN["skin"]: skin, PLAIN["hair"]: hair, PLAIN["shirt"]: shirt,
            PLAIN["trousers"]: trousers, PLAIN["shade"]: dark_skin}
    for y in range(src.height):
        for x in range(src.width):
            c = px[x, y]
            if c[3] and c[:3] in swap:
                px[x, y] = swap[c[:3]] + (255,)
    img = Image.new("RGBA", (W, H))
    if short:
        img.alpha_composite(src.crop((0, 0, 16, 18)), (4, 15))
        img.alpha_composite(src.crop((0, 21, 16, 24)), (4, 15 + 18))
        return Fig(img, 4, 15)
    img.alpha_composite(src, (4, 12))
    return Fig(img, 4, 12)


def sneakers(f, color, sole=WHITE, y=21, wide=1):
    f.box(4 - wide, y, 7, y + 2, color, OUTLINE)
    f.box(8, y, 11 + wide, y + 2, color, OUTLINE)
    f.line(4 - wide, y + 2, 7, y + 2, sole)
    f.line(8, y + 2, 11 + wide, y + 2, sole)


def boots(f, color, y=20):
    f.box(4, y, 7, 23, color, OUTLINE)
    f.box(8, y, 11, 23, color, OUTLINE)


def chain(f, y, x0=5, x1=10, drop=2):
    mid = (x0 + x1) / 2
    for x in range(x0, x1 + 1):
        dy = round(drop * (1 - abs(x - mid) / (mid - x0 + 0.01)))
        f.pt(x, y + dy, GOLD if x % 2 else GOLD_DARK)
    return round(mid), y + drop + 1


def kiwi_badge(f, x, y):
    """The proposed gang mark: a kiwi-fruit slice, 3x3, its seeds are the dots."""
    for dx in range(3):
        for dy in range(3):
            f.pt(x + dx, y + dy, FRUIT)
    f.pt(x + 1, y + 1, (236, 240, 200))
    f.pt(x, y, FRUIT_DARK)
    f.pt(x + 2, y + 2, FRUIT_DARK)
    f.pt(x + 2, y, INK)
    f.pt(x, y + 2, INK)


# ---------- Opto ----------

def opto_head(f):
    """Messy dark chestnut hair, the same in every variant so he reads as one person."""
    for x, y in ((6, 1), (8, 1), (4, 3), (11, 3)):
        f.pt(x, y, OPTO_HAIR)
    f.pt(9, 1, (100, 64, 46))


def opto_fisher():
    """Net mender: faded teal shirt with rolled sleeves, rope coil over the shoulder,
    rolled brown trousers, green rubber boots, a yellow cord on the wrist."""
    f = body(shirt=(96, 138, 146), trousers=(112, 92, 70))
    opto_head(f)
    f.box(3, 10, 4, 11, (96, 138, 146))
    f.box(11, 10, 12, 11, (96, 138, 146))
    f.line(3, 12, 4, 12, (140, 176, 180))
    f.line(11, 12, 12, 12, (140, 176, 180))
    for i in range(7):  # rope coil across the chest
        f.pt(5 + i, 9 + i, (204, 172, 112) if i % 2 else (160, 128, 80))
    f.line(4, 19, 11, 19, (150, 128, 100))  # rolled cuffs
    boots(f, (52, 84, 64))
    f.pt(3, 14, OPTO_YELLOW)
    f.pt(4, 14, OPTO_YELLOW)
    return f.img


def opto_apron():
    """Langoustine boat hand: striped shirt, rust oilskin apron, red knit cap, a wicker
    creel in his hand, a small yellow neckerchief."""
    f = body(shirt=(226, 218, 196), trousers=(70, 70, 76))
    for y in (10, 12, 14):
        f.line(3, y, 12, y, (170, 84, 60))
    f.box(6, 10, 9, 18, (180, 98, 46), OUTLINE)  # apron bib
    f.pt(5, 9, (180, 98, 46))
    f.pt(10, 9, (180, 98, 46))
    f.line(7, 13, 8, 13, (150, 78, 36))
    f.box(5, 1, 10, 4, (150, 52, 48), OUTLINE)  # knit cap
    f.line(5, 4, 10, 4, (118, 40, 38))
    f.pt(7, 0, (150, 52, 48))
    f.pt(7, 9, OPTO_YELLOW)
    f.pt(8, 9, OPTO_YELLOW)
    f.box(13, 14, 16, 18, (196, 162, 104), OUTLINE)  # creel
    for x, y in ((14, 15), (15, 16), (14, 17)):
        f.pt(x, y, (150, 116, 70))
    f.line(13, 13, 16, 13, (150, 116, 70))
    return f.img


def opto_jumper():
    """Cool evenings: a cream knitted jumper with a yellow elbow patch, olive trousers,
    hair grown over the ears, a langoustine held by the tail."""
    f = body(shirt=(222, 210, 180), trousers=(84, 88, 64))
    opto_head(f)
    f.pt(5, 5, OPTO_HAIR)
    f.pt(10, 5, OPTO_HAIR)
    for y in range(10, 15):
        for x in (3, 4, 11, 12):
            f.pt(x, y, (222, 210, 180))
    for y in range(10, 17, 2):
        for x in range(3, 13):
            if (x + y // 2) % 3 == 0:
                f.pt(x, y, (192, 178, 146))
    f.line(5, 9, 10, 9, (192, 178, 146))
    f.box(11, 12, 12, 13, OPTO_YELLOW)
    boots(f, (60, 52, 46), y=21)
    lang = (232, 132, 100)  # langoustine hanging from the left hand
    f.line(2, 15, 2, 19, lang)
    f.pt(1, 20, lang)
    f.pt(3, 20, lang)
    f.pt(2, 16, (190, 90, 70))
    return f.img


# ---------- Dalibor ----------

def dalibor_coat():
    """Grey hair thin on top, grey moustache, a long mended brown coat, a grey scarf, a
    walking stick. Under the coat a navy waistcoat with one gold button: what is left of
    the Admin."""
    f = body(skin=OLD_SKIN, hair=GREY_HAIR, shirt=NAVY, trousers=(62, 60, 64))
    f.line(6, 2, 9, 2, OLD_SKIN)
    f.pt(7, 3, OLD_SKIN)
    for x in (6, 7, 8, 9):
        f.pt(x, 7, (200, 198, 192))
    f.pt(6, 5, (180, 130, 98))  # lines under the eyes
    coat = {(x, y) for y in range(9, 21) for x in range(3, 13) if not (7 <= x <= 8 and 11 <= y <= 13)}
    f.blob(coat, (108, 82, 60), outline=None)
    f.box(3, 9, 12, 20, None, OUTLINE)
    f.line(7, 14, 7, 20, (80, 60, 44))  # where the coat closes
    f.box(7, 11, 8, 13, NAVY)
    f.pt(7, 12, GOLD)
    f.box(4, 17, 5, 18, (140, 112, 80))  # patch
    f.pt(4, 17, (90, 70, 50))
    f.line(5, 9, 10, 9, (140, 140, 150))  # scarf
    f.line(10, 10, 10, 13, (140, 140, 150))
    f.pt(3, 16, OLD_SKIN)
    f.pt(12, 16, OLD_SKIN)
    f.line(14, 6, 14, 23, (122, 84, 56))  # stick
    f.box(13, 5, 14, 6, (90, 60, 40))
    return f.img


def dalibor_smock():
    """Bald with grey sides, a short grey beard, small round glasses, a blue-grey fisherman's
    smock with a patched elbow, a rope belt, a net-mending needle and a pipe."""
    f = body(skin=OLD_SKIN, hair=OLD_SKIN, shirt=(110, 124, 140), trousers=(96, 80, 64))
    f.line(6, 1, 9, 1, OUTLINE)
    f.pt(5, 2, OUTLINE)
    f.pt(10, 2, OUTLINE)
    for y in (3, 4, 5):
        f.pt(5, y, GREY_HAIR)
        f.pt(10, y, GREY_HAIR)
    for x, y in ((6, 8), (7, 8), (8, 8), (9, 8), (6, 7), (9, 7)):
        f.pt(x, y, (196, 194, 188))
    f.pt(6, 6, (200, 222, 232))
    f.pt(7, 6, INK)
    f.pt(8, 6, (200, 222, 232))
    for y in range(10, 15):
        for x in (3, 4, 11, 12):
            f.pt(x, y, (110, 124, 140))
    f.box(3, 12, 4, 13, (84, 96, 110))  # elbow patch
    f.line(5, 16, 10, 16, (196, 166, 112))  # rope belt
    f.pt(10, 17, (196, 166, 112))
    f.line(13, 13, 13, 16, (200, 168, 120))  # netting needle
    f.pt(10, 8, (90, 60, 40))  # pipe
    f.pt(11, 8, (90, 60, 40))
    f.pt(11, 7, (70, 46, 30))
    return f.img


# ---------- the Bordeu Kiwis ----------

def shaggy_coat(f, top=9, bottom=16, wide=7, base=KIWI, dots=CREAM):
    """A round shaggy feather coat wider than the body; the bottom edge is ragged."""
    cells = set()
    for y in range(top, bottom + 2):
        half = wide if top + 2 <= y <= bottom - 1 else wide - 1
        for x in range(math.ceil(7.5 - half), math.floor(7.5 + half) + 1):
            if y == bottom + 1 and x % 2:
                continue
            cells.add((x, y))

    def fill(x, y):
        if dots and y % 3 == 1 and (x + y) % 4 == 0:
            return dots
        if y >= bottom or (x * 7 + y * 3) % 11 == 0:
            return KIWI_DARK
        return base

    f.blob(cells, fill)


def beak(f, length, tip=None, x=7, y=7):
    """A long thin beak hanging down from the face, curving a little at the end; the
    nostrils sit at the tip, as on a real kiwi."""
    f.pt(x, y, BEAK)
    f.pt(x + 1, y, BEAK)
    for i in range(1, length + 1):
        bx = x + (1 if i > length * 0.7 else 0)
        f.pt(bx, y + i, BEAK if i % 3 else BEAK_DARK)
        f.pt(bx + 1, y + i, (54, 36, 26))  # shadow so the beak reads on the feathers
    end = x + (1 if length > 1 else 0)
    f.pt(end, y + length, tip or INK)
    if tip:
        f.pt(end, y + length - 1, tip)


def kiwi(skin):
    return body(skin=skin, hair=KIWI_DARK, shirt=KIWI, trousers=KIWI_DARK, short=True)


def burrow():
    """The digger. An orange miner's helmet with a lamp and a gold band, green goggles,
    a shaggy coat with dirt on it, a gold chain with the kiwi-fruit badge, a big claw
    glove and a heavy studded club."""
    f = kiwi((176, 120, 86))
    shaggy_coat(f)
    helmet = {(x, y) for y in range(0, 5) for x in range(4, 12)} | {(x, 4) for x in (3, 12)}
    f.blob(helmet, (226, 120, 40))
    f.line(4, 3, 11, 3, GOLD)
    f.box(7, 0, 8, 1, (255, 240, 180))
    f.box(5, 5, 10, 6, (40, 40, 46))
    f.pt(6, 5, (110, 200, 140))
    f.pt(9, 5, (110, 200, 140))
    beak(f, 8)
    x, y = chain(f, 10, 4, 11, 3)
    kiwi_badge(f, x - 1, y)
    for p in ((3, 16), (11, 15), (5, 13), (13, 12), (2, 11)):
        f.pt(*p, (90, 70, 50))
    f.box(13, 14, 15, 16, (50, 46, 50), OUTLINE)  # claw glove
    f.line(16, 5, 16, 15, (110, 76, 48))  # club handle
    f.blob({(x, y) for y in range(1, 7) for x in range(15, 19)}, (86, 60, 40))
    for p in ((15, 2), (17, 3), (16, 5), (18, 1)):
        f.pt(*p, (190, 190, 200))
    sneakers(f, (220, 210, 190), (150, 120, 90), y=18)
    return f.img


def flaps():
    """The flyer. A leather aviator cap with goggles up on the forehead, a long white scarf
    blowing sideways, stubby wings flapping (white motion ticks), a bow on his back,
    light blue sneakers with little wings on the heels."""
    f = kiwi((220, 170, 130))
    f.line(-1, 7, -1, 17, (122, 84, 56))  # bow behind him
    f.line(0, 6, 0, 18, (200, 200, 200))
    for side in (-1, 1):  # stubby wings
        cx = 0 if side < 0 else 15
        f.blob({(cx + side * k, y) for k in range(0, 2) for y in range(10, 13 + (k == 0))}, KIWI_LIGHT)
        f.pt(cx + side * 3, 9, WHITE)
        f.pt(cx + side * 3, 13, WHITE)
        f.pt(cx + side * 4, 11, WHITE)
    shaggy_coat(f, wide=6)
    f.blob({(x, y) for y in range(1, 5) for x in range(5, 11)}, (110, 70, 44))
    for y in (5, 6, 7):  # ear flaps
        f.pt(5, y, (110, 70, 44))
        f.pt(10, y, (110, 70, 44))
    f.pt(6, 2, (170, 220, 236))
    f.pt(9, 2, (170, 220, 236))
    f.line(7, 2, 8, 2, GOLD_DARK)
    for i, (x, y) in enumerate(((5, 9), (3, 9), (2, 10), (0, 9), (-2, 10), (-3, 9))):  # scarf
        f.pt(x, y, WHITE if i % 2 == 0 else (220, 220, 214))
    beak(f, 6)
    kiwi_badge(f, 9, 12)
    sneakers(f, (130, 190, 230), WHITE, y=18)
    f.pt(3, 17, WHITE)
    f.pt(12, 17, WHITE)
    return f.img


def scoot():
    """The charger. A shaggy feather mohawk under a red sweatband, a brown track jacket
    with white stripes and dots, two short swords crossed on his back, huge red racing
    sneakers with three white claw marks each."""
    f = kiwi((150, 96, 64))
    for x, y in ((2, 3), (3, 4), (4, 5)):  # sword on the back, left
        f.pt(x, y, (200, 200, 210))
    f.line(1, 4, 3, 2, GOLD)
    for x, y in ((13, 3), (12, 4), (11, 5)):
        f.pt(x, y, (200, 200, 210))
    f.line(12, 2, 14, 4, GOLD)
    shaggy_coat(f, wide=6, base=(132, 92, 58))
    f.line(2, 11, 2, 16, WHITE)
    f.line(13, 11, 13, 16, WHITE)
    for x in (6, 7, 8, 9):
        f.pt(x, 0 if x in (7, 8) else 1, KIWI_DARK)
    f.line(5, 3, 10, 3, RED)
    beak(f, 7)
    kiwi_badge(f, 9, 11)
    sneakers(f, RED, WHITE, y=18, wide=2)
    for x in (3, 5, 9, 11):
        f.pt(x, 18, WHITE)
    return f.img


def snoot():
    """The leader. The longest beak, with a gold tip; a brown bucket hat with cream dots and
    a small gold crown on top, giant round gold sunglasses, the biggest shaggy coat, a spear
    whose head is a beak."""
    f = kiwi((236, 190, 150))
    f.line(0, -5, 0, 17, (122, 84, 56))  # spear
    for y in range(-11, -5):
        f.pt(0 if y < -7 else 1, y, BEAK)
    f.pt(0, -11, GOLD)
    f.line(-1, -5, 1, -5, GOLD_DARK)
    shaggy_coat(f, wide=7, base=(104, 72, 46))
    hat = {(x, y) for y in range(0, 3) for x in range(5, 11)} | {(x, 3) for x in range(2, 14)}
    f.blob(hat, (140, 100, 62), )
    for x, y in ((6, 1), (9, 0), (4, 3), (11, 3), (8, 2)):
        f.pt(x, y, CREAM)
    f.line(6, -1, 9, -1, GOLD)  # the leader's crown
    for x in (6, 9):
        f.pt(x, -2, GOLD)
    f.pt(7, -2, GOLD_DARK)
    f.pt(8, -2, GOLD_DARK)
    f.pt(7, -3, GOLD)
    for cx in (6, 9):
        f.d.ellipse((cx + f.ox - 2, 4 + f.oy, cx + f.ox + 1, 7 + f.oy), fill=(20, 20, 30), outline=GOLD)
    beak(f, 11, tip=GOLD)
    kiwi_badge(f, 10, 11)
    f.box(1, 14, 2, 15, (236, 190, 150))  # hand on the spear
    sneakers(f, WHITE, (104, 72, 46), y=18)
    return f.img


def yolko():
    """The egg thrower. Half an eggshell for a helmet, a round shaggy coat with yolk stains,
    a belt of big kiwi eggs, one egg raised in his hand ready to throw, a club in the other."""
    f = kiwi((200, 140, 100))
    f.line(0, 9, 0, 16, (110, 76, 48))  # club
    f.blob({(x, y) for y in range(5, 10) for x in (-1, 0, 1)}, (86, 60, 40))
    f.pt(0, 6, (190, 190, 200))
    f.pt(-1, 8, (190, 190, 200))
    shaggy_coat(f, wide=7)
    shell = {(x, y) for y in range(-1, 4) for x in range(4, 12) if not (y == -1 and x in (4, 11))}
    f.blob(shell, (244, 238, 220))
    for x in range(4, 12):  # cracked rim
        f.pt(x, 4 if x % 2 else 3, (244, 238, 220))
    f.pt(6, 0, (200, 190, 170))
    f.pt(9, 1, (200, 190, 170))
    beak(f, 6)
    f.line(1, 15, 14, 15, (90, 60, 36))  # egg belt round the waist
    for x in (2, 4, 10, 12):
        f.box(x, 13, x + 1, 15, (244, 238, 220), )
        f.pt(x + 1, 14, (200, 190, 170))
    for p in ((3, 14), (11, 10), (12, 15)):
        f.pt(*p, (244, 180, 40))
    f.line(12, 10, 14, 7, (200, 140, 100))  # raised arm
    f.d.ellipse((13 + f.ox, 3 + f.oy, 16 + f.ox, 7 + f.oy), fill=(244, 238, 220), outline=OUTLINE)
    f.pt(15, 5, (200, 190, 170))
    kiwi_badge(f, 3, 11)
    sneakers(f, (240, 220, 120), WHITE, y=18)
    return f.img


# ---------- top-down mock frames ----------

WARN = (255, 64, 64)  # the warning colour the Parrots' powers use on the ground
EARTH = (146, 118, 88)


def ground(w, h, seed):
    """Packed village earth with a few pebbles."""
    rng = random.Random(seed)
    img = Image.new("RGBA", (w, h), EARTH + (255,))
    d = ImageDraw.Draw(img)
    for _ in range(w * h // 18):
        d.point((rng.randrange(w), rng.randrange(h)), fill=rng.choice([(132, 106, 78), (160, 132, 100)]))
    for _ in range(w * h // 600):
        x, y = rng.randrange(w - 2), rng.randrange(h)
        d.line((x, y, x + 1, y), fill=(170, 162, 146))
    return img


def over(frame, draw):
    """Draw translucent shapes on a layer, then lay it over the frame."""
    lay = Image.new("RGBA", frame.size)
    draw(ImageDraw.Draw(lay))
    frame.alpha_composite(lay)


def place(frame, spr, x, y):
    """Put a sprite with its feet at (x, y), and a small shadow under it."""
    over(frame, lambda d: d.ellipse((x - 5, y - 2, x + 5, y + 1), fill=(0, 0, 0, 60)))
    frame.alpha_composite(spr, (x - spr.width // 2, y - spr.height))


def flash(spr, k=0.7):
    """A hit: the sprite turned most of the way to white."""
    out = spr.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (round(r + (255 - r) * k), round(g + (255 - g) * k), round(b + (255 - b) * k), a)
    return out


def squash(spr, sy=0.75):
    h = round(spr.height * sy)
    out = Image.new("RGBA", spr.size)
    out.alpha_composite(spr.resize((spr.width, h), Image.NEAREST), (0, spr.height - h))
    return out


def arrow(d, x, y, dx, dy, length=12):
    """An arrow at (x, y) pointing along (dx, dy)."""
    n = math.hypot(dx, dy)
    ux, uy = dx / n, dy / n
    tx, ty = x - ux * length, y - uy * length
    d.line((tx, ty, x, y), fill=(50, 34, 26, 255), width=1)
    d.point((round(x), round(y)), fill=(220, 220, 230, 255))
    d.point((round(x - ux), round(y - uy)), fill=(220, 220, 230, 255))
    d.point((round(tx), round(ty)), fill=(240, 240, 240, 255))
    d.point((round(tx + uy), round(ty - ux)), fill=(240, 240, 240, 255))


def stars(d, x, y):
    for dx, dy in ((-4, -3), (4, -4), (0, -6)):
        d.point((x + dx, y + dy), fill=(255, 230, 128, 255))


def sprite(path):
    return Image.open(ROOT / path).convert("RGBA")


def party():
    return {"mc": sprite("assets/art/player_blue.png"), "davor": sprite("assets/art/engineeria/davor.png"),
            "donat": sprite("assets/art/smokva/donat.png")}


# ---------- Opto's powers ----------

SHIELD_FILL = (250, 214, 60)


def shield_frames():
    """The bubble forms, holds two party members, and stops an arrow at its edge."""
    p, opto = party(), opto_fisher()
    cx, cy, r = 48, 46, 27
    frames = []

    def group(fr, inside=True):
        place(fr, p["davor"], 31, 59)
        place(fr, opto, 48, 60)
        place(fr, p["mc"], 65, 59)

    def bubble(d, rad, fill_a, rim_a, rim=SHIELD_FILL):
        d.ellipse((cx - rad, cy - rad, cx + rad, cy + rad), fill=SHIELD_FILL + (fill_a,), outline=rim + (rim_a,), width=2)
        d.arc((cx - rad + 4, cy - rad + 4, cx + rad - 4, cy + rad - 4), 200, 250, fill=(255, 255, 230, rim_a))

    fr = ground(96, 80, 1)
    group(fr)
    over(fr, lambda d: [d.point((round(cx + 13 * math.cos(a)), round(cy + 4 + 13 * math.sin(a))),
                                fill=(255, 236, 120, 255)) for a in [i * math.pi / 4 for i in range(8)]])
    frames.append((fr, "1. Opto lifts his hands; yellow sparks gather round him."))

    fr = ground(96, 80, 1)
    group(fr)
    over(fr, lambda d: bubble(d, 16, 40, 170))
    frames.append((fr, "2. The bubble grows from him outward (about half a second)."))

    fr = ground(96, 80, 1)
    group(fr)
    over(fr, lambda d: bubble(d, r, 55, 220))
    frames.append((fr, "3. It holds: Opto, Davor and the MC inside. Anyone inside is safe."))

    fr = ground(96, 80, 1)
    group(fr)
    over(fr, lambda d: (bubble(d, r, 55, 220), arrow(d, 82, 44, -1, 0)))
    frames.append((fr, "4. A Kiwi's arrow flies in from the right."))

    fr = ground(96, 80, 1)
    group(fr)

    def hit(d):
        bubble(d, r, 55, 220)
        d.arc((cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1), -25, 20, fill=(255, 255, 255, 255), width=2)
        arrow(d, cx + r + 2, 44, -1, 0)
        stars(d, cx + r + 4, 44)
    over(fr, hit)
    frames.append((fr, "5. It stops at the edge: the rim flashes white where it hit."))

    fr = ground(96, 80, 1)
    group(fr)
    over(fr, lambda d: (bubble(d, r, 55, 220), arrow(d, 82, 64, -1, 0.25)))
    frames.append((fr, "6. The arrow drops to the ground outside. The bubble holds."))
    return frames


def ring_frames():
    """A faint ring at full reach shows where it will hit; then a burst travels out from
    Opto's feet to that ring and hits every enemy on or inside it."""
    opto = opto_fisher()
    cx, cy, reach = 48, 48, 34
    foes = [(burrow(), 16, 42), (snoot(), 78, 32), (yolko(), 74, 74)]
    frames = []

    def scene(fr, hit=False, push=0):
        for spr, x, y in foes:
            if push:
                n = math.hypot(x - cx, y - cy)
                x, y = round(x + (x - cx) / n * push), round(y + (y - cy) / n * push)
            place(fr, flash(spr) if hit else spr, x, y)
        place(fr, opto, cx, cy + 2)

    def ring(d, rad, a, width=2):
        d.ellipse((cx - rad, cy - rad, cx + rad, cy + rad), outline=SHIELD_FILL + (a,), width=width)

    def reach_ring(d, a):
        d.ellipse((cx - reach, cy - reach, cx + reach, cy + reach), fill=SHIELD_FILL + (a // 5,),
                  outline=SHIELD_FILL + (a,), width=1)

    fr = ground(96, 88, 2)
    over(fr, lambda d: reach_ring(d, 110))
    scene(fr)
    frames.append((fr, "1. A faint yellow ring appears on the ground at full reach: everyone can see where it will hit."))

    fr = ground(96, 88, 2)
    over(fr, lambda d: (reach_ring(d, 150), ring(d, 6, 255, 2)))
    scene(fr)
    frames.append((fr, "2. A bright ring lights up at his feet."))

    fr = ground(96, 88, 2)
    over(fr, lambda d: (reach_ring(d, 150), ring(d, 10, 80), ring(d, 20, 255, 3)))
    scene(fr)
    frames.append((fr, "3. The burst travels outward from his feet."))

    fr = ground(96, 88, 2)
    over(fr, lambda d: (ring(d, 24, 70), ring(d, reach, 255, 3)))
    scene(fr, hit=True)
    over(fr, lambda d: [stars(d, x, y - 24) for _, x, y in foes])
    frames.append((fr, "4. It reaches the faint ring and hits every enemy inside it at once, all round him."))

    fr = ground(96, 88, 2)
    over(fr, lambda d: ring(d, reach + 4, 70))
    scene(fr, push=5)
    frames.append((fr, "5. They are knocked back; the ring fades."))
    return frames


# ---------- the Kiwis' powers ----------

DIRT = (104, 78, 52)


def warn_circle(d, x, y, r, a=90):
    d.ellipse((x - r, y - r, x + r, y + r), fill=WARN + (a,), outline=WARN + (230,))


def mound(d, x, y):
    d.ellipse((x - 4, y - 3, x + 4, y + 2), fill=DIRT + (255,), outline=(70, 52, 34, 255))
    d.point((x - 1, y - 2), fill=(140, 110, 80, 255))


def cracks(d, x, y, r):
    """A ring of red cracks on the ground."""
    for i in range(10):
        t = i * math.pi / 5
        x0, y0 = x + r * math.cos(t), y + r * 0.8 * math.sin(t)
        x1, y1 = x + (r - 4) * math.cos(t + 0.2), y + (r - 4) * 0.8 * math.sin(t + 0.2)
        d.line((x0, y0, x1, y1), fill=WARN + (240,))
    d.ellipse((x - r, y - r * 0.8, x + r, y + r * 0.8), fill=WARN + (60,), outline=WARN + (200,))


def burrow_frames():
    k, mc = burrow(), party()["mc"]
    out = []
    fr = ground(96, 72, 3)
    over(fr, lambda d: (d.ellipse((10, 50, 22, 56), fill=(60, 44, 30, 255)),
                        [d.point((8 + i * 3, 46 - (i % 3)), fill=DIRT + (255,)) for i in range(6)]))
    place(fr, squash(k, 0.6), 16, 54)
    place(fr, mc, 76, 52)
    out.append((fr, "1. Burrow dives into the ground, throwing up dirt."))

    fr = ground(96, 72, 3)
    over(fr, lambda d: (d.ellipse((10, 50, 22, 56), fill=(60, 44, 30, 255)),
                        [d.point((22 + i * 4, 53 - i // 3), fill=DIRT + (255,)) for i in range(8)],
                        mound(d, 54, 51)))
    place(fr, mc, 76, 52)
    out.append((fr, "2. A moving dirt mound shows where he is under the ground."))

    fr = ground(96, 72, 3)
    over(fr, lambda d: (cracks(d, 76, 51, 12), mound(d, 74, 52)))
    place(fr, mc, 76, 52)
    out.append((fr, "3. A ring of red cracks opens under the target. Step out of it."))

    fr = ground(96, 72, 3)

    def burst(d):
        for i in range(12):
            t = i * math.pi / 6
            d.rectangle((round(76 + 13 * math.cos(t)), round(51 + 9 * math.sin(t)),
                         round(77 + 13 * math.cos(t)), round(52 + 9 * math.sin(t))), fill=DIRT + (255,))
    over(fr, burst)
    place(fr, k, 74, 54)
    place(fr, flash(mc), 87, 42)
    over(fr, lambda d: stars(d, 87, 18))
    out.append((fr, "4. He bursts up club first with a ring of dirt; anyone in the ring is hit and thrown."))
    return out


def glide_frames():
    k, mc = flaps(), party()["mc"]
    out = []

    def shadow(d, x, y, rx=6):
        d.ellipse((x - rx, y - 2, x + rx, y + 2), fill=(0, 0, 0, 90))

    fr = ground(96, 72, 4)
    over(fr, lambda d: shadow(d, 18, 60))
    fr.alpha_composite(k, (6, 60 - 36 - 8))
    place(fr, mc, 78, 58)
    out.append((fr, "1. Flaps beats his tiny wings very fast and lifts off. His shadow stays on the ground."))

    fr = ground(96, 72, 4)
    over(fr, lambda d: shadow(d, 48, 58, 5))
    fr.alpha_composite(k, (36, 58 - 36 - 22))
    place(fr, mc, 78, 58)
    out.append((fr, "2. In the air: swords pass under him, only arrows hit. The shadow shows where he is."))

    fr = ground(96, 72, 4)
    over(fr, lambda d: (warn_circle(d, 78, 57, 12), shadow(d, 76, 56, 5)))
    fr.alpha_composite(k, (64, 56 - 36 - 22))
    place(fr, mc, 78, 58)
    out.append((fr, "3. Over the target a red circle marks where he will drop."))

    fr = ground(96, 72, 4)
    over(fr, lambda d: [d.arc((66 - i, 50 - i // 2, 90 + i, 64 + i // 2), 0, 360, fill=(200, 180, 150, 120)) for i in (0, 4)])
    place(fr, k, 78, 58)
    for x, y in ((70, 64), (86, 52)):
        over(fr, lambda d, x=x, y=y: arrow(d, x, y, 0, 1, 5))
    place(fr, flash(mc), 87, 68)
    over(fr, lambda d: stars(d, 87, 44))
    out.append((fr, "4. He drops onto it with arrows shot on the way down; anyone in the circle is hit."))
    return out


def footprint(d, x, y, dx, dy, a=230):
    """A three-toed kiwi footprint pointing along (dx, dy)."""
    n = math.hypot(dx, dy)
    ux, uy = dx / n, dy / n
    px, py = -uy, ux
    d.point((round(x), round(y)), fill=WARN + (a,))
    for s in (-1, 0, 1):
        for k in (1, 2):
            d.point((round(x + ux * k + px * s * k * 0.8), round(y + uy * k + py * s * k * 0.8)), fill=WARN + (a,))


def zigzag_frames():
    k, p = scoot(), party()
    path = [(10, 50), (34, 34), (58, 58), (88, 42)]
    out = []

    def prints(d, upto=len(path) - 1, a=230):
        for i in range(upto):
            (x0, y0), (x1, y1) = path[i], path[i + 1]
            steps = round(math.hypot(x1 - x0, y1 - y0) / 6)
            for j in range(steps):
                t = (j + 0.5) / steps
                side = 1.5 if j % 2 else -1.5
                dx, dy = x1 - x0, y1 - y0
                n = math.hypot(dx, dy)
                footprint(d, x0 + dx * t - dy / n * side, y0 + dy * t + dx / n * side, dx, dy, a)

    fr = ground(96, 72, 5)
    over(fr, prints)
    place(fr, squash(k, 0.85), 10, 54)
    place(fr, p["mc"], 58, 60)
    place(fr, p["davor"], 86, 46)
    out.append((fr, "1. Scoot crouches low; red three-toed footprints show his zig-zag path."))

    fr = ground(96, 72, 5)
    over(fr, lambda d: (prints(d, a=110), [d.ellipse((12 + i * 7, 46 - i * 5, 16 + i * 7, 49 - i * 5),
                                                     fill=(200, 180, 150, 160)) for i in range(3)]))
    place(fr, squash(k, 0.7), 34, 38)
    place(fr, p["mc"], 58, 60)
    place(fr, p["davor"], 86, 46)
    out.append((fr, "2. He runs it low and very fast, kicking up dust at each turn."))

    fr = ground(96, 72, 5)
    over(fr, lambda d: prints(d, a=70))
    place(fr, squash(k, 0.7), 62, 56)
    place(fr, flash(p["mc"]), 52, 70)
    place(fr, p["davor"], 86, 46)
    over(fr, lambda d: stars(d, 52, 46))
    out.append((fr, "3. Anyone on the path is knocked aside and hurt."))

    fr = ground(96, 72, 5)
    place(fr, flash(p["davor"], 0.5), 80, 30)
    place(fr, k, 86, 48)
    place(fr, p["mc"], 52, 70)
    out.append((fr, "4. He skids to a stop at the end of the path, open for a moment."))
    return out


def peck_frames():
    k, mc = snoot(), party()["mc"]
    ox, oy = 20, 46
    out = []
    cone = [(ox + 6, oy - 2), (ox + 46, oy - 18), (ox + 46, oy + 14)]

    def dots(d, n):
        rng = random.Random(9)
        for _ in range(n):
            t, s = rng.random(), rng.uniform(-1, 1)
            x = ox + 10 + t * 34
            d.ellipse((x - 1, oy - 2 + s * t * 13 - 1, x + 1, oy - 2 + s * t * 13 + 1), fill=WARN + (230,))

    fr = ground(96, 72, 6)
    over(fr, lambda d: d.polygon(cone, fill=WARN + (80,), outline=WARN + (200,)))
    place(fr, k, ox, oy + 6)
    place(fr, mc, 58, oy + 8)
    out.append((fr, "1. Snoot leans in; a red cone shows in front of him."))

    fr = ground(96, 72, 6)
    over(fr, lambda d: (d.polygon(cone, fill=WARN + (80,), outline=WARN + (200,)), dots(d, 10)))
    place(fr, k, ox, oy + 6)
    place(fr, mc, 58, oy + 8)
    out.append((fr, "2. Dots fill the cone where the pecks will land."))

    fr = ground(96, 72, 6)
    over(fr, lambda d: (d.polygon(cone, fill=WARN + (40,)),
                        [d.line((ox + 12 + i * 4, oy - 4 + (i % 3 - 1) * 5, ox + 18 + i * 4, oy - 4 + (i % 3 - 1) * 6),
                                fill=(255, 255, 255, 230)) for i in range(8)]))
    place(fr, k, ox + 4, oy + 6)
    place(fr, flash(mc), 58, oy + 8)
    over(fr, lambda d: stars(d, 58, oy - 16))
    out.append((fr, "3. Eight beak and spear strikes in about a second; each one hurts a little."))

    fr = ground(96, 72, 6)
    over(fr, lambda d: d.polygon(cone, fill=WARN + (40,)))
    place(fr, k, ox, oy + 6)
    place(fr, mc, 64, oy + 26)
    out.append((fr, "4. Outside the cone you are safe; behind him he is open."))
    return out


def egg_frames():
    k, mc = yolko(), party()["mc"]
    spots = [(56, 40), (74, 56), (54, 62)]
    out = []

    def egg(d, x, y):
        d.ellipse((x - 2, y - 3, x + 2, y + 2), fill=(244, 238, 220, 255), outline=(28, 23, 48, 255))

    def yolk(d, x, y, r=9):
        d.ellipse((x - r, y - r * 0.7, x + r, y + r * 0.7), fill=(244, 190, 40, 220))
        d.ellipse((x - 3, y - 2, x + 3, y + 2), fill=(250, 150, 30, 255))
        for dx, dy in ((-6, -2), (5, 3), (2, -5)):
            d.point((x + dx, y + dy), fill=(255, 255, 255, 255))

    fr = ground(96, 72, 7)
    over(fr, lambda d: [warn_circle(d, x, y, 8, 70) for x, y in spots])
    place(fr, k, 16, 52)
    place(fr, mc, 72, 54)
    out.append((fr, "1. Yolko raises an egg; red circles show where the eggs will land."))

    fr = ground(96, 72, 7)
    over(fr, lambda d: ([warn_circle(d, x, y, 8, 70) for x, y in spots],
                        [d.arc((20, y - 30, x + 8, y + 10), 200, 300, fill=(255, 255, 255, 120)) for x, y in spots],
                        [egg(d, x - 8, y - 18) for x, y in spots]))
    place(fr, k, 16, 52)
    place(fr, mc, 72, 54)
    out.append((fr, "2. Big kiwi eggs fly over in high arcs."))

    fr = ground(96, 72, 7)
    over(fr, lambda d: [yolk(d, x, y) for x, y in spots])
    place(fr, k, 16, 52)
    place(fr, flash(mc), 72, 54)
    out.append((fr, "3. They burst on the circles; anyone under one is hit."))

    fr = ground(96, 72, 7)
    over(fr, lambda d: [yolk(d, x, y) for x, y in spots])
    place(fr, k, 16, 52)
    place(fr, mc, 74, 57)
    over(fr, lambda d: [d.point((70 + i * 2, 58 + i % 2), fill=(250, 170, 30, 255)) for i in range(4)])
    out.append((fr, "4. The sticky yolk stays a few seconds and slows anyone standing in it."))
    return out


# ---------- the sheets ----------

BG = (40, 34, 58, 255)
PANEL = (52, 46, 72)

PEOPLE = [
    (opto_fisher, "OPTO  A: net mender",
     "Faded teal shirt, sleeves rolled, a rope coil over the shoulder, rolled trousers, green "
     "rubber boots. The only yellow is a cord on his wrist."),
    (opto_apron, "OPTO  B: boat hand",
     "Striped shirt under a rust oilskin apron, red knit cap, a wicker creel for langoustines. "
     "A small yellow neckerchief."),
    (opto_jumper, "OPTO  C: wool jumper",
     "Cream knitted jumper with a yellow elbow patch, olive trousers, hair over the ears, a "
     "langoustine held by the tail."),
    (dalibor_coat, "DALIBOR  A: long coat",
     "Grey hair thin on top, grey moustache, a long mended brown coat, grey scarf, walking stick. "
     "Under the coat: a navy waistcoat with one gold button, all that is left of the Admin."),
    (dalibor_smock, "DALIBOR  B: smock",
     "Bald with grey sides, short grey beard, small round glasses, a blue-grey fisherman's smock "
     "with a patched elbow, rope belt, a netting needle and a pipe. No Republic hint at all."),
]

KIWIS = [
    (snoot, "SNOOT (leader)  level 12",
     "The longest beak, gold-tipped, a small gold crown on a bucket hat with dots, giant round "
     "gold sunglasses, a spear with a beak for a head. Power: PECK FLURRY. A red cone in front "
     "fills with dots where the pecks will land, then eight quick strikes land in it. Safe "
     "outside the cone and behind him."),
    (scoot, "SCOOT  level 10",
     "Feather mohawk, red sweatband, track jacket with stripes, two short swords on his back, "
     "huge red racing sneakers. Power: ZIG-ZAG CHARGE. Red three-toed footprints show his "
     "path; he runs it low and fast, knocks aside anyone on it, then skids and is open."),
    (burrow, "BURROW  level 11",
     "Miner's helmet with a lamp and gold band, goggles, dirt on the coat, a heavy studded "
     "club. Power: DIGS UNDER. A moving dirt mound shows where he is; a ring of red cracks "
     "opens under the target, then he bursts up club first with a ring of dirt."),
    (flaps, "FLAPS  level 11",
     "Aviator cap, goggles up, white scarf, stubby wings that beat very fast, a bow. Power: "
     "GLIDE. The only kiwi who can fly, which the others find unfair. In the air only his "
     "shadow is on the ground; swords can't reach him, arrows can. Drops arrows on a red "
     "circle or dives onto it himself."),
    (yolko, "YOLKO  level 10",
     "Half an eggshell for a helmet, yolk stains, a belt of big kiwi eggs, one egg raised, a "
     "club in the other hand. Power: EGG LOB. Red circles show where the eggs land; they "
     "burst into sticky yolk that slows anyone standing in it for a few seconds."),
]


def wrap(d, text, width):
    lines, cur = [], ""
    for word in text.split():
        test = (cur + " " + word).strip()
        if d.textlength(test, font=FONT) > width and cur:
            lines.append(cur)
            cur = word
        else:
            cur = test
    return lines + [cur]


def label(d, x, y, text):
    d.rectangle((x, y, x + int(d.textlength(text, font=FONT)) + 8, y + 13), fill=YELLOW, outline=INK)
    d.text((x + 4, y + 1), text, font=FONT, fill=INK)


def figure_row(sheet, d, entries, y, cell, scale=5, note_w=150):
    for i, (draw, name, note) in enumerate(entries):
        x = 14 + i * cell
        img = draw()
        big = img.resize((W * scale, H * scale), Image.NEAREST)
        label(d, x, y, name)
        d.rectangle((x, y + 18, x + big.width, y + 18 + big.height), fill=PANEL)
        sheet.alpha_composite(big, (x, y + 18))
        sheet.alpha_composite(img, (x + big.width + 6, y + 18 + big.height - H))
        for j, ln in enumerate(wrap(d, note, cell - 14)):
            d.text((x, y + 24 + big.height + j * 12), ln, font=FONT, fill=CREAM)


def build_cast():
    cell = 296
    sheet = Image.new("RGBA", (cell * 5 + 20, 680), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 10), "SKAMP - Opto (21) and his foster father Dalibor: ordinary villagers in a langoustine-fishing "
           "village. Shown at 5x, game size beside each.", font=FONT, fill=CREAM)
    figure_row(sheet, d, PEOPLE, 34, cell)
    d.text((14, 344), "THE BORDEU KIWIS - flightless-bird hackers who plunder villages. Shorter than people, shaggy "
           "brown feathers, long thin beaks, hacker dots. Gang mark (proposal): a kiwi-fruit slice badge, "
           "its seeds are the dots.", font=FONT, fill=CREAM)
    d.text((14, 358), "Levels for comparison: Purple Parrots 9-11, Donat 12. Every power shows on the ground "
           "before it hits; step by step in skamp_kiwi_powers_concept.png.", font=FONT, fill=CREAM)
    figure_row(sheet, d, KIWIS, 380, cell)
    return sheet


def strip(sheet, d, frames, x, y, scale=3, gap=12):
    """Frames side by side, enlarged, with captions; returns the bottom y."""
    fw, fh = frames[0][0].size
    bottom = y
    for i, (fr, cap) in enumerate(frames):
        fx = x + i * (fw * scale + gap)
        sheet.alpha_composite(fr.resize((fw * scale, fh * scale), Image.NEAREST), (fx, y))
        d.rectangle((fx - 1, y - 1, fx + fw * scale, y + fh * scale), outline=INK)
        lines = wrap(d, cap, fw * scale)
        for j, ln in enumerate(lines):
            d.text((fx, y + fh * scale + 4 + j * 12), ln, font=FONT, fill=CREAM)
        bottom = max(bottom, y + fh * scale + 8 + len(lines) * 12)
    return bottom


def game_size_row(sheet, d, frames, x, y, gap=8):
    d.text((x, y), "game size:", font=FONT, fill=CREAM)
    for i, (fr, _) in enumerate(frames):
        sheet.alpha_composite(fr, (x + 64 + i * (fr.width + gap), y))
    return y + frames[0][0].height


def build_powers():
    shield, ring = shield_frames(), ring_frames()
    sheet = Image.new("RGBA", (6 * 300 + 20, 940), BG)
    d = ImageDraw.Draw(sheet)
    label(d, 14, 10, "OPTO'S YELLOW SHIELD")
    d.text((180, 11), "A bubble round Opto that protects him and everyone inside. Arrows stop at its edge. "
           "Shown at 3x.", font=FONT, fill=CREAM)
    y = strip(sheet, d, shield, 14, 32)
    y = game_size_row(sheet, d, shield, 14, y + 4)
    label(d, 14, y + 20, "OPTO'S 360-DEGREE RING")
    d.text((200, y + 21), "A faint ring at full reach shows where it will hit; then a burst travels out "
           "from his feet to that ring and hits every enemy inside it. Shown at 3x.", font=FONT, fill=CREAM)
    y = strip(sheet, d, ring, 14, y + 42)
    y = game_size_row(sheet, d, ring, 14, y + 4)
    return sheet.crop((0, 0, sheet.width, y + 14))


def build_kiwi_powers():
    strips = [("SNOOT - PECK FLURRY (leader, 12)", peck_frames()), ("SCOOT - ZIG-ZAG CHARGE (10)", zigzag_frames()),
              ("BURROW - DIGS UNDER (11)", burrow_frames()), ("FLAPS - GLIDE (11)", glide_frames()),
              ("YOLKO - EGG LOB (10)", egg_frames())]
    sheet = Image.new("RGBA", (4 * 300 + 260, 5 * 290 + 40), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 10), "THE BORDEU KIWIS' POWERS - each shows on the ground in red before it hits, like the "
           "Purple Parrots' powers. Shown at 3x; game size on the right.", font=FONT, fill=CREAM)
    y = 30
    for name, frames in strips:
        label(d, 14, y, name)
        bottom = strip(sheet, d, frames, 14, y + 18)
        gx = 14 + 4 * 300 + 10
        for i, (fr, _) in enumerate(frames):
            sheet.alpha_composite(fr, (gx + (i % 2) * (fr.width + 6), y + 18 + (i // 2) * (fr.height + 6)))
        y = bottom + 14
    return sheet.crop((0, 0, sheet.width, y + 6))


def main():
    for out, build in ((OUT_CAST, build_cast), (OUT_POWERS, build_powers), (OUT_KIWI, build_kiwi_powers)):
        out.parent.mkdir(parents=True, exist_ok=True)
        build().convert("RGB").save(out)
        print(out.relative_to(ROOT))


if __name__ == "__main__":
    main()
