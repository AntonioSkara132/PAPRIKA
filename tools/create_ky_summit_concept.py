#!/usr/bin/python3
"""Concept sheets for the top of the KinderYouth volcano on Phoenix: the Oath Terrace round the
crater mouth, where the party fights Gregorio and the KUD and escapes with the children on the
Needle. Nothing here is built into the game; it only writes

    art/concepts/ky_summit_concept.png         the whole top at 1x, labelled (overview)
    art/concepts/ky_summit_concept_levels.png  a cut through the volcano, a plan of the top,
                                               the Robing Room, the three stages, connections

What is up there: the school's Oath Terrace. Every class is sworn in here at dawn, standing on
the Oath Ring round the crater mouth while Gregorio speaks from the pulpit on the Crown, the
highest rock of the rim. The cadets climb to it from the Phoenix Chapel ("From the ashes, the
state") by the Oath Stair, and robe in the Robing Room cut into Bell Knoll. So the children
leave the school through the place where they were made to swear, and Gregorio waits for them
on his own pulpit.

The terrace is an amphitheatre round the throat. Its levels, from the bottom up: the Oath Ring
(0), tier 1, the gully and the Saddle (8-10), the rim walk (16), tier 2 (18), tier 3 (28), the
Mast Walk (36-52), Bell Knoll (46) and the Crown (58). The rim is lowest at the Notch, an old
quarry cut in the south-east whose sill (10) decides how high the lava can come: when the
volcano wakes, the lava fills the Oath Ring first, then everything up to the Notch's sill, and
from then on pours out through the Notch and down the slope instead of rising further.

The drawing is a height field seen at the approved floors' angle (a circle on the ground shows
as an ellipse 0.625 as tall as it is wide), drawn front to back so near ground hides what is
behind it. The throat shows the shaft going down past the lips of the great hall floor, the
teachers' floor and the dormitory floor, the two bridges below, and the lava.
"""

from pathlib import Path
import math
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

from create_otpornik_concept import INK                                     # noqa: E402
from create_skamp_concept import marker, dashed, shade, person              # noqa: E402
from create_phoenix_concept import (BASALT, BASALT_LIGHT, BASALT_DARK, LAVA, LAVA_HOT, LAVA_DEEP, ASH,   # noqa: E402
                                    ASH_LIGHT, ASH_DARK, REDS, OBSIDIAN, OBS_MID, OBS_SHEEN, WHITE, WHITE_D,
                                    FLAG, FLAG_D, GLOW, WOOD, WOOD_LIGHT, WOOD_DARK, STEEL, STEEL_DARK,
                                    LENOV, GOLD, CREAM, CRUST)
import create_phoenix_ky_floors as kf                                      # noqa: E402
import create_phoenix_ky_wings as kw                                       # noqa: E402

OUT = ROOT / "art/concepts/ky_summit_concept.png"
LEVELS_OUT = ROOT / "art/concepts/ky_summit_concept_levels.png"
ART = ROOT / "assets/art"
FONT = ImageFont.load_default()

W, H = 1280, 900          # the overview's picture; the note goes under it
U0 = 640                  # the throat's centre on the screen's x
S = 1.3                   # design units -> screen px across
K = 0.625                 # how much the ground is squashed going back: the approved floors' angle
Y0 = 506                  # where the throat's centre lands on the screen
VMAX, VMIN, DV = 760.0, -900.0, 0.8

R0 = 140                  # the throat (the open shaft), in design units
LIPS = (-44, -76, -108, -138)  # the great hall floor, the teachers' floor, the dormitory floor, the drill yard
LIP_W = 8
LAVA_LOW = -172           # the lava lake as it is at the start
BRIDGES = (-76, -108)     # the teachers' and the dormitory floors have bridges across
STAGE2 = 2                # the lava after Gregorio wakes the volcano: the Oath Ring is under
STAGE3 = 11               # the lava level with the Notch's sill: it pours out there and rises no higher

KNOLL_C = (215 * math.cos(math.radians(208)), 215 * math.sin(math.radians(208)))   # design units from the centre
KNOLL_R = 64
KNOLL_RING_GAP = 34        # how far Bell Knoll stays from the throat's edge, in design units
FLIGHTS = (252, 287, 312)  # the angles of the flights of steps up the tiers
FLIGHT_W = 26             # their width, in design units
CROWN_C = (0, -306)
LADDER_TOP = (176, 168)    # the ladder from the quarry path up to the rim walk (design units)
LADDER_FOOT = (178, 186)
QUARRY_PATH = (228, 196)   # where the path leaves the Quarry Ledge
LEDGE_C = (330 * math.cos(math.radians(40)), 330 * math.sin(math.radians(40)))

# zones
(SLOPE, RIM, RING, TIER1, TIER2, TIER3, CROWN, MAST, KNOLL, SADDLE, NOTCH, LEDGE, STEPS, SHAFT, LAVAZ, BANK,
 CHANNEL, QUARRY) = range(18)

BG = (40, 34, 58)
SKY_TOP = (14, 12, 28)
SKY_LOW = (58, 30, 44)
GREEN = (60, 220, 90)
RED_LAVA = (255, 70, 60)
PARTY_COL = (120, 170, 255)
KUD_COL = (230, 80, 80)


def real(du, dv):
    return U0 + S * du, S * dv


def polar(deg, r):
    """A ground point in screen units from an angle (0 east, 90 south) and a radius in design units."""
    return real(r * math.cos(math.radians(deg)), r * math.sin(math.radians(deg)))


def proj(u, v, h):
    return (u, Y0 + v * K - h)


# ---------- noise ----------

def _noise_field(seed, cell):
    """Smooth value noise over the ground, -1..1, indexed [v - VMIN, u]."""
    rng = np.random.default_rng(seed)
    gw, gh = W // cell + 3, int((VMAX - VMIN) // cell) + 3
    small = Image.fromarray((rng.random((gh, gw)) * 255).astype(np.uint8))
    big = small.resize((gw * cell, gh * cell), Image.BICUBIC)
    return np.asarray(big, dtype=np.float32) / 127.5 - 1.0


N1 = _noise_field(7, 48)
N2 = _noise_field(11, 12)
N3 = _noise_field(19, 4)


def configure(s, w, h, u0, y0, vmax, vmin):
    """Sets the scale and the picture's size for another drawing of the same ground (the game's terrace,
    tools/create_phoenix_ky_summit.py): `s` screen px per design unit across, the picture `w` x `h`, the
    throat's centre at (u0, y0) and the rows drawn from vmax back to vmin (screen units)."""
    global S, W, H, U0, Y0, VMAX, VMIN, N1, N2, N3
    S, W, H, U0, Y0, VMAX, VMIN = s, w, h, u0, y0, float(vmax), float(vmin)
    N1, N2, N3 = _noise_field(7, 48), _noise_field(11, 12), _noise_field(19, 4)


def sample(field, U, V):
    iu = np.clip(U.astype(int), 0, field.shape[1] - 1)
    iv = np.clip((V - VMIN).astype(int), 0, field.shape[0] - 1)
    return field[iv, iu]


# ---------- the height field ----------

