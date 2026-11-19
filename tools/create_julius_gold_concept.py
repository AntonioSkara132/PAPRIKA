#!/usr/bin/python3
"""Concept sheet: Julius glitches the MC into the ground and sets him in gold, in the market of Pajser.

Julius (a mafia-boss hacker) stamps the ground. The glitch does not fly through the air, it crawls
through the street from his feet to the MC as a jagged line of glitched cobbles and sand. Where it
reaches the MC the ground phases: it goes see-through, a dark void shows through, rows of it slide
sideways, and the MC drops in up to his chest. Then the phased ground sets as rough gold around him,
his head and shoulders still out. The MC cannot move while Julius has Nikola beat Davor down; then
Julius kills Davor. Five panels:
  1. the glitch crawling through the ground from Julius to the MC,
  2. the ground phasing under the MC as he starts to drop,
  3. the MC fallen in, the ground setting gold,
  4. trapped: the final in-game look (also at game size and 4x),
  5. the MC breaking out of the cracked gold, shards flying, a broken gold crater left.

Base art: the MC is art/concepts/source/player.png (16x24), Julius is assets/art/julius/julius.png
(16x24, the cream-suit variant of art/concepts/julius_concept.png), Nikola is assets/art/ambar/nikola.png,
Davor is assets/art/engineeria/davor_armored.png. The market ground and stalls come from the real town
map through create_nikola_market_smash_concept.Scene (build_ambar_world.outside()); the ground glitch
copies and slides the real ground pixels.

Deterministic: only seeded random.Random. Run with /usr/bin/python3.
Writes art/concepts/julius_gold_concept.png.
"""

from pathlib import Path
import math
import random
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))

import create_nikola_market_smash_concept as mk
from create_skamp_cast_concept import over, flash, label, wrap
from create_otpornik_ship_art import INK, CREAM, FONT
from create_nikola_air_concept import BG, mc_sprite

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/julius_gold_concept.png"

FW, FH = 160, 120
BOX = (480, 585, 480 + FW, 585 + FH)
INKA = INK + (255,)
GOLD = (240, 188, 52, 255)
GOLD_L = (255, 238, 130, 255)
GOLD_D = (176, 122, 32, 255)
GOLD_DD = (120, 78, 28, 255)
MAGENTA = (255, 60, 220, 255)
CYAN = (70, 240, 240, 255)
WHITE = (255, 255, 255, 255)
VOID = (26, 14, 38, 255)
VOID_L = (52, 30, 70, 255)
DIRT = (98, 72, 50, 255)

# where everybody stands on the map (x centre, feet row)
MC_POS = (530, 642)
JU_POS = (596, 640)
NI_POS = (584, 678)
DA_POS = (554, 686)

# the trap canvas: the MC stands on (CW // 2, FEET); the gold or phased patch is an ellipse round it
CW, CH, FEET = 64, 56, 44
PCX, PCY, PRX, PRY = CW // 2, FEET, 20, 8
CLIP = PCY + 3          # row where a sunk MC disappears into the ground


# ---------- sprites and small tools ----------

def julius_sprite():
    return Image.open(ROOT / "assets/art/julius/julius.png").convert("RGBA")


def blank():
    return Image.new("RGBA", (CW, CH))


def row_shift(img, rows, rng, amt=(1, 3), x0=0, x1=None):
    """Slide pixel rows sideways (wrapping inside x0..x1) like a bad frame."""
    px = img.load()
    x1 = x1 or img.width
    for y in rows:
        if not 0 <= y < img.height:
            continue
        s = rng.randint(*amt) * rng.choice((-1, 1))
        row = [px[x, y] for x in range(x0, x1)]
        s %= len(row)
        row = row[-s:] + row[:-s]
        for i, x in enumerate(range(x0, x1)):
            px[x, y] = row[i]


def fringe(img, every=1, rows=None):
    """A magenta pixel on the left and a cyan pixel on the right of each opaque run, behind the image."""
    px = img.load()
    out = Image.new("RGBA", img.size)
    op = out.load()
    for y in range(img.height):
        if y % every or (rows is not None and y not in rows):
            continue
        for x in range(img.width):
            if px[x, y][3] > 200:
                if x == 0 or px[x - 1, y][3] < 200:
                    for k, a in ((1, 255), (2, 130)):
                        if x - k >= 0 and px[x - k, y][3] < 200:
                            op[x - k, y] = MAGENTA[:3] + (a,)
                if x == img.width - 1 or px[x + 1, y][3] < 200:
                    for k, a in ((1, 255), (2, 130)):
                        if x + k < img.width and px[x + k, y][3] < 200:
                            op[x + k, y] = CYAN[:3] + (a,)
    out.alpha_composite(img)
    return out


