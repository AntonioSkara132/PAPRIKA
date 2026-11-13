"""Concept sheet: the Kizaru air battle over Smokva.

Dvornik's ship in three variants (top view, nose right, like assets/art/ship_battle/), its three
attacks as battle sketches, the Lasta with the Turtles' grappling hook mounted on her port side,
the hook catching the Kizaru ship, Pumpoo's crew fitting the hook on the Lasta's top deck after
the boarding fight, and the ending on the Smokva pad.

Dvornik's ship matches his parade armor (variant A on art/concepts/dvornik_concept.png): mirror
gold plating, navy fins like his cape, a hull shaped like a crossbow bolt and a crossbow on the
bow. It is longer than the Parrots' ship (56x44) but thin.

Deterministic: no randomness except seeded random.Random. Run with /usr/bin/python3.
Writes art/concepts/kizaru_ship_concept.png and the battle sprite (ship C)
assets/art/ship_battle/kizaru_ship.png.
"""

from pathlib import Path
import math
import random

from PIL import Image, ImageDraw, ImageFont

import create_otpornik_ship_art as ship_art
from create_otpornik_ship_art import INK, CREAM, SPACE, STAR, GLOW, GLOW_HOT, IRON, GLASS_LIGHT
from create_skamp_cast_concept import place, sprite, party, WHITE, NAVY, GOLD, GOLD_DARK
from create_turtle_boarding_concept import hook_shape, STEEL
from create_dvornik_concept import (dvornik_a, txt, tag, notes,
                                    NAVY_DARK, NAVY_LIGHT, GOLD_LIGHT, GOLD_HI, LAVENDER, GOLDS)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/kizaru_ship_concept.png"
TITLE_FONT = ImageFont.load_default(size=18)

STRING = (230, 226, 210)
WARN = (255, 64, 64)
TNT = (196, 52, 44)
FIRE = (255, 170, 60)
SMOKE = (96, 92, 104)
DUST = (150, 120, 210)


# ---------- Dvornik's ship ----------

SHIP_W, SHIP_H = 120, 56  # clearly bigger than the Lasta (72x40) and the hacker ship (74x44)


class Scaled:
    """ImageDraw that takes coordinates in a smaller design grid and scales them up, so the ship is
    drawn at full size with one-pixel lines instead of being resized afterwards."""

    def __init__(self, img, kx, ky):
        self.d, self.kx, self.ky = ImageDraw.Draw(img), kx, ky

    def m(self, xy):
        if isinstance(xy[0], (tuple, list)):
            return [(round(x * self.kx), round(y * self.ky)) for x, y in xy]
        return [round(v * (self.kx if i % 2 == 0 else self.ky)) for i, v in enumerate(xy)]

    def line(self, xy, fill=None, width=1):
        self.d.line(self.m(xy), fill=fill, width=width)

    def polygon(self, xy, fill=None, outline=None):
        self.d.polygon(self.m(xy), fill=fill, outline=outline)

    def rectangle(self, xy, fill=None, outline=None):
        self.d.rectangle(self.m(xy), fill=fill, outline=outline)

    def ellipse(self, xy, fill=None, outline=None):
        self.d.ellipse(self.m(xy), fill=fill, outline=outline)

    def point(self, xy, fill=None):
        self.d.point(tuple(self.m(xy)), fill=fill)


def ship_canvas(w, h, size=(SHIP_W, SHIP_H)):
    """The full-size canvas, and a drawer that takes coordinates on a w x h design grid."""
    img = Image.new("RGBA", size)
    return img, Scaled(img, (size[0] - 1) / (w - 1), (size[1] - 1) / (h - 1))


def arm(d, pts, color=GOLD):
    """One arm of a crossbow prod: a two-pixel gold line with a dark edge."""
    d.line(pts, fill=INK, width=3)
    d.line(pts, fill=color, width=1)
    for x, y in pts[1:-1]:
        d.point((x, y), fill=GOLD_LIGHT)


def gold_hull(d, poly, top, bottom, x0, x1):
    """A gold hull polygon with a light upper edge, a dark lower edge and mirror glints."""
    d.polygon(poly, fill=GOLD, outline=INK)
    d.line((x0, top + 1, x1, top + 1), fill=GOLD_LIGHT)
    d.line((x0, bottom - 1, x1, bottom - 1), fill=GOLD_DARK)
    for gx in range(x0 + 6, x1 - 4, 13):  # glints: a short white-gold streak and a dot
        d.line((gx, top + 2, gx + 4, top + 2), fill=GOLD_HI)
        d.point((gx + 7, top + 3), fill=GOLD_HI)


