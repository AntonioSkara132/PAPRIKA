#!/usr/bin/python3
"""Concept sheet: Nikola smashes a mushroom cap on the cap walk.

Nikola holds the only "Strength V" pass, strength enough to carry buildings, so a hard dive can break
a cap. The sheet shows, from straight above and at 3x with the game-size picture under each:
  0. the warning before the dive (bigger red ring, trembling cap),
  1. the impact (dust ring, cracks),
  2. the cap breaking (pieces, falling chunks and their shadows on the market),
  A/B/C. three alternative aftermaths to choose from: crater, edge broken, cap gone.

The cap walk is cut from cap_level() in create_ambar_concept.py (the purple cap, second in the row,
with its two rope bridges). Helpers come from create_nikola_air_concept.py.

Deterministic: only seeded random.Random. Run with /usr/bin/python3.
Writes art/concepts/nikola_cap_smash_concept.png.
"""

from pathlib import Path
import math
import random

from PIL import Image, ImageDraw, ImageChops, ImageFilter

import create_ambar_concept as amb
from create_skamp_cast_concept import over, flash, squash, label, OUTLINE, WARN
from create_sokoli_concept import nikola, fade
from create_otpornik_ship_art import INK, CREAM, FONT
from create_nikola_air_concept import (BG, DUST, DUST_DARK, WIND, YELLOW, market, mc_sprite, put, shadow,
                                       text, dust_ring)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/nikola_cap_smash_concept.png"

CAPCOL = amb.PURPLE
SKY = (196, 224, 236, 255)
DARKINK = INK + (255,)
HOLE = (58, 32, 44, 255)
S = 3
BOX_W = (30, 8, 180, 104)   # one cap with a rope bridge on each side
BOX_N = (53, 8, 167, 104)   # narrower, for the warning panel
RW, RY = 23, 22             # the cap's half width and half height in game pixels
CAP_X, CAP_Y = 110, 58      # the cap's centre inside cap_level()
MARKET_Y = 84


def dark(k=-100):
    return amb.shade(CAPCOL, k) + (255,)


def geometry(box):
    return CAP_X - box[0], CAP_Y - box[1]


def base_scene(box):
    img, _ = amb.cap_level(None, figures=False)
    f = img.crop(box).convert("RGBA")
    market(f, 0, MARKET_Y, f.width, f.height - 1, 7)
    return f


def cap_mask(size, cx, cy, grow=0):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).ellipse((cx - RW - grow, cy - RY - grow, cx + RW + grow, cy + RY + grow), fill=255)
    return m


def erase_cap(f, cx, cy):
    f.paste(Image.new("RGBA", f.size, SKY), (0, 0), cap_mask(f.size, cx, cy, 1))


def erase_bridges(f, cx, cy):
    """Wipe both rope bridges, leaving the caps at their ends untouched."""
    m = Image.new("L", f.size, 0)
    d = ImageDraw.Draw(m)
    d.rectangle((0, cy - 22, f.width, cy + 20), fill=255)
    for ox, oy in ((-60, -10), (0, 0), (55, -10), (-115, -10), (110, -10)):
        pass
    # the neighbouring caps, at their positions in cap_level(), are kept
    for i, (x, w, fl, col, over_) in enumerate(amb.CAP_ROW[:3]):
        nx = x - 285 - BOX_OFF[0]
        ny = 52 + (6 if i % 2 else -4) - BOX_OFF[1]
        rw = (w + over_) // 2
        d.ellipse((nx - rw - 1, ny - 23, nx + rw + 1, ny + 23), fill=0)
    d.rectangle((0, 0, f.width, cy - 23), fill=0)
    f.paste(Image.new("RGBA", f.size, SKY), (0, 0), m)


BOX_OFF = BOX_W


def outlined(layer, mask):
    """The layer cut to the mask with a one pixel dark outline round it."""
    out = Image.new("RGBA", layer.size)
    ring = ImageChops.subtract(mask.filter(ImageFilter.MaxFilter(3)), mask)
    out.paste(Image.new("RGBA", layer.size, DARKINK), (0, 0), ring)
    out.paste(layer, (0, 0), mask)
    return out


