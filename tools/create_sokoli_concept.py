"""Concept sheet: the Sokoli, Julius's elite group of four.

Cena (13, stealth), Colonel Pjeskers (13, cook and healer), Flasta (14, berserker in two forms)
and Nikola (17, Julius's right hand, flies). All four use Glitching: copying objects or motions
and phasing the body. "Sokol" means falcon; only Nikola carries a small falcon brooch.

Layout follows julius_concept.png: a group row, then per character a name label, a 4x enlargement,
the game-size sprite, a short description and a three-frame sketch of the power. The sketches use
the blue player and Davor as placeholders for the party.

Colour rules: no navy together with gold (Republic colours); Julius owns wine, cream and silver, so
the Sokoli lean on teal and lilac (Cena), olive and white (Pjeskers), rust and bandage cream
(Flasta) and black with cherry red (Nikola, the only one in a long black coat). No guns.

Deterministic: only seeded random.Random. Run with /usr/bin/python3.
Writes art/concepts/sokoli_concept.png.
"""

from pathlib import Path
import math
import random

from PIL import Image, ImageDraw

from create_skamp_cast_concept import (Fig, body, over, place, ground, party, wrap, label, flash,
                                       stars, arrow, OUTLINE, WHITE, W, H)
from create_otpornik_ship_art import INK, CREAM, FONT

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/sokoli_concept.png"

SKIN = (222, 168, 128)
SKIN_DARK = (190, 134, 100)
SILVER = (206, 212, 220)
SILVER_DARK = (132, 140, 152)
CYAN = (150, 250, 255)
RED = (200, 46, 44)
TEAL = (52, 150, 150)
TEAL_DARK = (30, 98, 104)
LILAC = (176, 134, 214)
LILAC_DARK = (122, 88, 164)
OLIVE = (96, 112, 62)
OLIVE_DARK = (62, 76, 40)
APRON = (240, 236, 224)
TOMATO = (214, 62, 50)
IRON = (52, 52, 60)
IRON_LIGHT = (96, 96, 110)
BANDAGE = (234, 222, 192)
BANDAGE_DARK = (194, 176, 142)
FUR = (132, 88, 52)
FUR_LIGHT = (176, 130, 86)
LEATHER = (96, 60, 36)
FLAME = (224, 88, 36)
COAT = (30, 28, 36)
COAT_LIGHT = (62, 60, 74)
CHERRY = (190, 36, 62)
HAIR_PALE = (214, 216, 224)

FALCON = ["..XXX..",
          "X.XXX.X",
          "XXXXXXX",
          ".XXXXX.",
          "..X.X.."]


def falcon(f, x, y, c, c2=None):
    """A 7x5 falcon seen from the front, wings spread."""
    for j, row in enumerate(FALCON):
        for i, ch in enumerate(row):
            if ch == "X":
                f.pt(x + i, y + j, c)
    if c2:
        f.pt(x + 3, y + 1, c2)


def dots(f, cells, base, dot, step=3, shift=0):
    f.blob(cells, lambda x, y: dot if (x + 2 * y + shift) % step == 0 and y % 2 == 0 else base, outline=None)


# ---------- Cena ----------

def cena():
    """A baggy teal hoodie covered in white dots, a hood with a floppy lilac-tipped point, a lilac
    dotted mask over the lower face, mismatched trousers (one leg lilac), mismatched sneakers,
    a short glowing phase blade."""
    f = body(skin=SKIN, hair=TEAL_DARK, shirt=TEAL, trousers=TEAL_DARK)
    hood = {(x, y) for y in range(1, 9) for x in range(4, 12)} - {(4, 1), (11, 1), (4, 8), (11, 8)}
    f.blob(hood, lambda x, y: TEAL_DARK if y == 1 else TEAL, outline=OUTLINE)
    for x, y in {(x, y) for y in range(4, 7) for x in range(6, 10)}:  # face window
        f.pt(x, y, SKIN)
    f.pt(6, 5, INK)
    f.pt(9, 5, INK)
    f.line(6, 4, 7, 4, TEAL_DARK)  # frowning brows
    f.line(8, 4, 9, 4, TEAL_DARK)
    mask = {(x, y) for y in range(7, 9) for x in range(5, 11)}
    dots(f, mask, LILAC, WHITE, step=2)
    f.line(5, 7, 10, 7, LILAC_DARK)
    f.pt(12, 2, TEAL)  # the floppy point of the hood
    f.pt(13, 2, TEAL)
    f.pt(14, 3, TEAL)
    f.box(14, 4, 15, 5, LILAC, OUTLINE)  # lilac bobble
    f.pt(14, 4, WHITE)
    torso = {(x, y) for y in range(9, 18) for x in range(2, 14)}
    dots(f, torso, TEAL, WHITE, step=3)
    for x, y in torso:
        for nx, ny in ((x + 1, y), (x - 1, y)):
            if (nx, ny) not in torso:
                f.pt(nx, ny, OUTLINE)
    f.box(2, 10, 3, 16, LILAC, OUTLINE)  # lilac left sleeve
    for y in (11, 13, 15):
        f.pt(2, y, WHITE)
    f.line(5, 16, 10, 16, TEAL_DARK)  # kangaroo pocket
    f.box(3, 18, 7, 20, LILAC, OUTLINE)  # one leg lilac, one teal, both baggy
    f.box(8, 18, 12, 20, TEAL_DARK, OUTLINE)
    f.pt(4, 19, WHITE)
    f.pt(6, 20, WHITE)
    f.box(3, 21, 7, 23, LILAC_DARK, OUTLINE)
    f.line(3, 23, 7, 23, WHITE)
    f.box(8, 21, 12, 23, WHITE, OUTLINE)
    f.line(8, 23, 12, 23, TEAL)
    f.pt(13, 16, SKIN)  # blade hand
    f.line(14, 15, 14, 14, SILVER_DARK)
    f.line(13, 14, 15, 14, SILVER)  # guard
    for y in range(5, 14):  # the phase blade: pale core, cyan glow
        f.pt(14, y, WHITE)
        f.pt(13, y, CYAN)
        f.pt(15, y, CYAN)
    f.pt(14, 4, CYAN)
    return f.img


