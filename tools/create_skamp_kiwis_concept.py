#!/usr/bin/python3
"""Concept sheet: the Bordeu Kiwis with their own personalities (the lineup the user approved).

Four Kiwis, each with a different look. What ties them together is the kiwi-fruit slice
badge and one small kiwi detail each: Flaps' feather coat, Snoot's beak nose ring, Burrow's
kiwi pom-pom, Scoot's feather mohawk. They use the short Kiwi body from
create_skamp_cast_concept.py on a 24x36 canvas.

Top: each Kiwi at game size and 5x with name, level, weapon and personality. Middle: each
power in 3-4 small top-down steps. Bottom: the four arguing, and the badge drawn large.

Writes art/concepts/skamp_kiwis_concept.png. Deterministic.
"""
from pathlib import Path
import math
import random

from PIL import Image, ImageDraw

import create_skamp_cast_concept as cast
from create_skamp_cast_concept import (Fig, kiwi, kiwi_badge, sneakers, chain, ground, over, place, flash,
                                       squash, stars, party, warn_circle, mound, cracks, wrap, label,
                                       OUTLINE, GOLD, GOLD_DARK, WHITE, RED, KIWI, KIWI_DARK, KIWI_LIGHT,
                                       BEAK, BEAK_DARK, WARN, DIRT, W, H)
from create_otpornik_ship_art import INK, CREAM, FONT

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/skamp_kiwis_concept.png"

MAROON = (128, 30, 62)
MAROON_DARK = (92, 20, 44)
CYAN = (90, 255, 255)
MAGENTA = (255, 76, 230)
HYPE = (150, 236, 70)
SEQUIN = (64, 188, 204)
BLOND = (242, 210, 112)
BLOND_DARK = (204, 166, 72)
ROBE = (132, 162, 204)
ROBE_DARK = (96, 122, 166)
LIME = (152, 204, 58)
LIME_DARK = (108, 156, 36)


def fluffy(f, cells, base=KIWI):
    """Fill cells as kiwi feathers: brown with lighter tufts and darker strokes."""
    def fill(x, y):
        if (x * 5 + y * 3) % 7 == 0:
            return KIWI_LIGHT
        if (x * 7 + y * 3) % 11 == 0:
            return KIWI_DARK
        return base
    f.blob(cells, fill)


# ---------- Flaps, the leader ----------

def flaps(pose="stand"):
    """The pimp. A long fluffy coat of kiwi feathers to the floor over a maroon shirt with gold
    dots, a wide maroon hat with a gold band and a big white feather, small gold shades, a gold
    tooth, gold rings, a black cane with a gold knob.
    pose: "stand", "wings" (coat spread open to fly) or "point" (cane held out to the left)."""
    f = kiwi((150, 96, 64))
    if pose == "wings":
        wing = set()
        for y in range(9, 18):
            span = 11 - abs(y - 12) // 2
            for x in range(7 - span, 9 + span):
                if y >= 16 and x % 2:
                    continue
                wing.add((x, y))
        fluffy(f, wing)
        for x in range(-3, 19, 3):  # feather edges along the wing
            f.pt(x, 17 if x % 2 else 16, KIWI_DARK)
        f.box(6, 10, 9, 17, MAROON)
    else:
        coat = set()
        for y in range(9, 21):
            half = 6 + (y - 9) // 5
            for x in range(math.ceil(7.5 - half), math.floor(7.5 + half) + 1):
                if y == 20 and x % 2:
                    continue
                if 7 <= x <= 8 and y >= 11:
                    continue
                coat.add((x, y))
        fluffy(f, coat)
        f.box(7, 11, 8, 19, MAROON)
        for y in (12, 15, 18):
            f.pt(7 if y % 2 else 8, y, GOLD)
        f.line(2, 9, 13, 9, KIWI_LIGHT)  # fur collar
        f.line(3, 10, 12, 10, KIWI_LIGHT)
    kiwi_badge(f, 3, 11)
    f.box(5, 5, 10, 5, (30, 24, 30))  # small gold shades
    f.pt(6, 5, GOLD)
    f.pt(9, 5, GOLD)
    f.line(6, 7, 9, 7, (60, 36, 26))  # thin moustache
    f.pt(8, 8, GOLD)  # gold tooth
    # the hat: crown, gold band with dots, wide brim, big white feather
    f.blob({(x, y) for y in range(-1, 3) for x in range(4, 12)}, MAROON)
    f.line(4, 2, 11, 2, GOLD)
    f.pt(6, 2, INK)
    f.pt(9, 2, INK)
    f.blob({(x, 3) for x in range(0, 16)}, MAROON_DARK)
    for i, (x, y) in enumerate(((11, 1), (12, 0), (13, -1), (13, -2), (14, -3), (14, -4), (15, -5), (15, -6))):
        f.pt(x, y, WHITE)
        f.pt(x + 1, y + 1, (220, 220, 214) if i > 1 else WHITE)
    f.pt(16, -6, WHITE)
    # cane and rings
    if pose == "point":
        f.line(-4, 12, 3, 12, (24, 20, 26))
        f.box(-5, 11, -4, 12, GOLD)
        f.pt(3, 12, GOLD)
    elif pose != "wings":
        f.line(17, 7, 17, 20, (24, 20, 26))
        f.line(18, 8, 18, 20, (120, 112, 130))  # shine on the black cane
        f.box(16, 6, 18, 7, GOLD, GOLD_DARK)
        f.box(15, 14, 16, 15, (150, 96, 64))  # hand on the cane, gold ring
        f.pt(16, 14, GOLD)
    f.box(5, 18, 7, 20, MAROON, OUTLINE)  # pointed shoes with white spats
    f.box(8, 18, 10, 20, MAROON, OUTLINE)
    f.line(5, 18, 7, 18, WHITE)
    f.line(8, 18, 10, 18, WHITE)
    return f.img


