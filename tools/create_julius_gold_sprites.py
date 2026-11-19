#!/usr/bin/python3
"""Game sprites for Julius's gold trap (concept: art/concepts/julius_gold_concept.png).

The game draws the MC itself (16x24 player sprite), moves him down as he sinks, and builds the sequence from
these 1:1 sprites on a transparent background. The patch is split into a BACK layer (drawn behind the MC)
and a FRONT layer (drawn in front of him, covering his sunk body).

Patch sprites (phase_*, gold_*, gold_cracked_front) are all 56x40 px and share one anchor: the MC's feet
before sinking are at pixel (28, 20) of the image, so draw the image at feet - (28, 20). The ellipse on the
ground is 44x16 around that point. The front layer starts 4 px below the feet row in the middle, with a lip
rising to 1-2 px above it, covers the whole front half of the ellipse and a slab under it down to 16 px
below the feet row, and has a few crust spikes at the sides up to 10 px above it.
crater.png is 48x20, anchor (24, 10) (ellipse centre). stamp_ring.png is 30x12, anchor = centre.

Reuses the drawing code of create_julius_gold_concept.py. Deterministic. Run with /usr/bin/python3.
Writes assets/art/ambar/julius_gold/*.png and /tmp/julius_gold_check.png.
"""

from pathlib import Path
import math
import random
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))

import create_julius_gold_concept as gc
from create_julius_gold_concept import (GOLD, GOLD_L, GOLD_D, GOLD_DD, MAGENTA, CYAN, WHITE, VOID, VOID_L,
                                        INKA, fringe, row_shift, hnoise, patch, sprinkle)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/ambar/julius_gold"
CHECK = Path("/tmp/julius_gold_check.png")
MC_PNG = ROOT / "art/concepts/source/player.png"

SAND = [(226, 204, 152, 255), (216, 192, 140, 255), (236, 216, 168, 255)]
COBBLE = (190, 166, 122, 255)
COBBLE_D = (150, 126, 90, 255)

# patch canvas
W, H = 56, 40
FX, FY = 28, 20            # MC feet inside the patch sprites
RX, RY = 22, 8             # ground ellipse 44x16
CLIP = FY + 4              # row where a sunk MC goes into the ground


def set_dims(cw, ch, cx, cy, clip):
    gc.CW, gc.CH, gc.FEET = cw, ch, cy
    gc.PCX, gc.PCY, gc.PRX, gc.PRY = cx, cy, RX, RY
    gc.CLIP = clip


def ell_r(x, y, noise, seed, cx, cy):
    return math.hypot((x - cx) / RX, (y - cy) / RY) + noise * hnoise(x, y, seed)