def heights(U, V):
    """Height (screen px, up), zone, radius and angle (design units) of every ground point."""
    U = np.asarray(U, dtype=np.float32)
    V = np.asarray(V, dtype=np.float32)
    n1, n2, n3 = sample(N1, U, V), sample(N2, U, V), sample(N3, U, V)
    du, dv = (U - U0) / S, V / S
    r = np.hypot(du, dv)
    th = np.degrees(np.arctan2(dv, du)) % 360
    ring_out = 208 + 7 * n1
    rim_out = 248 + 10 * n1
    base = 4 - (r - rim_out) * 0.95
    high = 34 - np.maximum(r - 300, 0) * 0.9                  # behind the tiers the mountain stays high
    a = (th - 270 + 180) % 360 - 180                           # degrees from due north
    wn = np.clip((96 - np.abs(a)) / 40, 0, 1)
    wn = wn * wn * (3 - 2 * wn)
    h = base + (high - base) * wn + 2.5 * n2 + 1.2 * n3        # the outer slope of the cone
    z = np.full(U.shape, SLOPE, dtype=np.int8)

    def put(mask, hh, zz):
        nonlocal h, z
        h = np.where(mask, hh, h)
        z = np.where(mask, zz, z)

    # the old quarry workings: the east slope cut into benches
    q = ((th >= 352) | (th < 50 + 3 * n1)) & (r >= rim_out + 10) & (r < 420 + 20 * n1)
    put(q, np.floor(h / 13) * 13 + 0.6 * n3, QUARRY)
    put((r >= ring_out) & (r < rim_out), 16, RIM)
    put((r >= R0) & (r < ring_out), 0, RING)
    # the shaft: a lip at each floor, each a little further in, then the lava lake
    put(r < R0, LAVA_LOW, LAVAZ)
    for i, lip in enumerate(LIPS):
        put((r < R0 - LIP_W * i) & (r >= R0 - LIP_W * (i + 1)), lip, SHAFT)
    # the north: three tiers, a bank behind them, the Crown and the Mast Walk
    north = (th >= 236 + 3 * n1) & (th < 330 + 3 * n1)
    t1, t2, t3 = 224 + 2 * n2, 244 + 2 * n2, 266 + 3 * n1
    put(north & (r >= ring_out) & (r < t1), 8, TIER1)
    put(north & (r >= t1) & (r < t2), 18, TIER2)
    put(north & (r >= t2) & (r < t3), 28, TIER3)
    put(north & (r >= t3) & (r < 300), 34, BANK)
    # flights of steps straight up from the Oath Ring to tier 3, FLIGHT_W wide, so the tiers have
    # more ways up than the pulpit stair and the east steps: three risers onto each tier
    def rise(start, run):
        return np.floor(np.clip((r - start) / run, 0, 1) * 3) / 3
    for deg in FLIGHTS:
        c, s_ = math.cos(math.radians(deg)), math.sin(math.radians(deg))
        across = -du * s_ + dv * c
        along = du * c + dv * s_
        flight = (np.abs(across) < FLIGHT_W / 2) & (along > 0) & (r >= ring_out - 3) & (r < t2 + 8)
        put(flight, 8 * rise(ring_out - 3, 9) + 10 * rise(t1 - 5, 10) + 10 * rise(t2 - 5, 10), STEPS)
    crown = (th >= 249 + 3 * n1) & (th < 298 + 3 * n1) & (r >= 263 + 2 * n2) & (r < 352 + 10 * n1)
    put(crown, 58 + 1.5 * (n3 > 0.6), CROWN)
    mast = (th >= 296) & (th < 344 + 2 * n1) & (r >= 268 + 2 * n2) & (r < 306 + 6 * n1)
    put(mast, 52 - (th - 296) / 48 * 16, MAST)
    # the pulpit stair: tier 3 up to the Crown, straight north
    pst = (th >= 263) & (th < 277) & (r >= 252) & (r < 268)
    put(pst, 28 + np.clip(np.floor((r - 252) / 16 * 6) * 5, 0, 30), STEPS)
    # the east steps: the Oath Ring up past the tiers to the Mast Walk
    est = (th >= 328) & (th < 342) & (r >= ring_out - 2) & (r < 282)
    put(est, np.clip(np.floor((r - ring_out) / 72 * 8) * 5, 0, 40), STEPS)
    # the west: the gully through the tiers and the Saddle behind them
    gully = (th >= 224) & (th < 237 + 3 * n1) & (r >= ring_out - 3) & (r < 268)
    put(gully, 5 + np.clip((r - ring_out) / 60, 0, 1) * 5 + n3, SADDLE)
    saddle = (th >= 222) & (th < 250 + 3 * n1) & (r >= 262) & (r < 324 + 6 * n1)
    put(saddle, 10 + 0.8 * n3, SADDLE)
    cws = (th >= 243) & (th < 251) & (r >= 276) & (r < 318)        # the Crown's west steps
    put(cws, 10 + np.clip(np.floor((th - 243) / 8 * 10) * 5, 0, 48), STEPS)
    # Bell Knoll, with the steps down its north side to the Saddle
    kx, ky = KNOLL_C
    kd = np.hypot(du - kx, (dv - ky) * 1.1)
    # (kept KNOLL_RING_GAP clear of the throat, so the Oath Ring passes it wide enough to walk)
    put((kd < KNOLL_R + 7 * n2 + 2 * n3) & (r >= R0 + KNOLL_RING_GAP), 46 + 2 * (kd < 30) + n3 * 0.8, KNOLL)
    sx, sy = du - (kx + 30), dv - (ky - 48)                       # a strip from the knoll's top down to the Saddle
    along = (sx * 0.45 - sy * 0.89)
    across = (sx * 0.89 + sy * 0.45)
    kst = (along >= 0) & (along < 52) & (np.abs(across) < 12)
    put(kst, 46 - np.clip(np.floor(along / 52 * 7) * 5, 0, 36), STEPS)
    # the Notch: the old quarry cut through the south-east rim, and the groove below it
    notch = (th >= 52 + 2 * n2) & (th < 72 + 2 * n2) & (r >= ring_out - 3) & (r < rim_out + 4)
    put(notch, 10 + 0.8 * n3, NOTCH)
    chan = (th >= 55 + 2 * n2) & (th < 69 + 2 * n2) & (r >= rim_out + 4)
    put(chan, h - 7, CHANNEL)
    # the Quarry Ledge, the quarry's lowest bench, east of the groove
    lx, ly = LEDGE_C
    ld = np.hypot(du - lx, (dv - ly) * 1.3)
    put(ld < 40 + 5 * n2, -70 + n3 * 0.6, LEDGE)
    # the quarry path: steps cut up from the ledge to the foot of the ladder under the rim walk
    (ax, ay), (bx, by) = QUARRY_PATH, LADDER_FOOT
    ex, ey = bx - ax, by - ay
    t = np.clip(((du - ax) * ex + (dv - ay) * ey) / (ex * ex + ey * ey), 0, 1)
    off = np.hypot(du - (ax + t * ex), dv - (ay + t * ey))
    ph = np.minimum(-70 + np.floor(t * 22) * 2.5, -20)
    front = (off >= 9) & (off < 28) & ((du - (ax + t * ex)) * -ey + (dv - (ay + t * ey)) * ex < 0) & (t > 0) & (t < 1)
    put(front & (h > ph - 4), ph - 4 - (off - 9) * 0.6, QUARRY)     # the rock in front cut down so the path shows
    put(off < 9, ph, STEPS)
    return h.astype(np.float32), z, r, th


# ---------- colours ----------

def mix(a, b, t):
    t = np.clip(t, 0, 1)[..., None] if isinstance(t, np.ndarray) else t
    return np.asarray(a, np.float32) * (1 - t) + np.asarray(b, np.float32) * t


def hashed(a, b, n):
    return ((a.astype(np.int64) * 73856093) ^ (b.astype(np.int64) * 19349663)) % n


def lava_colours(r, n2, n3, spread):
    t = np.clip(r / (R0 * spread), 0, 1.6)
    col = np.where((t < 0.25)[..., None], np.asarray(GLOW, np.float32),
                   np.where((t < 0.5)[..., None], np.asarray(LAVA_HOT, np.float32),
                            np.where((t < 0.8)[..., None], np.asarray(LAVA, np.float32), np.asarray(LAVA_DEEP, np.float32))))
    crust = (np.abs(n2) < 0.06) | (n3 > 0.86)
    return np.where(crust[..., None], np.asarray(CRUST, np.float32) + 30, col)


def top_colours(U, V, h, z, r, th):
    n1, n2, n3 = sample(N1, U, V), sample(N2, U, V), sample(N3, U, V)
    du, dv = (U - U0) / S, V / S
    # the outer slope: dark ash and cinders
    out = np.asarray((50, 42, 50), np.float32)[None, None, :] * (1 + 0.1 * n2[..., None]) + 10 * (n3[..., None] > 0.7)
    # red flagstones laid round the throat (the Oath Ring, the rim walk, the Mast Walk)
    rr = np.floor((r - R0) / 13)
    arc = np.radians(th) * r / 22 + (rr % 2) * 0.5
    aa = np.floor(arc)
    grout = (((r - R0) % 13) < 1.2) | ((arc - aa) < 0.07)
    reds = np.array([shade(REDS[3], -58), shade(REDS[3], -48), shade(REDS[0], -50)], np.float32)
    slab = reds[hashed(rr, aa, 3)]
    slab = np.where(grout[..., None], np.asarray(shade(REDS[3], -84), np.float32), slab)
    # old lava flows down the slope: dark crust with a few glowing cracks
    for c, wdt in ((96, 9), (128, 6), (158, 8), (20, 6), (186, 7)):
        dth = np.abs((th - c - 6 * n1 + 180) % 360 - 180) * np.radians(1) * r
        flow = (z == SLOPE) & (dth < wdt + 4 * n2) & (r > 262)
        fc = np.asarray((44, 32, 36), np.float32) + 8 * n3[..., None]
        fc = np.where(((np.abs(n2) < 0.02) & (n3 > 0.5))[..., None], np.asarray(LAVA_DEEP, np.float32), fc)
        out = np.where(flow[..., None], fc, out)
    for zz in (RING, MAST):
        out = np.where((z == zz)[..., None], slab, out)
    greys = np.array([shade(ASH, -26), shade(ASH, -34), shade(ASH_DARK, -6)], np.float32)
    rim = np.where(grout[..., None], np.asarray(shade(ASH, -58), np.float32), greys[hashed(rr, aa, 3)])
    out = np.where((z == RIM)[..., None], rim, out)
    # the oath line: a white ring the cadets stand on, near the throat
    oath = (z == RING) & (np.abs(r - (R0 + 9)) < 1.4) & ((np.floor(th / 3) % 4) != 0)
    out = np.where(oath[..., None], np.asarray(WHITE_D, np.float32), out)
    # the tiers: pale stone benches, darker at the back
    pale = np.asarray(shade(ASH_LIGHT, -6), np.float32)
    joints = ((np.radians(th) * r / 16) % 1) < 0.08
    for zz, k in ((TIER1, 0), (TIER2, -8), (TIER3, -14), (BANK, -30)):
        col = pale + k + 6 * n3[..., None]
        col = np.where(joints[..., None], col - 30, col)
        out = np.where((z == zz)[..., None], col, out)
    steps = np.asarray(shade(ASH_LIGHT, 4), np.float32) + 4 * n3[..., None]
    out = np.where((z == STEPS)[..., None], steps, out)
    # the Crown: obsidian slabs with the phoenix in red and white in the middle
    cu, cv = du - CROWN_C[0], dv - CROWN_C[1]
    gi, gj = np.floor(du / 14), np.floor(dv / 11)
    obs = np.array([OBSIDIAN, OBS_MID, shade(OBS_MID, -8)], np.float32)[hashed(gi, gj, 3)]
    obs = np.where((((du % 14) < 1) | ((dv % 11) < 1))[..., None], np.asarray(shade(OBSIDIAN, -10), np.float32), obs)
    cd = np.hypot(cu, cv)
    obs = np.where(((cd > 26) & (cd < 30))[..., None], np.asarray(WHITE_D, np.float32), obs)
    obs = np.where((cd <= 26)[..., None], np.asarray(FLAG_D, np.float32), obs)
    wings = (cd <= 24) & (np.abs(np.abs(cu) * 0.55 + cv * 0.9 - 2) < 2.6)
    body = (cd <= 24) & (np.abs(cu) < 2.4) & (cv > -16) & (cv < 12)
    obs = np.where((wings | body)[..., None], np.asarray(WHITE, np.float32), obs)
    out = np.where((z == CROWN)[..., None], obs, out)
    # Bell Knoll: bare basalt
    knoll = np.asarray(BASALT_LIGHT, np.float32) + 12 * n2[..., None] + 10 * (n3[..., None] > 0.5)
    out = np.where((z == KNOLL)[..., None], knoll, out)
    # the gully and the Saddle: loose ash and gravel
    grav = np.asarray(ASH_DARK, np.float32) + 10 * n3[..., None] - 6
    out = np.where((z == SADDLE)[..., None], grav, out)
    # the Notch, its groove and the quarry benches: raw cut rock with tool marks
    cut = np.asarray(shade(BASALT_LIGHT, 8), np.float32) + 8 * n3[..., None]
    cut = np.where((((U + V * 0.4) % 7) < 1)[..., None], cut - 22, cut)
    out = np.where(((z == NOTCH) | (z == CHANNEL))[..., None], cut, out)
    quarry = np.asarray(shade(BASALT_LIGHT, -4), np.float32) + 8 * n3[..., None]
    quarry = np.where((((U - V * 0.3) % 9) < 1)[..., None], quarry - 16, quarry)
    out = np.where((z == QUARRY)[..., None], quarry, out)
    ledge = np.asarray(shade(ASH_DARK, 10), np.float32) + 8 * n3[..., None]
    out = np.where((z == LEDGE)[..., None], ledge, out)
    # the lips of the floors below, darker the deeper they are
    for i, lip in enumerate(LIPS):
        m = (z == SHAFT) & (h == lip)
        out = np.where(m[..., None], np.asarray(shade(ASH, -10 - 16 * i), np.float32) + 4 * n3[..., None], out)
    out = np.where((z == LAVAZ)[..., None], lava_colours(r, n2, n3, 1.0), out)
    # the lava lights everything near the throat a little red; the far slope falls into the dark
    warm = np.clip(1 - (r - R0) / 190, 0, 1) * 0.22
    out = np.where((z != LAVAZ)[..., None], mix(out, LAVA_DEEP, warm), out)
    out = mix(out, (12, 10, 22), np.clip((r - 340) / 260, 0, 1) * 0.45)
    return np.clip(out, 0, 255).astype(np.uint8)