# ---------- Snoot, the singer ----------

def snoot(pose="stand"):
    """The star on tour. Long blond hair over the shoulders, a sparkly teal sequin jacket with
    gold dots and white sparkles, a beak-shaped nose ring, white flares, gold platform boots,
    a spear with a pink ribbon. pose "sing": one hand up, mouth open."""
    f = kiwi((236, 190, 150))
    f.line(0, -4, 0, 18, (122, 84, 56))  # spear
    f.d.polygon([f.at(0, -9), f.at(-1, -5), f.at(1, -5)], fill=(210, 214, 224), outline=OUTLINE)
    f.pt(1, -4, (250, 120, 190))
    f.pt(2, -3, (250, 120, 190))
    f.pt(2, -2, (250, 120, 190))
    jacket = {(x, y) for y in range(9, 17) for x in range(2, 14)}
    f.blob(jacket, SEQUIN)
    for y in range(9, 17):
        for x in range(2, 14):
            if (x + y) % 4 == 0 and y % 2 == 0:
                f.pt(x, y, GOLD)
            elif (x * 3 + y) % 7 == 0:
                f.pt(x, y, WHITE)
    f.line(7, 10, 8, 10, (236, 190, 150))  # open neck
    f.line(7, 11, 7, 16, (40, 120, 132))
    kiwi_badge(f, 10, 12)
    f.box(4, 17, 11, 17, WHITE)  # flares
    f.box(4, 18, 7, 20, GOLD, OUTLINE)  # platform boots
    f.box(8, 18, 11, 20, GOLD, OUTLINE)
    f.line(4, 20, 11, 20, GOLD_DARK)
    # long blond hair
    hair = {(x, y) for y in range(0, 5) for x in range(4, 12)}
    hair |= {(x, y) for y in range(5, 12) for x in (3, 4, 11, 12)}
    f.blob(hair, lambda x, y: BLOND_DARK if (x + y) % 5 == 0 else BLOND)
    f.line(6, 4, 9, 4, BLOND)
    f.pt(8, 6, (60, 110, 200))
    # the beak nose ring: an ivory hook through the nose, the kiwi detail
    f.pt(7, 7, BEAK)
    f.pt(8, 8, BEAK)
    f.pt(8, 9, BEAK_DARK)
    if pose == "sing":
        f.pt(7, 8, (120, 30, 40))
        f.box(12, 6, 13, 7, (236, 190, 150), OUTLINE)  # hand raised to the mouth
        f.line(12, 8, 12, 10, SEQUIN)
    return f.img


# ---------- Burrow, the grumpy one ----------

