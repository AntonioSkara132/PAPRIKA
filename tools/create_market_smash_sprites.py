#!/usr/bin/python3
"""Sprites for Nikola's market smash (see art/concepts/nikola_market_smash_concept.png).

Writes game-scale PNGs to assets/art/ambar/market_smash/ and a 4x check sheet to
/tmp/market_smash_check.png. Colours are taken from the market stall and mushroom house sprites,
and each sprite uses only a few of them so the heaps read as clean shapes.
"""
from pathlib import Path
import math
import random

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/ambar/market_smash"
CHECK = Path("/tmp/market_smash_check.png")

INK = (28, 23, 48, 255)
WOOD = (132, 92, 58, 255)
WOOD_L = (164, 120, 78, 255)
WOOD_D = (110, 70, 46, 255)
TEAL = (58, 164, 152, 255)
TEAL_L = (128, 234, 222, 255)
WHITE = (244, 242, 232, 255)
CAP = (224, 86, 60, 255)
CAP_L = (255, 141, 115, 255)
CAP_D = (174, 36, 10, 255)
CREAM = (238, 226, 196, 255)
CREAM_S = (208, 192, 158, 255)
CREAM_D = (170, 152, 122, 255)
SOIL = (132, 100, 70, 255)
SOIL_D = (98, 72, 50, 255)
SOIL_DD = (70, 50, 40, 255)
ROOM = (46, 30, 44, 255)
ROOM_L = (84, 56, 62, 255)
FRUIT = {"yellow": ((240, 208, 74, 255), (255, 240, 150, 255)),
         "pink": ((232, 128, 164, 255), (255, 190, 210, 255)),
         "orange": ((242, 160, 61, 255), (255, 210, 130, 255)),
         "red": ((224, 86, 60, 255), (255, 141, 115, 255))}


def canvas(w, h):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def poly(d, pts, fill, outline=INK):
    d.polygon([(round(x), round(y)) for x, y in pts], fill=fill, outline=outline)


def rot(pts, cx, cy, ang):
    a = math.radians(ang)
    c, s = math.cos(a), math.sin(a)
    return [(cx + (x - cx) * c - (y - cy) * s, cy + (x - cx) * s + (y - cy) * c) for x, y in pts]


def paste_rot(im, piece, cx, cy, ang):
    p = piece.rotate(ang, expand=True, resample=Image.NEAREST)
    im.alpha_composite(p, (round(cx - p.width / 2), round(cy - p.height / 2)))


# ---------- single pieces ----------

def plank_piece(length, thick=3, splinter=True, light=True):
    im, d = canvas(length + 3, thick + 2)
    y0, y1 = 1, thick
    pts = [(1, y0), (length, y0), (length + 1, y0 + 1) if splinter else (length, y0), (length, y1), (1, y1)]
    poly(d, pts, WOOD)
    if light:
        d.line((2, y0 + 1, length - 2, y0 + 1), fill=WOOD_L)
    return im


