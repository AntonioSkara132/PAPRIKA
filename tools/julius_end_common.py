#!/usr/bin/python3
"""Shared parts of the four "MC kills Julius" concept sheets (tools/create_julius_end_<a|b|c|d>_concept.py).

The setup is the same in all four: in the market of Pajser, Davor lies dead on the street, Nikola is
beaten, and Julius has glitched the MC down onto the ground and stands over them giving a speech. This
module draws that setup on the real town map (create_nikola_market_smash_concept.Scene), the Banishing
arrow (pale white shaft, void-black head with a violet rim, a faint violet glow), Julius being erased by
it (his pixels turn to void and drift away, no gold), and lays out a sheet in the style of
create_julius_gold_concept.py: 3x panels on the dark background, a yellow label over each, a caption
under it, and short speech notes drawn at sheet scale so they stay readable.

Deterministic: only seeded random.Random. Run with /usr/bin/python3.
"""

from pathlib import Path
import math
import random
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))

import create_nikola_market_smash_concept as mk
from create_julius_gold_concept import (fringe, tint, hnoise, julius_sprite, text_block,
                                        MAGENTA, CYAN, WHITE, VOID, VOID_L, INKA, FW, FH)
from create_skamp_cast_concept import over, flash, squash, label, SHIELD_FILL
from create_otpornik_ship_art import INK, CREAM, FONT
from create_nikola_air_concept import BG, mc_sprite, put

ROOT = Path(__file__).resolve().parent.parent
S = 3

# the Banishing arrow, the same in every sheet
SHAFT = (238, 236, 248, 255)
SHAFT_D = (182, 176, 204, 255)
HEAD = (20, 6, 32, 255)
HEAD_RIM = (150, 86, 232, 255)
FLETCH = (206, 188, 255, 255)
GLOW = (176, 128, 255)

# the MC's colours, for the streak in sheet B
MC_BLUE = (78, 131, 207, 255)
MC_YELLOW = (250, 210, 80, 255)

BOW = (150, 100, 58, 255)
BOW_L = (196, 146, 92, 255)
STRING = (230, 226, 214, 255)


# ---------- sprites ----------

def opto_sprite():
    return Image.open(ROOT / "assets/art/skamp/opto.png").convert("RGBA")


def lying(spr, head="left"):
    """A standing sprite turned on its side: head to the left or right."""
    return spr.rotate(90 if head == "left" else -90, expand=True)


def dead(spr):
    """Grey and still."""
    return tint(spr, (110, 104, 120), 0.2)


def hurt(spr):
    return tint(spr, (70, 50, 70), 0.22)


def glitched_down(spr):
    """The MC pressed into the ground by Julius's glitch: a magenta and cyan fringe on every row."""
    return fringe(spr)


def cast(sc=None):
    """All the sprites once."""
    return dict(mc=mc_sprite(), ju=julius_sprite(), nk=mk.nikola_sprite(), dv=mk.davor_sprite(), op=opto_sprite())


# ---------- placing things on the map ----------