# ---------- drawing the height field ----------

class Field:
    def __init__(self):
        self.vs = np.arange(VMAX, VMIN, -DV, dtype=np.float32)
        us = np.arange(W, dtype=np.float32)
        self.U, self.V = np.meshgrid(us, self.vs)
        self.h, self.z, self.r, self.th = heights(self.U, self.V)
        self.top = top_colours(self.U, self.V, self.h, self.z, self.r, self.th)
        self._cache = {}

    def flooded(self, level):
        """Height, zone and colours with the lava up to `level`. Only ground joined to the throat
        floods; at the Notch's level the lava also runs down the groove outside."""
        if level is None:
            return self.h, self.z, self.top
        if level in self._cache:
            return self._cache[level]
        inside = ~np.isin(self.z, (SLOPE, QUARRY, CHANNEL, LEDGE))
        low = (self.h < level) & inside
        lab, _ = ndimage.label(low)
        i0 = int(np.argmin(np.abs(self.vs)))
        under = lab == lab[i0, U0]
        h = np.where(under, np.float32(level), self.h)
        n2, n3 = sample(N2, self.U, self.V), sample(N3, self.U, self.V)
        col = np.where((sample(N1, self.U, self.V) + 0.4 * n2 > 0.1)[..., None], np.asarray(LAVA, np.float32),
                       np.asarray(LAVA_DEEP, np.float32))
        col = np.where((np.abs(n2) < 0.05)[..., None], np.asarray(CRUST, np.float32) + 20, col)
        col = np.where(((np.abs(n2) >= 0.05) & (np.abs(n2) < 0.08))[..., None], np.asarray(LAVA_HOT, np.float32), col)
        if level >= STAGE3:
            flow = self.z == CHANNEL
            col = np.where(flow[..., None], np.where((n3 > 0.4)[..., None], np.asarray(LAVA_HOT, np.float32),
                                                     np.asarray(LAVA, np.float32)), col)
            under = under | flow
        z = np.where(under, LAVAZ, self.z).astype(np.int8)
        top = np.where(under[..., None], col.astype(np.uint8), self.top)
        near = (~under) & inside & (self.h < level + 4)
        top = np.where(near[..., None], mix(top, LAVA, 0.2).astype(np.uint8), top)
        self._cache[level] = (h, z, top)
        return h, z, top


def face_colours(z, depth, hz, u, r, level):
    """The colours of a column of wall below a cell's edge; depth counts down from its top."""
    n = len(depth)
    if r < R0 + 6 and z in (RING, SHAFT, LAVAZ):
        # the shaft wall: dark basalt with strata, red near the lava
        t = np.clip((-hz) / -LAVA_LOW, 0, 1)
        dark = np.asarray(BASALT_DARK, np.float32) - 26 * np.sin(np.pi * np.minimum(t, 0.9))[:, None]
        dark = dark + 10 * ((np.floor(hz) % 9) == 0)[:, None]
        g = np.clip((t - 0.62) / 0.38, 0, 1)
        col = dark * (1 - g[:, None]) + np.asarray(LAVA_DEEP, np.float32) * 0.8 * g[:, None]
    else:
        base = {RING: shade(REDS[3], -70), RIM: shade(ASH, -50), MAST: shade(REDS[3], -66),
                TIER1: shade(REDS[0], -40), TIER2: shade(REDS[0], -44), TIER3: shade(REDS[0], -48),
                BANK: shade(REDS[0], -70), CROWN: OBS_MID, KNOLL: shade(BASALT_LIGHT, 10), STEPS: shade(REDS[0], -36),
                SADDLE: BASALT_DARK, NOTCH: BASALT, CHANNEL: BASALT_DARK, LEDGE: BASALT_DARK, QUARRY: BASALT,
                SLOPE: (36, 30, 38), SHAFT: BASALT_DARK, LAVAZ: CRUST}.get(z, BASALT)
        col = np.tile(np.asarray(base, np.float32), (n, 1))
        col -= np.minimum(depth, 40)[:, None] * 0.6
        if z in (RING, RIM, MAST, TIER1, TIER2, TIER3, BANK, STEPS):        # cut red stone in courses
            course = (np.floor(hz) % 6) == 0
            joint = ((u + np.floor(hz / 6) * 7) % 14) == 0
            col = np.where((course | joint)[:, None], col - 24, col)
        elif z == CROWN:                                                     # obsidian with a sheen
            col = np.where(((np.floor(hz) + u) % 11 == 0)[:, None], np.asarray(OBS_SHEEN, np.float32), col)
        else:                                                                # rough rock in strata
            col = np.where(((np.floor(hz) % 7) == 0)[:, None], col + 12, col)
        if r < 360:
            col = mix(col, LAVA_DEEP, np.clip(1 - (r - R0) / 220, 0, 1) * 0.2)
    if level is not None and r < 320 and z not in (SLOPE, QUARRY, LEDGE):
        g = np.clip(1 - (hz - level) / 14, 0, 1) * 0.7
        col = col * (1 - g[:, None]) + np.asarray(LAVA, np.float32) * g[:, None]
    if n > 3:
        col[0] = INK                                                         # the edge's outline
    return np.clip(col, 0, 255).astype(np.uint8)


def sky(w, h, seed=3):
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = min(1.0, y / (h * 0.36))
        d.line((0, y, w, y), fill=tuple(int(SKY_TOP[j] * (1 - t) + SKY_LOW[j] * t) for j in range(3)))
    rng = random.Random(seed)
    for _ in range(170):
        x, y = rng.randrange(w), rng.randrange(int(h * 0.26))
        d.point((x, y), fill=rng.choice(((200, 200, 220), (150, 150, 180), (230, 220, 200))))
    for k, (base, col) in enumerate(((206, (34, 24, 40)), (224, (28, 20, 34)))):   # the far range
        pts = [(0, h)]
        for x in range(0, w + 40, 40):
            pts.append((x, base + 18 * math.sin(x / (90 + 40 * k) + k) + rng.randrange(8)))
        pts.append((w, h))
        d.polygon(pts, fill=col)
    return np.asarray(img).copy()


def render(field, level=None):
    """Draws the field front to back. Returns the picture and, per pixel, the v, height and zone
    of the ground drawn there (for hiding props and bridges behind nearer ground)."""
    h, z, top = field.flooded(level)
    img = sky(W, H)
    ybuf = np.full(W, H, dtype=np.int32)
    bufv = np.full((H, W), -1e9, dtype=np.float32)
    bufh = np.full((H, W), -1e9, dtype=np.float32)
    bufz = np.full((H, W), -1, dtype=np.int8)
    cols_all = np.arange(W)
    for i, v in enumerate(field.vs):
        yt = np.floor(Y0 + v * K - h[i]).astype(np.int32)
        m = yt < ybuf
        if not m.any():
            continue
        cols = cols_all[m]
        yts, ybs = yt[m], ybuf[m]
        one = (ybs - yts) == 1
        c1, y1 = cols[one], yts[one]
        ok = (y1 >= 0) & (y1 < H)
        c1, y1 = c1[ok], y1[ok]
        img[y1, c1] = top[i, c1]
        bufv[y1, c1] = v
        bufh[y1, c1] = h[i, c1]
        bufz[y1, c1] = z[i, c1]
        for c, y0, yb in zip(cols[~one], yts[~one], ybs[~one]):
            hh = h[i, c]
            a, b = max(y0, 0), min(yb, H)
            if a < b:
                if y0 >= 0:
                    img[y0, c] = top[i, c]
                start = max(y0 + 1, 0)
                if start < b:
                    depth = np.arange(start - y0, b - y0, dtype=np.float32)
                    img[start:b, c] = face_colours(int(z[i, c]), depth, hh - depth, c, float(field.r[i, c]), level)
                bufv[a:b, c] = v
                bufh[a:b, c] = hh - np.arange(a - y0, b - y0)
                bufz[a:b, c] = z[i, c]
        ybuf[m] = np.minimum(ybs, yts)
    pic = Image.fromarray(img).convert("RGBA")
    if level is None:
        bridges(pic, bufv, bufh)
        lip_torches(pic, bufv, bufh)
    return pic, bufv, bufh, bufz


def visible(bufv, bufh, x, y, v, hh):
    """True when no nearer and higher ground covers the pixel."""
    x, y = int(x), int(y)
    if not (0 <= x < W and 0 <= y < H):
        return False
    return not (bufv[y, x] > v + 1 and bufh[y, x] > hh + 2)


