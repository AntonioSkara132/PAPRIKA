#!/usr/bin/python3
"""Concept sheets for Kalafat, Breecia's main shipyard and the home port of the flagship.

Kalafat is held by Bojko, a rebel commander, and a group of adult hackers from a hacker school.
Black mourning banners hang on the buildings, fresh posters of the dead President Gregorio are
pasted on walls, and the sentries wear black armbands. The look is Breecian: red stone, black
obsidian, red and white banners.

Layout, by part of the map:
- south-west: the freight quay where the Lasta sets down (1 Landing);
- west: the worker quarter, narrow lanes of houses built from old hull plates (2);
- north-west: the rope walk, a long hall with the sail lofts above it (3);
- south-centre: the crane yard with its gantry cranes on rails (4);
- south-east: three slipways running east into the harbour, with half-built warships (5);
- north-centre: the Admiralty on its terrace, Bojko's headquarters (6);
- north-east: the great dry dock holding the flagship, with the sea gate on its east end (7).
Main route (green arrow): landing, worker quarter, rope walk front lane, crane yard, slipways,
then north to the Admiralty and through it to the dry dock rim, down the ladder to the basin floor.
Special routes (red): the loft gangway from the rope walk to the Admiralty, and the drain tunnel
from the crane yard to the basin floor.

Writes art/concepts/kalafat_town_concept.png (the town at 1x with labels) and
art/concepts/kalafat_town_concept_levels.png (ground plan, the Admiralty cut through, the floors,
the basin floor, the drain tunnel, a street at 2x and the numbered connections).
Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import math
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFont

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
OUT = ROOT / "art/concepts/kalafat_town_concept.png"
LEVELS_OUT = ROOT / "art/concepts/kalafat_town_concept_levels.png"
FONT = ImageFont.load_default()

W, H = 1280, 896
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
WET = (54, 62, 74)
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


def hull_house(seed, floors=None, ladder=None):
    """An odd house stacked from old hull plates: storeys that slide sideways, portholes, an outside
    ladder, a stove pipe and a roof that is a sheet-metal shed, an upturned boat or a tarp."""
    rng = random.Random(seed)
    floors = floors or rng.choice((2, 3, 3, 4))
    bw = rng.choice((24, 28, 32, 36))
    img, d = canvas(bw + 2 * M + 10, floors * FH + 38)
    base = img.height - 1
    top_x0 = top_x1 = 0
    y0 = base
    for f in range(floors):
        dx = rng.randint(-4, 5) if f else 0
        w = max(20, bw + rng.randint(-6, 6)) if f else bw
        x0, x1 = M + dx, M + dx + w
        y1 = base - f * FH
        y0 = y1 - FH + 1
        plate_wall(d, (x0, y0, x1, y1), rng)
        d.rectangle((x0 - 2, y0 - 1, x1 + 2, y0 + 1), fill=WOOD_DARK, outline=INK)
        if f == 0:
            dxx = x0 + 3 + rng.randint(0, max(0, w - 15))
            d.ellipse((dxx, y1 - 17, dxx + 8, y1 - 10), fill=DOOR, outline=INK)
            d.rectangle((dxx, y1 - 13, dxx + 8, y1), fill=DOOR, outline=INK)
            d.point((dxx + 6, y1 - 6), fill=WHITE_D)
            img.info['door'] = (dxx + 4, y1)
            slots = [i for i in range(max(1, (w - 6) // 12)) if x0 + 6 + i * 12 + 3 < dxx - 2 or x0 + 6 + i * 12 - 3 > dxx + 10]
        else:
            slots = list(range(max(1, (w - 6) // 12)))
        for i in slots:
            porthole(d, x0 + 8 + i * 12, y0 + 9 + (f % 2), rng.random() < .35)
        if f:
            d.rectangle((x0 - 1, y1 - 1, x1 + 1, y1 + 1), fill=WOOD, outline=INK)
            if rng.random() < .5:                              # a railing with washing
                for rx in range(x0, x1 + 1, 3):
                    d.line((rx, y1 - 5, rx, y1 - 2), fill=INK)
                d.line((x0, y1 - 5, x1, y1 - 5), fill=INK)
        if rng.random() < .35 and f < floors - 1:              # a lean-to patched on at the side
            ax0, ax1 = (x0 - 9, x0) if rng.random() < .5 else (x1, x1 + 9)
            plate_wall(d, (ax0, y1 - 13, ax1, y1), rng)
            d.polygon([(ax0 - 1, y1 - 13), (ax1 + 1, y1 - 13), ((ax0 + ax1) // 2, y1 - 19)], fill=RUST, outline=INK)
        top_x0, top_x1 = x0, x1
    ft = y0
    kind = rng.choice(("shed", "hull", "tarp", "hull"))
    if kind == "shed":
        d.polygon([(top_x0 - 3, ft - 1), (top_x0 + 2, ft - 10), (top_x1 + 3, ft - 4), (top_x1 + 3, ft - 1)], fill=(150, 80, 56), outline=INK)
        for x in range(top_x0 + 4, top_x1, 5):
            d.line((x, ft - 9 + (x - top_x0) // 12, x, ft - 2), fill=(112, 58, 46))
    elif kind == "hull":
        cx = (top_x0 + top_x1) // 2
        rx = (top_x1 - top_x0) // 2 + 3
        d.pieslice((cx - rx, ft - 20, cx + rx, ft + 18), 180, 360, fill=OBSIDIAN, outline=INK)
        d.line((cx, ft - 19, cx, ft - 2), fill=OBS_SHEEN)
        for k in (-1, 1):
            d.arc((cx - rx + 4, ft - 16, cx + rx - 4, ft + 12), 180 + (40 if k < 0 else 100), 260 + (0 if k < 0 else 80), fill=OBS_MID)
        d.rectangle((cx + rx // 3, ft - 16, cx + rx // 3 + 5, ft - 11), fill=GLASS, outline=INK)
        d.line((cx - rx + 2, ft - 2, cx + rx - 2, ft - 2), fill=WHITE_D)
    else:
        c1, c2 = (FLAG, WHITE) if rng.random() < .6 else ((90, 56, 52), (170, 150, 120))
        d.polygon([(top_x0 - 3, ft), (top_x0 + 4, ft - 12), (top_x1 - 4, ft - 12), (top_x1 + 3, ft)], fill=c1, outline=INK)
        for k, x in enumerate(range(top_x0 + 2, top_x1 - 2, 6)):
            if k % 2:
                d.polygon([(x, ft - 1), (x + 1, ft - 11), (x + 5, ft - 11), (x + 6, ft - 1)], fill=c2)
    px = rng.randint(top_x0 + 3, top_x1 - 6)
    d.rectangle((px, ft - 25, px + 3, ft - 7), fill=STEEL_DARK, outline=INK)
    d.rectangle((px - 1, ft - 26, px + 4, ft - 24), fill=STEEL, outline=INK)
    img.info["chimney"] = (px + 2, ft - 27)
    if (rng.random() < .55 if ladder is None else ladder) and floors > 1:   # outside ladder to the first floor
        ladder_v(d, M + bw + 3, base - FH, base)
        img.info['ladder'] = (M + bw + 5, base - FH)
    if rng.random() < .3:
        black_banner(d, M + 2 + rng.randint(0, 6), base - FH * 2 + 6 if floors > 2 else base - FH + 4, 14)
    elif rng.random() < .4:
        banner(d, M + bw - 8, base - FH + 4, 12)
    if rng.random() < .5:
        poster(d, M + rng.randint(3, bw - 10), base - 14 if rng.random() < .3 else base - FH - 12)
    return img


def laundry(d, x0, y0, x1, y1, rng, sag=3):
    """A washing line from (x0,y0) to (x1,y1) with a few cloths hung on it."""
    pts = []
    n = max(2, int(abs(x1 - x0) // 3))
    for i in range(n + 1):
        t = i / n
        pts.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + math.sin(t * math.pi) * sag))
    d.line(pts, fill=(60, 52, 58))
    for i in range(2, n - 1, rng.choice((3, 4))):
        x, y = pts[i]
        c = rng.choice((WHITE, WHITE, FLAG, (170, 160, 150), WHITE_D, (120, 70, 70)))
        d.rectangle((x, y, x + 3, y + rng.choice((4, 5, 6))), fill=c, outline=shade(c, -50))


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


def rope_walk():
    """The rope walk: a very long low hall of red stone with open arches at both ends, and the sail
    lofts above it: gabled boxes with hoist beams, hooks and sailcloth hanging out to dry."""
    rng = random.Random(33)
    img, d = canvas(470, 118)
    base = 116
    x0, x1 = 14, 450
    red_wall(d, (x0, base - 38, x1, base), REDS[4], rng)
    for x in range(x0 + 8, x1 - 8, 22):
        arched_door(d, x, base, 10, 14, (46, 30, 32))
        if rng.random() < .4:
            d.rectangle((x + 2, base - 6, x + 8, base - 1), fill=ROPE, outline=INK)
    d.rectangle((x0, base - 22, x1, base - 20), fill=WHITE_D, outline=INK)
    obsidian_roof(d, x0, x1, base - 38, 12, rng)
    # sail lofts on the roof
    for lx, lw, lh, seed in ((50, 70, 40, 1), (170, 60, 34, 2), (270, 84, 44, 3), (380, 56, 32, 4)):
        top = base - 38 - 8
        red_wall(d, (lx, top - lh, lx + lw, top), REDS[seed % 5], rng)
        for wx in range(lx + 8, lx + lw - 10, 16):
            window(d, wx, top - lh + 10, rng.random() < .4)
        d.polygon([(lx - 3, top - lh), (lx + lw // 2, top - lh - 14), (lx + lw + 3, top - lh)], fill=OBSIDIAN, outline=INK)
        d.line((lx + 6, top - lh - 6, lx + lw - 6, top - lh - 6), fill=OBS_SHEEN)
        # hoist beam with a hook, and cloth hanging off the side
        d.line((lx + lw, top - lh + 6, lx + lw + 12, top - lh + 6), fill=WOOD_DARK, width=2)
        d.line((lx + lw + 11, top - lh + 7, lx + lw + 11, top - lh + 16), fill=INK)
        d.rectangle((lx + lw + 8, top - lh + 16, lx + lw + 14, top - lh + 18), fill=STEEL_DARK, outline=INK)
        sx = lx + lw // 2 - 8 + rng.randint(-8, 8)
        if seed in (1, 3):
            d.polygon([(sx, top - lh + 12), (sx + 16, top - lh + 12), (sx + 14, top - 2), (sx + 2, top - 2)], fill=SAIL, outline=INK)
            d.line((sx + 8, top - lh + 13, sx + 8, top - 3), fill=(190, 176, 150))
            d.rectangle((sx + 5, top - lh + 20, sx + 11, top - lh + 24), fill=FLAG)
        black_banner(d, lx + 3, top - lh + 14, 14, 5)
    poster(d, x0 + 4, base - 20)
    poster(d, x1 - 12, base - 20)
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


def moored_ship(seed, length=120):
    """A finished Breecian warship lying in the harbour: low black and red hull, three rows of
    ports, a white bridge and one turret."""
    rng = random.Random(seed)
    img, d = canvas(length + 20, 60)
    base = 48
    hull = [(4, 20), (length - 10, 18), (length + 14, 28), (length - 8, base - 6), (14, base), (4, base - 14)]
    d.polygon([(x, y + 3) for x, y in hull], fill=(0, 0, 0, 50))
    d.polygon(hull, fill=OBSIDIAN, outline=INK)
    d.polygon([(6, 30), (length + 8, 28), (length - 6, base - 8), (12, base - 4)], fill=FLAG_D, outline=INK)
    d.line((8, 30, length + 4, 29), fill=WHITE)
    for row, y in enumerate((24, 34, 42)):
        for x in range(18 + row * 4, length - 12, 12):
            d.rectangle((x, y, x + 3, y + 2), fill=GLOW if row == 1 and rng.random() < .3 else INK)
    d.rectangle((length // 2 - 4, 4, length // 2 + 24, 18), fill=OBS_MID, outline=INK)
    d.rectangle((length // 2 + 2, 8, length // 2 + 18, 11), fill=GLOW)
    d.ellipse((length - 40, 10, length - 14, 22), fill=OBS_MID, outline=INK)
    d.line((length - 28, 15, length - 2, 8), fill=STEEL_DARK, width=3)
    d.line((length // 2 + 10, 4, length // 2 + 10, -8), fill=INK)
    return img


def flagship():
    """The flagship in the dry dock, side view, bow to the east: a heavy red and black warship
    with three rows of cannon ports, a black belt, two turrets, a bridge tower and an aft castle."""
    rng = random.Random(7)
    img, d = canvas(278, 156)
    keel = 142
    hull = [(6, 54), (238, 50), (266, 66), (258, 100), (226, 132), (192, 142), (40, 142), (14, 128), (6, 100)]
    d.polygon(hull, fill=FLAG_D, outline=INK)
    d.polygon([(6, 54), (238, 50), (266, 66), (262, 76), (6, 74)], fill=OBSIDIAN)           # black belt
    d.line((7, 76), fill=INK)
    d.polygon([(6, 102), (258, 102), (226, 132), (192, 142), (40, 142), (14, 128)], fill=(104, 30, 30))  # lower hull, darker red
    d.line((6, 78, 262, 78), fill=WHITE, width=2)
    d.line((8, 52, 238, 49), fill=OBS_SHEEN)
    for y in (88, 100, 112, 124):                                                            # planking lines
        d.line((10 + max(0, y - 100) * 1, y, 250 - max(0, y - 100), y), fill=(84, 24, 28))
    for row, y in enumerate((60, 84, 96)):                                                    # three rows of cannon ports
        for x in range(24 + row * 6, 244 - row * 10, 18):
            d.rectangle((x, y, x + 6, y + 5), fill=INK, outline=WHITE)
            d.point((x + 3, y + 3), fill=GLOW if rng.random() < .25 else INK)
    for x in range(20, 240, 24):
        d.line((x, 104, x - 4, 134), fill=(90, 26, 30))
    for _ in range(40):
        d.point((rng.randint(14, 250), rng.randint(82, 136)), fill=(190, 80, 64))
    d.rectangle((16, 142, 250, 146), fill=WOOD_DARK, outline=INK)                            # keel
    # aft castle with stern windows
    d.polygon([(10, 54), (14, 26), (84, 22), (88, 54)], fill=OBSIDIAN, outline=INK)
    for x in range(22, 80, 12):
        d.rectangle((x, 34, x + 6, 42), fill=GLOW, outline=INK)
    d.rectangle((10, 46, 88, 50), fill=FLAG)
    d.line((50, 22, 50, 0), fill=INK, width=2)
    d.rectangle((51, 1, 74, 14), fill=FLAG, outline=INK)
    d.rectangle((52, 6, 73, 9), fill=WHITE)
    # bridge tower
    d.polygon([(140, 52), (146, 18), (186, 18), (194, 52)], fill=OBSIDIAN, outline=INK)
    d.rectangle((150, 24, 182, 32), fill=GLASS, outline=INK)
    d.line((152, 28, 180, 28), fill=GLOW)
    d.rectangle((140, 42, 194, 46), fill=FLAG)
    d.line((166, 18, 166, 4), fill=INK, width=2)
    d.line((156, 8, 176, 8), fill=INK)
    # two turrets with two barrels each, bow turret aimed east
    for tx in (112, 218):
        d.ellipse((tx - 20, 34, tx + 20, 56), fill=OBS_MID, outline=INK)
        d.ellipse((tx - 14, 30, tx + 14, 46), fill=OBSIDIAN, outline=INK)
        d.line((tx - 6, 34, tx - 4, 36), fill=OBS_SHEEN)
        for dy in (0, 5):
            d.line((tx + 8, 38 + dy, tx + 38, 30 + dy), fill=STEEL_DARK, width=3)
            d.line((tx + 8, 37 + dy, tx + 38, 29 + dy), fill=STEEL, width=1)
    # bow ornament
    d.polygon([(258, 66), (276, 62), (262, 76)], fill=OBSIDIAN, outline=INK)
    return img


def ship_frame(stage, seed):
    """A small warship on its frame, side view, bow to the east.
    stage 0: ribs and scaffolding; 1: a skeleton you can walk through (deck beams, gangway);
    2: half planked, ports cut, a mast, nearly done."""
    rng = random.Random(seed)
    img, d = canvas(252, 104)
    keel = 90
    L0, L1 = 18, 232
    def top(x):                                           # sheer line: high stern, lower bow
        t = (x - L0) / (L1 - L0)
        return 44 + int(14 * t) - int(10 * math.sin(t * math.pi))
    # cradle blocks and ways
    for x in range(L0 + 6, L1, 20):
        d.rectangle((x, keel + 2, x + 8, keel + 9), fill=WOOD_DARK, outline=INK)
    d.rectangle((L0 - 6, keel + 9, L1 + 14, keel + 13), fill=WOOD, outline=INK)
    d.rectangle((L0, keel - 4, L1, keel + 2), fill=WOOD_LIGHT, outline=INK)                    # keel
    d.polygon([(L1, keel - 4), (L1 + 10, top(L1) + 10), (L1 + 14, top(L1) + 8), (L1 + 6, keel - 4)], fill=WOOD_LIGHT, outline=INK)  # stem
    d.polygon([(L0, keel - 4), (L0 - 2, top(L0)), (L0 + 6, top(L0)), (L0 + 5, keel - 4)], fill=WOOD_LIGHT, outline=INK)               # sternpost
    for x in range(L0 + 10, L1 - 4, 10):                                                       # ribs
        t = (x - L0) / (L1 - L0)
        inset = int(18 * (t ** 3)) + int(10 * ((1 - t) ** 3))
        d.line((x - inset // 2, keel - 4, x, top(x) + 4), fill=INK, width=3)
        d.line((x - inset // 2, keel - 4, x, top(x) + 4), fill=(150, 100, 60), width=1)
    if stage >= 1:                                                                             # deck beams and partial planks
        d.line((L0 + 6, top(L0 + 6) + 14, L1 - 6, top(L1 - 6) + 14), fill=INK, width=3)
        d.line((L0 + 6, top(L0 + 6) + 14, L1 - 6, top(L1 - 6) + 14), fill=WOOD_LIGHT, width=1)
        for x in range(L0 + 20, L1 - 20, 20):
            d.rectangle((x, top(x) + 12, x + 4, top(x) + 16), fill=WOOD, outline=INK)
        d.line((L0, top(L0) + 2, L1 + 8, top(L1) + 6), fill=INK, width=2)                      # gunwale
    if stage == 1:
        d.polygon([(L0 + 4, keel + 8), (L0 - 14, keel + 8), (L0 + 22, top(L0 + 22) + 14), (L0 + 28, top(L0 + 28) + 14)], fill=None) if False else None
        d.line((L0 - 14, keel + 8, L0 + 28, top(L0 + 28) + 15), fill=INK, width=3)             # gangway plank
        d.line((L0 - 14, keel + 7, L0 + 28, top(L0 + 28) + 14), fill=WOOD_LIGHT, width=1)
        d.rectangle((L1 - 60, top(L1 - 60) + 8, L1 - 20, top(L1 - 20) + 14), fill=WOOD, outline=INK)  # planked bow deck
    if stage == 2:
        for x0, x1 in ((L0 + 4, L1 - 30),):
            d.polygon([(x0, keel - 4), (x0, top(x0) + 4)] + [(x, top(x) + 4) for x in range(x0, x1, 12)] + [(x1, top(x1) + 4), (x1, keel - 4)],
                      fill=(122, 34, 36), outline=INK)
        for x in range(L0 + 4, L1 - 30, 16):
            d.line((x, keel - 4, x, top(x) + 4), fill=(94, 26, 30))
        for row, yy in enumerate((top(100) + 8, top(100) + 20)):
            for x in range(L0 + 20 + row * 6, L1 - 40, 20):
                d.rectangle((x, yy - (x - L0) // 60 + 2, x + 5, yy - (x - L0) // 60 + 6), fill=INK, outline=WHITE)
        d.line((L0 + 4, top(L0 + 4) + 6, L1 - 30, top(L1 - 30) + 6), fill=OBSIDIAN, width=4)
        d.line((120, top(120) + 4, 120, 2), fill=INK, width=3)                                 # mast
        d.line((100, 14, 140, 14), fill=INK, width=2)
        d.rectangle((140, 12, 152, 18), fill=FLAG, outline=INK)
    # scaffold: posts, planks, ladders
    sc = rng.sample(range(30, 210, 30), 3) if stage != 1 else [40, 100, 170]
    for x in sc:
        d.line((x, top(x) - 12, x, keel + 8), fill=INK, width=2)
        d.line((x, top(x) - 12, x, keel + 8), fill=WOOD_DARK)
    d.line((sc[0], top(sc[0]) - 8, sc[-1] + 14, top(sc[-1]) - 8), fill=INK, width=3)
    d.line((sc[0], top(sc[0]) - 8, sc[-1] + 14, top(sc[-1]) - 8), fill=WOOD_LIGHT)
    ladder_v(d, sc[0] - 8, top(sc[0]) - 6, keel + 8)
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


def black_sash(sprite):
    return armband(sprite)


# ---------- the layout ----------

TOWN = [(10, 70), (130, 40), (300, 56), (430, 30), (560, 54), (700, 22), (860, 36), (1010, 18), (1262, 16),
        (1262, 445), (1180, 478), (1052, 525), (1040, 806), (10, 806)]
SEA_EAST = [(1262, 0), (1280, 0), (1280, 896), (1040, 896), (1040, 806), (1052, 525), (1180, 478), (1262, 445)]
SEA_SOUTH = [(0, 806), (1040, 806), (1040, 896), (0, 896)]
LANDING_QUAY = [(10, 702), (372, 700), (394, 722), (382, 760), (390, 806), (10, 806)]
CRANE_QUAY = [(396, 770), (736, 770), (748, 806), (396, 806)]
DD = (918, 120, 1244, 420)       # the dry dock, outer edge of the rim
DD_IN = (938, 140, 1224, 400)    # inside the rim
DD_FLOOR_Y = 190                 # where the north wall ends and the basin floor starts
KEEL_Y = 326
CRANE_YARD = [(436, 486), (600, 480), (740, 490), (750, 640), (740, 772), (436, 772)]
SLIP_ZONE = [(756, 520), (1040, 520), (1040, 806), (756, 806)]
ADM_AT = (544, 304)              # left edge and bottom of the Admiralty sprite
ROPE_AT = (22, 300)
TERRACE = [(530, 304), (880, 304), (890, 340), (880, 372), (540, 372), (528, 340)]

# streets: (control points, width)
STREETS = [
    ([(200, 704), (206, 650), (176, 590), (214, 530), (258, 478), (300, 424), (328, 372), (320, 332)], 24),   # landing -> up the quarter
    ([(30, 322), (150, 324), (260, 330), (360, 328), (460, 336), (540, 352)], 18),                              # rope walk front lane
    ([(460, 336), (500, 400), (540, 470), (580, 540), (588, 612), (586, 700), (600, 740)], 24),                 # to the crane yard
    ([(584, 700), (640, 704), (720, 690), (745, 652), (772, 624), (880, 622), (900, 590)], 22),                 # yard -> slipways, then through the skeleton
    ([(900, 590), (900, 540), (888, 470), (860, 410), (846, 380)], 22),                                         # slipways -> admiralty terrace
    ([(860, 304), (872, 262), (896, 236), (928, 232)], 14),                                                     # admiralty -> dry dock
    ([(16, 756), (200, 752), (380, 758), (480, 770), (640, 780), (740, 778)], 20),                              # shore road
    ([(30, 400), (110, 392), (176, 400)], 10), ([(60, 470), (120, 476), (180, 470)], 10),
    ([(250, 520), (330, 540), (400, 530), (436, 520)], 10), ([(60, 560), (130, 570), (176, 586)], 10),
    ([(230, 640), (300, 650), (380, 640), (420, 660)], 10), ([(60, 640), (150, 650), (206, 650)], 10),
    ([(30, 690), (112, 686), (200, 692)], 9),
    ([(300, 424), (380, 420), (436, 430)], 10), ([(120, 392), (118, 350)], 9), ([(340, 600), (380, 570), (388, 540)], 9),
    ([(540, 352), (610, 372), (700, 372), (790, 372)], 16),
    ([(60, 230), (150, 236), (250, 226), (350, 232), (420, 226)], 10),
    ([(60, 176), (140, 170), (230, 176), (330, 170), (420, 180)], 9),
    ([(540, 300), (500, 250), (470, 190), (440, 130)], 12),
    ([(940, 440), (1010, 436), (1080, 446), (1150, 440), (1230, 432)], 12),
    ([(960, 104), (1040, 112), (1120, 106), (1200, 112)], 10),
    ([(1010, 440), (1000, 480), (960, 520)], 9),
]

# how many hackers: positions (x, bottom), spread over the crane yard, the rope walk and the slipways
HACKERS = [("crane yard", 520, 600), ("crane yard", 660, 756), ("rope walk", 280, 330), ("rope walk loft", 226, 264),
           ("slipways", 846, 668), ("slipways", 960, 590)]
BOJKO_AT = (1112, 384)
PARTY_AT = (236, 790)
KEY_HOUSE = (226, 612)           # the stacked hull house with the outside ladder: left edge, bottom
KEY = hull_house(2026, floors=2, ladder=True)
SHOP_AT = (86, 640)
SKELETON_AT = (770, 618)
MARKERS_MAP = {                  # numbered connections that start outdoors: number -> (x, y) on the map
    1: (SHOP_AT[0] + 14, SHOP_AT[1] + 10), 2: (KEY_HOUSE[0] + KEY.info['door'][0], KEY_HOUSE[1] + 9),
    3: (KEY_HOUSE[0] + KEY.info['ladder'][0], KEY_HOUSE[1] - FH + 2),
    4: (167, 292), 6: (446, 236), 7: (551, 262), 8: (708, 296), 11: (870, 296), 12: (944, 150), 13: (1212, 150),
    14: (766, 614), 15: (604, 766), 16: (1030, 380)}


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


def street_mask():
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    for pts, width in STREETS:
        w_pts = wobble(pts, 3, 14, seed=len(pts) + int(pts[0][0]))
        d.line(w_pts, fill=255, width=width + 8, joint="curve")
    d.polygon(TERRACE, fill=255)
    return m


def region_mask(polys):
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    for poly in polys:
        d.polygon(poly, fill=255)
    return m


def pack(blocked, region, rows, make, seed, x_range, gap=(0, 0, 3, 5)):
    """Fill a region row by row from the south up with sprites, wall to wall. make(r) returns a sprite
    (image) and where in it the left wall starts. Sprites do not overlap streets or each other."""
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


def make_hull(r):
    sp = hull_house(r.randrange(10 ** 6))
    return sp, M - 2, sp.width - 2 * M + 4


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


def make_mixed(r):
    return make_hull(r) if r.random() < .8 else make_red(r)


def ground(img):
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, W, H), fill=ASH_DARK)
    speckle(img, [(0, 0), (W, 0), (W, H), (0, H)], (ASH, ASH_LIGHT, (70, 60, 66), (92, 82, 86)), 20000, 1)
    d.polygon(TOWN, fill=TOWN_FLOOR)
    speckle(img, TOWN, ((100, 72, 70), (136, 104, 98), (96, 68, 66), (146, 112, 104)), 20000, 2)
    # sea: murky, with a shallow rim where it meets the quays
    for poly in (SEA_EAST, SEA_SOUTH):
        d.polygon(poly, fill=SEA)
    r = random.Random(3)
    for poly in (SEA_EAST, SEA_SOUTH):
        speckle(img, poly, (SEA_DARK, SEA_DARK, SHALLOW, (70, 98, 108)), 4200, 4)
    for _ in range(90):
        x, y = r.randint(10, 1270), r.randint(814, 892)
        d.line((x, y, x + r.randint(5, 12), y), fill=SHALLOW)
    for _ in range(90):
        x, y = r.randint(1060, 1270), r.randint(500, 892)
        d.line((x, y, x + r.randint(5, 12), y), fill=SHALLOW)
    d.line(SEA_SOUTH[:2], fill=FOAM, width=2)
    d.line([(1040, 806), (1040, 526), (1052, 525), (1180, 478), (1262, 445)], fill=FOAM, width=2)
    d.polygon([(0, 806), (10, 806), (10, 812), (0, 812)], fill=SHALLOW)
    # quays
    d.polygon(LANDING_QUAY, fill=QUAY_DARK)
    d.polygon([(x, y - 3) for x, y in LANDING_QUAY[:-2]] + [(390, 800), (10, 800)], fill=QUAY)
    for x in range(14, 390, 8):
        d.line((x, 706, x, 798), fill=QUAY_LINE)
    for y in range(710, 800, 12):
        d.line((12, y, 388, y), fill=QUAY_LINE)
    speckle(img, LANDING_QUAY, (QUAY_DARK, (176, 160, 154), (150, 130, 128)), 2200, 5)
    d.polygon(CRANE_QUAY, fill=QUAY)
    for x in range(400, 745, 10):
        d.line((x, 772, x, 804), fill=QUAY_LINE)
    d.line([(10, 806), (390, 806)], fill=QUAY_DARK, width=3)
    d.line([(396, 806), (748, 806)], fill=QUAY_DARK, width=3)
    # crane yard floor: packed dark stone with oily patches
    d.polygon(CRANE_YARD, fill=YARD)
    speckle(img, CRANE_YARD, ((70, 54, 56), (112, 86, 82), (60, 46, 50)), 3000, 6)
    # slipway zone: stone apron
    d.polygon([(756, 522), (1040, 520), (1040, 806), (756, 806)], fill=(112, 82, 78))
    speckle(img, [(756, 522), (1040, 520), (1040, 806), (756, 806)], ((90, 66, 64), (130, 98, 92)), 2400, 7)
    # streets
    sm = street_mask()
    sd = ImageDraw.Draw(img)
    for pts, width in STREETS:
        w_pts = wobble(pts, 3, 14, seed=len(pts) + int(pts[0][0]))
        sd.line(w_pts, fill=STREET_EDGE, width=width + 3, joint="curve")
        sd.line(w_pts, fill=STREET, width=width, joint="curve")
        for (ax, ay), (bx, by) in zip(w_pts, w_pts[1:]):
            n = int(math.hypot(bx - ax, by - ay) / 5)
            for i in range(n):
                x, y = ax + (bx - ax) * i / n, ay + (by - ay) * i / n
                if i % 2:
                    sd.point((x + (i % 3) - 1, y + (i % 2)), fill=STREET_DOT)
    # admiralty terrace: a raised red-stone platform with a retaining wall
    sd.polygon(TERRACE, fill=STREET_EDGE)
    sd.polygon([(x, y) for x, y in TERRACE[:3] + [(884, 366), (538, 366), (532, 340)]], fill=(150, 104, 94))
    sd.rectangle((538, 360, 884, 372), fill=REDS[2], outline=INK)
    for x in range(542, 884, 8):
        sd.line((x, 361, x, 371), fill=REDS[0])
    for tx in (610, 676):                                                          # tunnels through the terrace wall
        sd.rectangle((tx, 362, tx + 14, 372), fill=INK)
        sd.ellipse((tx, 358, tx + 14, 366), fill=INK)
        sd.line((tx + 1, 372, tx + 13, 372), fill=BASIN_DARK)
    sd.rectangle((818, 356, 874, 380), fill=PAVE_DARK, outline=INK)               # steps up to the terrace
    for y in range(358, 380, 4):
        sd.line((819, y, 873, y), fill=STREET_EDGE)
    # crane rails run north-south, in pairs; sleepers between
    for rx in ((461, 543), (631, 713)):
        for y in range(486 if rx[0] < 500 else 500, 770, 6):
            sd.line((rx[0] - 3, y, rx[1] + 3, y), fill=WOOD_DARK)
        for x in rx:
            sd.line((x, 486 if rx[0] < 500 else 500, x, 770), fill=STEEL_DARK, width=3)
            sd.line((x - 1, 486 if rx[0] < 500 else 500, x - 1, 770), fill=STEEL)
    # slipways: three timber ways running into the water
    for y in (598, 688, 778):
        for yy in range(y, y + 14, 2):
            sd.line((760, yy, 1040, yy), fill=WOOD if (yy - y) % 4 == 0 else WOOD_DARK)
        for x in range(762, 1040, 12):
            sd.line((x, y - 1, x, y + 14), fill=WOOD_DARK)
        sd.polygon([(1030, y - 1), (1046, y + 2), (1046, y + 12), (1030, y + 14)], fill=SHALLOW)
    # the dry dock
    x0, y0, x1, y1 = DD
    ix0, iy0, ix1, iy1 = DD_IN
    sd.rectangle((x0 - 3, y0 - 3, x1 + 3, y1 + 3), fill=INK)
    sd.rectangle(DD, fill=QUAY)                                                    # rim walkway
    sd.rectangle(DD_IN, fill=INK)
    sd.rectangle((ix0 + 1, iy0 + 1, ix1 - 1, DD_FLOOR_Y), fill=(104, 78, 78))     # north wall face
    for yy in range(iy0 + 4, DD_FLOOR_Y, 8):
        sd.line((ix0 + 1, yy, ix1 - 1, yy), fill=(88, 64, 66))
        for xx in range(ix0 + (yy // 8 % 2) * 8, ix1, 16):
            sd.line((xx, yy, xx, yy + 8), fill=(88, 64, 66))
    for lx in (941, 1209):                                                         # ladders down the north wall
        sd.rectangle((lx - 3, 128, lx + 8, 139), fill=INK)
        ladder_v(sd, lx, 141, DD_FLOOR_Y + 3)
    sd.rectangle((ix0 + 1, DD_FLOOR_Y, ix1 - 1, iy1 - 1), fill=BASIN)              # basin floor
    for xx in range(ix0 + 4, ix1, 18):
        sd.line((xx, DD_FLOOR_Y + 1, xx, iy1 - 2), fill=(58, 48, 56))
    for yy in range(DD_FLOOR_Y + 6, iy1 - 2, 14):
        sd.line((ix0 + 1, yy, ix1 - 1, yy), fill=(58, 48, 56))
    for k in range(9):                                                             # puddles on the floor
        px, py = 960 + k * 30, 356 + (k * 17) % 34
        sd.ellipse((px, py, px + 22, py + 6), fill=WET)
    sd.rectangle((ix0 + 1, DD_FLOOR_Y, ix1 - 1, DD_FLOOR_Y + 3), fill=(40, 34, 42))   # shadow under the wall
    sd.line((ix0 + 1, 396, ix1 - 1, 396), fill=(40, 34, 42), width=2)
    sd.rectangle((ix0 + 1, iy0 + 1, ix0 + 6, iy1 - 1), fill=(84, 62, 64))           # west wall seen edge on
    sd.rectangle((ix1 - 6, iy0 + 1, ix1 - 1, iy1 - 1), fill=(84, 62, 64))
    sd.rectangle((ix0 + 1, iy0 + 1, ix1 - 1, iy0 + 4), fill=(60, 44, 48))
    # the sea gate (a caisson) on the east end
    sd.rectangle((1224, 190, 1244, 400), fill=OBSIDIAN, outline=INK)
    for yy in range(196, 396, 12):
        sd.line((1226, yy, 1242, yy), fill=OBS_MID)
    sd.rectangle((1226, 180, 1244, 192), fill=FLAG_D, outline=INK)
    sd.rectangle((1244, 150, 1262, 410), fill=SEA_DARK)                              # the sea behind the gate
    # rim details: bollards, a railing along the inner edge
    for xx in range(944, 1220, 14):
        sd.line((xx, 138, xx, 142), fill=INK)
    for xx in range(944, 1220, 14):
        sd.line((xx, 402, xx, 406), fill=INK)
    sd.line((938, 139, 1224, 139), fill=INK)
    sd.line((938, 401, 1224, 401), fill=INK)
    return sm


def sprites_and_props(arr_blocked):
    """Everything with a height: houses, big buildings, cranes, ships, props, people.
    Returns a list of (bottom, sprite, x) and the blocked mask after the houses."""
    S = []

    def put(sp, x, bottom):
        if sp is not None:
            S.append((int(bottom), sp, int(x)))

    # --- big buildings
    put(admiralty(), ADM_AT[0] - 4, ADM_AT[1])
    put(rope_walk(), ROPE_AT[0] - 14, ROPE_AT[1])
    put(flagship(), 946, KEEL_Y + 8)
    # --- gantry cranes in the crane yard (two on the west rail pair, one on the east pair)
    put(gantry(1), 450, 560)
    put(gantry(3, load=False), 450, 764)
    put(gantry(2), 620, 640)
    put(jib_crane(), 690, 792)
    put(jib_crane(flip=True, big=True), 358, 794)
    # --- the slipways: the northern ship is the skeleton you can walk through
    put(ship_frame(1, 2), SKELETON_AT[0], SKELETON_AT[1])
    put(ship_frame(0, 1), 770, 708)
    put(ship_frame(2, 3), 770, 798)
    # --- ships and boats in the water
    put(moored_ship(11, 130), 1066, 836)
    put(moored_ship(12, 100), 1130, 744)
    put(moored_ship(13, 110), 1100, 640)
    put(moored_ship(14, 120), 560, 872)
    put(moored_ship(15, 90), 300, 866)
    for x, y in ((420, 846), (880, 852), (980, 876), (1210, 560), (40, 850), (680, 850)):
        put(rowboat(RUST if (x // 7) % 2 else (90, 70, 70)), x, y)
    put(moored_ship(16, 100), 60, 872)
    for x, y in ((190, 850), (480, 852), (760, 866), (1020, 884)):
        put(rowboat((70, 66, 80)), x, y)
    put(barge(3), 190, 876)
    put(barge(1), 420, 808)
    put(barge(2), 806, 808)
    # --- hand-placed houses: the key stacked hull house and the shop
    key = KEY
    put(key, KEY_HOUSE[0], KEY_HOUSE[1])
    shop = make_red(random.Random(5), (1,), (40,), ("tile",))[0]
    sdr = ImageDraw.Draw(shop)
    for i, x in enumerate(range(M - 2, M + 42, 4)):
        sdr.rectangle((x, shop.height - 22, x + 4, shop.height - 17), fill=FLAG if i % 2 else WHITE, outline=INK)
    sdr.rectangle((M + 6, shop.height - 12, M + 16, shop.height - 4), fill=(190, 130, 70), outline=INK)
    sdr.rectangle((M + 20, shop.height - 12, M + 34, shop.height - 4), fill=(120, 160, 90), outline=INK)
    put(shop, SHOP_AT[0] - M, SHOP_AT[1])
    blocked = arr_blocked.copy()

    def block(x, y, w, h):
        blocked[max(0, y):y + h, max(0, x):x + w] = True
    block(ADM_AT[0] - 8, ADM_AT[1] - 222, 344, 224)
    block(ROPE_AT[0] - 14, ROPE_AT[1] - 118, 472, 120)
    block(DD[0] - 6, DD[1] - 8, 340, DD[3] - DD[1] + 10)
    block(756, 500, 300, 310)
    block(1070, 0, 120, 112)
    block(KEY_HOUSE[0] - 4, KEY_HOUSE[1] - key.height + 8, key.width + 8, key.height)
    block(SHOP_AT[0] - 6, SHOP_AT[1] - shop.height + 8, 60, shop.height)
    # crane rails stay free of stacks
    yard_blocked = blocked.copy()
    for rx in (461, 543, 631, 713):
        yard_blocked[486:790, rx - 7:rx + 8] = True
    for bx, by in ((450, 560), (450, 764), (620, 640)):
        yard_blocked[by - 24:by + 2, bx:bx + 104] = True
    quarter = region_mask([[(14, 356), (150, 340), (300, 346), (432, 336), (446, 420), (430, 560), (410, 700), (14, 700)]])
    lofts = region_mask([[(20, 30), (420, 30), (430, 186), (24, 190)]])
    west_ann = region_mask([[(446, 100), (536, 90), (542, 306), (446, 310)]])
    centre = region_mask([[(560, 388), (790, 388), (800, 480), (610, 488), (566, 470)]])
    dock_n = region_mask([[(926, 20), (1254, 20), (1254, 112), (926, 112)]])
    dock_s = region_mask([[(924, 428), (1236, 428), (1240, 456), (1180, 476), (1050, 516), (924, 516)]])
    north_yard = region_mask([[(446, 346), (536, 346), (560, 480), (446, 486)]])
    hill = region_mask([[(548, 30), (876, 30), (876, 76), (548, 76)]])
    yard = region_mask([CRANE_YARD])
    small = lambda r: make_red(r, (1,), (18, 20, 24), ("tile", "flat"))
    tasks = (
        (quarter, range(700, 344, -2), make_hull, 11, (16, 440)),
        (quarter, range(700, 344, -2), small, 21, (16, 440)),
        (lofts, range(186, 36, -2), lambda r: make_red(r, (1, 2), (22, 26, 30), ("tile", "stepped")), 12, (22, 424)),
        (west_ann, range(306, 96, -2), lambda r: make_red(r, (2, 3), (22, 26), ("tile", "stepped")), 13, (448, 540)),
        (centre, range(484, 392, -2), lambda r: make_red(r, (1, 2), (24, 28, 32), ("tile", "flat", "stepped")), 14, (562, 796)),
        (dock_n, range(110, 26, -2), lambda r: make_red(r, (1, 2), (28, 34, 40), ("flat", "tile")), 15, (928, 1250)),
        (dock_s, range(514, 432, -2), lambda r: make_red(r, (1, 2), (30, 36, 44), ("flat", "tile", "stepped")), 16, (926, 1234)),
        (north_yard, range(484, 350, -2), make_hull, 18, (448, 560)),
        (north_yard, range(484, 350, -2), small, 19, (448, 560)),
        (hill, range(76, 36, -2), small, 17, (550, 874)),
    )
    for region, rows, make, seed, xr in tasks:
        for bottom, sp, x in pack(blocked, region, rows, make, seed, xr):
            put(sp, x, bottom)
            blocked[max(0, bottom - sp.height + 12):bottom + 1, x:x + sp.width] = True
    junk = [lambda r: crate(), lambda r: barrel(), lambda r: barrel(TAR), lambda r: rope_coil(), lambda r: timber_pile(r.randrange(99)),
            lambda r: upturned_boat(r.randrange(99)), lambda r: wash_post(r.randrange(99)), lambda r: well(),
            lambda r: obsidian_block(r.randrange(99)), lambda r: stall(r.choice((FLAG, WHITE_D)))]
    for bottom, sp, x in scatter(blocked, quarter, 70, 41, junk):
        put(sp, x, bottom)
        blocked[max(0, bottom - sp.height + 8):bottom + 2, x - 2:x + sp.width + 2] = True
    for bottom, sp, x in scatter(blocked, region_mask([[(930, 424), (1240, 424), (1240, 470), (1180, 480), (1050, 524), (930, 520)]]), 12, 42, junk):
        put(sp, x, bottom)
    for bottom, sp, x in scatter(blocked, region_mask([[(446, 100), (546, 90), (550, 310), (446, 314)], [(20, 30), (430, 30), (430, 190), (20, 190)]]), 26, 43, junk):
        put(sp, x, bottom)
    # crane yard: stacks of plates wherever there is room
    for bottom, sp, x in pack(yard_blocked, yard, range(770, 396, -3), lambda r: (plate_stack(r.randrange(10 ** 6)), 2, 30), 31,
                              (440, 744), gap=(4, 8, 12, 18)):
        put(sp, x, bottom)
    # --- props
    # landing quay: freight
    put(lasta(), 50, 784)
    for x, y in ((214, 772), (252, 762), (330, 750), (350, 782), (22, 726), (300, 792), (368, 718), (20, 786), (170, 716), (130, 718)):
        put(crate(), x, y)
    for x, y in ((228, 776), (340, 766), (36, 730), (278, 724)):
        put(barrel(), x, y)
    for x, y in ((280, 788), (120, 734), (316, 738), (60, 800), (388, 800)):
        put(bollard(), x, y)
    put(plate_stack(1), 262, 742)
    put(plate_stack(2), 96, 728)
    put(plate_stack(8), 330, 726)
    put(rope_coil(), 196, 800)
    put(lamp(), 200, 738)
    put(lamp(), 366, 742)
    put(jib_crane(), 316, 772)
    # worker quarter: barrels and crates in the lanes, a stall and a handcart
    for x, y in ((156, 600), (270, 470), (318, 702), (360, 540), (130, 430), (88, 520), (390, 680)):
        put(barrel(), x, y)
    for x, y in ((190, 566), (298, 440), (60, 600), (380, 600), (150, 686)):
        put(crate(), x, y)
    put(stall(FLAG), 230, 586)
    put(stall(WHITE_D), 258, 586)
    put(cart(), 330, 642)
    put(lamp(), 214, 540)
    put(lamp(), 190, 662)
    # rope walk: coils and tar barrels in front
    for x, y in ((90, 322), (150, 330), (220, 326), (310, 330), (402, 326)):
        put(rope_coil(), x, y)
    put(barrel(TAR), 380, 332)
    put(barrel(TAR), 392, 328)
    # crane yard extras
    for x, y in ((500, 600), (610, 600), (676, 610), (520, 770), (644, 766)):
        put(crate(), x, y)
    for x, y in ((470, 602), (640, 706), (730, 772)):
        put(rope_coil(), x, y)
    put(capstan(), 742, 704)
    put(capstan(), 540, 399)
    put(lamp(), 592, 560)
    put(lamp(), 592, 760)
    # slipway props
    for x, y in ((774, 552), (1000, 750), (1002, 656), (1000, 566), (1014, 800), (770, 650)):
        put(timber_pile(x), x, y)
    for x, y in ((800, 586), (790, 800), (990, 802)):
        put(barrel(TAR), x, y)
    put(lamp(), 760, 640)
    put(lamp(), 760, 740)
    # admiralty terrace and gate
    for x in (600, 650, 790, 880):
        put(lamp(), x, 372)
    put(flagpole(40), 548, 370)
    put(capstan(), 572, 396)
    put(capstan(), 790, 398)
    # the hill behind the Admiralty: black rock and a memorial of cloth and candles
    for k, x in enumerate((560, 600, 640, 760, 800, 840)):
        put(obsidian_block(k), x, 74 + (k % 3) * 4)
    # dry dock: a crane on the north rim, bollards along both rims, lamps, a winch
    put(jib_crane(big=True), 1060, 140)
    for x in range(990, 1210, 36):
        put(bollard(), x, 142)
    for x in range(976, 1210, 42):
        put(bollard(), x, 415)
    put(capstan(), 1190, 146)
    put(lamp(), 1210, 148)
    put(lamp(), 1000, 114)
    put(lamp(), 1230, 114)
    put(timber_pile(3), 1176, 416)
    put(timber_pile(4), 960, 418)
    put(rope_coil(), 1040, 418)
    # shores: timbers from the hull to the basin floor, in front of the ship
    for x in range(984, 1200, 30):
        sp, dd = canvas(28, 30)
        dd.line((2, 2, 22, 28), fill=INK, width=4)
        dd.line((2, 2, 22, 28), fill=WOOD_LIGHT, width=2)
        dd.rectangle((18, 26, 27, 29), fill=WOOD_DARK, outline=INK)
        put(sp, x, KEEL_Y + 40)
    # keel blocks under the hull
    for x in range(960, 1210, 22):
        sp, dd = canvas(16, 9)
        dd.rectangle((0, 0, 14, 8), fill=WOOD_DARK, outline=INK)
        put(sp, x, KEEL_Y + 9)
    return S, {}, blocked


def upturned_boat(seed):
    r = random.Random(seed)
    img, d = canvas(32, 13)
    c = r.choice((RUST, (90, 70, 70), (70, 66, 80), FLAG_D))
    d.pieslice((0, 0, 31, 22), 180, 360, fill=c, outline=INK)
    d.line((2, 11, 29, 11), fill=INK)
    d.line((15, 1, 15, 10), fill=shade(c, 30))
    return img


def wash_post(seed):
    r = random.Random(seed)
    img, d = canvas(30, 30)
    d.line((2, 3, 2, 29), fill=INK, width=2)
    d.line((27, 3, 27, 29), fill=INK, width=2)
    laundry(d, 2, 5, 27, 5, r, 4)
    return img


def well():
    img, d = canvas(20, 22)
    d.rectangle((3, 10, 16, 20), fill=REDS[2], outline=INK)
    d.ellipse((3, 7, 16, 13), fill=BASIN_DARK, outline=INK)
    d.line((4, 3, 4, 11), fill=INK, width=2)
    d.line((15, 3, 15, 11), fill=INK, width=2)
    d.line((3, 3, 16, 3), fill=WOOD_DARK, width=2)
    return img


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


def people(S, anchors):
    """People: the party, Bojko, the hackers, sentries, townspeople."""
    def put(sp, x, bottom):
        if sp is not None:
            S.append((int(bottom), sp, int(x)))

    r = random.Random(99)
    for k, path in enumerate(("player_blue.png", "smokva/donat.png", "skamp/opto.png", "iskra/npcs/veki.png")):
        put(load_sprite(ROOT / "assets/art" / path), PARTY_AT[0] + k * 20, PARTY_AT[1])
    put(sprite_crop("phoenix/bojko.png"), BOJKO_AT[0], BOJKO_AT[1])
    for (_, x, y), sp in zip(HACKERS, hacker_sprites()):
        put(sp, x, y)
    sent = sentry_sprites()
    for k, (x, y) in enumerate(((690, 374), (766, 374), (570, 374), (832, 374), (748, 330), (708, 330), (880, 236), (862, 308),
                                (954, 146), (1140, 146), (1060, 412), (1200, 412), (250, 700), (462, 342), (896, 520))):
        put(sent[k % 3], x, y)
    # townspeople: workers in the quarter and on the quay, a few in the yards
    spots = [(180, 690), (160, 650), (210, 600), (240, 540), (290, 500), (320, 450), (130, 570), (84, 520), (350, 610), (394, 560),
             (60, 430), (200, 440), (110, 650), (70, 690), (330, 720), (110, 746), (300, 756), (430, 750), (520, 752), (600, 745),
             (480, 470), (520, 430), (560, 620), (590, 560), (650, 700), (680, 590), (710, 660), (830, 700), (860, 620), (800, 560),
             (884, 480), (862, 430), (660, 420), (740, 450), (620, 410), (60, 312), (180, 318), (330, 318), (430, 330)]
    for k, (x, y) in enumerate(spots):
        put(townsfolk(1000 + k), x, y)
    return S


def draw_sprites(img, S):
    S.sort(key=lambda s: (s[0], s[2]))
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
    """Washing lines over the lanes, pennants over the streets, mourning banners on the lampposts."""
    d = ImageDraw.Draw(img)
    r = random.Random(41)
    for _ in range(26):                                   # laundry lines in the quarter
        y = r.randint(420, 680)
        x = r.randint(30, 380)
        if img.getpixel((x, y + 14))[:3] in (PAVE, PAVE_DARK, PAVE_EDGE):
            laundry(d, x, y, x + r.randint(18, 34), y + r.randint(-4, 4), r, 3)
    for y, xa, xb in ((372, 560, 700), (372, 754, 880), (336, 60, 400), (770, 400, 740)):
        n = (xb - xa) // 14
        d.line([(xa + i * 14, y - 22 + math.sin(i / n * math.pi) * 3) for i in range(n + 1)], fill=(60, 52, 58))
        for i in range(n):
            x = xa + i * 14 + 5
            yy = y - 20 + math.sin(i / n * math.pi) * 3
            c = FLAG if i % 3 == 0 else WHITE if i % 3 == 1 else MOURN
            d.polygon([(x, yy), (x + 6, yy), (x + 3, yy + 7)], fill=c, outline=INK)


def route_overlay(img):
    d = ImageDraw.Draw(img)
    pts = [(130, 772), (170, 742), (200, 704), (204, 650), (178, 590), (216, 530), (258, 478), (300, 424), (330, 372), (330, 336),
           (400, 330), (470, 338), (500, 400), (540, 470), (580, 540), (588, 612), (586, 700), (640, 704), (720, 690),
           (745, 652), (772, 624), (880, 622), (900, 590), (900, 540), (888, 470), (860, 410), (846, 380), (846, 350),
           (800, 332), (740, 322), (708, 306), (708, 298), (790, 298), (868, 298), (872, 262), (896, 236), (926, 232),
           (928, 200), (928, 146), (944, 146), (944, 190), (944, 350), (960, 386), (1090, 388)]
    dashed(d, pts, (20, 60, 26), 7, 2, 6)
    dashed(d, pts, GREEN, 7, 2, 4)
    last, prev = pts[-1], pts[-2]
    a = math.atan2(last[1] - prev[1], last[0] - prev[0])
    tip = (last[0] + math.cos(a) * 13, last[1] + math.sin(a) * 13)
    d.polygon([tip, (last[0] + math.cos(a + 2.5) * 10, last[1] + math.sin(a + 2.5) * 10),
               (last[0] + math.cos(a - 2.5) * 10, last[1] + math.sin(a - 2.5) * 10)], fill=GREEN, outline=INK)


def red_lines(img):
    d = ImageDraw.Draw(img)
    gang = [(448, 238), (480, 216), (516, 226), (548, 262)]               # loft gangway, over the lane
    dashed(d, gang, WHITE, 5, 3, 5)
    dashed(d, gang, ROUTE, 5, 3, 3)
    drain = [(604, 752), (640, 758), (700, 750), (760, 716), (840, 640), (900, 550), (960, 480), (1010, 440), (1034, 414), (1030, 392)]
    dashed(d, drain, WHITE, 3, 5, 4)                                       # drain tunnel, underground
    dashed(d, drain, ROUTE, 3, 5, 2)
    d.rectangle((1022, 384, 1038, 394), fill=INK, outline=WHITE)           # the hatch in the basin floor
    d.line((1024, 389, 1036, 389), fill=STEEL)
    d.rectangle((597, 746, 611, 756), fill=INK, outline=WHITE)             # the grate in the crane yard
    for x in range(599, 610, 3):
        d.line((x, 747, x, 755), fill=STEEL_DARK)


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
    for text, x, y in (("1 LANDING: freight quay, the Lasta", 170, 690), ("2 WORKER QUARTER", 150, 358), ("STACKED HULL HOUSES", 280, 492),
                       ("3 ROPE WALK and SAIL LOFTS", 120, 186), ("4 CRANE YARD", 520, 408), ("5 SLIPWAYS", 850, 496),
                       ("6 ADMIRALTY (Bojko's HQ)", 830, 208), ("7 GREAT DRY DOCK: the flagship", 1080, 168),
                       ("HARBOUR", 880, 866), ("SHOP", 112, 586), ("WALK-THROUGH SKELETON", 990, 630), ("BOJKO", 1114, 398),
                       ("YOUR PARTY", 268, 806), ("SEA GATE", 1236, 424), ("TERRACE", 760, 340), ("KALAFAT", 70, 12)):
        sign(img, x, y, text, bg=GOLD if text != "KALAFAT" else INK, fg=INK if text != "KALAFAT" else (236, 230, 214))


def exterior():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    sm = ground(img)
    S, _, blocked = sprites_and_props(np.array(sm) > 0)
    S = people(S, {})
    chimneys, fires = draw_sprites(img, S)
    smoke(img, chimneys)
    glow(img, fires)
    overlays(img)
    red_lines(img)
    route_overlay(img)
    hacker_marks(img)
    d = ImageDraw.Draw(img)
    for n in MARKERS_MAP:
        marker(d, MARKERS_MAP[n][0], MARKERS_MAP[n][1], n, 8)
    label_all(img)
    return img, S


# ======================================================================================
# levels sheet
# ======================================================================================

LEGEND = [
    "1  Shop door: street -> shop",
    "2  Stacked hull house door: lane -> ground room",
    "3  Outside ladder: lane -> upper room (balcony door)",
    "4  Rope walk door: front lane -> hall",
    "5  Stair: rope walk hall <-> sail lofts (upper floor)",
    "6  Loft gangway door: sail lofts -> plank gangway (red line)",
    "7  Admiralty west door: gangway (red line) -> portrait gallery (1st floor)",
    "8  Admiralty front doors: terrace -> officers' hall (ground floor)",
    "9  Great stair: officers' hall <-> portrait gallery",
    "10 Tower stair: portrait gallery <-> map room (2nd floor)",
    "11 Admiralty east door: officers' hall -> side street to the dock",
    "12 Rim ladder (west): dock rim -> basin floor",
    "13 Rim ladder (east, by the sea gate): dock rim -> basin floor",
    "14 Skeleton ladder: slipway ground <-> ship skeleton deck",
    "15 Drain grate (red line): crane yard -> drain tunnel",
    "16 Drain hatch (red line): drain tunnel -> basin floor, under the hull",
]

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
    # stair 9 (ground -> first), on the right: a zigzag of treads
    for k in range(10):
        d.rectangle((126 + k * 3, gy - k * 3 - 2, 129 + k * 3, gy - k * 3 + 1), fill=WOOD_LIGHT, outline=INK)
    # first floor: portrait gallery
    f1 = base - 2 * FL + 3
    for x in range(26, 150, 11):
        frame_portrait(d, x, f1 + 4, rng)
    d.rectangle((14, f1 + 18, 34, f1 + 21), fill=WOOD, outline=INK)
    d.rectangle((72, f1 + 12, 84, f1 + 22), fill=OBS_MID, outline=INK)
    d.ellipse((74, f1 + 8, 82, f1 + 14), fill=OBSIDIAN, outline=INK)
    d.rectangle((x0, f1 + 4, x0 + 6, f1 + 22), fill=PLASTER)                # door 7, west
    for k in range(10):                                                    # stair 10 (first -> second), on the left
        d.rectangle((24 + k * 3, f1 + 22 - k * 3 - 2 - 0, 27 + k * 3, f1 + 22 - k * 3 + 1), fill=WOOD_LIGHT, outline=INK) if False else None
    # second floor: map room
    f2 = base - 3 * FL + 3
    d.ellipse((52, f2 + 17, 120, f2 + 22), fill=WOOD_DARK, outline=INK)
    d.rectangle((60, f2 + 14, 112, f2 + 18), fill=PLASTER, outline=INK)
    for x in (66, 96):
        d.rectangle((x, f2 + 10, x + 5, f2 + 14), fill=FLAG, outline=INK)
    d.rectangle((24, f2 + 3, 44, f2 + 14), fill=PLASTER_D, outline=INK)     # wall chart
    d.line((28, f2 + 10, 34, f2 + 6), fill=FLAG_D)
    d.line((128, f2 + 22, 142, f2 + 12), fill=STEEL, width=2)              # telescope
    ladder_v(d, 150, f2 - 4, f2 + 22)                                       # ladder to the clock works
    # the stairs between the floors, drawn as diagonal flights with a rail
    d.line((126, gy - 30, 126 + 30, gy), fill=INK, width=2) if False else None
    for k in range(9):
        d.rectangle((38 + k * 3, f1 + 22 - k * 3 - 3 + 30 * 0, 41 + k * 3, f1 + 22 - k * 3 - 0), fill=WOOD_LIGHT, outline=INK) if False else None
    # stairs 10: left, rising to the right
    for k in range(9):
        d.rectangle((22 + k * 3, f1 + 21 - k * 3, 25 + k * 3, f1 + 24 - k * 3), fill=WOOD_LIGHT, outline=INK) if False else None
    img.info["ys"] = (gy, f1, f2)
    return img


def basin_plan():
    """The basin floor seen from above: the hull overhead (dashed), keel blocks, shores, the drain
    channel, the two rim ladders, the hatch from the drain tunnel and the sea gate."""
    img, d = pcanvas(232, 132)
    tiles(d, (3, 12, 228, 128), (74, 64, 72), (66, 56, 64))
    d.rectangle((3, 3, 228, 12), fill=(104, 78, 78), outline=INK)              # north wall (seen from above)
    for x in range(8, 228, 16):
        d.line((x, 4, x, 11), fill=(88, 64, 66))
    d.rectangle((3, 12, 228, 14), fill=(40, 34, 42))
    d.rectangle((3, 120, 228, 128), fill=QUAY, outline=INK)                    # south rim walkway
    for x in range(10, 226, 16):
        d.rectangle((x, 122, x + 3, 125), fill=OBSIDIAN, outline=INK)
    d.rectangle((216, 12, 228, 120), fill=OBSIDIAN, outline=INK)               # sea gate
    for y in range(16, 118, 8):
        d.line((218, y, 226, y), fill=OBS_MID)
    d.rectangle((209, 52, 216, 76), fill=STEEL_DARK, outline=INK)              # gate winch and sluice
    d.rectangle((6, 32, 14, 100), fill=WET)
    d.rectangle((14, 62, 214, 70), fill=WET)                                    # the drain channel under the keel
    hull = [(14, 44), (180, 36), (210, 66), (180, 96), (14, 88)]
    d.polygon(hull, outline=WHITE, fill=None)
    for a, b in zip(hull, hull[1:] + hull[:1]):
        dashed(d, [a, b], WHITE, 4, 3, 1)
    for x in range(26, 200, 12):                                                # keel blocks
        d.rectangle((x, 64, x + 6, 70), fill=WOOD_DARK, outline=INK)
    for x in range(38, 200, 22):                                                # shores on both sides
        d.line((x, 40, x - 6, 28), fill=WOOD_LIGHT, width=2)
        d.line((x, 92, x - 6, 106), fill=WOOD_LIGHT, width=2)
    for x in range(12, 40, 6):                                                  # stern: chain and anchor pile
        d.rectangle((x, 100, x + 4, 103), fill=STEEL_DARK)
    d.rectangle((104, 114, 118, 119), fill=INK, outline=WHITE)                  # hatch 16
    d.line((106, 116, 116, 116), fill=STEEL)
    for lx in (7, 205):                                                         # ladders 12, 13
        ladder_v(d, lx, 4, 24)
    d.rectangle((24, 100, 36, 112), fill=WOOD, outline=INK)                     # crates
    d.rectangle((38, 104, 48, 112), fill=WOOD, outline=INK)
    return img


def rope_hall():
    """The rope walk hall, from above: three long strands laid out on trestles, spinning wheels at the
    west end, tar bath and hemp at the east end, arched doors along the south wall."""
    w, h = 436, 38
    img, d = pcanvas(w, h)
    planks(d, (3, 3, w - 4, h - 4), (152, 112, 80), (140, 100, 70), 4)
    for yy, c in ((10, ROPE), (18, ROPE_DARK), (26, ROPE)):
        d.line((26, yy, w - 36, yy), fill=c, width=3)
        for x in range(28, w - 36, 6):
            d.point((x, yy - 1), fill=shade(c, 30))
            d.point((x + 3, yy + 1), fill=shade(c, -40))
    for x in range(40, w - 40, 26):
        d.rectangle((x, 6, x + 2, 30), fill=WOOD_DARK, outline=INK)
    for k in range(6):                                                         # spinning wheels
        cx = 10 + k * 3
        d.ellipse((6 + (k % 2) * 4, 6 + k * 4, 14 + (k % 2) * 4, 14 + k * 4), fill=STEEL_DARK, outline=INK)
    d.rectangle((w - 30, 6, w - 16, 20), fill=TAR, outline=INK)                # tar bath
    d.ellipse((w - 28, 8, w - 18, 18), fill=(70, 62, 66))
    for x, y in ((w - 14, 6), (w - 14, 14), (w - 26, 24)):
        d.rectangle((x, y, x + 9, y + 6), fill=HEMP, outline=INK)               # hemp bales
    for x in range(20, w - 10, 40):                                             # arched doors on the south wall
        gap(d, x, h - 4, x + 10, h - 1, (132, 88, 66))
    stair(d, w - 12, 20, 9, 14, vertical=True)                                  # stair 5 up to the lofts
    return img


def rope_lofts():
    """The sail lofts one floor up, from above: four lofts on the hall roof joined by a plank walk."""
    w, h = 436, 38
    img, d = pcanvas(w, h)
    d.rectangle((3, 3, w - 4, h - 4), fill=(96, 70, 66))
    for x in range(3, w - 4, 8):
        d.line((x, 3, x, h - 4), fill=(86, 62, 60))
    d.rectangle((3, 28, w - 4, 34), fill=WOOD_LIGHT, outline=INK)               # the plank walk along the front
    for lx, lw in ((36, 70), (156, 60), (256, 84), (366, 56)):
        planks(d, (lx, 5, lx + lw, 26), (170, 130, 90), (156, 118, 82), 4)
        d.rectangle((lx, 5, lx + lw, 26), outline=INK, width=2)
        gap(d, lx + lw // 2 - 4, 25, lx + lw // 2 + 4, 28, (132, 88, 66))
        d.rectangle((lx + 4, 9, lx + 24, 16), fill=SAIL, outline=INK)           # sail tables with cloth
        d.line((lx + 6, 12, lx + 22, 12), fill=(190, 176, 150))
        d.rectangle((lx + lw - 20, 8, lx + lw - 6, 12), fill=SAIL, outline=INK)  # rolls of sailcloth
        d.rectangle((lx + lw - 20, 15, lx + lw - 6, 19), fill=(236, 226, 200), outline=INK)
        d.rectangle((lx + lw // 2 - 5, 6, lx + lw // 2 + 5, 10), fill=INK)      # hoist hatch
    d.rectangle((420, 6, 430, 26), fill=INK)
    stair(d, 408, 8, 9, 14)                                                     # stair 5 arrives in the east loft
    gap(d, 421, 12, 425, 24, (150, 110, 80))                                    # door 6 to the gangway
    return img


def house_ground():
    img, d = pcanvas(40, 34)
    planks(d, (2, 2, 37, 31), WOODFLOOR, WOODFLOOR_B, 4)
    d.rectangle((3, 3, 10, 10), fill=STEEL_DARK, outline=INK)                  # stove
    d.ellipse((5, 5, 8, 8), fill=INK)
    d.rectangle((3, 12, 14, 18), fill=(220, 210, 190), outline=INK)            # bunk
    d.rectangle((3, 12, 14, 14), fill=FLAG)
    table(d, 20, 12, 10, 7)
    chair(d, 22, 21)
    chair(d, 26, 8)
    d.ellipse((30, 3, 36, 9), fill=STEEL, outline=INK)                          # round hatch to the upper room
    d.rectangle((14, 31, 26, 34), fill=(132, 88, 66), outline=WHITE_D)         # door 2
    for x in (6, 32):
        d.ellipse((x, 0, x + 3, 3), fill=(214, 196, 150), outline=INK)
    return img


def house_upper():
    img, d = pcanvas(40, 34)
    planks(d, (2, 2, 37, 31), WOODFLOOR, WOODFLOOR_B, 4)
    for x in (4, 22):
        d.rectangle((x, 4, x + 11, 11), fill=(220, 210, 190), outline=INK)     # beds
        d.rectangle((x, 4, x + 3, 11), fill=FLAG_D)
    d.ellipse((30, 20, 36, 26), fill=STEEL, outline=INK)                       # hatch down
    d.line((4, 20, 28, 20), fill=(60, 52, 58))                                 # washing line
    for x in (8, 14, 21):
        d.rectangle((x, 20, x + 3, 25), fill=rnd_cloth(x), outline=INK)
    d.rectangle((37, 14, 39, 26), fill=(150, 110, 80), outline=WHITE_D)        # balcony door, outside ladder (3)
    for x in (6, 22, 32):
        d.ellipse((x, 0, x + 3, 3), fill=(214, 196, 150), outline=INK)
    return img


def rnd_cloth(x):
    return (WHITE, FLAG, WHITE_D, (120, 70, 70))[x % 4]


def shop_plan():
    img, d = pcanvas(46, 34)
    planks(d, (2, 2, 43, 31), (170, 130, 96), (156, 118, 86), 4)
    d.rectangle((3, 3, 42, 8), fill=WOOD_DARK, outline=INK)                    # shelves on the north wall
    for x, c in zip(range(5, 40, 6), ((200, 120, 60), (120, 160, 90), FLAG, WHITE_D, (190, 150, 80), (120, 120, 160))):
        d.rectangle((x, 4, x + 4, 7), fill=c)
    table(d, 8, 16, 26, 4, WOOD_DARK)                                           # counter
    d.rectangle((16, 12, 22, 15), fill=STEEL, outline=INK)                      # scales
    for x, y in ((36, 18), (36, 25), (4, 24)):
        d.rectangle((x, y, x + 6, y + 5), fill=HEMP, outline=INK)               # sacks
    for x in (6, 12):
        d.ellipse((x, 26, x + 5, 30), fill=WOOD, outline=INK)
    d.rectangle((18, 31, 30, 34), fill=(132, 88, 66), outline=WHITE_D)         # door 1
    return img


def skeleton_plan():
    """The walk-through ship skeleton from above: keel, ribs, deck beams, planked bow, scaffold planks."""
    w, h = 236, 30
    img, d = pcanvas(w, h)
    d.rectangle((2, 2, w - 3, h - 3), fill=(120, 96, 80))
    hull = [(14, 15), (30, 4), (190, 3), (226, 14), (190, 26), (30, 26)]
    d.polygon(hull, fill=(140, 110, 84), outline=INK)
    for x in range(30, 200, 10):                                                # ribs and gaps between them
        d.line((x, 5, x, 25), fill=INK, width=2)
        d.line((x, 5, x, 25), fill=WOOD_LIGHT)
    d.line((20, 15, 224, 15), fill=INK, width=3)                                # keel
    d.line((20, 15, 224, 15), fill=WOOD_LIGHT)
    for x in range(40, 160, 20):                                                # open deck beams: gaps you could fall through
        d.rectangle((x + 2, 8, x + 8, 12), fill=(60, 50, 56))
        d.rectangle((x + 2, 18, x + 8, 22), fill=(60, 50, 56))
    d.rectangle((166, 7, 214, 23), fill=(176, 136, 96), outline=INK)            # planked bow deck
    for y in range(9, 23, 3):
        d.line((167, y, 213, y), fill=(150, 112, 80))
    d.rectangle((8, 20, 14, 24), fill=WOOD_DARK, outline=INK)                   # gangway foot and ladder 14
    d.line((2, 24, 30, 15), fill=INK, width=3)
    d.line((2, 24, 30, 15), fill=WOOD_LIGHT)
    return img


def drain_plan():
    """The drain tunnel, not to scale: grate, shaft, culvert with a water channel, a bend with a sump,
    a long ramp, a ladder shaft and the hatch up into the basin."""
    w, h = 236, 40
    img, d = pcanvas(w, h)
    d.rectangle((2, 2, w - 3, h - 3), fill=(70, 60, 66))
    for k in range(60):
        r = random.Random(k)
        d.point((r.randint(3, w - 4), r.randint(3, h - 4)), fill=(88, 76, 82))
    path = [(14, 20), (60, 20), (60, 30), (110, 30), (110, 12), (170, 12), (170, 22), (214, 22)]
    d.line(path, fill=(30, 26, 34), width=12, joint="curve")
    d.line(path, fill=(56, 62, 74), width=5, joint="curve")
    d.rectangle((6, 14, 22, 26), fill=INK, outline=WHITE)                       # grate 15
    for x in range(8, 21, 3):
        d.line((x, 15, x, 25), fill=STEEL_DARK)
    d.rectangle((204, 14, 222, 28), fill=INK, outline=WHITE)                    # hatch 16 and its ladder
    ladder_v(d, 211, 15, 27)
    d.ellipse((56, 26, 70, 36), fill=(46, 52, 64), outline=INK)                 # sump
    for x in range(120, 164, 12):
        d.rectangle((x, 8, x + 2, 16), fill=WOOD_DARK)                          # timber props
    return img


def plan_view(S):
    """The ground level from above at half size: what is floor, street, water and building."""
    img = Image.new("RGBA", (W, H), SEA + (255,))
    d = ImageDraw.Draw(img)
    d.polygon(TOWN, fill=(150, 120, 104))
    d.polygon(LANDING_QUAY, fill=(186, 170, 164))
    d.polygon(CRANE_QUAY, fill=(186, 170, 164))
    d.polygon(CRANE_YARD, fill=(112, 120, 134))
    d.rectangle((756, 520, 1040, 806), fill=(150, 126, 100))
    for y in (598, 688, 778):
        d.rectangle((760, y, 1040, y + 14), fill=WOOD_LIGHT)
    for pts, width in STREETS:
        d.line(wobble(pts, 3, 14, seed=len(pts) + int(pts[0][0])), fill=(214, 196, 176), width=width, joint="curve")
    d.polygon(TERRACE, fill=(214, 196, 176))
    for bottom, sp, x in S:
        if sp.info.get("kind") == "house":
            d.rectangle((x + M - 1, bottom - 22, x + sp.width - M + 2, bottom), fill=(150, 66, 56), outline=INK, width=2)
    sx, sy = ADM_AT
    d.rectangle((sx, sy - 120, sx + 320, sy), fill=(236, 190, 70), outline=INK, width=3)             # Admiralty
    d.rectangle((ROPE_AT[0], ROPE_AT[1] - 40, ROPE_AT[0] + 436, ROPE_AT[1]), fill=(238, 226, 190), outline=INK, width=3)  # rope walk
    d.rectangle((DD[0], DD[1], DD[2], DD[3]), fill=(120, 130, 150), outline=INK, width=3)             # dry dock
    d.rectangle(DD_IN, fill=(66, 74, 92), outline=INK, width=2)
    d.polygon([(960, 270), (1190, 262), (1220, 290), (1190, 320), (960, 318)], fill=(170, 60, 54), outline=INK)
    d.rectangle((450, 490, 744, 772), outline=INK, width=3)                                         # crane yard frame
    for y in (598, 688, 778):
        d.polygon([(770, y - 60), (1020, y - 56), (1028, y - 30), (1020, y), (770, y)], outline=INK)
    d.rectangle((50, 700, 215, 784), fill=(150, 150, 160), outline=INK, width=2)                      # the Lasta
    d.rectangle((86, 640, 130, 640), fill=INK)
    return img.resize((W // 2, H // 2), Image.BOX)


def levels_sheet(concept, S):
    sheet = Image.new("RGBA", (1900, 1400), BG + (255,))
    d = ImageDraw.Draw(sheet)

    def label(x, y, title):
        d.rectangle((x, y, x + int(d.textlength(title, font=FONT)) + 8, y + 13), fill=GOLD, outline=INK)
        d.text((x + 4, y + 1), title, font=FONT, fill=INK)

    def panel(img, x, y, scale, title, marks=(), note="", note_gap=4):
        big = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
        sheet.alpha_composite(big, (x, y + 18))
        label(x, y, title)
        for mx, my, n in marks:
            marker(d, x + int(mx * scale), y + 18 + int(my * scale), n, 8)
        if note:
            d.text((x, y + 22 + big.height + note_gap), note, font=FONT, fill=CREAM, spacing=3)
        return big

    # --- ground plan, half size
    plan = plan_view(S)
    sheet.alpha_composite(plan, (20, 28))
    label(20, 10, "GROUND LEVEL (plan, half size)")
    for text, x, y in (("LANDING", 90, 372), ("WORKER QUARTER", 120, 270), ("ROPE WALK", 120, 130), ("CRANE YARD", 296, 316),
                       ("SLIPWAYS", 450, 334), ("ADMIRALTY", 360, 70), ("DRY DOCK", 520, 90), ("HARBOUR", 400, 420)):
        sign(sheet, 20 + x, 28 + y, text)
    for n, (x, y) in MARKERS_MAP.items():
        marker(d, 20 + x // 2, 28 + y // 2, n, 7)
    d.text((20, 482), "Gold: the Admiralty. Cream: the rope walk. Red: the ship in the dry dock; grey-blue basin. Steel: crane yard. Wood: slipways.\n"
                      "Dark red: houses. Numbers are the doors, stairs and ladders that lead to separate areas (the ones inside are only on this sheet).",
           font=FONT, fill=CREAM, spacing=3)
    label(20, 520, "CONNECTIONS (numbers on both sheets)")
    d.text((20, 542), "\n".join(LEGEND), font=FONT, fill=CREAM, spacing=4)

    # --- Admiralty cut through, and the floors
    sec = admiralty_section()
    gy, f1, f2 = sec.info["ys"]
    panel(sec, 700, 10, 2, "ADMIRALTY, CUT THROUGH FROM THE SIDE",
          [(6, gy - 8, 8), (170, gy - 8, 11), (6, f1 + 14, 7), (140, gy - 16, 9), (36, f1 + 12, 10)],
          "Ground floor: officers' hall with the long table and\nthe hearth. 1st floor: portrait gallery of the old\n"
          "captains. 2nd floor: map room under the clock tower.\nSentries have black armbands; black banners hang\nin every hall.")
    for k, (fn, title, marks, note) in enumerate((
            (admiralty_ground, "GROUND FLOOR: OFFICERS' HALL", [(80, 85, 8), (18, 18, 9), (157, 70, 11)],
             "Entrance hall, great hall, guardroom west, orderlies east."),
            (admiralty_first, "1ST FLOOR: PORTRAIT GALLERY", [(3, 42, 7), (141, 76, 9), (17, 76, 10)],
             "Portraits of old captains on both walls; clerks and chart chest."),
            (admiralty_second, "2ND FLOOR: MAP ROOM", [(17, 73, 10)],
             "Round map table, charts, a telescope bay, ladder to the clock."))):
        panel(fn(), 1060, 10 + k * 214, 2, title, marks, note)

    # --- the basin floor, the skeleton and the drain tunnel: separate levels
    panel(basin_plan(), 1400, 10, 2, "BASIN FLOOR UNDER THE HULL (separate level)",
          [(7, 14, 12), (205, 14, 13), (111, 116, 16)],
          "Ladders 12 and 13 come down the north wall; hatch 16 opens from the drain tunnel.\nKeel blocks and timber shores under the hull, wet drain channel, sea gate on the east end.\nBojko waits on the floor between the shores and the south rim.")
    # Bojko on the plan
    bs = sprite_crop("phoenix/bojko.png")
    sheet.alpha_composite(bs, (1400 + 2 * 138, 28 + 2 * 98))
    d.ellipse((1400 + 2 * 138 - 8, 28 + 2 * 98 - 6, 1400 + 2 * 138 + 32, 28 + 2 * 98 + 40), outline=GOLD, width=2)
    panel(skeleton_plan(), 1400, 340, 2, "WALK-THROUGH SHIP SKELETON (deck, from above)", [(8, 22, 14)],
          "The route runs along the keel line; deck beams have gaps.")
    panel(drain_plan(), 1400, 440, 2, "DRAIN TUNNEL (red line, not to scale)", [(14, 20, 15), (213, 22, 16)],
          "Grate in the crane yard, culvert, bend with a sump, ladder shaft up to the basin hatch.")

    # --- rope walk
    panel(rope_hall(), 700, 665, 2, "ROPE WALK: THE HALL (ground floor)", [(16, 37, 4), (428, 28, 5)],
          "Three strands laid out on trestles, spinning wheels at the west end, tar bath and hemp at the east end.")
    panel(rope_lofts(), 700, 795, 2, "SAIL LOFTS (upper floor, over the hall)", [(412, 16, 5), (424, 18, 6)],
          "Four lofts joined by a plank walk. The stair (5) comes up in the east loft; door 6 leads to the gangway (red line) to the Admiralty.")

    # --- the stacked hull house and the shop
    panel(house_ground(), 1600, 610, 3, "HOUSE: GROUND", [(20, 33, 2)], "")
    panel(house_upper(), 1740, 610, 3, "HOUSE: UPPER", [(38, 20, 3)], "")
    panel(shop_plan(), 1600, 790, 3, "SHOP (one floor)", [(24, 33, 1)], "")

    # --- a street at 2x
    crop = concept.crop((60, 480, 420, 680))
    panel(crop, 700, 935, 2, "A STREET, CLOSER: the worker quarter (2x)", (),
          "Houses of old hull plates: storeys that slide sideways, portholes, stove pipes, outside ladders. Laundry lines and\n"
          "black mourning banners over the lanes; fresh posters of Gregorio on the walls. The green arrow climbs the lane to the rope walk.")

    # --- figures
    label(20, 800, "WHO IS WHERE")
    rows = [
        (sprite_crop("phoenix/bojko.png"), "Bojko, rebel commander: waits on the dry dock floor, in front of the shores (gold ring)."),
        (hacker_sprites()[0], "H1 crane yard: between the gantry legs, west rail pair."),
        (hacker_sprites()[1], "H2 crane yard: by the grate (15), south end of the yard."),
        (hacker_sprites()[2], "H3 rope walk: on the front lane, among the rope coils."),
        (hacker_sprites()[3], "H4 rope walk: up on the loft roof walk."),
        (hacker_sprites()[4], "H5 slipways: on the scaffold of the ribs-only ship."),
        (hacker_sprites()[5], "H6 slipways: on the deck of the walk-through skeleton."),
        (sentry_sprites()[0], "Sentries with black armbands: Admiralty terrace and doors, dock rims."),
    ]
    for k, (sp, text) in enumerate(rows):
        y = 826 + k * 44
        sheet.alpha_composite(sp.resize((sp.width * 2, sp.height * 2), Image.NEAREST), (28, y))
        d.text((90, y + 14), text, font=FONT, fill=CREAM)
    return sheet


def main():
    img, S = exterior()
    sheet = Image.new("RGBA", (W, H + 70), BG + (255,))
    sheet.alpha_composite(img, (0, 0))
    d = ImageDraw.Draw(sheet)
    d.text((12, H + 8), "Kalafat, Breecia's main shipyard, held by the rebel Bojko and adult hackers. 1 Landing: the freight quay, south-west. 2 Worker quarter: west, stacked hull-plate houses. "
                        "3 Rope walk and sail lofts: north-west.\n"
                        "4 Crane yard: south-centre. 5 Slipways: south-east, running into the harbour. 6 Admiralty: north-centre, on its terrace. 7 Great dry dock: north-east, sea gate on its east end. "
                        "Green arrow: the main route.\n"
                        "Red lines: the loft gangway and the drain tunnel. Pink rings H1-H6: hacker positions. Gold ring: Bojko. Numbers: doors, stairs and ladders (levels sheet).",
           font=FONT, fill=CREAM, spacing=4)
    sheet.convert("RGB").save(OUT)
    levels_sheet(img, S).convert("RGB").save(LEVELS_OUT)
    print(OUT.relative_to(ROOT), LEVELS_OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