def kizaru_a():
    """The bolt: a thin gold spindle with a gold arrowhead nose, navy fletching fins at the tail
    and a navy pennant trailing behind like his cape. The crossbow's arms sweep back from the bow
    and the string runs to the middle of the hull. Designed on 84x36, drawn at 120x56."""
    img, d = ship_canvas(84, 36)
    for x in [i / 3 for i in range(31)]:  # pennant
        y0 = 16 + round(1.4 * math.sin(x * 0.9))
        d.line((x, y0, x, y0 + 3), fill=NAVY)
        d.point((x, y0 + 4), fill=GOLD)
        d.point((x, y0 - 1), fill=INK)
    for s in (1, -1):  # fletching fins
        pts = [(10, 18 - s * 4), (3, 18 - s * 15), (11, 18 - s * 14), (22, 18 - s * 5)]
        d.polygon(pts, fill=NAVY, outline=INK)
        d.line((4, 18 - s * 14, 10, 18 - s * 13), fill=GOLD)
        d.line((8, 18 - s * 11, 16, 18 - s * 6), fill=NAVY_LIGHT)
    gold_hull(d, [(8, 15), (14, 13), (64, 13), (68, 15), (68, 21), (64, 23), (14, 23), (8, 21)], 13, 23, 12, 64)
    d.line((16, 18, 52, 18), fill=NAVY)  # navy spine
    d.polygon([(66, 11), (83, 18), (66, 25)], fill=GOLD, outline=INK)  # arrowhead nose
    d.line((68, 13, 80, 18), fill=GOLD_HI)
    d.line((68, 23, 80, 18), fill=GOLD_DARK)
    d.rectangle((56, 16, 62, 20), fill=NAVY_DARK, outline=GOLD_DARK)  # cockpit
    d.point((57, 17), fill=GLASS_LIGHT)
    for s in (1, -1):  # the crossbow: arms and string
        tip = (43, 18 - s * 16)
        d.line((tip, (34, 18 - s * 5)), fill=STRING)
        arm(d, [(54, 18 - s * 5), (52, 18 - s * 10), (48, 18 - s * 14), tip])
    d.point((10, 17), fill=GLOW_HOT)
    d.point((10, 19), fill=GLOW_HOT)
    return img


def kizaru_b():
    """The lance: a long gold hull, two navy wings swept back from the middle like a cape thrown
    over the shoulders, a crossbow turret on the bow with a lavender bolt loaded, twin engines.
    Designed on 88x40, drawn at 120x56."""
    img, d = ship_canvas(88, 40)
    for s in (1, -1):  # cape wings
        pts = [(46, 20 - s * 4), (22, 20 - s * 18), (8, 20 - s * 17), (24, 20 - s * 5)]
        d.polygon(pts, fill=NAVY, outline=INK)
        d.line((10, 20 - s * 16, 23, 20 - s * 17), fill=GOLD)
        d.line((26, 20 - s * 14, 40, 20 - s * 5), fill=NAVY_LIGHT)
        d.rectangle((1, 20 - s * 3 - 1, 6, 20 - s * 3 + 1), fill=IRON, outline=INK)  # engines
        d.point((1, 20 - s * 3), fill=GLOW_HOT)
    gold_hull(d, [(6, 17), (12, 15), (66, 15), (70, 17), (70, 23), (66, 25), (12, 25), (6, 23)], 15, 25, 10, 66)
    d.polygon([(68, 13), (87, 20), (68, 27)], fill=GOLD, outline=INK)
    d.line((70, 15, 84, 20), fill=GOLD_HI)
    d.line((70, 25, 84, 20), fill=GOLD_DARK)
    d.rectangle((28, 18, 36, 22), fill=NAVY_DARK, outline=GOLD_DARK)  # cockpit, further back
    d.point((29, 19), fill=GLASS_LIGHT)
    d.line((46, 20, 66, 20), fill=(120, 78, 46))  # turret stock
    d.ellipse((44, 17, 50, 23), fill=GOLD_DARK, outline=INK)
    for s in (1, -1):
        tip = (60, 20 - s * 15)
        d.line((tip, (52, 20)), fill=STRING)
        arm(d, [(64, 20), (64, 20 - s * 6), (63, 20 - s * 11), tip])
    d.line((54, 20, 66, 20), fill=(150, 120, 90))
    d.point((67, 20), fill=LAVENDER)
    d.point((68, 20), fill=(236, 224, 255))
    return img


