#!/usr/bin/python3
"""Overlay sprites for Nikola smashing a cap on the cap walk (Ambar).

For each of the six caps, three PNGs at game scale (2x the local picture of capwalk_area(),
nearest neighbour), transparent elsewhere:
  cap{i}_cracks.png  cracks from the cap's centre (impact moment, the game fades it out)
  cap{i}_bite.png    option B: a jagged bite out of the lower-right rim, the market far below seen through it
  cap{i}_gone.png    option C: the cap and the half of each adjacent rope bridge replaced by what is below,
                     the broken stem stump, and the cut bridge ends hanging loose
and cap_smash.json with each sprite's offset (top-left, game pixels, relative to the cap's centre)
plus the bite's bounding rectangle and outline polygon.

Look follows art/concepts/nikola_cap_smash_concept.png. Deterministic. Run with /usr/bin/python3.
Writes assets/art/ambar/cap_smash/.
"""

from pathlib import Path
import json
import math
import random

from PIL import Image, ImageDraw, ImageChops, ImageFilter

import create_ambar_concept as amb
from create_nikola_air_concept import market

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/ambar/cap_smash"

SKY = (196, 224, 236, 255)
INK = amb.INK + (255,)
GRASS = amb.GRASS_S + (255,)
STEM = (170, 128, 92, 255)
RY = 22                       # half height of the drawn cap (outline included)
CANVAS = (450, 150)           # the area picture's size, with room below for hanging ropes
GRASS_PATCHES = ((40, 90), (200, 96), (330, 90), (420, 20))