def tint(spr, col, k):
    out = spr.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (round(r + (col[0] - r) * k), round(g + (col[1] - g) * k), round(b + (col[2] - b) * k), a)
    return out


def hnoise(x, y, seed=0):
    """A cheap repeatable value in -1..1 for a pixel, so the patch edge is ragged but stable."""
    h = (x * 73856093) ^ (y * 19349663) ^ (seed * 83492791)
    h = (h ^ (h >> 13)) * 1274126177 & 0xFFFFFFFF
    return ((h >> 8) & 0xFFFF) / 32767.5 - 1


# ---------- the ground glitch from Julius to the MC (panel 1, fading in panel 2) ----------

def ground_glitch(p0, p1, reach, rng, keep=1.0):
    """Returns a draw function. A band of real ground pixels, 7 rows tall, slid sideways row by row, along a
    wobbling path from p0 toward p1 up to `reach` (0..1). Gaps show the dark void, the ends of the slid
    rows get a cyan or magenta pixel, and a few tiles are lifted a pixel and outlined."""
    n = 40
    pts = []
    wob = 0.0
    for i in range(n + 1):
        t = i / n
        wob = max(-3, min(3, wob + rng.uniform(-1.4, 1.4)))
        pts.append((p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t + wob * math.sin(math.pi * t)))
    seq = [(rng.random() < keep, rng.randint(-4, 4), rng.random()) for _ in range(len(pts) * 8)]

    def draw(im):
        src = im.copy()
        d = ImageDraw.Draw(im)
        k = 0
        for i, (x, y) in enumerate(pts):
            if i / n > reach:
                break
            half = 3 if i / n < reach - 0.05 else 4
            for r in range(-half, half + 1):
                on, sh, rr = seq[k % len(seq)]
                k += 1
                if not on:
                    continue
                yy = round(y) + r
                x0, x1 = round(x) - 4, round(x) + 4
                seg = src.crop((x0, yy, x1, yy + 1))
                im.paste(seg, (x0 + sh, yy))
                if rr < 0.2:
                    d.line((x0 + sh + 1, yy, x0 + sh + 4, yy), fill=VOID)       # a hole: the ground is not there
                elif rr < 0.6:
                    col = CYAN if rr < 0.4 else MAGENTA
                    a = x0 + sh + int(rr * 40) % 4
                    d.line((a, yy, a + 2 + int(rr * 100) % 4, yy), fill=col)
            # a lifted, outlined tile every few steps
            if i % 4 == 1 and seq[(i * 5) % len(seq)][0]:
                tx, ty = round(x) + seq[i][1], round(y) - 5 - (i % 3)
                col = CYAN if i % 8 == 1 else MAGENTA
                d.rectangle((tx, ty, tx + 4, ty + 2), fill=(226, 204, 152, 255), outline=col)
        # bright head of the glitch at the front
        if reach < 1:
            hx, hy = pts[min(n, int(reach * n))]
            d.rectangle((round(hx) - 3, round(hy) - 3, round(hx) + 3, round(hy) + 3), outline=WHITE)
            d.rectangle((round(hx) - 1, round(hy) - 1, round(hx) + 1, round(hy) + 1), fill=CYAN)
            d.point((round(hx) + 5, round(hy) - 2), fill=MAGENTA)
            d.point((round(hx) - 5, round(hy) + 2), fill=MAGENTA)
    return draw


# ---------- the patch under the MC: phased, gold, or a broken crater ----------

