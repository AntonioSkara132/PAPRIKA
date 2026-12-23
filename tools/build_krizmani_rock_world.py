"""Builds the map of the rock where the Lasta puts down after the Dust Coyotes' raid and the
Krizmani ambush the Lastans (KrizmaniRockWorld): maps/krizmani_rock.tmj, krizmani_rock_terrain.tsj,
krizmani_rock_objects.tsj and the art in assets/art/krizmani_rock/.

One area, "rock", at 1x (the size people are drawn at), in Rock 77's look and with its drawing
helpers (tools/create_rock77_concept.py): a small bare Republic rock in space. The Lasta stands
on her pad in the west (a scenery sprite, create_bavarin_concept.lasta). East of the pad lies a
shallow dusty basin ringed with boulders and crystal clusters the Krizmani hide among; a
Republic survey beacon stands on the east rim and old scrap lies in the south. Between the pad
and the basin, a ring of flat stones round a fire pit: the Lastans' camp while Veki patches the
Lasta (the fire itself is the world's). Bootprints cross the basin's dust: the Krizmani's own.

Markers, in the area's pixels (build_flagship_world.build_map puts them on open ground and fails
the build if one is not):
- rock_mc_at, rock_donat_at, rock_opto_at: the party at the Lasta's ramp; rock_veki_at: Veki
  at her engine;
- rock_fire_at: the camp's fire; rock_seat_mc_at, rock_seat_donat_at, rock_seat_opto_at: the
  stones the three sit on (and where a try at the fight starts);
- rock_greblo_at, rock_k1_at .. rock_k5_at: where Greblo and five of his Krizmani start, all
  round the camp (north, behind the Lasta, south-west, south, south-east, east), out among the
  boulders; they creep in towards the fire from there;
- the memorial east of the fire (tools/create_rock_monument_concept.py): the Old Republic's
  monument to the Senate's last stand at the Fall, taken over by the New Republic. A stele in
  the middle, six plinths in an arc round it: Senator Mira, an empty one, Senator Kristof
  (Opto's father), a stone Krizman, an empty one, Senator Ivo;
- rock_statue_2_at, rock_statue_5_at: the tops of the two empty plinths. Two living Krizmani
  stand on them as stone Krizmani (the world puts them there); those plinths are open ground;
- rock_look_stele_at, rock_look_kristof_at, rock_look_mira_at, rock_look_ivo_at,
  rock_look_krizman_at: in front of each, where the player looks at it;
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
FIRE = (300, 352)
# The memorial: the stele (x, foot), and the plinths, (x, foot), in an arc round it; the statue
# on each (a sprite under assets/art/), or None for the two the Krizmani stand on.
STELE = (446, 350)
PLINTHS = [((330, 282), "krizmani_rock/monument/mira.png"), ((374, 292), None),
           ((414, 314), "krizmani_rock/monument/kristof.png"), ((414, 394), "krizmani/crossbow_stone.png"),
           ((374, 416), None), ((330, 428), "krizmani_rock/monument/ivo.png")]
LOOKS = {"mira": 0, "kristof": 2, "krizman": 3, "ivo": 5}
ART = ROOT / "assets/art"
SEATS = {"mc": (276, 346), "donat": (324, 344), "opto": (300, 372)}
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
    r77.path(d, [(236, 300), (280, 290), (316, 276)], 16, color=(138, 124, 114), edge=(106, 94, 92), seed=4)
    # The Lasta's pad, where Veki set her down; the basin of dust.
    cx, cy, rx, ry = LASTA_PAD
    r77.smooth_oval(img, cx, cy, rx, ry, r77.PADC, 2, edge=r77.ROCK_DEEP)
    d.ellipse((cx - rx + 10, cy - ry + 6, cx + rx - 10, cy + ry - 6), outline=r77.PAD_LINE)
    r77.smooth_oval(img, *BASIN, r77.DUST, 9, edge=r77.ROCK_DARK)
    # Small craters on the rest of the rock.
    for x, y, rad, seed in ((640, 400, 22, 31), (300, 120, 18, 32), (560, 470, 16, 33), (250, 440, 14, 34), (700, 200, 12, 35)):
        r77.crater(img, x, y, rad, seed, deep=rad > 15)
    # The bootprints, pressed into the basin's dust: two by two, fresh.
    for i, (x, y) in enumerate(TRACKS):
        for side in (-3, 3):
            px, py = x + (i % 2) * 4, y + side
            d.ellipse((px - 2, py - 1, px + 2, py + 1), fill=(112, 98, 92))
    # The camp: a ring of flat stones (sat on, so walked over) round a dark fire pit.
    fx, fy = FIRE
    d.ellipse((fx - 9, fy - 5, fx + 9, fy + 5), fill=(52, 44, 48))
    d.ellipse((fx - 6, fy - 3, fx + 6, fy + 3), fill=(36, 30, 34))
    for k in range(8):
        a = k / 8 * math.tau
        x, y = fx + math.cos(a) * 12, fy + math.sin(a) * 7
        d.ellipse((x - 3, y - 2, x + 3, y + 2), fill=r77.ROCK_DARK, outline=(70, 62, 66))
    for x, y in SEATS.values():
        d.ellipse((x - 7, y - 2, x + 7, y + 4), fill=(70, 62, 66))
        d.ellipse((x - 6, y - 3, x + 6, y + 2), fill=r77.ROCK_LIGHT)
    return img, mask


def plinth_sprite():
    """A low square stone plinth, its top face and its front, worn at the edges."""
    img = Image.new("RGBA", (18, 11), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 3, 17, 10), fill=r77.ROCK_DARK, outline=r77.INK)
    d.rectangle((0, 0, 17, 4), fill=r77.ROCK_LIGHT, outline=r77.INK)
    d.line((2, 7, 15, 7), fill=r77.ROCK_DEEP)
    d.point((4, 5), fill=r77.ROCK)
    return img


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
    ring = [(330, 190, 15, 1), (392, 166, 13, 2), (470, 158, 17, 3), (602, 196, 14, 5), (624, 300, 16, 6),
            (588, 370, 13, 7), (500, 392, 17, 8), (458, 410, 13, 9), (338, 358, 12, 10), (250, 210, 12, 11),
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
    # The memorial: the stele, stone plinths round it, and statues on four of them.
    stele = Image.open(ART / "krizmani_rock/monument/stele.png").convert("RGBA")
    prop(stele, STELE[0] - stele.width // 2, STELE[1], (STELE[0] - 13, STELE[1] - 8, STELE[0] + 13, STELE[1]))
    for (px, foot), kind in PLINTHS:
        plinth = plinth_sprite()
        top = plinth.height - 6
        if kind:
            statue = Image.open(ART / kind).convert("RGBA")
            both = Image.new("RGBA", (plinth.width, plinth.height + statue.height - 4), (0, 0, 0, 0))
            both.alpha_composite(statue, ((plinth.width - statue.width) // 2, 0))
            both.alpha_composite(plinth, (0, both.height - plinth.height))
            plinth = both
        # The two empty ones stay open ground: a Krizman stands on each (rock_statue_N_at, its top).
        prop(plinth, px - plinth.width // 2, foot, (px - 8, foot - 6, px + 8, foot) if kind else (-9, -9, -9, -9))
    walk = Image.composite(walk, Image.new("L", (W, H), 0), mask)
    points = {
        "rock_mc_at": (226, 318), "rock_donat_at": (210, 336), "rock_opto_at": (240, 338),
        "rock_veki_at": (104, 330), "rock_fire_at": FIRE,
        "rock_seat_mc_at": (SEATS["mc"][0], SEATS["mc"][1] + 2), "rock_seat_donat_at": (SEATS["donat"][0], SEATS["donat"][1] + 2),
        "rock_seat_opto_at": (SEATS["opto"][0], SEATS["opto"][1] + 2),
        "rock_greblo_at": (540, 280),
        "rock_k1_at": (300, 165), "rock_k2_at": (90, 240), "rock_k3_at": (140, 420), "rock_k4_at": (250, 462),
        "rock_k5_at": (470, 450),
    }
    for i, ((px, foot), kind) in enumerate(PLINTHS):
        if kind is None:
            points["rock_statue_%d_at" % (i + 1)] = (px, foot - 5)
    for key, i in LOOKS.items():
        px, foot = PLINTHS[i][0]
        points["rock_look_%s_at" % key] = (px - 14, foot + 6)
    points["rock_look_stele_at"] = (STELE[0] - 20, STELE[1] + 6)
    return bf.Area(img, walk, points, scenery)


AREAS = {"rock": area}


def main():
    bf.build_map(AREAS, ASSETS, "krizmani_rock")


if __name__ == "__main__":
    main()