def burrow(pose="stand"):
    """Hates mornings, noise and Snoot's singing. A blue bathrobe with white dots and a tied
    belt, grey fuzzy slippers, mining goggles pushed up on his head, a green dotted nightcap
    flopping to the side with a kiwi pom-pom at the end (brown fuzz, a tiny beak), stubble and
    a frown, a heavy club over his shoulder. pose "ears": both hands over his ears."""
    f = kiwi((176, 120, 86))
    if pose != "ears":
        f.line(13, 13, 17, 3, (110, 76, 48))  # club on the shoulder
        f.blob({(x, y) for y in range(-1, 4) for x in range(15, 20)}, (86, 60, 40))
        for p in ((16, 0), (18, 2), (17, -1)):
            f.pt(*p, (190, 190, 200))
    robe = {(x, y) for y in range(9, 18) for x in range(3, 13)}
    f.blob(robe, lambda x, y: WHITE if y % 2 == 0 and (x + y // 2) % 3 == 0 else ROBE)
    f.line(7, 9, 7, 11, (176, 120, 86))  # V of the robe at the neck
    f.line(8, 9, 8, 10, (176, 120, 86))
    f.line(3, 14, 12, 14, ROBE_DARK)  # belt with a loop
    f.pt(9, 15, ROBE_DARK)
    f.pt(10, 16, ROBE_DARK)
    kiwi_badge(f, 4, 11)
    for x0 in (3, 8):  # fuzzy slippers
        f.box(x0, 18, x0 + 4, 20, (170, 170, 176), OUTLINE)
        f.pt(x0 + 1, 18, (210, 210, 214))
        f.pt(x0 + 3, 19, (210, 210, 214))
    # frown, heavy eyelids, stubble
    f.line(6, 5, 7, 6, INK)
    f.line(9, 6, 10, 5, INK)
    f.pt(8, 6, (60, 40, 30))
    for p in ((6, 8), (8, 8), (9, 7)):
        f.pt(*p, (130, 90, 64))
    f.line(7, 8, 8, 8, (90, 50, 40))
    # nightcap flopping to the left with the kiwi pom-pom, goggles pushed up
    cap = {(x, y) for y in range(0, 4) for x in range(4, 12)} | {(x, -1) for x in range(5, 10)}
    cap |= {(3, 0), (2, 1), (1, 2), (0, 3), (3, 1), (2, 2), (1, 3)}
    f.blob(cap, lambda x, y: WHITE if (x + y) % 3 == 0 else (56, 120, 76))
    f.blob({(x, y) for x in (-2, -1, 0) for y in (4, 5, 6)}, lambda x, y: KIWI_LIGHT if (x + y) % 2 else KIWI)
    f.pt(1, 5, BEAK)
    f.pt(2, 6, BEAK)
    f.line(4, 3, 11, 3, (50, 46, 50))
    f.pt(6, 3, (110, 200, 140))
    f.pt(9, 3, (110, 200, 140))
    if pose == "ears":
        for x in (2, 13):
            f.box(x, 5, x + 1, 7, (176, 120, 86), OUTLINE)
            f.line(x, 8, x, 10, ROBE)
    return f.img


# ---------- Scoot, the hype man ----------

def scoot(pose="stand", shades=True):
    """Snoot's biggest fan and manager. A lime jacket three sizes too big with black dots, the
    sleeves over his hands, huge gold-rimmed sunglasses, a silver whistle on a chain, a brown
    feather mohawk, red sneakers, two short swords at his hips.
    pose: "stand", "cheer" (both arms up) or "whistle" (the whistle in his mouth)."""
    f = kiwi((130, 84, 60))
    for x in (0, 15):  # sword hilts at the hips
        f.line(x, 13, x, 16, (200, 200, 210))
        f.line(x - 1, 13, x + 1, 13, GOLD)
    jacket = {(x, y) for y in range(9, 18) for x in range(1, 15)}
    if pose == "cheer":
        jacket |= {(x, y) for y in range(1, 9) for x in (1, 2, 13, 14)}
    f.blob(jacket, lambda x, y: INK if y % 2 == 0 and (x + y // 2) % 3 == 0 else LIME)
    f.line(7, 10, 7, 17, LIME_DARK)
    f.line(4, 16, 4, 17, LIME_DARK)
    f.line(11, 16, 11, 17, LIME_DARK)
    kiwi_badge(f, 10, 11)
    for x in range(6, 10):  # feather mohawk
        f.pt(x, 1 if x in (7, 8) else 2, KIWI)
    f.pt(7, 0, KIWI_LIGHT)
    f.pt(8, 0, KIWI_DARK)
    if shades:
        f.box(3, 5, 6, 7, (20, 20, 26), OUTLINE)  # two huge round-ish lenses
        f.box(9, 5, 12, 7, (20, 20, 26), OUTLINE)
        f.line(7, 5, 8, 5, GOLD)  # gold bridge and hinges
        f.pt(2, 5, GOLD)
        f.pt(13, 5, GOLD)
        f.pt(5, 5, WHITE)
        f.pt(10, 5, WHITE)
    if pose == "whistle":
        f.box(8, 8, 9, 8, (210, 214, 224))
        f.pt(10, 8, (210, 214, 224))
    else:
        mx, my = chain(f, 10, 5, 10, 2)
        f.box(mx, my, mx + 1, my, (210, 214, 224))
        f.pt(8 if pose != "cheer" else 7, 8, (90, 40, 40))
    sneakers(f, RED, WHITE, y=18, wide=2)
    return f.img


# ---------- effects ----------

GOLD_EGG = (240, 196, 60)


def glitch(spr, shift=2):
    """The glitch look the game uses (GlitchFx): cyan and magenta copies pulled apart and a few
    rows of the sprite slid sideways."""
    out = Image.new("RGBA", (spr.width + 2 * shift, spr.height))
    for color, dx in ((CYAN, 0), (MAGENTA, 2 * shift)):
        tint = Image.new("RGBA", spr.size, color + (0,))
        tint.putalpha(spr.getchannel("A").point(lambda a: 150 if a else 0))
        out.alpha_composite(tint, (dx, 0))
    body = spr.copy()
    for y0 in (14, 22, 29):
        band = body.crop((0, y0, spr.width, y0 + 2))
        body.paste((0, 0, 0, 0), (0, y0, spr.width, y0 + 2))
        body.alpha_composite(band, (3 if y0 % 2 else -3, y0))
    out.alpha_composite(body, (shift, 0))
    return out


def shadow(d, x, y, rx=6):
    d.ellipse((x - rx, y - 2, x + rx, y + 2), fill=(0, 0, 0, 90))


def egg(d, x, y, color=GOLD_EGG):
    d.ellipse((x - 2, y - 3, x + 2, y + 2), fill=color + (255,), outline=INK + (255,))
    d.point((x - 1, y - 2), fill=(255, 250, 210, 255))


def yolk(d, x, y, r=8):
    d.ellipse((x - r, y - r * 0.7, x + r, y + r * 0.7), fill=(244, 190, 40, 220))
    d.ellipse((x - 3, y - 2, x + 3, y + 2), fill=(250, 150, 30, 255))
    for dx, dy in ((-5, -2), (4, 3)):
        d.point((x + dx, y + dy), fill=GOLD_DARK + (255,))


def note(d, x, y, color=(255, 236, 140)):
    """A music note, 4 px tall."""
    d.point((x, y + 3), fill=color + (255,))
    d.point((x + 1, y + 3), fill=color + (255,))
    d.line((x + 1, y, x + 1, y + 2), fill=color + (255,))
    d.point((x + 2, y), fill=color + (255,))


def slash(d, x, y, facing=1):
    """A white sword arc in front of the MC."""
    d.arc((x - 9, y - 9, x + 9, y + 9), -60 if facing > 0 else 120, 60 if facing > 0 else 240,
          fill=(255, 255, 255, 230), width=2)


# ---------- Flaps' powers ----------

def glide_frames():
    k, mc = flaps(), party()["mc"]
    out = []
    fr = ground(96, 72, 11)
    place(fr, flaps("wings"), 26, 56)
    place(fr, mc, 76, 56)
    out.append((fr, "1. Flaps opens the coat like wings: \"Watch this, sugar.\""))

    fr = ground(96, 72, 11)
    over(fr, lambda d: shadow(d, 44, 56))
    fr.alpha_composite(flaps("wings"), (32, 56 - 36 - 22))
    place(fr, mc, 76, 56)
    over(fr, lambda d: slash(d, 70, 44, -1))
    out.append((fr, "2. Up in the air, only his shadow is left on the ground. Swords pass under him; arrows can hit."))

    fr = ground(96, 72, 11)
    over(fr, lambda d: [d.arc((50 - i, 52 - i // 2, 74 + i, 64 + i // 2), 0, 360, fill=(200, 180, 150, 120)) for i in (0, 4)])
    place(fr, k, 62, 60)
    place(fr, mc, 84, 44)
    out.append((fr, "3. He lands somewhere else, coat closed, in a puff of dust."))
    return out


def egg_lob_frames():
    k, mc = flaps(), party()["mc"]
    spots = [(58, 38), (76, 54), (56, 62)]
    out = []
    fr = ground(96, 72, 12)
    over(fr, lambda d: [warn_circle(d, x, y, 8, 70) for x, y in spots])
    place(fr, k, 16, 56)
    place(fr, mc, 72, 56)
    out.append((fr, "1. Red circles show where the eggs will land."))

    fr = ground(96, 72, 12)
    over(fr, lambda d: ([warn_circle(d, x, y, 8, 70) for x, y in spots],
                        [d.arc((22, y - 30, x + 8, y + 10), 200, 300, fill=(255, 255, 255, 120)) for x, y in spots],
                        [egg(d, x - 8, y - 18) for x, y in spots]))
    place(fr, k, 16, 56)
    place(fr, mc, 72, 56)
    out.append((fr, "2. Gold-painted eggs fly over in high arcs."))

    fr = ground(96, 72, 12)
    over(fr, lambda d: [yolk(d, x, y) for x, y in spots])
    place(fr, k, 16, 56)
    place(fr, mc, 74, 58)
    over(fr, lambda d: [d.point((70 + i * 2, 58 + i % 2), fill=(250, 170, 30, 255)) for i in range(4)])
    out.append((fr, "3. They burst into sticky yolk that slows anyone standing in it."))
    return out


def evade_frames():
    k, mc = flaps(), party()["mc"]
    out = []
    fr = ground(96, 72, 13)
    place(fr, k, 52, 58)
    place(fr, mc, 34, 58)
    over(fr, lambda d: d.arc((31, 35, 49, 53), -60, -20, fill=(255, 255, 255, 230), width=2))
    out.append((fr, "1. The MC swings at him."))

    fr = ground(96, 72, 13)
    g = glitch(k)
    fr.alpha_composite(g, (52 - g.width // 2, 58 - g.height))
    place(fr, mc, 34, 58)
    over(fr, lambda d: slash(d, 40, 44))
    out.append((fr, "2. Glitch Evade: he flickers cyan and magenta and the blade passes through him."))

    fr = ground(96, 72, 13)
    place(fr, k, 70, 52)
    place(fr, mc, 34, 58)
    out.append((fr, "3. He is beside you, unhurt: \"Missed me, sugar.\""))
    return out


def combo_frames():
    k, mc = flaps(), party()["mc"]
    line = [(34, 54), (46, 54), (58, 54), (70, 54), (82, 54)]
    out = []
    fr = ground(96, 72, 14)
    over(fr, lambda d: [warn_circle(d, x, y, 5, 70) for x, y in line])
    g = glitch(k, 1)
    fr.alpha_composite(g, (16 - g.width // 2, 58 - g.height))
    place(fr, mc, 82, 56)
    out.append((fr, "1. Glitch Combo: he glitches, and a line of red circles runs to the target."))

    fr = ground(96, 72, 14)
    over(fr, lambda d: ([warn_circle(d, x, y, 5, 70) for x, y in line[2:]],
                        [yolk(d, x, y, 5) for x, y in line[:2]], egg(d, 58, 42)))
    place(fr, k, 16, 58)
    place(fr, mc, 82, 56)
    out.append((fr, "2. The eggs fall one after another, in order, from his end of the line."))

    fr = ground(96, 72, 14)
    over(fr, lambda d: ([warn_circle(d, x, y, 5, 70) for x, y in line[4:]],
                        [yolk(d, x, y, 5) for x, y in line[:4]], egg(d, 82, 40)))
    place(fr, k, 16, 58)
    place(fr, mc, 82, 56)
    out.append((fr, "3. Each egg lands closer. Step off the line before the last one."))

    fr = ground(96, 72, 14)
    over(fr, lambda d: [yolk(d, x, y, 5) for x, y in line])
    place(fr, k, 16, 58)
    place(fr, flash(mc), 82, 56)
    over(fr, lambda d: stars(d, 82, 32))
    out.append((fr, "4. The last one hits; the whole line is sticky yolk."))
    return out


# ---------- Snoot ----------

def peck_frames():
    mc = party()["mc"]
    ox, oy = 20, 46
    cone = [(ox + 6, oy - 2), (ox + 46, oy - 18), (ox + 46, oy + 14)]
    out = []

    def notes(d, n=3):
        for i in range(n):
            note(d, ox - 8 + i * 6, oy - 34 - (i % 2) * 4)

    def dots(d, n):
        rng = random.Random(9)
        for _ in range(n):
            t, s = rng.random(), rng.uniform(-1, 1)
            x = ox + 10 + t * 34
            d.ellipse((x - 1, oy - 2 + s * t * 13 - 1, x + 1, oy - 2 + s * t * 13 + 1), fill=WARN + (230,))

    fr = ground(96, 72, 15)
    over(fr, lambda d: (d.polygon(cone, fill=WARN + (80,), outline=WARN + (200,)), notes(d)))
    place(fr, snoot("sing"), ox, oy + 6)
    place(fr, mc, 58, oy + 8)
    out.append((fr, "1. Snoot starts singing; a red cone shows in front of him."))

    fr = ground(96, 72, 15)
    over(fr, lambda d: (d.polygon(cone, fill=WARN + (80,), outline=WARN + (200,)), dots(d, 8), notes(d)))
    place(fr, snoot("sing"), ox, oy + 6)
    place(fr, mc, 58, oy + 8)
    out.append((fr, "2. Dots fill the cone on the beat, one per note, where the pecks will land."))

    fr = ground(96, 72, 15)
    over(fr, lambda d: (d.polygon(cone, fill=WARN + (40,)), notes(d, 2),
                        [d.line((ox + 12 + i * 4, oy - 4 + (i % 3 - 1) * 5, ox + 18 + i * 4, oy - 4 + (i % 3 - 1) * 6),
                                fill=(255, 255, 255, 230)) for i in range(8)]))
    place(fr, snoot(), ox + 4, oy + 6)
    place(fr, flash(mc), 58, oy + 8)
    over(fr, lambda d: stars(d, 58, oy - 16))
    out.append((fr, "3. Eight spear and beak strikes, on the beat."))

    fr = ground(96, 72, 15)
    over(fr, lambda d: (d.polygon(cone, fill=WARN + (40,)), notes(d)))
    place(fr, snoot("sing"), ox, oy + 6)
    place(fr, mc, 64, oy + 26)
    out.append((fr, "4. Outside the cone you are safe. He keeps singing anyway."))
    return out


# ---------- Burrow ----------

def dirty(spr):
    """Burrow covered in dirt after he bursts up."""
    out = spr.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            if px[x, y][3] and (x * 7 + y * 5) % 4 == 0:
                px[x, y] = DIRT + (255,)
    return out


def dig_frames():
    k, mc = burrow(), party()["mc"]
    out = []
    fr = ground(96, 72, 16)
    over(fr, lambda d: (d.ellipse((10, 50, 22, 56), fill=(60, 44, 30, 255)),
                        [d.point((8 + i * 3, 46 - (i % 3)), fill=DIRT + (255,)) for i in range(6)]))
    place(fr, squash(k, 0.6), 16, 54)
    place(fr, mc, 76, 52)
    out.append((fr, "1. \"Too loud.\" Burrow dives into the ground."))

    fr = ground(96, 72, 16)
    over(fr, lambda d: (d.ellipse((10, 50, 22, 56), fill=(60, 44, 30, 255)),
                        [d.point((22 + i * 4, 53 - i // 3), fill=DIRT + (255,)) for i in range(8)],
                        mound(d, 54, 51)))
    place(fr, mc, 76, 52)
    out.append((fr, "2. A dirt mound moves toward the target."))

    fr = ground(96, 72, 16)
    over(fr, lambda d: (cracks(d, 76, 51, 12), mound(d, 74, 52)))
    place(fr, mc, 76, 52)
    out.append((fr, "3. Red cracks open under the target. Step out."))

    fr = ground(96, 72, 16)

    def burst(d):
        for i in range(12):
            t = i * math.pi / 6
            d.rectangle((round(74 + 13 * math.cos(t)), round(51 + 9 * math.sin(t)),
                         round(75 + 13 * math.cos(t)), round(52 + 9 * math.sin(t))), fill=DIRT + (255,))
    over(fr, burst)
    place(fr, dirty(k), 70, 54)
    place(fr, flash(mc), 88, 40)
    over(fr, lambda d: stars(d, 88, 16))
    out.append((fr, "4. He bursts up club first, covered in dirt; anyone on the cracks is hit."))
    return out


# ---------- Scoot ----------

def hype_frames():
    p = party()
    sx, sy, r = 40, 46, 26
    out = []

    def ring(d, a=200):
        d.ellipse((sx - r, sy - r * 0.8, sx + r, sy + r * 0.8), fill=HYPE + (40,), outline=HYPE + (a,), width=2)

    def speed(d, x, y):
        for i in range(3):
            d.line((x - 12, y - 18 + i * 5, x - 7, y - 18 + i * 5), fill=(255, 255, 255, 200))

    fr = ground(96, 72, 17)
    over(fr, lambda d: (ring(d), note(d, sx + 6, sy - 32, (240, 240, 250))))
    place(fr, flaps(), 22, 50)
    place(fr, scoot("whistle"), sx, sy + 4)
    place(fr, snoot(), 58, 56)
    place(fr, p["mc"], 86, 54)
    out.append((fr, "1. Scoot whistles; a green ring shows round him."))

    fr = ground(96, 72, 17)
    over(fr, ring)
    place(fr, flaps(), 26, 50)
    place(fr, scoot("whistle"), sx, sy + 4)
    place(fr, snoot(), 60, 56)
    place(fr, p["mc"], 86, 54)
    over(fr, lambda d: (speed(d, 26, 50), speed(d, 60, 56)))
    out.append((fr, "2. Kiwis inside the ring move faster (speed lines). \"Let's GO, boss!\""))

    fr = ground(96, 72, 17)
    over(fr, lambda d: (d.ellipse((sx - r, sy - r * 0.8, sx + r, sy + r * 0.8), outline=HYPE + (90,), width=1),
                        d.rectangle((sx + 8, sy + 8, sx + 13, sy + 9), fill=(20, 20, 26, 255), outline=GOLD + (255,))))
    place(fr, flash(scoot(shades=False)), sx, sy + 4)
    place(fr, p["mc"], sx + 14, sy + 4)
    place(fr, flaps(), 22, 50)
    over(fr, lambda d: stars(d, sx, sy - 22))
    out.append((fr, "3. Hit him: his sunglasses fall off and the ring breaks."))

    fr = ground(96, 72, 17)
    over(fr, lambda d: d.rectangle((sx + 8, sy + 8, sx + 13, sy + 9), fill=(20, 20, 26, 255), outline=GOLD + (255,)))
    place(fr, scoot(shades=False), sx - 4, sy + 4)
    place(fr, flaps(), 22, 50)
    place(fr, p["mc"], sx + 16, sy + 4)
    out.append((fr, "4. No ring until he gets them back on. Everyone is back to normal speed."))
    return out


# ---------- group shot and badge ----------

def group_scene():
    """The four arguing: Snoot sings, Burrow covers his ears, Scoot cheers, Flaps points his
    cane at Snoot. Returns the scene and the head positions for the speech bubbles."""
    fr = ground(132, 60, 21)
    cast_pos = [(scoot("cheer"), 20, 54), (burrow("ears"), 46, 54), (snoot("sing"), 76, 54), (flaps("point"), 110, 54)]
    for spr, x, y in cast_pos:
        place(fr, spr, x, y)
    over(fr, lambda d: [note(d, 82 + i * 6, 12 + (i % 2) * 5) for i in range(3)])
    return fr


def badge_large():
    """The kiwi-fruit slice badge at 16x16: brown skin, green flesh, a cream core and a ring of
    black seeds, the hacker dots."""
    img = Image.new("RGBA", (16, 16))
    d = ImageDraw.Draw(img)
    d.ellipse((0, 0, 15, 15), fill=(118, 86, 50, 255), outline=INK + (255,))
    d.ellipse((1, 1, 14, 14), fill=(110, 170, 60, 255))
    d.ellipse((3, 3, 12, 12), fill=(150, 206, 84, 255))
    d.ellipse((6, 6, 9, 9), fill=(236, 240, 200, 255))
    for i in range(10):
        t = i * math.pi / 5
        d.point((round(7.5 + 3.6 * math.cos(t)), round(7.5 + 3.6 * math.sin(t))), fill=INK + (255,))
    for i in range(12):
        t = i * math.pi / 6 + 0.2
        d.point((round(7.5 + 6.4 * math.cos(t)), round(7.5 + 6.4 * math.sin(t))), fill=(180, 220, 120, 255))
    return img


# ---------- the sheet ----------

BG = (40, 34, 58, 255)
PANEL = (52, 46, 72)

KIWIS = [
    (flaps, "FLAPS (leader)  level 13", "Weapon: cane (a club)",
     "The pimp. A smooth talker who calls everyone \"sugar\". Long fluffy coat of kiwi feathers, wide hat "
     "with a big feather, gold rings, a cane with a gold knob."),
    (snoot, "SNOOT  level 11", "Weapon: spear",
     "The singer. Thinks he is a star on tour. Long blond hair, sparkly jacket with dots, a beak-shaped "
     "nose ring."),
    (burrow, "BURROW  level 11", "Weapon: heavy club",
     "The grumpy one. Hates mornings, noise and Snoot's singing. Bathrobe, slippers, mining goggles "
     "pushed up, a nightcap with a kiwi pom-pom."),
    (scoot, "SCOOT  level 10", "Weapon: two short swords",
     "The hype man. Snoot's biggest fan and manager. Huge sunglasses, a whistle on a chain, sneakers, "
     "a jacket far too big for him."),
]

STRIPS = [
    ("FLAPS - GLIDE", glide_frames),
    ("FLAPS - EGG LOB", egg_lob_frames),
    ("FLAPS - GLITCH EVADE", evade_frames),
    ("FLAPS - GLITCH COMBO", combo_frames),
    ("SNOOT - PECK FLURRY", peck_frames),
    ("BURROW - DIGS UNDER", dig_frames),
    ("SCOOT - HYPE RING", hype_frames),
]


def bubble(d, x, y, text):
    """A speech bubble with its tail pointing down at (x, y)."""
    w = int(d.textlength(text, font=FONT)) + 10
    x0, y0 = x - w // 2, y - 24
    d.rounded_rectangle((x0, y0, x0 + w, y0 + 16), 4, fill=(250, 246, 232), outline=INK)
    d.polygon([(x - 3, y0 + 16), (x + 3, y0 + 16), (x, y)], fill=(250, 246, 232), outline=INK)
    d.line((x - 2, y0 + 16, x + 2, y0 + 16), fill=(250, 246, 232))
    d.text((x0 + 5, y0 + 2), text, font=FONT, fill=INK)


def build():
    scale, fscale, cell = 5, 3, 340
    width = 14 + 4 * (96 * fscale + 12) + 4 + 2 * 96 + 6 + 14
    sheet = Image.new("RGBA", (width, 4000), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 10), "THE BORDEU KIWIS - four hackers, each with his own look. The kiwi-fruit badge and one small kiwi "
           "detail each make them a gang (Flaps: feather coat; Snoot: beak nose ring; Burrow: kiwi pom-pom; "
           "Scoot: feather mohawk).", font=FONT, fill=CREAM)
    d.text((14, 24), "Levels for comparison: Purple Parrots 9-11, Donat 12. Figures at 5x with game size beside; "
           "power steps top-down at 3x. Red on the ground = where a power will hit.", font=FONT, fill=CREAM)

    # top row: the four
    y = 48
    for i, (draw, name, weapon, note_text) in enumerate(KIWIS):
        x = 14 + i * cell
        img = draw()
        big = img.resize((W * scale, H * scale), Image.NEAREST)
        label(d, x, y, name)
        d.rectangle((x, y + 18, x + big.width, y + 18 + big.height), fill=PANEL)
        sheet.alpha_composite(big, (x, y + 18))
        sheet.alpha_composite(img, (x + big.width + 8, y + 18 + big.height - H))
        tx = x + big.width + 8
        d.text((tx, y + 22), weapon, font=FONT, fill=YELLOW_TEXT)
        for j, ln in enumerate(wrap(d, note_text, cell - big.width - 22)):
            d.text((tx, y + 40 + j * 12), ln, font=FONT, fill=CREAM)
    y += 18 + H * scale + 24

    # the powers
    for name, make in STRIPS:
        frames = make()
        label(d, 14, y, name)
        fw, fh = frames[0][0].size
        bottom = y + 18
        for i, (fr, cap) in enumerate(frames):
            fx = 14 + i * (fw * fscale + 12)
            sheet.alpha_composite(fr.resize((fw * fscale, fh * fscale), Image.NEAREST), (fx, y + 18))
            d.rectangle((fx - 1, y + 17, fx + fw * fscale, y + 18 + fh * fscale), outline=INK)
            lines = wrap(d, cap, fw * fscale)
            for j, ln in enumerate(lines):
                d.text((fx, y + 22 + fh * fscale + j * 12), ln, font=FONT, fill=CREAM)
            bottom = max(bottom, y + 26 + fh * fscale + len(lines) * 12)
        # game-size copies to the right
        gx = 14 + 4 * (fw * fscale + 12) + 4
        for i, (fr, _) in enumerate(frames):
            sheet.alpha_composite(fr, (gx + (i % 2) * (fw + 6), y + 18 + (i // 2) * (fh + 6)))
        y = bottom + 16

    # bottom: the group arguing, and the badge
    label(d, 14, y, "THE GANG ARGUING")
    scene = group_scene()
    gs = 4
    big = scene.resize((scene.width * gs, scene.height * gs), Image.NEAREST)
    top = y + 48
    sheet.alpha_composite(big, (14, top))
    d.rectangle((13, top - 1, 14 + big.width, top + big.height), outline=INK)
    for x, head, text in ((20, 28, "Encore!!"), (46, 28, "It's MORNING."), (110, 22, "Sugar. Please.")):
        bubble(d, 14 + x * gs, top + head * gs - 6, text)
    d.text((14, top + big.height + 6), "Snoot sings, Burrow covers his ears, Scoot cheers, Flaps points his cane "
           "at Snoot. Game size:", font=FONT, fill=CREAM)
    sheet.alpha_composite(scene, (14 + big.width - scene.width, top + big.height + 22))

    bx = 14 + big.width + 60
    label(d, bx, y, "THE GANG MARK: KIWI-FRUIT SLICE")
    badge = badge_large()
    sheet.alpha_composite(badge.resize((128, 128), Image.NEAREST), (bx, top))
    small = Image.new("RGBA", (W, H))
    kiwi_badge(Fig(small, 0, 0), 0, 0)
    sheet.alpha_composite(small.crop((0, 0, 3, 3)).resize((48, 48), Image.NEAREST), (bx + 150, top + 40))
    for j, ln in enumerate(wrap(d, "Left: the badge at 8x for patches, flags and the ship. Right: the 3x3 version "
                                   "worn on every Kiwi, at 16x. The seeds are the hacker dots.", 300)):
        d.text((bx, top + 140 + j * 12), ln, font=FONT, fill=CREAM)
    y = max(top + big.height + 22 + scene.height, top + 190) + 14
    return sheet.crop((0, 0, width, y))


YELLOW_TEXT = (246, 200, 64)


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    build().convert("RGB").save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
