#!/usr/bin/python3
"""Concept sheet: Nikola breaks the market's stalls and the mushroom houses around it.

Nikola holds the only "Strength V" pass, strength enough to carry buildings, so in the market fight
he literally wrecks the place. The pictures are cut from the real town map: build_ambar_world.outside()
gives the ground and the sprites (stalls, barrels, crates, mushroom houses) around the market at map
point (524, 660). Every scene draws that map again with some sprites left out and replaced by
debris, so the ground, stalls and houses match the game. Each picture is shown at 3x with the
game-size picture under it:
  1. a stall smashed by his dive (the moment, and what is left),
  2. a stall thrown at Davor (the red warning line, and the shatter),
  3. a house wall broken (the cave-in, and the hole with rubble),
  4. a whole small house lifted over his head and dropped (the warning, and the rubble),
  5. the market before and after the fight.
The MC is art/concepts/source/player.png, Davor is assets/art/engineeria/davor_armored.png, Nikola is
assets/art/ambar/nikola.png (the same sprite create_sokoli_concept.nikola() draws).

Deterministic: only seeded random.Random. Run with /usr/bin/python3.
Writes art/concepts/nikola_market_smash_concept.png.
"""

from pathlib import Path
import math
import random
import sys

from PIL import Image, ImageDraw, ImageChops, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))

import create_ambar_concept as amb
import build_ambar_world as world_builder
from create_skamp_cast_concept import over, flash, squash, label, wrap, OUTLINE, WARN
from create_otpornik_ship_art import INK, CREAM, FONT
from create_nikola_air_concept import (BG, DUST, DUST_DARK, WIND, YELLOW, mc_sprite, put, shadow,
                                       dust_ring, warn_line)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/nikola_market_smash_concept.png"

S = 3
FW, FH = 160, 120                # one picture, game pixels
INKA = INK + (255,)
SAND_D = (176, 150, 112, 255)
DIRT = (132, 100, 70, 255)
DIRT_D = (98, 72, 50, 255)
HOLE_IN = (44, 26, 36, 255)

# the things in the market, as (x, bottom) of the sprite on the map
STALL_A = (521, 620)     # teal
STALL_B = (561, 620)     # purple
STALL_C = (425, 636)     # red
STALL_D = (501, 714)     # orange
STALL_E = (541, 714)     # yellow
HOUSE_BIG = (450, 598)   # the big red mushroom house beside the stalls
HOUSE_SMALL = (420, 600) # the small red mushroom house


# ---------- the map ----------

_W = None


def town_map():
    """The ground picture and the sprites as (bottom, image, x, kind), once."""
    global _W
    if _W is None:
        ground, items, _ = world_builder.outside()
        _W = (ground.convert("RGBA"), items)
    return _W


def sprite_at(x, bottom):
    for b, spr, sx, kind in town_map()[1]:
        if (sx, b) == (x, bottom) and kind in ("house", "stall"):
            return spr
    raise KeyError((x, bottom))


def sprite_at_any(x, bottom):
    for b, spr, sx, kind in town_map()[1]:
        if (sx, b) == (x, bottom):
            return spr
    raise KeyError((x, bottom))


def davor_sprite():
    return Image.open(ROOT / "assets/art/engineeria/davor_armored.png").convert("RGBA")


def nikola_sprite():
    return Image.open(ROOT / "assets/art/ambar/nikola.png").convert("RGBA")


class Scene:
    """The town map with some sprites hidden or replaced and extra things drawn in depth order."""

    def __init__(self, box):
        ground, self.items = town_map()
        self.img = ground.copy()
        self.box = box
        self.hidden = set()
        self.swapped = {}
        self.layers = []

    def hide(self, pos):
        self.hidden.add(pos)

    def swap(self, pos, spr):
        self.swapped[pos] = spr

    def add(self, bottom, fn):
        self.layers.append((bottom, fn))

    def render(self):
        x0, y0, x1, y1 = self.box
        order = []
        for bottom, spr, x, kind in self.items:
            if (x, bottom) in self.hidden:
                continue
            if x > x1 + 4 or x + spr.width < x0 - 4 or bottom - spr.height > y1 + 4 or bottom < y0 - 4:
                continue
            spr = self.swapped.get((x, bottom), spr)
            order.append((bottom, 0, lambda im, s=spr, x=x, b=bottom: im.alpha_composite(s, (x, b - s.height + 1))))
        order += [(b, 1, fn) for b, fn in self.layers]
        for _, _, fn in sorted(order, key=lambda o: (o[0], o[1])):
            fn(self.img)
        return self.img.crop(self.box)


# ---------- pieces of broken things ----------

def plank(img, cx, cy, length, ang, col=amb.WOOD, hi=amb.WOOD_L):
    a = math.radians(ang)
    ca, sa = math.cos(a), math.sin(a)

    def pt(u, v):
        return (cx + u * ca - v * sa, cy + u * sa + v * ca)
    h = length / 2
    poly = [pt(-h, -1.5), pt(h, -1.5), pt(h + 2, 0), pt(h, 1.5), pt(-h, 1.5)]
    d = ImageDraw.Draw(img)
    d.polygon(poly, fill=col + (255,), outline=INKA)
    d.line([pt(-h + 1, -0.5), pt(h - 1, -0.5)], fill=hi + (255,))