# ---------- Colonel Pjeskers ----------

def pjeskers():
    """A round cook in an olive colonel's jacket with silver epaulettes, a white apron with
    tomato-red dots, a tall white toque with an olive band, a huge grey moustache,
    dotted checker trousers, an iron frying pan in one hand and a plate of food in the other."""
    f = body(skin=(226, 152, 120), hair=(150, 144, 138), shirt=OLIVE, trousers=OLIVE_DARK)
    toque = {(x, y) for y in range(-3, 3) for x in range(3, 13)} - {(3, -3), (12, -3), (3, -2), (12, -2),
                                                                      (6, -3), (9, -3)}
    toque |= {(x, -4) for x in (5, 7, 8, 10)}
    f.blob(toque, lambda x, y: APRON if y < 2 else OLIVE, outline=OUTLINE)
    f.line(4, 1, 11, 1, OLIVE)
    f.line(4, 2, 11, 2, OLIVE_DARK)
    jacket = {(x, y) for y in range(9, 18) for x in range(1, 15)}
    f.blob(jacket, OLIVE, outline=OUTLINE)
    f.line(1, 9, 3, 9, SILVER)  # epaulettes with fringe
    f.line(12, 9, 14, 9, SILVER)
    for x in (1, 2, 3, 12, 13, 14):
        f.pt(x, 10, SILVER_DARK)
    apron = {(x, y) for y in range(11, 21) for x in range(4, 12)}
    dots(f, apron, APRON, TOMATO, step=3)
    for x, y in apron:
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1)):
            if (nx, ny) not in apron:
                f.pt(nx, ny, OUTLINE)
    f.pt(6, 5, INK)
    f.pt(9, 5, INK)
    f.line(5, 4, 7, 4, (170, 164, 158))  # bushy brows
    f.line(8, 4, 10, 4, (170, 164, 158))
    f.pt(7, 6, (238, 120, 104))  # nose
    f.pt(8, 6, (238, 120, 104))
    f.line(4, 7, 11, 7, (176, 170, 164))  # the moustache, wider than the face
    f.line(5, 8, 6, 8, (176, 170, 164))
    f.line(9, 8, 10, 8, (176, 170, 164))
    f.pt(3, 8, (176, 170, 164))
    f.pt(12, 8, (176, 170, 164))
    f.line(5, 10, 10, 10, APRON)
    for y in (11, 13, 15):  # silver buttons down the jacket edge
        f.pt(3, y, SILVER)
        f.pt(12, y, SILVER)
    checker = {(x, y) for y in range(19, 21) for x in range(3, 13)} - apron
    dots(f, checker, OLIVE_DARK, WHITE, step=2)
    boots_ = LEATHER
    f.box(3, 21, 7, 23, boots_, OUTLINE)
    f.box(8, 21, 12, 23, boots_, OUTLINE)
    f.pt(14, 16, (226, 152, 120))
    f.pt(13, 16, (226, 152, 120))
    f.line(13, 15, 14, 13, IRON)  # pan handle
    pan = {(x, y) for y in range(5, 12) for x in range(11, 18)} - {(11, 5), (17, 5), (11, 11), (17, 11)}
    f.blob(pan, lambda x, y: IRON_LIGHT if (x, y) in {(12, 6), (13, 6), (12, 7)} else IRON, outline=OUTLINE)
    for x, y in {(x, y) for y in range(7, 10) for x in range(13, 16)}:
        f.pt(x, y, (30, 30, 36))
    f.pt(15, 8, (236, 200, 90))  # a fried egg left in it
    f.pt(14, 8, WHITE)
    f.pt(15, 9, WHITE)
    f.pt(0, 16, (226, 152, 120))
    f.box(-3, 14, 1, 15, SILVER, OUTLINE)  # plate
    f.pt(-2, 13, TOMATO)  # food on it
    f.pt(-1, 13, (96, 150, 60))
    f.pt(0, 13, (236, 200, 90))
    return f.img