def bridges(pic, bufv, bufh):
    """The teachers' and the dormitory floors' bridges, far down the throat."""
    px = pic.load()
    for k, hb in enumerate(BRIDGES):
        half = int(S * (R0 - LIP_W * (k + 2) + 4))
        deck = shade(WOOD, -40 - 18 * k)
        side = shade(deck, -26)
        hw = 11 * S
        for vv in np.arange(hw, -hw, -0.5):
            for u in range(U0 - half, U0 + half):
                x, y = proj(u, vv, hb)
                col = deck if (u % 5) else shade(deck, -14)
                if abs(vv) > hw - 1.4:
                    col = INK
                if visible(bufv, bufh, x, y, vv, hb):
                    px[x, int(y)] = col + (255,)
        for u in range(U0 - half, U0 + half):                      # the side of the deck and the rails
            x, y = proj(u, hw, hb)
            for dy in range(1, 4):
                if visible(bufv, bufh, x, y + dy, hw, hb - dy):
                    px[x, int(y) + dy] = (side if dy < 3 else INK) + (255,)
            for vv in (-hw + 1, hw - 1):
                x, y = proj(u, vv, hb)
                if u % 10 == 0:
                    for dy in range(1, 4):
                        if visible(bufv, bufh, x, y - dy, vv, hb + dy):
                            px[x, int(y) - dy] = shade(WOOD_DARK, -20) + (255,)
                if visible(bufv, bufh, x, y - 3, vv, hb + 3):
                    px[x, int(y) - 3] = shade((170, 150, 110), -50 - 20 * k) + (255,)


def lip_torches(pic, bufv, bufh):
    d = ImageDraw.Draw(pic)
    for i, lip in enumerate(LIPS[:3]):
        rr = R0 - LIP_W * i - 3
        for deg in range(204, 340, 15):
            u, v = polar(deg, rr)
            x, y = proj(u, v, lip)
            if visible(bufv, bufh, x, y - 4, v, lip + 4):
                d.line((x, y - 3, x, y), fill=WOOD_DARK)
                d.point((x, y - 4), fill=LAVA_HOT)
                d.point((x, y - 5), fill=GLOW)


# ---------- props ----------

def sprite(path):
    return Image.open(ART / path).convert("RGBA")


def put(img, spr, x, feet, flip=False, alpha=None):
    box = spr.getbbox() or (0, 0, spr.width, spr.height)
    spr = spr.crop(box)
    if flip:
        spr = spr.transpose(Image.FLIP_LEFT_RIGHT)
    if alpha is not None:
        spr.putalpha(spr.getchannel("A").point(lambda p: int(p * alpha)))
    img.alpha_composite(spr, (int(x - spr.width / 2), int(feet - spr.height)))


def ground_h(u, v):
    h, _, _, _ = heights(np.array([[u]]), np.array([[v]]))
    return float(h[0, 0])


def at(u, v, dh=0):
    """Screen point of the ground at (u, v)."""
    x, y = proj(u, v, ground_h(u, v) + dh)
    return int(x), int(y)


def at_polar(deg, r, dh=0):
    return at(*polar(deg, r), dh)


def mast(d, x, y, tall=44, cut=False):
    d.rectangle((x - 1, y - tall, x, y), fill=shade(WOOD_DARK, -10))
    d.line((x + 1, y - tall, x + 1, y), fill=INK)
    d.rectangle((x - 3, y - 2, x + 3, y), fill=BASALT, outline=INK)
    d.polygon([(x + 1, y - tall), (x + 17, y - tall + 2), (x + 15, y - tall + 6), (x + 17, y - tall + 10), (x + 1, y - tall + 11)],
              fill=FLAG, outline=INK)
    d.line((x + 2, y - tall + 5, x + 14, y - tall + 6), fill=WHITE)
    if cut:                                                    # the one to cut: an axe notch in its foot
        d.polygon([(x - 2, y - 9), (x + 2, y - 7), (x - 2, y - 5)], fill=CREAM)


def brazier(d, x, y, big=False):
    s = 2 if big else 1
    d.line((x - 4 * s, y, x, y - 7 * s), fill=INK, width=s)
    d.line((x + 4 * s, y, x, y - 7 * s), fill=INK, width=s)
    d.polygon([(x - 6 * s, y - 9 * s), (x + 6 * s, y - 9 * s), (x + 4 * s, y - 5 * s), (x - 4 * s, y - 5 * s)], fill=OBSIDIAN, outline=INK)
    d.ellipse((x - 5 * s, y - 16 * s, x + 5 * s, y - 7 * s), fill=LAVA)
    d.ellipse((x - 3 * s, y - 13 * s, x + 3 * s, y - 8 * s), fill=LAVA_HOT)
    d.point((x, y - 17 * s), fill=GLOW)