def cloth(img, cx, cy, w, ang, col, rng, torn=True):
    """A piece of awning cloth: stripe with white dots and a scalloped or torn lower edge."""
    h = 7
    piece = Image.new("RGBA", (w + 4, h + 4))
    d = ImageDraw.Draw(piece)
    top = [(2 + i * (w / 6.0), 2 + (rng.randint(-1, 1) if torn else 0)) for i in range(7)]
    bot = []
    for i in range(6, -1, -1):
        bot.append((2 + i * (w / 6.0), 2 + h - (rng.randint(0, 3) if torn else (i % 2) * 2)))
    d.polygon(top + bot, fill=col + (255,), outline=INKA)
    for i in range(1, w - 1, 4):
        d.point((2 + i, 4), fill=amb.WHITE + (255,))
    d.line((3, 3, w, 3), fill=amb.shade(col, 70) + (255,))
    piece = piece.rotate(ang, expand=True, resample=Image.NEAREST)
    img.alpha_composite(piece, (round(cx - piece.width / 2), round(cy - piece.height / 2)))


def fruit(img, x, y, col, trail=0, dx=1):
    d = ImageDraw.Draw(img)
    for k in range(trail, 0, -1):
        d.point((x - dx * (k * 3), y + 1), fill=SAND_D)
    d.ellipse((x - 2, y - 2, x + 1, y + 1), fill=col + (255,), outline=INKA)
    d.point((x - 1, y - 1), fill=amb.shade(col, 90) + (255,))


FRUIT = (amb.YELLOW, amb.PINK, amb.ORANGE, amb.RED, amb.TEAL)