# ---------- Flasta ----------

def clear(f, x0, y0, x1, y1):
    """Erase body cells to transparent so a new silhouette can replace the base sprite."""
    f.d.rectangle((x0 + f.ox, y0 + f.oy, x1 + f.ox, y1 + f.oy), fill=(0, 0, 0, 0))


def flasta_shape():
    """The feminine silhouette shared by both forms, as sets of body cells: a bust, a narrow waist,
    wider hips, slim arms and legs. The head stays the regular 6-wide game head."""
    chest = {(x, y) for y in range(9, 13) for x in range(3, 13)}
    waist = {(x, y) for y in range(13, 16) for x in range(4, 12)}
    hips = {(x, y) for y in range(16, 19) for x in range(3, 13)}
    arm_l = {(x, y) for y in range(10, 16) for x in (1, 2)}
    arm_r = {(x, y) for y in range(10, 16) for x in (13, 14)}
    legs = {(x, y) for y in range(19, 24) for x in list(range(4, 8)) + list(range(8, 12)) if not (x == 7 and y < 22)}
    return chest | waist | hips, arm_l | arm_r, legs


def flasta_head(f, angry):
    """Regular head. Flame hair on top with a few spikes, a long strand down each side, a bandage
    band across the brow. Form one also wraps the mouth and chin; form two has bared teeth and
    glowing eyes, with the brow band torn."""
    for x, y in ((6, 1), (9, 1), (8, 0), (5, 1), (10, 1)):
        f.pt(x, y, FLAME)
    for x, y in ((6, 1), (9, 1)):
        f.pt(x, y, (240, 150, 60))
    for y in range(3, 11):
        f.pt(4, y, FLAME if y % 2 else (240, 150, 60))
        f.pt(11, y, FLAME if y % 2 else (240, 150, 60))
    f.pt(3, 4, OUTLINE)
    f.pt(12, 4, OUTLINE)
    for x in range(5, 11):
        for y in (2, 3):
            f.pt(x, y, FLAME if (x + y) % 3 else (240, 150, 60))
    f.line(5, 4, 10, 4, BANDAGE)  # brow band
    for x in (6, 9):
        f.pt(x, 4, BANDAGE_DARK)
    for x, y in {(x, y) for y in range(5, 9) for x in range(5, 11)}:
        f.pt(x, y, SKIN)
    if angry:
        f.pt(6, 5, (255, 70, 60))
        f.pt(9, 5, (255, 70, 60))
        f.pt(5, 5, OUTLINE)
        f.pt(10, 5, OUTLINE)
        f.line(5, 7, 10, 7, WHITE)  # bared teeth
        f.line(5, 8, 10, 8, OUTLINE)
        f.line(4, 4, 3, 6, BANDAGE)  # the torn brow band hangs
        f.pt(3, 7, BANDAGE_DARK)
    else:
        f.pt(6, 5, INK)
        f.pt(9, 5, INK)
        f.pt(5, 4, OUTLINE)  # lashes
        f.pt(10, 4, OUTLINE)
        f.pt(5, 5, SKIN_DARK)
        f.pt(10, 5, SKIN_DARK)
        f.box(5, 7, 10, 8, BANDAGE)  # wrap over mouth and chin
        f.pt(6, 8, BANDAGE_DARK)
        f.pt(9, 7, BANDAGE_DARK)
        f.pt(11, 8, BANDAGE)  # loose end
        f.pt(12, 9, BANDAGE)