def caps():
    """(centre x, centre y, half width, colour) of each cap in the local picture, as cap_level() draws them."""
    out = []
    for i, (cx, w, fl, col, over) in enumerate(amb.CAP_ROW):
        out.append((cx - 285, 52 + (6 if i % 2 else -4), (w + over) // 2, col))
    return out


CAPS = caps()
STAIRS = ((CAPS[0][0] - CAPS[0][2] - 16, 34, CAPS[0][0] - CAPS[0][2] + 2, 58),
          (CAPS[-1][0] + CAPS[-1][2] - 2, 40, CAPS[-1][0] + CAPS[-1][2] + 18, 64))


def shade(col, k):
    return amb.shade(col, k) + (255,)


def cap_ellipse(i, grow=0):
    """Mask of the cap exactly as cap_level() draws it (outline included)."""
    x, y, rw, _ = CAPS[i]
    m = Image.new("L", CANVAS, 0)
    ImageDraw.Draw(m).ellipse((x - rw - grow, y - RY - grow, x + rw + grow, y + RY + grow), fill=255)
    return m


def background():
    """Sky and the grass patches of the street far below, as cap_level() starts."""
    img = Image.new("RGBA", CANVAS, SKY)
    d = ImageDraw.Draw(img)
    for x, y in GRASS_PATCHES:
        d.ellipse((x - 30, y - 6, x + 30, y + 8), fill=GRASS)
    return img


def upscale(img, box):
    c = img.crop(box)
    return c.resize((c.width * 2, c.height * 2), Image.NEAREST)


def rel(box, i):
    """Offset of a local box's top-left, in game pixels from the cap centre."""
    x, y, _, _ = CAPS[i]
    return [2 * box[0] - 2 * x, 2 * box[1] - 2 * y]


def save(img, box, name):
    upscale(img, box).save(OUT / name)


# ---------- cracks ----------

def crack_lines(layer, i, rng, origin, n, reach, col, mask):
    d = ImageDraw.Draw(layer)
    ox, oy = origin

    def walk(x, y, a, length, depth):
        pts = [(x, y)]
        for _ in range(max(2, int(length // 3))):
            a += math.radians(rng.randint(-35, 35))
            x += math.cos(a) * 3
            y += math.sin(a) * 3 * 0.9
            pts.append((x, y))
            if depth < 1 and rng.random() < 0.2:
                walk(x, y, a + math.radians(rng.choice((-50, 50))), length * 0.45, depth + 1)
        d.line(pts, fill=col, width=1)

    for k in range(n):
        walk(ox, oy, math.radians(k * 360 / n + rng.randint(-14, 14)), reach + rng.randint(-3, 7), 0)
    layer.putalpha(ImageChops.multiply(layer.split()[3], mask))


def make_cracks(i):
    x, y, rw, col = CAPS[i]
    rng = random.Random(100 + i)
    inner = cap_ellipse(i, -1)
    lay = Image.new("RGBA", CANVAS)
    crack_lines(lay, i, rng, (x, y), 9, rw * 0.85, shade(col, -100), inner)
    core = Image.new("RGBA", CANVAS)
    crack_lines(core, i, rng, (x, y), 5, 8, (20, 8, 20, 255), inner)
    lay.alpha_composite(core)
    d = ImageDraw.Draw(lay)
    d.ellipse((x - 2, y - 1, x + 2, y + 1), fill=(20, 8, 20, 255))
    box = (x - rw, y - RY, x + rw + 1, y + RY + 1)
    save(lay, box, f"cap{i}_cracks.png")
    return rel(box, i)


# ---------- bite ----------

def bite_polygon(i):
    """Star-shaped jagged outline round a point just inside the lower-right rim, in local pixels."""
    x, y, rw, _ = CAPS[i]
    rng = random.Random(200 + i)
    th = math.radians(rng.uniform(32, 46))
    px = x + 0.78 * rw * math.cos(th)
    py = y + 0.78 * (RY - 1) * math.sin(th)
    base = 0.55 * rw
    n = 56
    pts = []
    r = base
    for k in range(n):
        a = 2 * math.pi * k / n
        if k % 4 == 0:
            r = base * rng.uniform(0.72, 1.22)                  # a new tooth every few steps
        r2 = r + rng.uniform(-0.8, 0.8)
        # keep the outer side beyond the rim; the raster is cut to the cap anyway
        pts.append((px + math.cos(a) * r2, py + math.sin(a) * r2 * 0.9))
    return pts


def make_bite(i):
    x, y, rw, col = CAPS[i]
    poly = bite_polygon(i)
    cap = cap_ellipse(i)
    pm = Image.new("L", CANVAS, 0)
    ImageDraw.Draw(pm).polygon(poly, fill=255)
    mask = ImageChops.multiply(pm, cap)
    bb = mask.getbbox()
    remaining = ImageChops.subtract(cap, mask)
    # the market far below, hazy and darker for the depth and the shade of the cap above
    hole = Image.new("RGBA", CANVAS, SKY)
    market(hole, bb[0] - 3, bb[1] - 2, bb[2] + 3, bb[3] + 3, 7 + i)
    hd = ImageDraw.Draw(hole)
    mx, my = (bb[0] + bb[2]) // 2, (bb[1] + bb[3]) // 2
    for k, sc in enumerate((amb.TEAL, amb.ORANGE)):          # two stalls seen through the hole
        sx, sy = mx - 7 + k * 6, my - 4 + k * 4
        hd.rectangle((sx, sy, sx + 6, sy + 3), fill=sc + (255,), outline=amb.INK)
        hd.line((sx + 1, sy + 4, sx + 5, sy + 4), fill=(120, 84, 56, 255))
    hole.alpha_composite(Image.new("RGBA", CANVAS, (196, 224, 236, 40)))
    hole.alpha_composite(Image.new("RGBA", CANVAS, (90, 70, 90, 55)))
    # near the open rim the view fades into the sky
    outer = ImageChops.subtract(mask, cap_ellipse(i, -3))
    hole.paste(Image.new("RGBA", CANVAS, SKY), (0, 0), outer.point(lambda v: 150 if v else 0))
    out = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    out.paste(hole, (0, 0), mask)
    # the broken thickness of the cap along the break edge, with the dark underside and outline
    near = ImageChops.multiply(mask, remaining.filter(ImageFilter.MaxFilter(5)))
    out.paste(Image.new("RGBA", CANVAS, shade(col, -60)), (0, 0), near)
    mid = ImageChops.multiply(mask, remaining.filter(ImageFilter.MaxFilter(3)))
    out.paste(Image.new("RGBA", CANVAS, shade(col, -110)), (0, 0), mid)
    under = ImageChops.multiply(mask, remaining.filter(ImageFilter.MaxFilter(7)))
    under = ImageChops.subtract(under, near)
    out.paste(Image.new("RGBA", CANVAS, (58, 32, 44, 255)), (0, 0), under)
    # the cap's thin outline on the new edge: drawn on the cap side of the break
    edge = ImageChops.multiply(ImageChops.subtract(mask.filter(ImageFilter.MaxFilter(3)), mask),
                               cap_ellipse(i, -1))
    out.paste(Image.new("RGBA", CANVAS, INK), (0, 0), edge)
    # a few cracks running from the break into the cap
    rng = random.Random(300 + i)
    rim = ImageChops.multiply(edge, cap_ellipse(i, -4))
    px = rim.load()
    pts = [(a, b) for b in range(rim.height) for a in range(rim.width) if px[a, b]]
    pts.sort(key=lambda p: math.atan2(p[1] - y, p[0] - x))
    lay = Image.new("RGBA", CANVAS)
    d = ImageDraw.Draw(lay)
    for k in range(4):
        sx, sy = pts[(2 * k + 1) * len(pts) // 8]
        a = math.atan2(y - sy, x - sx)
        pl = [(sx, sy)]
        for _ in range(rng.randint(2, 4)):
            a += math.radians(rng.randint(-40, 40))
            sx += math.cos(a) * 3
            sy += math.sin(a) * 3
            pl.append((sx, sy))
        d.line(pl, fill=shade(col, -100), width=1)
    lay.putalpha(ImageChops.multiply(lay.split()[3], ImageChops.subtract(cap_ellipse(i, -1), mask)))
    out.alpha_composite(lay)
    box = (max(bb[0] - 7, x - rw), max(bb[1] - 7, y - RY), min(bb[2] + 7, x + rw + 1), min(bb[3] + 7, y + RY + 1))
    save(out, box, f"cap{i}_bite.png")
    rect = [2 * bb[0] - 2 * x, 2 * bb[1] - 2 * y, 2 * (bb[2] - bb[0]), 2 * (bb[3] - bb[1])]
    gpoly = [[round(2 * px_ + 1 - 2 * x), round(2 * py_ + 1 - 2 * y)] for px_, py_ in poly]
    return rel(box, i), rect, gpoly


# ---------- gone ----------

def bridge_mid(a, b):
    """Local x of the middle of the rope bridge between caps a and b (a left of b)."""
    xa, _, ra, _ = CAPS[a]
    xb, _, rb, _ = CAPS[b]
    return (xa + ra + xb - rb) // 2


def rope_y(a, b, x, side):
    """y of the upper (side -1) or lower (+1) rope of the bridge a-b at local x."""
    xa, ya, ra, _ = CAPS[a]
    xb, yb, rb, _ = CAPS[b]
    x0, x1 = xa + ra - 4, xb - rb + 4
    t = (x - x0) / (x1 - x0)
    return ya + side * 8 + (yb - ya) * t


def hanging_end(img, a, b, x, direction):
    """The loose end of the bridge a-b cut at x: two sagging ropes and a plank or two, hanging down.
    direction is +1 when the removed cap lies to the right of the cut."""
    d = ImageDraw.Draw(img)
    ya_, yb_ = CAPS[a][1], CAPS[b][1]
    top, bot = min(ya_, yb_) - 2, max(ya_, yb_) + 2           # the planks' band
    strands = []
    for side, length, drift in ((-1, 17, 3), (1, 21, 8)):
        y0 = rope_y(a, b, x, side)
        pts = []
        for k in range(9):
            t = k / 8
            pts.append((x + direction * (drift * t + 3 * math.sin(math.pi * t)), y0 + length * t))
        strands.append(pts)
    # the cut end of the planks
    d.line((x, top, x, bot), fill=INK)
    # a plank hanging between the two ropes, tilted, and a second one dangling from the lower rope alone
    for t, loose in ((0.45, False), (0.85, True)):
        k = round(t * 8)
        p0, p1 = strands[0][k], strands[1][k]
        if loose:
            p1 = (p0[0] + direction * 2, p0[1] + 6)
            p0 = strands[1][k]
            p1 = (p0[0] + direction * 5, p0[1] + 5)
        d.line((p0, p1), fill=INK, width=4)
        d.line((p0, p1), fill=amb.WOOD_L + (255,), width=2)
        d.line((p0, p1), fill=amb.WOOD_D + (255,), width=1)
    for pts in strands:
        d.line(pts, fill=amb.ROPE + (255,), width=1)


def make_gone(i):
    x, y, rw, col = CAPS[i]
    mask = cap_ellipse(i)
    md = ImageDraw.Draw(mask)
    cuts = []
    if i > 0:
        m = bridge_mid(i - 1, i)
        yy = (CAPS[i - 1][1], y)
        md.rectangle((m, min(yy) - 10, x, max(yy) + 10), fill=255)
        cuts.append((i - 1, i, m, +1))
    if i < 5:
        m = bridge_mid(i, i + 1)
        yy = (y, CAPS[i + 1][1])
        md.rectangle((x, min(yy) - 10, m - 1, max(yy) + 10), fill=255)
        cuts.append((i, i + 1, m - 1, -1))
    for sx0, sy0, sx1, sy1 in STAIRS:                       # the stairs keep their place
        md.rectangle((sx0, sy0, sx1, sy1), fill=0)
    out = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    out.paste(background(), (0, 0), mask)
    d = ImageDraw.Draw(out)
    # the top of the broken stem
    rng = random.Random(400 + i)
    pts = []
    for k in range(16):
        a = k * 2 * math.pi / 16
        r = rng.choice((9, 10, 8, 11, 9))
        pts.append((x + math.cos(a) * r * 1.1, y + 4 + math.sin(a) * r * 0.85))
    d.polygon(pts, fill=STEM, outline=INK)
    d.ellipse((x - 7, y - 1, x + 7, y + 9), outline=(206, 168, 126, 255))
    d.ellipse((x - 3, y + 2, x + 3, y + 6), fill=(130, 92, 66, 255))
    for dx, dy in ((-10, 1), (9, -2), (4, 8), (-6, -5)):     # chips of cap on the break
        d.point((x + dx, y + 4 + dy), fill=col + (255,))
    for a, b, cx_, direction in cuts:
        # the cut end hangs on the side of the removed cap; the stiff half stays on the neighbour's side
        hanging_end(out, a, b, cx_, direction)
    bb = out.getbbox()
    save(out, bb, f"cap{i}_gone.png")
    return rel(bb, i)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    info = {}
    for i in range(6):
        cr = make_cracks(i)
        bo, rect, poly = make_bite(i)
        go = make_gone(i)
        info[str(i)] = {"cracks": cr, "bite": bo + rect, "bite_polygon": poly, "gone": go}
    (OUT / "cap_smash.json").write_text(json.dumps(info, indent=1))
    print("wrote", OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