def kizaru_c():
    """The parade ship: a wider gold hull with a navy and white crest down the spine (his helmet
    crest), two round gold engine pods like pauldrons, a broad navy cape fin behind it, and the
    crossbow's arms swept forward past the nose. Designed on 88x40, drawn at 120x60. The user's pick: this is the
    battle sprite, assets/art/ship_battle/kizaru_ship.png."""
    img, d = ship_canvas(88, 40, (120, 60))
    d.polygon([(16, 14), (2, 6), (0, 20), (2, 34), (16, 26)], fill=NAVY, outline=INK)  # cape fin
    d.line((2, 7, 1, 20), fill=GOLD)
    d.line((1, 20, 2, 33), fill=GOLD)
    d.line((6, 12, 6, 28), fill=NAVY_LIGHT)
    gold_hull(d, [(12, 16), (18, 13), (62, 13), (68, 16), (68, 24), (62, 27), (18, 27), (12, 24)], 13, 27, 16, 62)
    d.line((18, 19, 54, 19), fill=NAVY)  # crest
    d.line((18, 20, 54, 20), fill=WHITE)
    d.line((18, 21, 54, 21), fill=NAVY_LIGHT)
    for s in (1, -1):  # pauldron pods
        cy = 20 - s * 13
        d.ellipse((22, cy - 4, 38, cy + 4), fill=GOLD, outline=INK)
        d.line((25, cy - 2, 31, cy - 2), fill=GOLD_HI)
        d.line((25, cy + 3, 35, cy + 3), fill=GOLD_DARK)
        d.point((21, cy), fill=GLOW_HOT)
        d.line((30, cy + s * 4, 32, 20 - s * 7), fill=GOLD_DARK)
    d.polygon([(66, 14), (84, 20), (66, 26)], fill=GOLD, outline=INK)
    d.line((68, 16, 81, 20), fill=GOLD_HI)
    d.rectangle((56, 17, 62, 23), fill=NAVY_DARK, outline=GOLD_DARK)
    d.point((57, 18), fill=GLASS_LIGHT)
    for s in (1, -1):  # arms swept forward
        tip = (78, 20 - s * 17)
        d.line((tip, (58, 20 - s * 7)), fill=STRING)
        arm(d, [(64, 20 - s * 7), (68, 20 - s * 11), (73, 20 - s * 15), tip])
    return img


def damaged(ship, grid=(88, 40), gone=(70, 0, 80, 10)):
    """After the fight: some plates gone (navy shows), cracks, one crossbow arm snapped. grid is the
    ship's design grid, gone the box of the arm that snapped off, in grid coordinates."""
    out = ship.copy()
    px = out.load()
    rng = random.Random(5)
    for y in range(out.height):
        for x in range(out.width):
            c = px[x, y]
            if c[3] and c[:3] in GOLDS and rng.random() < 0.22:
                px[x, y] = NAVY_DARK + (255,)
    d = Scaled(out, (out.width - 1) / (grid[0] - 1), (out.height - 1) / (grid[1] - 1))
    d.line((20, 15, 24, 19, 22, 24), fill=INK)
    d.line((40, 14, 43, 18, 46, 17), fill=INK)
    x0, y0, x1, y1 = d.m(gone)
    for x in range(x0, x1):  # the upper arm is gone here
        for y in range(y0, y1):
            px[x, y] = (0, 0, 0, 0)
    return out


# ---------- the Lasta with the hook ----------

def lasta_hook():
    """The Lasta with the Turtles' hook launcher on her port (top) side, ahead of the TNT
    launchers. The launcher and hook are drawn as on turtle_ship(). 72x46."""
    img = Image.new("RGBA", (72, 46))
    img.alpha_composite(sprite("assets/art/ship_battle/lasta.png"), (0, 6))
    d = ImageDraw.Draw(img)
    d.rectangle((51, 9, 57, 14), fill=STEEL, outline=INK)
    d.line((54, 9, 54, 5), fill=IRON, width=2)
    d.arc((51, 2, 57, 7), 180, 360, fill=STEEL)
    for x in (52, 55):  # chain coil beside it
        d.point((x, 16), fill=(150, 150, 162))
        d.point((x + 1, 16), fill=(92, 92, 104))
    return img


