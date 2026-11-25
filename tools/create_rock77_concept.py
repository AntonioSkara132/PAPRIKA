#!/usr/bin/python3
"""Concept sheets for Rock 77, the small bare rock where the Sokoli meet Gregorio (scene 2).

Three ships land on the rock: the Sokoli ship (west), the Lasta (south-west) and the Breecian
ship with Gregorio and the KUD (north-east). The Sokoli walk to an open meeting ground in the
middle; Gregorio meets them there, the talk breaks down and he fights Flasta, Pjeskers and Cena
alone, while the Lastans watch from a raised ledge on the south-east side of the ground. The
Sokoli then retreat through an old mining trench back to their ship (red line).

Overview (1x): the whole rock in game-style pixel art with yellow labels, the party at the Lasta,
the Sokoli and Gregorio where they stand at the start of the talk, the Sokoli's way in (green
arrow), their way out (red line), numbered doors and ramps, and a note.

Levels sheet: a half-size ground plan with the main places coloured, the three ship holds, the
four rooms of the abandoned outpost, and a 2x close-up of the fight (Gregorio in the middle, the
Sokoli round him, the Lastans on the ledge). The numbers are the same on both sheets.

Writes art/concepts/rock77_concept.png and art/concepts/rock77_concept_levels.png.
Deterministic: only seeded random.Random. Run with /usr/bin/python3.
"""

from pathlib import Path
import math
import random
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))

from create_otpornik_concept import INK, canvas, sign, load_sprite, blob, wobble
from create_skamp_concept import marker, dashed, shade
from create_bavarin_concept import lasta
from create_phoenix_concept import warship
from create_sokoli_concept import cena, pjeskers, flasta_a
from create_breecia_admins_concept import (armoured, gregorio, lika, highlander, kokoshnik, sukmana,
                                           a_gregorio, a_lika, a_highlander, a_kokoshnik, a_sukmana)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/rock77_concept.png"
LEVELS_OUT = ROOT / "art/concepts/rock77_concept_levels.png"
FONT = ImageFont.load_default()

W, H = 1280, 896
CX, CY = 640, 452

# ---------- palette ----------

SPACE = (16, 13, 30)
STAR = (210, 206, 236)
ROCK = (122, 110, 106)
ROCK_LIGHT = (156, 142, 134)
ROCK_DARK = (88, 78, 80)
ROCK_DEEP = (58, 50, 56)
CLIFF = (70, 62, 66)
DUST = (146, 130, 118)
DUST_LIGHT = (170, 154, 138)
RUSTC = (150, 86, 56)
RUST_D = (104, 60, 44)
PADC = (98, 94, 100)
PAD_LINE = (214, 206, 190)
STEEL = (150, 154, 166)
STEEL_D = (100, 104, 116)
IRONC = (60, 60, 70)
CRYS = [(86, 200, 214), (120, 150, 240), (170, 120, 230), (110, 220, 190)]
CRYS_D = [(40, 120, 140), (64, 84, 170), (110, 70, 160), (60, 140, 120)]
RED = (200, 46, 44)
WHITEC = (240, 236, 226)
GOLD = (236, 192, 56)       # labels and markers only
CREAM = (238, 228, 204)
GREEN = (60, 220, 90)
ROUTE = (226, 56, 48)
TEAL = (52, 150, 150)
TEAL_D = (30, 98, 104)
LILAC = (176, 134, 214)
WOODC = (122, 80, 52)
WOOD_L = (156, 110, 72)
WOOD_D = (84, 54, 38)
BG = (40, 34, 58)

# ---------- layout (map coordinates) ----------

SOK_PAD = (200, 332, 112, 66)       # centre x, y, radii
LASTA_PAD = (262, 692, 114, 66)
BREC_PAD = (1058, 252, 132, 76)
MEET = (650, 430, 215, 125)
LEDGE = (832, 628, 108, 50)
OUTPOST_AT = (470, 160)
BEACON_AT = (1150, 560)
SCRAP_AT = (560, 792)
TRENCH = [(452, 470), (410, 508), (352, 500), (318, 452), (300, 404)]
LEDGE_STEPS = (724, 636)


def rock_poly():
    pts = []
    n = 120
    for i in range(n):
        a = i / n * math.tau
        c, s = math.cos(a), math.sin(a)
        k = (abs(c) ** 3 + abs(s) ** 3) ** (-1 / 3)
        r = 1 + .05 * math.sin(a * 5 + 1) + .035 * math.sin(a * 9 + 2) + .02 * math.sin(a * 17)
        pts.append((CX + c * k * 530 * r, CY + s * k * 366 * r))
    return pts


ROCK_POLY = rock_poly()
_MASK = Image.new("L", (W, H), 0)
ImageDraw.Draw(_MASK).polygon(ROCK_POLY, fill=255)


def inside(x, y, margin=0):
    if not (0 <= x < W and 0 <= y < H):
        return False
    if margin:
        return all(_MASK.getpixel((int(x + dx), int(y + dy))) for dx in (-margin, margin) for dy in (-margin, margin)
                   if 0 <= x + dx < W and 0 <= y + dy < H)
    return bool(_MASK.getpixel((int(x), int(y))))


# ---------- sprites ----------

def crop(img):
    return img.crop(img.getbbox())


def sprite(path):
    return crop(load_sprite(ROOT / "assets/art" / path))


def armed(build, extra):
    return crop(armoured(build, extra)())


def sokoli_ship():
    """Side view, nose right: a teal falcon-shaped hull with swept fins, a lilac stripe, a galley
    chimney (Pjeskers cooks on board), landing legs and a ramp."""
    img, d = canvas(140, 70)
    d.polygon([(6, 36), (30, 18), (96, 16), (130, 32), (96, 52), (24, 52)], fill=TEAL, outline=INK)
    d.polygon([(30, 18), (96, 16), (112, 24), (40, 24)], fill=(80, 180, 176))
    d.polygon([(30, 20), (6, 4), (14, 20)], fill=TEAL_D, outline=INK)          # swept fins
    d.polygon([(44, 20), (30, 2), (58, 18)], fill=TEAL_D, outline=INK)
    d.polygon([(100, 24), (126, 31), (104, 36)], fill=(150, 220, 240), outline=INK)   # canopy
    d.line((22, 40, 110, 40), fill=LILAC, width=3)
    d.rectangle((62, 6, 70, 18), fill=STEEL_D, outline=INK)                    # galley chimney
    d.rectangle((60, 4, 72, 7), fill=STEEL, outline=INK)
    d.ellipse((64, -2 + 2, 70, 3), fill=(190, 186, 190))
    for x in (40, 56, 80):
        d.rectangle((x, 44, x + 4, 47), fill=(250, 214, 100), outline=INK)
    d.rectangle((0, 30, 8, 42), fill=IRONC, outline=INK)
    d.ellipse((-3, 33, 3, 39), fill=(120, 230, 255))
    d.line((30, 52, 24, 66), fill=INK, width=2)
    d.line((100, 50, 106, 66), fill=INK, width=2)
    d.line((18, 66, 30, 66), fill=INK, width=2)
    d.line((100, 66, 114, 66), fill=INK, width=2)
    d.polygon([(60, 52), (80, 52), (90, 68), (54, 68)], fill=STEEL, outline=INK)
    for y in range(54, 68, 3):
        d.line((58, y, 84, y), fill=STEEL_D)
    return img


