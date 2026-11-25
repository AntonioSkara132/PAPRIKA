#!/usr/bin/python3
"""Concept sheet: the Republic arrives on Rock 77 (the Sokoli sell children to Gregorio).

In the middle of the meeting the Sokoli say "Wait a minute, another buyer is running late" and a
Republic ship lands. Out come a NEW Kizaru (a woman, leader of a team of Republic Admins, in one of the three
Elite Armors) and four Admins: Dvornik, Zvonko, Mladen and one NEW Admin. The scene ends in a
three-way standoff with no fight.

The sheet shows, at 5x, with every sprite drawn at game size (24x36):
  1. the new Kizaru, a woman with a spear, three variants and a panel showing her power (her Elite Armor is gold plate like Dvornik's, but she is a
     different man: other helmet or hat, other cape, other weapon, jewellery or tattoo);
  2. the new Admin, three variants, in the uniform of Zvonko and Mladen;
  3. Dvornik after the duel, without his Elite Armor, two variants, next to his two existing sprites;
  4. the whole Republic team in a row (first variant of each new figure as a stand-in), with
     Zvonko and Mladen loaded from their game PNGs;
  5. the standoff on Rock 77: the exterior from create_rock77_concept.py with the Republic ship
     landed on open ground south of the meeting ground, and the three groups in a triangle.

Writes art/concepts/rock77_republic_concept.png. Deterministic (no randomness added here; the
rock exterior uses its own seeded random). Run with /usr/bin/python3 from the project root.
"""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))

from PIL import Image, ImageDraw, ImageFont  # noqa: E402

import create_rock77_concept as rock  # noqa: E402
from create_skamp_cast_concept import body, OUTLINE, WHITE, NAVY, GOLD, GOLD_DARK  # noqa: E402
from create_dvornik_concept import (plate, behind, gloves, greaves, cuirass, pauldrons, clear,  # noqa: E402
                                    dvornik_face, neat_hair, SKIN, HAIR, NAVY_DARK, NAVY_LIGHT,
                                    GOLD_LIGHT, GOLD_HI, WOOD, WOOD_DARK, IRON, IRON_DARK, SCROLL)
from create_otpornik_ship_art import INK  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/rock77_republic_concept.png"
FONT = ImageFont.load_default()
TITLE_FONT = ImageFont.load_default(size=18)

BG = (40, 34, 58)
PANEL = (58, 50, 72)
CREAM = (238, 228, 204)
STEEL = (206, 212, 224)
RED_C = (190, 60, 56)


# ---------- the new Kizaru (a woman, spear fighter) ----------

ICE = (150, 206, 236)
LIP = (150, 60, 66)


def cold_face(f, skin, brow, sneer_side=1):
    """A hard face: brows slanted down to the nose, ice-blue half-lidded eyes, and a mouth that
    is pulled up on one side into a sneer."""
    for x, y in ((5, 4), (6, 5), (10, 4), (9, 5)):
        f.pt(x, y, brow)
    f.pt(6, 6, ICE)
    f.pt(9, 6, ICE)
    f.pt(7, 6, skin)
    f.pt(8, 6, skin)
    f.line(6, 8, 8, 8, LIP)
    f.pt(9 if sneer_side > 0 else 5, 7, LIP)


def long_hair(f, color, length=13, dark=None):
    cells = {(x, y) for x in (3, 12) for y in range(3, length)}
    behind(f, cells, lambda x, y: dark if dark and y % 3 == 0 else color)
    behind(f, {(2, y) for y in range(4, length)} | {(13, y) for y in range(4, length)}, OUTLINE)


def spear(f, x0, y0, x1, y1, shaft=WOOD):
    """A spear from butt (x0, y0) to tip (x1, y1): wooden shaft, a gold leaf-shaped head."""
    f.line(x0, y0, x1, y1, shaft)
    dx, dy = x1 - x0, y1 - y0
    n = max(abs(dx), abs(dy)) or 1
    ux, uy = dx / n, dy / n
    for k, c in ((0, GOLD_LIGHT), (1, GOLD), (2, GOLD_HI)):
        f.pt(round(x1 + ux * k), round(y1 + uy * k), c)
    f.pt(round(x1 - ux * 2 - uy), round(y1 - uy * 2 + ux), GOLD_DARK)
    f.pt(round(x1 - ux * 2 + uy), round(y1 - uy * 2 - ux), GOLD_DARK)