def patch(lay, rng, gold_from, void="phase", noise=0.07, seed=1, rim_glitch=True):
    """Fill the ellipse round (PCX, PCY). Pixels with radius above `gold_from` are gold (cobbles with a
    lit top-left and a dark bottom-right), pixels below it are the void: dark and see-through with bits
    of sand showing, rows slid sideways ('phase') or plain earth ('dirt', for the crater). The edge is
    ragged by `noise`. gold_from above 1 means no gold at all."""
    px = lay.load()
    sand = [(226, 204, 152, 255), (216, 192, 140, 255), (236, 216, 168, 255)]
    gold = gold_from <= 1
    if gold:       # the thickness of the slab under the front edge
        for y in range(PCY - PRY + 2, PCY + PRY + 3):
            for x in range(PCX - PRX - 1, PCX + PRX + 2):
                r = math.hypot((x - PCX) / PRX, (y - 2 - PCY) / PRY) + noise * hnoise(x, y - 2, seed)
                if r <= 1 and math.hypot((x - PCX) / PRX, (y - PCY) / PRY) + noise * hnoise(x, y, seed) > 1:
                    px[x, y] = GOLD_DD if r < 0.93 else INKA
    for y in range(PCY - PRY - 2, PCY + PRY + 3):
        for x in range(PCX - PRX - 2, PCX + PRX + 3):
            dx, dy = (x - PCX) / PRX, (y - PCY) / PRY
            r = math.hypot(dx, dy) + noise * hnoise(x, y, seed)
            if r > 1:
                continue
            edge = r > 0.88
            if r > gold_from:                      # gold
                if edge:
                    px[x, y] = INKA if r > 0.94 else (GOLD_L if dy < 0 else GOLD_D)
                else:
                    cell = ((x + (y // 4) * 3) % 7, y % 4)
                    c = GOLD
                    if cell[0] == 0 or cell[1] == 0:
                        c = GOLD_D
                    elif cell == (1, 1) or cell == (2, 1):
                        c = GOLD_L
                    px[x, y] = c
            elif void == "dirt":
                px[x, y] = DIRT if hnoise(x, y, 9) > -0.3 else GOLD_DD
                if edge:
                    px[x, y] = INKA
            else:                                   # phase: dark, see-through, with sand showing through in bits
                c = VOID if (x + y) % 5 else VOID_L
                if hnoise(x, y, 4) > 0.45 and (x + y) % 2 == 0:
                    c = rng.choice(sand)
                if edge:
                    c = CYAN if (y + (x > PCX)) % 2 == 0 else MAGENTA
                px[x, y] = c
    # rows slid sideways inside the patch
    if gold_from > 0.4 or void == "phase":
        for y in range(PCY - PRY, PCY + PRY + 1, 2):
            if rng.random() < 0.7:
                row_shift(lay, [y], rng, (1, 3), PCX - PRX - 3, PCX + PRX + 4)


def sunk_mc(lay, mc, vis_rows, glitch=True, rng=None):
    """The MC placed so that `vis_rows` of his sprite show above the clip row; the rest is in the ground."""
    top = CLIP - vis_rows
    part = mc.crop((0, 0, mc.width, vis_rows))
    if glitch and rng is not None:
        part = part.copy()
        row_shift(part, rng.sample(range(2, vis_rows), 3), rng, (1, 1))
    lay.alpha_composite(part, (PCX - mc.width // 2, top))


def trap_canvas(mc, stage):
    """The patch and the MC for stages 2, 3, 4, 5, on a CW x CH canvas."""
    rng = random.Random(30 + stage)
    lay = blank()
    if stage == 2:        # ground goes see-through, he starts to drop (about to his thighs)
        patch(lay, rng, 9, "phase", 0.06, 2)
        sunk_mc(lay, mc, 20, rng=rng)
        front_rim(lay, rng, phase=True)
        return fringe(lay)
    if stage == 3:        # fallen to the chest, gold setting in from the outside
        patch(lay, rng, 0.5, "phase", 0.08, 3)
        sunk_mc(lay, mc, 15, rng=rng)
        front_rim(lay, rng, phase=False, gold_from=0.5, seed=3)
        sprinkle(lay, rng, 6)
        return fringe(lay, every=2)
    if stage == 4:        # solid gold, head and shoulders out
        patch(lay, rng, 0.0, "phase", 0.08, 4)
        sunk_mc(lay, mc, 12, glitch=False)
        front_rim(lay, rng, phase=False, gold_from=0.0, seed=4)
        sprinkle(lay, rng, 4)
        # a gold crust over his shoulders where the gold is still setting
        d = ImageDraw.Draw(lay)
        for x in range(PCX - 6, PCX + 7):
            d.point((x, CLIP - 1), fill=GOLD_L if x % 2 else GOLD)
        row_shift(lay, [PCY - 2, PCY + 4], rng, (2, 3), PCX - PRX - 3, PCX + PRX + 4)
        return fringe(lay, every=2, rows=set(range(PCY - 6, PCY + PRY + 3)))
    raise ValueError(stage)


def front_rim(lay, rng, phase, gold_from=1.1, seed=2):
    """Redraw the front part of the patch over the bottom of the sunk MC, so he really is in the ground."""
    top = lay.crop((0, 0, CW, CLIP))
    low = blank()
    patch(low, random.Random(seed), gold_from if not phase else 9, "phase", 0.06 if phase else 0.08, seed)
    low = low.crop((0, CLIP, CW, CH))
    lay.alpha_composite(low, (0, CLIP))
    d = ImageDraw.Draw(lay)
    # a lip along the line where he goes in
    for x in range(PCX - 8, PCX + 9):
        d.point((x, CLIP), fill=(CYAN if x % 2 else MAGENTA) if phase else (GOLD_L if x % 3 else GOLD))


def sprinkle(lay, rng, n):
    """Loose glitch squares around the patch, and gold flecks."""
    d = ImageDraw.Draw(lay)
    for _ in range(n):
        a = rng.uniform(0, 2 * math.pi)
        x = PCX + math.cos(a) * (PRX + rng.randint(1, 5))
        y = PCY + math.sin(a) * (PRY + rng.randint(1, 3)) - 1
        d.rectangle((x, y, x + 1, y + 1), fill=rng.choice((CYAN, MAGENTA, GOLD_L)))


def break_canvas(mc):
    """Stage 5: the gold cracked open. A broken gold crater with a dark hole and tilted chunks on its rim,
    cracks running out of it, and the MC up in the air in a white flash."""
    rng = random.Random(55)
    lay = blank()
    patch(lay, rng, 0.52, "dirt", 0.22, 5)
    d = ImageDraw.Draw(lay)
    # cracks out of the hole, with light in them
    for a0 in (200, 250, 320, 20, 150):
        a = math.radians(a0)
        x, y = PCX, PCY
        for _ in range(4):
            a += math.radians(rng.randint(-25, 25))
            nx, ny = x + math.cos(a) * 4.5, y + math.sin(a) * 2.2
            d.line((x, y, nx, ny), fill=INKA)
            d.point((round(nx), round(ny) - 1), fill=WHITE)
            x, y = nx, ny
    # tilted chunks of the broken lip, lifted
    for dx, dy, w, h in ((-15, -2, 6, 4), (14, -4, 5, 4), (-9, 7, 6, 3), (11, 7, 6, 3), (0, -9, 5, 3)):
        cx, cy = PCX + dx, PCY + dy
        poly = [(cx - w // 2, cy), (cx - 1, cy - h), (cx + w // 2, cy - 1), (cx + w // 2 - 1, cy + h // 2), (cx - w // 2 + 1, cy + h // 2)]
        d.polygon(poly, fill=GOLD, outline=INKA)
        d.line((cx - 1, cy - h + 1, cx + 1, cy - 2), fill=GOLD_L)
    sprinkle(lay, rng, 6)
    lay = fringe(lay, every=2, rows=set(range(PCY - 8, PCY + 9)))
    # the MC, thrown up out of the hole, white flash
    m = flash(mc, 0.35)
    mm = Image.new("RGBA", (CW, CH))
    mm.alpha_composite(m, (PCX - 8, PCY - 24 - 9))
    d = ImageDraw.Draw(mm)
    for dx, dy in ((-9, 0), (9, 0), (-7, -6), (7, -6), (0, -8)):
        d.line((PCX + dx, PCY - 38 + dy, PCX + dx * 1.6, PCY - 38 + dy * 1.7), fill=WHITE)
    # shards flying, with a short magenta or cyan tail
    for _ in range(14):
        a = rng.uniform(0, 2 * math.pi)
        r = rng.uniform(14, 28)
        x, y = PCX + math.cos(a) * r * 1.1, PCY - 14 + math.sin(a) * r * 0.8
        s = rng.randint(1, 3)
        ang = rng.uniform(0, 6.28)
        tri = [(x + math.cos(ang + k * 2.1) * s, y + math.sin(ang + k * 2.1) * s) for k in range(3)]
        d.polygon(tri, fill=rng.choice((GOLD, GOLD_L, GOLD_D)), outline=INKA)
        d.line((x - 3, y, x - 5, y), fill=rng.choice((MAGENTA, CYAN)))
    out = Image.new("RGBA", (CW, CH))
    out.alpha_composite(lay)
    out.alpha_composite(fringe(mm))
    return out


# ---------- the market scene ----------

def shadow_under(sc, pos, rx=8, ry=2, a=95):
    sc.add(pos[1] - 1, lambda im: over(im, lambda d: d.ellipse((pos[0] - rx, pos[1] - ry, pos[0] + rx, pos[1] + ry), fill=(30, 20, 20, a))))


def at(sc, layer, pos=MC_POS):
    x, y = pos[0] - CW // 2, pos[1] - FEET
    sc.add(pos[1] + 2, lambda im: im.alpha_composite(layer, (x, y)))


def figure(sc, spr, pos, **kw):
    mk.fig(sc, spr, pos[0], pos[1], **kw)


def beating(sc, nk, dv, hit=True):
    """Nikola over Davor, who is being hit: the 'beat him down' beat in the background."""
    spr = flash(dv, 0.25) if hit else dv
    sc.add(DA_POS[1], lambda im: (over(im, lambda d: d.ellipse((DA_POS[0] - 9, DA_POS[1] - 2, DA_POS[0] + 9, DA_POS[1] + 2), fill=(20, 8, 16, 95))),
                                  im.alpha_composite(spr, (DA_POS[0] - dv.width // 2, DA_POS[1] - dv.height + 6))))
    figure(sc, nk, NI_POS, rx=9)
    if hit:
        sc.add(900, lambda im: over(im, lambda d: [d.line((DA_POS[0] + dx, DA_POS[1] - 22 + dy, DA_POS[0] + dx * 2, DA_POS[1] - 22 + dy * 2),
                                                          fill=WHITE[:3] + (230,)) for dx, dy in ((-6, -2), (6, -3), (0, -5))]))


def julius_stamp(sc, ju, ring=True):
    """Julius with one foot just brought down: he is a pixel up, and a ring and lines show the stamp."""
    jx, jy = JU_POS
    shadow_under(sc, JU_POS, 8, 2, 60)
    sc.add(jy + 2, lambda im: im.alpha_composite(ju, (jx - 8, jy - 24 - 1)))
    if ring:
        def draw(im):
            d = ImageDraw.Draw(im)
            d.ellipse((jx - 12, jy - 3, jx + 12, jy + 4), outline=CYAN)
            d.ellipse((jx - 9, jy - 2, jx + 9, jy + 3), outline=MAGENTA)
            for dx, dy in ((-14, -2), (14, -2), (-12, -6), (12, -6)):
                d.line((jx + dx, jy + dy, jx + dx * 1.35, jy + dy * 1.7), fill=WHITE)
        sc.add(jy + 3, draw)


def scene(stage, mc, ju, nk, dv):
    sc = mk.Scene(BOX)
    mx, my = MC_POS
    if stage == 1:
        sc.add(-1, ground_glitch((JU_POS[0] - 4, JU_POS[1] + 1), (mx + 10, my), 0.82, random.Random(3)))
        shadow_under(sc, MC_POS)
        figure(sc, mc, MC_POS)
        julius_stamp(sc, ju)
    elif stage == 2:
        sc.add(-1, ground_glitch((JU_POS[0] - 4, JU_POS[1] + 1), (mx + 10, my), 1.0, random.Random(3), keep=0.45))
        at(sc, trap_canvas(mc, 2))
        julius_stamp(sc, ju, ring=False)
    elif stage in (3, 4):
        at(sc, trap_canvas(mc, stage))
        julius_stamp(sc, ju, ring=False)
    else:
        at(sc, break_canvas(mc))
        julius_stamp(sc, ju, ring=False)
    beating(sc, nk, dv, hit=stage != 5)
    return sc.render()


def closeup(mc):
    sc = mk.Scene((MC_POS[0] - CW // 2, MC_POS[1] - FEET, MC_POS[0] + CW // 2, MC_POS[1] - FEET + CH))
    at(sc, trap_canvas(mc, 4))
    return sc.render()


# ---------- the sheet ----------

def text_block(d, x, y, s, width, gap=12):
    for ln in wrap(d, s, width):
        d.text((x, y), ln, font=FONT, fill=CREAM)
        y += gap
    return y


def build():
    mc, ju, nk, dv = mc_sprite(), julius_sprite(), mk.nikola_sprite(), mk.davor_sprite()
    W, S = 1500, 3
    sheet = Image.new("RGBA", (W, 1500), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 8), "JULIUS TRAPS THE MC IN GOLD - in the market of Pajser (Ambar) Julius stamps the ground and the glitch crawls through it to the MC. "
                    "The ground phases under him, then sets as gold with him in it.", font=FONT, fill=CREAM)
    d.text((14, 22), "The MC cannot move while Nikola beats Davor down; then Julius kills Davor. All art is the game's own: MC, Julius, Nikola, Davor, and the "
                     "market cut from the real town map. The ground glitch slides the real ground pixels. Glitch look: slid pixel rows, a magenta and cyan fringe.",
           font=FONT, fill=CREAM)
    cw = FW * S + 14
    xs = [14, 14 + cw, 14 + 2 * cw]
    cap_h = 12 * 4

    def panel(x, y, title, fr, cap):
        label(d, x, y, title)
        sheet.alpha_composite(fr.resize((FW * S, FH * S), Image.NEAREST), (x, y + 18))
        d.rectangle((x - 1, y + 17, x + FW * S, y + 18 + FH * S), outline=INK)
        text_block(d, x, y + 18 + FH * S + 6, cap, FW * S)
        return y + 18 + FH * S + 6 + cap_h

    y1 = 50
    caps = [
        ("1. THE GLITCH CRAWLS THROUGH THE GROUND",
         "Julius stamps. A ring of cyan and magenta shows at his feet, and the glitch runs through the street toward the MC as a jagged band of "
         "real cobbles and sand: rows slid sideways, holes with the dark void behind, tiles flickering. The white head of it is the front. The MC has not noticed."),
        ("2. THE GROUND PHASES UNDER HIM",
         "The glitch reaches the MC. The ground under him goes see-through: a dark void with bits of sand in it, rows sliding, a cyan and magenta edge. "
         "He starts to drop and is in up to his thighs. What is left of the glitch line behind flickers out."),
        ("3. FALLEN IN, THE GROUND SETS GOLD",
         "He has dropped to his chest. The phased ground turns to gold from the outside in; the void is only left in the middle round him. "
         "Gold cobbles with lit and dark sides, with glitch rows still sliding through them and loose glitch squares around the patch."),
    ]
    ybot = y1
    for (title, cap), x, st in zip(caps, xs, (1, 2, 3)):
        ybot = panel(x, y1, title, scene(st, mc, ju, nk, dv), cap)

    y2 = ybot + 10
    fr4 = scene(4, mc, ju, nk, dv)
    panel(xs[0], y2, "4. TRAPPED: THE FINAL IN-GAME LOOK", fr4,
          "Solid rough gold sunk into the street, his head and shoulders out so his face stays readable. He cannot move; Julius stands by while Nikola beats "
          "Davor. A few glitch squares and a magenta and cyan fringe keep the gold looking wrong and not part of the market.")
    ybot2 = panel(xs[1], y2, "5. HE BREAKS OUT", scene(5, mc, ju, nk, dv),
                  "The gold cracks, white light in the cracks. He bursts up out of the ground in a white flash, gold shards flying with a short magenta or cyan tail. "
                  "Left behind: a broken gold crater with a dark hole in the middle, chunks of the lip tilted up, cracks running out.")
    # the final look at game size and 4x
    x = xs[2]
    label(d, x, y2, "4. FINAL LOOK: GAME SIZE AND 4x")
    gy = y2 + 20
    d.text((x, gy), "game size (the whole picture)", font=FONT, fill=CREAM)
    sheet.alpha_composite(fr4, (x, gy + 12))
    d.rectangle((x - 1, gy + 11, x + FW, gy + 12 + FH), outline=INK)
    cy = gy + 12 + FH + 14
    d.text((x, cy), "4x close-up of the MC", font=FONT, fill=CREAM)
    cu = closeup(mc)
    sheet.alpha_composite(cu.resize((CW * 4, CH * 4), Image.NEAREST), (x, cy + 12))
    d.rectangle((x - 1, cy + 11, x + CW * 4, cy + 12 + CH * 4), outline=INK)
    bottom = max(ybot2, cy + 12 + CH * 4 + 10)
    return sheet.crop((0, 0, W, bottom))


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img = build().convert("RGB")
    img.save(OUT)
    print(OUT.relative_to(ROOT), img.size)


if __name__ == "__main__":
    main()