def crystals(seed, n=5, size=34):
    """A cluster of crystal prisms with a glow at the foot."""
    r = random.Random(seed)
    img, d = canvas(size * 2, size * 2 + 6)
    base = size * 2
    cols = r.sample(range(4), 2)
    for i in range(n):
        c = cols[i % 2]
        w = r.randint(5, 9)
        h = r.randint(size // 2, size)
        x = size + r.randint(-size // 2, size // 2)
        top = base - h
        lean = r.randint(-5, 5)
        pts = [(x - w, base), (x - w + lean // 2, top + 6), (x + lean, top), (x + w + lean // 2, top + 6), (x + w, base)]
        d.polygon(pts, fill=CRYS[c], outline=INK)
        d.polygon([(x - w + 1, base - 1), (x - w + lean // 2 + 1, top + 7), (x + lean, top + 2), (x, top + 8), (x - 1, base - 1)],
                  fill=shade(CRYS[c], 40))
        d.line((x + 2, top + 10, x + 2, base - 4), fill=CRYS_D[c])
    d.ellipse((size - 10, base - 3, size + 10, base + 4), fill=(90, 200, 220, 60))
    img.info["glow"] = (size, base - size // 2)
    return img


def beacon():
    """A steel lattice mast on a concrete foot with a red lamp on top that blinks."""
    img, d = canvas(60, 150)
    d.polygon([(10, 146), (50, 146), (46, 136), (14, 136)], fill=PADC, outline=INK)
    for side in (-1, 1):
        d.line((30 + side * 14, 136, 30 + side * 4, 30), fill=STEEL_D, width=3)
    for y in range(40, 136, 16):
        t = (y - 30) / 106
        w = 4 + 10 * t
        d.line((30 - w, y, 30 + w, y + 10), fill=STEEL, width=1)
        d.line((30 + w, y, 30 - w, y + 10), fill=STEEL, width=1)
        d.line((30 - w, y, 30 + w, y), fill=STEEL_D, width=2)
    d.rectangle((22, 14, 38, 32), fill=IRONC, outline=INK)
    d.ellipse((23, 6, 37, 20), fill=RED, outline=INK)
    d.ellipse((27, 9, 33, 15), fill=(255, 190, 170))
    d.line((30, 6, 30, 0), fill=INK, width=2)
    d.rectangle((26, 78, 34, 88), fill=(150, 90, 56), outline=INK)             # a rusted service box
    img.info["glow"] = (30, 12)
    return img


def drill_rig():
    """An old mining rig: a derrick over a bore hole, a rusty engine box, a bent chute."""
    img, d = canvas(70, 80)
    d.polygon([(8, 76), (34, 4), (60, 76)], outline=INK, fill=None)
    d.line((34, 4, 34, 76), fill=RUST_D, width=2)
    for y in range(18, 74, 12):
        t = (y - 4) / 72
        d.line((34 - 26 * t, y, 34 + 26 * t, y), fill=RUSTC, width=2)
        d.line((34 - 26 * t, y, 34 + 26 * t * .2, y + 12), fill=RUST_D)
    d.rectangle((4, 56, 26, 78), fill=RUSTC, outline=INK)
    d.rectangle((6, 58, 24, 62), fill=RUST_D)
    d.ellipse((10, 66, 20, 76), fill=IRONC, outline=INK)
    d.polygon([(48, 62), (68, 70), (66, 78), (46, 70)], fill=STEEL_D, outline=INK)
    d.rectangle((30, 0, 38, 6), fill=STEEL, outline=INK)
    return img


def rail_cart(ore=True):
    img, d = canvas(36, 22)
    d.polygon([(4, 6), (32, 6), (28, 18), (8, 18)], fill=RUSTC, outline=INK)
    d.line((6, 9, 30, 9), fill=RUST_D)
    if ore:
        for x, y in ((9, 3), (15, 1), (22, 2), (27, 4)):
            d.ellipse((x - 4, y, x + 4, y + 6), fill=ROCK_DARK, outline=INK)
    for x in (10, 26):
        d.ellipse((x - 3, 17, x + 3, 22), fill=IRONC, outline=INK)
    return img


def barrel(c=RUSTC):
    img, d = canvas(14, 18)
    d.ellipse((1, 0, 12, 5), fill=shade(c, 20), outline=INK)
    d.rectangle((1, 3, 12, 15), fill=c, outline=INK)
    d.line((1, 8, 12, 8), fill=shade(c, -30))
    d.ellipse((1, 12, 12, 17), fill=c, outline=INK)
    return img


def scrap_heap(seed):
    r = random.Random(seed)
    img, d = canvas(60, 34)
    for _ in range(16):
        x, y = r.randint(4, 48), r.randint(8, 28)
        w, h = r.randint(5, 14), r.randint(3, 8)
        c = r.choice((RUSTC, RUST_D, STEEL_D, ROCK_DARK, (118, 118, 124)))
        if r.random() < .5:
            d.rectangle((x, y, x + w, y + h), fill=c, outline=INK)
        else:
            d.polygon([(x, y + h), (x + w // 2, y), (x + w, y + h)], fill=c, outline=INK)
    d.line((30, 20, 44, 2), fill=STEEL, width=2)
    return img


def pipe_run(length=60):
    img, d = canvas(length, 14)
    d.rectangle((0, 3, length - 14, 10), fill=STEEL_D, outline=INK)
    d.line((2, 5, length - 16, 5), fill=STEEL)
    d.rectangle((length - 14, 5, length - 2, 12), fill=RUST_D, outline=INK)
    for x in range(10, length - 14, 18):
        d.rectangle((x, 2, x + 3, 11), fill=IRONC, outline=INK)
    return img


def boulder(seed, r=14):
    rng = random.Random(seed)
    img, d = canvas(r * 2 + 6, r * 2)
    pts = blob(r + 3, r + 2, r, r * .75, seed, jag=.16, n=9)
    d.polygon(pts, fill=ROCK_DARK, outline=INK)
    d.polygon([(x - 1.5, y - 2) for x, y in blob(r, r, r * .7, r * .5, seed + 1, jag=.1, n=8)], fill=ROCK)
    d.arc((4, 2, r * 1.5, r * 1.2), 200, 290, fill=ROCK_LIGHT)
    for _ in range(3):
        d.point((rng.randint(6, r * 2 - 2), rng.randint(r, r * 2 - 4)), fill=ROCK_DEEP)
    return img


def flag_post(color=RED):
    img, d = canvas(18, 36)
    d.line((3, 2, 3, 34), fill=INK, width=2)
    d.polygon([(4, 3), (16, 6), (4, 12)], fill=color, outline=INK)
    return img


def outpost():
    """The abandoned outpost, from above and a little aside: an airlock hut, a ribbed mess dome, a tilted
    container used as a bunk room, a lean-to over a hatch, a dish antenna and a fallen solar panel."""
    img, d = canvas(250, 150)
    # tubes between the buildings
    d.rectangle((96, 70, 124, 84), fill=STEEL_D, outline=INK)
    d.rectangle((150, 78, 176, 90), fill=STEEL_D, outline=INK)
    # the airlock hut (left)
    d.rectangle((52, 52, 100, 110), fill=(116, 118, 126), outline=INK)
    d.rectangle((52, 52, 100, 62), fill=(144, 146, 156), outline=INK)
    d.ellipse((66, 78, 88, 108), fill=IRONC, outline=INK)                      # round pressure door
    d.ellipse((70, 82, 84, 104), fill=(96, 98, 108))
    d.line((77, 82, 77, 104), fill=INK)
    d.rectangle((92, 58, 98, 64), fill=RED)
    # the mess dome (middle)
    d.ellipse((110, 30, 198, 120), fill=(168, 164, 158), outline=INK)
    for a in range(0, 180, 30):
        d.arc((110 + a * .2, 30, 198 - a * .2, 120), 0, 360, fill=(134, 130, 126))
    d.line((154, 30, 154, 120), fill=(134, 130, 126))
    d.ellipse((124, 42, 162, 70), fill=(190, 188, 182))
    for x in (126, 142, 160, 176):
        d.rectangle((x, 84, x + 7, 92), fill=(70, 100, 110), outline=INK)        # round windows, one broken
    d.line((160, 84, 167, 92), fill=INK)
    d.rectangle((146, 104, 162, 122), fill=IRONC, outline=INK)                  # a hatch cover
    # the tilted container (right), rusted
    d.polygon([(180, 84), (238, 64), (246, 100), (188, 122)], fill=RUSTC, outline=INK)
    d.polygon([(180, 84), (238, 64), (240, 72), (182, 92)], fill=(176, 106, 72))
    for k in range(5):
        x0 = 190 + k * 11
        d.line((x0, 90 - k * 3.5, x0 + 4, 118 - k * 3.5), fill=RUST_D)
    d.rectangle((226, 76, 236, 94), fill=IRONC, outline=INK)
    d.polygon([(194, 120), (200, 132), (214, 128)], fill=RUST_D, outline=INK)    # propped on a crate
    # the lean-to (south) with the hatch ladder
    d.polygon([(110, 116), (150, 116), (156, 140), (104, 140)], fill=(120, 90, 66), outline=INK)
    for x in range(110, 152, 6):
        d.line((x, 118, x - 2, 138), fill=WOOD_D)
    # a dish antenna on a pole, and a fallen solar panel
    d.line((40, 98, 40, 30), fill=STEEL_D, width=3)
    d.ellipse((24, 18, 56, 40), fill=(206, 208, 214), outline=INK)
    d.ellipse((36, 24, 44, 32), fill=STEEL_D)
    d.polygon([(8, 128), (46, 120), (50, 136), (12, 146)], fill=(50, 66, 110), outline=INK)
    for k in range(4):
        d.line((10 + k * 10, 136 - k * 2, 14 + k * 10, 126 - k * 2), fill=(90, 110, 170))
    return img


# ---------- terrain ----------

def sblob(cx, cy, rx, ry, seed, amp=.035, n=96, **_):
    """A smooth wavy oval: low-frequency bumps, no jitter between neighbouring points."""
    r = random.Random(seed)
    ph = [r.uniform(0, math.tau) for _ in range(3)]
    pts = []
    for i in range(n):
        a = i / n * math.tau
        k = 1 + amp * (math.sin(3 * a + ph[0]) + .7 * math.sin(5 * a + ph[1]) + .5 * math.sin(7 * a + ph[2]))
        pts.append((cx + math.cos(a) * rx * k, cy + math.sin(a) * ry * k))
    return pts


def starfield(img, rng, count):
    d = ImageDraw.Draw(img)
    for _ in range(count):
        d.point((rng.randrange(img.width), rng.randrange(img.height)), fill=rng.choice((STAR, (150, 146, 190), (120, 110, 170), (236, 220, 180))))
    for _ in range(14):
        x, y = rng.randrange(img.width), rng.randrange(img.height)
        d.line((x - 2, y, x + 2, y), fill=STAR)
        d.line((x, y - 2, x, y + 2), fill=STAR)


def crater(img, x, y, rx, seed, deep=True):
    """An organic crater: a raised rim, a shaded inside, a lighter floor."""
    d = ImageDraw.Draw(img)
    ry = rx * .6
    d.polygon(blob(x, y + 1, rx + 4, ry + 3, seed, jag=.1, n=16), fill=ROCK_LIGHT)
    d.polygon(blob(x, y + 2, rx + 1, ry + 1, seed, jag=.1, n=16), fill=ROCK_DARK)
    d.polygon(blob(x + 1, y + 3, rx - 2, ry - 2, seed + 1, jag=.1, n=16), fill=ROCK_DEEP if deep else ROCK_DARK)
    d.polygon(blob(x + rx * .12, y + ry * .35, rx * .65, ry * .6, seed + 2, jag=.12, n=12), fill=(108, 96, 96))
    d.arc((x - rx - 3, y - ry - 2, x + rx + 3, y + ry + 3), 190, 290, fill=(190, 176, 164))
    r = random.Random(seed)
    for _ in range(max(2, int(rx / 4))):
        a = r.uniform(0, math.tau)
        px, py = x + math.cos(a) * (rx + 6), y + math.sin(a) * (ry + 4)
        d.ellipse((px - 1, py - 1, px + 2, py + 1), fill=ROCK_DARK)


def smooth_oval(img, cx, cy, rx, ry, base, seed, edge=ROCK_DARK):
    d = ImageDraw.Draw(img)
    d.polygon(sblob(cx, cy + 4, rx + 6, ry + 5, seed, jag=.04, n=96), fill=edge)
    d.polygon(sblob(cx, cy, rx, ry, seed), fill=base)
    r = random.Random(seed + 7)
    m = Image.new("L", img.size, 0)
    ImageDraw.Draw(m).polygon(sblob(cx, cy, rx, ry, seed), fill=255)
    lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(lay)
    for _ in range(int(rx * ry / 40)):
        x, y = r.randint(cx - rx, cx + rx), r.randint(cy - ry, cy + ry)
        ld.point((x, y), fill=shade(base, r.choice((-14, -8, 10, 16))) + (255,))
    for k in (.55, .8):                                         # faint swept rings on the ground
        ld.ellipse((cx - rx * k, cy - ry * k, cx + rx * k, cy + ry * k), outline=shade(base, -10) + (255,))
    img.paste(lay, (0, 0), Image.composite(lay.getchannel("A"), Image.new("L", img.size, 0), m))


def path(d, pts, width, color=DUST, edge=None, seed=0):
    ps = wobble(pts, amount=width / 5, step=16, seed=seed)
    if edge:
        d.line(ps, fill=edge, width=width + 4, joint="curve")
    d.line(ps, fill=color, width=width, joint="curve")
    return ps


def ledge_draw(img):
    cx, cy, rx, ry = LEDGE
    d = ImageDraw.Draw(img)
    face = 22
    d.polygon(sblob(cx, cy + face, rx + 8, ry + 6, 91), fill=CLIFF)
    for k in range(0, face + 1, 2):
        d.polygon(sblob(cx, cy + k, rx + 6, ry + 4, 91, jag=.04, n=36), fill=shade(CLIFF, -k))
    d.polygon(sblob(cx, cy, rx + 6, ry + 4, 91), fill=ROCK_LIGHT)
    d.polygon(sblob(cx, cy, rx, ry, 91), fill=(160, 146, 136))
    r = random.Random(5)
    for _ in range(80):
        x, y = r.randint(cx - rx, cx + rx), r.randint(cy - ry, cy + ry)
        if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < .9:
            d.point((x, y), fill=r.choice(((172, 158, 146), (146, 132, 124))))
    # a low wall of stacked stones along the front lip, and the steps on the west side
    for a in range(20, 160, 14):
        px, py = cx + math.cos(math.radians(a)) * (rx - 4), cy + math.sin(math.radians(a)) * (ry - 3)
        d.ellipse((px - 4, py - 3, px + 4, py + 2), fill=ROCK_DARK, outline=INK)
    sx, sy = LEDGE_STEPS
    d.polygon([(sx - 22, sy + 24), (sx + 4, sy - 14), (sx + 20, sy - 10), (sx + 2, sy + 30)], fill=ROCK_DARK, outline=INK)
    for i in range(6):
        t = i / 6
        d.line((sx - 20 + t * 22, sy + 22 - t * 34, sx - 2 + t * 22, sy + 28 - t * 34), fill=ROCK_LIGHT, width=2)


TRENCH_PTS = wobble(TRENCH, amount=7, step=14, seed=21)


def trench_draw(img):
    d = ImageDraw.Draw(img)
    ps = TRENCH_PTS
    d.line([(x, y + 3) for x, y in ps], fill=ROCK_LIGHT, width=40, joint="curve")
    d.line(ps, fill=ROCK_DARK, width=34, joint="curve")
    d.line([(x + 1, y + 3) for x, y in ps], fill=ROCK_DEEP, width=24, joint="curve")
    d.line([(x, y + 4) for x, y in ps], fill=(86, 76, 78), width=14, joint="curve")
    for i in range(0, len(ps) - 1, 2):                          # old rails in the bottom
        (x0, y0), (x1, y1) = ps[i], ps[i + 1]
        d.line((x0 - 3, y0 + 4, x1 - 3, y1 + 4), fill=RUSTC, width=1)
        d.line((x0 + 3, y0 + 4, x1 + 3, y1 + 4), fill=RUSTC, width=1)
        d.line((x0 - 4, y0 + 4, x0 + 4, y0 + 4), fill=RUST_D, width=1)
    return ps


def ground():
    rng = random.Random(77)
    img = Image.new("RGBA", (W, H), SPACE + (255,))
    starfield(img, rng, 420)
    d = ImageDraw.Draw(img)
    # a far planet, low in the corner, so the rock is not alone
    d.ellipse((1060, 700, 1360, 1000), fill=(46, 42, 84))
    d.ellipse((1070, 710, 1350, 990), fill=(60, 54, 104))
    d.arc((1070, 710, 1350, 990), 200, 290, fill=(120, 110, 180), width=3)
    d.ellipse((1160, 760, 1200, 784), fill=(52, 46, 92))
    # the rock: cliff face below, top above
    d.polygon([(x, y + 18) for x, y in ROCK_POLY], fill=ROCK_DEEP)
    for k in range(16, -1, -4):
        d.polygon([(x, y + k) for x, y in ROCK_POLY], fill=shade(CLIFF, -k // 2))
    d.polygon(ROCK_POLY, fill=ROCK_DARK)
    d.polygon([(CX + (x - CX) * .985, CY + 1 + (y - CY) * .98) for x, y in ROCK_POLY], fill=ROCK)
    # speckle and stains
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(lay)
    for _ in range(5200):
        x, y = rng.randint(60, 1230), rng.randint(70, 830)
        ld.point((x, y), fill=rng.choice((ROCK_LIGHT, ROCK_DARK, DUST, (110, 98, 96), (134, 120, 114))) + (255,))
    for _ in range(90):
        x, y = rng.randint(60, 1230), rng.randint(70, 830)
        rx, ry = rng.randint(5, 22), rng.randint(2, 8)
        ld.ellipse((x - rx, y - ry, x + rx, y + ry), fill=rng.choice(((130, 118, 112, 120), (112, 100, 98, 120), (140, 98, 72, 70))))
    img.paste(lay, (0, 0), Image.composite(lay.getchannel("A"), Image.new("L", (W, H), 0), _MASK))
    d = ImageDraw.Draw(img)
    # paths first, so pads and the ground sit on top of their ends
    paths = []
    for seed, (pts, w) in enumerate((
            ([(300, 336), (360, 350), (430, 388), (480, 410)], 18),                      # Sokoli pad -> meeting ground
            ([(930, 262), (900, 300), (850, 350), (800, 390)], 20),                      # Breecian pad -> meeting ground
            ([(362, 700), (440, 724), (520, 730), (600, 706), (680, 672), (724, 660)], 18),  # Lasta pad -> ledge
            ([(240, 626), (216, 570), (222, 500), (206, 430)], 14),                      # Lasta pad -> Sokoli pad
            ([(200, 268), (250, 220), (330, 190), (420, 176)], 14),                      # Sokoli pad -> outpost
            ([(520, 170), (640, 190), (780, 220), (930, 240)], 14),                      # outpost -> Breecian pad
            ([(930, 650), (1020, 620), (1100, 584), (1140, 566)], 14),                   # ledge -> beacon
            ([(520, 730), (540, 770), (560, 784)], 12),                                  # to the old mine scrap
            ([(1000, 300), (1060, 420), (1120, 520), (1140, 556)], 12),                  # Breecian pad -> beacon
    )):
        paths.append(path(d, pts, w, color=(138, 124, 114), edge=(106, 94, 92), seed=seed + 3))
    trench = trench_draw(img)
    # pads, meeting ground, ledge
    for (cx, cy, rx, ry), seed in ((SOK_PAD, 1), (LASTA_PAD, 2), (BREC_PAD, 3)):
        smooth_oval(img, cx, cy, rx, ry, PADC, seed, edge=ROCK_DEEP)
        d.ellipse((cx - rx + 10, cy - ry + 6, cx + rx - 10, cy + ry - 6), outline=PAD_LINE)
        d.ellipse((cx - 8, cy - 5, cx + 8, cy + 5), outline=PAD_LINE)
        for a in range(0, 360, 45):
            x0, y0 = cx + math.cos(math.radians(a)) * (rx - 10), cy + math.sin(math.radians(a)) * (ry - 6)
            d.rectangle((x0 - 2, y0 - 1, x0 + 2, y0 + 1), fill=(236, 190, 70))
        r = random.Random(cx)
        for _ in range(5):                                       # scorch marks under the engines
            x, y = cx + r.randint(-rx // 2, rx // 2), cy + r.randint(-ry // 2, ry // 2)
            d.ellipse((x - 9, y - 4, x + 9, y + 4), fill=(70, 66, 72))
    smooth_oval(img, *MEET[:4], DUST, 5, edge=ROCK_DARK)
    ledge_draw(img)
    return img, paths, trench


def crystal_glow(img, spots):
    lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for x, y, r, col in spots:
        d.ellipse((x - r, y - r * .7, x + r, y + r * .7), fill=col + (60,))
    lay = lay.filter(ImageFilter.GaussianBlur(8))
    img.alpha_composite(lay)


def decor(img):
    """Craters, boulders, crystals, mining scrap, the outpost, the beacon. Returns the sprites for y-sorting
    and the glows for later."""
    rng = random.Random(8)
    craters = [(100, 560, 26), (92, 640, 12), (140, 150, 20), (260, 150, 12), (380, 262, 15), (560, 300, 10),
               (600, 560, 18), (480, 600, 13), (940, 470, 24), (1010, 420, 12), (1130, 380, 20), (1180, 330, 11),
               (1170, 450, 9), (730, 270, 14), (860, 180, 10), (420, 610, 8), (700, 575, 9), (1090, 680, 16),
               (440, 90, 12), (760, 120, 15), (960, 560, 9), (130, 460, 12), (340, 590, 10), (1000, 760, 12),
               (230, 790, 15), (850, 780, 10), (770, 395, 14), (590, 495, 13), (735, 515, 9)]
    for i, (x, y, r) in enumerate(craters):
        crater(img, x, y, r, 100 + i)
    sprites = []

    def put(spr, x, bottom):
        sprites.append((bottom, spr, int(x), int(bottom - spr.height)))

    # boulders on and around the meeting ground
    for i, (x, y, r) in enumerate(((505, 365, 15), (790, 480, 18), (610, 520, 12), (735, 345, 14), (545, 470, 10),
                                   (668, 478, 8), (590, 330, 11), (445, 390, 8), (860, 420, 12))):
        put(boulder(200 + i, r), x - r, y)
    for i, (x, y, r) in enumerate(((330, 600, 14), (150, 450, 10), (990, 360, 16), (1090, 480, 12), (700, 760, 11),
                                   (900, 790, 14), (380, 230, 10), (560, 90, 13), (880, 120, 11), (1190, 640, 10),
                                   (110, 250, 12), (60, 470, 9), (640, 640, 9), (1010, 700, 13))):
        put(boulder(300 + i, r), x - r, y)
    # crystal outcrops
    glows = []
    for i, (x, y, n, s) in enumerate(((110, 168, 6, 36), (1090, 700, 5, 30), (640, 608, 4, 24), (350, 88, 4, 26),
                                      (1180, 140, 5, 28), (960, 440, 3, 20))):
        c = crystals(40 + i, n, s)
        put(c, x - c.width // 2, y)
        gx, gy = c.info["glow"]
        glows.append((x, y - s // 2, s + 14, CRYS[i % 4]))
    # old mining scrap
    mx, my = SCRAP_AT
    put(drill_rig(), mx - 40, my)
    put(rail_cart(), mx + 40, my + 6)
    put(rail_cart(False), mx + 90, my - 10)
    put(barrel(), mx + 18, my + 10)
    put(barrel(RUST_D), mx + 6, my + 6)
    put(barrel((120, 120, 128)), mx - 70, my + 8)
    put(scrap_heap(3), mx + 120, my + 22)
    put(pipe_run(64), mx - 120, my + 18)
    put(scrap_heap(4), 70, 590)
    put(rail_cart(), 120, 596)
    put(barrel(), 150, 604)
    put(pipe_run(50), 86, 612)
    put(drill_rig(), 1040, 790)
    put(scrap_heap(5), 1090, 798)
    put(scrap_heap(6), 590, 252)
    put(scrap_heap(7), 175, 484)
    put(pipe_run(56), 990, 566)
    put(barrel(), 1050, 568)
    put(barrel(RUST_D), 1066, 570)
    put(rail_cart(), 930, 520)
    put(crystals(55, 3, 18), 170, 540)
    # outpost, beacon
    put(outpost(), OUTPOST_AT[0] - 125, OUTPOST_AT[1] + 80)
    b = beacon()
    put(b, BEACON_AT[0] - 30, BEACON_AT[1] + 40)
    put(flag_post(RED), 1000, 310)
    put(flag_post(WHITEC), 560, 410)     # survey posts marking the meeting ground
    put(flag_post(WHITEC), 760, 470)
    put(flag_post(RED), 604, 360)
    return sprites, glows


# ---------- characters ----------

def fade(img, k):
    out = img.copy()
    out.putalpha(img.getchannel("A").point(lambda a: int(a * k)))
    return out


def characters(scene):
    """Figures as (feet y, sprite, x, top). 'arrive' is the start of the talk, 'fight' the 1-vs-3."""
    out = []

    def put(spr, x, feet, flip=False):
        s = spr.transpose(Image.FLIP_LEFT_RIGHT) if flip else spr
        out.append((feet, s, int(x - s.width / 2), int(feet - s.height + 1)))

    lastans = [sprite("player_blue.png"), sprite("smokva/donat.png"), sprite("skamp/opto.png"), sprite("iskra/npcs/veki.png")]
    gre = armed(gregorio, a_gregorio)
    kud = [armed(lika, a_lika), armed(highlander, a_highlander), armed(kokoshnik, a_kokoshnik), armed(sukmana, a_sukmana)]
    fla, pje, cen = crop(flasta_a()), crop(pjeskers()), crop(cena())
    if scene == "arrive":
        px, py = LASTA_PAD[0] - 46, LASTA_PAD[1] + 50
        for k, s in enumerate(lastans):
            put(s, px + k * 24, py)
        put(gre, 790, 428)
        put(fla, 538, 410)
        put(pje, 520, 436)
        put(fade(cen, .45), 556, 440)
        bx, by = BREC_PAD[0] - 60, BREC_PAD[1] + 58
        for k, s in enumerate(kud):
            put(s, bx + k * 26, by + (k % 2) * 4)
    else:
        for k, s in enumerate(lastans):
            put(s, 790 + k * 24, 628 + (k % 2) * 4)
        put(gre, 680, 440)
        put(fla, 612, 418, flip=False)
        put(pje, 640, 476)
        put(fade(cen, .45), 724, 424, flip=True)
    return out


def compose(scene, base, deco, glows, labels=True):
    img = base.copy()
    sprites = list(deco)
    # ships
    la = lasta()
    sprites.append((LASTA_PAD[1] + 22, la, LASTA_PAD[0] - la.width // 2, LASTA_PAD[1] + 22 - la.height))
    sk = sokoli_ship()
    sprites.append((SOK_PAD[1] + 20, sk, SOK_PAD[0] - sk.width // 2, SOK_PAD[1] + 20 - sk.height))
    ws = warship()
    ws = ws.resize((ws.width * 7 // 10, ws.height * 7 // 10), Image.NEAREST)
    sprites.append((BREC_PAD[1] + 28, ws, BREC_PAD[0] - ws.width // 2, BREC_PAD[1] + 28 - ws.height))
    sprites.extend(characters(scene))
    sprites.sort(key=lambda s: s[0])
    crystal_glow(img, glows)
    for feet, s, x, top in sprites:
        if s.width < 60:
            lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
            ImageDraw.Draw(lay).ellipse((x + 2, feet - 3, x + s.width - 2, feet + 3), fill=(20, 12, 24, 90))
            img.alpha_composite(lay)
        img.alpha_composite(s, (x, top))
    # the beacon's lamp and the rock's edge light
    lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(lay)
    lx, ly = BEACON_AT[0], BEACON_AT[1] + 40 - 150 + 12
    ld.ellipse((lx - 26, ly - 20, lx + 26, ly + 20), fill=(255, 80, 70, 90))
    lay = lay.filter(ImageFilter.GaussianBlur(6))
    img.alpha_composite(lay)
    return img


# ---------- map overlays and labels ----------

MARKERS = {1: (LASTA_PAD[0] + 14, LASTA_PAD[1] + 8), 2: (SOK_PAD[0] + 2, SOK_PAD[1] + 30),
           3: (BREC_PAD[0] - 14, BREC_PAD[1] + 34), 4: (LEDGE_STEPS[0] - 8, LEDGE_STEPS[1] + 8),
           5: (OUTPOST_AT[0] - 70, OUTPOST_AT[1] + 28), 6: (OUTPOST_AT[0] - 8, OUTPOST_AT[1] + 4),
           7: (OUTPOST_AT[0] + 92, OUTPOST_AT[1] + 12), 8: (OUTPOST_AT[0] + 32, OUTPOST_AT[1] + 70),
           9: (TRENCH[0][0] + 6, TRENCH[0][1] - 18)}

ROUTE_SOKOLI_IN = [(300, 340), (360, 352), (430, 388), (500, 408)]
ROUTE_RETREAT = [(470, 450)] + TRENCH_PTS + [(292, 380)]


def arrow_head(d, a, b, color, size=11):
    ang = math.atan2(b[1] - a[1], b[0] - a[0])
    p = [(b[0] + math.cos(ang) * size, b[1] + math.sin(ang) * size),
         (b[0] + math.cos(ang + 2.5) * size, b[1] + math.sin(ang + 2.5) * size),
         (b[0] + math.cos(ang - 2.5) * size, b[1] + math.sin(ang - 2.5) * size)]
    d.polygon(p, fill=color, outline=INK)


def overlays(img, labels=True):
    d = ImageDraw.Draw(img)
    dashed(d, ROUTE_SOKOLI_IN, GREEN, dash=10, gap=5, width=4)
    arrow_head(d, ROUTE_SOKOLI_IN[-2], ROUTE_SOKOLI_IN[-1], GREEN)
    d.line(ROUTE_RETREAT, fill=ROUTE, width=3, joint="curve")
    arrow_head(d, ROUTE_RETREAT[-2], ROUTE_RETREAT[-1], ROUTE)
    # Gregorio's walk from his ship and the Lastans' walk to the ledge
    dashed(d, [(1000, 290), (900, 330), (830, 392)], (240, 236, 226), dash=6, gap=5, width=2)
    dashed(d, [(300, 744), (440, 760), (560, 740), (690, 700), (760, 650)], (130, 210, 255), dash=6, gap=5, width=2)
    if not labels:
        return
    for text, x, y in (("SOKOLI SHIP", 200, 250), ("LASTA (landing)", 262, 790), ("BREECIAN SHIP: Gregorio and the KUD", 1058, 168),
                       ("MEETING GROUND (Gregorio vs the Sokoli)", 650, 306), ("WATCH LEDGE (raised)", 832, 700),
                       ("ABANDONED OUTPOST", 470, 82), ("BEACON", 1150, 392), ("OLD MINE SCRAP", 560, 812),
                       ("CRYSTALS", 110, 118), ("MINING TRENCH (Sokoli retreat)", 360, 540), ("ROCK 77", 1180, 40)):
        sign(img, x, y, text, bg=GOLD, fg=INK)
    for n, (x, y) in MARKERS.items():
        marker(d, x, y, n)
    # who is who
    for text, x, y, col in (("FLASTA", 538, 358, WHITEC), ("PJESKERS", 504, 462, WHITEC), ("CENA (invisible)", 626, 440, (190, 230, 255)),
                            ("GREGORIO", 790, 436, (255, 200, 200)), ("LASTANS", 300, 746, WHITEC)):
        sign(img, x, y, text, bg=INK, fg=col)
    d.text((1150, 54), "", font=FONT)


def exterior(scene="arrive"):
    base, paths, trench = ground()
    deco, glows = decor(base)
    return compose(scene, base, deco, glows)


# ---------- rooms ----------

def tile_floor(w, h, c1, c2, step=6):
    img, d = canvas(w, h)
    for y in range(0, h, step):
        for x in range(0, w, step):
            d.rectangle((x, y, x + step - 1, y + step - 1), fill=c1 if (x // step + y // step) % 2 else c2)
    return img, d


def hold_room(w, h, kind):
    if kind == "lasta":
        img, d = tile_floor(w, h, (118, 120, 130), (108, 110, 120))
        wall = (80, 82, 94)
    elif kind == "sokoli":
        img, d = canvas(w, h)
        for y in range(0, h, 4):
            d.rectangle((0, y, w, y + 3), fill=WOOD_L if (y // 4) % 2 else (140, 98, 64))
        wall = TEAL_D
    else:
        img, d = tile_floor(w, h, (84, 88, 100), (76, 80, 92))
        wall = (44, 38, 48)
    d.rectangle((0, 0, w - 1, 8), fill=wall)
    d.rectangle((0, 0, w - 1, h - 1), outline=INK, width=2)
    return img, d


def lasta_hold():
    img, d = hold_room(100, 64, "lasta")
    for x, y in ((8, 14), (22, 14), (8, 28)):
        d.rectangle((x, y, x + 11, y + 11), fill=WOOD_L, outline=INK)
        d.line((x, y + 5, x + 11, y + 5), fill=WOOD_D)
    d.rectangle((60, 12, 94, 30), fill=(70, 72, 84), outline=INK)             # the Lasta's drive bench
    for x in (64, 74, 84):
        d.rectangle((x, 16, x + 6, 22), fill=(180, 80, 60), outline=INK)
    d.polygon([(34, 60), (66, 60), (72, 64), (28, 64)], fill=STEEL, outline=INK)  # the ramp (1)
    for y in range(61, 64):
        d.line((32, y, 68, y), fill=STEEL_D)
    img.alpha_composite(sprite("skamp/opto.png"), (40, 22))
    return img, [(50, 58, 1)]


def sokoli_hold():
    img, d = hold_room(110, 64, "sokoli")
    d.rectangle((6, 10, 40, 24), fill=IRONC, outline=INK)                      # galley range
    for x in (10, 22, 32):
        d.ellipse((x, 12, x + 7, 19), fill=(40, 40, 46), outline=INK)
    d.ellipse((24, 12, 31, 19), fill=STEEL_D, outline=INK)                     # the frying pan
    d.line((30, 15, 38, 12), fill=STEEL, width=2)
    d.rectangle((46, 10, 82, 22), fill=WOODC, outline=INK)                      # galley counter with plates
    for x in range(50, 80, 8):
        d.ellipse((x, 13, x + 5, 18), fill=(240, 236, 224), outline=INK)
    for x, y in ((90, 14), (90, 30)):
        d.rectangle((x, y, x + 14, y + 10), fill=(176, 134, 214), outline=INK)  # two hammocks
        d.line((x, y + 5, x + 14, y + 5), fill=(122, 88, 164))
    for x, y in ((8, 34), (22, 38)):
        d.rectangle((x, y, x + 11, y + 11), fill=WOOD_L, outline=INK)
    d.polygon([(40, 60), (72, 60), (78, 64), (34, 64)], fill=STEEL, outline=INK)  # ramp (2)
    img.alpha_composite(crop(pjeskers()), (54, 14))
    return img, [(56, 58, 2)]


def breecia_hold():
    img, d = hold_room(120, 64, "breecia")
    d.rectangle((0, 0, 119, 8), fill=RED)
    d.line((0, 5, 119, 5), fill=WHITEC)
    for y in (14, 44):
        d.rectangle((6, y, 40, y + 6), fill=(52, 46, 54), outline=INK)         # benches along both sides
        d.rectangle((80, y, 114, y + 6), fill=(52, 46, 54), outline=INK)
        for x in range(10, 38, 10):
            d.rectangle((x, y + 1, x + 4, y + 3), fill=RED)
    d.rectangle((96, 24, 112, 38), fill=OBSIDIAN_C, outline=INK)                # gear racks
    d.line((100, 26, 100, 36), fill=STEEL)
    d.line((106, 26, 106, 36), fill=STEEL)
    d.polygon([(46, 60), (80, 60), (88, 64), (38, 64)], fill=STEEL, outline=INK)   # ramp (3)
    img.alpha_composite(armed(gregorio, a_gregorio), (46, 16))
    return img, [(63, 58, 3)]


OBSIDIAN_C = (34, 28, 40)


def outpost_room(w, h, kind):
    if kind == "metal":
        img, d = tile_floor(w, h, (112, 112, 120), (100, 100, 110), 5)
        wall = (74, 74, 86)
    elif kind == "rust":
        img, d = tile_floor(w, h, (150, 96, 68), (136, 84, 60), 5)
        wall = RUST_D
    else:
        img, d = tile_floor(w, h, (92, 84, 84), (84, 76, 78), 6)
        wall = (60, 54, 58)
    d.rectangle((0, 0, w - 1, 7), fill=wall)
    d.rectangle((0, 0, w - 1, h - 1), outline=INK, width=2)
    return img, d


def room_airlock():
    img, d = outpost_room(48, 38, "metal")
    d.ellipse((2, 20, 12, 36), fill=IRONC, outline=INK)                        # the outer door (5), west
    d.ellipse((36, 16, 46, 34), fill=IRONC, outline=INK)                       # the inner door (6), east
    d.rectangle((16, 10, 30, 20), fill=(60, 66, 80), outline=INK)              # suit locker
    d.rectangle((18, 12, 28, 18), fill=(46, 120, 130))
    d.rectangle((20, 26, 30, 32), fill=RUST_D, outline=INK)                    # a dented helmet on the floor
    return img, [(8, 28, 5), (40, 25, 6)]


def room_mess():
    img, d = outpost_room(96, 70, "stone")
    d.ellipse((2, 2, 93, 68), outline=INK, width=2)
    d.rectangle((26, 22, 68, 34), fill=WOODC, outline=INK)                       # long table
    for x in range(28, 66, 10):
        d.rectangle((x, 17, x + 5, 21), fill=WOOD_D, outline=INK)
        d.rectangle((x, 35, x + 5, 39), fill=WOOD_D, outline=INK)
    d.rectangle((8, 14, 22, 26), fill=IRONC, outline=INK)                        # cold stove
    d.rectangle((72, 40, 90, 56), fill=(70, 60, 54), outline=INK)                # cupboards, one door off
    d.line((80, 40, 80, 56), fill=INK)
    d.rectangle((40, 52, 52, 62), fill=IRONC, outline=INK)                       # hatch (8) in the floor
    d.line((44, 54, 48, 60), fill=STEEL)
    d.ellipse((86, 24, 94, 34), fill=IRONC, outline=INK)                         # door (7) to the container
    d.ellipse((2, 26, 10, 38), fill=IRONC, outline=INK)                          # door (6) from the airlock
    return img, [(6, 32, 6), (90, 29, 7), (46, 57, 8)]


def room_container():
    """The odd little room: a rusted container knocked askew, bunks on one side, a map pinned on the end wall."""
    img, d = outpost_room(70, 34, "rust")
    for x in (6, 24):
        d.rectangle((x, 12, x + 14, 22), fill=(60, 80, 100), outline=INK)
        d.rectangle((x, 12, x + 5, 22), fill=(220, 214, 200))
    d.rectangle((44, 12, 52, 22), fill=WOOD_D, outline=INK)                      # a crate used as a table
    d.rectangle((58, 9, 68, 22), fill=(220, 206, 160), outline=INK)              # a pinned star chart
    for p in ((60, 12), (64, 15), (62, 19)):
        d.point(p, fill=RED)
    d.ellipse((0, 16, 6, 28), fill=IRONC, outline=INK)                           # door (7)
    return img, [(5, 26, 7)]


def room_cold_store():
    img, d = outpost_room(64, 44, "stone")
    d.rectangle((24, 2, 36, 10), fill=IRONC, outline=INK)                        # the hatch above (8)
    d.line((29, 2, 29, 12), fill=STEEL_D, width=1)
    for x, y in ((6, 16), (6, 28), (20, 28)):
        d.rectangle((x, y, x + 10, y + 9), fill=(150, 96, 68), outline=INK)
    for x in (40, 48, 56):
        d.rectangle((x, 14, x + 5, 38), fill=(70, 120, 134), outline=INK)         # frozen water tanks
        d.line((x + 1, 16, x + 1, 36), fill=(180, 220, 230))
    return img, [(30, 7, 8)]


# ---------- levels sheet ----------

LEGEND = [
    "1 Lasta ramp: Lasta hold -> landing pad",
    "2 Sokoli ship ramp: Sokoli ship hold -> landing pad",
    "3 Breecian ship ramp: Breecian ship hold -> landing pad",
    "4 Ledge steps: rock surface <-> watch ledge (raised)",
    "5 Outpost outer door: surface -> airlock",
    "6 Airlock inner door: airlock <-> mess dome",
    "7 Container door: mess dome <-> bunk container (the odd little room)",
    "8 Floor hatch and ladder: mess dome <-> cold store (below the floor)",
    "9 Trench ramp: meeting ground <-> mining trench (the Sokoli's way back to their ship)",
]


def plan_view(paths):
    """The whole rock at half size with the important places coloured."""
    img = Image.new("RGBA", (W // 2, H // 2), SPACE + (255,))
    d = ImageDraw.Draw(img)
    rp = [(x / 2, y / 2) for x, y in ROCK_POLY]
    d.polygon(rp, fill=(104, 96, 96))
    for ps in paths:
        d.line([(x / 2, y / 2) for x, y in ps], fill=(150, 138, 130), width=5)

    def oval(c, colour):
        cx, cy, rx, ry = c
        d.polygon(sblob(cx / 2, cy / 2, rx / 2, ry / 2, 5, n=48), fill=colour, outline=INK)

    oval(SOK_PAD, (176, 134, 214))
    oval(LASTA_PAD, (96, 160, 230))
    oval(BREC_PAD, (214, 70, 70))
    oval(MEET, (236, 196, 70))
    oval(LEDGE, (110, 220, 220))
    ox, oy = OUTPOST_AT
    d.rectangle(((ox - 80) / 2, (oy - 40) / 2, (ox + 120) / 2, (oy + 70) / 2), fill=(120, 200, 120), outline=INK)
    d.rectangle(((BEACON_AT[0] - 14) / 2, (BEACON_AT[1] - 40) / 2, (BEACON_AT[0] + 14) / 2, (BEACON_AT[1] + 30) / 2), fill=(255, 140, 90), outline=INK)
    d.line([(x / 2, y / 2) for x, y in TRENCH], fill=(60, 50, 60), width=8)
    d.rectangle(((SCRAP_AT[0] - 130) / 2, (SCRAP_AT[1] - 70) / 2, (SCRAP_AT[0] + 150) / 2, (SCRAP_AT[1] + 20) / 2), fill=(170, 110, 80), outline=INK)
    for cx, cy in ((110, 168), (1090, 700), (640, 608), (350, 88), (1180, 140)):
        d.ellipse((cx / 2 - 6, cy / 2 - 5, cx / 2 + 6, cy / 2 + 5), fill=(120, 150, 240), outline=INK)
    dashed(d, [(x / 2, y / 2) for x, y in ROUTE_SOKOLI_IN], GREEN, 5, 3, 2)
    d.line([(x / 2, y / 2) for x, y in ROUTE_RETREAT], fill=ROUTE, width=2)
    for text, x, y in (("SOKOLI", 200, 332), ("LASTA", 262, 650), ("BREECIAN", 1058, 252), ("MEETING", 650, 430),
                       ("LEDGE", 832, 628), ("OUTPOST", 470, 100), ("BEACON", 1150, 604), ("MINE SCRAP", 560, 792),
                       ("TRENCH", 360, 520)):
        sign(img, int(x / 2), int(y / 2) - 5, text)
    for n, (x, y) in MARKERS.items():
        marker(d, x / 2, y / 2, n, 7)
    return img


def levels_sheet(fight_img, paths):
    sheet = Image.new("RGBA", (1580, 1450), BG + (255,))
    d = ImageDraw.Draw(sheet)

    def label(x, y, title):
        d.rectangle((x, y, x + int(d.textlength(title, font=FONT)) + 8, y + 13), fill=GOLD, outline=INK)
        d.text((x + 4, y + 1), title, font=FONT, fill=INK)

    def panel(room, x, y, scale, title, marks=(), note=""):
        big = room.resize((room.width * scale, room.height * scale), Image.NEAREST)
        sheet.alpha_composite(big, (x, y + 18))
        label(x, y, title)
        for mx, my, n in marks:
            marker(d, x + mx * scale, y + 18 + my * scale, n, 8)
        if note:
            d.text((x, y + 22 + big.height), note, font=FONT, fill=CREAM, spacing=3)
        return big

    sheet.alpha_composite(plan_view(paths), (20, 28))
    label(20, 10, "GROUND PLAN (half size)")
    d.text((20, 490), "Purple: Sokoli ship pad. Blue: Lasta. Red: Breecian ship. Gold: the open meeting ground. Cyan: the raised watch ledge.\n"
                      "Green: the abandoned outpost. Orange: the beacon. Brown: old mine scrap. Dark line: the mining trench.\n"
                      "Green dashed: the Sokoli's way in. Red line: their way back. Numbers are doors, ramps and ladders to separate areas.",
           font=FONT, fill=CREAM, spacing=3)
    label(20, 560, "CONNECTIONS (numbers on both sheets)")
    d.text((20, 580), "\n".join(LEGEND), font=FONT, fill=CREAM, spacing=4)

    # ship holds
    x = 700
    for fn, title in ((lasta_hold, "LASTA: HOLD"), (sokoli_hold, "SOKOLI SHIP: HOLD"), (breecia_hold, "BREECIAN SHIP: HOLD")):
        room, marks = fn()
        big = panel(room, x, 10, 2, title, marks)
        x += big.width + 20
    d.text((700, 168), "Each ship has one hold with a ramp down to its landing pad. Lasta: crates and the drive bench. Sokoli ship: Pjeskers's galley and hammocks.\n"
                       "Breecian ship: benches, gear racks, red and white banners; Gregorio goes down the ramp alone.",
           font=FONT, fill=CREAM, spacing=3)

    # outpost rooms
    label(700, 230, "ABANDONED OUTPOST: FOUR SMALL ROOMS (2x)")
    x = 700
    for fn, title in ((room_airlock, "AIRLOCK"), (room_mess, "MESS DOME"), (room_container, "BUNK CONTAINER (odd room)"), (room_cold_store, "COLD STORE")):
        room, marks = fn()
        big = room.resize((room.width * 2, room.height * 2), Image.NEAREST)
        sheet.alpha_composite(big, (x, 268))
        label(x, 250, title)
        for mx, my, n in marks:
            marker(d, x + mx * 2, 268 + my * 2, n, 8)
        x += big.width + 18
    d.text((700, 268 + 150), "From the surface through the outer door (5) into the airlock, the inner door (6) into the round mess dome. From the dome a door (7) into a rusted\n"
                             "container that was knocked askew (bunks, a pinned star chart) and a hatch in the floor (8) down to a cold store with frozen water tanks.",
           font=FONT, fill=CREAM, spacing=3)

    # the fight, 2x
    label(700, 470, "THE FIGHT, CLOSER (2x): Gregorio alone against the three; the Lastans watch from the ledge")
    cr = fight_img.crop((560, 340, 980, 700))
    big = cr.resize((cr.width * 2, cr.height * 2), Image.NEAREST)
    sheet.alpha_composite(big, (700, 490))
    d.text((700, 494 + big.height + 4),
           "Gregorio in the middle (armour with wings), Flasta to the north-west, Pjeskers to the south-west, Cena (drawn see-through: she is invisible) to the north-east. Boulders and a crater\n"
           "break up the ground. The four Lastans stand on the ledge, on the right, with a low stone wall at the lip; the steps (4) are on its west side.",
           font=FONT, fill=CREAM, spacing=3)
    label(20, 740, "THE OUTPOST FROM OUTSIDE (2x)")
    oc = fight_img.crop((330, 60, 650, 250))
    sheet.alpha_composite(oc.resize((oc.width * 2, oc.height * 2), Image.NEAREST), (20, 758))
    d.text((20, 762 + oc.height * 2 + 4), "Airlock hut with the dish antenna (west, door 5), the ribbed mess dome (middle, door 6 inside), the tilted container (east, door 7),\n"
                                           "the lean-to over the hatch (south, 8) and a fallen solar panel. The beacon is on the other side of the rock.",
           font=FONT, fill=CREAM, spacing=3)
    label(20, 1190, "OLD MINE SCRAP, SOUTH (2x)")
    mc = fight_img.crop((430, 730, 710, 830))
    sheet.alpha_composite(mc.resize((mc.width * 2, mc.height * 2), Image.NEAREST), (20, 1208))
    return sheet


def main():
    base, paths, trench = ground()
    deco, glows = decor(base)
    arrive = compose("arrive", base, deco, glows)
    fight = compose("fight", base, deco, glows)
    plain_fight = fight.copy()
    overlays(arrive)
    sheet = Image.new("RGBA", (W, H + 70), BG + (255,))
    sheet.alpha_composite(arrive, (0, 0))
    d = ImageDraw.Draw(sheet)
    d.text((12, H + 8),
           "Rock 77, a small bare rock in space. West: the Sokoli ship. South-west: the Lasta, the party at its ramp. North-east: the Breecian ship, Gregorio and the KUD. Middle: the open meeting ground (boulders, craters).\n"
           "South-east: the raised ledge where the Lastans will watch. North: the abandoned outpost. East: the beacon. South: old mine scrap. Green arrow: the Sokoli's way in. Red line: their way back through the mining trench.\n"
           "White dashed: Gregorio's walk. Blue dashed: the Lastans' walk to the ledge. Numbers: ramps and doors to separate areas (levels sheet).",
           font=FONT, fill=CREAM, spacing=4)
    sheet.convert("RGB").save(OUT)
    levels_sheet(plain_fight, paths).convert("RGB").save(LEVELS_OUT)
    print(OUT.relative_to(ROOT), LEVELS_OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