def kizaru_a():
    """Variant A, the Winged Helm: gold helmet with two white-and-gold wings, long black hair
    behind it, pale skin, a hard sneer. Chin up, left hand on her hip, a long gold-headed spear
    held upright in her right hand. Short navy cape."""
    skin, black = (232, 198, 172), (36, 30, 40)
    f = body(skin=skin, hair=black, shirt=GOLD, trousers=NAVY)
    cape = {(x, y) for x in range(2, 14) for y in range(9, 19)} - {(2, 9), (13, 9)}
    behind(f, cape, lambda x, y: GOLD if y == 18 else (NAVY_DARK if x in (2, 13) else NAVY))
    long_hair(f, black, 14)
    cold_face(f, skin, black)
    helm = {(x, y) for x in range(5, 11) for y in (0, 1, 2, 3)} | {(4, 2), (4, 3), (4, 4), (11, 2), (11, 3), (11, 4)}
    helm -= {(5, 0), (10, 0)}
    plate(f, helm, glints={(6, 1), (5, 2)})
    f.line(6, 4, 9, 4, black)
    for (x, y) in ((3, 1), (2, 0), (1, -1), (0, -2)):
        f.pt(x, y, WHITE)
        f.pt(x, y + 1, GOLD_DARK)
    for (x, y) in ((12, 1), (13, 0), (14, -1), (15, -2)):
        f.pt(x, y, WHITE)
        f.pt(x, y + 1, GOLD_DARK)
    pauldrons(f)
    cuirass(f, glints={(6, 10), (6, 11), (9, 13), (8, 14)})
    for y in (12, 13, 14):
        plate(f, {(11, y), (12, y)}, outline=None)
    plate(f, {(3, 12), (4, 12), (2, 13), (3, 13)}, outline=None)     # left elbow out, hand on hip
    f.pt(4, 15, WHITE)
    f.pt(5, 16, WHITE)
    f.pt(11, 15, WHITE)
    f.pt(12, 15, WHITE)
    f.box(4, 17, 11, 18, GOLD)
    f.line(4, 18, 11, 18, GOLD_DARK)
    f.pt(5, 17, GOLD_HI)
    greaves(f)
    spear(f, 13, 22, 13, -8)
    f.line(14, -4, 17, -4, NAVY)
    f.line(14, -3, 16, -3, NAVY_LIGHT)
    return f.img


def kizaru_b():
    """Variant B, the Duellist Captain: navy tricorn with a gold edge and a white plume, long
    dark-red hair, a scar through the left brow, gold hoop earrings, a gold chain and medal,
    broad pauldrons and a very long navy cape lined in white. The spear lies on her right
    shoulder, tip forward, and she looks along it with a half smile."""
    skin, red = (214, 166, 134), (122, 36, 34)
    f = body(skin=skin, hair=red, shirt=GOLD, trousers=NAVY)
    cape = {(x, y) for x in range(0, 16) for y in range(9, 23)} - {(0, 9), (15, 9)}
    behind(f, cape, lambda x, y: WHITE if x in (0, 15) else (NAVY_DARK if y > 18 else NAVY))
    behind(f, {(x, 23) for x in range(0, 16)}, OUTLINE)
    long_hair(f, red, 12, dark=(90, 24, 26))
    cold_face(f, skin, red, sneer_side=-1)
    f.pt(5, 6, RED_C)                      # the scar through the brow
    f.pt(5, 5, RED_C)
    f.pt(4, 7, GOLD)                       # earrings
    f.pt(4, 8, GOLD_HI)
    f.pt(11, 7, GOLD)
    f.pt(11, 8, GOLD_HI)
    f.box(1, 1, 14, 2, NAVY, OUTLINE)
    f.line(1, 2, 14, 2, GOLD)
    f.box(5, -2, 10, 0, NAVY, OUTLINE)
    f.line(5, 0, 10, 0, GOLD_DARK)
    f.line(10, -2, 13, -5, WHITE)
    f.line(11, -2, 14, -4, WHITE)
    f.pt(14, -5, (210, 208, 200))
    pauldrons(f, wide=2)
    cuirass(f, glints={(6, 10), (6, 11), (9, 13), (8, 14)})
    for i, x in enumerate(range(4, 12)):
        f.pt(x, 9 + (1 if 5 <= x <= 10 else 0), GOLD_HI if i % 2 else GOLD_LIGHT)
    f.pt(7, 11, WHITE)
    f.pt(8, 11, GOLD_HI)
    for y in (12, 13, 14):
        plate(f, {(3, y), (4, y)}, outline=None)
        plate(f, {(11, y), (12, y)}, outline=None)
    gloves(f)
    f.box(4, 17, 11, 18, GOLD)
    f.line(4, 18, 11, 18, GOLD_DARK)
    f.pt(5, 17, GOLD_HI)
    greaves(f)
    spear(f, 1, 20, 13, -4)                # spear on the right shoulder, slanting up to the right
    f.pt(12, 14, WHITE)
    return f.img