def flasta_a():
    """First form: a mummy-style woman wrapped head to foot in fitted cream bandages dotted with
    red, with a bust, a narrow waist and hips. Flame hair shows between the wraps, loose ends trail
    from her wrist, waist and ankle, a short fur skirt and one fur shoulder piece, a broadsword."""
    f = body(skin=SKIN, hair=FLAME, shirt=BANDAGE, trousers=BANDAGE_DARK)
    clear(f, 0, 9, 15, 23)
    torso, arms, legs = flasta_shape()
    wrap = lambda x, y: (RED if (x * 2 + y) % 9 == 0 else BANDAGE_DARK if (x + y) % 3 == 0 else BANDAGE)
    f.blob(torso | arms | legs, wrap, outline=OUTLINE)
    for x in list(range(4, 7)) + list(range(9, 12)):  # the line under the bust
        f.pt(x, 12, BANDAGE_DARK)
    f.line(4, 15, 11, 15, LEATHER)  # belt
    f.pt(8, 15, SILVER)
    skirt = {(x, y) for y in range(16, 19) for x in range(3, 13)} - {(3, 16), (12, 16)}
    f.blob(skirt, lambda x, y: FUR_LIGHT if (x + y) % 2 else FUR, outline=OUTLINE)
    for x, y in ((2, 11), (3, 10), (4, 10)):  # fur shoulder piece on one shoulder
        f.pt(x, y, FUR)
    f.line(1, 9, 4, 9, FUR_LIGHT)
    f.line(1, 10, 3, 10, FUR)
    f.pt(0, 10, OUTLINE)
    f.pt(1, 8, OUTLINE)
    f.line(2, 8, 4, 8, OUTLINE)
    f.line(4, 23, 7, 23, BANDAGE_DARK)  # wrapped feet
    f.line(8, 23, 11, 23, BANDAGE_DARK)
    for k, (x, y) in enumerate(((0, 16), (-1, 17), (-2, 18), (-2, 19), (-3, 20))):  # loose end from the left wrist
        f.pt(x, y, BANDAGE if k % 2 else BANDAGE_DARK)
    for k, (x, y) in enumerate(((13, 16), (14, 17))):
        f.pt(x, y, BANDAGE)
    for k, (x, y) in enumerate(((3, 22), (2, 23), (1, 23), (0, 22))):  # loose end from the ankle
        f.pt(x, y, BANDAGE if k % 2 else BANDAGE_DARK)
    f.pt(14, 16, SKIN)  # sword hand
    f.line(14, 16, 14, 17, LEATHER)
    f.line(12, 15, 16, 15, SILVER_DARK)
    f.box(14, -3, 15, 14, SILVER, OUTLINE)
    f.line(14, -2, 14, 13, WHITE)
    f.line(15, -2, 15, 13, SILVER_DARK)
    flasta_head(f, angry=False)
    return f.img