def crack_lines(f, cx, cy, ox, oy, n, rng, reach=26, col=None):
    """Jagged cracks running out from (ox, oy), drawn only on the cap."""
    col = col or dark(-100)
    lay = Image.new("RGBA", f.size)
    d = ImageDraw.Draw(lay)
    mask = cap_mask(f.size, cx, cy, -1)

    def walk(x, y, a, length, depth):
        pts = [(x, y)]
        for _ in range(int(length // 3)):
            a += math.radians(rng.randint(-35, 35))
            x += math.cos(a) * 3
            y += math.sin(a) * 3 * 0.95
            pts.append((x, y))
            if depth < 1 and rng.random() < 0.18:
                walk(x, y, a + math.radians(rng.choice((-50, 50))), length * 0.4, depth + 1)
        d.line(pts, fill=col, width=1)

    for k in range(n):
        walk(ox, oy, math.radians(k * 360 / n + rng.randint(-14, 14)), reach + rng.randint(-4, 8), 0)
    lay.putalpha(ImageChops.multiply(lay.split()[3], mask))
    f.alpha_composite(lay)


def boundary(cx, cy, a, rin, rng):
    """A jagged line from radius rin out past the cap rim along angle a."""
    pts = []
    for r in range(rin, 40, 5):
        j = rng.randint(-2, 2)
        pts.append((cx + math.cos(a) * r - math.sin(a) * j, cy + math.sin(a) * r + math.cos(a) * j))
    return pts


def chunk(f, x, y, size, rng, rot=0):
    """A small falling piece of cap with an outline."""
    s = size
    pts = [(x + rng.uniform(-s, s) * 0.5 + dx * s, y + rng.uniform(-s, s) * 0.5 + dy * s)
           for dx, dy in ((-1, -0.6), (0.3, -1), (1, -0.2), (0.6, 0.9), (-0.7, 0.8))]
    over(f, lambda d: d.polygon(pts, fill=CAPCOL + (255,), outline=DARKINK))
    over(f, lambda d: d.point((x, y), fill=amb.shade(CAPCOL, 80) + (255,)))


def falling(f, items, rng):
    """items: (x, y, size, height). A chunk at (x, y), its streak above it and its shadow on the market."""
    for x, y, size, h in items:
        sh = 70 + min(80, h)
        over(f, lambda d, x=x, h=h, sh=sh: d.ellipse((x - 2 - h // 14, MARKET_Y + 6 - 1, x + 2 + h // 14, MARKET_Y + 6 + 1),
                                                     fill=(30, 14, 28, sh)))
        over(f, lambda d, x=x, y=y, size=size: [d.line((x + k, y - size - 6 - k * 2, x + k, y - size - 1), fill=WIND + (110,))
                                                  for k in (-1, 1)])
        chunk(f, x, y, size, rng)


def cap_pieces(f, cx, cy, spread, rng, bottom_drop=7):
    """Cut the cap into wedge pieces, push each away from the middle, and draw them over a dark gap.
    Returns nothing; the pieces are painted on f (the old cap must still be on f when called)."""
    src = f.copy()
    mask = cap_mask(f.size, cx, cy)
    erase_cap(f, cx, cy)
    over(f, lambda d: d.ellipse((cx - RW + 2, cy - RY + 2, cx + RW - 2, cy + RY - 2), fill=HOLE))
    over(f, lambda d: d.ellipse((cx - 8, cy - 5, cx + 8, cy + 5), fill=(20, 10, 18, 255)))
    n = 7
    base_a = rng.uniform(0, 2 * math.pi)
    angs = sorted((base_a + k * 2 * math.pi / n + rng.uniform(-0.25, 0.25)) for k in range(n))
    rin = 5
    lines = [boundary(cx, cy, a, rin, rng) for a in angs]
    order = []
    for i in range(n):
        a0, a1 = angs[i], angs[(i + 1) % n] + (2 * math.pi if i == n - 1 else 0)
        mid = (a0 + a1) / 2
        poly = list(lines[i]) + [(cx + math.cos(mid) * 44, cy + math.sin(mid) * 44)] + list(reversed(lines[(i + 1) % n]))
        poly += [(cx + math.cos(a0 * 0.5 + a1 * 0.5) * rin, cy + math.sin(a0 * 0.5 + a1 * 0.5) * rin)]
        pm = Image.new("L", f.size, 0)
        ImageDraw.Draw(pm).polygon(poly, fill=255)
        pm = ImageChops.multiply(pm, mask)
        order.append((math.sin(mid), mid, pm))
    for _, mid, pm in sorted(order, key=lambda o: o[0]):          # upper pieces first, lower ones overlap them
        down = max(0.0, math.sin(mid))
        dist = spread + 2 * down
        dx, dy = math.cos(mid) * dist, math.sin(mid) * dist * 0.9 + down * bottom_drop
        piece = outlined(src, pm)
        box = piece.getbbox()
        if not box:
            continue
        crop = piece.crop(box)
        ang = rng.choice((-9, -5, 5, 9)) * (0.4 + down)
        if ang:
            crop = crop.rotate(ang, expand=True, resample=Image.NEAREST)
        if down > 0.4:                                           # falling pieces are in shade
            crop = shade_img(crop, 0.82)
        px = round(box[0] + dx - (crop.width - (box[2] - box[0])) / 2)
        py = round(box[1] + dy - (crop.height - (box[3] - box[1])) / 2)
        shadow_img = Image.new("RGBA", crop.size, (0, 0, 0, 0))
        f.alpha_composite(crop, (px, py))


def shade_img(img, k):
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (round(r * k), round(g * k), round(b * k), a)
    return out


def puffs(f, pts, a=150):
    over(f, lambda d: [d.ellipse((x - r, y - r, x + r, y + r), fill=DUST + (a,), outline=DUST_DARK + (a // 2,))
                       for x, y, r in pts])


# ---------- the scenes ----------

def sc_warning(nk, mc, ring=True):
    cx, cy = geometry(BOX_N)
    f = base_scene(BOX_N)
    put(f, mc, cx - 4, cy + 10)
    if ring:
        over(f, lambda d: (d.ellipse((cx - 22, cy - 15, cx + 22, cy + 24), fill=WARN + (45,)),
                           d.ellipse((cx - 22, cy - 15, cx + 22, cy + 24), outline=WARN + (255,), width=2),
                           d.ellipse((cx - 14, cy - 8, cx + 14, cy + 18), outline=WARN + (150,))))
        # the cap shakes: lighter copies of its rim to each side, and shake lines
        over(f, lambda d: (d.arc((cx - RW - 2, cy - RY, cx + RW - 2, cy + RY), 120, 240, fill=WIND + (150,)),
                           d.arc((cx - RW + 2, cy - RY, cx + RW + 2, cy + RY), 300, 60, fill=WIND + (150,))))
        sh = (255, 244, 170, 255)
        over(f, lambda d: [d.line(seg, fill=sh) for seg in (
            ((cx - 29, cy - 15), (cx - 24, cy - 19)), ((cx - 31, cy - 10), (cx - 26, cy - 13)),
            ((cx + 29, cy - 15), (cx + 24, cy - 19)), ((cx + 31, cy - 10), (cx + 26, cy - 13)),
            ((cx - 29, cy + 17), (cx - 24, cy + 21)), ((cx - 31, cy + 12), (cx - 26, cy + 15)),
            ((cx + 29, cy + 17), (cx + 24, cy + 21)), ((cx + 31, cy + 12), (cx + 26, cy + 15)))])
        over(f, lambda d: [d.point(p, fill=DUST + (230,)) for p in ((cx - 20, cy + 24), (cx + 18, cy + 25), (cx + 4, cy + 27),
                                                                    (cx - 8, cy + 26))])
    else:
        over(f, lambda d: (d.ellipse((cx - 14, cy + 2, cx + 6, cy + 18), outline=WARN + (255,)),
                           d.ellipse((cx - 10, cy + 6, cx + 2, cy + 14), outline=WARN + (150,))))
    dive = nk.rotate(180)
    f.alpha_composite(dive, (cx - 12, 0 if ring else 4))
    over(f, lambda d: [d.line((x, 0, x, y), fill=WIND + (190,)) for x, y in ((cx - 12, 14), (cx - 7, 6), (cx + 7, 8), (cx + 12, 16))])
    return f


def sc_impact(nk, mc):
    cx, cy = geometry(BOX_W)
    rng = random.Random(21)
    f = base_scene(BOX_W)
    crack_lines(f, cx, cy, cx, cy + 8, 9, rng, reach=28)
    over(f, lambda d: d.ellipse((cx - 9, cy + 4, cx + 9, cy + 12), fill=(30, 12, 30, 140)))   # the dent under his feet
    crack_lines(f, cx, cy, cx, cy + 8, 5, rng, reach=12, col=(20, 8, 20, 255))
    dust_ring(f, cx, cy + 6, 26, 9)
    put(f, flash(squash(nk, 0.88), 0.2), cx, cy + 12, rx=8)
    puffs(f, [(cx - 22, cy + 12, 2), (cx + 23, cy + 10, 2), (cx - 4, cy + 20, 2), (cx + 12, cy + 19, 1)], 200)
    over(f, lambda d: (d.line((cx - 30, cy - 14, cx - 24, cy - 9), fill=WIND + (255,), width=2),
                       d.line((cx + 30, cy - 14, cx + 24, cy - 9), fill=WIND + (255,), width=2),
                       d.line((cx, cy - 34, cx, cy - 40), fill=YELLOW + (255,), width=2)))
    put(f, mc, cx - 52, cy + 12)
    return f


def sc_breaking(nk, mc):
    cx, cy = geometry(BOX_W)
    rng = random.Random(33)
    f = base_scene(BOX_W)
    cap_pieces(f, cx, cy, 6, rng, bottom_drop=10)
    falling(f, [(cx - 27, cy + 28, 3, 14), (cx - 12, cy + 33, 2, 8), (cx + 21, cy + 31, 3, 12), (cx + 30, cy + 22, 2, 14),
                (cx + 3, cy + 36, 2, 6), (cx - 32, cy + 15, 2, 20)], rng)
    puffs(f, [(cx - 18, cy + 8, 4), (cx + 16, cy + 6, 4), (cx, cy + 4, 5), (cx - 8, cy - 8, 3), (cx + 10, cy - 10, 3)], 130)
    # Nikola has jumped clear and is rising over the broken cap
    put(f, nk, cx, cy + 2, lift=14, rx=9, a=70)
    over(f, lambda d: [d.line((cx + dx, cy + 8, cx + dx, cy + 16), fill=WIND + (150,)) for dx in (-6, 0, 6)])
    return f


def sc_crater(nk, mc):
    cx, cy = geometry(BOX_W)
    rng = random.Random(41)
    f = base_scene(BOX_W)
    mask = cap_mask(f.size, cx, cy, -1)
    crack_lines(f, cx, cy, cx, cy, 8, rng, reach=24)
    c = CAPCOL
    over(f, lambda d: (d.ellipse((cx - 14, cy - 9, cx + 14, cy + 9), fill=amb.shade(c, -30) + (255,), outline=dark(-110)),
                       d.ellipse((cx - 11, cy - 7, cx + 11, cy + 7), fill=amb.shade(c, -55) + (255,)),
                       d.arc((cx - 14, cy - 9, cx + 14, cy + 9), 20, 150, fill=amb.shade(c, 45) + (255,)),
                       d.arc((cx - 13, cy - 8, cx + 13, cy + 8), 20, 150, fill=amb.shade(c, 45) + (255,)),
                       d.ellipse((cx - 6, cy - 3, cx + 6, cy + 3), fill=amb.shade(c, -85) + (255,))))
    crack_lines(f, cx, cy, cx, cy, 6, rng, reach=9, col=dark(-120))
    chips = [(cx - 17, cy + 5), (cx + 16, cy - 6), (cx + 3, cy - 14), (cx - 9, cy + 13), (cx + 14, cy + 11), (cx - 19, cy - 6)]
    over(f, lambda d: [d.rectangle((x, y, x + 1, y + 1), fill=amb.shade(c, 60 if i % 2 else -70) + (255,)) for i, (x, y) in enumerate(chips)])
    puffs(f, [(cx - 14, cy + 15, 2), (cx + 18, cy + 13, 1), (cx, cy - 16, 2)], 90)
    put(f, mc, cx + 14, cy + 14)
    return f


def sc_edge(nk, mc):
    cx, cy = geometry(BOX_W)
    rng = random.Random(52)
    f = base_scene(BOX_W)
    crack_lines(f, cx, cy, cx + 6, cy + 10, 6, rng, reach=16)
    px, py = cx + 10, cy + 16
    pts = []
    for k in range(14):
        a = k * 2 * math.pi / 14
        r = rng.choice((12, 15, 17, 13, 18, 11)) if k % 2 == 0 else rng.choice((9, 11, 13))
        pts.append((px + math.cos(a) * r, py + math.sin(a) * r))
    bite = Image.new("L", f.size, 0)
    ImageDraw.Draw(bite).polygon(pts, fill=255)
    cap = cap_mask(f.size, cx, cy)
    bite = ImageChops.multiply(bite, cap)
    inner = ImageChops.multiply(bite.filter(ImageFilter.MaxFilter(5)), cap)     # the cap's thickness at the break
    rim = ImageChops.subtract(inner, bite)
    f.paste(Image.new("RGBA", f.size, amb.shade(CAPCOL, -60) + (255,)), (0, 0), rim)
    # what is seen through the hole: the market far below, hazed
    hole = Image.new("RGBA", f.size, (204, 180, 140, 255))
    hd = ImageDraw.Draw(hole)
    for i, col in enumerate((amb.TEAL, amb.ORANGE)):
        hd.rectangle((px - 14 + i * 14, py - 1 - i * 5, px - 3 + i * 14, py + 6 - i * 5), fill=col + (255,), outline=INK)
    hole.alpha_composite(Image.new("RGBA", f.size, (196, 224, 236, 40)))
    f.paste(hole, (0, 0), bite)
    edge = ImageChops.subtract(bite.filter(ImageFilter.MaxFilter(3)), bite)
    edge = ImageChops.multiply(edge, cap.filter(ImageFilter.MaxFilter(3)))
    f.paste(Image.new("RGBA", f.size, DARKINK), (0, 0), edge)
    # the part below the bite is cut away from the outline too, so cover stray outline pixels outside the cap
    falling(f, [(px + 6, py + 20, 3, 12), (px - 4, py + 24, 2, 8)], rng)
    puffs(f, [(px - 6, py + 6, 3), (px + 8, py + 8, 2), (px + 1, py + 10, 2)], 110)
    put(f, mc, cx - 8, cy + 8)
    return f


def sc_gone(nk, mc):
    cx, cy = geometry(BOX_W)
    rng = random.Random(63)
    f = base_scene(BOX_W)
    erase_bridges(f, cx, cy)
    erase_cap(f, cx, cy)
    # the top of the broken stem
    pts = []
    for k in range(16):
        a = k * 2 * math.pi / 16
        r = rng.choice((9, 10, 8, 11, 9))
        pts.append((cx + math.cos(a) * r * 1.1, cy + 4 + math.sin(a) * r * 0.85))
    stem = (170, 128, 92, 255)
    over(f, lambda d: (d.polygon(pts, fill=stem, outline=DARKINK),
                       d.ellipse((cx - 7, cy - 1, cx + 7, cy + 9), outline=(206, 168, 126, 255)),
                       d.ellipse((cx - 3, cy + 2, cx + 3, cy + 6), fill=(130, 92, 66, 255)),
                       [d.point((cx + dx, cy + 4 + dy), fill=CAPCOL + (255,)) for dx, dy in ((-10, 1), (9, -2), (4, 8), (-6, -5))]))
    # the loose rope bridges hang from the caps on each side
    for ax, ay, dirx in ((44, cy - 10, 1), (cx + RW + 9, cy - 10, -1)):
        n = 11
        for k in range(n):
            t = k / (n - 1)
            x = ax + dirx * (3 + 6 * t) + dirx * 2 * math.sin(t * 3)
            y = ay + 3 + 34 * t
            hw = 8 * (1 - 0.35 * t)
            col = amb.shade(amb.WOOD_L, -int(50 * t)) + (255,)
            if k in (4, 8):
                continue                                       # a missing plank
            over(f, lambda d, x=x, y=y, hw=hw, col=col: (d.rectangle((x - hw, y, x + hw, y + 2), fill=col, outline=DARKINK)))
        for sd in (-1, 1):
            pts = []
            for k in range(n):
                t = k / (n - 1)
                pts.append((ax + dirx * (3 + 6 * t) + dirx * 2 * math.sin(t * 3) + sd * 8 * (1 - 0.35 * t), ay + 3 + 34 * t))
            over(f, lambda d, pts=pts: d.line(pts, fill=amb.ROPE + (255,), width=1))
    falling(f, [(cx - 12, cy + 30, 3, 14), (cx + 8, cy + 33, 3, 8), (cx + 20, cy + 26, 2, 14), (cx - 26, cy + 24, 2, 18),
                (cx + 2, cy + 20, 2, 20)], rng)
    puffs(f, [(cx - 12, cy + 8, 4), (cx + 12, cy + 4, 4), (cx, cy + 14, 3)], 110)
    return f


def sheet_scene(d, sheet, x, y, fr, scale, cap, width):
    """A scene at scale, its caption, and the game-size picture under it."""
    w, h = fr.size
    sheet.alpha_composite(fr.resize((w * scale, h * scale), Image.NEAREST), (x, y))
    d.rectangle((x - 1, y - 1, x + w * scale, y + h * scale), outline=INK)
    ty = text(d, x, y + h * scale + 6, cap, width, gap=12)
    return ty


def build():
    nk, mc = nikola(), mc_sprite()
    W = 1500
    sheet = Image.new("RGBA", (W, 1420), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 8), "NIKOLA SMASHES A CAP - he holds the only \"Strength V\" pass, strength enough to carry buildings. "
                    "A hard dive breaks the mushroom cap under him.", font=FONT, fill=CREAM)
    d.text((14, 22), "Seen from straight above on the cap walk. Each picture is shown at 3x with the game-size picture under it. "
                     "A, B and C are three different aftermaths to choose from.", font=FONT, fill=CREAM)

    wide = BOX_W[2] - BOX_W[0], BOX_W[3] - BOX_W[1]
    narrow = BOX_N[2] - BOX_N[0], BOX_N[3] - BOX_N[1]
    ww, wh = wide[0] * S, wide[1] * S
    nw = narrow[0] * S

    def game(x, y, fr):
        sheet.alpha_composite(fr, (x, y))
        d.rectangle((x - 1, y - 1, x + fr.width, y + fr.height), outline=INK)
        d.text((x + fr.width + 8, y), "game size", font=FONT, fill=CREAM)

    # row 1
    y = 46
    cols = [14, 14 + nw + 16, 14 + nw + 16 + ww + 16]
    items = [
        ("0. WARNING BEFORE THE DIVE", sc_warning(nk, mc), nw, "Before a cap-smashing dive the red ring is much bigger, as big as the whole cap. "
                                                            "The cap trembles and bits of dust fall off its rim."),
        ("1. IMPACT", sc_impact(nk, mc), ww, "Nikola lands hard. A ring of dust rushes out and cracks run across the cap "
                                              "from the spot where he hit."),
        ("2. BREAKING", sc_breaking(nk, mc), ww, "The cap splits into pieces. They slide apart and the ones at the edge fall toward "
                                                  "the market far below. Nikola jumps clear."),
    ]
    for x, (name, fr, wd, cap) in zip(cols, items):
        label(d, x, y, name)
        ty = sheet_scene(d, sheet, x, y + 18, fr, S, cap, wd)
        game(x, ty + 8, fr)
    row1_bottom = y + 18 + wide[1] * S + 6 + 12 * 3 + 8 + wide[1] + 6
    # a game-size picture of the normal dive ring beside the warning's game-size picture
    small = sc_warning(nk, mc, ring=False)
    sx, gy = 1310, 64
    d.text((sx, gy - 14), "for comparison, game size:", font=FONT, fill=CREAM)
    sheet.alpha_composite(small, (sx, gy))
    d.rectangle((sx - 1, gy - 1, sx + small.width, gy + small.height), outline=INK)
    text(d, sx, gy + small.height + 6, "A normal dive only has a small red ring.", 176)

    # row 2
    y = row1_bottom + 24
    label(d, 14, y, "3. AFTER THE SMASH - pick one of three")
    y += 22
    after = [
        ("A. CRATER", sc_crater(nk, mc), "The cap stays. The middle is pushed in to a dented bowl with cracks around it. "
                                          "It can still be walked on, and the bridges still work."),
        ("B. EDGE BROKEN", sc_edge(nk, mc), "A bite-shaped piece of the cap's edge is gone. The jagged hole shows the market far below. "
                                             "The rest of the cap and its bridges can still be walked on."),
        ("C. GONE", sc_gone(nk, mc), "The whole cap falls. Only the top of the broken stem is left. "
                                      "Both rope bridges hang loose from their caps, so the way across is cut."),
    ]
    cols2 = [14, 14 + ww + 16, 14 + 2 * (ww + 16)]
    bottom = y
    for x, (name, fr, cap) in zip(cols2, after):
        label(d, x, y, name)
        ty = sheet_scene(d, sheet, x, y + 18, fr, S, cap, ww)
        game(x, ty + 8, fr)
        bottom = max(bottom, ty + 8 + fr.height + 10)
    return sheet.crop((0, 0, W, bottom))


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img = build().convert("RGB")
    img.save(OUT)
    print(OUT.relative_to(ROOT), img.size)


if __name__ == "__main__":
    main()