def kizaru_c():
    """Variant C, the Tattooed Ponytail: a tall white ponytail, a gold circlet with three points,
    navy tattoos (a stripe down the right cheek, a band on the bare right arm), big gold
    earrings, armour on the left side only with a short navy cape edged in white fur. She holds
    the spear level at her waist, tip at you, and looks down her nose."""
    skin, white = (176, 120, 88), (232, 232, 240)
    f = body(skin=skin, hair=white, shirt=GOLD, trousers=NAVY)
    cold_face(f, skin, (90, 60, 50))
    f.line(10, 5, 10, 8, NAVY)             # cheek tattoo
    f.pt(9, 8, NAVY)
    f.pt(4, 7, GOLD)
    f.pt(4, 8, GOLD_HI)
    f.pt(11, 7, GOLD)
    f.pt(11, 8, GOLD_HI)
    f.line(5, 2, 10, 2, GOLD)              # circlet
    for x in (5, 7, 9):
        f.pt(x, 1, GOLD_LIGHT)
    f.pt(7, 0, GOLD_HI)
    f.pt(8, 2, WHITE)
    f.blob({(11, 0), (12, 0), (12, -1), (13, -1), (13, 0), (13, 1), (13, 2), (13, 3), (13, 4), (13, 5), (12, 6)},
           lambda x, y: white if y % 2 else (200, 200, 214))   # ponytail, up and out then down
    cape = {(x, y) for x in range(0, 5) for y in range(9, 19)}
    f.blob(cape, lambda x, y: WHITE if y in (9, 10) else (NAVY_LIGHT if x == 1 else NAVY))
    plate(f, {(x, y) for x in range(1, 6) for y in (9, 10, 11, 12)} - {(1, 9)}, glints={(2, 10), (3, 9)})
    cuirass(f, glints={(6, 10), (6, 11), (9, 13), (8, 14)})
    plate(f, {(3, 14), (4, 14)}, outline=None)
    f.line(11, 12, 12, 12, GOLD)
    f.pt(12, 14, NAVY)
    f.pt(11, 14, NAVY)
    f.pt(11, 13, NAVY)
    f.pt(3, 15, WHITE)
    f.pt(4, 15, WHITE)
    f.pt(12, 15, skin)
    f.box(4, 17, 11, 18, GOLD)
    f.line(4, 18, 11, 18, GOLD_DARK)
    f.pt(5, 17, GOLD_HI)
    f.line(8, 17, 8, 18, GOLD_DARK)
    greaves(f)
    spear(f, 0, 16, 16, 15)                # level at the waist, tip to the right
    return f.img