def cloth_piece(w, h, col=TEAL, hi=TEAL_L, rng=None):
    rng = rng or random.Random(3)
    im, d = canvas(w + 2, h + 2)
    top = [(1 + i * (w - 1) / 4.0, 1) for i in range(5)]
    bot = [(1 + i * (w - 1) / 4.0, h - (rng.randint(0, 2) if i % 2 else 0)) for i in range(4, -1, -1)]
    poly(d, top + bot, col)
    d.line((2, 2, w - 1, 2), fill=hi)
    d.point((w // 2, 3), fill=WHITE)
    if w > 8:
        d.point((3, 3), fill=WHITE)
    return im


def fruit_piece(name, r=2):
    base, hi = FRUIT[name]
    im, d = canvas(r + 2, r + 2)
    d.ellipse((0, 0, r + 1, r + 1), fill=base, outline=INK)
    d.point((1, 1), fill=hi)
    return im


def cap_shard(w, h, col=CAP, hi=CAP_L, dark=CAP_D, seed=1):
    """A curved piece of mushroom cap: red top, a light rim, a cream underside edge."""
    rng = random.Random(seed)
    im, d = canvas(w + 2, h + 2)
    pts = [(1, h * 0.7 + 1), (w * 0.2 + 1, 1), (w * 0.75 + 1, 1 + rng.random()), (w + 1, h * 0.6 + 1),
           (w * 0.6 + 1, h + 1), (w * 0.35 + 1, h * 0.8 + 1)]
    poly(d, pts, col)
    d.line((round(w * 0.25) + 1, 2, round(w * 0.7) + 1, 2), fill=hi)
    d.line((round(w * 0.4) + 1, h, round(w * 0.6) + 1, h), fill=dark)
    d.point((round(w * 0.5) + 1, 3), fill=CREAM)          # one spot of the cap
    return im


def wall_shard(w, h, seed=1, door=False):
    rng = random.Random(seed)
    im, d = canvas(w + 2, h + 2)
    pts = [(1, 1 + rng.random()), (w * 0.5 + 1, 1), (w + 1, 1 + rng.random() * 2), (w + 1, h * 0.7 + 1),
           (w * 0.6 + 1, h + 1), (1 + rng.random() * 2, h * 0.8 + 1)]
    poly(d, pts, WOOD_D if door else CREAM)
    if not door:
        d.line((2, h, w - 1, h), fill=CREAM_S)
        d.point((2, 2), fill=WHITE)
        d.line((w // 2 + 1, 3, w // 2 + 2, 4), fill=CREAM_D)    # a crack
    else:
        d.line((2, 2, w - 1, 2), fill=WOOD)
    return im


# ---------- larger sprites ----------

def stall_heap():
    w, h = 40, 18
    im, d = canvas(w, h)
    d.ellipse((3, 8, 37, 17), fill=(0, 0, 0, 55))                 # soft shadow
    # planks, laid flat and mostly horizontal
    for cx, cy, ln, ang in ((13, 12, 13, 6), (28, 13, 12, -8), (20, 10, 14, -3), (10, 15, 10, -10), (31, 9, 8, 25)):
        paste_rot(im, plank_piece(ln), cx, cy, ang)
    # two stubs of post lying down
    d.rectangle((6, 6, 12, 8), fill=WOOD_D, outline=INK)
    # torn awning over the middle
    paste_rot(im, cloth_piece(17, 7, rng=random.Random(5)), 20, 9, 4)
    paste_rot(im, cloth_piece(9, 5, rng=random.Random(8)), 31, 14, -15)
    for name, x, y in (("yellow", 5, 14), ("pink", 35, 6), ("orange", 24, 15), ("red", 2, 10)):
        f = fruit_piece(name, 3)
        im.alpha_composite(f, (x, y))
    return im


def heap_of_pieces(w, h, spec, seed):
    """spec: list of (kind, x, y, size, angle) drawn back to front on a soil patch."""
    rng = random.Random(seed)
    im, d = canvas(w, h)
    d.ellipse((1, h * 0.45, w - 2, h - 1), fill=SOIL_D)
    d.ellipse((4, h * 0.5, w - 5, h - 3), fill=SOIL_DD)
    for kind, x, y, sz, ang in spec:
        if kind == "cap":
            p = cap_shard(sz, max(4, int(sz * 0.6)), seed=rng.randint(0, 99))
        elif kind == "capb":
            p = cap_shard(sz, max(4, int(sz * 0.6)), seed=rng.randint(0, 99))
            p = p.copy()
        elif kind == "door":
            p = wall_shard(sz, sz - 1, seed=rng.randint(0, 99), door=True)
        else:
            p = wall_shard(sz, max(4, int(sz * 0.7)), seed=rng.randint(0, 99))
        paste_rot(im, p, x, y, ang)
    return im


def rubble_small():
    spec = [("wall", 11, 14, 9, 8), ("wall", 28, 14, 9, -10), ("wall", 20, 15, 8, 0),
            ("door", 8, 17, 6, 70), ("wall", 34, 17, 6, 20),
            ("cap", 15, 10, 11, -15), ("cap", 27, 10, 10, 25), ("cap", 21, 6, 8, 0), ("wall", 21, 11, 6, 5)]
    return heap_of_pieces(40, 22, spec, 11)


def rubble_big():
    spec = [("wall", 11, 19, 10, 8), ("wall", 46, 19, 10, -10), ("wall", 27, 21, 10, 0), ("wall", 36, 20, 8, 12),
            ("door", 5, 22, 7, 75), ("door", 52, 23, 6, -60), ("wall", 18, 16, 8, 15), ("wall", 40, 15, 8, -8),
            ("cap", 14, 13, 14, -18), ("cap", 41, 13, 13, 20), ("cap", 27, 10, 12, -5), ("cap", 22, 6, 9, 30),
            ("cap", 34, 6, 8, -25), ("wall", 29, 14, 6, 8)]
    return heap_of_pieces(58, 28, spec, 21)


def wall_hole(w, h, seed):
    """A ragged opening: dark room behind, floor line, and teeth of broken wall around the rim."""
    rng = random.Random(seed)
    im, d = canvas(w, h)
    cx, cy = (w - 1) / 2, (h - 1) / 2
    rx, ry = w / 2 - 1.5, h / 2 - 1.5
    n = 16
    outer, inner = [], []
    for k in range(n):
        a = k * 2 * math.pi / n + rng.uniform(-0.1, 0.1)
        # alternate long and short spokes so the edge is toothed
        r = rng.uniform(0.9, 1.05) if k % 2 == 0 else rng.uniform(0.62, 0.78)
        outer.append((cx + math.cos(a) * rx * r, cy + math.sin(a) * ry * r))
    # ragged outer rim in wall colours, then dark room inside
    big = [(cx + (x - cx) * 1.0, cy + (y - cy) * 1.0) for x, y in outer]
    poly(d, big, ROOM)
    # lit edges: cream on the upper/left side, shade on the lower/right side
    for i in range(n):
        x0, y0 = big[i]
        x1, y1 = big[(i + 1) % n]
        mx, my = (x0 + x1) / 2 - cx, (y0 + y1) / 2 - cy
        col = CREAM if (mx + my) < 0 else CREAM_D
        d.line((round(x0), round(y0), round(x1), round(y1)), fill=INK)
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).polygon([(round(x), round(y)) for x, y in big], fill=255)
    px = im.load()
    mp = mask.load()
    # inside: a lighter back wall patch and a floor strip so it reads as a room
    for y in range(h):
        for x in range(w):
            if mp[x, y] and px[x, y][3]:
                pass
    d2 = ImageDraw.Draw(im)
    d2.rectangle((round(cx - rx * 0.45), round(cy - ry * 0.25), round(cx + rx * 0.35), round(cy + ry * 0.35)), fill=ROOM_L)
    d2.line((round(cx - rx * 0.6), round(cy + ry * 0.45), round(cx + rx * 0.6), round(cy + ry * 0.45)), fill=INK)
    # re-clip to the hole shape
    clip = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    clip.paste(im, (0, 0), mask)
    im = clip
    d = ImageDraw.Draw(im)
    # jagged lit rim: a 1px cream line on boundary pixels facing up/left, shade facing down/right
    src = im.copy()
    sp = src.load()
    for y in range(h):
        for x in range(w):
            if sp[x, y][3]:
                up = y > 0 and not sp[x, y - 1][3]
                left = x > 0 and not sp[x - 1, y][3]
                if up or left:
                    d.point((x, y), fill=CREAM)
                elif (y + 1 < h and not sp[x, y + 1][3]) or (x + 1 < w and not sp[x + 1, y][3]):
                    d.point((x, y), fill=CREAM_D)
    # ink outline around everything
    src = im.copy()
    sp = src.load()
    for y in range(h):
        for x in range(w):
            if not sp[x, y][3]:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and sp[nx, ny][3] and sp[nx, ny][:3] != INK[:3]:
                        d.point((x, y), fill=INK)
                        break
    # cracks running out of two teeth
    for a_deg, ln in ((-40, 3), (150, 3), (95, 2)):
        a = math.radians(a_deg)
        x = cx + math.cos(a) * rx * 1.0
        y = cy + math.sin(a) * ry * 1.0
        for _ in range(ln):
            a += math.radians(rng.randint(-30, 30))
            x += math.cos(a)
            y += math.sin(a)
            if 0 <= round(x) < w and 0 <= round(y) < h and not im.getpixel((round(x), round(y)))[3]:
                d.point((round(x), round(y)), fill=CREAM_D)
    return im


def bare_ground():
    w, h = 58, 22
    rng = random.Random(7)
    im, d = canvas(w, h)
    cx, cy = (w - 1) / 2, (h - 1) / 2 + 1
    pts = []
    n = 22
    for k in range(n):
        a = k * 2 * math.pi / n
        r = rng.uniform(0.86, 1.0) if k % 2 else rng.uniform(0.95, 1.05)
        pts.append((cx + math.cos(a) * (w / 2 - 1) * r, cy + math.sin(a) * (h / 2 - 1) * r))
    poly(d, pts, SOIL, outline=SOIL_D)                       # torn lighter rim of earth
    inner = [(cx + (x - cx) * 0.84, cy + (y - cy) * 0.8) for x, y in pts]
    poly(d, inner, SOIL_D, outline=SOIL_D)
    core = [(cx + (x - cx) * 0.6, cy + (y - cy) * 0.55) for x, y in pts]
    poly(d, core, SOIL_DD, outline=SOIL_DD)
    # broken foundation edge: a row of cream-grey stones along the lower front, with gaps
    for i, x in enumerate(range(10, 50, 6)):
        if i in (2, 5):
            continue
        y = int(cy + (h / 2 - 5) * (1 - ((x - cx) / (w / 2)) ** 2) ** 0.5) - 1
        sw = 4 if i % 2 else 5
        d.rectangle((x, y, x + sw - 1, y + 2), fill=CREAM_D, outline=INK)
        d.line((x + 1, y + 1, x + sw - 2, y + 1), fill=CREAM_S)
    # a few loose stones and root stubs on the soil
    for x, y in ((18, 8), (36, 7), (28, 10)):
        d.point((x, y), fill=CREAM_D)
        d.point((x + 1, y), fill=SOIL)
    d.line((22, 6, 26, 7), fill=WOOD_D)
    d.line((38, 9, 42, 8), fill=WOOD_D)
    return im


def chunks():
    return {"chunk_cap_1": cap_shard(9, 6, seed=2),
            "chunk_cap_2": cap_shard(7, 5, seed=9),
            "chunk_wall_1": wall_shard(7, 5, seed=4)}


def build():
    sprites = {
        "stall_heap": stall_heap(),
        "plank_1": plank_piece(6),
        "plank_2": plank_piece(5, thick=2, splinter=False, light=False),
        "cloth_1": cloth_piece(7, 4),
        "fruit_1": fruit_piece("yellow", 3),
        "fruit_2": fruit_piece("pink", 3),
        "rubble_small": rubble_small(),
        "rubble_big": rubble_big(),
        "wall_hole_small": wall_hole(18, 16, 3),
        "wall_hole_big": wall_hole(26, 22, 5),
        "bare_ground": bare_ground(),
    }
    sprites.update(chunks())
    return sprites


def check_sheet(sprites):
    Z = 4
    sand = (214, 190, 150, 255)
    font = ImageFont.load_default()
    cols, pad, W = 3, 10, 760
    x = y = pad
    rowh = 0
    items = []
    for name, im in sprites.items():
        items.append((name, im))
    sheet = Image.new("RGBA", (W, 1400), sand)
    d = ImageDraw.Draw(sheet)
    for name, im in items:
        big = im.resize((im.width * Z, im.height * Z), Image.NEAREST)
        cw = max(big.width, 110)
        if x + cw + pad > W:
            x, y, rowh = pad, y + rowh + pad, 0
        d.text((x, y), f"{name} {im.width}x{im.height}", fill=INK, font=font)
        sheet.alpha_composite(big, (x, y + 14))
        x += cw + pad
        rowh = max(rowh, big.height + 14)
    return sheet.crop((0, 0, W, y + rowh + pad))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    sprites = build()
    for name, im in sprites.items():
        im.save(OUT / f"{name}.png")
        print(f"{name}.png {im.width}x{im.height}")
    check_sheet(sprites).convert("RGB").save(CHECK)


if __name__ == "__main__":
    main()