# ---------- battle frames ----------

FW, FH = 200, 120
FS = 2


def space(seed):
    """Stars and the dust current: a diagonal band of drifting dust, as in the ship battles."""
    rng = random.Random(seed)
    img = Image.new("RGBA", (FW, FH), SPACE + (255,))
    d = ImageDraw.Draw(img)
    for _ in range(FW * FH // 80):
        d.point((rng.randrange(FW), rng.randrange(FH)), fill=rng.choice((STAR, GLOW, (120, 110, 170))))
    for _ in range(FW * FH // 14):
        t = rng.random()
        x = t * FW
        y = FH * 0.85 - t * FH * 0.6 + rng.gauss(0, 9)
        if 0 <= y < FH:
            d.point((round(x), round(y)), fill=rng.choice((DUST, (110, 90, 170), (90, 76, 140))))
    return img


def gold_bolt(d, x, y, ang, length=8, tip=WHITE):
    ux, uy = math.cos(ang), math.sin(ang)
    d.line((x - ux * length, y - uy * length, x, y), fill=GOLD, width=1)
    d.point((round(x), round(y)), fill=tip)
    d.point((round(x - ux * length - uy), round(y - uy * length + ux)), fill=NAVY_LIGHT)
    d.point((round(x - ux * length + uy), round(y - uy * length - ux)), fill=NAVY_LIGHT)


def dotted(d, pts, color, every=3):
    n = 0
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        steps = max(1, round(math.hypot(x1 - x0, y1 - y0)))
        for i in range(steps):
            if n % every == 0:
                t = i / steps
                d.point((round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t)), fill=color)
            n += 1


def chain(d, p0, p1):
    """A bright chain of alternating links, easier to see on space than chain_line's grey."""
    n = max(2, int(math.dist(p0, p1) / 2))
    for i in range(n + 1):
        t = i / n
        x, y = round(p0[0] + (p1[0] - p0[0]) * t), round(p0[1] + (p1[1] - p0[1]) * t)
        d.rectangle((x, y, x + 1, y + 1), fill=(214, 214, 226) if i % 2 else (140, 140, 156))


def burst(d, x, y, r):
    rng = random.Random(x * 31 + y)
    d.ellipse((x - r, y - r, x + r, y + r), fill=FIRE + (200,))
    d.ellipse((x - r // 2, y - r // 2, x + r // 2, y + r // 2), fill=GLOW_HOT + (255,))
    for k in range(12):
        a = k * math.pi / 6 + rng.random() * 0.3
        rr = r + 3 + rng.randrange(5)
        d.point((round(x + rr * math.cos(a)), round(y + rr * math.sin(a))), fill=FIRE + (255,))


def tnt(d, x, y):
    d.rectangle((x, y, x + 4, y + 3), fill=TNT, outline=INK)
    d.point((x + 2, y + 1), fill=CREAM)


def explode_frames(ship):
    lasta = sprite("assets/art/ship_battle/lasta.png")
    f1 = space(1)
    f1.alpha_composite(ship, (2, 2))
    f1.alpha_composite(lasta, (96, 74))
    d = ImageDraw.Draw(f1, "RGBA")
    d.ellipse((158, 76, 194, 112), fill=WARN + (70,), outline=WARN + (230,))
    dotted(d, [(118, 32), (160, 66)], CREAM + (200,))
    gold_bolt(d, 160, 66, math.atan2(36, 38), tip=WARN)
    f2 = space(1)
    f2.alpha_composite(ship, (2, 2))
    f2.alpha_composite(lasta, (68, 78))
    d = ImageDraw.Draw(f2, "RGBA")
    burst(d, 176, 94, 13)
    return [(f1, "Exploding bolt, 1: a red circle shows where it will land, a second before it does."),
            (f2, "2: it bursts. The Lasta steered out of the circle in time.")]


def volley_frame(ship):
    fr = space(2)
    ox, oy = 62, 46  # the nose of the Kizaru ship; the rest of it is off the left edge
    fr.alpha_composite(ship, (ox - ship.width + 1, oy - ship.height // 2))
    lasta = sprite("assets/art/ship_battle/lasta.png").rotate(-13, resample=Image.NEAREST, expand=True)
    lx, ly = ox + 98 * math.cos(0.225), oy + 98 * math.sin(0.225)
    fr.alpha_composite(lasta, (round(lx) - lasta.width // 2, round(ly) - lasta.height // 2))
    d = ImageDraw.Draw(fr, "RGBA")
    for a in (-0.9, -0.45, 0.0, 0.45, 0.9):
        end = (ox + 190 * math.cos(a), oy + 190 * math.sin(a))
        dotted(d, [(ox + 2, oy), end], CREAM + (210,), 3)
        gold_bolt(d, ox + 50 * math.cos(a), oy + 50 * math.sin(a), a, length=12)
    return fr, "Volley: five bolts in a fan. The gaps widen with distance; far enough out, the Lasta fits in one."


def turn_frame(ship):
    fr = space(3)
    fr.alpha_composite(ship, (2, 2))
    lasta = sprite("assets/art/ship_battle/lasta.png")
    fr.alpha_composite(lasta, (44, 76))
    d = ImageDraw.Draw(fr, "RGBA")
    dotted(d, [(118, 32), (188, 42), (122, 94)], WARN + (230,), 2)
    d.ellipse((185, 39, 191, 45), outline=WARN + (255,))
    gold_bolt(d, 160, 37, math.atan2(12, 66))
    return fr, ("Turning bolt: the dotted line shows its path, with one bend. Get off the second leg "
                "before it turns.")


def hook_frames(ship):
    lh = lasta_hook()
    f1 = space(4)
    f1.alpha_composite(ship, (76, 2))
    f1.alpha_composite(lh, (20, 70))
    d = ImageDraw.Draw(f1, "RGBA")
    chain(d, (74, 74), (128, 38))
    hook_shape(d, 128, 38)
    for p in ((132, 34), (124, 33), (135, 37)):
        d.point(p, fill=GLOW_HOT + (255,))
    f2 = space(4)
    f2.alpha_composite(ship, (66, 8))
    f2.alpha_composite(lh, (40, 72))
    d = ImageDraw.Draw(f2, "RGBA")
    chain(d, (94, 76), (112, 44))
    hook_shape(d, 112, 44)
    for x, y in ((64, 64), (76, 68), (86, 60)):  # TNT going up from the port launchers
        tnt(d, x, y)
        dotted(d, [(x + 1, y + 10), (x + 1, y + 4)], CREAM + (180,), 2)
    burst(d, 140, 30, 7)
    burst(d, 100, 26, 6)
    d.rectangle((6, 6, 50, 10), fill=(0, 0, 0, 120), outline=CREAM + (255,))
    d.rectangle((7, 7, 30, 9), fill=GOLD + (255,))
    d.text((54, 3), "4 s", font=ImageFont.load_default(), fill=CREAM)
    return [(f1, "Hook, 1: the Lasta fires the Turtles' hook from her port side. It bites into the "
                 "Kizaru hull."),
            (f2, "2: held on the chain for about 4 seconds (the bar runs down), he cannot turn away, "
                 "and the Lasta's broadsides land.")]


def deck_scene():
    """Pumpoo's crew fitting the hook on the Lasta's port rail, after the boarding fight.
    The deck is drawn at half size and shown at 2x in the game, so here the deck is at 4x and the
    sprites at 2x: the same proportions, twice as big."""
    deck, _ = ship_art.top_deck(apron=False)
    crop = deck.crop((150, 18, 150 + FW // 2, 18 + FH // 2)).convert("RGBA")
    d = ImageDraw.Draw(crop)
    d.rectangle((36, 9, 44, 15), fill=STEEL, outline=INK)  # the launcher, bolted to the rail
    d.line((40, 9, 40, 5), fill=IRON, width=2)
    d.arc((37, 2, 43, 7), 180, 360, fill=STEEL)
    for i in range(10):  # chain coil on the deck
        a = i * 0.7
        d.point((round(58 + 4 * math.cos(a)), round(30 + 2 * math.sin(a))),
                fill=(150, 150, 162) if i % 2 else (92, 92, 104))
    ship_art.crate(d, 16, 28, 9, 7)  # the crate the launcher came in
    fr = crop.resize((FW * FS, FH * FS), Image.NEAREST)
    big = lambda img: img.resize((img.width * 2, img.height * 2), Image.NEAREST)
    t = lambda name: big(sprite(f"assets/art/turtles/{name}.png"))
    place(fr, t("fidger"), 120, 128)
    place(fr, t("carrotnose"), 206, 130)
    place(fr, t("pumpoo"), 64, 220)
    place(fr, t("sandro_paint"), 300, 166)
    place(fr, big(party()["mc"]), 186, 226)
    return fr, ('After the boarding fight, Pumpoo\'s crew bolts their hook to the Lasta\'s port rail '
                '(deck at 4x, people at 2x). Pumpoo: "Try not to hook a moon."')


def ending_scene():
    """The damaged Kizaru ship down on the Smokva pad (assets/art/smokva/outside.png, shown at 2x).
    Dvornik walks down in full parade armor (variant A) and brushes a speck of soot off his cape;
    the squad takes the armor only after the ground fight."""
    src = sprite("assets/art/smokva/outside.png").crop((0, 92, FW, 92 + FH))
    src.alpha_composite(damaged(kizaru_c()), (14, 50))
    d = ImageDraw.Draw(src, "RGBA")
    for x, y, r in ((60, 52, 5), (68, 44, 4), (76, 36, 3), (44, 58, 4)):
        d.ellipse((x - r, y - r, x + r, y + r), fill=SMOKE + (170,))
    fr = src.resize((FW * FS, FH * FS), Image.NEAREST)
    dv = dvornik_a()
    place(fr, dv, 300, 166)
    ImageDraw.Draw(fr).point((291, 152), fill=SMOKE)  # the soot speck on his cape
    inset = dv.resize((24 * 3, 36 * 3), Image.NEAREST)
    od = ImageDraw.Draw(fr)
    ix = FW * FS - 72 - 8
    od.rectangle((ix - 2, 6, ix + 72 + 2, 6 + 108 + 4), fill=(24, 20, 46), outline=CREAM)
    fr.alpha_composite(inset, (ix, 8))
    od.rectangle((ix + 8, 8 + 66, ix + 10, 8 + 68), fill=SMOKE)  # the speck, at 3x
    od.line((ix + 4, 8 + 62, ix + 7, 8 + 70), fill=WHITE)  # his glove brushing it off
    return fr, ("The end of the air battle: the Kizaru ship comes down on the Smokva pad, too long for it, "
                "nose over the edge. Dvornik walks down in full parade armor and brushes a speck of soot "
                "off his cape. Inset: him at 3x.")


# ---------- the sheet ----------

BG = (40, 34, 58, 255)
PANEL = (24, 20, 46)
SW = 1670
COL = 540
SCALE = 3

SHIPS = [
    (kizaru_a, "KIZARU SHIP  A: the bolt",
     "A thin gold hull shaped like a crossbow bolt, a gold arrowhead nose, navy fletching fins at "
     "the tail and a navy pennant like his cape. The crossbow's arms sweep back from the bow, the "
     "string runs to the middle of the hull. 120x56."),
    (kizaru_b, "KIZARU SHIP  B: the lance",
     "A long gold hull with two navy wings swept back from the middle like a cape over the "
     "shoulders. A crossbow turret on the bow with a lavender bolt loaded; the cockpit sits further "
     "back. 120x56."),
    (kizaru_c, "KIZARU SHIP  C: the parade ship (picked)",
     "A wider gold hull with a navy and white crest down the spine, like his helmet crest, two "
     "round gold engine pods like pauldrons, a broad navy cape fin behind, and the crossbow's arms "
     "swept forward past the nose. 120x60. Picked: this is the battle sprite."),
]


def framed(sheet, d, img, x, y, cap):
    sheet.alpha_composite(img.resize((img.width * FS, img.height * FS), Image.NEAREST)
                          if img.width == FW else img, (x, y))
    d.rectangle((x - 1, y - 1, x + FW * FS, y + FH * FS), outline=INK)
    return notes(d, [cap], x, y + FH * FS + 5, FW * FS)


def build():
    sheet = Image.new("RGBA", (SW, 1300), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 8), "THE KIZARU AIR BATTLE OVER SMOKVA", font=TITLE_FONT, fill=CREAM)
    txt(d, (14, 32), "Dvornik's ship against the Lasta. Navy and gold like his parade armor (variant A): mirror-gold "
        "plating, navy fins like his cape, a hull like a crossbow bolt. Top view, nose right, as in the other "
        "ship battles. The user picked C (120x60), the biggest ship in the battles.", CREAM)
    txt(d, (14, 46), "Ships at 3x with the battle size beside them; sketches at 2x on space with the dust current.",
        CREAM)

    top = 70
    bottom = top
    for i, (make, name, note) in enumerate(SHIPS):
        x = 14 + i * COL
        tag(d, x, top, name)
        img = make()
        big = img.resize((img.width * SCALE, img.height * SCALE), Image.NEAREST)
        d.rectangle((x, top + 18, x + big.width, top + 18 + big.height), fill=PANEL)
        sheet.alpha_composite(big, (x, top + 18))
        sheet.alpha_composite(img, (x + big.width + 8, top + 18 + big.height - img.height))
        bottom = max(bottom, notes(d, [note], x, top + 24 + big.height, COL - 40))

    top = bottom + 18
    d.line((14, top - 9, SW - 14, top - 9), fill=(52, 46, 72))
    tag(d, 14, top, "THE LASTA WITH THE TURTLES' HOOK")
    lh = lasta_hook()
    big = lh.resize((lh.width * SCALE, lh.height * SCALE), Image.NEAREST)
    d.rectangle((14, top + 18, 14 + big.width, top + 18 + big.height), fill=PANEL)
    sheet.alpha_composite(big, (14, top + 18))
    sheet.alpha_composite(lh, (14 + big.width + 8, top + 18 + big.height - lh.height))
    low = notes(d, ["The hook launcher from the Turtles' ship, bolted to her port (top) side ahead of the "
                    "three TNT launchers, with the chain coiled behind it."], 14, top + 24 + big.height, 300)

    x = 360
    tag(d, x, top, "SIZE AT THE SAME SCALE (3x)")
    row = [(lh, "Lasta 72x40"), (sprite("assets/art/ship_battle/hacker_ship.png"), "hacker ship 74x44"),
           (sprite("assets/art/ship_battle/parrot_ship.png"), "Parrots 56x44"), (kizaru_c(), "Kizaru C 120x60")]
    sh = 64
    strip = Image.new("RGBA", (sum(r.width for r, _ in row) + 16 * (len(row) + 1), sh), SPACE + (255,))
    sx, xs = 16, []
    for r, _ in row:
        strip.alpha_composite(r, (sx, sh - 2 - r.height))
        xs.append(sx)
        sx += r.width + 16
    sheet.alpha_composite(strip.resize((strip.width * 3, sh * 3), Image.NEAREST), (x, top + 18))
    for sx, (_, name) in zip(xs, row):
        txt(d, (x + sx * 3, top + 24 + sh * 3), name, CREAM)
    low = max(low, top + 40 + sh * 3)

    top = low + 14
    d.line((14, top - 9, SW - 14, top - 9), fill=(52, 46, 72))
    tag(d, 14, top, "KIZARU ATTACKS (ship C)")
    a = kizaru_c()
    frames = explode_frames(a) + [volley_frame(a), turn_frame(a)]
    gap = (SW - 28 - 4 * FW * FS) // 3
    for k, (fr, cap) in enumerate(frames):
        low = max(low, framed(sheet, d, fr, 14 + k * (FW * FS + gap), top + 18, cap))

    top = low + 14
    d.line((14, top - 9, SW - 14, top - 9), fill=(52, 46, 72))
    tag(d, 14, top, "THE HOOK")
    tag(d, 14 + 2 * (FW * FS + gap), top, "FITTING THE HOOK")
    tag(d, 14 + 3 * (FW * FS + gap), top, "THE END")
    frames = hook_frames(a) + [deck_scene(), ending_scene()]
    for k, (fr, cap) in enumerate(frames):
        low = max(low, framed(sheet, d, fr, 14 + k * (FW * FS + gap), top + 18, cap))
    return sheet.crop((0, 0, SW, low + 10))


SPRITE_OUT = ROOT / "assets/art/ship_battle/kizaru_ship.png"


def main():
    kizaru_c().save(SPRITE_OUT)
    print(SPRITE_OUT.relative_to(ROOT))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    build().convert("RGB").save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