def power_panel():
    """Her power at game scale (220x56): spears grow out of the ground and appear in the air
    around the target and all point at it. No blood, nobody is hit."""
    w, h = 220, 56
    img = Image.new("RGBA", (w, h), (48, 42, 60, 255))
    d = ImageDraw.Draw(img)
    for x in range(0, w, 6):
        for y in range(46, h, 5):
            d.point((x + (y // 5) % 2 * 3, y), fill=(66, 58, 76))
    d.rectangle((0, 47, w, h), fill=(86, 76, 86))
    f = type(body())(img, 0, 0)
    f.d = d

    def at(x, y):
        return x, y

    foot = (170, 46)
    tx, ty = 170, 28                          # the point they aim at: the target's chest
    # spears out of the ground, tilted towards the target
    for bx, tipx, tipy in ((146, 156, 24), (156, 162, 20), (186, 178, 24), (196, 182, 18), (166, 168, 14)):
        spear(f, bx + (bx - tipx) // 2, 58, tipx, tipy)
        for dxs in (-2, -1, 1, 2):
            d.point((bx + dxs * 2, 46 + abs(dxs) % 2), fill=(150, 130, 112))     # dust at the base
    # spears out of the air, each with a small gold spark where it appears
    for sx, sy in ((120, 8), (140, 2), (200, 4), (214, 14), (126, 26)):
        ex, ey = tx - (tx - sx) * 0.38, ty - (ty - sy) * 0.38
        spear(f, sx, sy, round(ex), round(ey))
        for ox, oy in ((-2, 0), (2, 0), (0, -2), (0, 2)):
            d.point((sx + ox, sy + oy), fill=GOLD_HI)
        d.point((sx, sy), fill=WHITE)
    target = rock.sprite("player_blue.png")
    img.alpha_composite(target, (foot[0] - target.width // 2, foot[1] - target.height + 1))
    k = rock.crop(kizaru_a())
    img.alpha_composite(k, (30, 47 - k.height))
    # her free hand points at the target: a dotted gold line from her to him
    for x in range(52, 160, 6):
        d.point((x, 22 + (x - 52) // 40), fill=GOLD_LIGHT)
    return img


# ---------- the new Admin ----------

def admin_a():
    """Variant A, the Clerk-Officer: a flat navy officer's cap with a gold band and badge, a gold
    monocle on a chain, a thin moustache, a navy coat with gold buttons and epaulettes, a scroll
    tube under his arm and a pocket-watch chain."""
    skin, hair = (214, 170, 136), (40, 30, 28)
    f = body(skin=skin, hair=hair, shirt=NAVY, trousers=NAVY_DARK)
    clear(f, {(x, y) for x in (3, 4) for y in range(10, 17)} | {(11, 12), (12, 12), (11, 13), (12, 13)})
    f.pt(6, 5, hair)
    f.pt(9, 5, hair)
    f.pt(6, 6, INK)
    f.pt(9, 6, INK)
    f.box(8, 5, 10, 7, None, GOLD)        # monocle ring over the right eye
    f.pt(9, 6, INK)
    f.line(10, 7, 11, 10, GOLD_DARK)      # its chain
    f.line(6, 7, 9, 7, hair)              # moustache
    f.pt(7, 8, (150, 80, 70))
    f.box(4, 1, 11, 3, NAVY, OUTLINE)     # flat cap
    f.line(4, 3, 11, 3, GOLD)
    f.box(3, 3, 12, 3, GOLD_DARK)         # visor
    f.pt(7, 2, GOLD_HI)                   # badge
    f.pt(8, 2, GOLD)
    coat = {(x, y) for x in range(3, 13) for y in range(9, 20)}
    f.blob(coat, lambda x, y: NAVY_LIGHT if x in (3, 4) and y < 17 else NAVY)
    f.line(7, 10, 7, 19, GOLD)
    for y in (11, 13, 15, 17):
        f.pt(6, y, GOLD)
        f.pt(9, y, GOLD)
    f.line(3, 9, 5, 9, GOLD)              # epaulettes
    f.line(10, 9, 12, 9, GOLD)
    f.line(3, 19, 12, 19, GOLD_DARK)
    f.line(4, 15, 11, 15, NAVY_DARK)
    for x, y in ((10, 11), (11, 12), (11, 13), (10, 14)):      # watch chain
        f.pt(x, y, GOLD_HI)
    f.pt(10, 15, GOLD)
    f.box(12, 13, 14, 19, SCROLL, OUTLINE)  # scroll tube under his arm
    f.line(12, 14, 14, 14, GOLD_DARK)
    f.line(12, 18, 14, 18, GOLD_DARK)
    f.pt(12, 12, skin)
    f.pt(3, 16, skin)
    f.box(4, 20, 7, 22, NAVY_DARK, OUTLINE)
    f.box(8, 20, 11, 22, NAVY_DARK, OUTLINE)
    f.line(4, 22, 7, 22, GOLD_DARK)
    f.line(8, 22, 11, 22, GOLD_DARK)
    return f.img


def admin_b():
    """Variant B, the Hooded Quartermaster: a navy hood with a gold edge, round gold-rimmed
    goggles pushed up on the hood, a wide navy coat with a white sash, a gold bead necklace with a
    big key, gold bangles, and a staff with a hanging gold lantern."""
    skin, hair = (190, 140, 100), (120, 98, 76)
    f = body(skin=skin, hair=hair, shirt=NAVY, trousers=NAVY_DARK)
    clear(f, {(x, y) for x in (3, 4, 11, 12) for y in range(10, 17)})
    hood = {(x, y) for x in range(3, 13) for y in range(0, 5)} - {(3, 0), (12, 0), (4, 0), (11, 0)}
    hood |= {(x, y) for x in range(3, 5) for y in range(5, 9)} | {(x, y) for x in range(11, 13) for y in range(5, 9)}
    hood -= {(x, y) for x in range(5, 11) for y in range(4, 9)}
    f.blob(hood, lambda x, y: GOLD if (y == 4 and 5 <= x <= 10) or x in (4, 11) and y > 4 and False else NAVY)
    f.line(5, 4, 10, 4, GOLD)
    f.line(4, 5, 4, 8, GOLD_DARK)
    f.line(11, 5, 11, 8, GOLD_DARK)
    f.box(5, 1, 6, 2, (176, 220, 240), GOLD)        # goggles on the hood
    f.box(9, 1, 10, 2, (176, 220, 240), GOLD)
    f.line(7, 1, 8, 1, GOLD)
    f.pt(6, 6, INK)
    f.pt(9, 6, INK)
    f.pt(6, 5, hair)
    f.pt(9, 5, hair)
    f.pt(5, 7, skin)
    f.line(6, 8, 9, 8, (160, 112, 84))              # stubble
    f.pt(7, 7, (170, 100, 90))
    coat = {(x, y) for x in range(2, 14) for y in range(9, 22)} - {(2, 9), (13, 9)}
    f.blob(coat, lambda x, y: NAVY_LIGHT if x in (2, 3) and y < 18 else NAVY)
    f.line(2, 21, 13, 21, GOLD)
    f.line(7, 10, 7, 20, NAVY_DARK)
    for i in range(7):                              # white sash, shoulder to hip
        f.pt(10 - i, 10 + i, WHITE)
        f.pt(9 - i, 10 + i, (200, 200, 210))
    for x in range(5, 11):                          # bead necklace
        f.pt(x, 10 if x in (5, 10) else 11, GOLD if x % 2 else GOLD_LIGHT)
    f.pt(7, 12, GOLD_HI)                            # key
    f.pt(7, 13, GOLD)
    f.pt(8, 13, GOLD)
    f.line(4, 15, 11, 15, GOLD_DARK)
    f.line(2, 13, 3, 13, GOLD)                      # bangles at the cuffs
    f.line(12, 13, 13, 13, GOLD)
    f.pt(2, 14, skin)
    f.pt(13, 14, skin)
    f.line(15, -3, 15, 20, WOOD)                    # staff with a lantern
    f.pt(15, -4, GOLD)
    f.box(14, -2, 16, 1, GOLD, OUTLINE)
    f.pt(15, 0, (255, 240, 170))
    f.pt(14, 14, skin)
    f.box(4, 22, 7, 23, NAVY_DARK, OUTLINE)
    f.box(8, 22, 11, 23, NAVY_DARK, OUTLINE)
    return f.img


def admin_c():
    """Variant C, the Young Duellist: a tall navy shako with a gold plate and a short white
    plume, a long red-brown braid down her back, two gold hoop earrings, a short navy jacket with a
    gold aiguillette, one white glove, a thin rapier at the hip."""
    skin, hair = (232, 188, 156), (150, 64, 40)
    f = body(skin=skin, hair=hair, shirt=NAVY, trousers=NAVY_DARK)
    clear(f, {(x, y) for x in (3, 4, 11, 12) for y in range(10, 17)})
    f.pt(6, 5, hair)
    f.pt(9, 5, hair)
    f.pt(6, 6, INK)
    f.pt(9, 6, INK)
    f.pt(6, 7, (240, 150, 130))                     # cheeks
    f.pt(9, 7, (240, 150, 130))
    f.line(7, 8, 8, 8, (190, 90, 84))
    f.pt(4, 7, GOLD)                                # hoop earrings
    f.pt(4, 8, GOLD_HI)
    f.pt(11, 7, GOLD)
    f.pt(11, 8, GOLD_HI)
    f.box(5, -3, 10, 1, NAVY, OUTLINE)              # shako
    f.line(5, 1, 10, 1, GOLD)
    f.box(7, -2, 8, -1, GOLD, GOLD_DARK)            # plate
    f.pt(7, -2, GOLD_HI)
    f.line(8, -4, 8, -6, WHITE)                     # plume
    f.pt(9, -6, WHITE)
    f.pt(9, -5, (210, 208, 200))
    braid = {(x, y) for x in (12,) for y in range(3, 16)}      # braid on her left side
    behind(f, braid, lambda x, y: hair if y % 3 else (110, 44, 30))
    behind(f, {(13, y) for y in range(3, 16)}, OUTLINE)
    f.pt(12, 16, GOLD)                                # braid tie
    jacket = {(x, y) for x in range(4, 12) for y in range(9, 17)}
    f.blob(jacket, lambda x, y: NAVY_LIGHT if x == 4 else NAVY)
    for y in (10, 12, 14):
        f.pt(6, y, GOLD)
        f.pt(9, y, GOLD)
    f.line(7, 10, 7, 16, GOLD_DARK)
    for i, x in enumerate(range(4, 9)):               # aiguillette loops
        f.pt(x, 11 + i % 2, GOLD_HI if i % 2 else GOLD)
    f.line(4, 9, 5, 9, GOLD)
    f.line(10, 9, 11, 9, GOLD)
    f.line(4, 16, 11, 16, GOLD)
    f.box(5, 17, 10, 20, NAVY_DARK)                   # short skirt-coat
    f.line(5, 20, 10, 20, GOLD_DARK)
    for x in (3, 12):                                 # sleeves
        for y in range(10, 15):
            f.pt(x, y, NAVY_LIGHT if x == 3 else NAVY)
    f.pt(3, 15, WHITE)                                # white glove, left hand only
    f.pt(3, 16, WHITE)
    f.pt(12, 15, skin)
    f.line(3, 14, 3, 14, GOLD)
    f.line(2, 17, 0, 23, STEEL)                       # rapier at the hip, tip down
    f.pt(3, 17, GOLD)
    f.pt(2, 17, GOLD_HI)
    f.box(4, 21, 7, 23, NAVY_DARK, OUTLINE)
    f.box(8, 21, 11, 23, NAVY_DARK, OUTLINE)
    f.line(4, 23, 7, 23, GOLD_DARK)
    f.line(8, 23, 11, 23, GOLD_DARK)
    return f.img


# ---------- Dvornik without his armour ----------

def uniform(f, torn=False):
    """The plain Admin coat on Dvornik: a navy long coat with a gold collar, gold front line and
    gold hem, as on Zvonko and Mladen."""
    coat = {(x, y) for x in range(4, 12) for y in range(9, 21)} | {(x, y) for x in (3, 12) for y in range(10, 16)}
    f.blob(coat, lambda x, y: NAVY_LIGHT if x in (3, 4) and y < 18 else NAVY)
    f.line(5, 9, 10, 9, GOLD_DARK)
    f.line(7, 10, 7, 20, GOLD)
    f.line(4, 20, 11, 20, GOLD)
    f.line(4, 15, 11, 15, NAVY_DARK)
    f.pt(7, 15, GOLD_HI)


def dvornik_plain():
    """Variant 1, the plain uniform: his neat hair and face, a navy Admin coat with gold trim,
    white gloves. On the left chest are a lighter patch and three loose gold threads where his
    rank badge was cut off."""
    f = body(skin=SKIN, hair=HAIR, shirt=NAVY, trousers=NAVY_DARK)
    clear(f, {(x, y) for x in (3, 4, 11, 12) for y in range(10, 17)})
    neat_hair(f)
    dvornik_face(f)
    uniform(f)
    f.box(9, 11, 10, 12, NAVY_LIGHT)                  # the pale patch where the badge sat
    f.pt(9, 13, GOLD_DARK)                            # loose threads
    f.pt(10, 13, GOLD_DARK)
    f.pt(9, 14, GOLD)
    gloves(f)
    f.box(4, 21, 7, 23, NAVY_DARK, OUTLINE)
    f.box(8, 21, 11, 23, NAVY_DARK, OUTLINE)
    f.line(4, 23, 7, 23, GOLD_DARK)
    f.line(8, 23, 11, 23, GOLD_DARK)
    return f.img


def dvornik_beaten():
    """Variant 2, the beaten Admin: the same coat, but a white bandage across his forehead with
    a spot of blood, the right arm in a navy sling with a gold edge, a torn sleeve and a scuff of
    dust on the coat, one glove lost. The parting is still perfect."""
    f = body(skin=SKIN, hair=HAIR, shirt=NAVY, trousers=NAVY_DARK)
    clear(f, {(x, y) for x in (3, 4, 11, 12) for y in range(10, 17)})
    neat_hair(f)
    dvornik_face(f)
    f.line(5, 3, 10, 3, WHITE)                        # bandage
    f.pt(9, 3, (200, 200, 208))
    f.pt(10, 3, RED_C)
    uniform(f)
    sling = {(x, y) for x in range(5, 11) for y in range(11, 15)}   # sling across the chest
    f.blob(sling, lambda x, y: GOLD if y == 11 else NAVY_LIGHT)
    f.line(5, 10, 10, 10, GOLD_DARK)
    f.pt(11, 12, (234, 190, 156))
    f.pt(12, 12, WHITE)
    f.pt(3, 15, WHITE)
    f.pt(4, 15, WHITE)
    f.pt(3, 12, (60, 70, 110))                         # torn sleeve
    f.pt(3, 13, SKIN)
    f.pt(4, 18, (110, 96, 90))                         # dust
    f.pt(9, 19, (110, 96, 90))
    f.pt(5, 19, (110, 96, 90))
    f.box(4, 21, 7, 23, NAVY_DARK, OUTLINE)
    f.box(8, 21, 11, 23, NAVY_DARK, OUTLINE)
    f.line(4, 23, 7, 23, GOLD_DARK)
    f.line(8, 23, 11, 23, GOLD_DARK)
    return f.img


# ---------- sheet pieces ----------

def load(path):
    return Image.open(ROOT / path).convert("RGBA")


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
    d.rectangle((x, y, x + int(d.textlength(text, font=FONT)) + 8, y + 13), fill=rock.GOLD, outline=INK)
    d.text((x + 4, y + 1), text, font=FONT, fill=INK)


def figure_cell(sheet, d, x, y, spr, name, note, cell_w, scale=5):
    """The sprite at 5x on a panel, a 1x copy, a gold name label and a wrapped caption."""
    big = spr.resize((spr.width * scale, spr.height * scale), Image.NEAREST)
    label(d, x, y, name)
    d.rectangle((x, y + 18, x + big.width, y + 18 + big.height), fill=PANEL)
    sheet.alpha_composite(big, (x, y + 18))
    d.rectangle((x + big.width + 10, y + 22, x + big.width + 10 + spr.width + 1, y + 22 + spr.height + 1), fill=PANEL)
    sheet.alpha_composite(spr, (x + big.width + 11, y + 23))
    d.text((x + big.width + 14 + spr.width, y + 22), "game size", font=FONT, fill=(170, 164, 190))
    ty = y + 70
    for line in wrap(d, note, cell_w - big.width - 20):
        d.text((x + big.width + 10, ty), line, font=FONT, fill=CREAM)
        ty += 13


def cast_cell(sheet, d, x, y, spr, name, note, scale=5):
    big = spr.resize((spr.width * scale, spr.height * scale), Image.NEAREST)
    d.rectangle((x, y, x + big.width, y + big.height), fill=PANEL)
    sheet.alpha_composite(big, (x, y))
    label(d, x, y + big.height + 4, name)
    ty = y + big.height + 22
    for line in wrap(d, note, 190):
        d.text((x, ty), line, font=FONT, fill=CREAM)
        ty += 13


# ---------- the standoff ----------

SOKOLI_AT = [(520, 424), (502, 452), (546, 456)]        # Flasta, Pjeskers, Cena
GREG_AT = (758, 388)
KUD_AT = [(798, 366), (824, 384), (850, 366), (876, 384)]
CREW_AT = [(806, 448), (832, 460), (858, 448), (884, 460)]
REP_SHIP_AT = (590, 700)                                 # centre x, feet y
KIZARU_AT = (650, 514)
ADMIN_AT = [(584, 534), (618, 548), (682, 548), (716, 534)]   # Dvornik, Zvonko, Mladen, new Admin


def republic_ship():
    ship = load("assets/art/smokva/kizaru_ship_side.png")
    ship = ship.crop(ship.getbbox())
    w = 190
    return ship.resize((w, ship.height * w // ship.width), Image.LANCZOS)


def standoff_figures(kizaru, admin, dvornik):
    """Same shape as rock.characters(): (feet y, sprite, left x, top y)."""
    out = []

    def put(spr, x, feet, flip=False):
        s = spr.transpose(Image.FLIP_LEFT_RIGHT) if flip else spr
        out.append((feet, s, int(x - s.width / 2), int(feet - s.height + 1)))

    lastans = [rock.sprite("player_blue.png"), rock.sprite("smokva/donat.png"),
               rock.sprite("skamp/opto.png"), rock.sprite("iskra/npcs/veki.png")]
    gre = rock.armed(rock.gregorio, rock.a_gregorio)
    kud = [rock.armed(rock.lika, rock.a_lika), rock.armed(rock.highlander, rock.a_highlander),
           rock.armed(rock.kokoshnik, rock.a_kokoshnik), rock.armed(rock.sukmana, rock.a_sukmana)]
    fla, pje, cen = rock.crop(rock.flasta_a()), rock.crop(rock.pjeskers()), rock.crop(rock.cena())
    put(fla, *SOKOLI_AT[0], flip=False)
    put(pje, *SOKOLI_AT[1])
    put(rock.fade(cen, .45), *SOKOLI_AT[2])
    put(gre, *GREG_AT, flip=True)
    for s, (x, y) in zip(kud, KUD_AT):
        put(s, x, y, flip=True)
    for s, (x, y) in zip(lastans, CREW_AT):
        put(s, x, y, flip=True)
    k = rock.crop(kizaru)
    put(k, *KIZARU_AT)
    zv, ml = rock.crop(load("assets/art/kizaru/zvonko.png")), rock.crop(load("assets/art/kizaru/mladen.png"))
    for s, (x, y) in zip([rock.crop(dvornik), zv, ml, rock.crop(admin)], ADMIN_AT):
        put(s, x, y)
    ship = republic_ship()
    out.append((REP_SHIP_AT[1], ship, REP_SHIP_AT[0] - ship.width // 2, REP_SHIP_AT[1] - ship.height))
    return out


def standoff(kizaru, admin, dvornik):
    base, paths, trench = rock.ground()
    deco, glows = rock.decor(base)
    original = rock.characters
    rock.characters = lambda scene: standoff_figures(kizaru, admin, dvornik)
    try:
        img = rock.compose("arrive", base, deco, glows)
    finally:
        rock.characters = original
    d = ImageDraw.Draw(img)
    sign = rock.sign
    # the triangle the three groups make, drawn as thin dashed lines
    tri = [(560, 440), (760, 410), (650, 520)]
    for a, b in ((tri[0], tri[1]), (tri[1], tri[2]), (tri[2], tri[0])):
        rock.dashed(d, [a, b], (240, 236, 226), dash=5, gap=6, width=1)
    # the Admins' walk from the ramp of the Republic ship
    rock.dashed(d, [(620, 672), (630, 610), (650, 566)], (130, 210, 255), dash=6, gap=5, width=2)
    for text, x, y in (("SOKOLI SHIP (pad)", 200, 250), ("LASTA (pad)", 262, 790),
                       ("BREECIAN SHIP (pad)", 1058, 168), ("OLD MINE SCRAP", 440, 812),
                       ("ROCK 77", 1180, 40)):
        sign(img, x, y, text, bg=rock.GOLD, fg=INK)
    sign(img, 590, 626, "REPUBLIC SHIP: landed on open ground, no pad left", bg=(70, 82, 132), fg=(255, 226, 120))
    sign(img, 520, 380, "SOKOLI: Flasta, Pjeskers, Cena", bg=INK, fg=(190, 230, 255))
    sign(img, 830, 336, "GREGORIO + KUD", bg=INK, fg=(255, 200, 200))
    sign(img, 846, 476, "THE LASTANS (the player's crew)", bg=INK, fg=rock.WHITEC)
    sign(img, 650, 566, "NEW KIZARU + 4 ADMINS", bg=INK, fg=(255, 226, 120))
    return img


def main():
    kizaru = [kizaru_a(), kizaru_b(), kizaru_c()]
    admin = [admin_a(), admin_b(), admin_c()]
    dv = [dvornik_plain(), dvornik_beaten()]

    sheet_w = rock.W
    sheet = Image.new("RGBA", (sheet_w, 3000), BG + (255,))
    d = ImageDraw.Draw(sheet)
    d.text((14, 10), "ROCK 77: THE REPUBLIC ARRIVES (the third buyer)", font=TITLE_FONT, fill=CREAM)
    y = 44

    label(d, 14, y, "1. THE NEW KIZARU: a woman, evil and rude, main weapon a spear. Pick one of three (Elite Armor; every sprite is 24x36)")
    y += 22
    notes = [
        ("A: THE WINGED HELM",
         "Gold helmet with white-and-gold wings, long black hair, pale face, ice-blue half-shut eyes, a sneer. Chin up, "
         "one hand on her hip, a gold-headed spear held upright. Short navy cape."),
        ("B: THE DUELLIST CAPTAIN",
         "Navy tricorn with a white plume, long dark-red hair, a scar through one brow, gold hoop earrings, gold chain and "
         "medal. Huge pauldrons, very long navy cape lined in white. The spear rests on her shoulder; she smirks along it."),
        ("C: THE TATTOOED PONYTAIL",
         "Tall white ponytail, gold circlet, navy tattoos (cheek stripe, band on the bare right arm), gold earrings. Armour on "
         "the left side only, short cape with a white fur edge. Spear held level at her waist, tip at you."),
    ]
    for i, (spr, (name, note)) in enumerate(zip(kizaru, notes)):
        figure_cell(sheet, d, 14 + i * 420, y, spr, name, note, 410)
    y += 18 + 180 + 24

    label(d, 14, y, "HER POWER: she makes spears appear from anywhere and controls them, even from the ground under the target")
    y += 22
    pw = power_panel()
    d.rectangle((14, y, 14 + pw.width * 4, y + pw.height * 4), fill=PANEL)
    sheet.alpha_composite(pw.resize((pw.width * 4, pw.height * 4), Image.NEAREST), (14, y))
    ty = y + 8
    for line in wrap(d, "Spears come up out of the ground around the target and appear out of thin air (gold sparks show where "
                        "each one starts). All of them swing round to point at it, held by her will; she only has to point. "
                        "Nobody is hit and there is no blood: the threat is the point. In the standoff she uses it to keep "
                        "Gregorio and the Sokoli in place.", 250):
        d.text((14 + pw.width * 4 + 14, ty), line, font=FONT, fill=CREAM)
        ty += 13
    y += pw.height * 4 + 22

    label(d, 14, y, "2. THE NEW ADMIN: pick one of three (navy and gold, like Zvonko and Mladen)")
    y += 22
    notes = [
        ("A: THE CLERK-OFFICER",
         "Flat navy officer's cap with a gold band, a gold monocle on a chain, thin moustache. Navy coat with gold "
         "buttons and epaulettes, a pocket-watch chain, a scroll tube under his arm."),
        ("B: THE HOODED QUARTERMASTER",
         "Navy hood with a gold edge and goggles pushed up. Wide coat, a white sash, a gold bead necklace with a "
         "key, gold bangles. A staff with a hanging gold lantern."),
        ("C: THE YOUNG DUELLIST",
         "Tall navy shako with a gold plate and a short white plume, a long red-brown braid, gold hoop earrings. "
         "Short jacket with a gold aiguillette, one white glove, a thin rapier at the hip."),
    ]
    for i, (spr, (name, note)) in enumerate(zip(admin, notes)):
        figure_cell(sheet, d, 14 + i * 420, y, spr, name, note, 410)
    y += 18 + 180 + 24

    label(d, 14, y, "3. DVORNIK WITHOUT HIS ELITE ARMOR (lost in the duel with the player): same face and hair")
    y += 22
    ref = [(load("assets/art/dvornik/dvornik.png"), "BEFORE: dvornik.png", "The Elite Armor, as in the duel."),
           (load("assets/art/dvornik/dvornik_under.png"), "END OF DUEL: dvornik_under.png",
            "Underclothes after the armor was taken. Existing game sprite.")]
    news = [(dv[0], "1: PLAIN UNIFORM",
             "Navy Admin coat with gold collar, front line and hem, like Zvonko and Mladen. A paler patch and loose "
             "gold threads on the left chest where his rank badge was cut off."),
            (dv[1], "2: THE BEATEN ADMIN",
             "Same coat. White bandage across the forehead with a spot of blood, right arm in a navy sling with a "
             "gold edge, a torn sleeve, dust on the coat, one glove lost. The parting is still perfect.")]
    for i, (spr, name, note) in enumerate(ref + news):
        figure_cell(sheet, d, 14 + i * 316, y, spr, name, note, 306)
    y += 18 + 180 + 24

    label(d, 14, y, "4. THE REPUBLIC TEAM (stand-ins: Kizaru A (she), Admin A, Dvornik 1; Zvonko and Mladen are the game PNGs)")
    y += 22
    zv, ml = load("assets/art/kizaru/zvonko.png"), load("assets/art/kizaru/mladen.png")
    team = [(kizaru[0], "NEW KIZARU", "Leader, a woman. Elite Armor."),
            (dv[0], "DVORNIK", "Ex-Kizaru, no armor."),
            (zv, "ZVONKO", "The showman (existing)."),
            (ml, "MLADEN", "The rule-follower (existing)."),
            (admin[0], "NEW ADMIN", "Unknown to the player.")]
    for i, (spr, name, note) in enumerate(team):
        cast_cell(sheet, d, 14 + i * 250, y, spr, name, note)
    y += 180 + 70

    label(d, 14, y, "5. THE STANDOFF ON ROCK 77 (no fight: three groups face each other on the meeting ground)")
    y += 22
    sheet.alpha_composite(standoff(kizaru[0], admin[0], dv[0]), (0, y))
    y += rock.H + 8
    legend = [
        "West of the meeting ground: the Sokoli (Flasta, Pjeskers, Cena) who called the sale. North-east: Gregorio with his four KUD guards; the player's crew stands "
        "beside them.",
        "South: the new Kizaru (a woman) in front; behind her, left to right, Dvornik, Zvonko, Mladen and the new Admin. Their ship landed on open ground south of the meeting ground, by the mine scrap, "
        "because the three landing pads are taken",
        "(Lasta south-west, Sokoli ship west, Breecian ship north-east). Thin white dashed triangle: the three sides of the standoff. Blue dashed line: the Admins' walk from the "
        "Republic ship's ramp. Figures here use the first variant of each new character.",
    ]
    for line in legend:
        d.text((14, y), line, font=FONT, fill=CREAM)
        y += 14
    y += 14

    sheet = sheet.crop((0, 0, sheet_w, y))
    sheet.convert("RGB").save(OUT)
    print(OUT.relative_to(ROOT), sheet.size)


if __name__ == "__main__":
    main()
