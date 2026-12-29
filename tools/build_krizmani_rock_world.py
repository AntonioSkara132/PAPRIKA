"""Builds the map of the rock where the Lasta puts down after the Dust Coyotes' raid and the
Krizmani ambush the Lastans (KrizmaniRockWorld): maps/krizmani_rock.tmj, krizmani_rock_terrain.tsj,
krizmani_rock_objects.tsj and the art in assets/art/krizmani_rock/.

One area, "rock", at 1x (the size people are drawn at), in Rock 77's look and with its drawing
helpers (tools/create_rock77_concept.py): a small bare Republic rock in space. The Lasta stands
on her pad in the west (a scenery sprite, create_bavarin_concept.lasta). East of the pad lies a
shallow dusty basin ringed with boulders and crystal clusters the Krizmani hide among; a
Republic survey beacon stands on the east rim and old scrap lies in the south. Bootprints cross
the basin's dust: the Krizmani's own.

North of the pad, the Old Republic's memorial to the Senate's last stand at the Fall, kept by the
New Republic, which cherishes the Old Republic, and answered by those who remember its crimes (sprites: tools/create_rock_monument_concept.py). The Senate's Way, a
cracked flagstone road, climbs from the pad between statues set where they were put, not in a
row: the stele at its foot, Senator Mira, Senator Ivo toppled off his plinth, his head broken
off, and the three plinths the living Krizmani stand on as stone Krizmani. It ends in a round paved
plaza ringed by columns (two standing, two broken, one fallen in drums) round the Senate's
Flame, a great stone brazier, cold for years and stacked with fresh dry wood. The Old
Republic's stone star stands over it on a tall pedestal, Senators Kristof and Lada either side
of it; three stone benches face it: the Lastans' camp (the
flame itself is the world's).

Markers, in the area's pixels (build_flagship_world.build_map puts them on open ground and fails
the build if one is not):
- rock_mc_at, rock_donat_at, rock_opto_at: the party at the Lasta's ramp; rock_veki_at: Veki
  at her engine;
- rock_fire_at: just in front of the brazier (the world draws the flame over its bowl);
  rock_seat_mc_at, rock_seat_donat_at, rock_seat_opto_at: the benches the three sit on (and
  where a try at the fight starts);
- rock_greblo_at, rock_k1_at .. rock_k4_at: where Greblo and four of his Krizmani start, all
  round the plaza (north, west, behind the Lasta, south-east, east), out among the boulders;
  they creep in towards the fire from there;
- rock_statue_2_at, rock_statue_3_at, rock_statue_4_at: the tops of the three plinths by the
  Way that living Krizmani stand on as stone Krizmani (the world puts them there; there is no
  Krizman in real stone); those plinths are open ground;
- rock_look_<key>_at: in front of what the player looks at (the stele, Mira, Kristof, Lada,
  Ivo, the stone Krizman on plinth 3);
- rock_rect_origin / rock_rect_end.
Run with --debug to write /dev/shm/krizmani_rock_map.png.
"""
from __future__ import annotations

import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_flagship_world as bf  # noqa: E402
import create_rock77_concept as r77  # noqa: E402
from create_otpornik_concept import blob  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets/art/krizmani_rock"

W, H = 760, 540
CX, CY = 380, 272
LASTA_PAD = (150, 300, 104, 58)
BASIN = (450, 272, 160, 100)
LASTA_AT = (70, 318)          # the sprite's left and foot
# The plaza (centre, radii), the brazier's foot (its middle), the fire's marker in front of it.
PLAZA = (360, 138, 60, 38)
BRAZIER = (360, 128)
FIRE = (360, 140)
SEATS = {"mc": (332, 156), "donat": (388, 156), "opto": (360, 170)}
# The Senate's Way, from the pad up to the plaza.
WAY = [(262, 304), (274, 270), (292, 240), (314, 210), (340, 182)]
STELE = (300, 298)
# The statues by the Way and round the plaza: (x, foot), the sprite under assets/art/ (None: a
# plinth a living Krizman stands on), the plinth's height, the look's key.
STATUES = [((244, 258), "krizmani_rock/monument/mira.png", 11, "mira"),
           ((330, 262), None, 11, ""),
           ((342, 232), None, 11, ""),
           ((298, 186), None, 11, ""),
           ((360, 104), "krizmani_rock/monument/star.png", 36, "star"),
           ((326, 112), "krizmani_rock/monument/kristof.png", 11, "kristof"),
           ((394, 112), "krizmani_rock/monument/lada.png", 11, "lada")]