def slab(lay, depth, noise, seed, kind, cx=FX, cy=FY):
    """Thickness under the ellipse: pixels below it that are inside the ellipse moved down by up to `depth`."""
    px = lay.load()
    for y in range(cy, cy + RY + depth + 3):
        for x in range(cx - RX - 2, cx + RX + 3):
            if not (0 <= x < lay.width and 0 <= y < lay.height):
                continue
            if ell_r(x, y, noise, seed, cx, cy) <= 1:
                continue
            t = 0
            for k in range(1, depth + 1):
                if ell_r(x, y - k, noise, seed, cx, cy) <= 1:
                    t = k
                    break
            if not t:
                continue
            last = ell_r(x, y + 1 - depth, noise, seed, cx, cy) > 1 and t >= depth - 0  # bottom edge
            bottom = not any(ell_r(x, y + 1 - k, noise, seed, cx, cy) <= 1 for k in range(1, depth + 1))
            if kind == "gold":
                if bottom:
                    c = INKA
                else:
                    c = GOLD_D if t <= 2 else GOLD_DD
                    if (x + t // 3) % 6 == 0:
                        c = GOLD_DD if t > 2 else INKA
                    elif t <= 2 and (x % 6) in (2, 3):
                        c = GOLD
                px[x, y] = c
            else:
                a = max(90, 200 - t * 22)
                c = VOID if (x + y) % 4 else VOID_L
                if bottom:
                    c = CYAN if x % 2 else MAGENTA
                    px[x, y] = c
                else:
                    px[x, y] = c[:3] + (a,)


def see_through(lay):
    """Make the dark void pixels half see-through."""
    px = lay.load()
    for y in range(lay.height):
        for x in range(lay.width):
            if px[x, y] in (VOID, VOID_L):
                px[x, y] = px[x, y][:3] + (205,)


def slide_rows(lay, rng, rows, amt, cx=FX):
    for y in rows:
        if rng.random() < 0.8:
            row_shift(lay, [y], rng, amt, cx - RX - 3, cx + RX + 4)


def make_phase():
    set_dims(W, H, FX, FY, CLIP)
    rng = random.Random(21)
    lay = Image.new("RGBA", (W, H))
    patch(lay, rng, 9, "phase", 0.06, 2)
    slab(lay, 5, 0.06, 2, "phase")
    see_through(lay)
    # loose glitch squares around the patch
    sprinkle(lay, random.Random(22), 6)
    lay = fringe(lay, every=2, rows=set(range(FY - RY - 2, FY + RY + 8)))
    back = lay.copy()
    front = Image.new("RGBA", (W, H))
    front.alpha_composite(lay.crop((0, CLIP, W, H)), (0, CLIP))
    d = ImageDraw.Draw(front)
    for x in range(FX - 8, FX + 9):      # lip where he goes into the ground
        d.point((x, CLIP), fill=CYAN if x % 2 else MAGENTA)
    return back, front


def make_gold():
    set_dims(W, H, FX, FY, CLIP)
    rng = random.Random(24)
    lay = Image.new("RGBA", (W, H))
    patch(lay, rng, 0.0, "phase", 0.08, 4)
    slab(lay, 8, 0.08, 4, "gold")
    slide_rows(lay, random.Random(25), range(FY - RY, FY + RY + 8, 2), (2, 3))
    sprinkle(lay, random.Random(26), 4)
    lay = fringe(lay, every=2, rows=set(range(FY - 6, FY + RY + 10)))
    back = lay.copy()
    # a dark seam where he goes in, so the gold reads as closing round him
    d = ImageDraw.Draw(back)
    for x in range(FX - 9, FX + 10):
        d.point((x, CLIP - 1), fill=GOLD_DD)
    front = Image.new("RGBA", (W, H))
    front.alpha_composite(lay.crop((0, CLIP, W, H)), (0, CLIP))
    d = ImageDraw.Draw(front)
    rng2 = random.Random(27)
    # crust: lip of gold over his chest, 1-3 px high, with a dark underside
    for x in range(FX - 10, FX + 11):
        k = abs(x - FX)
        h = (1 if rng2.random() < 0.6 else 0) + (1 if k > 6 else 0)
        for i in range(h + 1):
            y = CLIP - i
            d.point((x, y), fill=GOLD_L if i == h and x % 2 else (GOLD if i == h else GOLD_D))
        d.point((x, CLIP), fill=GOLD_D if k < 9 else GOLD)
    # chunky gold lumps at the sides, up to 10 px above the feet row
    for dx, wd, hgt in ((-19, 4, 6), (-15, 3, 10), (15, 3, 8), (18, 4, 5)):
        x = FX + dx
        for i in range(hgt):
            w = wd if i < hgt - 2 else wd - 1
            d.rectangle((x, FY - i, x + w - 1, FY - i), fill=GOLD if i % 3 else GOLD_D)
            d.point((x, FY - i), fill=GOLD_L)
        d.rectangle((x, FY + 1, x + wd - 1, CLIP), fill=GOLD)
        d.line((x + wd, FY - hgt + 3, x + wd, FY), fill=INKA)
        d.line((x, FY - hgt + 1, x + wd - 2, FY - hgt + 1), fill=INKA)
    # keep spikes in the front: they sit above rows 0..CLIP, so fill their feet from the surface
    return back, front


def make_cracked(front):
    out = front.copy()
    d = ImageDraw.Draw(out)
    rng = random.Random(61)
    for a0 in (205, 245, 285, 335, 20, 160, 100, 80):
        a = math.radians(a0)
        x, y = FX + rng.randint(-5, 5), CLIP + 1
        for _ in range(5):
            a += math.radians(rng.randint(-30, 30))
            nx, ny = x + math.cos(a) * 4.0, y + abs(math.sin(a)) * 2.6 + 0.3
            if not (0 <= nx < W and 0 <= ny < H - 2):
                break
            d.line((x, y, nx, ny), fill=GOLD_L)
            d.line((round(x), round(y) + 1, round(nx), round(ny) + 1), fill=INKA)
            x, y = nx, ny
    # glowing white cores
    for a0 in (205, 245, 285, 335, 20, 160, 100, 80):
        pass
    px = out.load()
    cores = []
    rng = random.Random(61)
    for a0 in (205, 245, 285, 335, 20, 160, 100, 80):
        a = math.radians(a0)
        x, y = FX + rng.randint(-5, 5), CLIP + 1
        for _ in range(5):
            a += math.radians(rng.randint(-30, 30))
            nx, ny = x + math.cos(a) * 4.0, y + abs(math.sin(a)) * 2.6 + 0.3
            if not (0 <= nx < W and 0 <= ny < H - 2):
                break
            cores.append((x, y, nx, ny))
            x, y = nx, ny
    for x, y, nx, ny in cores:
        d.line((x, y, nx, ny), fill=WHITE)
    # bright glow: soft white halo on neighbouring gold pixels
    for x, y, nx, ny in cores:
        for t in range(5):
            cx, cy = round(x + (nx - x) * t / 4), round(y + (ny - y) * t / 4)
            for ox, oy in ((-1, 0), (1, 0), (0, -1)):
                p = (cx + ox, cy + oy)
                if 0 <= p[0] < W and 0 <= p[1] < H and px[p][3] and px[p] not in (WHITE, INKA):
                    px[p] = (255, 250, 200, 255)
    # light leaking over the lip
    for x in range(FX - 4, FX + 5, 2):
        d.point((x, CLIP - 1), fill=WHITE)
    return out


def make_crater():
    cw, ch, cx, cy = 56, 32, 28, 16        # drawn big, cropped to 48x20 round the ellipse centre
    set_dims(cw, ch, cx, cy, cy + 2)
    rng = random.Random(55)
    lay = Image.new("RGBA", (cw, ch))
    patch(lay, rng, 0.52, "dirt", 0.22, 5)
    d = ImageDraw.Draw(lay)
    for a0 in (200, 250, 320, 20, 150, 340):
        a = math.radians(a0)
        x, y = cx, cy
        for _ in range(4):
            a += math.radians(rng.randint(-25, 25))
            nx, ny = x + math.cos(a) * 4.5, y + math.sin(a) * 2.2
            d.line((x, y, nx, ny), fill=INKA)
            x, y = nx, ny
    for dx, dy, w, h in ((-16, -1, 6, 4), (15, -2, 5, 4), (-10, 5, 6, 3), (12, 5, 6, 3), (-1, -5, 5, 3)):
        px_, py_ = cx + dx, cy + dy
        poly = [(px_ - w // 2, py_), (px_ - 1, py_ - h), (px_ + w // 2, py_ - 1), (px_ + w // 2 - 1, py_ + h // 2), (px_ - w // 2 + 1, py_ + h // 2)]
        d.polygon(poly, fill=GOLD, outline=INKA)
        d.line((px_ - 1, py_ - h + 1, px_ + 1, py_ - 2), fill=GOLD_L)
    sprinkle(lay, random.Random(56), 5)
    lay = fringe(lay, every=2, rows=set(range(cy - 8, cy + 9)))
    return lay.crop((cx - 24, cy - 10, cx + 24, cy + 10))


# ---------- small sprites ----------

def glitch_bit(i):
    rng = random.Random(100 + i)
    cw, ch = ((8, 5), (7, 6), (9, 5), (6, 5))[i - 1]
    core = Image.new("RGBA", (cw, ch))
    px = core.load()
    for y in range(ch):
        for x in range(cw):
            c = rng.choice(SAND)
            if (x + y * 2) % 4 == 0:
                c = COBBLE
            if y == ch - 1 or x == cw - 1:
                c = COBBLE_D if rng.random() < 0.7 else COBBLE
            px[x, y] = c
    # chip corners so it is not a rectangle
    for x, y in ((0, 0), (cw - 1, 0), (0, ch - 1) if i % 2 else (cw - 1, ch - 1)):
        px[x, y] = (0, 0, 0, 0)
    d = ImageDraw.Draw(core)
    hole = rng.randint(1, ch - 2)
    d.line((rng.randint(1, 2), hole, cw - 3, hole), fill=VOID)         # dark hole row
    if i in (2, 4):
        d.point((cw // 2, hole + 1), fill=VOID_L)
    row_shift(core, [y for y in range(ch) if y != hole and rng.random() < 0.5], rng, (1, 2))
    out = Image.new("RGBA", (cw + 4, ch + 2))
    out.alpha_composite(core, (2, 1))
    out = fringe(out)
    od = ImageDraw.Draw(out)
    col = CYAN if i % 2 else MAGENTA
    od.line((1, ch, 3, ch), fill=col)
    od.point((cw + 2, 1), fill=MAGENTA if i % 2 else CYAN)
    return out


def stamp_ring():
    im = Image.new("RGBA", (30, 12))
    d = ImageDraw.Draw(im)
    d.ellipse((0, 1, 29, 10), outline=CYAN)
    d.ellipse((3, 2, 26, 9), outline=MAGENTA)
    rng = random.Random(7)
    px = im.load()
    for x in range(30):               # glitch gaps and slid arcs
        for y in range(12):
            if px[x, y][3] and rng.random() < 0.12:
                px[x, y] = (0, 0, 0, 0)
    for x, y in ((1, 0), (28, 0), (0, 11), (29, 11)):
        pass
    for x0, y0, x1, y1 in ((1, 4, 3, 3), (28, 4, 26, 3), (14, 0, 15, 0), (8, 11, 10, 11)):
        d.line((x0, y0, x1, y1), fill=WHITE)
    row_shift(im, [3, 8], rng, (1, 2))
    return im


def shard(i):
    rng = random.Random(200 + i)
    s = {1: 5, 2: 6, 3: 8}[i]
    im = Image.new("RGBA", (s, s))
    d = ImageDraw.Draw(im)
    if i == 1:
        pts = [(0, 3), (2, 0), (4, 2), (3, 4), (1, 4)]
    elif i == 2:
        pts = [(0, 1), (4, 0), (5, 3), (3, 5), (1, 4)]
    else:
        pts = [(0, 4), (3, 0), (7, 2), (6, 6), (2, 7)]
    d.polygon(pts, fill=GOLD, outline=INKA)
    for k in range(1, s - 2):
        if im.getpixel((k, 1))[:3] == GOLD[:3]:
            d.point((k, 1), fill=GOLD_L)
    d.point((pts[0][0] + 1, pts[0][1] - (1 if pts[0][1] > 1 else 0)), fill=GOLD_L)
    d.point((s - 2, s - 2), fill=GOLD_D)
    return im


# ---------- check image ----------

def sand_bg(w, h, seed=3):
    rng = random.Random(seed)
    im = Image.new("RGBA", (w, h), SAND[0])
    px = im.load()
    for y in range(h):
        for x in range(w):
            px[x, y] = SAND[rng.choice((0, 0, 0, 1, 2))]
            if y % 8 == 0 or (x + (y // 8) * 5) % 11 == 0:
                px[x, y] = COBBLE
    return im


def put(im, spr, x, y):
    im.alpha_composite(spr, (x, y))


def check(mc, layers):
    pw, ph, fx, fy = 80, 70, 40, 44
    panels = [("phase, MC +6", layers["phase"], 6), ("gold, MC +14", layers["gold"], 14),
              ("cracked, MC +14", layers["cracked"], 14), ("crater", layers["crater"], None)]
    sheet = Image.new("RGBA", (pw * 4, ph + 0), (0, 0, 0, 255))
    for n, (name, lay, dy) in enumerate(panels):
        p = sand_bg(pw, ph, n + 1)
        if dy is None:
            put(p, lay, fx - 24, fy - 10)
        else:
            back, front = lay
            put(p, back, fx - FX, fy - FY)
            put(p, mc, fx - 8, fy - 24 + dy)
            put(p, front, fx - FX, fy - FY)
        sheet.alpha_composite(p, (n * pw, 0))
    sheet = sheet.resize((sheet.width * 4, sheet.height * 4), Image.NEAREST)
    # a second row: small sprites at 4x
    row = sand_bg(pw * 4, 24, 9)
    x = 2
    for k in range(1, 5):
        put(row, layers["bits"][k - 1], x, 6)
        x += layers["bits"][k - 1].width + 4
    put(row, layers["ring"], x, 6)
    x += 34
    for k in range(3):
        put(row, layers["shards"][k], x, 6)
        x += 10
    row = row.resize((row.width * 4, row.height * 4), Image.NEAREST)
    out = Image.new("RGBA", (sheet.width, sheet.height + row.height))
    out.alpha_composite(sheet)
    out.alpha_composite(row, (0, sheet.height))
    out.convert("RGB").save(CHECK)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    mc = Image.open(MC_PNG).convert("RGBA")
    pb, pf = make_phase()
    gb, gf = make_gold()
    cf = make_cracked(gf)
    cr = make_crater()
    bits = [glitch_bit(i) for i in range(1, 5)]
    ring = stamp_ring()
    shards = [shard(i) for i in range(1, 4)]
    files = {"phase_back": pb, "phase_front": pf, "gold_back": gb, "gold_front": gf,
             "gold_cracked_front": cf, "crater": cr, "stamp_ring": ring}
    for i, b in enumerate(bits, 1):
        files[f"glitch_bit_{i}"] = b
    for i, s in enumerate(shards, 1):
        files[f"shard_{i}"] = s
    for name, im in files.items():
        im.save(OUT / f"{name}.png")
        print(f"{name}.png", im.size)
    import json
    anchors = {n: [FX, FY] for n in ("phase_back", "phase_front", "gold_back", "gold_front", "gold_cracked_front")}
    anchors["stamp_ring"] = [15, 6]
    anchors["crater"] = [24, 10]
    (OUT / "anchors.json").write_text(json.dumps(anchors, indent=1) + "\n")
    check(mc, {"phase": (pb, pf), "gold": (gb, gf), "cracked": (gb, cf), "crater": cr,
               "bits": bits, "ring": ring, "shards": shards})
    print(CHECK)


if __name__ == "__main__":
    main()