def flasta_b():
    """Second form: the wraps are torn off. Bare skin with red war-paint dots and scars, only a
    ragged bandage bra, a torn skirt of strips hanging to the knees, shreds on the forearms and
    shins, the same fur shoulder piece. Eyes glow, teeth bared, hair brighter with taller spikes.
    The skin against the cream strips is what makes the change obvious at game size."""
    f = body(skin=SKIN, hair=FLAME, shirt=SKIN, trousers=(110, 30, 44))
    clear(f, 0, 9, 15, 23)
    torso, arms, legs = flasta_shape()
    f.blob(torso | arms | legs, lambda x, y: SKIN_DARK if x in (1, 14, 3, 12) else SKIN, outline=OUTLINE)
    f.box(3, 9, 12, 11, BANDAGE, OUTLINE)  # torn bandage bra
    for x in (4, 6, 9, 11):
        f.pt(x, 11, BANDAGE_DARK)
    for x in (3, 5, 8, 10, 12):
        f.pt(x, 12, BANDAGE if x % 2 else BANDAGE_DARK)  # ragged lower edge
    for x, y in ((5, 14), (10, 13), (7, 15), (3, 18), (12, 19), (6, 21), (9, 20), (2, 12), (13, 12)):
        f.pt(x, y, (210, 40, 70))  # red war-paint dots
    for x, y in ((9, 14), (10, 15)):
        f.pt(x, y, (150, 90, 80))  # scar
    f.line(4, 15, 11, 15, LEATHER)
    f.pt(8, 15, SILVER)
    for x in range(3, 13):  # torn skirt: strips of different lengths, maroon with cream ends
        n = 2 + (x * 5) % 4
        for k in range(n):
            f.pt(x, 16 + k, (110, 30, 44) if k < n - 1 else BANDAGE)
    for sx in (0, 14):  # shreds on the forearms
        for k in range(3):
            f.pt(sx + (1 if sx == 0 else 0), 13 + k, BANDAGE if k % 2 else BANDAGE_DARK)
    for k in range(4):
        f.pt(-1 - k // 2, 16 + k, BANDAGE if k % 2 else BANDAGE_DARK)  # long strip trailing from the wrist
        f.pt(15, 16 + k, BANDAGE if k % 2 else BANDAGE_DARK)
    f.box(4, 21, 7, 23, BANDAGE_DARK, OUTLINE)  # shredded shin wraps and boots
    f.box(8, 21, 11, 23, BANDAGE_DARK, OUTLINE)
    f.line(4, 21, 7, 21, BANDAGE)
    f.line(8, 21, 11, 21, BANDAGE)
    for x, y in ((2, 11), (3, 10), (4, 10)):
        f.pt(x, y, FUR)
    f.line(1, 9, 4, 9, FUR_LIGHT)
    f.line(1, 10, 3, 10, FUR)
    f.pt(0, 10, OUTLINE)
    f.pt(1, 8, OUTLINE)
    f.line(2, 8, 4, 8, OUTLINE)
    f.pt(14, 16, SKIN)
    f.line(14, 16, 14, 17, LEATHER)
    f.line(12, 15, 16, 15, SILVER_DARK)
    f.box(14, -5, 15, 14, SILVER, OUTLINE)
    f.line(14, -4, 14, 13, WHITE)
    f.line(15, -4, 15, 13, (240, 70, 80))
    flasta_head(f, angry=True)
    for x, y in ((6, 0), (8, -1), (10, 0), (7, 0), (9, 0)):  # taller flame spikes
        f.pt(x, y, (250, 190, 70) if y < 0 else FLAME)
    return f.img


# ---------- Nikola ----------

def nikola():
    """A tall superhero figure built on the full 24x36 frame with a regular 6-wide head, so he reads
    taller and less square than the others. Broad shoulders, a V-shaped torso in a tight cherry top
    dotted white, a narrow waist, slim bare arms in silver gauntlets held away from the body, and two
    separate legs with a gap between them and a pointed boot on each. The long black coat hangs from
    the high stiff collar as a narrow cape, no wider than his shoulders, ending in plain black with
    cherry lining only at its edges. Silver chain, studded shoulders, shades, pale cropped hair, a
    small silver falcon brooch. He hovers; the shadow is drawn in the sketches."""
    f = Fig(Image.new("RGBA", (W, H)), 4, 8)
    SUIT_RED = (150, 28, 52)
    SUIT_DARK = (104, 18, 38)
    TROUSER = (54, 52, 68)
    # cape: hangs behind from the collar, shoulder width, plain black, cherry only along the edges
    cape = {(x, y) for y in range(9, 24) for x in range(2, 14)}
    f.blob(cape, lambda x, y: COAT_LIGHT if (x + y) % 9 == 0 else COAT, outline=OUTLINE)
    for y in range(11, 24):
        if y % 2:
            f.pt(2, y, CHERRY)
            f.pt(13, y, CHERRY)
    # separate legs, a gap between them, a boot on each
    for x0 in (4, 9):
        leg = {(x, y) for y in range(17, 25) for x in range(x0, x0 + 3)}
        f.blob(leg, lambda x, y: (72, 70, 88) if x == x0 else TROUSER, outline=OUTLINE)
        boot = {(x, y) for y in range(25, 28) for x in range(x0, x0 + 3)}
        f.blob(boot, COAT, outline=OUTLINE)
        f.line(x0, 27, x0 + 2, 27, SILVER)
        f.line(x0, 25, x0 + 2, 25, SILVER_DARK)  # silver boot cuff
    # V torso in the tight cherry top
    rows = {9: (2, 13), 10: (2, 13), 11: (3, 12), 12: (3, 12), 13: (4, 11), 14: (5, 10), 15: (5, 10), 16: (5, 10)}
    torso = {(x, y) for y, (a, b) in rows.items() for x in range(a, b + 1)}
    f.blob(torso, lambda x, y: WHITE if (x + 2 * y + 1) % 4 == 0 and y % 2 == 0 else SUIT_RED, outline=OUTLINE)
    for x in (4, 5, 6, 9, 10, 11):  # pecs, shaded underneath
        f.pt(x, 12, SUIT_DARK)
    for y in (14, 16):  # abs
        f.pt(7, y, SUIT_DARK)
        f.pt(8, y, SUIT_DARK)
    f.line(5, 16, 10, 16, LEATHER)
    f.pt(7, 16, SILVER)
    f.pt(8, 16, SILVER)
    # slim arms held a little away from the body, silver gauntlets, a dark gap against the torso
    for x0 in (0, 14):
        arm = {(x, y) for y in range(9, 14) for x in (x0, x0 + 1)}
        f.blob(arm, lambda x, y: SKIN_DARK if x == x0 + (1 if x0 == 0 else 0) else SKIN, outline=OUTLINE)
        g = {(x, y) for y in range(14, 19) for x in (x0, x0 + 1)}
        f.blob(g, lambda x, y: SILVER_DARK if y in (14, 18) else SILVER, outline=OUTLINE)
    f.pt(0, 8, SILVER)  # shoulder studs
    f.pt(15, 8, SILVER)
    f.pt(1, 8, SILVER)
    f.pt(14, 8, SILVER)
    # high stiff collar behind the neck, rising to the cheeks
    collar = {(x, y) for y in range(5, 10) for x in (3, 4, 11, 12)} | {(x, 9) for x in range(3, 13)}
    f.blob(collar, lambda x, y: COAT_LIGHT if x in (3, 12) else COAT, outline=OUTLINE)
    for y in range(6, 9):
        f.pt(3, y, CHERRY if y % 2 else APRON)
        f.pt(12, y, CHERRY if y % 2 else APRON)
    f.line(6, 9, 9, 9, SKIN)  # neck
    for x in (5, 6, 7, 8, 9, 10):  # silver chain
        f.pt(x, 10 + (1 if x in (7, 8) else 0), SILVER)
    f.pt(7, 12, SILVER)
    f.pt(8, 12, SILVER)
    f.pt(10, 13, SILVER)  # small falcon brooch, right of the chest
    f.pt(12, 13, SILVER)
    f.line(10, 14, 12, 14, SILVER)
    f.pt(11, 15, SILVER)
    # regular head
    for x, y in {(x, y) for y in range(2, 5) for x in range(5, 11)}:
        f.pt(x, y, HAIR_PALE if (x + y) % 4 else (176, 180, 192))
    for x, y in {(x, y) for y in range(5, 9) for x in range(5, 11)}:
        f.pt(x, y, SKIN)
    for x, y in ((4, 2), (4, 3), (11, 2), (11, 3), (5, 1), (10, 1), (6, 1), (9, 1), (7, 1), (8, 1)):
        f.pt(x, y, OUTLINE)
    f.box(5, 5, 10, 6, (34, 34, 46))  # shades
    f.line(5, 5, 10, 5, SILVER_DARK)
    f.pt(7, 6, SILVER_DARK)
    f.pt(8, 6, SILVER_DARK)
    f.line(5, 8, 10, 8, (180, 140, 114))  # stubbled jaw
    f.pt(10, 7, (170, 90, 80))  # scar on the cheek
    return f.img


# ---------- sketch helpers ----------

FW, FH = 52, 40


def fade(spr, k):
    out = spr.copy()
    out.putalpha(out.getchannel("A").point(lambda v: round(v * k)))
    return out


def air(frame, spr, x, y, h):
    """A sprite hovering h pixels above its ground point (x, y); the shadow stays on the ground."""
    over(frame, lambda d: d.ellipse((x - 5, y - 2, x + 5, y + 1), fill=(0, 0, 0, 50)))
    frame.alpha_composite(spr, (x - spr.width // 2, y - h - spr.height))


def prints(d, pts, a=235):
    for x, y in pts:
        d.rectangle((x, y, x + 1, y), fill=(250, 250, 255, a))
        d.point((x, y + 1), fill=(250, 250, 255, a // 2))


def slash(d, pts, col=(255, 255, 255, 255), width=2):
    d.line(pts, fill=col, width=width)


def plate(d, x, y, a=255):
    d.ellipse((x - 3, y - 1, x + 3, y + 1), fill=SILVER + (a,), outline=SILVER_DARK + (a,))
    d.point((x - 1, y - 1), fill=TOMATO + (a,))
    d.point((x, y - 1), fill=(96, 150, 60, a))
    d.point((x + 1, y - 1), fill=(236, 200, 90, a))


def plus(d, x, y, a=255):
    d.line((x - 1, y, x + 1, y), fill=(90, 235, 120, a))
    d.line((x, y - 1, x, y + 1), fill=(90, 235, 120, a))


def hpbar(d, x, y, frac, w=14):
    d.rectangle((x, y, x + w, y + 2), fill=(30, 20, 30, 255))
    d.rectangle((x + 1, y + 1, x + 1 + round((w - 2) * frac), y + 1), fill=(230, 60, 60, 255))
    d.point((x + w // 3, y - 1), fill=(255, 255, 255, 255))  # one third mark


def mk(seed):
    return ground(FW, FH, seed)


def pa():
    p = party()
    return p["mc"], p["davor"]


# ---------- power sketches ----------

def sk_cena(spr):
    mc, davor = pa()
    f1 = mk(11)
    place(f1, davor, 44, 35)
    place(f1, mc, 34, 36)
    place(f1, fade(spr, 0.10), 14, 35)
    over(f1, lambda d: (prints(d, [(2, 34), (5, 32), (8, 34), (11, 32)]),
                        d.line((14, 18, 14, 18), fill=(255, 255, 255, 40))))
    f2 = mk(12)
    place(f2, davor, 46, 35)
    place(f2, flash(mc, 0.5), 38, 36)
    place(f2, flash(spr, 0.55), 26, 36)
    over(f2, lambda d: (slash(d, [(30, 20), (36, 26), (42, 33)], CYAN + (255,), 2),
                        slash(d, [(31, 20), (37, 26), (43, 33)], (255, 255, 255, 255), 1),
                        prints(d, [(10, 34), (14, 32), (18, 34), (22, 32)], 150)))
    f3 = mk(13)
    place(f3, davor, 44, 35)
    place(f3, mc, 34, 36)
    place(f3, flash(spr, 0.25), 16, 36)
    over(f3, lambda d: (slash(d, [(24, 20), (18, 26), (10, 32)], (255, 255, 255, 255), 2),
                        stars(d, 16, 14), hpbar(d, 9, 9, 0.35)))
    return [(f1, "He walks up unseen. Only his footprints show, and the glow of the blade at his hip."),
            (f2, "He flickers into view for one frame as he strikes. The phase blade ignores armor."),
            (f3, "Once he is hit he stays visible and has little health left.")]


def sk_pjeskers(spr):
    mc, davor = pa()
    f1 = mk(21)
    place(f1, spr, 11, 35)
    place(f1, davor, 44, 35)
    place(f1, mc, 34, 36)
    over(f1, lambda d: ([d.point((x, int(24 - 0.05 * (x - 30) ** 2 + 6)), fill=(255, 255, 255, 160)) for x in range(18, 34, 3)],
                        plate(d, 28, 11)))
    f2 = mk(22)
    place(f2, spr, 11, 35)
    place(f2, davor, 44, 35)
    place(f2, mc, 34, 36)
    over(f2, lambda d: (plate(d, 24, 14), plate(d, 31, 11), plate(d, 38, 14),
                        plus(d, 34, 20), plus(d, 44, 20)))
    f3 = mk(23)
    place(f3, spr, 22, 35)
    place(f3, flash(mc, 0.25), 36, 36)
    place(f3, davor, 46, 35)
    over(f3, lambda d: (slash(d, [(31, 22), (34, 16), (38, 16)], (230, 230, 240, 255), 1),
                        stars(d, 36, 22), stars(d, 38, 20),
                        d.line((4, 14, 14, 20), fill=(50, 34, 26, 255), width=1),
                        d.point((14, 20), fill=(240, 240, 240, 255)),
                        d.line((13, 24, 6, 30), fill=(255, 100, 100, 255), width=1)))
    return [(f1, "He lobs a plate of food to an ally; his Glitching can copy a dish mid-air."),
            (f2, "One dish splits into several plates, and each heals whoever it lands on (green crosses)."),
            (f3, "His frying pan makes you dizzy (stars) and bats arrows straight back at the archer.")]


def sk_flasta(a, b):
    mc, davor = pa()
    f1 = mk(31)
    place(f1, a, 14, 36)
    place(f1, davor, 46, 35)
    place(f1, flash(mc, 0.5), 36, 36)
    over(f1, lambda d: (slash(d, [(24, 12), (30, 20), (34, 30)], (255, 255, 255, 255), 2),
                        slash(d, [(28, 12), (34, 20), (38, 30)], (255, 180, 150, 160), 2),
                        hpbar(d, 7, 6, 0.6)))
    f2 = mk(32)
    place(f2, davor, 46, 35)
    place(f2, mc, 36, 36)
    place(f2, flash(b, 0.3), 16, 36)
    rng = random.Random(5)

    def strips(d):
        for _ in range(16):
            x, y = 16 + rng.randint(-11, 11), 22 + rng.randint(-13, 10)
            d.line((x, y, x + rng.randint(-2, 2), y + rng.randint(2, 4)), fill=BANDAGE + (255,))
        hpbar(d, 9, 5, 0.3)
        d.rectangle((8, 8, 22, 8), fill=(255, 240, 120, 120))
    over(f2, strips)
    f3 = mk(33)
    place(f3, b, 12, 36)
    place(f3, davor, 46, 35)
    place(f3, flash(mc, 0.55), 36, 36)
    over(f3, lambda d: (slash(d, [(21, 8), (28, 18), (33, 30)], (255, 255, 255, 255), 2),
                        slash(d, [(24, 8), (31, 18), (36, 30)], (255, 90, 100, 200), 2),
                        slash(d, [(27, 8), (34, 18), (39, 30)], (255, 90, 100, 120), 2),
                        hpbar(d, 5, 3, 0.25)))
    return [(f1, "Form one: the lower her health bar, the faster and harder she hits. Her Glitching copies each blow (the pink echo)."),
            (f2, "Below one third of her health she tears off the bandages (the white tick on the bar)."),
            (f3, "Form two: bare, painted, eyes lit. Faster still, and each blow is copied twice.")]


def sk_nikola(spr):
    mc, davor = pa()
    f1 = mk(41)
    place(f1, mc, 20, 36)
    place(f1, davor, 28, 35)
    for i, x in enumerate((2, 8, 14)):
        air(f1, fade(spr, 0.18 + 0.12 * i), x, 36, 4)
    air(f1, spr, 40, 36, 4)
    over(f1, lambda d: ([d.line((x, 21 + i * 2, x + 10, 21 + i * 2), fill=(255, 255, 255, 110)) for i, x in enumerate((6, 10))],
                        [d.point((x, 32), fill=(255, 255, 255, 150)) for x in range(25, 38, 4)],
                        ))
    f2 = mk(42)
    place(f2, davor, 46, 35)
    air(f2, spr, 14, 36, 4)
    air(f2, flash(mc, 0.2), 30, 36, 10)
    over(f2, lambda d: ([d.line((x, y, x + 8, y), fill=(255, 255, 255, 140)) for x, y in ((34, 14), (37, 19), (35, 24))],
                        stars(d, 44, 24), d.line((22, 18, 26, 18), fill=(255, 255, 255, 220))))
    f3 = mk(43)
    place(f3, mc, 14, 36)
    place(f3, davor, 22, 35)
    air(f3, fade(spr, 0.55), 36, 36, 4)
    over(f3, lambda d: (d.line((4, 14, 46, 14), fill=(50, 34, 26, 255), width=1),
                        d.point((46, 14), fill=(240, 240, 240, 255)),
                        slash(d, [(32, 8), (38, 14), (42, 20)], CYAN + (255,), 1),
                        stars(d, 30, 8)))
    return [(f1, "He flies in fast and leaves afterimages. His charge overshoots the party and he has to turn around."),
            (f2, "He grabs one of them and throws him; the thrown person flies off the other way."),
            (f3, "Hit in the air he phases (see-through) and the arrow and blade pass through him.")]


# ---------- sheet ----------

BG = (40, 34, 58, 255)
PANEL = (52, 46, 72)
COL = 520
SCALE = 4
FS = 3
ROWH = 400

CHARS = [
    ("CENA  (level 13)  stealth fighter", [cena], sk_cena,
     ["Teal hoodie covered in white dots, a hood with a floppy point and a lilac bobble, a lilac dotted "
      "mask, one lilac leg and one teal leg, mismatched sneakers.",
      "Colours: teal, lilac and white.",
      "Prop: a short phase blade with a cyan glow that ignores armor.",
      "Power: he is invisible. His footprints show and he flickers into view when he strikes. Weak once hit."]),
    ("COLONEL PJESKERS  (level 13)  cook and healer", [pjeskers], sk_pjeskers,
     ["A round cook in an olive colonel's jacket with silver epaulettes, a white apron with tomato-red dots "
      "a tall white toque, a huge grey moustache.",
      "Colours: olive, white, tomato red and silver.",
      "Props: an iron frying pan and a plate of food.",
      "Power: throws food to heal allies, and his glitch splits one dish into several plates. The pan "
      "makes you dizzy and knocks arrows back. He gets angry when you hit his food or allies. He cannot heal himself."]),
    ("FLASTA  (level 14)  berserker, two forms", [flasta_a, flasta_b], sk_flasta,
     ["Form one: a mummy-style woman in fitted cream bandages dotted red, narrow waist, flame hair between "
      "the wraps, loose ends trailing, a fur skirt and shoulder piece. "
      "Form two: wraps torn off, bare skin with red war paint, a ragged bandage bra, a skirt of torn strips, "
      "glowing eyes, bared teeth.",
      "Colours: bandage cream, fur brown, flame orange, maroon.",
      "Prop: a broadsword, red-edged in form two.",
      "Power: the lower her health, the faster and harder she hits, and her glitch copies each blow. "
      "Below a third of her health she changes form."]),
    ("NIKOLA  (level 17)  Julius's right hand, flier", [nikola], sk_nikola,
     ["The only one in a long black coat with a high stiff collar, worn as a narrow cape no wider than his "
      "shoulders. Tall, with broad shoulders, a V-shaped torso, a narrow waist, slim arms held away from the body "
      "in silver gauntlets, and two separate legs. Tight cherry top dotted white, silver chain, shades, pale cropped "
      "hair, a small silver falcon brooch (the only emblem). Regular head.",
      "Colours: black, cherry red, silver. No navy and no gold.",
      "Props: none, just gauntlets (he throws people).",
      "Power: fast flight, grabs and throws, phases through attacks and leaves afterimages. His charges overshoot."]),
]


def group_row(sheet, d, y):
    label(d, 14, y, "THE SOKOLI  -  Julius's elite four (sokol = falcon; only Nikola wears the falcon)")
    y += 20
    items = [cena(), pjeskers(), flasta_a(), flasta_b(), nikola()]
    x = 14
    for im in items:
        big = im.resize((W * 4, H * 4), Image.NEAREST)
        d.rectangle((x, y, x + big.width, y + big.height), fill=PANEL)
        sheet.alpha_composite(big, (x, y))
        sheet.alpha_composite(im, (x + big.width + 3, y + big.height - H))
        x += big.width + 34
    return y + H * 4 + 14


def build():
    sheet = Image.new("RGBA", (14 + COL * 2, 40 + 20 + H * 4 + 14 + ROWH * 2 + 14), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 8), "THE SOKOLI - Julius's four elite fighters, all using Glitching (copy objects and motions, phase the body).",
           font=FONT, fill=CREAM)
    d.text((14, 22), "Figures at 4x with the game-size sprite beside. Sketches use the blue player and Davor as stand-ins for the party.",
           font=FONT, fill=CREAM)
    top = group_row(sheet, d, 40)
    for i, (name, makers, sk, notes) in enumerate(CHARS):
        x = 14 + (i % 2) * COL
        y = top + (i // 2) * ROWH
        label(d, x, y, name)
        y0 = y + 18
        imgs = [m() for m in makers]
        cx = x
        for im in imgs:
            big = im.resize((W * SCALE, H * SCALE), Image.NEAREST)
            d.rectangle((cx, y0, cx + big.width, y0 + big.height), fill=PANEL)
            sheet.alpha_composite(big, (cx, y0))
            sheet.alpha_composite(im, (cx + big.width + 4, y0 + big.height - H))
            cx += big.width + 4 + W + 8
        tx = max(cx + 6, x + 190)
        ty = y0
        for para in notes:
            for ln in wrap(d, para, x + COL - 14 - tx):
                d.text((tx, ty), ln, font=FONT, fill=CREAM)
                ty += 12
            ty += 5
        sy = y0 + H * SCALE + 14
        d.text((x, sy), "Power sketch:", font=FONT, fill=CREAM)
        sy += 16
        frames = sk(*imgs)
        for k, (fr, cap) in enumerate(frames):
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