def puffs(f, pts, a=150):
    over(f, lambda d: [d.ellipse((x - r, y - r, x + r, y + r), fill=DUST + (a,), outline=DUST_DARK + (a // 2,))
                       for x, y, r in pts])


def streak(f, x, y, h, a=150):
    over(f, lambda d: d.line((x, y - h, x, y), fill=WIND + (a,)))


def ground_shadow(f, x, y, rx, ry, a=90):
    over(f, lambda d: d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=(30, 20, 20, a)))


def cracks(f, ox, oy, n, rng, reach=16, col=DIRT_D):
    d = ImageDraw.Draw(f)
    for k in range(n):
        a = math.radians(k * 360 / n + rng.randint(-15, 15))
        x, y = ox, oy
        for _ in range(reach // 3):
            a += math.radians(rng.randint(-30, 30))
            nx, ny = x + math.cos(a) * 3, y + math.sin(a) * 3 * 0.55
            d.line((x, y, nx, ny), fill=col)
            x, y = nx, ny


def debris_burst(sc, cx, cy, col, rng, flying=True, scale=1.0):
    """Planks, awning cloth and fruit thrown out of a smashed stall at (cx, cy): the ground ones on the
    sand, the flying ones above with their small shadows."""
    spots = [(-19, 5, 12, 20), (17, 7, 11, -30), (-4, 11, 9, 75), (9, -2, 10, 50)]
    for dx, dy, ln, an in spots:
        x, y = cx + dx * scale, cy + dy * scale
        sc.add(y, lambda im, x=x, y=y, ln=ln, an=an: plank(im, x, y, ln, an))
    for i, (dx, dy) in enumerate(((-26, 12), (24, 15), (-10, 17), (13, 10), (30, 6), (-31, 5))):
        x, y = cx + dx * scale, cy + dy * scale
        sc.add(y, lambda im, x=x, y=y, i=i: fruit(im, round(x), round(y), FRUIT[i % 5], trail=2 if i < 4 else 0,
                                                  dx=1 if dx > 0 else -1))
    if not flying:
        return
    for dx, dy, ln, an in ((-24, -26, 12, -50), (22, -22, 11, 40), (-6, -34, 10, 100), (6, -18, 9, -20),
                           (30, -8, 9, 65), (-30, -10, 8, 20)):
        x, y = cx + dx * scale, cy + dy * scale
        sc.add(900, lambda im, x=x, y=y, ln=ln, an=an: (ground_shadow(im, x, cy + 12 + abs(dx) * 0.2, 4, 1, 80),
                                                          plank(im, x, y, ln, an)))
    for dx, dy, w, an in ((-22, -40, 14, -25), (20, -36, 13, 30), (0, -48, 16, 8)):
        x, y = cx + dx * scale, cy + dy * scale
        sc.add(901, lambda im, x=x, y=y, w=w, an=an: cloth(im, x, y, w, an, col, rng))


def warn_arrow(im, p0, p1):
    """A dashed yellow walking arrow."""
    d = ImageDraw.Draw(im)
    n = math.hypot(p1[0] - p0[0], p1[1] - p0[1])
    ux, uy = (p1[0] - p0[0]) / n, (p1[1] - p0[1]) / n
    t = 0
    while t < n - 5:
        d.line((p0[0] + ux * t, p0[1] + uy * t, p0[0] + ux * (t + 3), p0[1] + uy * (t + 3)), fill=YELLOW + (255,), width=1)
        t += 6
    d.polygon([p1, (p1[0] - ux * 5 - uy * 3, p1[1] - uy * 5 + ux * 3), (p1[0] - ux * 5 + uy * 3, p1[1] - uy * 5 - ux * 3)], fill=YELLOW + (255,))


def stall_pile(sc, cx, cy, col, rng, fruit_n=6):
    """What is left of a stall at ground point (cx, cy): planks heaped, the torn awning over them, fruit around."""
    sc.add(cy - 6, lambda im: ground_shadow(im, cx, cy + 1, 18, 4, 70))
    for dx, dy, ln, an in ((-12, 3, 13, 8), (8, 4, 12, -12), (-2, 1, 14, -35), (4, -1, 12, 25), (-8, -2, 10, 70),
                           (12, 0, 9, -70), (0, 5, 14, 3)):
        sc.add(cy + dy, lambda im, dx=dx, dy=dy, ln=ln, an=an: plank(im, cx + dx, cy + dy, ln, an))
    sc.add(cy + 6, lambda im: cloth(im, cx - 2, cy - 1, 18, -8, col, rng))
    sc.add(cy + 6, lambda im: cloth(im, cx + 12, cy + 5, 10, 22, col, rng))
    # two broken posts still standing at the back
    sc.add(cy - 3, lambda im: [ImageDraw.Draw(im).rectangle((cx + dx, cy - h, cx + dx + 1, cy), fill=amb.WOOD_D + (255,), outline=INKA)
                               for dx, h in ((-14, 7), (13, 4))])
    for i in range(fruit_n):
        x = cx + rng.randint(-24, 26)
        y = cy + rng.randint(6, 14)
        sc.add(y, lambda im, x=x, y=y, i=i: fruit(im, x, y, FRUIT[i % 5], trail=1 if i % 3 == 0 else 0, dx=1))


def torn_ground(sc, x, bottom, w=38):
    """The bare patch where a stall stood: dark earth and the four post holes."""
    cx = x + w // 2

    def draw(im):
        d = ImageDraw.Draw(im)
        d.ellipse((cx - 17, bottom - 8, cx + 17, bottom + 1), fill=SAND_D)
        for dx in (-14, 14):
            for dy in (-6, 0):
                d.point((cx + dx, bottom + dy), fill=DIRT_D)
    sc.add(bottom - 20, draw)


# ---------- houses ----------

def sprite_chunk(spr, rng, cx, cy, r):
    """A ragged piece of the house sprite round (cx, cy) with an ink outline, or None if that spot is empty."""
    angs = sorted(rng.uniform(0, 2 * math.pi) for _ in range(6))
    pts = [(cx + math.cos(a) * r * rng.uniform(0.6, 1.1), cy + math.sin(a) * r * rng.uniform(0.6, 1.1)) for a in angs]
    m = Image.new("L", spr.size, 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    m = ImageChops.multiply(m, spr.getchannel("A").point(lambda a: 255 if a > 100 else 0))
    bb = m.getbbox()
    if not bb:
        return None
    ring = ImageChops.subtract(m.filter(ImageFilter.MaxFilter(3)), m)
    out = Image.new("RGBA", spr.size)
    out.paste(Image.new("RGBA", spr.size, INKA), (0, 0), ring)
    out.paste(spr, (0, 0), m)
    return out.crop((max(bb[0] - 1, 0), max(bb[1] - 1, 0), min(bb[2] + 1, spr.width), min(bb[3] + 1, spr.height)))


def chunks_of(spr, rng, n, cap_share=0.5, size=(4, 8)):
    """n pieces of a house: cap pieces from the upper third, wall pieces from the lower part."""
    out = []
    cap_h = spr.height * 0.36
    for i in range(n * 6):
        if len(out) >= n:
            break
        if i % 2 == 0 and len(out) < n * cap_share:
            cx, cy = rng.uniform(spr.width * 0.15, spr.width * 0.85), rng.uniform(3, cap_h)
        else:
            cx, cy = rng.uniform(spr.width * 0.3, spr.width * 0.7), rng.uniform(cap_h + 6, spr.height - 3)
        c = sprite_chunk(spr, rng, cx, cy, rng.uniform(*size))
        if c is not None and c.width > 3 and c.height > 3:
            out.append(c)
    return out


def drop(sc, piece, x, y, ang=0, bottom=None, shade=1.0):
    if ang:
        piece = piece.rotate(ang, expand=True, resample=Image.NEAREST)
    x0, y0 = round(x - piece.width / 2), round(y - piece.height / 2)
    sc.add(bottom if bottom is not None else y + piece.height / 2, lambda im: im.alpha_composite(piece, (x0, y0)))


def rubble_pile(sc, spr, cx, cy, rng, n=11, rx=26, ry=8, flying=0, cap_share=0.5, size=(4, 8)):
    """A heap of the house's own pieces at ground point (cx, cy)."""
    sc.add(cy - 20, lambda im: (ground_shadow(im, cx, cy + 1, rx + 4, ry + 1, 100),
                                ImageDraw.Draw(im).ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=DIRT)))
    pieces = chunks_of(spr, rng, n, cap_share, size)
    for i, p in enumerate(pieces):
        a = rng.uniform(0, 2 * math.pi)
        rr = rng.uniform(0, 1) ** 0.6
        x, y = cx + math.cos(a) * rx * rr * 0.9, cy + math.sin(a) * ry * rr * 0.9 - rng.uniform(0, 5)
        drop(sc, p, x, y, rng.choice((0, 0, 90, -20, 25, 180)), bottom=y + 2)
    for i in range(flying):
        p = rng.choice(pieces)
        a = rng.uniform(0, 2 * math.pi)
        x, y = cx + math.cos(a) * (rx + 10), cy + math.sin(a) * (ry + 8) - rng.uniform(14, 30)
        sc.add(900, lambda im, x=x, y=y, p=p: (ground_shadow(im, x, cy + math.sin(a) * (ry + 8) + 4, 3, 1, 80),
                                               im.alpha_composite(p, (round(x - p.width / 2), round(y - p.height / 2)))))


def jagged(cx, cy, rx, ry, rng, n=11):
    pts = []
    for k in range(n):
        a = k * 2 * math.pi / n + rng.uniform(-0.15, 0.15)
        r = rng.uniform(0.7, 1.15)
        pts.append((cx + math.cos(a) * rx * r, cy + math.sin(a) * ry * r))
    return pts


def broken_wall(spr, hx, hy, rx, ry, rng, cracks_n=4):
    """The house sprite with a hole smashed in its wall at (hx, hy) in sprite pixels: dark room inside, a
    lit window and floor seen through it, a rim of pale chips and cracks running out of it."""
    out = spr.copy()
    d = ImageDraw.Draw(out)
    pts = jagged(hx, hy, rx, ry, rng)
    d.polygon(pts, fill=HOLE_IN, outline=INKA)
    d.polygon(jagged(hx, hy + 1, rx * 0.65, ry * 0.65, rng, 8), fill=(74, 46, 58, 255))
    d.line((hx - rx * 0.7, hy + ry * 0.75, hx + rx * 0.7, hy + ry * 0.75), fill=(30, 18, 26, 255))
    d.rectangle((hx - 2, hy - ry * 0.5, hx + 1, hy - ry * 0.5 + 2), fill=amb.GLASS_AMBER + (255,))
    for k in range(cracks_n):
        a = math.radians(k * 360 / cracks_n + rng.randint(-20, 20))
        x, y = hx + math.cos(a) * rx, hy + math.sin(a) * ry
        for _ in range(3):
            a += math.radians(rng.randint(-35, 35))
            nx, ny = x + math.cos(a) * 3, y + math.sin(a) * 3
            if out.getpixel((max(0, min(out.width - 1, round(nx))), max(0, min(out.height - 1, round(ny)))))[3]:
                d.line((x, y, nx, ny), fill=amb.STALK_D + (255,))
            x, y = nx, ny
    for x, y in pts[::2]:
        d.point((x, y - 1), fill=amb.STALK_S + (255,))
    # the wall stays inside the old outline
    a = spr.getchannel("A")
    out.putalpha(ImageChops.multiply(out.getchannel("A"), a.filter(ImageFilter.MaxFilter(3))))
    return out


def foundation(sc, x, bottom, w):
    """The bare patch of earth where a house stood."""
    cx = x + w // 2

    def draw(im):
        d = ImageDraw.Draw(im)
        d.ellipse((cx - w * 0.36, bottom - 8, cx + w * 0.36, bottom + 4), fill=DIRT, outline=DIRT_D)
        d.ellipse((cx - w * 0.26, bottom - 5, cx + w * 0.26, bottom + 2), fill=DIRT_D)
        for dx in (-9, -3, 6, 11):
            d.point((cx + dx, bottom - 1 + (dx % 3)), fill=amb.STONE + (255,))
    sc.add(bottom - 30, draw)


# ---------- figures ----------

def fig(sc, spr, x, feet, lift=0, bottom=None, rx=7, a=95):
    sc.add(bottom if bottom is not None else feet, lambda im: put(im, spr, x, feet, lift=lift, rx=rx, a=a))


def nik(sc, spr, x, feet, lift=0, a=95):
    fig(sc, spr, x, feet, lift, rx=9, a=a)


# ---------- the scenes ----------

def sc1_hit(nk, mc, dv):
    rng = random.Random(11)
    sc = Scene((460, 550, 460 + FW, 550 + FH))
    sc.hide(STALL_A)
    cx, cy = 540, 614
    sc.add(cy - 30, lambda im: (ImageDraw.Draw(im).ellipse((cx - 22, cy - 9, cx + 22, cy + 5), fill=SAND_D),
                                cracks(im, cx, cy - 2, 8, rng, 20)))
    sc.add(cy - 29, lambda im: dust_ring(im, cx, cy - 2, 27, 9))
    debris_burst(sc, cx, cy, amb.TEAL, rng)
    fig(sc, flash(squash(nk, 0.88), 0.2), cx, cy + 2, rx=8)
    sc.add(902, lambda im: over(im, lambda d: (d.line((cx - 34, cy - 22, cx - 28, cy - 16), fill=WIND + (255,), width=2),
                                               d.line((cx + 34, cy - 22, cx + 28, cy - 16), fill=WIND + (255,), width=2),
                                               d.line((cx, cy - 46, cx, cy - 52), fill=YELLOW + (255,), width=2))))
    sc.add(903, lambda im: puffs(im, [(cx - 20, cy - 4, 3), (cx + 20, cy - 3, 3), (cx - 6, cy + 5, 2), (cx + 12, cy + 6, 3)], 190))
    fig(sc, mc, 500, 648)
    fig(sc, dv, 590, 646)
    return sc.render()


def sc1_after(nk, mc, dv):
    rng = random.Random(12)
    sc = Scene((460, 550, 460 + FW, 550 + FH))
    sc.hide(STALL_A)
    cx, cy = 540, 614
    torn_ground(sc, 521, 620)
    stall_pile(sc, cx, cy + 1, amb.TEAL, rng, 7)
    sc.add(902, lambda im: puffs(im, [(cx - 10, cy - 8, 3), (cx + 12, cy - 10, 2), (cx, cy - 12, 3)], 60))
    nik(sc, nk, 596, 640, lift=14, a=110)
    fig(sc, mc, 506, 632)
    sc.add(900, lambda im: warn_arrow(im, (514, 622), (572, 624)))
    fig(sc, dv, 590, 650)
    return sc.render()


def sc2_throw(nk, mc, dv):
    rng = random.Random(21)
    sc = Scene((455, 585, 455 + FW, 585 + FH))
    sc.hide(STALL_B)
    torn_ground(sc, 561, 620)
    nx, nf = 585, 646
    stall = sprite_at(*STALL_B).rotate(14, expand=True, resample=Image.NEAREST)
    sx, sy = 577, 593                         # centre of the stall held up over his shoulder
    sc.add(630, lambda im: ground_shadow(im, sx + 2, 626, 17, 4, 100))
    nik(sc, nk, nx, nf, lift=6)
    sc.add(700, lambda im: im.alpha_composite(stall, (round(sx - stall.width / 2), round(sy - stall.height / 2))))
    # the red throw path on the ground, from his feet to Davor
    sc.add(660, lambda im: (warn_line(im, (nx - 10, nf + 1), (498, 672), width=4, dash=4),
                            over(im, lambda d: (d.ellipse((476, 664, 510, 682), fill=WARN + (50,)),
                                                d.ellipse((476, 664, 510, 682), outline=WARN + (255,), width=2),
                                                d.ellipse((484, 668, 502, 678), outline=WARN + (150,))))))
    sc.add(905, lambda im: over(im, lambda d: [d.line((x0, y0, x0 + 6, y0 + 2), fill=WIND + (200,)) for x0, y0 in ((590, 579), (594, 585), (598, 573))]))
    fig(sc, dv, 493, 676)
    fig(sc, mc, 538, 694)
    return sc.render()


def sc2_shatter(nk, mc, dv):
    rng = random.Random(22)
    sc = Scene((455, 585, 455 + FW, 585 + FH))
    sc.hide(STALL_B)
    torn_ground(sc, 561, 620)
    cx, cy = 490, 672
    sc.add(cy - 30, lambda im: (ImageDraw.Draw(im).ellipse((cx - 21, cy - 7, cx + 21, cy + 6), fill=SAND_D),
                                cracks(im, cx, cy, 7, rng, 18)))
    sc.add(cy - 29, lambda im: dust_ring(im, cx, cy, 26, 8))
    debris_burst(sc, cx, cy, amb.PURPLE, rng)
    sc.add(903, lambda im: puffs(im, [(cx - 14, cy - 6, 3), (cx + 14, cy - 5, 3), (cx, cy - 12, 4), (cx - 4, cy + 4, 2)], 170))
    nik(sc, nk, 585, 646, lift=6)
    fig(sc, dv, 458, 692)                      # Davor rolled aside when the line showed the path
    sc.add(692, lambda im: over(im, lambda d: [d.line((476 - k * 4, 690 + k, 468 - k * 4, 690 + k), fill=WIND + (150,)) for k in range(3)]))
    fig(sc, mc, 540, 696)
    return sc.render()


def house_hole_sprite(spr, rng, scale):
    return broken_wall(spr, 46, 35, 7 * scale, 6 * scale, rng)


def sc3_cave_in(nk, mc, dv):
    rng = random.Random(31)
    sc = Scene((440, 545, 440 + FW, 545 + FH))
    spr = sprite_at(*HOUSE_BIG)
    sc.swap(HOUSE_BIG, broken_wall(spr, 50, 34, 7, 7, random.Random(5), 6))
    hx, hy = 450 + 50, 598 - 43 + 1 + 34
    # chunks of the wall thrown out towards the market
    pieces = chunks_of(spr, rng, 9, cap_share=0.1)
    for i, p in enumerate(pieces):
        dx = rng.uniform(-26, 28)
        h = rng.uniform(10, 26)
        gy = hy + 14 + rng.uniform(0, 12)
        sc.add(900, lambda im, p=p, dx=dx, h=h, gy=gy: (ground_shadow(im, hx + dx, gy, 3, 1, 90),
                                                        im.alpha_composite(p.rotate(rng.choice((0, 25, -30, 90)), expand=True, resample=Image.NEAREST),
                                                                           (round(hx + dx - p.width / 2), round(gy - h - p.height / 2)))))
    sc.add(902, lambda im: puffs(im, [(hx - 17, hy + 6, 4), (hx + 20, hy + 2, 4), (hx - 4, hy - 13, 3), (hx - 14, hy + 14, 4),
                                       (hx + 29, hy + 10, 3), (hx - 25, hy + 12, 3)], 150))
    sc.add(603, lambda im: dust_ring(im, hx + 2, hy + 20, 30, 8, 130))
    nik_flash = flash(squash(nk, 0.92), 0.15)
    fig(sc, nik_flash, hx + 16, hy + 26, rx=8)
    sc.add(903, lambda im: over(im, lambda d: (d.line((hx - 34, hy - 8, hx - 27, hy - 4), fill=WIND + (255,), width=2),
                                               d.line((hx + 34, hy - 8, hx + 27, hy - 4), fill=WIND + (255,), width=2))))
    fig(sc, mc, 466, 654)
    fig(sc, dv, 562, 650)
    return sc.render()


def sc3_after(nk, mc, dv):
    rng = random.Random(32)
    sc = Scene((440, 545, 440 + FW, 545 + FH))
    spr = sprite_at(*HOUSE_BIG)
    sc.swap(HOUSE_BIG, broken_wall(spr, 50, 34, 9, 8, random.Random(5), 7))
    hx, hy = 450 + 50, 598 - 43 + 1 + 34
    # the heap of fallen wall under the hole, spilling onto the street
    rubble_pile(sc, spr.crop((20, 24, 60, 43)), hx + 2, 612, rng, n=8, rx=22, ry=6, cap_share=0, size=(5, 8))
    sc.add(904, lambda im: puffs(im, [(hx - 12, hy + 12, 3), (hx + 14, hy + 10, 2), (hx + 20, hy + 16, 3)], 70))
    nik(sc, nk, 566, 640, lift=12, a=110)
    fig(sc, mc, 530, 654)
    fig(sc, dv, 470, 650)
    return sc.render()


def sc4_lift(nk, mc, dv):
    sc = Scene((410, 520, 410 + FW, 520 + FH))
    spr = sprite_at(*HOUSE_SMALL)
    sc.hide(HOUSE_SMALL)
    foundation(sc, 420, 600, 49)
    sc.add(990, lambda im: None)
    zx, zy = 508, 626
    # the landing area: a big red ellipse the size of the house plus a margin
    sc.add(500, lambda im: over(im, lambda d: (d.ellipse((zx - 38, zy - 17, zx + 38, zy + 17), fill=WARN + (60,)),
                                                d.ellipse((zx - 38, zy - 17, zx + 38, zy + 17), outline=WARN + (255,), width=2),
                                                d.ellipse((zx - 28, zy - 12, zx + 28, zy + 12), outline=WARN + (170,)),
                                                d.ellipse((zx - 16, zy - 6, zx + 16, zy + 6), outline=WARN + (110,)))))
    nx, nf = 452, 611
    hx, hb = nx - 24, 568                       # the house's left edge and bottom row, over his head
    sc.add(600, lambda im: (ground_shadow(im, nx + 3, nf + 8, 24, 6, 120), ground_shadow(im, nx + 3, nf + 8, 14, 3, 60)))
    nik(sc, nk, nx, nf, lift=4)

    def arms(im):
        d = ImageDraw.Draw(im)
        for sx_ in (-1, 1):
            x0 = nx + sx_ * 6
            d.line((x0, nf - 28, x0 + sx_ * 2, hb + 2), fill=(222, 168, 128, 255), width=2)
            d.rectangle((x0 + sx_ * 2 - 2, hb - 1, x0 + sx_ * 2 + 1, hb + 3), fill=(206, 212, 220, 255), outline=INKA)
    sc.add(700, lambda im: im.alpha_composite(spr, (hx, hb - spr.height + 1)))
    sc.add(701, arms)
    # dirt and bits falling off the house's underside
    sc.add(702, lambda im: [ImageDraw.Draw(im).rectangle((x, y, x + 1, y + 1), fill=DIRT, outline=DIRT_D)
                            for x, y in ((nx - 16, hb + 8), (nx + 17, hb + 11), (nx + 8, hb + 18))])
    sc.add(703, lambda im: over(im, lambda d: [d.line((hx + 4 + 8 * k, hb - spr.height - 3, hx + 4 + 8 * k, hb - spr.height - 8), fill=WIND + (150,))
                                                for k in range(1, 5)]))
    # where the house will fall, drawn with arrowhead
    sc.add(704, lambda im: warn_line(im, (nx + 24, 575), (zx - 12, zy - 8), width=3, dash=3))
    fig(sc, mc, 494, 636)
    fig(sc, dv, 528, 640)
    return sc.render()


def sc4_smash(nk, mc, dv):
    rng = random.Random(41)
    sc = Scene((410, 520, 410 + FW, 520 + FH))
    spr = sprite_at(*HOUSE_SMALL)
    sc.hide(HOUSE_SMALL)
    foundation(sc, 420, 600, 49)
    zx, zy = 508, 626
    sc.add(zy - 30, lambda im: (ImageDraw.Draw(im).ellipse((zx - 32, zy - 12, zx + 32, zy + 12), fill=SAND_D),
                                cracks(im, zx, zy, 10, rng, 26)))
    sc.add(zy - 29, lambda im: dust_ring(im, zx, zy + 1, 38, 12, 170))
    rubble_pile(sc, spr, zx, zy, rng, n=11, rx=24, ry=8, flying=5, size=(6, 10))
    sc.add(905, lambda im: puffs(im, [(zx - 22, zy - 6, 5), (zx + 22, zy - 6, 5), (zx, zy - 14, 6), (zx - 10, zy + 5, 4), (zx + 12, zy + 6, 4),
                                       (zx - 28, zy + 2, 3), (zx + 30, zy + 1, 3)], 150))
    nik(sc, nk, 452, 611, lift=10, a=110)
    fig(sc, mc, 462, 646)
    fig(sc, dv, 560, 640)
    return sc.render()


# ---------- the whole market, before and after ----------

OV = (400, 525, 690, 735)


def overview(after):
    sc = Scene(OV)
    nk, mc, dv = nikola_sprite(), mc_sprite(), davor_sprite()
    if not after:
        return sc.render()
    rng = random.Random(55)
    # three stalls are gone: one a heap, one thrown away (bare ground), one a heap with its fruit
    for pos, col in ((STALL_A, amb.TEAL), (STALL_C, amb.RED)):
        sc.hide(pos)
        torn_ground(sc, pos[0], pos[1])
        stall_pile(sc, pos[0] + 19, pos[1] - 4, col, rng, 7)
    sc.hide(STALL_B)
    torn_ground(sc, *STALL_B)
    sc.add(700, lambda im: (cracks(im, 485, 672, 7, rng, 18), dust_ring(im, 490, 672, 24, 7, 120)))
    debris_burst(sc, 490, 672, amb.PURPLE, rng, flying=False)
    # the big red house has a hole in its wall and rubble in front of it
    big = sprite_at(*HOUSE_BIG)
    sc.swap(HOUSE_BIG, broken_wall(big, 50, 34, 9, 8, random.Random(5), 7))
    rubble_pile(sc, big.crop((20, 24, 60, 43)), 504, 612, rng, n=8, rx=22, ry=6, cap_share=0, size=(5, 8))
    # the small red house was lifted and dropped on the market: bare foundation and a big heap
    small = sprite_at(*HOUSE_SMALL)
    sc.hide(HOUSE_SMALL)
    foundation(sc, 420, 600, 49)
    sc.add(620, lambda im: (ImageDraw.Draw(im).ellipse((546, 628, 604, 652), fill=SAND_D), cracks(im, 575, 640, 9, rng, 24)))
    rubble_pile(sc, small, 575, 642, rng, n=11, rx=24, ry=8, flying=0, size=(6, 10))
    # a crate and a barrel knocked over
    barrel = sprite_at_any(600, 672)
    sc.hide((600, 672))
    sc.hide((420, 682))
    sc.add(676, lambda im: (im.alpha_composite(barrel.rotate(90, expand=True), (606, 667)),
                            [fruit(im, 612 + 5 * k, 679 + k % 2, FRUIT[k % 5]) for k in range(3)]))
    sc.add(686, lambda im: [plank(im, 424 + dx, 683 + dy, 12, an) for dx, dy, an in ((0, 0, 20), (8, 3, -35), (14, -2, 80))])
    sc.add(900, lambda im: puffs(im, [(570, 624, 3), (584, 626, 2), (500, 600, 2)], 60))
    return sc.render()


# ---------- the sheet ----------

def text_block(d, x, y, s, width, gap=12):
    for ln in wrap(d, s, width):
        d.text((x, y), ln, font=FONT, fill=CREAM)
        y += gap
    return y


def cell(sheet, d, x, y, title, fr, caption, scale=S, width=None):
    width = width or fr.width * scale
    label(d, x, y, title)
    y += 18
    sheet.alpha_composite(fr.resize((fr.width * scale, fr.height * scale), Image.NEAREST), (x, y))
    d.rectangle((x - 1, y - 1, x + fr.width * scale, y + fr.height * scale), outline=INK)
    ty = text_block(d, x, y + fr.height * scale + 6, caption, width)
    return ty


def game_size(sheet, d, x, y, fr):
    sheet.alpha_composite(fr, (x, y))
    d.rectangle((x - 1, y - 1, x + fr.width, y + fr.height), outline=INK)
    d.text((x + fr.width + 8, y), "game size", font=FONT, fill=CREAM)
    return y + fr.height


def build():
    nk, mc, dv = nikola_sprite(), mc_sprite(), davor_sprite()
    W = 1500
    sheet = Image.new("RGBA", (W, 2400), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 8), "NIKOLA WRECKS THE MARKET - he holds the only \"Strength V\" pass, strength enough to carry buildings, "
                    "so the fight breaks stalls and houses for real.", font=FONT, fill=CREAM)
    d.text((14, 22), "All pictures are cut from the real town map of Pajser, around the market. Each is shown at 3x "
                     "with the game-size picture under it.", font=FONT, fill=CREAM)

    cw = FW * S + 10
    xs = [14, 14 + cw, 14 + 2 * cw]

    cells = [
        ("1a. STALL SMASHED", sc1_hit(nk, mc, dv),
         "Nikola's dive lands on a market stall. It bursts into planks, the awning cloth flies up and the fruit rolls out over the sand."),
        ("1b. WHAT IS LEFT", sc1_after(nk, mc, dv),
         "A heap of planks and torn awning, with a few broken posts and fruit on the ground. It lies flat, so it can be walked through."),
        ("2a. STALL THROWN", sc2_throw(nk, mc, dv),
         "Nikola rips a stall up and throws it at Davor. A red line on the ground shows where it will fly, so Davor can get out of the way."),
        ("2b. IT SHATTERS", sc2_shatter(nk, mc, dv),
         "The stall hits the ground where the line ended and breaks into planks, cloth and fruit. Davor rolled aside. The torn spot where it stood stays bare."),
        ("3a. WALL BREAKS", sc3_cave_in(nk, mc, dv),
         "Nikola dives through the wall of a mushroom house. The wall caves in and chunks of it fly out into the street, with a cloud of dust."),
        ("3b. HOLE AND RUBBLE", sc3_after(nk, mc, dv),
         "A big hole is left in the wall with the dark room behind it, and a heap of rubble under it. The rubble heap blocks the way."),
        ("4a. HOUSE LIFTED", sc4_lift(nk, mc, dv),
         "Strength V: Nikola lifts a whole small house over his head. Its shadow falls on him, the old spot is bare earth, and a big red area on the market shows where it will land."),
        ("4b. HOUSE SMASHED", sc4_smash(nk, mc, dv),
         "It comes down on the red area. The house breaks into cap and wall pieces, a heap of rubble that blocks the way, and cracks run out across the sand."),
    ]
    y = 52
    row_bottom = y
    for i, (title, fr, cap) in enumerate(cells):
        col = i % 3
        if col == 0 and i:
            y = row_bottom + 10
        x = xs[col]
        ty = cell(sheet, d, x, y, title, fr, cap)
        row_bottom = max(row_bottom if col else 0, game_size(sheet, d, x, ty + 8, fr) + 14)

    # a short rules box next to the last row
    bx, by = xs[2], y
    label(d, bx, by, "WHAT BREAKS, AND WHAT STAYS")
    by += 22
    for line in ("Stall: breaks in one hit. Its heap of planks can be walked through.",
                 "Barrels and crates: break into planks and spill; no heap is left.",
                 "House wall: gets a hole and a rubble heap. The hole is only looks, "
                 "the house keeps its door and stays closed inside.",
                 "Lifted house: Nikola moves slowly while he carries it. The red area shows where it lands, so the player can run out of it. "
                 "The house is gone for the rest of the fight and leaves a rubble heap.",
                 "Rubble heaps block the way, so a wrecked market gets narrower and harder to cross."):
        by = text_block(d, bx, by, "- " + line, FW * S - 4) + 4

    # 5. the market before and after
    y = row_bottom + 12
    label(d, 14, y, "5. THE MARKET, BEFORE AND AFTER THE FIGHT")
    y += 22
    ow, oh = OV[2] - OV[0], OV[3] - OV[1]
    pic = 2
    for k, (name, after) in enumerate((("BEFORE", False), ("AFTER", True))):
        x = 14 + k * (ow * pic + 20)
        fr = overview(after)
        d.text((x, y), name, font=FONT, fill=YELLOW)
        sheet.alpha_composite(fr.resize((ow * pic, oh * pic), Image.NEAREST), (x, y + 14))
        d.rectangle((x - 1, y + 13, x + ow * pic, y + 14 + oh * pic), outline=INK)
    tx = 14 + 2 * (ow * pic + 20)
    text_block(d, tx, y + 14,
               "Before: five stalls, crates and barrels, and the red mushroom houses around the sand. "
               "After: three stalls are gone, one is a heap, one was thrown, a house wall has a hole, and a small "
               "house is a rubble heap. The market is still open, but narrower.", W - tx - 14)
    bottom = y + 14 + oh * pic + 14
    return sheet.crop((0, 0, W, bottom))


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img = build().convert("RGB")
    img.save(OUT)
    print(OUT.relative_to(ROOT), img.size)


if __name__ == "__main__":
    main()