def glow(pic, x, y, r, col=(255, 150, 60), a=70):
    layer = Image.new("RGBA", pic.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    for k in range(4):
        rr = r * (1 - k / 4)
        ld.ellipse((x - rr, y - rr * 0.7, x + rr, y + rr * 0.7), fill=col + (int(a / 4),))
    pic.alpha_composite(layer)


def pulpit(d, x, y):
    """The pulpit on the Crown's front edge: a stone drum with a red and white drape."""
    d.rectangle((x - 14, y - 15, x + 14, y), fill=OBS_MID, outline=INK)
    d.rectangle((x - 14, y - 15, x + 14, y - 12), fill=OBS_SHEEN, outline=INK)
    d.rectangle((x - 7, y - 12, x + 7, y - 1), fill=FLAG, outline=INK)
    d.rectangle((x - 2, y - 12, x + 2, y - 1), fill=WHITE)


def bell(d, x, y):
    """The Oath Bell in its frame on Bell Knoll."""
    d.rectangle((x - 15, y - 30, x - 12, y), fill=WOOD_DARK, outline=INK)
    d.rectangle((x + 12, y - 30, x + 15, y), fill=WOOD_DARK, outline=INK)
    d.rectangle((x - 18, y - 33, x + 18, y - 29), fill=WOOD, outline=INK)
    d.polygon([(x - 4, y - 28), (x + 4, y - 28), (x + 9, y - 10), (x - 9, y - 10)], fill=STEEL_DARK, outline=INK)
    d.line((x - 8, y - 12, x + 8, y - 12), fill=STEEL)
    d.line((x - 2, y - 26, x - 5, y - 13), fill=STEEL)
    d.ellipse((x - 2, y - 11, x + 2, y - 7), fill=INK)
    d.line((x + 6, y - 10, x + 8, y - 2), fill=CREAM)          # the rope


def oath_stone(d, x, y):
    d.rectangle((x - 4, y - 11, x + 4, y), fill=OBSIDIAN, outline=INK)
    d.line((x - 2, y - 8, x + 2, y - 8), fill=WHITE_D)
    d.line((x - 2, y - 5, x + 1, y - 5), fill=WHITE_D)
    d.point((x - 3, y - 10), fill=OBS_SHEEN)


def arch(d, x, y, w=16, h=20, inside=(22, 16, 28), lit=False):
    d.rectangle((x - w // 2 - 3, y - h - 3, x + w // 2 + 3, y), fill=shade(REDS[0], -40), outline=INK)
    d.rectangle((x - w // 2, y - h + 4, x + w // 2, y), fill=inside, outline=INK)
    d.ellipse((x - w // 2, y - h, x + w // 2, y - h + 8), fill=inside, outline=INK)
    d.rectangle((x - w // 2 + 1, y - h + 4, x + w // 2 - 1, y - h + 6), fill=inside)
    if lit:
        d.rectangle((x - w // 2 + 2, y - 7, x + w // 2 - 2, y - 1), fill=shade(GLOW, -50))


def ladder(d, x, y0, y1):
    d.line((x - 3, y0, x - 3, y1), fill=WOOD_LIGHT)
    d.line((x + 3, y0, x + 3, y1), fill=WOOD_LIGHT)
    for y in range(int(y0) + 2, int(y1), 4):
        d.line((x - 3, y, x + 3, y), fill=WOOD)


def winch_hut(d, x, y):
    d.rectangle((x - 16, y - 16, x + 8, y), fill=shade(WOOD, -30), outline=INK)
    d.polygon([(x - 19, y - 16), (x - 4, y - 24), (x + 11, y - 16)], fill=OBS_MID, outline=INK)
    d.rectangle((x - 6, y - 10, x - 1, y), fill=INK)
    d.point((x - 12, y - 9), fill=GLOW)
    d.line((x + 8, y - 22, x + 26, y - 30), fill=WOOD_DARK, width=2)      # the crane's arm
    d.line((x + 26, y - 30, x + 26, y - 14), fill=CREAM)
    d.rectangle((x + 22, y - 14, x + 30, y - 8), fill=OBSIDIAN, outline=INK)
    for k in range(3):
        d.rectangle((x - 36 + k * 8, y - 7, x - 29 + k * 8, y), fill=OBSIDIAN, outline=INK)
        d.point((x - 34 + k * 8, y - 6), fill=OBS_SHEEN)


def vent(pic, d, x, y):
    """A steam vent on the slope: a glowing crack and a wisp."""
    d.ellipse((x - 4, y - 2, x + 4, y + 2), fill=LAVA_DEEP, outline=INK)
    d.line((x - 2, y, x + 2, y), fill=LAVA_HOT)
    layer = Image.new("RGBA", pic.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    for k in range(4):
        ld.ellipse((x - 4 + k * 2, y - 8 - k * 7, x + 4 + k * 3, y - 2 - k * 7), fill=(200, 190, 200, 40))
    pic.alpha_composite(layer)


def boulder(d, x, y, s):
    d.polygon([(x - s, y), (x - s + 2, y - s), (x + 1, y - s - 2), (x + s, y - s + 2), (x + s, y)], fill=OBSIDIAN, outline=INK)
    d.line((x - s + 3, y - s + 1, x, y - s), fill=OBS_SHEEN)


def lenovijan(seed):
    def extra(d):
        d.line((14, 0, 14, 23), fill=WOOD_DARK)                # a spear
        d.point((14, 0), fill=STEEL)
        d.rectangle((5, 8, 10, 9), fill=(196, 188, 170))      # a scarf
    return person((60 + seed * 30, 40, 30), LENOV, (70, 66, 60), extra)


def label(d, x, y, text, fill=GOLD, fg=INK):
    w = int(d.textlength(text, font=FONT))
    d.rectangle((x, y, x + w + 8, y + 13), fill=fill, outline=INK)
    d.text((x + 4, y + 1), text, font=FONT, fill=fg)
    return x + w + 8


def arrow_head(d, tip, frm, col, size=9):
    ang = math.atan2(tip[1] - frm[1], tip[0] - frm[0])
    pts = [tip, (tip[0] - size * math.cos(ang - 0.45), tip[1] - size * math.sin(ang - 0.45)),
           (tip[0] - size * math.cos(ang + 0.45), tip[1] - size * math.sin(ang + 0.45))]
    d.polygon(pts, fill=col, outline=INK)


def bezier(p0, p1, p2, n=40):
    return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0],
             (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]) for t in (i / n for i in range(n + 1))]


def lava_edge(bufz_stage, bufz_now):
    """Pixels on the edge of the risen lava as seen at a stage, where the start shows no lava."""
    lava = bufz_stage == LAVAZ
    edge = np.zeros_like(lava)
    edge[1:, :] |= lava[1:, :] & ~lava[:-1, :]
    edge[:-1, :] |= lava[:-1, :] & ~lava[1:, :]
    edge[:, 1:] |= lava[:, 1:] & ~lava[:, :-1]
    edge[:, :-1] |= lava[:, :-1] & ~lava[:, 1:]
    return edge & (bufz_now != LAVAZ)


def smoke(pic, seed=5):
    layer = Image.new("RGBA", pic.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    rng = random.Random(seed)
    for k in range(24):
        t = k / 24
        x = U0 + 150 + t * 380 + rng.randrange(-20, 20)
        y = 150 - t * 130 + rng.randrange(-10, 10)
        r = 18 + t * 40
        col = (90, 70, 80) if t > 0.2 else (150, 80, 60)
        ld.ellipse((x - r, y - r * 0.6, x + r, y + r * 0.6), fill=col + (int(40 - 24 * t),))
    pic.alpha_composite(layer)


# ---------- the cast and the places (design polar coordinates) ----------

PARTY = [("player_blue.png", (178, 182), "MC"), ("smokva/donat.png", (170, 194), "Donat"),
         ("phoenix/olgra.png", (186, 186), "Olgra"), ("skamp/opto.png", (164, 180), "Opto")]
KUD = [("phoenix/gregorio.png", (270, 270), "GREGORIO"), ("phoenix/malko.png", (292, 236), "MALKO"),
       ("phoenix/bojko.png", (326, 180), "BOJKO"), ("phoenix/stipki.png", (316, 288), "STIPKI")]
SHIP = (240, 172, 46)      # where the Needle hangs at stage 3, over the flooded ring by the knoll: angle, radius, height
CUT_MAST = (252, 334)       # the Crown's west mast; cut, it falls across the Saddle onto the knoll's north end


def ship_xy():
    u, v = polar(SHIP[0], SHIP[1])
    return int(u), int(Y0 + v * K - SHIP[2])


def ghost_ship(pic, x, feet):
    """The Needle where it will hang at stage 3: a faint body inside a green outline."""
    spr = sprite("phoenix/needle.png").transpose(Image.FLIP_LEFT_RIGHT)
    spr = spr.crop(spr.getbbox())
    a = np.asarray(spr.getchannel("A")) > 0
    edge = a & ~(np.roll(a, 1, 0) & np.roll(a, -1, 0) & np.roll(a, 1, 1) & np.roll(a, -1, 1))
    edge[0, :], edge[-1, :], edge[:, 0], edge[:, -1] = a[0, :], a[-1, :], a[:, 0], a[:, -1]
    edge = edge | (np.roll(edge, 1, 0) & a) | (np.roll(edge, 1, 1) & a)
    body = np.asarray(spr).copy()
    body[..., 3] = (body[..., 3] * 0.35).astype(np.uint8)
    body[edge] = GREEN + (255,)
    pic.alpha_composite(Image.fromarray(body), (x - spr.width // 2, feet - spr.height))


def knoll_face():
    """The foot of Bell Knoll's face on the Oath Ring: the stair head's and the Robing Room's x, and y."""
    kx, ky = real(*KNOLL_C)
    fy = int(Y0 + (ky + 56 * S) * K)
    return int(kx - 26), int(kx + 26), fy


def overview(field):
    pic, bufv, bufh, bufz = render(field)
    _, _, _, z2 = render(field, STAGE2)
    _, _, _, z3 = render(field, STAGE3)
    smoke(pic)
    d = ImageDraw.Draw(pic)
    px = pic.load()
    for zz, col in ((z2, LAVA), (z3, RED_LAVA)):               # the lava lines of stages 2 and 3, dashed
        ys, xs = np.nonzero(lava_edge(zz, bufz))
        for x, y in zip(xs, ys):
            if (x // 4) % 2 == 0:
                px[int(x), int(y)] = col + (255,)
                if y + 1 < H:
                    px[int(x), int(y) + 1] = col + (255,)
    # the slope: vents, obsidian boulders, ash
    rng = random.Random(4)
    for _ in range(120):
        deg, rr = rng.uniform(0, 360), rng.uniform(275, 640)
        if 225 < deg < 325 and rr < 380:
            continue
        x, y = at_polar(deg, rr)
        if not (0 < x < W and 0 < y < H):
            continue
        if rng.random() < 0.25:
            vent(pic, d, x, y)
            d = ImageDraw.Draw(pic)
        else:
            boulder(d, x, y, rng.choice((3, 4, 5, 7)))
    # the oath line's rail posts along the throat, with gaps where it is broken
    for deg in range(0, 360, 7):
        if 100 < deg < 125 or 300 < deg < 318 or 20 < deg < 30:
            continue
        u, v = polar(deg, R0 + 2)
        x, y = proj(u, v, 0)
        if visible(bufv, bufh, x, y - 4, v, 4) and visible(bufv, bufh, x, y, v, 0):
            d.line((x, y - 4, x, y), fill=WHITE_D)
            d.point((x, y - 5), fill=INK)
    for deg in (150, 128, 48, 22, 350, 100, 74):               # the oath stones
        oath_stone(d, *at_polar(deg, 186))
    for deg in (20, 44, 90, 118, 140, 166):                     # torches round the rim walk
        x, y = at_polar(deg, 232)
        kw.torch(d, x, y - 6)
    # Bell Knoll: the Oath Stair's head and the Robing Room door in its face, the bell and the hatch on top
    sx, rx_, fy = knoll_face()
    arch(d, sx, fy, 18, 24)
    for k in range(4):                                          # the stair going down inside
        d.line((sx - 7 + k, fy - 16 + 4 * k, sx + 7 - k, fy - 16 + 4 * k), fill=shade(ASH, -40 + 10 * k))
    arch(d, rx_, fy - 1, 16, 20, lit=True)
    kw.torch(d, sx + 15, fy - 28)
    kw.torch(d, rx_ + 14, fy - 26)
    kxr, kyr = real(*KNOLL_C)
    bx, by = at(kxr + 10, kyr - 26)
    bell(d, bx, by)
    hx, hy = at(kxr - 36, kyr - 12)
    d.rectangle((hx - 7, hy - 4, hx + 7, hy + 1), fill=WOOD_DARK, outline=INK)   # the hatch of the back stair
    d.line((hx - 6, hy - 2, hx + 6, hy - 2), fill=WOOD)
    # the Crown: the pulpit, the Phoenix Fire, masts on its edges, braziers
    px_, py_ = at_polar(270, 266)
    pulpit(d, px_, py_)
    fx, fy2 = at(*real(40, -318))
    glow(pic, fx, fy2 - 14, 50, a=90)
    d = ImageDraw.Draw(pic)
    brazier(d, fx, fy2, big=True)
    for (deg, rr), cut in ((CUT_MAST, True), ((258, 340), False), ((288, 330), False), ((302, 288), False),
                           ((318, 300), False), ((336, 290), False)):
        mast(d, *at_polar(deg, rr), cut=cut)
    for du in (-58, 66):
        x, y = at(*real(du, -290))
        glow(pic, x, y - 8, 22, a=60)
        d = ImageDraw.Draw(pic)
        brazier(d, x, y)
    # the Quarry Ledge: the old winch hut; the quarry path and ladder up to the rim walk
    lx, ly = at(*real(*LEDGE_C))
    winch_hut(d, lx + 14, ly + 2)
    p0 = at(*real(*LADDER_TOP))
    p1 = at(*real(*LADDER_FOOT))
    ladder(d, p0[0], p0[1] - 2, p1[1])
    # the groove under the Notch, where the lava runs out at stage 3
    a, b = at_polar(62, 270), at_polar(63, 470)
    mid = ((a[0] + b[0]) / 2 + 6, (a[1] + b[1]) / 2)
    dashed(d, [a, mid, b], RED_LAVA, 6, 4, 2)
    arrow_head(d, b, mid, RED_LAVA)
    # the cast
    for path, (deg, rr), _ in PARTY + KUD:
        x, y = at_polar(deg, rr)
        put(pic, sprite(path), x, y)
    for k in range(3):                                          # the children in the Robing Room door
        put(pic, sprite("krpa/kid_%d.png" % k), rx_ - 6 + k * 6, fy - 1)
    put(pic, lenovijan(0), rx_ + 20, fy + 3)
    put(pic, lenovijan(1), rx_ - 20, fy + 4, flip=True)
    # the Needle, where it hangs at stage 3, its ramp to the top of the knoll, and its way in
    shipx, shipy = ship_xy()
    ghost_ship(pic, shipx, shipy)
    d = ImageDraw.Draw(pic)
    rp = at(kxr + 30, kyr - 8)
    dashed(d, [(shipx - 66, shipy - 8), rp], CREAM, 3, 2, 2)
    path = bezier((30, 40), (330, 10), (shipx - 30, shipy - 44))
    dashed(d, path, GREEN, 8, 5, 3)
    arrow_head(d, path[-1], path[-4], GREEN, 11)
    marks = {1: (sx, fy - 34), 2: (rx_, fy - 30), 3: (hx - 14, hy - 6),
             4: at_polar(230, 236, 0), 5: at_polar(334, 250, 0), 6: at_polar(270, 258, 0),
             7: at_polar(236, 300, 0), 8: at_polar(286, 146, 0), 9: at_polar(62, 228, 0),
             10: (p0[0] + 14, p0[1] + 10), 11: ((shipx - 50 + rp[0]) // 2 + 2, (shipy - 4 + rp[1]) // 2 + 12)}
    marks[4] = (marks[4][0] - 2, marks[4][1] - 8)
    marks[5] = (marks[5][0] + 8, marks[5][1] - 8)
    marks[6] = (marks[6][0] + 16, marks[6][1] - 10)
    marks[7] = (marks[7][0], marks[7][1] - 8)
    marks[8] = (marks[8][0], marks[8][1] - 6)
    marks[9] = (marks[9][0] - 4, marks[9][1] - 4)
    spots = dict(sx=sx, rx=rx_, fy=fy, bx=bx, by=by, px=px_, py=py_, fx=fx, fy2=fy2, lx=lx, ly=ly,
                 shipx=shipx, shipy=shipy, hx=hx, hy=hy)
    return pic, marks, spots


def overview_sheet(field):
    pic, marks, s = overview(field)
    d = ImageDraw.Draw(pic)
    label(d, 12, 10, "THE KINDERYOUTH VOLCANO: THE OATH TERRACE AT THE TOP (concept, 1x)", fill=INK, fg=CREAM)
    mx = {n: p for n, p in marks.items()}
    places = [
        ("THE CROWN", s["px"] - 40, s["py"] - 98),
        ("PULPIT", s["px"] - 70, s["py"] - 12),
        ("PHOENIX FIRE", s["fx"] + 24, s["fy2"] - 34),
        ("BELL KNOLL", s["bx"] - 110, s["by"] - 50),
        ("OATH BELL", s["bx"] + 22, s["by"] - 34),
        ("OATH STAIR (up from the chapel)", s["sx"] - 210, s["fy"] - 22),
        ("ROBING ROOM: the children", s["rx"] + 30, s["fy"] - 50),
        ("THE SADDLE", mx[7][0] - 84, mx[7][1] - 6),
        ("THE TIERS", U0 - 40, 360),
        ("THE MAST WALK", mx[5][0] + 16, mx[5][1] - 70),
        ("THE OATH RING", U0 + 196, 602),
        ("THE THROAT: the shaft down past the three floors", U0 - 150, 566),
        ("THE NOTCH (old quarry cut)", mx[9][0] + 14, mx[9][1] - 7),
        ("QUARRY LEDGE", s["lx"] + 46, s["ly"] - 20),
        ("OLD QUARRY WORKINGS", s["lx"] + 70, s["ly"] - 120),
        ("RIM WALK", at_polar(128, 236)[0] - 60, at_polar(128, 236)[1] - 4),
        ("MAST: cut it for a bridge", mx[7][0] + 20, mx[7][1] - 86),
    ]
    for text, x, y in places:
        label(d, x, y, text)
    tags = [("MC, Donat, Olgra, Opto", PARTY[0][1], -70, 14, PARTY_COL),
            ("GREGORIO", KUD[0][1], 18, -40, KUD_COL),
            ("MALKO", KUD[1][1], -56, -24, KUD_COL),
            ("BOJKO", KUD[2][1], 14, -34, KUD_COL),
            ("STIPKI", KUD[3][1], 14, -44, KUD_COL)]
    for text, (deg, rr), dx, dy, col in tags:
        x, y = at_polar(deg, rr)
        label(d, x + dx, y + dy, text, fill=col)
    label(d, s["rx"] + 30, s["fy"] - 4, "2 Lenovijans guard them", fill=PARTY_COL)
    label(d, U0 + 300, 520, "lava, stage 2", fill=LAVA)
    t1 = at_polar(302, 214)
    label(d, t1[0] + 8, t1[1] - 6, "lava, stage 3 (tier 1)", fill=RED_LAVA)
    label(d, U0 + 50, 760, "stage 3: the lava pours out here", fill=RED_LAVA)
    label(d, 40, 52, "THE NEEDLE: comes down by Bell Knoll at stage 3 (outline)", fill=GREEN)
    for n, (x, y) in marks.items():
        marker(d, x, y, n, 8)
    sheet = Image.new("RGBA", (W, H + 64), BG + (255,))
    sheet.alpha_composite(pic, (0, 0))
    d = ImageDraw.Draw(sheet)
    d.text((12, H + 8),
           "The top of the KinderYouth volcano, above the great hall floor. Middle: the throat, the open shaft (the floors' lips and bridges below). Round it the Oath Ring, where cadets are sworn in;\n"
           "north the tiers rise to the Crown with Gregorio's pulpit and the Phoenix Fire; north-west Bell Knoll (the Oath Stair comes up in its face, the Robing Room is inside it); north-east the Mast Walk;\n"
           "south the rim walk, broken in the south-east at the Notch. Green arrow: the Needle's way in at stage 3. Dashed lines: how far the lava comes at stages 2 and 3. Numbers: see the levels sheet.",
           font=FONT, fill=CREAM, spacing=4)
    return sheet


# ---------- the levels sheet ----------

LEGEND = [
    "1  Oath Stair: Phoenix Chapel (great hall floor) <-> its head in Bell Knoll's face, on the Oath Ring",
    "2  Robing Room door: Oath Ring <-> Robing Room (inside Bell Knoll)",
    "3  Back stair and hatch: Robing Room <-> top of Bell Knoll, by the bell",
    "4  West gully: Oath Ring <-> west end of the tiers <-> the Saddle (lava at stage 3)",
    "5  East steps: Oath Ring <-> east end of the tiers <-> the Mast Walk",
    "6  Pulpit stair: tier 3 <-> the Crown",
    "7  Saddle path: Bell Knoll <-> the Saddle <-> the Crown's west steps; at stage 3 the cut mast",
    "   falls across it, from the Crown's west edge to the knoll",
    "8  The throat's edge, one way down: a body knocked off the Oath Ring drops to the great",
    "   hall floor and comes back up by 1. From stage 2 the throat is lava",
    "9  The Notch, one way down: a body knocked through it slides down the scree to the Quarry Ledge",
    "10 Quarry path and ladder: Quarry Ledge -> the rim walk",
    "11 The Needle's ramp: top of Bell Knoll <-> the ship (stage 3)",
    "",
    "Every other edge (a tier, the Crown, the Mast Walk, Bell Knoll's face) drops a body",
    "to the level below it, as falls do everywhere in the game.",
]

STAGE_TEXT = [
    ("STAGE 1: THE OATH TERRACE (lava at the bottom)", [
        "Bojko (who flew across the crater on his Hussar Wings after his",
        "duel with Olgra) and Stipki (who got away from Opto) have warned",
        "Gregorio, so the KUD is waiting.",
        "Four against four on the whole terrace. Gregorio speaks from the",
        "pulpit, \"I knew you'd come up\", and comes down into the fight",
        "when the first KUD falls. Malko holds the tiers, Bojko charges",
        "round the Oath Ring, Stipki shoots from the Mast Walk.",
        "The children wait in the Robing Room with two Lenovijan fighters.",
        "To use: the Oath Bell (cut it loose: it rolls off the knoll, across",
        "the ring and into the throat, knocking down anyone in its way);",
        "the oath stones (cover from Stipki's arrows; they break)."]),
    ("STAGE 2: THE VOLCANO WAKES (lava at the Oath Ring)", [
        "When Gregorio falls below half health he drives the Glitching",
        "Rod into the pulpit. The lava climbs the shaft: the yard and the",
        "three floors go under (the soldiers in the yard run out of the",
        "gate) and the Oath Ring and the throat turn to lava. Anyone",
        "knocked in is badly burned and thrown back onto the nearest",
        "step. The fight goes up onto the tiers, the Mast Walk and the",
        "Crown. The children climb the back stair (3) onto Bell Knoll.",
        "To use: tip the Phoenix Fire down the pulpit stair (coals burn",
        "on the tiers)."]),
    ("STAGE 3: THE NOTCH AND THE NEEDLE (lava at the sill)", [
        "The lava reaches the Notch's sill and pours out down the slope,",
        "towards the city; it rises no higher. Tier 1 and the Saddle go",
        "under, so Bell Knoll and the rim walk are cut off from the",
        "Crown (the Notch cuts the rim walk). Veki brings the Needle down",
        "into the crater mouth beside the knoll (green arrow), holds it",
        "in the heat and lowers the ramp (11): the children board first.",
        "The party fights on the Crown and the upper tiers, cuts the",
        "Crown's west mast so it falls across the Saddle onto the knoll,",
        "crosses and boards last. The Needle climbs out of the smoke.",
        "The rim's outer side is too steep and hot to climb down."]),
]


def sheet_label(d, x, y, title):
    d.rectangle((x, y, x + int(d.textlength(title, font=FONT)) + 8, y + 13), fill=GOLD, outline=INK)
    d.text((x + 4, y + 1), title, font=FONT, fill=INK)


def side_cut():
    """The volcano cut through from Bell Knoll (left) through the throat to the Crown (right).
    The top is drawn twice as tall as the floors below so its tiers can be told apart."""
    w, h = 720, 600
    img = Image.fromarray(sky(w, h, 9)[:, :, :3]).convert("RGBA")
    d = ImageDraw.Draw(img)
    cx = 360
    sh = 92                                     # half the shaft's width
    ring_y = 170
    floors = [("GREAT HALL FLOOR", 250), ("TEACHERS' FLOOR", 320), ("DORMITORY FLOOR", 390), ("DRILL YARD", 470)]
    top = [(0, 560), (70, 300), (120, 170), (140, 104), (150, 96), (214, 96), (222, ring_y), (cx - sh, ring_y),
           (cx + sh, ring_y), (cx + sh + 30, ring_y), (cx + sh + 30, ring_y - 16), (cx + sh + 56, ring_y - 16),
           (cx + sh + 56, ring_y - 36), (cx + sh + 82, ring_y - 36), (cx + sh + 82, ring_y - 56), (cx + sh + 100, ring_y - 56),
           (cx + sh + 100, ring_y - 116), (cx + sh + 200, ring_y - 116), (650, 150), (690, 300), (w, 560), (w, h), (0, h)]
    d.polygon(top, fill=(46, 38, 46), outline=INK)
    rng = random.Random(2)
    for _ in range(260):                        # rock texture
        x, y = rng.randrange(w), rng.randrange(100, h)
        if img.getpixel((x, y))[:3] == (46, 38, 46):
            d.point((x, y), fill=(60, 50, 58))
    # the shaft and the lava chamber under it
    d.rectangle((cx - sh, ring_y, cx + sh, 540), fill=(20, 14, 22))
    d.ellipse((cx - 170, 520, cx + 170, 600), fill=LAVA_DEEP, outline=INK)
    d.rectangle((cx - sh, 536, cx + sh, h), fill=LAVA)
    d.rectangle((cx - sh + 30, 556, cx + sh - 30, h), fill=LAVA_HOT)
    # the floors: a gallery each side of the shaft, rooms beyond
    for name, fy in floors:
        x_out = 300 if name == "DRILL YARD" else 230
        for sgn in (-1, 1):
            x0, x1 = sorted((cx + sgn * sh, cx + sgn * x_out))
            d.rectangle((x0, fy - 44, x1, fy), fill=(30, 24, 32), outline=INK)
            d.rectangle((x0, fy, x1, fy + 5), fill=shade(ASH, -30), outline=INK)
            if name != "DRILL YARD":
                for k in range(3):                       # doors and torches along the gallery's back
                    xx = x0 + 22 + k * ((x1 - x0 - 40) // 3)
                    d.rectangle((xx, fy - 22, xx + 9, fy), fill=WOOD_DARK, outline=INK)
                    d.point((xx + 7, fy - 11), fill=GLOW)
                    kw.torch(d, xx + 18, fy - 28)
        sheet_label(d, cx + sh + 8, fy - 40, name)
    for fy in (320, 390):                                # the bridges
        d.rectangle((cx - sh, fy - 4, cx + sh, fy + 1), fill=WOOD, outline=INK)
    d.rectangle((40, 430, 66, 470), fill=SKY_LOW, outline=INK)          # the yard's gate, open to the slope
    sheet_label(d, 8, 404, "GATE")
    for k in range(4):
        put(img, sprite("phoenix/soldier_cossack.png" if k % 2 else "phoenix/soldier_chokha.png"), 90 + k * 22, 470)
    sheet_label(d, 76, 476, "city soldiers hold the yard")
    # the Phoenix Chapel on the great hall floor, the Oath Stair up through the rock
    d.rectangle((150, 206, 216, 250), fill=shade(REDS[3], -40), outline=INK)
    d.rectangle((176, 214, 190, 224), fill=LAVA)
    sheet_label(d, 112, 256, "PHOENIX CHAPEL")
    for k in range(14):
        x = 196 + k * 2
        y = 246 - k * 5
        d.rectangle((x, y, x + 6, y + 3), fill=shade(ASH, -10 + k * 2), outline=INK)
    # Bell Knoll: the Robing Room inside, its back stair, the bell on top
    d.rectangle((150, 136, 206, ring_y - 2), fill=shade(REDS[0], -50), outline=INK)
    d.rectangle((152, 138, 204, 142), fill=FLAG_D)
    for k in range(5):
        d.rectangle((156 + k * 2, 132 - k * 7, 164 + k * 2, 135 - k * 7), fill=shade(ASH, -20), outline=INK)
    d.rectangle((150, 96, 164, 99), fill=WOOD_DARK, outline=INK)
    bell(d, 190, 96)
    sheet_label(d, 20, 130, "ROBING ROOM")
    sheet_label(d, 20, 80, "BELL KNOLL")
    sheet_label(d, cx - 40, ring_y + 10, "OATH RING")
    sheet_label(d, cx - 40, ring_y + 40, "THE THROAT")
    sheet_label(d, cx + sh + 120, ring_y - 30, "TIERS 1-3")
    pulpit(d, cx + sh + 116, ring_y - 116)
    brazier(d, cx + sh + 150, ring_y - 116, big=True)
    mast(d, cx + sh + 186, ring_y - 116)
    sheet_label(d, cx + sh + 112, ring_y - 104, "THE CROWN")
    put(img, sprite("phoenix/gregorio.png"), cx + sh + 132, ring_y - 116)
    put(img, sprite("phoenix/malko.png"), cx + sh + 68, ring_y - 36)
    # the party and the children coming out of the stair head
    for k, path in enumerate(("player_blue.png", "phoenix/olgra.png", "smokva/donat.png", "skamp/opto.png")):
        put(img, sprite(path), 228 + k * 11, ring_y)
    for k in range(3):
        put(img, sprite("krpa/kid_%d.png" % k), 168 + k * 12, ring_y - 2)
    # the climb with the children: the near stairs up the three floors, the chapel, the Oath Stair
    route = [(cx - 200, 466), (cx - 200, 390), (cx - 216, 320), (cx - 216, 250), (200, 246), (226, ring_y)]
    dashed(d, route, (226, 56, 48), 5, 4, 2)
    # how high the lava stands at each stage, and the shaft tinted where it fills
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).rectangle((cx - sh, ring_y - 12, cx + sh, 536), fill=LAVA + (26,))
    img.alpha_composite(layer)
    d = ImageDraw.Draw(img)
    for col, y in ((LAVA_HOT, 534), (LAVA, ring_y - 3), (RED_LAVA, ring_y - 12)):
        dashed(d, [(cx - sh - 40, y), (cx + sh + 40, y)], col, 6, 4, 2)
    d.text((cx + sh + 44, ring_y - 6), "2", font=FONT, fill=LAVA)
    d.text((cx + sh + 44, ring_y - 18), "3", font=FONT, fill=RED_LAVA)
    d.text((cx + sh + 44, 528), "1", font=FONT, fill=LAVA_HOT)
    # the Needle at stage 3, beside the knoll, and its way in
    put(img, sprite("phoenix/needle.png"), 300, 116, flip=True, alpha=0.85)
    dashed(d, [(228, 104), (196, 96)], CREAM, 3, 2, 2)
    path = bezier((700, 20), (470, 20), (380, 86))
    dashed(d, path, GREEN, 7, 4, 3)
    arrow_head(d, path[-1], path[-4], GREEN)
    for n, (x, y) in {1: (214, 214), 2: (178, 158), 3: (146, 110), 6: (cx + sh + 92, ring_y - 82), 8: (cx - sh + 12, ring_y + 14),
                      11: (214, 86)}.items():
        marker(d, x, y, n, 7)
    return img


PLAN_COLOURS = [  # (key colour, key text)
    ((232, 104, 32), "the throat: lava lake far below"),
    ((168, 64, 54), "0  Oath Ring: lava at stage 2"),
    ((206, 132, 80), "8-10  tier 1, gully, Saddle, Notch sill: lava at stage 3"),
    ((214, 180, 120), "16-18  rim walk, tier 2"),
    ((216, 208, 170), "28-34  tier 3, the bank behind it"),
    ((150, 176, 214), "36-52  Mast Walk, Bell Knoll"),
    ((236, 236, 246), "58  the Crown"),
    ((66, 58, 70), "outside: the slope, the quarry"),
]


def plan_xy(du, dv):
    return 200 + du / 2, 210 + dv / 2


def plan():
    """The top from straight above at half size, coloured by height."""
    du = np.arange(-400, 400, 2, dtype=np.float32)
    dv = np.arange(-420, 380, 2, dtype=np.float32)
    DU, DV_ = np.meshgrid(du, dv)
    h, z, r, th = heights(U0 + DU * S, DV_ * S)
    pc = [c for c, _ in PLAN_COLOURS]
    col = np.zeros(DU.shape + (3,), np.uint8)
    col[:] = pc[7]
    col[(h >= 6) & (h < 13)] = pc[2]
    col[(h >= 13) & (h < 24)] = pc[3]
    col[(h >= 24) & (h < 35)] = pc[4]
    col[(h >= 35) & (h < 56)] = pc[5]
    col[z == CROWN] = pc[6]
    col[z == RING] = pc[1]
    col[(z == SHAFT) | (z == LAVAZ)] = pc[0]
    col[np.isin(z, (SLOPE, QUARRY, CHANNEL, LEDGE))] = pc[7]
    col[z == NOTCH] = pc[2]
    col[z == STEPS] = (240, 240, 240)
    col[(z == STEPS) & (((DU + DV_) % 8) < 3)] = (120, 120, 130)
    col[z == LEDGE] = (110, 100, 114)
    col[z == CHANNEL] = (90, 70, 74)
    a = col.astype(int)
    edge = np.zeros(a.shape[:2], bool)
    edge[1:, :] |= (np.abs(a[1:] - a[:-1]).sum(2) > 0)
    edge[:, 1:] |= (np.abs(a[:, 1:] - a[:, :-1]).sum(2) > 0)
    col[edge] = INK
    img = Image.fromarray(col).convert("RGBA")
    d = ImageDraw.Draw(img)

    def pp(deg, rr):
        return plan_xy(rr * math.cos(math.radians(deg)), rr * math.sin(math.radians(deg)))

    kx, ky = KNOLL_C
    for text, (x, y) in (("THE CROWN", pp(270, 330)), ("MAST WALK", pp(330, 330)), ("BELL KNOLL", plan_xy(kx - 60, ky - 74)),
                         ("THE SADDLE", pp(226, 352)), ("TIERS", pp(286, 236)), ("THROAT", (176, 204)),
                         ("OATH RING", pp(150, 176)), ("RIM WALK", pp(120, 262)), ("NOTCH", pp(56, 280)),
                         ("QUARRY LEDGE", plan_xy(LEDGE_C[0] - 40, LEDGE_C[1] + 46)), ("SLOPE", pp(160, 330))):
        tw = d.textlength(text, font=FONT)
        d.rectangle((x - tw / 2 - 2, y - 6, x + tw / 2 + 2, y + 6), fill=INK)
        d.text((x - tw / 2, y - 6), text, font=FONT, fill=CREAM)
    marks = {1: plan_xy(kx - 10, ky + 56), 2: plan_xy(kx + 12, ky + 56), 3: plan_xy(kx - 30, ky - 6),
             4: pp(230, 236), 5: pp(334, 250), 6: pp(270, 258), 7: pp(240, 300), 8: pp(286, 146), 9: pp(62, 228),
             10: pp(44, 262), 11: plan_xy(kx + 34, ky - 14)}
    for n, (x, y) in marks.items():
        marker(d, x, y, n, 6)
    return img


def robing_room():
    """The Robing Room inside Bell Knoll, in the floors' room style: the back wall seen from the front. Drawn at 2x."""
    w, h, band = 200, 124, 26
    a = Image.new("RGBA", (w, h), INK + (255,))
    floor = kf.texture("stone", 91).crop((0, 0, w - 8, h - band - 6))
    a.alpha_composite(floor, (4, band + 2))
    d = ImageDraw.Draw(a)
    d.rectangle((4, 4, w - 5, band), fill=shade(REDS[3], -70), outline=INK)
    for x in range(14, w - 60, 20):                     # pegs with the oath sashes, red and white
        if abs(x - (w // 2 - 10)) < 16:
            continue
        d.line((x, 10, x, 22), fill=FLAG)
        d.line((x + 2, 10, x + 2, 22), fill=WHITE)
        d.point((x + 1, 9), fill=WOOD_DARK)
    kw.portrait(d, w // 2 - 18, 6)
    kw.torch(d, 8, 12)
    kw.torch(d, w - 58, 12)
    sx = w - 46                                         # the back stair up into the rock (3)
    for k in range(6):
        d.rectangle((sx, band + 10 - k * 3, sx + 30, band + 13 - k * 3), fill=shade(REDS[3], -40 + k * 8), outline=INK)
    d.rectangle((sx, 4, sx + 30, band - 8), fill=INK)
    for y in (band + 30, band + 62):                    # benches
        d.rectangle((16, y, 110, y + 5), fill=WOOD, outline=INK)
        d.line((18, y + 5, 18, y + 9), fill=WOOD_DARK)
        d.line((108, y + 5, 108, y + 9), fill=WOOD_DARK)
    d.rectangle((134, band + 44, 160, band + 58), fill=WOOD_DARK, outline=INK)   # the chest of oath books
    d.line((134, band + 50, 160, band + 50), fill=STEEL_DARK)
    d.rectangle((86, h - 8, 114, h), fill=(22, 16, 28), outline=INK)            # the door to the Oath Ring (2)
    big = a.resize((w * 2, h * 2), Image.NEAREST)

    def put2(spr, x, feet, flip=False):
        spr = spr.crop(spr.getbbox())
        put(big, spr.resize((spr.width * 2, spr.height * 2), Image.NEAREST), x, feet, flip)

    for k, (x, y) in enumerate(((50, 110), (86, 112), (124, 110), (60, 176), (100, 178), (146, 178), (330, 204))):
        put2(sprite("krpa/kid_%d.png" % (k % 4)), x, y)
    put2(lenovijan(0), 246, 236)
    put2(lenovijan(1), 156, 238, flip=True)
    d = ImageDraw.Draw(big)
    marker(d, 200, 224, 2, 8)
    marker(d, (sx + 15) * 2, 2 * band + 34, 3, 8)
    return big


def stage_render(field, level, box, sc):
    """One stage of the fight: the terrace cut from the overview's angle and scaled, with lettered dots
    (blue the party, red the KUD, yellow the children) drawn after scaling so they stay readable."""
    pic, _, _, _ = render(field, level)
    d = ImageDraw.Draw(pic)
    kxr, kyr = real(*KNOLL_C)
    sx, rx_, fy = knoll_face()
    if level == STAGE3:
        shipx, shipy = ship_xy()
        put(pic, sprite("phoenix/needle.png"), shipx, shipy, flip=True)
        a = at_polar(*CUT_MAST, 4)
        b = at(kxr - 4, kyr - 64, 4)
        d.line((a, b), fill=INK, width=11)
        d.line((a, b), fill=WOOD_DARK, width=8)
        d.line((a, b), fill=WOOD_LIGHT, width=3)
    crop = pic.crop(box).resize((int((box[2] - box[0]) * sc), int((box[3] - box[1]) * sc)), Image.LANCZOS)
    d = ImageDraw.Draw(crop)

    def tr(p):
        return ((p[0] - box[0]) * sc, (p[1] - box[1]) * sc)

    if level is None:
        party = [(176, 186, "MC"), (168, 206, "D"), (190, 194, "Ol"), (158, 182, "Op")]
        kud = [(270, 270, "G"), (292, 236, "Ma"), (326, 180, "B"), (316, 288, "S")]
        kids = [(rx_, fy - 6)]
    elif level == STAGE2:
        party = [(258, 238, "MC"), (300, 282, "D"), (244, 250, "Ol"), (282, 244, "Op")]
        kud = [(270, 266, "G"), (266, 250, "Ma"), (310, 256, "B"), (324, 294, "S")]
        kids = [at(kxr - 10, kyr - 14)]
    else:
        party = [(256, 304, "MC"), (282, 284, "D"), (246, 290, "Ol"), (294, 300, "Op")]
        kud = [(272, 300, "G")]
        kids = [at(kxr - 4, kyr - 14)]
    if level == STAGE2:                                  # the children's way up: the back stair to the top of the knoll
        hx, hy = at(kxr - 36, kyr - 12)
        dashed(d, [tr((rx_, fy - 8)), tr((hx - 8, fy - 20)), tr((hx, hy))], GOLD, 5, 3, 3)
    if level == STAGE3:                                  # the crossing on the mast and the boarding, and the ship's way in
        shipx, shipy = ship_xy()
        a = at_polar(*CUT_MAST, 4)
        b = at(kxr - 4, kyr - 64, 4)
        dashed(d, [tr(at_polar(256, 304, 10)), tr(a)], GOLD, 6, 4, 3)
        dashed(d, [tr(b), tr((shipx - 60, shipy - 10))], GOLD, 6, 4, 3)
        path = [tr(p) for p in bezier((300, 150), (330, 220), (shipx - 30, shipy - 44))]
        dashed(d, path, GREEN, 7, 4, 3)
        arrow_head(d, path[-1], path[-4], GREEN, 11)
    for deg, rr, t in party:
        dot(d, *tr(at_polar(deg, rr, 10)), t, PARTY_COL)
    for deg, rr, t in kud:
        dot(d, *tr(at_polar(deg, rr, 10)), t, KUD_COL)
    for x, y in kids:
        dot(d, *tr((x, y - 6)), "kids", GOLD)
    return crop


def dot(d, x, y, text, col):
    w = int(d.textlength(text, font=FONT))
    r = max(8, w // 2 + 4)
    d.ellipse((x - r, y - 8, x + r, y + 8), fill=col, outline=INK, width=2)
    d.text((x - w / 2, y - 6), text, font=FONT, fill=INK)


def levels_sheet(field):
    sheet = Image.new("RGBA", (1460, 1548), BG + (255,))
    d = ImageDraw.Draw(sheet)
    # the cut
    sheet_label(d, 20, 10, "CUT THROUGH THE VOLCANO: Bell Knoll (left), the throat, the Crown (right); the top drawn twice as tall")
    sheet.alpha_composite(side_cut(), (20, 28))
    d.text((20, 636), "Red dashes: the climb with the children, up the near stairs of the three floors, through the Phoenix\n"
                      "Chapel and up the Oath Stair to Bell Knoll. Green: the Needle's way in at stage 3.",
           font=FONT, fill=CREAM, spacing=3)
    for k, (col, text) in enumerate(((LAVA_HOT, "1  stage 1: the lava lake, where it always is"),
                                      (LAVA, "2  stage 2: the yard and the three floors go under, then the Oath Ring"),
                                      (RED_LAVA, "3  stage 3: up to the Notch's sill (tier 1, the Saddle); it can't rise higher"))):
        y = 672 + k * 16
        d.rectangle((20, y, 32, y + 12), fill=col, outline=INK)
        d.text((40, y), text, font=FONT, fill=CREAM)
    # the plan
    pl = plan()
    sheet_label(d, 760, 10, "THE TOP FROM ABOVE (plan, half size): colour = height")
    sheet.alpha_composite(pl, (760, 28))
    for k, (col, text) in enumerate(PLAN_COLOURS):
        y = 30 + k * 20
        d.rectangle((1170, y, 1184, y + 12), fill=col, outline=INK)
        d.text((1190, y), text, font=FONT, fill=CREAM)
    d.rectangle((1170, 30 + 8 * 20, 1184, 42 + 8 * 20), fill=(240, 240, 240), outline=INK)
    d.text((1190, 30 + 8 * 20), "steps (stripes)", font=FONT, fill=CREAM)
    d.text((1170, 214), "The tiers face south, towards\nthe throat and the pulpit. The\nrim is lowest at the Notch, so\n"
                        "the lava can't come higher than\nits sill.", font=FONT, fill=CREAM, spacing=3)
    # the Robing Room
    rr = robing_room()
    sheet_label(d, 760, 440, "ROBING ROOM (inside Bell Knoll), 2x")
    sheet.alpha_composite(rr, (760, 458))
    d.text((1172, 462), "Pegs with oath sashes, benches,\nthe chest of oath books, Gregorio\non the wall. "
                        "Door 2 to the Oath\nRing, the back stair 3 up to\nthe hatch by the bell.\n\n"
                        "The children wait here in stage 1\nwith two Lenovijan fighters who\ncame up with the party.",
           font=FONT, fill=CREAM, spacing=3)
    # the connections and the notes
    sheet_label(d, 20, 730, "CONNECTIONS (numbers on both sheets)")
    d.text((20, 750), "\n".join(LEGEND), font=FONT, fill=CREAM, spacing=3)
    d.text((760, 730), "WHO GUARDS THE CHILDREN: two Lenovijan fighters who climbed with the party (the\n"
                       "rest were pushed back at the gate), inside the Robing Room with the door barred. In\n"
                       "stage 2 they take the children up the back stair onto Bell Knoll, in stage 3 up the ramp.\n\n"
                       "WHY IT ISN'T KRPA AGAIN: Krpa was a run across a dock under bombardment. Here\n"
                       "nobody runs anywhere: the ground under the fight shrinks step by step, the ship comes\n"
                       "down into the danger, and the last thing is a crossing on a felled mast.",
           font=FONT, fill=CREAM, spacing=3)
    # the stages
    y0 = 1028
    sheet_label(d, 20, y0 - 34, "THE FIGHT IN THREE STAGES (blue: the party, red: the KUD, yellow: the children)")
    box, sc = (270, 140, 1010, 720), 0.6
    x = 20
    for level, (title, lines) in zip((None, STAGE2, STAGE3), STAGE_TEXT):
        img = stage_render(field, level, box, sc)
        sheet_label(d, x, y0 - 16, title)
        sheet.alpha_composite(img, (x, y0))
        d.text((x, y0 + img.height + 6), "\n".join(lines), font=FONT, fill=CREAM, spacing=2)
        x += img.width + 22
    return sheet


def main():
    field = Field()
    overview_sheet(field).convert("RGB").save(OUT)
    levels_sheet(field).convert("RGB").save(LEVELS_OUT)
    print(OUT.relative_to(ROOT), LEVELS_OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