def lay_at(sc, spr, pos, depth=None, shadow=True, rx=None):
    """A sprite with its bottom row on pos[1] and centred on pos[0]."""
    x, y = pos
    rx = rx or spr.width // 2 + 1

    def draw(im):
        if shadow:
            over(im, lambda d: d.ellipse((x - rx, y - 2, x + rx, y + 2), fill=(20, 8, 16, 90)))
        im.alpha_composite(spr, (x - spr.width // 2, y - spr.height + 1))
    sc.add(depth if depth is not None else y, draw)


def stand(sc, spr, pos, lift=0, rx=7, a=95, depth=None):
    sc.add(depth if depth is not None else pos[1], lambda im: put(im, spr, pos[0], pos[1] + 1, lift=lift, rx=rx, a=a))


def pin_ring(sc, pos, w=15):
    """The glitch that holds the MC down: a broken cyan and magenta ring on the ground round them."""
    x, y = pos

    def draw(im):
        d = ImageDraw.Draw(im)
        for i in range(0, 360, 20):
            if i % 60 == 40:
                continue
            a = math.radians(i)
            px, py = x + math.cos(a) * w, y - 3 + math.sin(a) * 4
            d.line((px, py, px + 2, py), fill=CYAN if i % 40 else MAGENTA)
    sc.add(y - 6, draw)


def quiver(sc, pos, arrows=2):
    """Davor's quiver lying by him, with Banishing arrows in it (heads up)."""
    x, y = pos

    def draw(im):
        d = ImageDraw.Draw(im)
        for k in range(arrows):
            ax = x + 1 + k * 2
            d.line((ax, y - 8, ax, y - 3), fill=SHAFT)
            d.point((ax, y - 9), fill=HEAD)
            d.point((ax, y - 10), fill=HEAD_RIM)
        d.rectangle((x - 1, y - 5, x + 5, y), fill=(120, 76, 44, 255), outline=INKA)
        d.line((x, y - 4, x + 4, y - 4), fill=(160, 110, 66, 255))
    sc.add(y, draw)


def bow(im, x, y, aim=1, nocked=True, ang=0.0):
    """A small bow held at (x, y), opening toward aim (1 right, -1 left), with a nocked arrow."""
    d = ImageDraw.Draw(im)
    ca, sa = math.cos(ang), math.sin(ang)

    def rot(u, v):          # u along the aim, v across it
        return (x + (u * ca - v * sa) * aim, y + u * sa * aim + v * ca)
    limb = [rot(1 + 2.4 * math.cos(t), 5.5 * math.sin(t)) for t in [i / 8 * math.pi - math.pi / 2 for i in range(9)]]
    d.line(limb, fill=INKA, width=2)
    d.line(limb, fill=BOW)
    d.line((rot(-2, -5.5), rot(-2, 5.5)), fill=STRING)
    if nocked:
        tip = rot(9, 0)
        tail = rot(-2, 0)
        arrow_shape(im, tip, math.atan2(tip[1] - tail[1], tip[0] - tail[0]), length=11, glow=True)


# ---------- the Banishing arrow ----------

def arrow_shape(im, tip, ang, length=11, glow=True, trail=0, broken=False):
    """The Banishing arrow with its point at `tip`, pointing along `ang` (radians).
    Pale shaft, a dark void head with a violet rim, two pale violet fletching feathers, a faint violet
    glow, and if `trail` > 0 a fading line of violet dots behind it."""
    ux, uy = math.cos(ang), math.sin(ang)
    nx, ny = -uy, ux
    tx, ty = tip
    bx, by = tx - ux * length, ty - uy * length
    if glow:
        over(im, lambda d: (d.line((bx, by, tx, ty), fill=GLOW + (45,), width=3),
                            d.ellipse((tx - 3, ty - 3, tx + 3, ty + 3), fill=GLOW + (45,))))
    if trail:
        def tr(d):
            for i in range(1, trail + 1):
                px, py = bx - ux * i * 2.2, by - uy * i * 2.2
                d.point((round(px), round(py)), fill=GLOW + (max(30, 200 - i * 200 // trail),))
        over(im, tr)
    d = ImageDraw.Draw(im)
    if not broken:
        d.line((bx, by, tx - ux * 3, ty - uy * 3), fill=SHAFT)
    head = [(tx, ty), (tx - ux * 3.5 + nx * 1.8, ty - uy * 3.5 + ny * 1.8), (tx - ux * 3.5 - nx * 1.8, ty - uy * 3.5 - ny * 1.8)]
    d.polygon(head, fill=HEAD, outline=HEAD_RIM)
    d.point((round(tx - ux * 2), round(ty - uy * 2)), fill=HEAD)
    for s in (1, -1):
        d.line((bx + ux * 2, by + uy * 2, bx - ux * 0.5 + nx * 1.6 * s, by - uy * 0.5 + ny * 1.6 * s), fill=FLETCH)


def arrow_path(im, pts, a=150, col=GLOW):
    """A faint violet line showing the way the arrow went."""
    def draw(d):
        for i in range(len(pts) - 1):
            k = (i + 1) / len(pts)
            d.line((pts[i], pts[i + 1]), fill=col + (round(a * k),))
    over(im, draw)


def curve(p0, p1, p2, n=24):
    """Points on a quadratic curve from p0 through the pull of p1 to p2."""
    out = []
    for i in range(n + 1):
        t = i / n
        out.append(((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0],
                    (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]))
    return out


def arrow_reference(scale=6):
    """The arrow alone, flying right, on the dark background, for the sheet's close-up box."""
    w, h = 30, 14
    im = Image.new("RGBA", (w, h), BG)
    arrow_shape(im, (24, 7), 0.0, length=13, trail=0)
    return im.resize((w * scale, h * scale), Image.NEAREST)


# ---------- Julius erased ----------

EW, EH, EFEET = 48, 52, 44       # erase canvas, Julius stands on (EW // 2, EFEET)


def erase_canvas(ju, k, hit, travel, seed=7, arrow=True):
    """Julius being erased, on an EW x EH canvas. `hit` is the struck pixel in sprite coords (16x24),
    `travel` the direction the arrow was flying (radians). `k` runs from 0 (just hit) to 1 (gone).
    Pixels near the hit turn to void (near-black violet) with a violet rim at the front; the void spreads
    with k; pixels it has passed break off as small dark squares that drift on along the arrow's way and
    upward, getting fainter. Ahead of the void his colours go grey-violet. White cracks run out of the
    hit at the start. When he is gone a dark violet scorch and the spent arrow are left on the ground."""
    rng = random.Random(seed)
    out = Image.new("RGBA", (EW, EH))
    ox, oy = EW // 2 - 8, EFEET - 24
    src = ju.load()
    lay = Image.new("RGBA", (EW, EH))
    lp = lay.load()
    parts = Image.new("RGBA", (EW, EH))
    pd = ImageDraw.Draw(parts)
    ux, uy = math.cos(travel), math.sin(travel)
    R = k * 27
    for y in range(24):
        for x in range(16):
            c = src[x, y]
            if c[3] < 100:
                continue
            dd = math.hypot(x - hit[0], (y - hit[1]) * 0.8) + 2.2 * hnoise(x, y, seed)
            X, Y = ox + x, oy + y
            if dd < R - 2.5:                      # gone: a piece breaks off and drifts
                if rng.random() < 0.45:
                    far = (R - dd) * 0.6
                    px = X + ux * far * 0.8 + rng.uniform(-1, 1) * far * 0.3
                    py = Y + uy * far * 0.4 - far * 0.6
                    a = max(0, 255 - int(far * 13))
                    if a > 40 and 0 <= px < EW - 1 and 0 <= py < EH - 1:
                        s = 1 if rng.random() < 0.35 else 0
                        pd.rectangle((px, py, px + s, py + s), fill=(VOID if rng.random() < 0.7 else HEAD_RIM)[:3] + (a,))
            elif dd < R:                          # the front of the void
                lp[X, Y] = HEAD_RIM if (x + y) % 2 else VOID_L
            elif dd < R + 3.5 and k > 0:          # just ahead of it: dark
                lp[X, Y] = VOID if hnoise(x, y, seed + 1) > -0.4 else VOID_L
            else:
                fade = max(0.0, 0.45 - (dd - R) * 0.05) if k > 0 else 0
                lp[X, Y] = tint(Image.new("RGBA", (1, 1), c), (120, 104, 150), fade).getpixel((0, 0)) if fade else c
    d = ImageDraw.Draw(lay)
    hx, hy = ox + hit[0], oy + hit[1]
    if k < 0.45:
        for a0 in (20, 110, 200, 290):          # white cracks out of the hit
            a = math.radians(a0 + seed * 7)
            x, y = hx, hy
            for _ in range(3):
                a += math.radians(rng.randint(-30, 30))
                nx_, ny_ = x + math.cos(a) * 2.2, y + math.sin(a) * 2.2
                if lp[round(nx_) % EW, round(ny_) % EH][3] > 100:
                    d.line((x, y, nx_, ny_), fill=WHITE)
                x, y = nx_, ny_
    # the ground where he stands
    gd = ImageDraw.Draw(out)
    if k >= 0.4:
        r = 4 + 4 * min(1, k)
        gd.ellipse((EW // 2 - r, EFEET - 2, EW // 2 + r, EFEET + 2), fill=VOID[:3] + (170,))
        gd.arc((EW // 2 - r, EFEET - 2, EW // 2 + r, EFEET + 2), 0, 180, fill=HEAD_RIM)
    else:
        gd.ellipse((EW // 2 - 7, EFEET - 2, EW // 2 + 7, EFEET + 2), fill=(20, 8, 16, 90))
    out.alpha_composite(lay)
    out.alpha_composite(parts)
    if arrow and k < 1:                         # the arrow stuck in him, half in
        arrow_shape(out, (hx + ux * 2, hy + uy * 2), travel, length=9, glow=True)
    if k >= 1:                                   # the spent arrow on the ground, pale
        sp = Image.new("RGBA", (EW, EH))
        arrow_shape(sp, (EW // 2 + 6, EFEET + 1), 0.15, length=11, glow=False)
        out.alpha_composite(sp)
    return out


def erase_at(sc, ju, pos, k, hit, travel, seed=7, depth=None):
    can = erase_canvas(ju, k, hit, travel, seed)
    x, y = pos[0] - EW // 2, pos[1] + 1 - EFEET
    sc.add(depth if depth is not None else pos[1], lambda im: im.alpha_composite(can, (x, y)))


def erase_strip(ju, hit, travel, seed=7, ks=(0.12, 0.5, 1.0), scale=3):
    """Three stages of the erasing side by side, cropped round Julius, on the market sand."""
    cw, ch = 36, 50
    tiles = []
    for k in ks:
        bg = Image.new("RGBA", (cw, ch), (226, 204, 152, 255))
        can = erase_canvas(ju, k, hit, travel, seed)
        bg.alpha_composite(can.crop(((EW - cw) // 2, 0, (EW + cw) // 2, ch)))
        tiles.append(bg.resize((cw * scale, ch * scale), Image.NEAREST))
    return tiles


# ---------- the sheet ----------

def note(d, x, y, s):
    """A white speech note with its tail pointing down at (x, y)."""
    w = int(d.textlength(s, font=FONT)) + 8
    bx, by = x - w // 2, y - 20
    d.rectangle((bx, by, bx + w, by + 13), fill=(250, 248, 240), outline=INK)
    d.polygon([(x - 3, by + 13), (x + 3, by + 13), (x, by + 18)], fill=(250, 248, 240), outline=INK)
    d.line((x - 2, by + 13, x + 2, by + 13), fill=(250, 248, 240))
    d.text((bx + 4, by + 1), s, font=FONT, fill=INK)


def build_sheet(out_path, heading, panels, erase_tiles, erase_caption, cap_lines=4):
    """panels: list of (title, frame, caption, notes); notes are (game x, game y, text) inside the frame.
    The sixth slot shows the erasing up close (three stages) and the arrow on its own."""
    W = 1500
    sheet = Image.new("RGBA", (W, 2000), BG)
    d = ImageDraw.Draw(sheet)
    y = 8
    for line in heading:
        d.text((14, y), line, font=FONT, fill=CREAM)
        y += 14
    cw = FW * S + 14
    xs = [14, 14 + cw, 14 + 2 * cw]
    cap_h = 12 * cap_lines
    row_h = 18 + FH * S + 6 + cap_h + 10
    y0 = y + 14

    def panel(i, title, fr, cap, notes):
        x, yy = xs[i % 3], y0 + (i // 3) * row_h
        label(d, x, yy, title)
        sheet.alpha_composite(fr.resize((FW * S, FH * S), Image.NEAREST), (x, yy + 18))
        d.rectangle((x - 1, yy + 17, x + FW * S, yy + 18 + FH * S), outline=INK)
        for gx, gy, s in notes:
            note(d, x + gx * S, yy + 18 + gy * S, s)
        text_block(d, x, yy + 18 + FH * S + 6, cap, FW * S)

    for i, (title, fr, cap, notes) in enumerate(panels):
        panel(i, title, fr, cap, notes)
    # close-up slot
    i = len(panels)
    x, yy = xs[i % 3], y0 + (i // 3) * row_h
    label(d, x, yy, "CLOSE-UP: ERASED, AND THE ARROW")
    tx = x
    for n, t in enumerate(erase_tiles):
        sheet.alpha_composite(t, (tx, yy + 18))
        d.rectangle((tx - 1, yy + 17, tx + t.width, yy + 18 + t.height), outline=INK)
        d.text((tx + 2, yy + 18 + t.height + 2), ("hit", "breaking up", "gone")[n], font=FONT, fill=CREAM)
        tx += t.width + 12
    ref = arrow_reference()
    ry = yy + 18 + erase_tiles[0].height + 18
    sheet.alpha_composite(ref, (x, ry))
    d.rectangle((x - 1, ry - 1, x + ref.width, ry + ref.height), outline=INK)
    text_block(d, x + ref.width + 10, ry + 2,
               "The Banishing arrow, the same in all four versions: pale white shaft, void-black head with a violet rim, "
               "pale violet feathers, a faint violet glow.", FW * S - ref.width - 10)
    text_block(d, x, ry + ref.height + 6, erase_caption, FW * S)
    bottom = y0 + ((len(panels)) // 3 + 1) * row_h
    sheet = sheet.crop((0, 0, W, bottom))
    out_path.parent.mkdir(parents=True, exist_ok=True)
    img = sheet.convert("RGB")
    img.save(out_path)
    print(out_path.relative_to(ROOT), img.size)
