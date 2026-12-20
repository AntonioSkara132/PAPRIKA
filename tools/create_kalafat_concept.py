#!/usr/bin/python3
"""Concept sheets for Kalafat, Breecia's main shipyard and the home port of the flagship.

Kalafat is held by Bojko, a rebel commander, and a group of adult hackers from a hacker school.
Black mourning banners hang on the buildings, fresh posters of the dead President Gregorio are
pasted on walls, and the sentries wear black armbands. The look is Breecian: red stone, black
obsidian, red and white banners.

Wars in this world are fought in space, so the fleet of Kalafat is a fleet of spaceships. They
stand on the ground, on landing legs over pads and cradles. The sea beside the town is a civil harbour only.

Layout, by part of the map:
- north-west: landing pads (the Lasta, parked escorts) and the control tower;
- west: the arsenal, and the fleet berths: a paved field where 1 cruiser, 2 battleships and 2 escorts stand
  on landing legs, with fuel lines, gantry towers and crews (the other 2 of the 4 escorts are on the landing pads);
- centre: the square (emerald paving) with the Admiralty on its north side, Bojko's headquarters;
- south-centre: the crane yard with its gantry cranes on rails;
- south-east: three dry building berths on land, with spaceship hulls under construction;
- north-east: the great dock, a pit with the flagship standing in its cradle, and hangar doors on its east end;
- the sea (east and south): the civil harbour, with cargo boats, fishing boats and a ferry.
Main route (green arrow): landing, the square, the crane yard, the building berths, then north to the
dock rim and down the ladder to the cradle floor.
Special routes (red): the back stair lane to the Admiralty, and the service drain tunnel from the
crane yard to the cradle floor.

Writes art/concepts/kalafat_concept.png (the town at 1x with labels) and
art/concepts/kalafat_concept_levels.png (ground plan, the Admiralty cut through, the floors,
the cradle floor, the drain tunnel, a street at 2x and the numbered connections).
Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import math
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

from create_otpornik_concept import INK, canvas, sign, shadow, load_sprite, blob, wobble
from create_bavarin_concept import lasta
from create_skamp_concept import marker, dashed, shade, person
from create_phoenix_concept import (REDS, OBSIDIAN, OBS_MID, OBS_SHEEN, OBS_LIGHT, WHITE, WHITE_D, FLAG, FLAG_D,
                                    GLOW, GLASS, DOOR, WOOD, WOOD_LIGHT, WOOD_DARK, STEEL, STEEL_DARK, RUST,
                                    LAVA, LAVA_HOT, ASH, ASH_DARK, ASH_LIGHT, PAVE, PAVE_DARK, PAVE_EDGE, FLOOR,
                                    GOLD, ROUTE, CREAM, FH, M, red_wall, obsidian_wall, folk_band, window,
                                    arched_door, banner, balcony, onion, obsidian_roof, house, house_height,
                                    ROOF_H, citizen, worker, flagpole, stall, obsidian_block, cart)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/kalafat_concept.png"
LEVELS_OUT = ROOT / "art/concepts/kalafat_concept_levels.png"
FONT = ImageFont.load_default()

W, H = 1500, 896
BG = (40, 34, 58)

# ---------- palette (Breecian: red stone, black obsidian, red and white) ----------
SEA = (58, 84, 96)
SEA_DARK = (46, 70, 84)
SHALLOW = (92, 122, 126)
FOAM = (206, 214, 210)
QUAY = (164, 146, 142)
QUAY_DARK = (128, 108, 108)
QUAY_LINE = (144, 124, 124)
TOWN_FLOOR = (122, 90, 86)
STREET = (168, 122, 106)
STREET_EDGE = (96, 64, 60)
STREET_DOT = (134, 94, 82)
YARD = (92, 70, 70)
BASIN = (66, 56, 64)
BASIN_DARK = (46, 40, 50)
PAD = (96, 76, 80)
PAD_EDGE = (62, 48, 54)
HAZARD = (226, 184, 70)
SHIP_BR, SHIP_BR_D, SHIP_BR_L = (150, 62, 48), (104, 40, 34), (186, 90, 66)
SHIP_DK, SHIP_DK2 = (34, 28, 38), (28, 23, 48)
SHIP_GR, SHIP_GR_D = (110, 108, 120), (70, 68, 78)
SHIP_OR, SHIP_OR_L, SHIP_RIV = (226, 120, 50), (250, 170, 80), (196, 180, 170)
EMERALD = (60, 150, 112)
MOURN = (18, 16, 22)
PAPER = (232, 224, 204)
TAR = (40, 34, 38)
ROPE = (196, 160, 104)
ROPE_DARK = (150, 116, 70)
SAIL = (226, 214, 188)
HEMP = (176, 146, 92)
PLATES = [(112, 116, 128), (140, 144, 156), (180, 96, 58), (166, 58, 48), (204, 198, 186), (92, 78, 92), (130, 88, 62), (176, 96, 58), (166, 58, 48)]
GREEN = (60, 220, 90)
HACKER_RING = (255, 70, 150)


# ---------- small drawing helpers ----------

def black_banner(d, x, y, n=16, w=6):
    """A black mourning banner with a white hem."""
    d.rectangle((x, y, x + w - 1, y + n), fill=MOURN, outline=(80, 76, 90))
    d.line((x + 1, y + 2, x + w - 2, y + 2), fill=WHITE_D)
    d.polygon([(x, y + n), (x + w - 1, y + n), (x + w // 2, y + n + 3)], fill=MOURN)


def poster(d, x, y):
    """A fresh poster of the dead President: grey hair over a black coat, a black ribbon across."""
    d.rectangle((x, y, x + 6, y + 9), fill=PAPER, outline=INK)
    d.rectangle((x + 2, y + 1, x + 4, y + 2), fill=(150, 146, 140))
    d.rectangle((x + 2, y + 3, x + 4, y + 4), fill=(196, 150, 120))
    d.rectangle((x + 1, y + 5, x + 5, y + 8), fill=INK)
    d.line((x + 1, y + 8, x + 5, y + 5), fill=FLAG)


def plate_wall(d, b, rng):
    """A wall of old hull plates: patched dark, rust and red sheets with rivets."""
    x0, y0, x1, y1 = b
    d.rectangle(b, fill=(78, 68, 82))
    y = y0
    while y < y1:
        ph = rng.choice((5, 7, 9))
        x = x0
        while x < x1:
            pw = rng.choice((7, 9, 12, 15))
            xe, ye = min(x1, x + pw - 1), min(y1, y + ph - 1)
            c = rng.choice(PLATES)
            d.rectangle((x, y, xe, ye), fill=c, outline=shade(c, -34))
            if xe - x > 3:
                d.point((x + 1, y + 1), fill=shade(c, 46))
                d.point((xe - 1, y + 1), fill=shade(c, 46))
            x = xe + 1
        y += ph
    d.rectangle(b, outline=INK)


def porthole(d, x, y, lit):
    d.ellipse((x - 3, y - 3, x + 3, y + 3), fill=(214, 196, 150), outline=INK)
    d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=GLOW if lit else (40, 52, 70))
    d.point((x - 1, y - 1), fill=WHITE if lit else OBS_SHEEN)


def ladder_v(d, x, y0, y1, color=WOOD_LIGHT):
    d.line((x, y0, x, y1), fill=INK)
    d.line((x + 5, y0, x + 5, y1), fill=INK)
    for y in range(y0 + 2, y1, 4):
        d.line((x, y, x + 5, y), fill=color)


# ---------- special buildings ----------

def admiralty():
    """The Admiralty: an old red-stone building with a central block of three floors, two wings,
    a clock tower over the map room, a white portico, black mourning banners and a huge poster."""
    rng = random.Random(61)
    img, d = canvas(336, 226)
    base = 224
    SH = 28
    for x0, x1, seed in ((8, 112, 1), (224, 328, 2)):                 # wings, two floors
        red_wall(d, (x0, base - 2 * SH, x1, base), REDS[0], rng)
        folk_band(d, x0 + 1, x1 - 1, base - SH - 1)
        obsidian_roof(d, x0, x1, base - 2 * SH, 16, rng)
        for f in range(2):
            for wx in range(x0 + 10, x1 - 10, 20):
                window(d, wx, base - (f + 1) * SH + 9, rng.random() < .3, tall=True)
        d.rectangle((x0, base - 3, x1, base), fill=WHITE_D, outline=INK)
    red_wall(d, (96, base - 3 * SH, 240, base), REDS[1], rng)           # centre block
    for f in (1, 2):
        folk_band(d, 97, 239, base - f * SH - 1)
    obsidian_roof(d, 96, 240, base - 3 * SH, 14, rng)
    # tower with the clock over the map room
    tx0, tx1 = 138, 198
    ty = base - 3 * SH - 14
    red_wall(d, (tx0, ty - 48, tx1, ty + 6), REDS[2], rng)
    d.ellipse((156, ty - 40, 180, ty - 16), fill=WHITE, outline=INK, width=2)
    d.line((168, ty - 28, 168, ty - 37), fill=INK)
    d.line((168, ty - 28, 175, ty - 24), fill=INK)
    window(d, 146, ty - 12, True)
    window(d, 183, ty - 12, True)
    d.polygon([(tx0 - 3, ty - 48), (168, ty - 74), (tx1 + 3, ty - 48)], fill=OBSIDIAN, outline=INK)
    d.line((148, ty - 52, 168, ty - 70), fill=OBS_SHEEN)
    d.line((168, ty - 74, 168, ty - 96), fill=INK, width=2)
    d.rectangle((169, ty - 94, 184, ty - 84), fill=MOURN, outline=INK)   # black flag
    d.line((170, ty - 92, 183, ty - 92), fill=WHITE_D)
    # windows of the centre block
    for f in range(3):
        y = base - (f + 1) * SH + 9
        for wx in (108, 126, 142, 194, 210, 224):
            if f == 0 and 138 <= wx <= 198:
                continue
            window(d, wx, y, rng.random() < .3, tall=True)
    # portico: four white columns, steps, a big door, banners and a pediment
    d.polygon([(130, base - SH - 6), (168, base - SH - 22), (206, base - SH - 6)], fill=WHITE, outline=INK)
    d.rectangle((130, base - SH - 6, 206, base - SH), fill=WHITE_D, outline=INK)
    for cx in (134, 152, 178, 198):
        d.rectangle((cx, base - SH, cx + 4, base - 4), fill=WHITE, outline=INK)
    d.rectangle((156, base - 26, 174, base - 3), fill=(70, 40, 34), outline=INK)
    d.ellipse((156, base - 32, 174, base - 20), fill=(70, 40, 34), outline=INK)
    d.line((165, base - 30, 165, base - 4), fill=INK)
    for k in range(3):
        d.rectangle((124 - k * 3, base - 3 + k, 212 + k * 3, base - 1 + k), fill=WHITE_D if k % 2 else WHITE, outline=INK)
    for bx in (140, 189):
        black_banner(d, bx, base - SH - 2, 22, 7)
    for bx in (30, 52, 84, 250, 272, 300):
        black_banner(d, bx, base - 2 * SH + 5, 18, 6)
    for bx in (104, 224):
        banner(d, bx, base - 3 * SH + 4, 20)
    poster(d, 120, base - 46)
    poster(d, 212, base - 46)
    img.info["door"] = (165, base)
    return img


def gantry(seed, load=True):
    """A gantry crane on two rails: red and black legs with cross braces, a cab, a trolley, and a
    plate of black obsidian hanging on chains."""
    rng = random.Random(seed)
    img, d = canvas(104, 132)
    base = 128
    for lx in (8, 90):
        d.rectangle((lx, 24, lx + 6, base - 4), fill=OBSIDIAN, outline=INK)
        d.line((lx + 2, 26, lx + 2, base - 6), fill=OBS_SHEEN)
        d.rectangle((lx - 3, base - 5, lx + 9, base), fill=STEEL_DARK, outline=INK)
        for yy in range(34, base - 10, 22):
            d.line((lx + 6, yy, lx + 82 - 12 * (lx > 8) - 0, yy + 20), fill=(70, 60, 76)) if False else None
    d.line((15, 36, 90, 56), fill=(70, 60, 76))
    d.line((15, 56, 90, 36), fill=(70, 60, 76))
    d.rectangle((2, 12, 100, 26), fill=FLAG_D, outline=INK)
    d.line((4, 18, 98, 18), fill=WHITE)
    for x in range(8, 98, 12):
        d.point((x, 15), fill=GLOW)
    d.rectangle((6, 0, 30, 12), fill=OBSIDIAN, outline=INK)                 # cab
    d.rectangle((9, 3, 20, 8), fill=GLOW, outline=INK)
    tx = rng.randint(40, 62)
    d.rectangle((tx, 26, tx + 14, 32), fill=STEEL_DARK, outline=INK)
    if load:
        ly = rng.randint(74, 100)
        d.line((tx + 3, 32, tx + 3, ly), fill=INK)
        d.line((tx + 11, 32, tx + 11, ly), fill=INK)
        d.line((tx + 3, ly, tx + 7, ly - 6), fill=INK)
        d.line((tx + 11, ly, tx + 7, ly - 6), fill=INK)
        d.rectangle((tx - 10, ly, tx + 24, ly + 9), fill=OBSIDIAN, outline=INK)
        d.line((tx - 8, ly + 2, tx + 20, ly + 2), fill=OBS_SHEEN)
    else:
        d.line((tx + 7, 32, tx + 7, 64), fill=INK)
        d.arc((tx + 3, 62, tx + 11, 72), 0, 180, fill=STEEL, width=2)
    return img


def jib_crane(flip=False, big=False):
    """A harbour jib crane: a stout red tower with a long arm and a hook."""
    s = 1.5 if big else 1
    img, d = canvas(int(110 * s), int(110 * s))
    f = lambda v: int(v * s)
    d.rectangle((f(12), f(40), f(26), f(108)), fill=FLAG_D, outline=INK)
    d.line((f(14), f(42), f(14), f(106)), fill=FLAG)
    d.rectangle((f(8), f(104), f(30), f(109)), fill=STEEL_DARK, outline=INK)
    d.rectangle((f(8), f(32), f(32), f(44)), fill=OBSIDIAN, outline=INK)
    d.rectangle((f(12), f(35), f(22), f(40)), fill=GLOW, outline=INK)
    d.polygon([(f(24), f(34)), (f(104), f(8)), (f(104), f(14)), (f(26), f(40))], fill=OBSIDIAN, outline=INK)
    d.line((f(14), f(32), f(60), f(10)), fill=INK)
    d.line((f(60), f(10), f(102), f(10)), fill=INK)
    d.line((f(98), f(12), f(98), f(60)), fill=INK)
    d.rectangle((f(92), f(60), f(104), f(70)), fill=OBSIDIAN, outline=INK)
    if flip:
        img = img.transpose(Image.FLIP_LEFT_RIGHT)
    return img


def plate_stack(seed):
    """A stack of black obsidian plates on wooden sleepers."""
    r = random.Random(seed)
    w, n = r.choice((26, 32, 40)), r.choice((3, 4, 5, 6))
    img, d = canvas(w + 4, n * 7 + 6)
    y = n * 7 + 4
    for i in range(n):
        yy = y - i * 7
        d.rectangle((2, yy - 6, w + 1, yy), fill=OBSIDIAN, outline=INK)
        d.line((4, yy - 5, w - 6, yy - 5), fill=OBS_SHEEN)
        d.rectangle((6, yy + 1, 10, yy + 2), fill=WOOD_DARK)
        d.rectangle((w - 8, yy + 1, w - 4, yy + 2), fill=WOOD_DARK)
    if r.random() < .5:
        d.rectangle((w // 2, 0, w // 2 + 2, 4), fill=FLAG)
    return img


def crate():
    img, d = canvas(14, 14)
    d.rectangle((1, 2, 12, 12), fill=WOOD, outline=INK)
    d.line((1, 2, 12, 12), fill=WOOD_DARK)
    d.line((12, 2, 1, 12), fill=WOOD_DARK)
    return img


def barrel(c=WOOD):
    img, d = canvas(10, 13)
    d.ellipse((1, 0, 8, 4), fill=shade(c, 20), outline=INK)
    d.rectangle((1, 2, 8, 11), fill=c, outline=INK)
    d.line((1, 5, 8, 5), fill=INK)
    d.line((1, 9, 8, 9), fill=INK)
    d.ellipse((1, 9, 8, 12), fill=c, outline=INK)
    return img


def rope_coil(seed=0):
    img, d = canvas(16, 10)
    d.ellipse((0, 1, 15, 9), fill=ROPE_DARK, outline=INK)
    d.ellipse((4, 3, 11, 7), fill=ROPE)
    d.ellipse((6, 4, 9, 6), fill=ROPE_DARK, outline=INK)
    return img


def bollard():
    img, d = canvas(10, 10)
    d.rectangle((2, 3, 7, 9), fill=OBSIDIAN, outline=INK)
    d.ellipse((1, 1, 8, 5), fill=OBS_MID, outline=INK)
    return img


def capstan():
    img, d = canvas(24, 22)
    d.ellipse((2, 14, 21, 21), fill=OBSIDIAN, outline=INK)
    d.rectangle((8, 5, 15, 17), fill=OBS_MID, outline=INK)
    d.ellipse((5, 2, 18, 8), fill=OBSIDIAN, outline=INK)
    for dx in (-3, 3):
        d.line((11 + dx, 5, 11 + dx * 3, 8), fill=WOOD_LIGHT, width=2)
    return img


def timber_pile(seed):
    r = random.Random(seed)
    img, d = canvas(34, 16)
    for i in range(4):
        d.rectangle((1, 12 - i * 3, 32, 14 - i * 3), fill=r.choice((WOOD, WOOD_LIGHT, WOOD_DARK)), outline=INK)
    d.line((8, 3, 8, 15), fill=INK)
    return img


def lamp():
    img, d = canvas(8, 26)
    d.line((4, 6, 4, 25), fill=INK, width=2)
    d.rectangle((1, 1, 7, 7), fill=OBSIDIAN, outline=INK)
    d.rectangle((3, 3, 5, 5), fill=GLOW)
    img.info["fire"] = (4, 4)
    return img


def barge(seed):
    """A flat obsidian barge laden with plates, low in the water."""
    r = random.Random(seed)
    img, d = canvas(78, 26)
    d.polygon([(2, 12), (8, 22), (70, 22), (76, 12)], fill=OBS_MID, outline=INK)
    d.line((8, 16, 70, 16), fill=FLAG)
    for x in range(12, 60, 14):
        h = r.choice((6, 9))
        d.rectangle((x, 12 - h, x + 12, 12), fill=OBSIDIAN, outline=INK)
        d.line((x + 2, 12 - h + 2, x + 9, 12 - h + 2), fill=OBS_SHEEN)
    return img


def rowboat(c=RUST):
    img, d = canvas(24, 10)
    d.polygon([(1, 3), (23, 3), (19, 9), (5, 9)], fill=c, outline=INK)
    d.line((3, 5, 21, 5), fill=WHITE_D)
    return img


SHIP_SPEC = {      # side-view dimensions: hull height, bridge height, deck depth, leg height, nozzles, window rows
    "escort": dict(hh=22, br=12, deck=6, legs=12, nn=2, rows=1, tur=1),
    "battleship": dict(hh=38, br=20, deck=7, legs=14, nn=3, rows=2, tur=3),
    "cruiser": dict(hh=56, br=28, deck=8, legs=16, nn=4, rows=3, tur=4),
    "flagship": dict(hh=88, br=44, deck=10, legs=20, nn=5, rows=6, tur=9),
}


def side_height(kind):
    s = SHIP_SPEC[kind]
    return s["legs"] + s["hh"] + s["deck"] + s["br"] + 4


def space_ship_side(L, kind, seed=0):
    """A Breecian spaceship in the map's 3/4 view, seen from the side, bow to the east, standing on landing
    legs over a cradle beam: dark red plated hull with rows of small lit windows, a dark pointed bow, a dark
    stern block with a bank of engine nozzles, turrets on the deck and an orange-lit bridge.
    L is the hull length in pixels; the sprite's bottom edge is the ground under the feet."""
    sp = SHIP_SPEC[kind]
    hh, br, deck, legs = sp["hh"], sp["br"], sp["deck"], sp["legs"]
    rng = random.Random(seed)
    h = side_height(kind)
    img, d = canvas(L + 14, h)
    x0 = 10
    ybot = h - legs - 1
    ytop = ybot - hh + 1
    ym = (ytop + ybot) // 2
    tip = x0 + L
    nose = int(hh * 1.1)
    xb = tip - nose
    stern = max(10, L // 9)
    # landing legs and the raised cradle beam
    feet = [x0 + stern + 8, x0 + int(L * .38), x0 + int(L * .62), xb - 10]
    d.rectangle((x0 + 6, ybot + 3, xb + 6, ybot + 6), fill=STEEL_DARK, outline=INK)           # cradle beam
    for hx in range(x0 + 12, xb, 14):
        d.rectangle((hx, ybot + 4, hx + 4, ybot + 5), fill=HAZARD)
    for fx in feet:
        d.line((fx, ybot, fx - 3, h - 3), fill=INK, width=4)
        d.line((fx, ybot, fx - 3, h - 3), fill=STEEL, width=2)
        d.rectangle((fx - 9, h - 3, fx + 3, h - 1), fill=STEEL_DARK, outline=INK)
    # engine nozzles with flames
    nn = sp["nn"]
    for i in range(nn):
        ny = int(ytop + (i + .5) * hh / nn)
        nh = 3 if hh < 30 else 4
        d.rectangle((3, ny - nh, x0 + 1, ny + nh), fill=SHIP_GR_D, outline=SHIP_DK)
        d.line((4, ny - nh + 1, x0, ny - nh + 1), fill=SHIP_GR)
        d.rectangle((0, ny - 1, 2, ny + 1), fill=SHIP_OR)
        d.point((0, ny), fill=SHIP_OR_L)
    # hull
    d.polygon([(x0, ytop), (xb, ytop), (tip, ym), (xb, ybot), (x0, ybot)], fill=SHIP_BR, outline=SHIP_DK)
    d.polygon([(xb - 2, ytop), (tip, ym), (xb - 2, ybot)], fill=SHIP_DK, outline=SHIP_DK2)      # dark bow
    d.rectangle((x0 + 1, ybot - 4, xb - 2, ybot - 1), fill=SHIP_BR_D)                           # lower belt
    for k in range(1, 3):
        y = ytop + k * hh // 3
        d.line((x0 + stern, y, xb - 4, y), fill=SHIP_BR_D)
    for x in range(x0 + stern + 20, xb - 6, 26):                                                # vertical plate joints
        d.line((x, ytop + 1, x, ybot - 5), fill=SHIP_BR_D)
    for _ in range(max(4, L // 20)):                                                            # lighter patched plates
        px, py = rng.randint(x0 + stern + 4, xb - 16), rng.randint(ytop + 2, ybot - 12)
        d.rectangle((px, py, px + 6, py + 4), fill=SHIP_BR_L)
    d.rectangle((x0, ytop, x0 + stern, ybot), fill=SHIP_DK, outline=SHIP_DK2)                   # stern block
    for r in range(sp["rows"]):                                                                 # rows of small lit windows
        y = ytop + 6 + r * 8 if hh >= 30 else ytop + 6
        if y + 3 > ybot - 6:
            continue
        for x in range(x0 + stern + 6 + (r % 2) * 4, xb - 8, 9):
            lit = rng.random() < .8
            d.rectangle((x, y, x + 4, y + 3), fill=SHIP_OR_L if lit else SHIP_DK, outline=SHIP_DK)
    # deck: the top face seen at an angle
    d.polygon([(x0 + 2, ytop), (x0 + 8, ytop - deck), (xb - 4, ytop - deck), (xb + 6, ytop)], fill=SHIP_BR_L, outline=SHIP_DK)
    d.line((x0 + 10, ytop - deck // 2, xb - 6, ytop - deck // 2), fill=SHIP_BR)
    # bridge: dark, orange-lit
    bw = max(16, int(L * .12))
    bx = xb - bw - int(L * .10)
    btop = ytop - deck - br
    d.rectangle((bx, btop, bx + bw, ytop - deck + 1), fill=SHIP_DK2, outline=SHIP_OR)
    d.rectangle((bx + 3, btop + 3, bx + bw - 3, btop + max(4, br // 2)), fill=SHIP_OR_L)
    d.line((bx + bw // 2, btop, bx + bw // 2, btop - 7), fill=SHIP_DK)
    d.point((bx + bw // 2, btop - 8), fill=SHIP_OR)
    # turrets on deck, with barrels aimed at the bow
    n_aft = sp["tur"] - 1
    xs = [int(x0 + stern + 12 + k * (bx - 12 - (x0 + stern + 12)) / max(1, n_aft)) for k in range(n_aft)] if n_aft else []
    xs.append(min(bx + bw + 14, xb))
    ty = ytop - deck
    for cx in xs:
        d.ellipse((cx - 6, ty - 6, cx + 6, ty + 2), fill=SHIP_DK, outline=SHIP_DK2)
        d.point((cx, ty - 3), fill=SHIP_OR)
        d.line((cx + 4, ty - 4, cx + 15, ty - 6), fill=SHIP_GR_D, width=2)
        d.line((cx + 4, ty - 5, cx + 15, ty - 7), fill=SHIP_GR)
    return img


def gantry_tower(hgt=60):
    """A red lattice gantry tower beside a berth: two legs, cross braces, a platform with a lamp and a
    short arm with a fuel hose."""
    img, d = canvas(24, hgt)
    for lx in (2, 13):
        d.line((lx, 14, lx, hgt - 2), fill=INK, width=3)
        d.line((lx, 14, lx, hgt - 3), fill=SHIP_BR)
    for y in range(16, hgt - 10, 10):
        d.line((3, y, 13, y + 10), fill=INK)
        d.line((13, y, 3, y + 10), fill=INK)
    d.rectangle((0, 8, 16, 14), fill=SHIP_GR_D, outline=INK)
    d.rectangle((3, 0, 12, 8), fill=OBSIDIAN, outline=INK)
    d.rectangle((6, 2, 9, 5), fill=GLOW)
    d.line((12, 10, 22, 10), fill=INK, width=2)
    d.line((22, 10, 22, 26), fill=ROPE_DARK)
    d.rectangle((0, hgt - 3, 16, hgt - 1), fill=STEEL_DARK, outline=INK)
    img.info["fire"] = (7, 4)
    return img


def fuel_tank():
    """A round fuel tank with a steel band and an orange cap."""
    img, d = canvas(28, 34)
    d.rectangle((1, 8, 26, 30), fill=STEEL_DARK, outline=INK)
    d.line((3, 10, 3, 28), fill=STEEL)
    for y in (14, 24):
        d.line((1, y, 26, y), fill=INK)
    d.ellipse((1, 3, 26, 14), fill=STEEL, outline=INK)
    d.ellipse((10, 6, 17, 11), fill=SHIP_OR, outline=INK)
    d.ellipse((1, 26, 26, 33), fill=STEEL_DARK, outline=INK)
    return img


def flagship():
    """The Breecian flagship in its dock, seen from the side on landing legs over the cradle."""
    return space_ship_side(FLAG_L, "flagship", 7)


def service_tower(seed=0):
    """A red lattice service tower beside a berth: four legs, cross braces, a platform and a lamp."""
    img, d = canvas(14, 40)
    d.line((2, 12, 2, 39), fill=INK, width=2)
    d.line((11, 12, 11, 39), fill=INK, width=2)
    d.line((2, 12, 2, 38), fill=SHIP_BR)
    d.line((11, 12, 11, 38), fill=SHIP_BR)
    for y in range(14, 38, 8):
        d.line((3, y, 10, y + 8), fill=INK)
        d.line((10, y, 3, y + 8), fill=INK)
    d.rectangle((0, 6, 13, 12), fill=SHIP_GR_D, outline=INK)
    d.rectangle((3, 0, 10, 6), fill=OBSIDIAN, outline=INK)
    d.rectangle((5, 2, 8, 4), fill=GLOW)
    d.rectangle((0, 37, 13, 39), fill=STEEL_DARK, outline=INK)
    img.info["fire"] = (7, 3)
    return img


def ship_frame(stage, seed):
    """A spaceship hull on its dry building berth, seen from above, bow to the east.
    stage 0: steel ribs and scaffolding only; 1: a skeleton you can walk through (keel walk, open deck
    beams, a planked bow section, a gangway); 2: plated and fitted out from the stern: turrets, a bridge,
    engine nozzles, the bow still open."""
    rng = random.Random(seed)
    img, d = canvas(262, 60)
    cy, half = 30, 22
    L0, Lb, tip = 16, 206, 250
    outline = [(L0, cy - half), (Lb, cy - half), (tip, cy), (Lb, cy + half), (L0, cy + half)]
    for i, ny in enumerate((cy - 17, cy, cy + 17)):                           # engine mounts at the stern
        d.rectangle((3, ny - 5, L0 + 1, ny + 5), fill=SHIP_GR_D, outline=INK)
        d.rectangle((5, ny - 3, 9, ny + 3), fill=SHIP_GR)
        if stage == 2:
            d.rectangle((0, ny - 1, 2, ny + 1), fill=SHIP_OR)
    for x in range(L0 + 6, Lb, 11):                                           # ribs
        d.line((x, cy - half, x, cy + half), fill=INK, width=3)
        d.line((x, cy - half, x, cy + half), fill=STEEL, width=1)
    for a, b in zip(outline, outline[1:] + outline[:1]):                      # outer frame
        d.line((a, b), fill=INK, width=4)
        d.line((a, b), fill=STEEL_DARK, width=2)
    for off in (-9, 9):                                                       # longitudinal stringers
        d.line((L0, cy + off, Lb, cy + off), fill=STEEL_DARK, width=2)
        d.line((Lb, cy + off, tip - 12, cy), fill=STEEL_DARK)
    d.line((L0, cy, tip, cy), fill=INK, width=4)                              # keel girder
    d.line((L0, cy, tip, cy), fill=STEEL, width=2)
    if stage == 1:
        for x in range(36, 160, 20):                                          # open deck beams: gaps you could fall through
            d.rectangle((x + 2, cy - 18, x + 8, cy - 11), fill=(60, 50, 56))
            d.rectangle((x + 2, cy + 11, x + 8, cy + 18), fill=(60, 50, 56))
        d.rectangle((L0 + 8, cy - 3, 160, cy + 3), fill=WOOD, outline=INK)    # the keel walk
        d.line((L0 + 9, cy, 159, cy), fill=WOOD_LIGHT)
        d.rectangle((166, cy - 17, 206, cy + 17), fill=(176, 136, 96), outline=INK)   # planked bow section
        for y in range(cy - 15, cy + 17, 4):
            d.line((167, y, 205, y), fill=(150, 112, 80))
        d.rectangle((8, cy + 20, 14, cy + 24), fill=WOOD_DARK, outline=INK)   # gangway foot and ladder
        d.line((2, cy + 27, L0 + 16, cy + 3), fill=INK, width=3)
        d.line((2, cy + 27, L0 + 16, cy + 3), fill=WOOD_LIGHT)
    if stage == 2:
        plate = [(L0, cy - half), (150, cy - half), (150, cy + half), (L0, cy + half)]
        d.polygon(plate, fill=SHIP_BR, outline=SHIP_DK)
        for y in (cy - 8, cy + 8):
            d.line((L0 + 14, y, 148, y), fill=SHIP_BR_D)
        for _ in range(7):
            px, py = rng.randint(L0 + 16, 136), rng.randint(cy - 19, cy + 13)
            d.rectangle((px, py, px + 5, py + 4), fill=SHIP_BR_L)
        d.rectangle((L0, cy - half, L0 + 12, cy + half), fill=SHIP_DK, outline=SHIP_DK2)
        d.rectangle((96, cy - 6, 116, cy + 6), fill=SHIP_DK2, outline=SHIP_OR)    # bridge
        d.rectangle((111, cy - 4, 114, cy + 4), fill=SHIP_OR_L)
        for x in range(36, 146, 12):
            for ry in (cy - half, cy + half):
                d.rectangle((x - 2, ry - 2, x + 2, ry + 2), fill=SHIP_DK, outline=SHIP_DK2)
                d.point((x, ry), fill=SHIP_OR)
        d.line((150, cy - half, 150, cy + half), fill=INK, width=2)
    # scaffold along the north side: posts and a plank walk, with a ladder at the stern
    sx0, sx1 = L0 + 24, Lb - 10
    d.rectangle((sx0, cy - half - 8, sx1, cy - half - 3), fill=WOOD, outline=INK)
    d.line((sx0 + 1, cy - half - 5, sx1 - 1, cy - half - 5), fill=WOOD_LIGHT)
    for x in range(sx0, sx1 + 1, 24):
        d.rectangle((x, cy - half - 9, x + 2, cy - half - 2), fill=WOOD_DARK, outline=INK)
    ladder_v(d, sx0 - 8, cy - half - 8, cy - half + 6)
    return img


def cargo_boat(seed):
    """A civil cargo boat for the harbour: a broad dark hull, a stack of crates on deck, a white
    wheelhouse aft and a red funnel."""
    r = random.Random(seed)
    img, d = canvas(120, 50)
    d.polygon([(2, 26), (112, 26), (118, 30), (104, 44), (12, 44), (4, 34)], fill=(70, 66, 80), outline=INK)
    d.line((6, 36, 108, 36), fill=FLAG_D)
    d.rectangle((6, 24, 112, 27), fill=(104, 98, 112), outline=INK)
    for x in range(34, 100, 16):
        for k in range(r.choice((1, 2))):
            c = r.choice((WOOD, FLAG_D, (74, 104, 120), HEMP))
            d.rectangle((x, 24 - 9 * (k + 1), x + 13, 24 - 9 * k), fill=c, outline=INK)
            d.line((x + 6, 24 - 9 * (k + 1), x + 6, 24 - 9 * k), fill=INK)
    d.rectangle((8, 8, 28, 26), fill=WHITE_D, outline=INK)                    # wheelhouse
    d.rectangle((11, 11, 25, 15), fill=GLASS, outline=INK)
    d.rectangle((16, 0, 22, 9), fill=FLAG_D, outline=INK)                     # funnel
    d.line((16, 3, 22, 3), fill=WHITE)
    return img


def fishing_boat(seed):
    """A small fishing boat: a low wooden hull, a short mast with a furled sail and a net on a pole."""
    r = random.Random(seed)
    img, d = canvas(46, 34)
    d.polygon([(2, 22), (44, 22), (38, 31), (8, 31)], fill=r.choice((WOOD_DARK, (96, 70, 64), (70, 84, 96))), outline=INK)
    d.line((4, 25, 42, 25), fill=WHITE_D)
    d.line((18, 22, 18, 2), fill=INK, width=2)
    d.polygon([(19, 4), (19, 18), (32, 18)], fill=SAIL, outline=INK)
    d.rectangle((4, 14, 11, 22), fill=WOOD, outline=INK)                      # cabin
    d.line((36, 22, 42, 10), fill=INK)
    d.line((42, 10, 44, 20), fill=ROPE_DARK)
    return img


def ferry():
    """The town ferry: a long, low, white-and-blue hull with two decks of windows, a funnel and rails."""
    img, d = canvas(120, 46)
    d.polygon([(2, 28), (114, 28), (118, 32), (108, 42), (10, 42), (4, 34)], fill=(60, 86, 112), outline=INK)
    d.line((6, 34, 110, 34), fill=WHITE)
    d.rectangle((10, 16, 106, 28), fill=WHITE_D, outline=INK)
    for x in range(14, 102, 9):
        d.rectangle((x, 19, x + 5, 23), fill=GLASS, outline=INK)
    d.rectangle((28, 6, 90, 16), fill=PAPER, outline=INK)
    for x in range(32, 86, 9):
        d.rectangle((x, 9, x + 5, 12), fill=GLASS, outline=INK)
    d.rectangle((54, 0, 62, 8), fill=FLAG_D, outline=INK)
    d.line((8, 15, 108, 15), fill=INK)
    return img


# ---------- people ----------

def sprite_crop(path):
    s = load_sprite(ROOT / "assets/art" / path)
    return s.crop(s.getbbox())


def armband(img):
    """A black armband on each sleeve."""
    img = img.copy()
    px = img.load()
    w, h = img.size
    for x in (1, w - 2):
        for y in (h // 2 - 1, h // 2):
            if 0 <= x < w and px[x, y][3]:
                px[x, y] = MOURN + (255,)
    return img


def hacker_sprites():
    return [sprite_crop(f"phoenix/{n}.png") for n in ("ky_csikos", "ky_cucha", "ky_opanak", "ky_kapa", "ky_hutsul", "ky_valach")]


def sentry_sprites():
    return [armband(sprite_crop("phoenix/ky_guard.png")), armband(sprite_crop("phoenix/soldier_cossack.png")),
            armband(sprite_crop("phoenix/ky_stairs_sergeant.png"))]


def townsfolk(seed):
    """A worker or townsperson in Breecian colours; workers have a hard hat or a rag cap."""
    r = random.Random(seed)
    if r.random() < .4:
        return worker(seed)
    return citizen(seed)


def newspaper_seller():
    """A boy with a bag of papers, holding one up to shout the news."""
    def extra(d):
        d.rectangle((4, 0, 11, 2), fill=(60, 52, 62), outline=INK)           # flat cap
        d.rectangle((0, 13, 4, 19), fill=(150, 104, 70), outline=INK)         # bag of papers
        d.rectangle((1, 12, 3, 13), fill=PAPER)
        d.rectangle((11, 3, 15, 11), fill=PAPER, outline=INK)                 # the paper held up
        d.line((12, 5, 14, 5), fill=INK)
        d.line((12, 7, 14, 7), fill=INK)
        d.line((12, 9, 13, 9), fill=FLAG)
    return person((90, 60, 40), (120, 130, 150), (70, 64, 60), extra)


def black_sash(sprite):
    return armband(sprite)


# ---------- extra sprites for the military district ----------

def tower():
    """The landing control tower: a red-stone shaft with a glass signal room and a beacon."""
    img, d = canvas(44, 98)
    d.rectangle((6, 34, 38, 94), fill=REDS[1], outline=INK)
    for y in range(38, 92, 6):
        d.line((7, y, 37, y), fill=REDS[0])
    for y in (46, 62):
        d.rectangle((17, y, 27, y + 8), fill=GLASS, outline=INK)
    d.rectangle((17, 74, 27, 94), fill=DOOR, outline=INK)
    d.ellipse((17, 70, 27, 80), fill=DOOR, outline=INK)
    d.rectangle((2, 30, 42, 36), fill=OBS_MID, outline=INK)
    d.rectangle((6, 14, 38, 30), fill=GLASS, outline=INK)
    for x in (14, 22, 30):
        d.line((x, 14, x, 30), fill=INK)
    d.polygon([(2, 14), (22, 2), (42, 14)], fill=OBSIDIAN, outline=INK)
    d.ellipse((18, 4, 26, 12), fill=GLOW, outline=INK)
    d.rectangle((38, 40, 43, 56), fill=MOURN, outline=INK)
    img.info["door"] = (22, 94)
    img.info["fire"] = (22, 8)
    return img


def black_flagpole(h=40):
    sp = flagpole(h).copy()
    px = sp.load()
    for y in range(sp.height):
        for x in range(sp.width):
            if px[x, y][:3] == FLAG:
                px[x, y] = MOURN + (255,)
    return sp


def statue_gregorio():
    """A statue of President Gregorio on an obsidian plinth, black mourning cloth over the shoulders, candles and a wreath."""
    img, d = canvas(40, 70)
    d.rectangle((2, 52, 37, 67), fill=OBS_MID, outline=INK)
    d.rectangle((6, 40, 33, 53), fill=OBSIDIAN, outline=INK)
    d.rectangle((13, 44, 26, 49), fill=WHITE_D)                                   # plaque
    d.rectangle((13, 18, 26, 40), fill=(150, 146, 150), outline=INK)             # the figure in a long mantle
    d.polygon([(11, 22), (28, 22), (30, 40), (9, 40)], fill=(140, 136, 142), outline=INK)
    d.ellipse((15, 6, 24, 17), fill=(176, 172, 176), outline=INK)                # head
    d.rectangle((14, 5, 25, 8), fill=(120, 116, 124))                            # bare grey hair
    d.polygon([(10, 20), (30, 20), (33, 36), (28, 46), (22, 28), (17, 28), (11, 46), (6, 36)], fill=MOURN, outline=(70, 66, 80))
    d.arc((8, 38, 31, 52), 0, 180, fill=FLAG, width=2)                           # wreath
    for x in (4, 34):
        d.rectangle((x, 60, x + 2, 66), fill=WHITE)
        d.point((x + 1, 59), fill=GLOW)
    img.info["fire"] = (5, 59)
    return img


def fountain():
    img, d = canvas(60, 40)
    d.ellipse((1, 14, 58, 38), fill=OBS_MID, outline=INK)
    d.ellipse((5, 17, 54, 33), fill=(98, 130, 150), outline=INK)
    d.ellipse((12, 20, 47, 30), fill=(120, 154, 170))
    d.rectangle((26, 6, 33, 26), fill=OBS_MID, outline=INK)
    d.ellipse((19, 4, 40, 12), fill=OBS_MID, outline=INK)
    d.ellipse((21, 5, 38, 10), fill=(120, 154, 170))
    for x, y in ((29, 0), (24, 2), (35, 2), (19, 8), (40, 8)):
        d.point((x, y), fill=(220, 236, 244))
    d.line((29, 1, 29, 5), fill=(220, 236, 244))
    return img


def bench():
    img, d = canvas(26, 14)
    d.rectangle((1, 2, 24, 5), fill=WOOD_LIGHT, outline=INK)
    d.rectangle((1, 7, 24, 10), fill=WOOD, outline=INK)
    for x in (2, 21):
        d.rectangle((x, 10, x + 2, 13), fill=OBSIDIAN, outline=INK)
    return img


def tree_planter(seed):
    rng = random.Random(seed)
    img, d = canvas(32, 48)
    d.rectangle((6, 34, 25, 46), fill=OBS_MID, outline=INK)
    d.rectangle((8, 34, 23, 37), fill=(70, 50, 40))
    d.rectangle((14, 20, 17, 36), fill=WOOD_DARK, outline=INK)
    for cx, cy, r in ((16, 12, 11), (8, 18, 7), (24, 18, 7), (16, 22, 6)):
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(74, 112, 70), outline=INK)
    for _ in range(14):
        x, y = rng.randint(6, 26), rng.randint(4, 24)
        d.point((x, y), fill=(110, 150, 90))
    return img


def notice_board():
    """A notice board with fresh posters of the dead President, each with a black ribbon."""
    img, d = canvas(36, 38)
    d.rectangle((3, 22, 5, 37), fill=WOOD_DARK, outline=INK)
    d.rectangle((30, 22, 32, 37), fill=WOOD_DARK, outline=INK)
    d.rectangle((1, 2, 34, 24), fill=WOOD, outline=INK)
    for x, y in ((3, 4), (14, 4), (24, 5), (6, 14), (19, 14)):
        d.rectangle((x, y, x + 8, y + 8), fill=PAPER, outline=INK)
        d.ellipse((x + 2, y + 1, x + 5, y + 4), fill=(190, 186, 190))
        d.line((x + 1, y + 6, x + 7, y + 6), fill=INK)
        d.line((x + 6, y, x + 8, y + 3), fill=MOURN)
    return img


# ---------- the layout ----------
# The map is the military part of Kalafat, plus the civil harbour on the sea to the east and south:
# - north-west: landing pads (the Lasta on the first, Breecian escorts parked on two more) and the control tower;
# - west: the arsenal sheds, and below them the fleet berths: a paved field of spaceships on landing legs;
# - centre: the great square (emerald paving) with a statue, a fountain, benches and trees, and the Admiralty
#   (Bojko's HQ) on its north side;
# - south-centre: the crane yard; south-east: three dry building berths for spaceship hulls;
#   north-east: the great dock, a pit with the flagship in its cradle.

COAST = [(1052, 525), (1180, 500), (1320, 490), (1470, 470)]      # the north-east shore, east of the building berths
TOWN = [(0, 20), (1470, 16), (1470, 470), (1320, 490), (1180, 500), (1052, 525), (1040, 806), (0, 806)]
SEA_EAST = [(1470, 0), (W, 0), (W, 896), (1040, 896), (1040, 806), (1052, 525), (1180, 500), (1320, 490), (1470, 470)]
SEA_SOUTH = [(0, 806), (1040, 806), (1040, 896), (0, 896)]
FLEET_FIELD = [(24, 426), (428, 426), (428, 776), (24, 776)]   # the fleet berths: a paved field of spaceships on landing legs
# Ship sizes follow the ship battles, where the Lasta (72 px long) is the yardstick. On this map the Lasta is
# 162 px long, so one battle pixel is 2.25 map pixels: escort 40 -> 90, battleship 76 -> 167 (about the
# Lasta), cruiser 124 -> 276, flagship 212 -> 477 (does not fit the dock, see FLAG_L).
SIZES = {"escort": 90, "battleship": 167, "cruiser": 276}      # hull length on the map
BERTHS = [                       # (x of the stern, y of the feet, kind): the berths hold 1 cruiser, 2 battleships, 2 escorts
    (30, 548, "cruiser"), (336, 548, "escort"),
    (30, 662, "battleship"), (226, 662, "battleship"),
    (50, 764, "escort"), (250, 764, "escort"),
]
PIPE_DY = 9                      # fuel pipes run along the ground in front of each row, this far below the feet
DD = (918, 120, 1462, 420)       # the great dock, outer edge of the rim
DD_IN = (938, 140, 1452, 400)    # inside the rim
DD_FLOOR_Y = 190                 # where the north wall ends and the cradle floor starts
FLAG_AT = (950, 352)             # the flagship sprite: left edge, bottom (the feet)
FLAG_L = 477                     # hull length at the battle scale: 212 battle px x 2.25
KEEL_Y = 326
CRANE_YARD = [(436, 540), (600, 536), (740, 546), (750, 640), (740, 772), (440, 772)]
SLIP_ZONE = [(756, 520), (1040, 520), (1040, 806), (756, 806)]
ADM_AT = (556, 250)              # left edge and bottom of the Admiralty sprite
SQUARE = [(438, 254), (876, 254), (882, 262), (882, 510), (872, 518), (446, 518), (432, 508), (430, 266)]
PADS = {                         # landing pads: name -> polygon (octagons with cut corners)
    "A": [(34, 40), (198, 40), (210, 52), (210, 138), (198, 150), (34, 150), (22, 138), (22, 52)],
    "B": [(236, 40), (400, 40), (412, 52), (412, 138), (400, 150), (236, 150), (224, 138), (224, 52)],
    "C": [(34, 178), (198, 178), (210, 190), (210, 274), (198, 286), (34, 286), (22, 274), (22, 190)],
    "D": [(236, 178), (330, 178), (340, 190), (340, 274), (330, 286), (236, 286), (224, 274), (224, 190)],
}
TOWER_AT = (350, 282)            # control tower: left edge, bottom
ARSENAL_AT = (150, 398)          # the arsenal's weapon store: left edge, bottom
PARTY_AT = (50, 176)

STREETS = [
    ([(14, 164), (210, 164), (418, 164)], 24),                                          # lane between the pad rows
    ([(218, 30), (218, 164), (218, 296)], 20),                                          # lane between the pad columns
    ([(14, 298), (220, 297), (432, 300)], 16),                                          # lane south of the pads
    ([(418, 164), (436, 214), (440, 296)], 20),                                         # pads -> the square, west side
    ([(14, 412), (200, 408), (440, 414)], 14),                                          # lane along the arsenal and the berths
    ([(120, 300), (122, 356), (110, 410)], 10), ([(300, 300), (310, 356), (300, 410)], 10),
    ([(440, 414), (436, 470), (440, 520)], 14),
    ([(432, 520), (430, 620), (436, 700), (444, 770)], 14),                             # east side of the berths
    ([(630, 518), (630, 560), (610, 616)], 18),                                         # the square's south gate -> crane yard
    ([(610, 616), (586, 660), (584, 700), (600, 740)], 22),
    ([(584, 700), (640, 704), (720, 690), (745, 652), (772, 624), (880, 622), (900, 590)], 22),   # yard -> building berths, past the skeleton
    ([(900, 590), (900, 520), (900, 440), (900, 330), (910, 262), (926, 236)], 20),     # building berths -> the dock rim
    ([(880, 250), (896, 240), (928, 232)], 14),                                         # Admiralty east door -> the dock
    ([(16, 780), (200, 782), (380, 786), (480, 774), (640, 782), (740, 778)], 16),
    ([(940, 440), (1010, 436), (1080, 446), (1150, 440), (1230, 432), (1320, 436), (1400, 440), (1450, 432)], 12),
    ([(1010, 440), (1000, 480), (960, 520)], 9),
    ([(960, 104), (1040, 112), (1120, 106), (1200, 112), (1300, 106), (1400, 112), (1450, 106)], 10),
    ([(440, 200), (500, 212), (552, 236)], 12),                                         # the back stair lane to the Admiralty
    ([(550, 36), (546, 100), (550, 160)], 10),
]

HACKERS = [("square, west", 486, 440), ("square, east", 790, 430), ("crane yard", 558, 690), ("crane yard", 652, 780),
           ("building berths", 846, 668), ("building berths", 960, 590)]
BOJKO_AT = (1112, 384)
SKELETON_AT = (770, 618)
MARKERS_MAP = {                  # numbered connections that start outdoors: number -> (x, y) on the map
    1: (TOWER_AT[0] + 22, TOWER_AT[1] - 8), 3: (ARSENAL_AT[0] + 24, ARSENAL_AT[1] - 8),
    4: (ADM_AT[0] + 7, ADM_AT[1] - 42), 5: (ADM_AT[0] + 164, ADM_AT[1] - 8), 8: (ADM_AT[0] + 326, ADM_AT[1] - 8),
    9: (766, 614), 10: (944, 150), 11: (1443, 150), 12: (604, 766), 13: (1030, 380)}


def speckle(img, poly, colors, count, seed):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)
    r = random.Random(seed)
    xs = [p[0] for p in poly]
    ys = [p[1] for p in poly]
    px = img.load()
    mp = mask.load()
    for _ in range(count):
        x, y = r.randint(int(min(xs)), int(max(xs))), r.randint(int(min(ys)), int(max(ys)))
        if 0 <= x < img.width and 0 <= y < img.height and mp[x, y]:
            px[x, y] = r.choice(colors) + (255,)


def poly_mask(polys):
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    for poly in polys:
        d.polygon(poly, fill=255)
    return m


def lane_mask(extra=0):
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    for pts, width in STREETS:
        d.line(wobble(pts, 3, 14, seed=len(pts) + int(pts[0][0])), fill=255, width=width + extra, joint="curve")
    return m


def region_mask(polys):
    return poly_mask(polys)


def street_mask():
    """Every paved walking surface, as one mask (houses keep off it)."""
    m = np.array(lane_mask(8)) > 0
    for poly in list(PADS.values()) + [SQUARE]:
        m |= np.array(poly_mask([poly])) > 0
    m |= np.array(poly_mask([FLEET_FIELD, SEA_SOUTH, SEA_EAST])) > 0
    return Image.fromarray((m * 255).astype("uint8"))


def pack(blocked, region, rows, make, seed, x_range, gap=(0, 0, 3, 5)):
    """Fill a region row by row from the south up with sprites, wall to wall. make(r) returns a sprite
    (image), where in it the left wall starts and its wall width. Sprites do not overlap lanes or each other."""
    r = random.Random(seed)
    arr = blocked | (np.array(region) == 0)
    out = []
    for bottom in rows:
        x = x_range[0]
        while x < x_range[1]:
            if arr[bottom, x] or arr[bottom, min(W - 1, x + 12)]:
                x += 2
                continue
            sp, wall0, w = make(r)
            hgt = sp.height - 6
            y0 = max(0, bottom - hgt + 12)
            x0 = x - wall0
            if x + w + 1 < W and not arr[y0:bottom + 1, x - 1:x + w + 2].any():
                sp.info['kind'] = 'house'
                out.append((bottom, sp, x0))
                arr[y0:bottom + 1, x - 1:x + w + 1] = True
                x += w + r.choice(gap)
            else:
                x += 2
    return out


def make_red(r, floors=(1, 2, 2, 3), widths=(24, 28, 32, 36), kinds=("tile", "tile", "stepped", "flat")):
    fl = r.choice(floors)
    w = r.choice(widths)
    kind = r.choice(kinds)
    feat = set(r.sample(["banner", "stair", "awning", "balcony"], r.choice([0, 1, 1, 2]))) if fl > 1 else set()
    spec = dict(x=0, bottom=0, w=w, floors=fl, roof=kind, wall=r.choice(REDS + REDS + ["obsidian"]),
                seed=r.randrange(10 ** 6), feat=feat)
    sp = house(spec)
    d = ImageDraw.Draw(sp)
    if fl > 1 and r.random() < .35:                       # a black mourning banner from the roof edge
        black_banner(d, M + r.randint(2, max(2, w - 9)), sp.height - fl * FH + 3, min(14, fl * FH - 24), 5)
    if r.random() < .35:
        poster(d, M + r.randint(2, max(2, w - 10)), sp.height - 15 if fl == 1 else sp.height - FH - 12)
    return sp, M, w


# ---------- paving ----------
# Paving colours: Breecia's red stone (the chosen look).

PALETTES = {
    "emerald": dict(stone=[(46, 132, 100), (40, 122, 92), (54, 142, 108), (36, 112, 86)], joint=(22, 72, 56),
                    kerb=(168, 206, 182), kerb_dark=(16, 52, 40), inlay=(228, 214, 170), worn=(118, 196, 150)),
    "red": dict(stone=[(152, 108, 100), (142, 98, 92), (162, 118, 108), (132, 90, 84)], joint=(92, 62, 60),
                kerb=(200, 162, 146), kerb_dark=(66, 44, 46), inlay=(228, 204, 170), worn=(190, 150, 132)),
}


def pattern(kind, pal, dim=1.0, seed=0):
    """A full-canvas paving texture: 'bond' (running-bond bricks), 'slab' (square flags) or 'diamond'."""
    ys, xs = np.mgrid[0:H, 0:W].astype(np.int64)
    st = np.array([[int(c * dim) for c in col] for col in pal["stone"]], dtype=np.uint8)
    jc = np.array([int(c * dim) for c in pal["joint"]], dtype=np.uint8)
    if kind == "bond":
        row = ys // 5
        off = (row % 2) * 6
        col = (xs + off) // 12
        joint = (ys % 5 == 0) | ((xs + off) % 12 == 0)
    elif kind == "slab":
        col, row = xs // 16, ys // 16
        joint = (ys % 16 == 0) | (xs % 16 == 0)
    else:
        col, row = (xs + ys) // 9, (xs - ys + 3000) // 9
        joint = ((xs + ys) % 9 == 0) | ((xs - ys + 3000) % 9 == 0)
    h = (col * 73 + row * 151 + col * row * 7 + seed) % 11
    idx = np.where(h < 4, 0, np.where(h < 7, 1, np.where(h < 9, 2, 3)))
    out = st[idx].astype(np.int64)
    rs = np.random.RandomState(seed + 5)
    dark = rs.rand(H, W) < .05
    out[dark & ~joint] = out[dark & ~joint] * 85 // 100
    out[joint] = jc
    return out.astype(np.uint8)


def erode(mask, px):
    return mask.filter(ImageFilter.MinFilter(2 * px + 1))


def dilate(mask, px):
    return mask.filter(ImageFilter.MaxFilter(2 * px + 1))


def pave(arr, mask, kind, pal, dim=1.0, seed=0, kerb=True, inlay=False):
    """Paint a paving texture into arr over a mask (L image), with kerbs and an optional inlaid border line."""
    m = np.array(mask) > 0
    arr[m] = pattern(kind, pal, dim, seed)[m]
    if kerb:
        inner = np.array(erode(mask, 2)) > 0
        outer = np.array(dilate(mask, 2)) > 0
        edge = m & ~inner
        arr[edge] = np.array([int(c * dim) for c in pal["kerb"]], dtype=np.uint8)
        arr[outer & ~m] = np.array([int(c * dim) for c in pal["kerb_dark"]], dtype=np.uint8)
    if inlay:
        a = np.array(erode(mask, 6)) > 0
        b = np.array(erode(mask, 8)) > 0
        arr[a & ~b] = np.array(pal["inlay"], dtype=np.uint8)


def worn_paths(arr, mask, paths, pal, seed):
    """Lighter, scuffed strips where people walk: along the main lanes and the route."""
    wm = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(wm)
    for pts, width in paths:
        d.line(pts, fill=255, width=width, joint="curve")
    w = (np.array(wm) > 0) & (np.array(mask) > 0)
    rs = np.random.RandomState(seed)
    w &= rs.rand(H, W) < .55
    col = np.array(pal["worn"], dtype=np.int64)
    arr[w] = (arr[w].astype(np.int64) * 60 + col * 40) // 100


def berth_ground(d):
    """The fleet berths, drawn on the paving: a hazard-striped pad under every ship, fuel pipes with
    couplings along the front of each row."""
    for x, base, kind in BERTHS:
        L = SIZES[kind]
        px0, py0, px1, py1 = x - 8, base - 13, x + L + 8, base + 3
        d.rectangle((px0, py0, px1, py1), fill=PAD, outline=PAD_EDGE)
        for xx in range(px0 + 2, px1 - 4, 8):                              # hazard stripes along the pad edge
            d.rectangle((xx, py0 + 1, xx + 3, py0 + 2), fill=HAZARD)
            d.rectangle((xx, py1 - 2, xx + 3, py1 - 1), fill=HAZARD)
        for yy in (py0 + 1, py1 - 6):                                      # corner marks
            d.line((px0 + 1, yy, px0 + 1, yy + 5), fill=HAZARD, width=2)
            d.line((px1 - 2, yy, px1 - 2, yy + 5), fill=HAZARD, width=2)
    for y in sorted({b + PIPE_DY for _, b, _ in BERTHS}):                  # fuel pipes
        d.line((28, y + 1, 424, y + 1), fill=INK, width=4)
        d.line((28, y, 424, y), fill=STEEL_DARK, width=2)
        d.line((28, y - 1, 424, y - 1), fill=STEEL)
        for x in range(60, 424, 56):
            d.rectangle((x, y - 3, x + 3, y + 3), fill=SHIP_OR, outline=INK)


def building_berths(d):
    """Three dry building berths on land: a concrete bed with two rail lines, sleepers, and a stop block
    at the east end. The hulls on them are built from the stern, then rolled out on the rails."""
    for y in (604, 690, 778):
        d.rectangle((758, y - 30, 1030, y + 30), fill=(84, 72, 76), outline=INK)
        for x in range(762, 1028, 10):
            d.line((x, y - 29, x, y + 29), fill=(70, 58, 62))
        for ry in (y - 26, y + 26):
            d.line((758, ry, 1030, ry), fill=INK, width=4)
            d.line((758, ry, 1030, ry), fill=STEEL_DARK, width=2)
            d.line((758, ry - 1, 1030, ry - 1), fill=STEEL)
        d.rectangle((1020, y - 30, 1030, y + 30), fill=OBSIDIAN, outline=INK)     # stop block
        for yy in range(y - 28, y + 28, 8):
            d.rectangle((1022, yy, 1028, yy + 3), fill=HAZARD)


def ground(img, pal_name="red"):
    pal = PALETTES[pal_name]
    em = PALETTES["emerald"]
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, W, H), fill=ASH_DARK)
    d.polygon(TOWN, fill=TOWN_FLOOR)
    speckle(img, TOWN, ((100, 72, 70), (136, 104, 98), (96, 68, 66), (146, 112, 104)), 22000, 2)
    # water: the sea to the east and south
    for poly in (SEA_EAST, SEA_SOUTH):
        d.polygon(poly, fill=SEA)
    r = random.Random(3)
    for poly in (SEA_EAST, SEA_SOUTH):
        speckle(img, poly, (SEA_DARK, SEA_DARK, SHALLOW, (70, 98, 108)), 5200, 4)
    for _ in range(140):
        x, y = r.randint(30, W - 10), r.randint(816, 892)
        d.line((x, y, x + r.randint(5, 12), y), fill=SHALLOW)
    for _ in range(90):
        x, y = r.randint(1060, W - 10), r.randint(520, 892)
        d.line((x, y, x + r.randint(5, 12), y), fill=SHALLOW)
    d.line([(1040, 806), (1040, 526)] + COAST, fill=FOAM, width=2)
    # paving
    arr = np.array(img.convert("RGB"))
    water = poly_mask([SEA_SOUTH, SEA_EAST])
    water_np = np.array(water) > 0
    quay = np.array(dilate(water, 13)) > 0
    quay &= np.array(poly_mask([TOWN])) > 0
    quay &= ~water_np
    quay &= ~(np.array(poly_mask([SLIP_ZONE])) > 0)
    lanes = lane_mask()
    lanes_np = np.array(lanes) > 0
    lanes_np &= ~water_np
    pave(arr, Image.fromarray((lanes_np | quay) .astype("uint8") * 255), "bond", pal, 1.0, 1)
    for k, poly in enumerate(PADS.values()):
        pave(arr, poly_mask([poly]), "slab", pal, 1.0, 10 + k, inlay=True)
    pave(arr, poly_mask([SQUARE]), "diamond", em, 1.0, 20, inlay=True)
    pave(arr, poly_mask([FLEET_FIELD]), "slab", pal, .74, 60, kerb=True)
    pave(arr, poly_mask([CRANE_YARD]), "bond", pal, .72, 30, kerb=False)
    pave(arr, poly_mask([SLIP_ZONE]), "slab", pal, .78, 40, kerb=False)
    img.paste(Image.fromarray(arr), (0, 0))
    d = ImageDraw.Draw(img)
    # worn strips along the lanes (red) and across the square (emerald)
    arr = np.array(img.convert("RGB"))
    sq = np.array(poly_mask([SQUARE])) > 0
    paved = (lanes_np | quay) & ~sq
    paths = [(wobble(pts, 3, 14, seed=len(pts) + int(pts[0][0])), max(4, w // 2)) for pts, w in STREETS]
    worn_paths(arr, Image.fromarray((paved * 255).astype("uint8")), paths, pal, 5)
    sq_paths = [([(440, 300), (520, 380), (630, 470), (630, 520)], 12), ([(630, 470), (780, 400), (876, 330)], 10)]
    worn_paths(arr, Image.fromarray((sq * 255).astype("uint8")), sq_paths, em, 5)
    img.paste(Image.fromarray(arr), (0, 0))
    d = ImageDraw.Draw(img)
    # inlaid lines: pad rings and the letter H, the square's compass star
    for k, poly in enumerate(PADS.values()):
        xs = [p[0] for p in poly]
        ys = [p[1] for p in poly]
        cx, cy = (min(xs) + max(xs)) // 2, (min(ys) + max(ys)) // 2
        d.ellipse((cx - 22, cy - 22, cx + 22, cy + 22), outline=pal["inlay"], width=2)
        d.ellipse((cx - 30, cy - 30, cx + 30, cy + 30), outline=pal["inlay"])
        d.line((cx - 8, cy - 10, cx - 8, cy + 10), fill=pal["inlay"], width=3)
        d.line((cx + 8, cy - 10, cx + 8, cy + 10), fill=pal["inlay"], width=3)
        d.line((cx - 8, cy, cx + 8, cy), fill=pal["inlay"], width=3)
    cx, cy = 654, 386
    for rr in (30, 62, 96):
        d.ellipse((cx - rr, cy - rr * .62, cx + rr, cy + rr * .62), outline=em["inlay"], width=2)
    for a in range(0, 360, 45):
        ex, ey = cx + math.cos(math.radians(a)) * 132, cy + math.sin(math.radians(a)) * 82
        d.line((cx, cy, ex, ey), fill=em["inlay"], width=1)
    d.polygon([(cx, cy - 26), (cx + 7, cy - 7), (cx + 26, cy), (cx + 7, cy + 7), (cx, cy + 26), (cx - 7, cy + 7), (cx - 26, cy),
               (cx - 7, cy - 7)], fill=em["inlay"], outline=em["kerb_dark"])
    # crane yard rails and sleepers
    for rx in ((461, 543), (631, 713)):
        top = 552 if rx[0] < 500 else 560
        for y in range(top, 770, 6):
            d.line((rx[0] - 3, y, rx[1] + 3, y), fill=WOOD_DARK)
        for x in rx:
            d.line((x, top, x, 770), fill=STEEL_DARK, width=3)
            d.line((x - 1, top, x - 1, 770), fill=STEEL)
    building_berths(d)
    berth_ground(d)
    # the civil cargo quay on the south shore: a stone apron with a kerb, bollards and a crate yard
    d.rectangle((596, 806, 770, 828), fill=QUAY, outline=INK)
    for x in range(600, 768, 12):
        d.line((x, 807, x, 827), fill=QUAY_LINE)
    d.line((596, 826, 770, 826), fill=QUAY_DARK, width=2)
    # the great dock
    x0, y0, x1, y1 = DD
    ix0, iy0, ix1, iy1 = DD_IN
    d.rectangle((x0 - 3, y0 - 3, x1 + 3, y1 + 3), fill=INK)
    arr = np.array(img.convert("RGB"))
    rim = np.zeros((H, W), bool)
    rim[y0:y1 + 1, x0:x1 + 1] = True
    rim[iy0:iy1 + 1, ix0:ix1 + 1] = False
    rim_m = Image.fromarray((rim * 255).astype("uint8"))
    pave(arr, rim_m, "bond", pal, 1.0, 50, kerb=False)
    img.paste(Image.fromarray(arr), (0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle(DD_IN, fill=INK)
    d.rectangle((ix0 + 1, iy0 + 1, ix1 - 1, DD_FLOOR_Y), fill=(104, 78, 78))     # north wall face
    for yy in range(iy0 + 4, DD_FLOOR_Y, 8):
        d.line((ix0 + 1, yy, ix1 - 1, yy), fill=(88, 64, 66))
        for xx in range(ix0 + (yy // 8 % 2) * 8, ix1, 16):
            d.line((xx, yy, xx, yy + 8), fill=(88, 64, 66))
    for lx in (941, 1440):                                                         # ladders down the north wall
        d.rectangle((lx - 3, 128, lx + 8, 139), fill=INK)
        ladder_v(d, lx, 141, DD_FLOOR_Y + 3)
    d.rectangle((ix0 + 1, DD_FLOOR_Y, ix1 - 1, iy1 - 1), fill=BASIN)              # cradle floor: dry concrete
    for xx in range(ix0 + 4, ix1, 18):
        d.line((xx, DD_FLOOR_Y + 1, xx, iy1 - 2), fill=(58, 48, 56))
    for yy in range(DD_FLOOR_Y + 6, iy1 - 2, 14):
        d.line((ix0 + 1, yy, ix1 - 1, yy), fill=(58, 48, 56))
    for k in range(7):                                                             # oil stains on the floor
        px, py = 960 + k * 36, 358 + (k * 17) % 30
        d.ellipse((px, py, px + 18, py + 5), fill=(52, 44, 52))
    d.rectangle((ix0 + 1, DD_FLOOR_Y, ix1 - 1, DD_FLOOR_Y + 3), fill=(40, 34, 42))
    d.line((ix0 + 1, 396, ix1 - 1, 396), fill=(40, 34, 42), width=2)
    d.rectangle((ix0 + 1, iy0 + 1, ix0 + 6, iy1 - 1), fill=(84, 62, 64))
    d.rectangle((ix1 - 6, iy0 + 1, ix1 - 1, iy1 - 1), fill=(84, 62, 64))
    d.rectangle((ix0 + 1, iy0 + 1, ix1 - 1, iy0 + 4), fill=(60, 44, 48))
    # the cradle pad under the flagship: a raised steel pad with hazard edges and two rails along the pit
    d.rectangle((946, 336, 1444, 358), fill=PAD, outline=PAD_EDGE)
    for xx in range(950, 1440, 8):
        d.rectangle((xx, 337, xx + 3, 338), fill=HAZARD)
        d.rectangle((xx, 355, xx + 3, 356), fill=HAZARD)
    for yy in (346, 349):
        d.line((946, yy, 1444, yy), fill=STEEL_DARK)
    # hangar doors on the east end of the pit, two leaves
    d.rectangle((1452, 150, 1462, 400), fill=(96, 98, 112), outline=INK)
    d.line((1452, 275, 1462, 275), fill=INK, width=2)
    for yy in range(152, 398, 10):
        d.line((1454, yy, 1460, yy), fill=(82, 84, 98))
    for yy in list(range(156, 190, 6)) + list(range(250, 300, 6)) + list(range(360, 396, 6)):
        d.rectangle((1452, yy, 1455, yy + 2), fill=HAZARD)
    for xx in range(944, 1450, 14):
        d.line((xx, 138, xx, 142), fill=INK)
        d.line((xx, 402, xx, 406), fill=INK)
    d.line((938, 139, 1452, 139), fill=INK)
    d.line((938, 401, 1452, 401), fill=INK)
    return street_mask()


def under(sp):
    """Mark a sprite that lies flat on the ground (a ship on its cradle): it is drawn before everything
    that stands on the map, so people and props are never hidden behind it."""
    sp.info["under"] = True
    return sp


def sprites_and_props(arr_blocked):
    """Everything with a height: buildings, cranes, ships, props, people.
    Returns a list of (bottom, sprite, x) and the blocked mask."""
    S = []

    def put(sp, x, bottom):
        if sp is not None:
            S.append((int(bottom), sp, int(x)))

    put(admiralty(), ADM_AT[0] - 4, ADM_AT[1])
    put(under(flagship()), FLAG_AT[0], FLAG_AT[1])
    tw = tower()
    put(tw, TOWER_AT[0], TOWER_AT[1])
    ars = make_red(random.Random(7), (2,), (36,), ("tile",))[0]
    put(ars, ARSENAL_AT[0] - M, ARSENAL_AT[1])
    # --- landing pads: the Lasta, parked escorts on cradles, fuel and freight
    put(lasta(), 36, 140)
    for px, py, seed in ((250, 140, 22), (48, 276, 21)):
        put(space_ship_side(SIZES["escort"], "escort", seed), px - 10, py)      # parked escorts, 90 px long
    for x, y in ((100, 188), (240, 270), (284, 268)):
        pass
    for x, y in ((30, 148), (202, 146), (404, 146), (232, 146), (30, 284), (310, 284), (240, 214), (300, 214)):
        put(barrel(RUST if x % 3 else TAR), x, y)
    for x, y in ((250, 262), (270, 262), (206, 282)):
        put(crate(), x, y)
    for x, y in ((218, 58), (218, 140), (218, 240), (14, 164), (420, 164), (420, 296), (100, 296), (330, 296)):
        put(lamp(), x, y)
    for x, y in ((120, 160), (330, 160), (60, 296)):
        put(bollard(), x, y)
    # --- the fleet: Breecian spaceships on landing legs in the fleet berths
    for k, (x, base, kind) in enumerate(BERTHS):
        put(space_ship_side(SIZES[kind], kind, 30 + k), x - 10, base)
    for x, base, h in ((312, 548, 84), (204, 662, 64), (402, 662, 64), (170, 764, 60), (350, 764, 60)):    # gantry towers beside the ships
        put(gantry_tower(h), x, base + 2)
    for x, base in ((388, 764), (410, 764)):
        put(fuel_tank(), x, base + 4)
    for x, y in ((24, 566), (24, 680), (412, 566)):
        put(barrel(RUST if x % 3 else TAR), x, y)
    for x, y in ((150, 572), (380, 690), (150, 690)):
        put(crate(), x, y)
    for x, y in ((26, 436), (226, 436), (424, 436), (26, 770), (230, 770), (424, 770)):
        put(lamp(), x, y)
    for x, y in ((440, 470), (440, 560), (440, 650), (440, 740)):
        put(bollard(), x, y)
    # --- the square: statue, fountain, benches, trees in planters, notice board, flags, lamps
    put(statue_gregorio(), 634, 336)
    put(fountain(), 454, 430)
    put(fountain(), 802, 430)
    for x, y in ((470, 296), (520, 296), (760, 296), (810, 296), (480, 500), (530, 500), (730, 500), (790, 500), (590, 470),
                 (700, 470), (452, 360), (838, 360)):
        put(bench(), x, y)
    for i, (x, y) in enumerate(((452, 282), (850, 282), (452, 504), (850, 504), (560, 330), (730, 330), (560, 440), (740, 440),
                                (620, 500), (670, 500))):
        put(tree_planter(i), x, y)
    put(notice_board(), 832, 330)
    for x in (572, 612, 700, 742):
        put(black_flagpole(40), x, 266)
    for x, y in ((446, 298), (866, 298), (446, 508), (866, 504), (500, 400), (808, 396), (590, 300), (710, 300), (590, 440), (720, 440)):
        put(lamp(), x, y)
    # --- crane yard
    put(gantry(1), 450, 640)
    put(gantry(3, load=False), 450, 770)
    put(gantry(2), 620, 700)
    put(jib_crane(), 690, 792)
    put(jib_crane(flip=True, big=True), 400, 794)
    # --- building berths: the northern hull is the skeleton you can walk through
    put(under(ship_frame(1, 2)), SKELETON_AT[0], SKELETON_AT[1])
    put(under(ship_frame(0, 1)), 770, 719)
    put(under(ship_frame(2, 3)), 770, 807)
    # --- the civil harbour: ferry, cargo and fishing boats, rowing boats, a cargo quay with crates
    put(ferry(), 1066, 846)
    put(fishing_boat(1), 1150, 744)
    put(fishing_boat(2), 1196, 610)
    put(cargo_boat(1), 1090, 650)
    put(cargo_boat(2), 650, 892)
    put(fishing_boat(3), 300, 862)
    put(fishing_boat(4), 70, 868)
    put(fishing_boat(5), 1070, 560)
    put(cargo_boat(3), 1300, 720)
    put(ferry(), 1340, 840)
    put(fishing_boat(6), 1260, 600)
    put(fishing_boat(7), 1400, 770)
    put(fishing_boat(8), 1380, 580)
    put(cargo_boat(4), 1190, 740)
    put(fishing_boat(9), 1460, 650)
    put(fishing_boat(10), 1440, 880)
    for x, y in ((420, 846), (880, 852), (980, 876), (1210, 560), (500, 850), (190, 850), (780, 866), (1020, 884), (1120, 800), (1280, 540), (1330, 660), (1420, 700), (1250, 880), (1190, 760), (1470, 560)):
        put(rowboat(RUST if (x // 7) % 2 else (70, 66, 80)), x, y)
    put(barge(3), 190, 880)
    put(barge(1), 440, 826)
    put(barge(2), 850, 822)
    for x, y in ((612, 824), (628, 824), (650, 824), (700, 824), (722, 824), (744, 824)):
        put(crate(), x, y)
    for x, y in ((668, 824), (684, 824), (758, 824)):
        put(barrel(), x, y)
    for x in (600, 764):
        put(bollard(), x, 828)
    blocked = arr_blocked.copy()

    def block(x, y, w, h):
        blocked[max(0, y):y + h, max(0, x):x + w] = True
    block(ADM_AT[0] - 8, ADM_AT[1] - 222, 344, 226)
    block(DD[0] - 6, DD[1] - 8, 558, DD[3] - DD[1] + 10)
    block(756, 500, 300, 310)
    block(24, 426, 402, 352)
    block(1070, 0, 120, 112)
    block(TOWER_AT[0] - 4, TOWER_AT[1] - 98, 52, 100)
    block(ARSENAL_AT[0] - 6, ARSENAL_AT[1] - ars.height + 8, 56, ars.height)
    yard_blocked = blocked.copy()
    for rx in (461, 543, 631, 713):
        yard_blocked[540:790, rx - 7:rx + 8] = True
    for bx, by in ((450, 640), (450, 770), (620, 700)):
        yard_blocked[by - 24:by + 2, bx:bx + 104] = True
    arsenal = region_mask([[(14, 308), (430, 306), (430, 402), (14, 404)]])
    barracks = region_mask([[(446, 24), (542, 24), (544, 170), (446, 170)]])
    dock_n = region_mask([[(926, 20), (1460, 20), (1460, 112), (926, 112)]])
    dock_s = region_mask([[(924, 428), (1456, 428), (1456, 466), (1320, 480), (1180, 490), (1050, 516), (924, 516)]])
    yard = region_mask([CRANE_YARD])
    small = lambda r: make_red(r, (1,), (18, 20, 24), ("tile", "flat"))
    tasks = (
        (arsenal, range(400, 310, -2), lambda r: make_red(r, (1, 2), (26, 32, 36), ("tile", "flat", "stepped")), 12, (16, 426)),
        (barracks, range(168, 28, -2), lambda r: make_red(r, (2, 3), (22, 26), ("tile", "stepped")), 13, (448, 540)),
        (dock_n, range(110, 26, -2), lambda r: make_red(r, (1, 2), (28, 34, 40), ("flat", "tile")), 15, (928, 1450)),
        (dock_s, range(514, 432, -2), lambda r: make_red(r, (1, 2), (30, 36, 44), ("flat", "tile", "stepped")), 16, (926, 1450)),
        (arsenal, range(400, 310, -2), small, 21, (16, 426)),
    )
    for region, rows, make, seed, xr in tasks:
        for bottom, sp, x in pack(blocked, region, rows, make, seed, xr):
            put(sp, x, bottom)
            blocked[max(0, bottom - sp.height + 12):bottom + 1, x:x + sp.width] = True
    junk = [lambda r: crate(), lambda r: barrel(), lambda r: barrel(TAR), lambda r: rope_coil(), lambda r: timber_pile(r.randrange(99)),
            lambda r: obsidian_block(r.randrange(99)), lambda r: stall(r.choice((FLAG, WHITE_D)))]
    for bottom, sp, x in scatter(blocked, region_mask([[(446, 172), (544, 172), (548, 254), (446, 254)]]), 16, 43, junk):
        put(sp, x, bottom)
    for bottom, sp, x in scatter(blocked, region_mask([[(930, 424), (1450, 424), (1450, 462), (1320, 476), (1180, 486), (1050, 520), (930, 520)]]), 12, 42, junk):
        put(sp, x, bottom)
    for bottom, sp, x in scatter(blocked, region_mask([[(14, 300), (430, 300), (430, 404), (14, 404)]]), 16, 44, junk):
        put(sp, x, bottom)
    # crane yard: stacks of plates wherever there is room
    for bottom, sp, x in pack(yard_blocked, yard, range(770, 540, -3), lambda r: (plate_stack(r.randrange(10 ** 6)), 2, 30), 31,
                              (440, 744), gap=(4, 8, 12, 18)):
        put(sp, x, bottom)
    for x, y in ((500, 660), (610, 700), (676, 710), (520, 770), (644, 766), (480, 600)):
        put(crate(), x, y)
    for x, y in ((470, 700), (640, 706), (730, 772)):
        put(rope_coil(), x, y)
    put(capstan(), 742, 704)
    put(lamp(), 592, 600)
    put(lamp(), 592, 760)
    # building berth props
    for x, y in ((774, 552), (1000, 750), (1002, 656), (1000, 566), (1014, 800), (770, 650)):
        put(timber_pile(x), x, y)
    for x, y in ((800, 586), (790, 800), (990, 802)):
        put(barrel(TAR), x, y)
    put(lamp(), 760, 640)
    put(lamp(), 760, 740)
    # dry dock: a crane on the north rim, bollards along both rims, lamps, a winch
    put(jib_crane(big=True), 1060, 140)
    for x in range(990, 1440, 36):
        put(bollard(), x, 142)
    for x in range(976, 1440, 42):
        put(bollard(), x, 415)
    put(capstan(), 1190, 146)
    for x in (1000, 1180, 1330, 1470 - 40):                                       # gantry towers beside the flagship
        put(gantry_tower(112), x, 378)
    for x in range(1000, 1440, 38):                                                # timber shores leaning on the hull
        sp, dd = canvas(26, 24)
        dd.line((3, 22, 20, 3), fill=INK, width=4)
        dd.line((3, 22, 20, 3), fill=WOOD_LIGHT, width=2)
        dd.rectangle((0, 20, 12, 23), fill=WOOD_DARK, outline=INK)
        put(sp, x, 372)
    put(lamp(), 1210, 148)
    put(lamp(), 1000, 114)
    put(lamp(), 1230, 114)
    put(lamp(), 1430, 148)
    put(lamp(), 1400, 114)
    put(capstan(), 1380, 146)
    put(timber_pile(5), 1300, 418)
    put(timber_pile(6), 1400, 418)
    put(rope_coil(), 1250, 418)
    put(timber_pile(3), 1176, 416)
    put(timber_pile(4), 960, 418)
    put(rope_coil(), 1040, 418)
    return S, {}, blocked


def scatter(blocked, region, count, seed, makers, xr=None, yr=None):
    """Fill leftover open ground with small props: each is dropped at a random free spot of a region."""
    r = random.Random(seed)
    arr = blocked | (np.array(region) == 0)
    out = []
    ys, xs = np.nonzero(np.array(region))
    for _ in range(count * 6):
        if len(out) >= count:
            break
        i = r.randrange(len(xs))
        x, y = int(xs[i]), int(ys[i])
        sp = r.choice(makers)(r)
        if y - sp.height + 6 < 0 or x + sp.width + 2 >= W:
            continue
        if not arr[max(0, y - sp.height + 8):y + 2, x - 2:x + sp.width + 2].any():
            out.append((y, sp, x))
            arr[max(0, y - sp.height + 8):y + 2, x - 2:x + sp.width + 2] = True
    return out


PARTY = ("player_blue.png", "smokva/donat.png", "skamp/opto.png", "phoenix/malko.png", "phoenix/olgra.png")


KEY = []                         # (sprite, x, bottom) of the figures drawn on top of everything


def people(S):
    """People: the party of five, Bojko, the hackers, sentries and soldiers."""
    def put(sp, x, bottom):
        if sp is not None:
            S.append((int(bottom), sp, int(x)))

    # the figures the sheet points at (party, Bojko, hackers, the newspaper seller) are drawn last, on top of
    # every building, crane and stack, so none is ever hidden
    KEY.clear()
    for k, path in enumerate(PARTY):
        KEY.append((load_sprite(ROOT / "assets/art" / path), PARTY_AT[0] + k * 22, PARTY_AT[1]))
    KEY.append((sprite_crop("phoenix/bojko.png"), BOJKO_AT[0], BOJKO_AT[1]))
    for (_, x, y), sp in zip(HACKERS, hacker_sprites()):
        KEY.append((sp, x, y))
    sent = sentry_sprites()
    spots = [(690, 262), (766, 262), (600, 262), (832, 262), (888, 246), (876, 306), (954, 146), (1140, 146), (1300, 146), (1420, 146), (1330, 412), (1060, 412),
            (1200, 412), (300, 172), (420, 190), (560, 250), (900, 520), (434, 640), (360, 296), (180, 296), (110, 408), (300, 408)]
    for k, (x, y) in enumerate(spots):
        put(sent[k % 3], x, y)
    KEY.append((newspaper_seller(), 366, 161))
    for k, (x, y) in enumerate(((60, 560), (180, 560), (270, 560), (330, 562), (80, 674), (150, 676), (260, 674), (360, 676),
                                (30, 570), (100, 776), (290, 776), (60, 616))):       # crews and sentries at the berths
        put(sent[k % 3] if k % 2 == 0 else townsfolk(2000 + k), x, y)
    for k, (x, y) in enumerate(((60, 296), (260, 172), (380, 172), (150, 408), (620, 380), (680, 350), (730, 440), (520, 420), (500, 350), (560, 380), (580, 420), (700, 390), (760, 360), (780, 470), (610, 470), (690, 450), (510, 470), (840, 470),
                                (480, 560), (600, 730), (680, 740), (860, 600), (830, 700), (1000, 440))):
        put(townsfolk(1000 + k), x, y)
    return S


def draw_sprites(img, S):
    S.sort(key=lambda s: (0 if s[1].info.get("under") else 1, s[0], s[2]))
    chimneys, fires = [], []
    for bottom, sp, x in S:
        if sp.width < 40 and bottom < 806:
            shadow(img, x + 3, bottom - 3, x + sp.width + 3, bottom + 3)
        top = int(bottom - sp.height + 1)
        img.alpha_composite(sp, (x, top))
        if "chimney" in sp.info:
            cx, cy = sp.info["chimney"]
            chimneys.append((x + cx, top + cy))
        if "fire" in sp.info:
            fx, fy = sp.info["fire"]
            fires.append((x + fx, top + fy))
    return chimneys, fires


def smoke(img, chimneys):
    sm = Image.new("RGBA", img.size)
    d = ImageDraw.Draw(sm)
    r = random.Random(23)
    for cx, cy in chimneys:
        if r.random() < .5:
            for k in range(5, -1, -1):
                rr = 2 + k
                px, py = cx + k * 4, cy - k * 5
                d.ellipse((px - rr, py - rr, px + rr, py + rr), fill=(226, 222, 226, 200 - k * 28), outline=(120, 110, 120, 150 - k * 20))
    img.alpha_composite(sm)


def glow(img, fires):
    g = Image.new("RGBA", img.size)
    d = ImageDraw.Draw(g)
    for x, y in fires:
        d.ellipse((x - 14, y - 14, x + 14, y + 14), fill=(255, 190, 96, 40))
        d.ellipse((x - 6, y - 6, x + 6, y + 6), fill=(255, 210, 120, 90))
    img.alpha_composite(g)


def overlays(img):
    """Pennants over the lanes and the square."""
    d = ImageDraw.Draw(img)
    for y, xa, xb in ((150, 40, 400), (284, 450, 866), (770, 460, 740), (412, 30, 420)):
        n = (xb - xa) // 14
        d.line([(xa + i * 14, y - 22 + math.sin(i / n * math.pi) * 3) for i in range(n + 1)], fill=(60, 52, 58))
        for i in range(n):
            x = xa + i * 14 + 5
            yy = y - 20 + math.sin(i / n * math.pi) * 3
            c = FLAG if i % 3 == 0 else WHITE if i % 3 == 1 else MOURN
            d.polygon([(x, yy), (x + 6, yy), (x + 3, yy + 7)], fill=c, outline=INK)


def route_overlay(img):
    d = ImageDraw.Draw(img)
    pts = [(150, 172), (300, 166), (418, 166), (436, 214), (440, 296), (500, 370), (580, 430), (630, 470), (630, 540), (610, 616),
           (586, 660), (586, 700), (640, 704), (720, 690), (745, 652), (772, 624), (880, 622), (900, 590), (900, 520),
           (900, 440), (900, 330), (910, 262), (926, 236), (928, 200), (928, 146), (944, 146), (944, 190), (944, 350),
           (960, 386), (1090, 388)]
    dashed(d, pts, (20, 60, 26), 7, 2, 6)
    dashed(d, pts, GREEN, 7, 2, 4)
    last, prev = pts[-1], pts[-2]
    a = math.atan2(last[1] - prev[1], last[0] - prev[0])
    tip = (last[0] + math.cos(a) * 13, last[1] + math.sin(a) * 13)
    d.polygon([tip, (last[0] + math.cos(a + 2.5) * 10, last[1] + math.sin(a + 2.5) * 10),
               (last[0] + math.cos(a - 2.5) * 10, last[1] + math.sin(a - 2.5) * 10)], fill=GREEN, outline=INK)


def red_lines(img):
    d = ImageDraw.Draw(img)
    back = [(440, 200), (490, 214), (530, 212), (561, 210)]                # the back stair lane to the Admiralty's west door
    dashed(d, back, WHITE, 5, 3, 5)
    dashed(d, back, ROUTE, 5, 3, 3)
    drain = [(604, 752), (640, 758), (700, 750), (760, 716), (840, 640), (900, 550), (960, 480), (1010, 440), (1034, 414), (1030, 392)]
    dashed(d, drain, WHITE, 3, 5, 4)                                       # service drain tunnel, underground
    dashed(d, drain, ROUTE, 3, 5, 2)
    d.rectangle((1022, 384, 1038, 394), fill=INK, outline=WHITE)           # the hatch in the cradle floor
    d.line((1024, 389, 1036, 389), fill=STEEL)
    d.rectangle((597, 746, 611, 756), fill=INK, outline=WHITE)             # the grate in the crane yard
    for x in range(599, 610, 3):
        d.line((x, 747, x, 755), fill=STEEL_DARK)


def key_figures(img):
    """Draw the party, Bojko, the hackers and the newspaper seller over everything else, each on a pale
    patch of ground so they read against dark stacks and rails."""
    for sp, x, bottom in KEY:
        shadow(img, x - 1, bottom - 4, x + sp.width + 1, bottom + 3)
        img.alpha_composite(sp, (x, int(bottom - sp.height + 1)))


def hacker_marks(img):
    d = ImageDraw.Draw(img)
    for k, (_, x, y) in enumerate(HACKERS):
        cx, cy = x + 6, y - 11
        d.ellipse((cx - 11, cy - 15, cx + 11, cy + 9), outline=HACKER_RING, width=2)
        t = f"H{k + 1}"
        d.rectangle((cx - 9, cy - 28, cx + 9, cy - 17), fill=INK, outline=HACKER_RING)
        d.text((cx - d.textlength(t, font=FONT) / 2, cy - 27), t, font=FONT, fill=WHITE)
    bx, by = BOJKO_AT
    d.ellipse((bx - 7, by - 38, bx + 31, by + 2), outline=GOLD, width=2)


def label_all(img):
    for text, x, y in (("LANDING PADS", 120, 24), ("THE LASTA", 120, 100), ("PARKED ESCORT", 318, 100), ("PARKED ESCORT", 116, 226),
                       ("CONTROL TOWER", 372, 203), ("NEWSPAPER SELLER", 372, 183), ("YOUR PARTY", 96, 182), ("ARSENAL", 190, 316), ("FLEET BERTHS", 372, 432),
                       ("THE SQUARE", 654, 392), ("ADMIRALTY (Bojko's HQ)", 720, 38), ("CRANE YARD", 590, 553),
                       ("BUILDING BERTHS", 860, 528), ("WALK-THROUGH SKELETON", 990, 630), ("GREAT DOCK: the flagship", 1195, 168),
                       ("BOJKO", 1114, 398), ("HANGAR DOORS", 1420, 424), ("CIVIL HARBOUR", 880, 866), ("CARGO QUAY", 560, 813), ("KALAFAT", 70, 4)):
        sign(img, x, y, text, bg=GOLD if text != "KALAFAT" else INK, fg=INK if text != "KALAFAT" else (236, 230, 214))


def exterior(pal_name="red"):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    sm = ground(img, pal_name)
    S, _, blocked = sprites_and_props(np.array(sm) > 0)
    S = people(S)
    chimneys, fires = draw_sprites(img, S)
    smoke(img, chimneys)
    glow(img, fires)
    overlays(img)
    red_lines(img)
    route_overlay(img)
    key_figures(img)
    hacker_marks(img)
    d = ImageDraw.Draw(img)
    for n in MARKERS_MAP:
        marker(d, MARKERS_MAP[n][0], MARKERS_MAP[n][1], n, 8)
    label_all(img)
    return img, S


# ======================================================================================
# levels sheet
# ======================================================================================

RF_A = (122, 72, 66)      # red stone floor tiles
RF_B = (110, 64, 60)
PLASTER = (214, 190, 158)
PLASTER_D = (186, 160, 130)
WOODFLOOR = (150, 104, 70)
WOODFLOOR_B = (138, 94, 62)
STONEFLOOR = (156, 146, 138)
STONEFLOOR_B = (142, 132, 126)


def pcanvas(w, h):
    img, d = canvas(w, h)
    d.rectangle((0, 0, w - 1, h - 1), fill=INK)
    return img, d


def tiles(d, b, ca, cb, step=8):
    x0, y0, x1, y1 = b
    for yy in range(y0, y1 + 1, step):
        for xx in range(x0, x1 + 1, step):
            c = ca if ((xx - x0) // step + (yy - y0) // step) % 2 == 0 else cb
            d.rectangle((xx, yy, min(x1, xx + step - 1), min(y1, yy + step - 1)), fill=c)


def planks(d, b, ca, cb, step=4):
    x0, y0, x1, y1 = b
    for k, yy in enumerate(range(y0, y1 + 1, step)):
        d.rectangle((x0, yy, x1, min(y1, yy + step - 1)), fill=ca if k % 2 else cb)
        d.line((x0, yy, x1, yy), fill=shade(cb, -22))


def wall(d, x0, y0, x1, y1):
    d.rectangle((x0, y0, x1, y1), fill=INK)


def gap(d, x0, y0, x1, y1, c=(120, 80, 60)):
    d.rectangle((x0, y0, x1, y1), fill=c)
    d.rectangle((x0, y0, x1, y1), outline=WHITE_D)


def stair(d, x, y, w, h, vertical=True):
    d.rectangle((x, y, x + w, y + h), fill=PLASTER_D, outline=INK)
    if vertical:
        for yy in range(y + 2, y + h, 3):
            d.line((x + 1, yy, x + w - 1, yy), fill=INK)
        d.polygon([(x + w // 2 - 2, y + 7), (x + w // 2 + 2, y + 7), (x + w // 2, y + 3)], fill=FLAG)
    else:
        for xx in range(x + 2, x + w, 3):
            d.line((xx, y + 1, xx, y + h - 1), fill=INK)
        d.polygon([(x + 7, y + h // 2 - 2), (x + 7, y + h // 2 + 2), (x + 3, y + h // 2)], fill=FLAG)


def table(d, x, y, w, h, c=WOOD):
    d.rectangle((x, y, x + w, y + h), fill=c, outline=INK)
    d.line((x + 1, y + 1, x + w - 1, y + 1), fill=shade(c, 30))


def chair(d, x, y):
    d.rectangle((x, y, x + 3, y + 3), fill=WOOD_DARK, outline=INK)


def frame_portrait(d, x, y, rng):
    d.rectangle((x, y, x + 7, y + 9), fill=WOOD_DARK, outline=INK)
    d.rectangle((x + 1, y + 1, x + 6, y + 8), fill=(86, 70, 78))
    d.ellipse((x + 2, y + 2, x + 5, y + 5), fill=(210, 160, 124))
    d.rectangle((x + 2, y + 6, x + 5, y + 8), fill=rng.choice((FLAG, OBSIDIAN, FLAG_D)))
    d.point((x + 3, y + 1), fill=rng.choice((WHITE, (150, 146, 140), (60, 40, 30))))


def hearth(d, x, y, w):
    d.rectangle((x, y, x + w, y + 7), fill=OBSIDIAN, outline=INK)
    d.rectangle((x + 3, y + 2, x + w - 3, y + 6), fill=LAVA)
    d.line((x + 5, y + 3, x + w - 5, y + 3), fill=LAVA_HOT)


def banner_h(d, x, y, n=9):
    d.rectangle((x, y, x + 4, y + n), fill=FLAG, outline=INK)
    d.rectangle((x + 1, y + 3, x + 3, y + 5), fill=WHITE)


def black_banner_h(d, x, y, n=9):
    d.rectangle((x, y, x + 4, y + n), fill=MOURN, outline=(80, 76, 90))


def window_plan(d, x, y, w=8, horizontal=True):
    if horizontal:
        d.rectangle((x, y, x + w, y + 2), fill=(150, 190, 214), outline=INK)
    else:
        d.rectangle((x, y, x + 2, y + w), fill=(150, 190, 214), outline=INK)


def admiralty_ground():
    img, d = pcanvas(160, 88)
    tiles(d, (3, 3, 156, 84), RF_A, RF_B)
    wall(d, 58, 56, 60, 84)                                        # entrance hall and the two side rooms
    wall(d, 100, 56, 102, 84)
    wall(d, 3, 56, 57, 58)
    wall(d, 103, 56, 156, 58)
    gap(d, 58, 62, 60, 74)
    gap(d, 100, 62, 102, 74)
    gap(d, 68, 56, 92, 58, RF_A)                                   # entrance hall opens into the great hall
    gap(d, 68, 83, 92, 87)                                         # front doors
    gap(d, 154, 64, 158, 78)                                       # east door
    for x in range(8, 150, 14):
        window_plan(d, x, 3, 6)
    hearth(d, 70, 4, 20)
    for x in (20, 134):
        banner_h(d, x, 12)
    black_banner_h(d, 6, 40)
    black_banner_h(d, 150, 40)
    table(d, 38, 28, 84, 8, WOOD_DARK)                             # the long officers' table
    for x in range(42, 120, 10):
        chair(d, x, 23)
        chair(d, x, 38)
    d.rectangle((6, 6, 30, 30), fill=PLASTER_D, outline=INK)
    stair(d, 6, 6, 24, 24)
    for x in range(8, 36, 8):                                      # weapon rack in the guardroom: swords and spears
        d.line((x + 4, 62, x + 4, 80), fill=STEEL)
    d.rectangle((6, 78, 54, 82), fill=WOOD, outline=INK)
    table(d, 108, 64, 14, 6)
    table(d, 130, 64, 14, 6)
    chair(d, 112, 72)
    chair(d, 134, 72)
    return img


def admiralty_first():
    img, d = pcanvas(160, 88)
    rng = random.Random(3)
    tiles(d, (3, 3, 156, 84), RF_A, RF_B)
    wall(d, 3, 22, 156, 24)                                        # north rooms behind the gallery
    wall(d, 3, 62, 156, 64)
    wall(d, 70, 3, 72, 22)
    gap(d, 30, 22, 44, 24, RF_A)
    gap(d, 100, 22, 114, 24, RF_A)
    gap(d, 3, 36, 5, 50)                                           # door 7 in the west wall
    table(d, 12, 8, 20, 6)
    table(d, 120, 8, 20, 6)
    chair(d, 16, 14)
    chair(d, 124, 14)
    d.rectangle((84, 6, 96, 16), fill=PLASTER_D, outline=INK)      # captain's chart chest
    for x in range(8, 150, 12):                                    # portraits of old captains on both long walls
        frame_portrait(d, x, 25, rng)
        if x % 24 == 8:
            frame_portrait(d, x + 6, 53, rng)
    d.rectangle((6, 38, 154, 48), fill=FLAG_D)                     # red runner with white edges
    d.line((6, 38, 154, 38), fill=WHITE)
    d.line((6, 48, 154, 48), fill=WHITE)
    for x in range(30, 140, 22):
        d.rectangle((x, 50, x + 8, 53), fill=WOOD, outline=INK)    # benches
    d.rectangle((72, 33, 82, 43), fill=OBS_MID, outline=INK)       # statue of the first admiral
    d.ellipse((74, 29, 80, 35), fill=OBSIDIAN, outline=INK)
    for x in (12, 140):
        black_banner_h(d, x, 40)
    stair(d, 6, 66, 22, 20)                                        # 10 up to the map room
    stair(d, 130, 66, 22, 20)                                      # 9 down to the officers' hall
    for x in range(40, 120, 16):
        window_plan(d, x, 84, 8)
    return img


def admiralty_second():
    img, d = pcanvas(160, 88)
    tiles(d, (3, 3, 156, 84), RF_A, RF_B)
    for x in range(8, 150, 26):                                    # wall charts on the north wall
        d.rectangle((x, 4, x + 20, 12), fill=PLASTER, outline=INK)
        d.line((x + 3, 9, x + 8, 6), fill=FLAG_D)
        d.line((x + 8, 6, x + 16, 8), fill=FLAG_D)
    d.ellipse((46, 24, 114, 66), fill=WOOD_DARK, outline=INK)      # the big round map table
    d.ellipse((50, 27, 110, 62), fill=PLASTER, outline=INK)
    d.polygon([(60, 40), (72, 32), (88, 36), (100, 46), (92, 56), (74, 54), (64, 50)], fill=(150, 86, 70), outline=INK)
    d.polygon([(70, 40), (80, 38), (84, 46), (74, 48)], fill=OBSIDIAN)
    for x, y in ((56, 44), (66, 58), (96, 34), (102, 52)):         # ship models
        d.rectangle((x, y, x + 5, y + 2), fill=FLAG, outline=INK)
    d.rectangle((8, 30, 24, 54), fill=WOOD_DARK, outline=INK)      # pigeon-hole shelves, east
    d.rectangle((136, 30, 152, 54), fill=WOOD_DARK, outline=INK)
    for yy in range(33, 54, 5):
        d.line((9, yy, 23, yy), fill=INK)
        d.line((137, yy, 151, yy), fill=INK)
    d.rectangle((68, 78, 92, 87), fill=PLASTER_D, outline=INK)     # bay window with the telescope
    d.line((76, 82, 86, 76), fill=STEEL, width=2)
    d.ellipse((74, 80, 78, 84), fill=STEEL_DARK, outline=INK)
    stair(d, 6, 62, 22, 22)
    d.rectangle((136, 4, 154, 22), fill=PLASTER_D, outline=INK)    # ladder to the clock works in the tower
    ladder_v(d, 142, 6, 21)
    for x in (34, 126):
        black_banner_h(d, x, 66)
    return img


def flight(d, x, y, steps, top_y, num):
    """A solid stair flight in the cut-through, rising to the right: 10 steps of 3 px, with a rail.
    The slab above it is opened so the flight reaches the floor over it."""
    for k in range(steps):
        d.rectangle((x + 3 * k, y - 3 * (k + 1) + 1, x + 3 * k + 3, y), fill=WOOD_LIGHT, outline=INK)
    d.rectangle((x - 1, top_y, x + 3 * steps + 2, top_y + 3), fill=PLASTER)
    d.line((x, y - 4, x + 3 * steps, y - 3 * steps - 4), fill=INK)
    for k in range(0, steps + 1, 3):
        d.line((x + 3 * k, y - 3 * k - 4, x + 3 * k, y - 3 * k), fill=INK)


def admiralty_section():
    """The Admiralty cut through from the side: ground floor (officers' hall), first floor (portrait
    gallery), second floor (map room) and the clock tower."""
    rng = random.Random(8)
    img, d = canvas(176, 170)
    base = 160
    FL = 30
    x0, x1 = 8, 166
    d.rectangle((0, base, 175, 169), fill=(96, 68, 64))
    for k in range(4):
        d.rectangle((x0 - 6 - k * 3, base - 3 + k * 3 - 3, x1 + 6 + k * 3, base - 1 + k * 3), fill=WHITE_D if k % 2 else WHITE, outline=INK)
    # shell: red stone walls, three floors of plaster interior
    top = base - 3 * FL - 4
    f1 = base - 2 * FL + 3                    # top of the first-floor interior
    f1s = f1 + 26                             # where you stand on the first floor
    f2 = base - 3 * FL + 3
    f2s = f2 + 26
    d.rectangle((x0, top, x1, base), fill=REDS[1], outline=INK)
    for f in range(3):
        y0 = base - (f + 1) * FL + 3
        d.rectangle((x0 + 6, y0, x1 - 6, y0 + FL - 4), fill=PLASTER, outline=INK)
        for xx in range(x0 + 10, x1 - 10, 12):
            d.line((xx, y0 + 1, xx, y0 + FL - 5), fill=(204, 180, 148))
        d.rectangle((x0 + 6, y0 + FL - 4, x1 - 6, y0 + FL - 1), fill=WOOD_DARK, outline=INK)   # floor slab
    # windows (dark) on the back wall of each floor
    for f in range(3):
        y0 = base - (f + 1) * FL + 8
        for xx in range(x0 + 30, x1 - 28, 30):
            d.rectangle((xx, y0, xx + 8, y0 + 12), fill=(80, 104, 130), outline=INK)
    # roof, clock tower
    d.polygon([(x0 - 3, top), (x0 + 10, top - 14), (x1 - 10, top - 14), (x1 + 3, top)], fill=OBSIDIAN, outline=INK)
    d.rectangle((66, top - 44, 108, top - 12), fill=REDS[2], outline=INK)
    d.rectangle((70, top - 40, 104, top - 14), fill=PLASTER, outline=INK)
    d.line((87, top - 38, 87, top - 16), fill=STEEL_DARK)                  # bell rope
    d.rectangle((82, top - 38, 92, top - 33), fill=STEEL, outline=INK)
    d.polygon([(63, top - 44), (87, top - 66), (111, top - 44)], fill=OBSIDIAN, outline=INK)
    d.line((87, top - 66, 87, top - 80), fill=INK, width=2)
    d.rectangle((88, top - 80, 100, top - 72), fill=MOURN, outline=INK)
    d.ellipse((78, top - 58, 96, top - 46), fill=WHITE, outline=INK)
    d.line((87, top - 52, 87, top - 57), fill=INK)
    d.line((87, top - 52, 92, top - 50), fill=INK)
    # ground floor: great hall with the long table, hearth, a sentry; doors 8 (front, left) and 11 (east, right)
    g0 = base - FL + 3
    gy = base - 5
    d.rectangle((x0, gy - 22, x0 + 6, gy), fill=PLASTER)                  # front doors, open in the wall
    d.rectangle((x1 - 6, gy - 22, x1, gy), fill=PLASTER)
    d.rectangle((24, gy - 20, 42, gy - 2), fill=OBSIDIAN, outline=INK)    # hearth
    d.rectangle((28, gy - 10, 38, gy - 3), fill=LAVA)
    table(d, 56, gy - 10, 54, 3, WOOD_DARK)
    for x in range(58, 108, 10):
        d.line((x, gy - 7, x, gy - 3), fill=INK)
    flight(d, 126, base - 1, 10, f1s, 6)
    # first floor: portrait gallery
    for x in range(26, 150, 11):
        frame_portrait(d, x, f1 + 4, rng)
    d.rectangle((72, f1 + 12, 84, f1 + 22), fill=OBS_MID, outline=INK)
    d.ellipse((74, f1 + 8, 82, f1 + 14), fill=OBSIDIAN, outline=INK)
    d.rectangle((x0, f1 + 4, x0 + 6, f1 + 22), fill=PLASTER)                # door 7, west
    flight(d, 22, f1 + 26, 10, f2s, 7)
    # second floor: map room
    d.ellipse((52, f2 + 17, 120, f2 + 22), fill=WOOD_DARK, outline=INK)
    d.rectangle((60, f2 + 14, 112, f2 + 18), fill=PLASTER, outline=INK)
    for x in (66, 96):
        d.rectangle((x, f2 + 10, x + 5, f2 + 14), fill=FLAG, outline=INK)
    d.rectangle((24, f2 + 3, 44, f2 + 14), fill=PLASTER_D, outline=INK)     # wall chart
    d.line((28, f2 + 10, 34, f2 + 6), fill=FLAG_D)
    d.line((128, f2 + 22, 142, f2 + 12), fill=STEEL, width=2)              # telescope
    ladder_v(d, 150, f2 - 4, f2 + 22)                                       # ladder to the clock works
    img.info["ys"] = (gy, f1, f2)
    return img


def cradle_plan():
    """The cradle floor seen from above: the flagship's hull overhead (dashed), the keel beams, timber
    shores, the cable trench, the two rim ladders, the hatch from the service tunnel and the hangar doors."""
    img, d = pcanvas(232, 132)
    tiles(d, (3, 12, 228, 128), (74, 64, 72), (66, 56, 64))
    d.rectangle((3, 3, 228, 12), fill=(104, 78, 78), outline=INK)              # north wall (seen from above)
    for x in range(8, 228, 16):
        d.line((x, 4, x, 11), fill=(88, 64, 66))
    d.rectangle((3, 12, 228, 14), fill=(40, 34, 42))
    d.rectangle((3, 120, 228, 128), fill=QUAY, outline=INK)                    # south rim walkway
    for x in range(10, 226, 16):
        d.rectangle((x, 122, x + 3, 125), fill=OBSIDIAN, outline=INK)
    d.rectangle((216, 12, 228, 120), fill=(96, 98, 112), outline=INK)          # hangar doors, two leaves
    d.line((216, 66, 228, 66), fill=INK, width=2)
    for y in range(16, 118, 8):
        d.line((218, y, 226, y), fill=(82, 84, 98))
    for y in list(range(16, 32, 5)) + list(range(52, 80, 5)) + list(range(100, 116, 5)):
        d.rectangle((216, y, 219, y + 2), fill=HAZARD)
    d.rectangle((209, 52, 216, 76), fill=STEEL_DARK, outline=INK)              # door drive
    d.rectangle((6, 70, 214, 74), fill=(46, 40, 50))                            # the cable trench along the keel line (dry)
    hull = [(14, 44), (180, 36), (210, 66), (180, 96), (14, 88)]
    d.polygon(hull, outline=WHITE, fill=None)
    for a, b in zip(hull, hull[1:] + hull[:1]):
        dashed(d, [a, b], WHITE, 4, 3, 1)
    for x in range(26, 200, 22):                                                # keel beams across the pit
        d.rectangle((x, 38, x + 5, 94), fill=WOOD_DARK, outline=INK)
    for x in range(38, 200, 22):                                                # shores on both sides
        d.line((x, 40, x - 6, 28), fill=WOOD_LIGHT, width=2)
        d.line((x, 92, x - 6, 106), fill=WOOD_LIGHT, width=2)
    for x in range(12, 40, 6):                                                  # stern: coiled hoses and cable drums
        d.rectangle((x, 100, x + 4, 103), fill=STEEL_DARK)
    d.rectangle((104, 114, 118, 119), fill=INK, outline=WHITE)                  # hatch 13
    d.line((106, 116, 116, 116), fill=STEEL)
    for lx in (7, 205):                                                         # ladders 10, 11
        ladder_v(d, lx, 4, 24)
    d.rectangle((24, 100, 36, 112), fill=WOOD, outline=INK)                     # crates
    d.rectangle((38, 104, 48, 112), fill=WOOD, outline=INK)
    return img


def skeleton_plan():
    """The walk-through spaceship frame from above: keel girder, steel ribs, open deck beams, a planked
    bow section, a pointed bow, engine mounts at the stern, a gangway and a ladder."""
    w, h = 236, 30
    img, d = pcanvas(w, h)
    d.rectangle((2, 2, w - 3, h - 3), fill=(84, 72, 76))
    for ny in (7, 15, 23):                                                      # engine mounts at the stern
        d.rectangle((3, ny - 3, 12, ny + 3), fill=SHIP_GR_D, outline=INK)
        d.rectangle((5, ny - 1, 9, ny + 1), fill=SHIP_GR)
    hull = [(14, 4), (190, 3), (230, 15), (190, 27), (14, 26)]
    d.polygon(hull, fill=(100, 88, 92), outline=STEEL_DARK)
    for a, b in zip(hull, hull[1:] + hull[:1]):
        d.line((a, b), fill=STEEL_DARK, width=2)
    for x in range(26, 190, 10):                                                # ribs and the gaps between them
        d.line((x, 5, x, 25), fill=INK, width=2)
        d.line((x, 5, x, 25), fill=STEEL)
    d.line((14, 15, 226, 15), fill=INK, width=3)                                # keel girder
    d.line((14, 15, 226, 15), fill=STEEL)
    for x in range(40, 160, 20):                                                # open deck beams: gaps you could fall through
        d.rectangle((x + 2, 8, x + 8, 12), fill=(60, 50, 56))
        d.rectangle((x + 2, 18, x + 8, 22), fill=(60, 50, 56))
    d.rectangle((24, 13, 160, 17), fill=WOOD, outline=INK)                      # the keel walk
    d.rectangle((166, 7, 206, 23), fill=(176, 136, 96), outline=INK)            # planked bow section
    for y in range(9, 23, 3):
        d.line((167, y, 205, y), fill=(150, 112, 80))
    d.rectangle((16, 22, 22, 26), fill=WOOD_DARK, outline=INK)                  # gangway foot and ladder 9
    d.line((12, 28, 28, 17), fill=INK, width=3)
    d.line((12, 28, 28, 17), fill=WOOD_LIGHT)
    return img


def drain_plan():
    """The service drain tunnel, not to scale: grate, shaft, culvert, a bend with a sump, a long ramp,
    a ladder shaft and the hatch up into the cradle floor. It carries storm run-off, not sea water."""
    w, h = 236, 40
    img, d = pcanvas(w, h)
    d.rectangle((2, 2, w - 3, h - 3), fill=(70, 60, 66))
    for k in range(60):
        r = random.Random(k)
        d.point((r.randint(3, w - 4), r.randint(3, h - 4)), fill=(88, 76, 82))
    path = [(14, 20), (60, 20), (60, 30), (110, 30), (110, 12), (170, 12), (170, 22), (214, 22)]
    d.line(path, fill=(30, 26, 34), width=12, joint="curve")
    d.line(path, fill=(56, 62, 74), width=5, joint="curve")
    d.rectangle((6, 14, 22, 26), fill=INK, outline=WHITE)                       # grate 12
    for x in range(8, 21, 3):
        d.line((x, 15, x, 25), fill=STEEL_DARK)
    d.rectangle((204, 14, 222, 28), fill=INK, outline=WHITE)                    # hatch 13 and its ladder
    ladder_v(d, 211, 15, 27)
    d.ellipse((56, 26, 70, 36), fill=(46, 52, 64), outline=INK)                 # sump
    for x in range(120, 164, 12):
        d.rectangle((x, 8, x + 2, 16), fill=WOOD_DARK)                          # timber props
    return img


LEGEND = [
    "1  Control tower door: landing lane -> tower ground room",
    "2  Tower stair: ground room <-> signal room above",
    "3  Arsenal door: berth lane -> weapon store",
    "4  Admiralty west door (red line): back stair lane -> portrait gallery (1st floor)",
    "5  Admiralty front doors: the square -> officers' hall (ground floor)",
    "6  Great stair: officers' hall <-> portrait gallery",
    "7  Tower stair: portrait gallery <-> map room (2nd floor)",
    "8  Admiralty east door: officers' hall -> side street to the dock",
    "9  Skeleton ladder: building berth ground <-> spaceship skeleton deck",
    "10 Rim ladder (west): dock rim -> cradle floor",
    "11 Rim ladder (east, by the hangar doors): dock rim -> cradle floor",
    "12 Drain grate (red line): crane yard -> service drain tunnel",
    "13 Drain hatch (red line): service drain tunnel -> cradle floor, under the hull",
]


def tower_ground():
    img, d = pcanvas(44, 40)
    tiles(d, (3, 3, 40, 36), STONEFLOOR, STONEFLOOR_B)
    wall(d, 0, 0, 43, 2)
    wall(d, 0, 0, 2, 39)
    wall(d, 41, 0, 43, 39)
    wall(d, 0, 37, 43, 39)
    gap(d, 17, 37, 27, 39)                                         # door 1
    stair(d, 30, 4, 9, 20, vertical=True)                          # stair 2 up to the signal room
    table(d, 6, 6, 16, 7, WOOD_DARK)                               # the duty desk with a ledger
    d.rectangle((9, 7, 14, 11), fill=PAPER, outline=INK)
    chair(d, 12, 15)
    d.rectangle((5, 24, 12, 31), fill=WOOD, outline=INK)           # a chest of signal flags
    d.rectangle((6, 25, 11, 27), fill=FLAG)
    d.rectangle((20, 28, 26, 34), fill=OBSIDIAN, outline=INK)      # a brazier
    d.rectangle((21, 29, 25, 31), fill=LAVA)
    d.rectangle((31, 28, 38, 35), fill=HEMP, outline=INK)
    return img


def tower_top():
    img, d = pcanvas(44, 40)
    planks(d, (3, 3, 40, 36), WOODFLOOR, WOODFLOOR_B, 4)
    for x in range(3, 41, 6):
        window_plan(d, x, 0, 5)
        window_plan(d, x, 37, 5)
    for y in range(3, 37, 6):
        window_plan(d, 0, y, 5, False)
        window_plan(d, 41, y, 5, False)
    d.ellipse((14, 10, 30, 26), fill=OBS_MID, outline=INK)         # the big signal lamp on its stand
    d.ellipse((18, 14, 26, 22), fill=GLOW, outline=INK)
    for a in range(0, 360, 45):
        d.line((22 + math.cos(math.radians(a)) * 10, 18 + math.sin(math.radians(a)) * 10,
                22 + math.cos(math.radians(a)) * 15, 18 + math.sin(math.radians(a)) * 15), fill=GLOW)
    stair(d, 32, 26, 8, 10, vertical=True)                         # stair 2 arrives
    d.rectangle((5, 28, 13, 34), fill=WOOD, outline=INK)           # flag locker
    d.rectangle((6, 29, 12, 31), fill=FLAG)
    d.line((8, 8, 14, 4), fill=STEEL, width=2)                     # telescope
    return img


def arsenal_plan():
    img, d = pcanvas(84, 46)
    planks(d, (3, 3, 80, 42), WOODFLOOR, WOODFLOOR_B, 4)
    d.rectangle((3, 3, 80, 11), fill=WOOD_DARK, outline=INK)       # racks along the north wall
    rng = random.Random(2)
    for x in range(6, 78, 4):
        kind = rng.choice(("sword", "spear", "bow"))
        c = STEEL if kind == "sword" else WOOD_LIGHT if kind == "spear" else (220, 214, 200)
        d.line((x, 4, x, 10), fill=c)
    for x in (6, 24):
        d.rectangle((x, 16, x + 12, 22), fill=WOOD, outline=INK)   # crates of arrows
        d.line((x + 2, 19, x + 10, 19), fill=PAPER)
    table(d, 38, 18, 30, 6, WOOD_DARK)
    d.ellipse((72, 16, 79, 23), fill=STEEL, outline=INK)           # grindstone
    d.rectangle((60, 28, 78, 38), fill=WOOD_DARK, outline=INK)     # shield rack
    for x in range(62, 77, 5):
        d.ellipse((x, 30, x + 4, 36), fill=FLAG, outline=INK)
    for x in (6, 16):
        d.rectangle((x, 30, x + 7, 37), fill=HEMP, outline=INK)
    gap(d, 30, 42, 42, 45)                                         # door 3
    return img


PLAN_S = 660 / W                 # the ground plan on the levels sheet is 660 px wide


def plan_view(S):
    """The ground level from above at 0.44 size: what is floor, paving, water and building."""
    img = Image.new("RGBA", (W, H), SEA + (255,))
    d = ImageDraw.Draw(img)
    d.polygon(TOWN, fill=(150, 120, 104))
    for pts, width in STREETS:
        d.line(wobble(pts, 3, 14, seed=len(pts) + int(pts[0][0])), fill=(214, 196, 176), width=width, joint="curve")
    for poly in PADS.values():
        d.polygon(poly, fill=(176, 170, 178), outline=INK)
    d.polygon(SQUARE, fill=(96, 176, 134), outline=INK)
    d.polygon(CRANE_YARD, fill=(112, 120, 134), outline=INK)
    d.polygon(SLIP_ZONE, fill=(160, 130, 96))
    d.polygon(FLEET_FIELD, fill=(150, 112, 112), outline=INK)
    for y in (604, 690, 778):
        d.rectangle((758, y - 30, 1030, y + 30), fill=(120, 100, 96), outline=INK)
    for bottom, sp, x in S:
        if sp.info.get("kind") == "house":
            d.rectangle((x + M - 1, bottom - 22, x + sp.width - M + 2, bottom), fill=(150, 66, 56), outline=INK, width=2)
    sx, sy = ADM_AT
    d.rectangle((sx, sy - 120, sx + 320, sy), fill=(236, 190, 70), outline=INK, width=3)
    d.rectangle(DD, fill=(120, 130, 150), outline=INK, width=3)
    d.rectangle(DD_IN, fill=(66, 74, 92), outline=INK, width=2)
    d.rectangle((960, 190, 1437, 352), fill=(170, 60, 54), outline=INK)
    for x, base, kind in BERTHS:                                            # the fleet on its landing legs
        d.rectangle((x, base - side_height(kind), x + SIZES[kind], base), fill=(60, 44, 52), outline=INK)
    d.rectangle((36, 60, 200, 140), fill=(80, 90, 110), outline=INK)       # the Lasta
    d.rectangle((250, 140 - side_height("escort"), 340, 140), fill=(60, 44, 52), outline=INK)       # escorts on pads B and C
    d.rectangle((48, 276 - side_height("escort"), 138, 276), fill=(60, 44, 52), outline=INK)
    d.rectangle((TOWER_AT[0], TOWER_AT[1] - 40, TOWER_AT[0] + 44, TOWER_AT[1]), fill=(190, 80, 70), outline=INK, width=2)
    return img.resize((int(W * PLAN_S), int(H * PLAN_S)), Image.BOX)


def levels_sheet(red, S):
    sheet = Image.new("RGBA", (1900, 1340), BG + (255,))
    d = ImageDraw.Draw(sheet)

    def label(x, y, title):
        d.rectangle((x, y, x + int(d.textlength(title, font=FONT)) + 8, y + 13), fill=GOLD, outline=INK)
        d.text((x + 4, y + 1), title, font=FONT, fill=INK)

    def panel(img, x, y, scale, title, marks=(), note=""):
        big = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
        sheet.alpha_composite(big, (x, y + 18))
        label(x, y, title)
        for mx, my, n in marks:
            marker(d, x + int(mx * scale), y + 18 + int(my * scale), n, 8)
        if note:
            d.text((x, y + 22 + big.height), note, font=FONT, fill=CREAM, spacing=3)
        return big

    # --- ground plan, 0.44 size
    sheet.alpha_composite(plan_view(S), (20, 28))
    label(20, 10, "GROUND LEVEL (plan, 0.44 size)")
    for text, x, y in (("LANDING PADS", 105, 20), ("ARSENAL", 105, 172), ("FLEET BERTHS", 105, 255), ("THE SQUARE", 327, 190),
                       ("ADMIRALTY", 360, 95), ("CRANE YARD", 296, 300), ("BUILDING BERTHS", 450, 390), ("GREAT DOCK", 520, 90)):
        sign(sheet, 20 + int(x * 2 * PLAN_S) if text != "GREAT DOCK" else 20 + 524, 28 + int(y * 2 * PLAN_S) if text != "GREAT DOCK" else 28 + 70, text)
    for n, (x, y) in MARKERS_MAP.items():
        marker(d, 20 + int(x * PLAN_S), 28 + int(y * PLAN_S), n, 7)
    d.text((20, 482), "Gold: the Admiralty. Green: the square. Grey: landing pads. Red: the flagship in the great dock. Pink-grey: the paved fleet berths\n"
                      "(dark blocks: 1 cruiser, 2 battleships and 2 escorts on landing legs; the other 2 escorts are on pads B and C). Steel: crane yard.\n"
                      "Brown: the three building berths. Blue-grey: the sea, a civil harbour.\n"
                      "Dark red: sheds and houses. Numbers are the doors, stairs and ladders that lead to separate areas; the ones that are only inside\n"
                      "a building (2, 6, 7) appear on this sheet only.",
           font=FONT, fill=CREAM, spacing=3)
    label(20, 552, "CONNECTIONS (numbers on both sheets)")
    d.text((20, 574), "\n".join(LEGEND), font=FONT, fill=CREAM, spacing=4)

    # --- Admiralty cut through, and the floors
    sec = admiralty_section()
    gy, f1, f2 = sec.info["ys"]
    panel(sec, 700, 10, 2, "ADMIRALTY, CUT THROUGH FROM THE SIDE",
          [(6, gy - 8, 5), (170, gy - 8, 8), (6, f1 + 14, 4), (141, 144, 6), (37, 114, 7)],
          "Ground floor: officers' hall with the long table and\nthe hearth. 1st floor: portrait gallery of the old\n"
          "captains. 2nd floor: map room under the clock tower.\nSentries have black armbands; black banners hang\nin every hall.")
    for k, (fn, title, marks, note) in enumerate((
            (admiralty_ground, "GROUND FLOOR: OFFICERS' HALL", [(80, 85, 5), (18, 18, 6), (157, 70, 8)],
             "Entrance hall, great hall, guardroom west, orderlies east."),
            (admiralty_first, "1ST FLOOR: PORTRAIT GALLERY", [(3, 42, 4), (141, 76, 6), (17, 76, 7)],
             "Portraits of old captains on both walls; clerks and chart chest."),
            (admiralty_second, "2ND FLOOR: MAP ROOM", [(17, 73, 7)],
             "Round map table, charts, a telescope bay, ladder to the clock."))):
        panel(fn(), 1060, 10 + k * 214, 2, title, marks, note)

    # --- the cradle floor, the skeleton and the drain tunnel: separate levels
    panel(cradle_plan(), 1400, 10, 2, "CRADLE FLOOR UNDER THE HULL (separate level)",
          [(7, 14, 10), (205, 14, 11), (111, 116, 13)],
          "Ladders 10 and 11 come down the north wall; hatch 13 opens from the service drain tunnel.\nKeel beams and timber shores under the hull, a dry cable trench, hangar doors on the east end.\nBojko waits on the floor between the shores and the south rim.")
    bs = sprite_crop("phoenix/bojko.png")
    sheet.alpha_composite(bs, (1400 + 2 * 138, 28 + 2 * 98))
    d.ellipse((1400 + 2 * 138 - 8, 28 + 2 * 98 - 6, 1400 + 2 * 138 + 32, 28 + 2 * 98 + 40), outline=GOLD, width=2)
    panel(skeleton_plan(), 1400, 340, 2, "WALK-THROUGH SPACESHIP SKELETON (deck, from above)", [(8, 22, 9)],
          "Steel ribs, pointed bow, stern engine mounts. Route on the keel walk; gaps in the deck.")
    panel(drain_plan(), 1400, 440, 2, "SERVICE DRAIN TUNNEL (red line, not to scale)", [(14, 20, 12), (213, 22, 13)],
          "Grate in the crane yard, storm culvert, bend with a sump, ladder shaft up to the hatch in the cradle floor.")

    # --- landing control tower
    panel(tower_ground(), 700, 470, 3, "TOWER: GROUND ROOM", [(22, 38, 1), (34, 12, 2)])
    panel(tower_top(), 850, 470, 3, "TOWER: SIGNAL ROOM", [(36, 31, 2)])
    # --- arsenal weapon store
    panel(arsenal_plan(), 1400, 600, 4, "ARSENAL: WEAPON STORE", [(36, 45, 3)],
          "Racks of swords, spears and bows along the north wall; crates of arrows,\na grindstone, a shield rack. Spare arms for the sentries and the fleet are kept here.")
    # --- the square's west end, 3x
    box = (424, 250, 744, 450)
    panel(red.crop(box), 700, 665, 2, "THE SQUARE, WEST END (2x)", (), "")
    d.text((700, 1095), "Emerald diamond paving with an inlaid line and compass star, kerbs and worn paths. Fountain, benches, trees in stone planters,\n"
                        "lamp posts, a black-draped statue of Gregorio, a notice board with fresh posters, black banners on the flagpoles.",
           font=FONT, fill=CREAM, spacing=3)

    # --- figures
    label(20, 800, "WHO IS WHERE")
    party = [load_sprite(ROOT / "assets/art" / p) for p in PARTY]
    for k, sp in enumerate(party):
        sheet.alpha_composite(sp.resize((sp.width * 2, sp.height * 2), Image.NEAREST), (28 + k * 44, 826))
    d.text((260, 846), "The party at the landing, left to right: the MC, Donat, Opto, Malko, Olgra.", font=FONT, fill=CREAM)
    rows = [
        (newspaper_seller(), "Newspaper seller (one only), on the pad lane, on the way to the square. He shouts:\n"
                             "\"Breaking news! The Protector murdered by traitors! KUD hero Bojko vows revenge!\""),
        (sprite_crop("phoenix/bojko.png"), "Bojko, rebel commander: waits on the cradle floor of the great dock, in front of the shores (gold ring)."),
        (hacker_sprites()[0], "H1 square, west: west of the compass star, by the fountain."),
        (hacker_sprites()[1], "H2 square, east: east of the compass star, near the notice board."),
        (hacker_sprites()[2], "H3 crane yard: on open ground just east of the west gantry's legs."),
        (hacker_sprites()[3], "H4 crane yard: on the lane at the south edge, east of the grate (12)."),
        (hacker_sprites()[4], "H5 building berths: on the scaffold of the ribs-only hull."),
        (hacker_sprites()[5], "H6 building berths: on the deck of the walk-through skeleton."),
        (sentry_sprites()[0], "Sentries with black armbands: Admiralty doors, the square, the pads, the fleet berths, the dock rims."),
    ]
    for k, (sp, text) in enumerate(rows):
        y = 908 + k * 42
        sheet.alpha_composite(sp.resize((sp.width * 2, sp.height * 2), Image.NEAREST), (28, y))
        d.text((90, y + 10), text, font=FONT, fill=CREAM, spacing=3)
    return sheet


NOTE = ("Kalafat, Breecia's main shipyard and the home port of the flagship, held by the rebel Bojko and adult hackers. Its fleet is 1 cruiser, 2 battleships and 4 escorts, all spaceships parked on land; the sea is a civil harbour.\n"
        "North-west: landing pads (the Lasta, parked escorts) and the control tower. West: arsenal and the fleet berths (1 cruiser, 2 battleships, 2 escorts on landing legs). "
        "Centre: the square (emerald paving), with the Admiralty on its north side.\n"
        "South: crane yard and the building berths for new hulls. North-east: the great dock, the flagship in its cradle. East and south: the civil harbour. "
        "Green arrow: main route. Red lines: back stair and service drain tunnel. Pink rings H1-H6: hackers. Gold ring: Bojko.")


def main():
    img, S = exterior("red")
    sheet = Image.new("RGBA", (W, H + 70), BG + (255,))
    sheet.alpha_composite(img, (0, 0))
    d = ImageDraw.Draw(sheet)
    d.text((12, H + 8), NOTE, font=FONT, fill=CREAM, spacing=4)
    sheet.convert("RGB").save(OUT)
    levels_sheet(img, S).convert("RGB").save(LEVELS_OUT)
    print(OUT.relative_to(ROOT), LEVELS_OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