IVO = (260, 214)               # his broken plinth; he lies below it
COLUMNS = [((304, 126), "column"), ((304, 154), "column_broken"), ((416, 154), "column_broken"), ((416, 126), "column")]
FALLEN_COLUMN = (446, 176)
MONUMENT = ROOT / "assets/art/krizmani_rock/monument"
ART = ROOT / "assets/art"
PAVE = (150, 140, 134)
PAVE_LIGHT = (168, 158, 150)
MORTAR = (112, 102, 100)
PAVE_EDGE = (86, 78, 80)
TRACKS = [(318, 268), (338, 262), (356, 270), (376, 262), (396, 270), (416, 262), (436, 270), (456, 262),
          (476, 252), (496, 244), (516, 232), (532, 222)]


def rock_poly():
    pts = []
    for i in range(120):
        a = i / 120 * math.tau
        c, s = math.cos(a), math.sin(a)
        k = (abs(c) ** 3 + abs(s) ** 3) ** (-1 / 3)
        r = 1 + .05 * math.sin(a * 4 + 2) + .04 * math.sin(a * 7 + 1) + .02 * math.sin(a * 13)
        pts.append((CX + c * k * 344 * r, CY + s * k * 226 * r))
    return pts


def ground(poly):
    rng = random.Random(1212)
    img = Image.new("RGBA", (W, H), r77.SPACE + (255,))
    r77.starfield(img, rng, 300)
    d = ImageDraw.Draw(img)
    d.polygon([(x, y + 16) for x, y in poly], fill=r77.ROCK_DEEP)
    for k in range(14, -1, -4):
        d.polygon([(x, y + k) for x, y in poly], fill=r77.shade(r77.CLIFF, -k // 2))
    d.polygon(poly, fill=r77.ROCK_DARK)
    d.polygon([(CX + (x - CX) * .985, CY + 1 + (y - CY) * .98) for x, y in poly], fill=r77.ROCK)
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(lay)
    for _ in range(2600):
        x, y = rng.randint(30, W - 30), rng.randint(40, H - 40)
        ld.point((x, y), fill=rng.choice((r77.ROCK_LIGHT, r77.ROCK_DARK, r77.DUST, (110, 98, 96), (134, 120, 114))) + (255,))
    for _ in range(46):
        x, y = rng.randint(30, W - 30), rng.randint(40, H - 40)
        rx, ry = rng.randint(5, 20), rng.randint(2, 7)
        ld.ellipse((x - rx, y - ry, x + rx, y + ry), fill=rng.choice(((130, 118, 112, 120), (112, 100, 98, 120), (140, 98, 72, 70))))
    img.paste(lay, (0, 0), Image.composite(lay.getchannel("A"), Image.new("L", (W, H), 0), mask))
    d = ImageDraw.Draw(img)
    # The Lasta's pad, where Veki set her down; the basin of dust.
    cx, cy, rx, ry = LASTA_PAD
    r77.smooth_oval(img, cx, cy, rx, ry, r77.PADC, 2, edge=r77.ROCK_DEEP)
    d.ellipse((cx - rx + 10, cy - ry + 6, cx + rx - 10, cy + ry - 6), outline=r77.PAD_LINE)
    r77.smooth_oval(img, *BASIN, r77.DUST, 9, edge=r77.ROCK_DARK)
    # Small craters on the rest of the rock.
    for x, y, rad, seed in ((640, 400, 22, 31), (196, 126, 16, 32), (560, 470, 16, 33), (250, 440, 14, 34), (700, 200, 12, 35)):
        r77.crater(img, x, y, rad, seed, deep=rad > 15)
    # The bootprints, pressed into the basin's dust: two by two, fresh.
    for i, (x, y) in enumerate(TRACKS):
        for side in (-3, 3):
            px, py = x + (i % 2) * 4, y + side
            d.ellipse((px - 2, py - 1, px + 2, py + 1), fill=(112, 98, 92))
    # The memorial's stone: the Way and the plaza.
    paving(img, rng)
    return img, mask


def paving(img, rng):
    """The Senate's Way and the plaza in flagstones: worn, cracked, some gone to dust."""
    d = ImageDraw.Draw(img)
    # the Way: a band of slabs along the line, edged, the joints across it staggered
    for (x0, y0), (x1, y1) in zip(WAY, WAY[1:]):
        d.line((x0, y0, x1, y1), fill=PAVE_EDGE, width=24)
    for x, y in WAY:
        d.ellipse((x - 11, y - 11, x + 11, y + 11), fill=PAVE_EDGE)
    for (x0, y0), (x1, y1) in zip(WAY, WAY[1:]):
        d.line((x0, y0, x1, y1), fill=PAVE, width=19)
    for x, y in WAY:
        d.ellipse((x - 9, y - 9, x + 9, y + 9), fill=PAVE)
    k = 0
    for (x0, y0), (x1, y1) in zip(WAY, WAY[1:]):
        length = math.hypot(x1 - x0, y1 - y0)
        ux, uy = (x1 - x0) / length, (y1 - y0) / length
        px, py = -uy, ux
        t = 0.0
        while t < length:
            cx, cy = x0 + ux * t, y0 + uy * t
            d.line((cx - px * 9, cy - py * 9, cx + px * 9, cy + py * 9), fill=MORTAR)
            off = 3 if k % 2 else -3
            d.line((cx + px * off, cy + py * off, cx + px * off + ux * 7, cy + py * off + uy * 7), fill=MORTAR)
            if rng.random() < .22:
                d.point((cx + px * rng.randint(-6, 6) + ux * 3, cy + py * rng.randint(-6, 6) + uy * 3), fill=PAVE_LIGHT)
            if rng.random() < .12:      # a slab gone: dust in its place
                d.ellipse((cx - 5, cy - 3, cx + 4, cy + 3), fill=r77.DUST)
            t += 7.0
            k += 1
    # the plaza: a paved oval with a ring of darker kerb, slabs in courses round the brazier
    cx, cy, rx, ry = PLAZA
    d.ellipse((cx - rx - 3, cy - ry - 3, cx + rx + 3, cy + ry + 3), fill=PAVE_EDGE)
    d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=PAVE)
    for ring in range(1, 5):
        f = ring / 5
        d.ellipse((cx - rx * f, cy - ry * f, cx + rx * f, cy + ry * f), outline=MORTAR)
    for k in range(16):
        a = k / 16 * math.tau
        d.line((cx + math.cos(a) * rx * .2, cy + math.sin(a) * ry * .2, cx + math.cos(a) * rx, cy + math.sin(a) * ry), fill=MORTAR)
    for _ in range(40):
        a, f = rng.uniform(0, math.tau), rng.uniform(.25, .95)
        d.point((cx + math.cos(a) * rx * f, cy + math.sin(a) * ry * f), fill=PAVE_LIGHT)
    # dust blown over the stone, and cracks
    for x, y, w, h in ((396, 160, 14, 5), (318, 150, 10, 4), (370, 172, 8, 3), (300, 248, 9, 4), (324, 196, 7, 3)):
        d.ellipse((x - w, y - h, x + w, y + h), fill=r77.DUST)
    for pts in (((340, 128), (346, 134), (344, 142)), ((392, 134), (386, 140), (388, 148)), ((282, 262), (288, 266), (286, 274))):
        d.line(pts, fill=PAVE_EDGE)
    # the benches round the fire, low stone slabs (sat on, so walked over)
    for x, y in SEATS.values():
        d.rectangle((x - 9, y - 2, x + 9, y + 4), fill=PAVE_EDGE)
        d.rectangle((x - 9, y - 4, x + 9, y + 1), fill=PAVE_LIGHT, outline=MORTAR)
    # rubble beside the Way
    for _ in range(26):
        i = rng.randrange(len(WAY) - 1)
        (x0, y0), (x1, y1) = WAY[i], WAY[i + 1]
        t = rng.random()
        side = rng.choice((-1, 1))
        x, y = x0 + (x1 - x0) * t + side * rng.randint(13, 22), y0 + (y1 - y0) * t + rng.randint(-3, 3)
        d.rectangle((x, y, x + rng.randint(1, 3), y + rng.randint(1, 2)), fill=rng.choice((PAVE, PAVE_EDGE, PAVE_LIGHT)))


def plinth_sprite(h=11):
    """A square stone plinth, its top face and its front, worn at the edges."""
    img = Image.new("RGBA", (18, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 3, 17, h - 1), fill=r77.ROCK_DARK, outline=r77.INK)
    d.rectangle((0, 0, 17, 4), fill=r77.ROCK_LIGHT, outline=r77.INK)
    d.line((2, h - 4, 15, h - 4), fill=r77.ROCK_DEEP)
    d.point((4, 5), fill=r77.ROCK)
    return img


def monument(name):
    return Image.open(MONUMENT / f"{name}.png").convert("RGBA")


def area() -> bf.Area:
    poly = rock_poly()
    img, mask = ground(poly)
    walk = Image.new("L", (W, H), 0)
    ImageDraw.Draw(walk).polygon([(CX + (x - CX) * .95, CY + (y - CY) * .93) for x, y in poly], fill=255)
    wd = ImageDraw.Draw(walk)
    scenery = []

    def prop(sprite, x, foot, block=None):
        """A sprite with its left at x and its feet at foot; `block` is its footprint box, or a
        band at its foot by default."""
        scenery.append((foot, x, sprite))
        bx0, by0, bx1, by1 = block or (x + 3, foot - min(12, sprite.height // 3), x + sprite.width - 3, foot)
        wd.rectangle((bx0, by0, bx1, by1), fill=0)
        shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(shadow).ellipse((x + 2, foot - 3, x + sprite.width - 2, foot + 3), fill=(20, 12, 24, 90))
        img.alpha_composite(shadow)

    lasta = r77.lasta()
    prop(lasta, LASTA_AT[0], LASTA_AT[1], (LASTA_AT[0] + 14, LASTA_AT[1] - 34, LASTA_AT[0] + lasta.width - 14, LASTA_AT[1]))
    # The boulders and crystals round the basin: cover, with gaps to walk through.
    ring = [(232, 156, 13, 1), (478, 96, 13, 2), (470, 158, 17, 3), (602, 196, 14, 5), (624, 300, 16, 6),
            (588, 370, 13, 7), (500, 392, 17, 8), (458, 410, 13, 9), (338, 358, 12, 10), (206, 204, 12, 11),
            (680, 352, 13, 12), (210, 400, 15, 13), (520, 120, 12, 14)]
    for x, y, rad, seed in ring:
        b = r77.boulder(seed + 40, rad)
        prop(b, x - b.width // 2, y)
    for x, y, seed in ((552, 160, 4), (640, 252, 5), (300, 404, 6), (440, 440, 7)):
        c = r77.crystals(seed, n=4, size=22)
        prop(c, x - c.width // 2, y, (x - 14, y - 10, x + 14, y))
    beacon = r77.beacon()
    prop(beacon, 676, 262, (690, 248, 722, 262))
    scrap = r77.scrap_heap(21)
    prop(scrap, 330, 462)
    # The memorial: the stele at the Way's foot, the statues by it, the plaza's columns and the
    # Senate's Flame, Kristof behind it.
    stele = monument("stele")
    prop(stele, STELE[0] - stele.width // 2, STELE[1], (STELE[0] - 13, STELE[1] - 8, STELE[0] + 13, STELE[1]))
    for (px, foot), kind, high, _key in STATUES:
        plinth = plinth_sprite(high)
        if _key == "star":          # the New Republic's triangle on the Old Republic's pedestal
            pd = ImageDraw.Draw(plinth)
            pd.polygon([(5, 16), (9, 9), (13, 16)], fill=(246, 200, 64), outline=(178, 128, 34))
        if kind:
            statue = Image.open(ART / kind).convert("RGBA")
            both = Image.new("RGBA", (plinth.width, plinth.height + statue.height - 4), (0, 0, 0, 0))
            both.alpha_composite(statue, ((plinth.width - statue.width) // 2, 0))
            both.alpha_composite(plinth, (0, both.height - plinth.height))
            plinth = both
        # The two empty ones stay open ground: a Krizman stands on each (rock_statue_N_at, its top).
        prop(plinth, px - plinth.width // 2, foot, (px - 8, foot - 6, px + 8, foot) if kind else (-9, -9, -9, -9))
    broken = monument("plinth_broken")
    prop(broken, IVO[0] - broken.width // 2, IVO[1], (IVO[0] - 8, IVO[1] - 6, IVO[0] + 8, IVO[1]))
    ivo = monument("ivo_fallen")
    prop(ivo, IVO[0] - 6, IVO[1] + 15, (IVO[0] - 4, IVO[1] + 6, IVO[0] + ivo.width - 8, IVO[1] + 15))
    for (cx, foot), name in COLUMNS:
        col = monument(name)
        prop(col, cx - col.width // 2, foot, (cx - 6, foot - 5, cx + 6, foot))
    fallen = monument("column_fallen")
    prop(fallen, FALLEN_COLUMN[0] - fallen.width // 2, FALLEN_COLUMN[1])
    brazier = monument("brazier")
    prop(brazier, BRAZIER[0] - brazier.width // 2, BRAZIER[1], (BRAZIER[0] - 22, BRAZIER[1] - 10, BRAZIER[0] + 22, BRAZIER[1]))
    walk = Image.composite(walk, Image.new("L", (W, H), 0), mask)
    points = {
        "rock_mc_at": (226, 318), "rock_donat_at": (210, 336), "rock_opto_at": (240, 338),
        "rock_veki_at": (104, 330), "rock_fire_at": FIRE,
        "rock_seat_mc_at": (SEATS["mc"][0], SEATS["mc"][1] + 2), "rock_seat_donat_at": (SEATS["donat"][0], SEATS["donat"][1] + 2),
        "rock_seat_opto_at": (SEATS["opto"][0], SEATS["opto"][1] + 2),
        "rock_greblo_at": (548, 150),
        "rock_k1_at": (414, 70), "rock_k2_at": (166, 168), "rock_k3_at": (214, 252), "rock_k4_at": (478, 236),
    }
    for i, ((px, foot), kind, _high, _key) in enumerate(STATUES):
        if kind is None:
            points["rock_statue_%d_at" % (i + 1)] = (px, foot - 9)     # his feet on its top face
    looks = {"mira": (262, 262), "krizman": (324, 240), "kristof": (326, 122), "lada": (394, 122), "ivo": (288, 220), "stele": (300, 310)}
    for key, at in looks.items():
        points["rock_look_%s_at" % key] = at
    return bf.Area(img, walk, points, scenery)


AREAS = {"rock": area}


def main():
    bf.build_map(AREAS, ASSETS, "krizmani_rock")


if __name__ == "__main__":
    main()
