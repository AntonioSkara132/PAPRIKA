#!/usr/bin/python3
"""Concept sheets for Skamp, a small independent planet with one packed fishing village
(Škamp is Croatian for langoustine).

Layout of the village, west to east:
- west: a quiet meadow outside the village where Veki puts the Lasta down;
- the middle: the square with the market and the old nettle tree, where the party
  first meets Opto at the langoustine stall;
- north, at the top of a stair lane: Opto's house, where he lives with his foster
  father Dalibor (cellar, kitchen floor, bedroom floor and a roof terrace);
- north-west: the chapel of St Nicholas on the hill;
- south-west: the tavern on the shore, with a terrace on posts over the water;
- south-east: the harbour, with the quay, the net loft, the fish market, piers and the breakwater;
- far east: the bare headland where the Bordeu Kiwis land their ship.
Between the headland and Opto's lane, a row of houses along the upper street has flat
terraces and tiled roofs joined by plank bridges: the rooftop route of the fight.

Upper floors and roofs are separate areas, like the Lasta's floors on Smokva, reached by
stairs, ladders and doors. The second sheet shows how they connect.

Skamp has an autumn look all year: russet grass with mustard patches, oaks and almonds mostly in
red and rust with some orange (olives and cypresses stay deep green), fallen leaves on the streets, roofs and in
the harbour, pumpkins by the doors and on the square, a greyer sea and a warm, low sun from
the west. A little firewood, chimney smoke, a grape tub and figs drying in Opto's yard are
decoration, not a story season.

Writes art/concepts/skamp_concept.png (the village at 1x with labels) and
art/concepts/skamp_concept_levels.png (ground plan, upper levels, a street at 2x and
Opto's house cut through).
"""

from pathlib import Path
import math
import random

from PIL import Image, ImageDraw, ImageFont

from create_otpornik_concept import INK, canvas, sign, shadow, load_sprite, blob, wobble
from create_bavarin_concept import lasta

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/skamp_concept.png"
LEVELS_OUT = ROOT / "art/concepts/skamp_concept_levels.png"
FONT = ImageFont.load_default()

W, H = 1280, 896
FH = 22  # height of one storey on a facade: a person (24 px) stands a little taller
M = 12   # side margin of a house sprite, for outside stairs and ladders

# ---------- palette ----------

STONE = (214, 204, 182)
STONE_LIGHT = (232, 224, 206)
STONE_DARK = (160, 148, 126)
PLASTERS = [(238, 228, 204), (232, 200, 146), (226, 182, 164), (204, 214, 190), (214, 204, 222), (236, 214, 170)]
ROOFS = [((196, 96, 64), (150, 66, 48)), ((212, 124, 72), (168, 88, 54)), ((178, 84, 62), (136, 58, 46)), ((190, 110, 80), (146, 78, 58))]
SHUTTERS = [(70, 130, 100), (66, 108, 160), (140, 96, 60), (96, 150, 150)]
GLASS = (52, 62, 86)
GLASS_LIGHT = (150, 190, 214)
DOOR = (110, 70, 46)
WOOD = (132, 92, 58)
WOOD_LIGHT = (164, 120, 78)
WOOD_DARK = (92, 62, 40)
TERRACE = (224, 216, 198)
TERRACE_LINE = (200, 190, 170)
PAVE = (214, 206, 188)
PAVE_DARK = (184, 174, 156)
PAVE_EDGE = (150, 140, 124)
FLOOR = (168, 158, 140)  # the stone ground between the houses
# The autumn colours follow the reference palette: #762500 dark red-brown, #BB3000 brick red,
# #E16F00 orange, #E99217 mustard, #315D44 muted green, #184A2E deep forest green.
DARK_RED = (118, 37, 0)
BRICK = (187, 48, 0)
ORANGE = (225, 111, 0)
MUSTARD = (233, 146, 23)
GREEN = (49, 93, 68)
FOREST = (24, 74, 46)
MAQUIS = (140, 84, 52)         # russet autumn grass and scrub, duller than the trees so they stand out
MAQUIS_DARK = (106, 56, 32)
MAQUIS_LIGHT = (162, 102, 62)
MAQUIS_FADED = (194, 134, 58)  # mustard patches
MEADOW = (170, 108, 58)        # orange-brown meadow
MEADOW_LIGHT = (192, 128, 66)
ROCK = (198, 194, 182)
ROCK_DARK = (150, 146, 136)
ROCK_LIGHT = (226, 222, 212)
SEA = (64, 110, 146)          # a greyer autumn sea
SEA_DARK = (52, 92, 128)
SHALLOW = (104, 148, 160)
FOAM = (214, 224, 224)
PEBBLE = (206, 200, 186)
NET = (56, 92, 80)
NET_LIGHT = (90, 130, 110)
CORK = (236, 140, 60)
TRAP = (184, 150, 96)
TRAP_DARK = (120, 92, 56)
SKAMPI = (232, 120, 104)
LEAF = GREEN  # evergreen foliage and potted plants
LEAF_DARK = FOREST
LEAF_LIGHT = (78, 126, 92)
OLIVE = GREEN
OLIVE_LIGHT = (84, 130, 100)
BARK = (110, 96, 80)
BOUGAINVILLEA = (206, 62, 140)
CREAM = (238, 228, 204)
GOLD = (236, 192, 56)
ROUTE = (226, 56, 48)
AUTUMN = [BRICK, BRICK, ORANGE, ORANGE, DARK_RED, (206, 70, 10), MUSTARD]  # fallen leaves: mostly red and orange
TREE_COLOURS = [BRICK, BRICK, BRICK, DARK_RED, DARK_RED, ORANGE, ORANGE, MUSTARD]
GRAPE = (96, 50, 96)
PUMPKIN = ORANGE
SMOKE = (232, 232, 238)
WHITE = (240, 238, 230)
KIWI_BROWN = (128, 94, 62)
KIWI_LIGHT = (164, 128, 88)
KIWI_GREEN = (140, 190, 60)


def shade(c, k):
    return tuple(max(0, min(255, v + k)) for v in c[:3])


# ---------- facade pieces ----------

def stone_wall(d, b, base, rng):
    """Cut limestone in courses."""
    x0, y0, x1, y1 = b
    d.rectangle(b, fill=base)
    for row, y in enumerate(range(y0 + 1, y1, 4)):
        off = (row % 2) * 3
        for x in range(x0 + 1 - off, x1, 6):
            d.rectangle((max(x0 + 1, x), y, min(x1 - 1, x + 4), min(y1 - 1, y + 2)),
                        fill=shade(base, rng.choice((-16, -7, 0, 0, 8))))
    d.rectangle(b, outline=INK)


def plaster_wall(d, b, color, rng):
    """Plaster with corner stones and a patch or two where it has fallen off."""
    x0, y0, x1, y1 = b
    d.rectangle(b, fill=color, outline=INK)
    for y in range(y0 + 2, y1 - 1, 5):
        d.rectangle((x0 + 1, y, x0 + 3, y + 2), fill=STONE)
        d.rectangle((x1 - 3, y + 2, x1 - 1, y + 4), fill=STONE)
    for _ in range(rng.randint(0, 2)):
        px, py = rng.randint(x0 + 5, max(x0 + 6, x1 - 10)), rng.randint(y0 + 3, max(y0 + 4, y1 - 8))
        d.rectangle((px, py, px + 5, py + 3), fill=STONE_DARK)
        d.line((px + 1, py + 1, px + 4, py + 1), fill=STONE)


def window(d, x, y, shutter, closed=False, light=False):
    if closed:
        d.rectangle((x, y, x + 6, y + 8), fill=shutter, outline=INK)
        d.line((x + 3, y + 1, x + 3, y + 7), fill=shade(shutter, -40))
        for yy in range(y + 2, y + 8, 2):
            d.line((x + 1, yy, x + 5, yy), fill=shade(shutter, 26))
    else:
        d.rectangle((x - 3, y, x - 1, y + 8), fill=shutter, outline=INK)
        d.rectangle((x + 7, y, x + 9, y + 8), fill=shutter, outline=INK)
        d.rectangle((x, y, x + 6, y + 8), fill=(255, 210, 130) if light else GLASS, outline=INK)
        d.point((x + 2, y + 2), fill=GLASS_LIGHT)
    d.line((x - 1, y + 9, x + 7, y + 9), fill=STONE_LIGHT)


def arched_door(d, x, base, w=9, h=15, color=DOOR):
    d.ellipse((x, base - h - 3, x + w, base - h + 4), fill=color, outline=INK)
    d.rectangle((x, base - h, x + w, base), fill=color, outline=INK)
    d.line((x + 1, base - h, x + w - 1, base - h), fill=color)
    d.point((x + w - 2, base - h // 2), fill=GOLD)


def trap(d, x, y):
    """A langoustine trap (vrša): a small cane barrel with ribs."""
    d.ellipse((x, y, x + 8, y + 5), fill=TRAP, outline=INK)
    for xx in (x + 2, x + 4, x + 6):
        d.line((xx, y + 1, xx, y + 4), fill=TRAP_DARK)
    d.point((x + 1, y + 2), fill=INK)


def trap_stack(d, x, base, n=3):
    for i in range(n):
        trap(d, x + (i % 2) * 4, base - 5 - (i // 2) * 4 - (i % 2))


def net_patch(d, b):
    x0, y0, x1, y1 = b
    d.rectangle(b, fill=NET)
    for k in range(x0 - (y1 - y0), x1, 3):
        d.line((k, y1, k + (y1 - y0), y0), fill=NET_LIGHT)
    d.rectangle(b, outline=INK)
    for x in range(x0 + 1, x1, 4):
        d.point((x, y0), fill=CORK if x % 8 else WHITE)


def flowers(d, x, y, rng, n=14):
    for _ in range(n):
        px, py = x + rng.randint(-5, 5), y + rng.randint(-3, 3)
        d.point((px, py), fill=rng.choice((BOUGAINVILLEA, BOUGAINVILLEA, (236, 120, 180), LEAF)))


def laundry(d, x0, x1, y, rng):
    d.line((x0, y, x1, y), fill=INK)
    for x in range(x0 + 2, x1 - 3, 5):
        if rng.random() < .8:
            d.rectangle((x, y + 1, x + 3, y + 4), fill=rng.choice(((240, 240, 236), (220, 80, 70), (80, 120, 190), (236, 200, 80))))


def pot(d, x, y, flower=False):
    d.rectangle((x, y, x + 3, y + 3), fill=(190, 100, 60), outline=INK)
    d.ellipse((x - 1, y - 4, x + 4, y + 1), fill=LEAF)
    if flower:
        d.point((x + 1, y - 3), fill=(230, 70, 80))


# ---------- houses ----------

def roof_height(kind):
    return {"tile": 18, "gable": 20, "flat": 16}[kind]


def house_height(spec):
    return roof_height(spec["roof"]) + spec["floors"] * FH


def house(spec):
    """A tall narrow village house seen from the front, as all buildings in the game are.

    spec: x, bottom, w, floors, roof ('tile' ridge along the street, 'gable' end to the
    street, 'flat' roof terrace), wall (a plaster colour or 'stone'), roofc, shutter, seed,
    and feat, a set of extras: gallery (wooden balcony on the first floor), balatura
    (outside stone stairs up to a first-floor door, right side), ladder (right side, to the
    roof), stair_left (wooden stairs from the roof down to the street, left side), nets,
    traps, flowers, laundry, arch (a passage through the ground floor), konoba (a wide
    cellar door), awning, walkway (planks laid along a tiled roof).
    Returns the sprite; its left wall is M pixels from the sprite's left edge."""
    rng = random.Random(spec["seed"])
    w, floors, kind = spec["w"], spec["floors"], spec["roof"]
    feat = spec.get("feat", set())
    rh = roof_height(kind)
    top = 10
    hh = top + rh + floors * FH
    img, d = canvas(w + 2 * M, hh + 1)
    x0, x1 = M, M + w - 1
    base = hh
    ft = base - floors * FH  # top of the facade
    wall = spec["wall"]
    color = STONE if wall == "stone" else wall
    if wall == "stone":
        stone_wall(d, (x0, ft, x1, base), STONE, rng)
    else:
        plaster_wall(d, (x0, ft, x1, base), wall, rng)
    shutter = spec.get("shutter", SHUTTERS[0])
    # windows, floor by floor; the ground floor has the door
    for f in range(floors):
        y = base - (f + 1) * FH + 6
        if f == 0:
            if "arch" in feat:
                aw = w - 12
                ax = x0 + 6
                d.ellipse((ax, base - 16, ax + aw, base - 4), fill=(70, 62, 60), outline=INK)
                d.rectangle((ax, base - 10, ax + aw, base), fill=(70, 62, 60), outline=INK)
                d.line((ax + 1, base - 10, ax + aw - 1, base - 10), fill=(70, 62, 60))
                d.rectangle((ax + 2, base - 4, ax + aw - 2, base), fill=PAVE_DARK)
                continue
            if "konoba" in feat:
                arched_door(d, x0 + 3, base, 14, 13, WOOD_DARK)
                dx = x0 + 3
            else:
                dx = x0 + 3 + rng.randint(0, max(0, w - 16))
                arched_door(d, dx, base)
            if w > 30:
                wx = x1 - 10 if dx < x0 + w // 2 else x0 + 4
                window(d, wx, y - 2, shutter, closed=rng.random() < .3)
            continue
        if f == 1 and "balatura" in feat:
            n = max(1, (w - 14) // 15)
            for i in range(n):
                window(d, x0 + 4 + i * 15, y, shutter, closed=rng.random() < .3)
            arched_door(d, x1 - 10, base - FH, 8, 14)
            continue
        n = max(1, w // 15)
        for i in range(n):
            wx = int(x0 + (i + .5) * w / n) - 3
            window(d, wx, y, shutter, closed=rng.random() < .35, light=rng.random() < .1)
    # roof
    rc, rd = ROOFS[spec.get("roofc", 0) % len(ROOFS)]
    if kind == "tile":
        d.polygon([(x0 - 2, ft), (x0 + 3, ft - rh), (x1 - 3, ft - rh), (x1 + 2, ft)], fill=rc, outline=INK)
        for x in range(x0 + 1, x1, 3):
            d.line((x, ft - rh + 2, x, ft - 1), fill=rd)
        for y in range(ft - rh + 4, ft, 4):
            for x in range(x0 + (y % 3), x1 - 1, 6):
                d.point((x, y), fill=shade(rc, 24))
        d.line((x0 + 3, ft - rh + 1, x1 - 3, ft - rh + 1), fill=shade(rc, 40))
        d.line((x0 - 1, ft - 1, x1 + 1, ft - 1), fill=rd)
        if "walkway" in feat:
            d.rectangle((x0 + 2, ft - rh // 2 - 2, x1 - 2, ft - rh // 2 + 1), fill=WOOD_LIGHT, outline=INK)
            for x in range(x0 + 6, x1 - 2, 5):
                d.line((x, ft - rh // 2 - 1, x, ft - rh // 2), fill=WOOD_DARK)
        elif rng.random() < .7:
            cx = rng.randint(x0 + 3, x1 - 8)
            d.rectangle((cx, ft - rh - 5, cx + 5, ft - rh + 3), fill=STONE, outline=INK)
            d.rectangle((cx, ft - rh - 6, cx + 5, ft - rh - 4), fill=STONE_DARK, outline=INK)
            img.info["chimney"] = (cx + 2, ft - rh - 7)
    elif kind == "gable":
        mid = (x0 + x1) // 2
        d.polygon([(x0, ft), (mid, ft - rh), (x1, ft)], fill=color, outline=INK)
        d.line((x0 - 2, ft + 1, mid, ft - rh - 1), fill=rc, width=3)
        d.line((mid, ft - rh - 1, x1 + 2, ft + 1), fill=rc, width=3)
        d.line((x0 - 2, ft + 2, mid, ft - rh), fill=INK)
        d.line((mid, ft - rh, x1 + 2, ft + 2), fill=INK)
        d.ellipse((mid - 3, ft - 9, mid + 3, ft - 3), fill=GLASS, outline=INK)
    else:  # flat roof terrace
        d.rectangle((x0, ft - rh, x1, ft), fill=TERRACE, outline=INK)
        for y in range(ft - rh + 3, ft - 2, 4):
            d.line((x0 + 1, y, x1 - 1, y), fill=TERRACE_LINE)
        d.rectangle((x0, ft - 3, x1, ft), fill=color, outline=INK)  # front face of the parapet
        d.line((x0 + 1, ft - rh + 1, x1 - 1, ft - rh + 1), fill=STONE_DARK)
        props = rng.sample(["pot", "tank", "laundry", "chair", "pots", "laundry", "pots"], 2)
        for i, p in enumerate(props):
            px = x0 + 3 + i * (w // 2)
            if p == "pot":
                pot(d, px, ft - 8, True)
            elif p == "pots":
                pot(d, px, ft - 8)
                pot(d, px + 6, ft - 8, True)
            elif p == "tank":
                d.ellipse((px, ft - rh - 2, px + 9, ft - 5), fill=(170, 176, 186), outline=INK)
                d.line((px + 2, ft - rh, px + 7, ft - rh), fill=WHITE)
            elif p == "chair":
                d.rectangle((px, ft - 8, px + 4, ft - 5), fill=WOOD_LIGHT, outline=INK)
            else:
                laundry(d, x0 + 2, x1 - 2, ft - rh + 2, rng)
    # extras
    if "gallery" in feat and floors > 1:
        yb = base - FH
        d.rectangle((x0 - 3, yb - 1, x1 + 3, yb + 2), fill=WOOD, outline=INK)
        d.line((x0 - 3, yb - 8, x1 + 3, yb - 8), fill=WOOD_DARK)
        for x in range(x0 - 3, x1 + 4, 4):
            d.line((x, yb - 8, x, yb - 1), fill=WOOD_DARK)
        if "nets" in feat:
            net_patch(d, (x0 + 2, yb - 7, x0 + min(16, w - 4), yb + 6))
    elif "nets" in feat:
        net_patch(d, (x1 - 13, base - FH - 4, x1 - 2, base - 3))
    if "balatura" in feat:
        yb = base - FH
        d.rectangle((x1 - 11, yb - 1, x1 + 3, yb + 2), fill=STONE_LIGHT, outline=INK)
        d.polygon([(x1, yb - 1), (x1 + 4, yb - 1), (x1 + 11, base), (x1, base)], fill=STONE, outline=INK)
        for i in range(1, FH // 3):
            y = yb + i * 3
            d.line((x1 + 1, y, x1 + 4 + i * 7 * 3 // FH, y), fill=STONE_DARK)
        d.line((x1 + 4, yb - 4, x1 + 11, base - 3), fill=STONE_DARK, width=2)
    if "ladder" in feat:
        lx = x1 + 3
        for xx in (lx, lx + 5):
            d.line((xx, ft - rh, xx, base), fill=WOOD_DARK, width=1)
        for y in range(ft - rh + 2, base, 3):
            d.line((lx, y, lx + 5, y), fill=WOOD_LIGHT)
    if "stair_left" in feat:
        d.polygon([(x0 - 1, ft - 2), (x0 - 5, ft - 2), (x0 - 11, base), (x0 - 1, base)], fill=WOOD, outline=INK)
        for y in range(ft + 1, base, 3):
            t = (y - ft) / max(1, base - ft)
            d.line((x0 - 5 - int(6 * t), y, x0 - 2, y), fill=WOOD_LIGHT)
        d.rectangle((x0 - 5, ft - rh + 2, x0 - 1, ft - 2), fill=WOOD_DARK)
    if "traps" in feat:
        trap_stack(d, x1 - 12 if "nets" not in feat or "gallery" in feat else x0 + 1, base, 3)
    if "flowers" in feat and floors > 1:
        flowers(d, x0 + 3, base - FH - 2, rng)
        flowers(d, x0 + 6, base - FH + 2, rng, 8)
    if "laundry" in feat and floors > 2:
        laundry(d, x0 + 1, x1 - 1, base - 2 * FH - 3, rng)
    if "awning" in feat:
        y = base - FH + 1
        for i, x in enumerate(range(x0 - 2, x1 + 2, 4)):
            d.rectangle((x, y, x + 4, y + 4), fill=(220, 70, 60) if i % 2 else WHITE, outline=INK)
    return img


# ---------- odd houses and special buildings ----------

def tower_house():
    """An old round defence tower that a family lives in, with a cone roof and a wooden stair."""
    rng = random.Random(5)
    img, d = canvas(48, 92)
    stone_wall(d, (8, 30, 40, 90), STONE_DARK, rng)
    d.ellipse((8, 84, 40, 96), fill=STONE_DARK)
    d.arc((8, 84, 40, 96), 0, 180, fill=INK)
    d.ellipse((8, 26, 40, 34), fill=STONE, outline=INK)
    d.polygon([(4, 30), (24, 2), (44, 30)], fill=ROOFS[2][0], outline=INK)
    for x in range(10, 40, 4):
        d.line((24, 6, x, 29), fill=ROOFS[2][1])
    for y in (40, 58):
        d.rectangle((21, y, 26, y + 8), fill=GLASS, outline=INK)
    arched_door(d, 20, 90, 8, 12)
    d.line((40, 52, 46, 88), fill=WOOD_DARK, width=2)
    d.line((40, 52, 34, 52), fill=WOOD_DARK, width=2)
    return img


def boat_house():
    """A low hut whose roof is an old upturned fishing boat."""
    img, d = canvas(56, 40)
    stone_wall(d, (8, 20, 48, 38), STONE, random.Random(9))
    d.polygon([(2, 22), (10, 10), (46, 10), (54, 22)], fill=(70, 110, 160), outline=INK)
    d.line((4, 20, 52, 20), fill=WHITE, width=2)
    d.line((8, 15, 48, 15), fill=(190, 70, 50))
    d.line((10, 10, 46, 10), fill=WOOD_DARK, width=2)  # the keel on top
    d.rectangle((40, 2, 43, 10), fill=(90, 90, 96), outline=INK)  # stove pipe
    arched_door(d, 14, 38, 7, 10)
    window(d, 34, 25, SHUTTERS[3])
    return img


def crooked_house():
    """Stone below, a leaning wooden storey above that hangs out over the lane."""
    rng = random.Random(13)
    img, d = canvas(60, 76)
    stone_wall(d, (14, 46, 46, 75), STONE, rng)
    arched_door(d, 18, 75, 7, 11)
    window(d, 34, 52, SHUTTERS[1])
    d.polygon([(8, 46), (50, 46), (54, 18), (12, 20)], fill=WOOD_LIGHT, outline=INK)
    for x in range(12, 52, 5):
        d.line((x, 46, x + 3, 20), fill=WOOD)
    window(d, 20, 28, SHUTTERS[2], closed=True)
    window(d, 38, 26, SHUTTERS[2])
    d.polygon([(6, 20), (16, 6), (50, 4), (58, 18)], fill=ROOFS[1][0], outline=INK)
    for x in range(12, 56, 3):
        d.line((x, 8, x - 2, 18), fill=ROOFS[1][1])
    d.line((10, 46, 14, 52), fill=WOOD_DARK, width=2)  # brackets under the overhang
    d.line((48, 46, 44, 52), fill=WOOD_DARK, width=2)
    return img


def cistern_house():
    """A squat house built against the village's big round rain cistern."""
    rng = random.Random(17)
    img, d = canvas(70, 56)
    plaster_wall(d, (30, 18, 66, 54), PLASTERS[1], rng)
    d.polygon([(28, 18), (32, 6), (64, 6), (68, 18)], fill=ROOFS[0][0], outline=INK)
    arched_door(d, 40, 54, 7, 11)
    window(d, 54, 24, SHUTTERS[0])
    d.rectangle((2, 20, 30, 54), fill=STONE_LIGHT, outline=INK)
    d.ellipse((2, 14, 30, 26), fill=STONE, outline=INK)
    d.ellipse((6, 16, 26, 24), fill=(70, 110, 140))
    d.line((8, 30, 28, 30), fill=STONE_DARK)
    d.line((8, 42, 28, 42), fill=STONE_DARK)
    return img


def stilt_hut():
    """A fisherman's hut on posts over the water."""
    img, d = canvas(44, 50)
    for x in (6, 18, 30, 38):
        d.line((x, 30, x, 49), fill=WOOD_DARK, width=2)
    d.rectangle((2, 28, 42, 32), fill=WOOD, outline=INK)
    d.rectangle((6, 12, 38, 28), fill=WOOD_LIGHT, outline=INK)
    for x in range(10, 38, 4):
        d.line((x, 13, x, 27), fill=WOOD)
    d.polygon([(2, 14), (10, 2), (34, 2), (42, 14)], fill=(150, 150, 140), outline=INK)
    d.rectangle((14, 18, 20, 28), fill=WOOD_DARK, outline=INK)
    net_patch(d, (24, 16, 36, 26))
    return img


def tavern():
    """The tavern (konoba) by the shore: a two-storey stone house with a grill chimney,
    a vine pergola and a sign. The terrace on posts over the water is drawn in the ground."""
    rng = random.Random(21)
    img, d = canvas(104, 74)
    stone_wall(d, (10, 26, 94, 72), STONE, rng)
    d.polygon([(6, 26), (14, 12), (90, 12), (98, 26)], fill=ROOFS[1][0], outline=INK)
    for x in range(14, 92, 3):
        d.line((x, 14, x, 25), fill=ROOFS[1][1])
    d.rectangle((70, 2, 78, 14), fill=STONE, outline=INK)
    for i, y in enumerate((-2, -6)):
        d.ellipse((72 + i * 3, y, 80 + i * 3, y + 6), fill=(214, 214, 220))
    for x in (16, 34, 52):
        window(d, x + 3, 31, SHUTTERS[0], light=True)
    # outside stairs up to the upper room on the right
    d.polygon([(80, 44), (86, 44), (98, 72), (80, 72)], fill=STONE_LIGHT, outline=INK)
    for y in range(48, 72, 4):
        d.line((82, y, 84 + (y - 44) * 12 // 28, y), fill=STONE_DARK)
    arched_door(d, 76, 44, 6, 11)
    arched_door(d, 40, 72, 12, 12, WOOD_DARK)
    window(d, 20, 56, SHUTTERS[0], light=True)
    window(d, 62, 56, SHUTTERS[0], light=True)
    tw = int(d.textlength("KONOBA", font=FONT))
    d.rectangle((48 - tw // 2 - 3, 44, 48 + tw // 2 + 3, 55), fill=WOOD_DARK, outline=INK)
    d.text((48 - tw // 2, 44), "KONOBA", font=FONT, fill=GOLD)
    trap_stack(d, 12, 72, 3)
    return img


def net_loft():
    """The net loft on the quay: boat store below, a loft above with a hoist beam and a loft door."""
    rng = random.Random(25)
    img, d = canvas(76, 76)
    stone_wall(d, (8, 30, 68, 74), STONE_DARK, rng)
    d.polygon([(4, 30), (12, 14), (64, 14), (72, 30)], fill=ROOFS[2][0], outline=INK)
    for x in range(12, 66, 3):
        d.line((x, 16, x, 29), fill=ROOFS[2][1])
    d.rectangle((30, 34, 46, 50), fill=WOOD_DARK, outline=INK)  # loft door
    d.line((38, 34, 38, 50), fill=WOOD)
    d.line((38, 22, 38, 34), fill=WOOD_DARK, width=2)  # hoist beam
    d.line((38, 24, 50, 24), fill=WOOD_DARK, width=2)
    d.line((48, 24, 48, 44), fill=INK)
    d.rectangle((14, 54, 40, 74), fill=WOOD, outline=INK)  # wide boat-store door
    d.line((27, 54, 27, 74), fill=WOOD_DARK)
    net_patch(d, (48, 52, 64, 70))
    trap_stack(d, 42, 74, 3)
    return img


def fish_market():
    """An open shed on stone columns with marble counters."""
    img, d = canvas(84, 46)
    d.polygon([(2, 16), (10, 2), (74, 2), (82, 16)], fill=ROOFS[3][0], outline=INK)
    for x in range(10, 76, 3):
        d.line((x, 4, x, 15), fill=ROOFS[3][1])
    for x in (8, 30, 52, 74):
        d.rectangle((x, 16, x + 4, 44), fill=STONE_LIGHT, outline=INK)
    for x in (14, 38, 58):
        d.rectangle((x, 30, x + 12, 36), fill=WHITE, outline=INK)
        for k in range(3):
            d.point((x + 2 + k * 4, 32), fill=SKAMPI)
            d.point((x + 3 + k * 4, 33), fill=(170, 180, 196))
    return img


def chapel():
    """The little chapel of St Nicholas with a bell wall on top."""
    rng = random.Random(33)
    img, d = canvas(64, 78)
    stone_wall(d, (8, 36, 56, 76), STONE_LIGHT, rng)
    d.polygon([(4, 36), (32, 20), (60, 36)], fill=ROOFS[0][0], outline=INK)
    d.rectangle((24, 2, 40, 24), fill=STONE_LIGHT, outline=INK)  # the bell wall
    d.polygon([(24, 2), (32, -6), (40, 2)], fill=STONE_LIGHT, outline=INK)
    d.rectangle((29, 8, 35, 18), fill=INK)
    d.ellipse((30, 10, 34, 15), fill=GOLD)
    arched_door(d, 27, 76, 10, 16, WOOD_DARK)
    d.ellipse((28, 42, 36, 50), fill=(120, 150, 200), outline=INK)
    return img


def lighthouse():
    img, d = canvas(20, 46)
    d.rectangle((5, 12, 14, 44), fill=WHITE, outline=INK)
    for y in (20, 32):
        d.rectangle((5, y, 14, y + 4), fill=(200, 60, 50))
    d.rectangle((4, 6, 15, 12), fill=GLASS_LIGHT, outline=INK)
    d.polygon([(3, 6), (9, 0), (16, 6)], fill=(200, 60, 50), outline=INK)
    return img


def kiwi_ship():
    """The Bordeu Kiwis' ship: a round brown fuzzy body like a kiwi bird, a long beak at the
    front, stubby wings, bird-leg landing legs and a green kiwi-slice on the side."""
    rng = random.Random(41)
    img, d = canvas(150, 80)
    for x0, x1 in ((40, 30), (88, 98)):  # legs
        d.line((x0, 52, x1, 74), fill=(150, 140, 120), width=3)
        d.line((x1 - 6, 75, x1 + 6, 75), fill=(150, 140, 120), width=2)
    d.ellipse((8, 8, 120, 62), fill=KIWI_BROWN, outline=INK)
    for _ in range(260):
        a, r = rng.random() * math.tau, rng.random()
        x, y = 64 + math.cos(a) * 52 * r, 35 + math.sin(a) * 24 * r
        d.line((x, y, x + rng.choice((-1, 1)), y + 2), fill=rng.choice((KIWI_LIGHT, (100, 72, 48))))
    d.polygon([(116, 30), (148, 44), (146, 47), (114, 40)], fill=(220, 196, 150), outline=INK)  # beak
    d.ellipse((96, 20, 106, 30), fill=INK)
    d.ellipse((98, 22, 104, 27), fill=(120, 230, 255))
    d.ellipse((40, 22, 72, 46), fill=KIWI_GREEN, outline=INK)  # the kiwi slice
    d.ellipse((48, 28, 64, 40), fill=(220, 236, 170))
    for i in range(8):
        a = i / 8 * math.tau
        d.point((56 + math.cos(a) * 11, 34 + math.sin(a) * 8), fill=INK)
    d.polygon([(30, 36), (14, 52), (36, 46)], fill=(100, 72, 48), outline=INK)  # wing
    d.rectangle((2, 30, 10, 40), fill=(70, 66, 74), outline=INK)  # exhaust
    return img


# ---------- props ----------

def olive_tree(s=26):
    img, d = canvas(s + 4, s + 10)
    d.line((s // 2 + 2, s - 4, s // 2 + 1, s + 8), fill=BARK, width=3)
    d.ellipse((2, 2, s + 2, s - 2), fill=OLIVE, outline=INK)
    r = random.Random(s)
    for _ in range(s * 2):
        d.point((r.randint(5, s - 2), r.randint(4, s - 5)), fill=r.choice((OLIVE_LIGHT, FOREST)))
    return img


def cypress():
    img, d = canvas(12, 40)
    d.ellipse((1, 0, 11, 36), fill=LEAF_DARK, outline=INK)
    d.line((5, 4, 5, 30), fill=LEAF)
    d.line((5, 36, 5, 39), fill=BARK, width=2)
    return img


def fig_tree():
    """A fig in autumn: big leaves gone red-orange, half of them already on the ground."""
    img, d = canvas(34, 36)
    d.line((17, 20, 16, 33), fill=BARK, width=3)
    for a, b in (((16, 22), (6, 10)), ((17, 21), (28, 8)), ((17, 20), (18, 3))):
        d.line(a + b, fill=BARK, width=2)
    r = random.Random(29)
    for cx, cy, rr in ((10, 12, 7), (25, 11, 7), (18, 7, 6)):
        d.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), fill=(206, 76, 12), outline=INK)
    for _ in range(40):
        d.point((r.randint(4, 30), r.randint(2, 19)), fill=r.choice((ORANGE, BRICK, MUSTARD)))
    for _ in range(14):
        x = r.randint(4, 30)
        d.point((x, 34), fill=r.choice(AUTUMN))
        d.point((x + 1, 34), fill=r.choice(AUTUMN))
    return img


def autumn_tree(seed):
    """An oak, almond or mulberry in autumn: mostly red or rust, some orange or mustard, some half bare."""
    r = random.Random(seed)
    s_ = r.choice((24, 28, 32))
    img, d = canvas(s_ + 6, s_ + 12)
    mid = s_ // 2 + 3
    d.line((mid, s_ - 6, mid, s_ + 10), fill=BARK, width=3)
    for k in range(4):  # branches show through the thinning crown
        d.line((mid, s_ - 4, mid + r.randint(-s_ // 2, s_ // 2), r.randint(4, s_ // 2)), fill=BARK, width=1)
    color = r.choice(TREE_COLOURS)
    bare = r.random() < .35
    for _ in range(3 if bare else 5):
        cx, cy, rr = mid + r.randint(-s_ // 4, s_ // 4), r.randint(s_ // 4, s_ // 2), r.randint(s_ // 5, s_ // 3)
        d.ellipse((cx - rr, cy - rr * .8, cx + rr, cy + rr * .8), fill=color, outline=INK)
    for _ in range(s_ * 2):
        d.point((r.randint(3, s_ + 2), r.randint(2, s_ - 4)), fill=r.choice((shade(color, 30), shade(color, -30), r.choice(TREE_COLOURS))))
    for _ in range(10):  # leaves under it
        x = r.randint(1, s_ + 4)
        d.point((x, s_ + 10), fill=r.choice(AUTUMN))
    return img


def nettle_tree():
    """The big old nettle tree (ladonja) in the middle of the square, on a round stone bench,
    turning red-orange and dropping its leaves on the bench."""
    img, d = canvas(80, 76)
    d.ellipse((18, 56, 62, 74), fill=STONE_DARK, outline=INK)
    d.ellipse((22, 58, 58, 70), fill=(150, 130, 100))
    d.polygon([(36, 66), (38, 34), (44, 34), (46, 66)], fill=BARK, outline=INK)
    for a, b in (((40, 38), (14, 22)), ((42, 36), (66, 20)), ((41, 36), (40, 4))):
        d.line(a + b, fill=BARK, width=2)
    r = random.Random(3)
    for cx, cy, rr in ((24, 26, 16), (56, 24, 16), (40, 14, 15), (40, 32, 13), (16, 40, 8), (66, 40, 8)):
        d.ellipse((cx - rr, cy - rr * .8, cx + rr, cy + rr * .8), fill=(208, 80, 14), outline=INK)
    for _ in range(140):
        d.point((r.randint(8, 72), r.randint(2, 46)), fill=r.choice((ORANGE, BRICK, DARK_RED, MUSTARD)))
    for _ in range(30):
        d.point((r.randint(20, 60), r.randint(58, 72)), fill=r.choice(AUTUMN))
    return img


def well():
    img, d = canvas(24, 24)
    d.ellipse((2, 10, 22, 22), fill=STONE_LIGHT, outline=INK)
    d.ellipse((6, 12, 18, 18), fill=INK)
    d.line((4, 4, 4, 16), fill=WOOD_DARK, width=2)
    d.line((20, 4, 20, 16), fill=WOOD_DARK, width=2)
    d.line((4, 4, 20, 4), fill=WOOD_DARK, width=2)
    d.line((12, 4, 12, 12), fill=INK)
    return img


def stall(color, goods):
    img, d = canvas(40, 34)
    d.rectangle((4, 16, 36, 32), fill=WOOD, outline=INK)
    for i, x in enumerate(range(2, 38, 6)):
        d.rectangle((x, 4, x + 6, 14), fill=color if i % 2 else WHITE, outline=INK)
    d.line((4, 14, 4, 32), fill=WOOD_DARK)
    d.line((36, 14, 36, 32), fill=WOOD_DARK)
    for i, x in enumerate(range(8, 34, 5)):
        d.ellipse((x, 18, x + 4, 22), fill=goods[i % len(goods)], outline=INK)
    return img


def drying_rack(fish=True):
    img, d = canvas(40, 30)
    for x in (4, 36):
        d.line((x, 4, x, 29), fill=WOOD_DARK, width=2)
    d.line((2, 5, 38, 5), fill=WOOD_DARK, width=2)
    if fish:
        for x in range(8, 34, 4):
            d.line((x, 6, x, 9), fill=INK)
            d.polygon([(x - 1, 9), (x + 1, 9), (x, 18)], fill=(180, 186, 196), outline=INK)
    else:
        net_patch(d, (6, 6, 34, 24))
    return img


def boat(color=(240, 236, 226), stripe=(70, 110, 160), sail=False, length=44):
    """A wooden fishing boat (gajeta) seen from above at an angle."""
    img, d = canvas(length + 4, 30 if sail else 16)
    y = 14 if sail else 0
    d.polygon([(2, y + 7), (8, y + 2), (length - 6, y + 2), (length + 2, y + 6), (length - 6, y + 12), (8, y + 12)], fill=color, outline=INK)
    d.line((6, y + 10, length - 4, y + 10), fill=stripe)
    d.polygon([(10, y + 4), (length - 8, y + 4), (length - 6, y + 7), (10, y + 8)], fill=WOOD_LIGHT)
    trap(d, length // 2 - 4, y + 4)
    if sail:
        d.line((length // 2, y + 6, length // 2, 0), fill=WOOD_DARK)
        d.polygon([(length // 2 - 12, y + 2), (length // 2 + 2, 0), (length // 2 + 2, y + 2)], fill=(222, 170, 90), outline=INK)
    return img


def bollard():
    img, d = canvas(8, 8)
    d.ellipse((1, 1, 7, 7), fill=(70, 68, 76), outline=INK)
    return img


def crate():
    img, d = canvas(12, 10)
    d.rectangle((1, 1, 11, 9), fill=WOOD_LIGHT, outline=INK)
    d.line((1, 5, 11, 5), fill=WOOD_DARK)
    return img


def barrel():
    img, d = canvas(10, 12)
    d.rectangle((1, 2, 9, 11), fill=WOOD, outline=INK)
    d.ellipse((1, 0, 9, 4), fill=WOOD_LIGHT, outline=INK)
    d.line((1, 7, 9, 7), fill=(70, 68, 76))
    return img


def traps_prop(n=5):
    img, d = canvas(24, 18)
    for i in range(n):
        trap(d, 1 + (i % 3) * 7, 12 - (i // 3) * 5)
    return img


def cat():
    img, d = canvas(8, 6)
    d.rectangle((1, 2, 6, 5), fill=(60, 56, 60))
    d.point((6, 1), fill=(60, 56, 60))
    d.point((1, 1), fill=(60, 56, 60))
    return img


def bench():
    img, d = canvas(22, 8)
    d.rectangle((1, 2, 21, 5), fill=STONE_LIGHT, outline=INK)
    return img


def firewood():
    """Split logs stacked by a door for the winter."""
    img, d = canvas(20, 14)
    for row in range(3):
        for k in range(4 - row):
            x, y = 2 + k * 4 + row * 2, 9 - row * 4
            d.ellipse((x, y, x + 4, y + 4), fill=(170, 120, 72), outline=WOOD_DARK)
            d.point((x + 2, y + 2), fill=(206, 160, 104))
    return img


def pumpkins():
    img, d = canvas(20, 10)
    for x, c in ((1, PUMPKIN), (8, MUSTARD), (13, (200, 84, 10))):
        d.ellipse((x, 2, x + 7, 8), fill=c, outline=INK)
        d.line((x + 3, 3, x + 3, 7), fill=shade(c, -40))
        d.point((x + 3, 1), fill=LEAF_DARK)
    return img


def grape_tub():
    """A harvest tub full of grapes, and a grape barrel beside it."""
    img, d = canvas(24, 16)
    d.rectangle((1, 6, 11, 15), fill=WOOD, outline=INK)
    d.ellipse((1, 3, 11, 9), fill=GRAPE, outline=INK)
    for x, y in ((3, 5), (6, 4), (8, 6), (5, 7)):
        d.point((x, y), fill=(150, 90, 150))
    d.rectangle((13, 4, 22, 15), fill=WOOD_LIGHT, outline=INK)
    d.line((13, 8, 22, 8), fill=(70, 68, 76))
    d.ellipse((13, 2, 22, 6), fill=GRAPE, outline=INK)
    return img


def fig_rack():
    """Figs drying on a reed mat on a low trestle."""
    img, d = canvas(30, 14)
    for x in (3, 26):
        d.line((x, 6, x, 13), fill=WOOD_DARK, width=2)
    d.rectangle((1, 4, 29, 8), fill=(206, 186, 130), outline=INK)
    for x in range(3, 28, 3):
        d.point((x, 5 + x % 2 * 2), fill=(110, 60, 90))
    return img


def leaf_pile():
    img, d = canvas(16, 8)
    r = random.Random(77)
    d.ellipse((1, 2, 15, 7), fill=(176, 110, 50))
    for _ in range(26):
        d.point((r.randint(2, 14), r.randint(2, 6)), fill=r.choice(AUTUMN))
    return img


def sweeper(base):
    """A villager sweeping leaves with a twig broom."""
    img = Image.new("RGBA", (24, 26))
    img.alpha_composite(base, (0, 2))
    d = ImageDraw.Draw(img)
    d.line((12, 10, 19, 22), fill=WOOD_DARK, width=2)
    d.polygon([(16, 21), (23, 20), (23, 25), (15, 25)], fill=(214, 182, 96), outline=INK)
    return img


def scatter_leaves(img, mask, count, seed):
    """Fallen leaves on every flat place the mask allows (streets, yards, roofs, planks)."""
    d = ImageDraw.Draw(img)
    r = random.Random(seed)
    w, h = mask.size
    n = 0
    while n < count:
        x, y = r.randrange(w), r.randrange(h)
        if mask.getpixel((x, y)):
            c = r.choice(AUTUMN)
            d.point((x, y), fill=c)
            if r.random() < .6:
                d.point((x + 1, y), fill=shade(c, -20))
            n += 1


# ---------- people ----------

PLAIN = (91, 57, 44), (28, 23, 48), (220, 167, 120), (78, 131, 207), (65, 57, 71)


def person(hair, shirt, trousers, extra=None):
    """A villager or a new character, recoloured from the plain player sprite."""
    img = Image.open(ROOT / "assets/art/player_plain.png").convert("RGBA")
    old = dict(zip(("hair", "outline", "skin", "shirt", "trousers"), PLAIN))
    new = {old["hair"]: hair, old["shirt"]: shirt, old["trousers"]: trousers}
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            c = px[x, y]
            if c[3] and c[:3] in new:
                px[x, y] = new[c[:3]] + (255,)
    if extra:
        extra(ImageDraw.Draw(img))
    return img


def opto():
    """Opto, 21: a faded teal shirt with rolled sleeves, rolled navy trousers, curly brown hair,
    a basket of langoustines on his arm. Nothing about him hints at his powers."""
    def extra(d):
        for x in (3, 12):
            d.point((x, 13), fill=PLAIN[2])
        d.point((6, 1), fill=(120, 80, 50))
        d.point((9, 2), fill=(120, 80, 50))
        d.rectangle((11, 14, 15, 17), fill=TRAP, outline=INK)
        d.point((13, 14), fill=SKAMPI)
    return person((92, 60, 40), (96, 150, 150), (52, 62, 96), extra)


def dalibor():
    """Dalibor, Opto's foster father: grey hair and beard, an old dark-green cardigan, glasses."""
    def extra(d):
        d.rectangle((5, 7, 10, 8), fill=(200, 200, 204))
        d.point((5, 5), fill=(230, 230, 240))
        d.point((9, 5), fill=(230, 230, 240))
        d.line((7, 10, 7, 16), fill=(40, 60, 46))
    return person((196, 196, 200), (66, 92, 70), (70, 66, 64), extra)


def kiwi():
    """A Bordeu Kiwi: a fuzzy brown hoodie with the hood up, a long beak on the hood and a green
    kiwi-slice patch on the chest."""
    def extra(d):
        d.line((7, 6, 7, 9), fill=(220, 196, 150))
        d.point((8, 7), fill=(220, 196, 150))
        d.rectangle((6, 12, 9, 14), fill=KIWI_GREEN)
        d.point((7, 13), fill=INK)
    return person(KIWI_BROWN, KIWI_LIGHT, (60, 70, 50), extra)


def villagers():
    out = []
    for hair, shirt, trousers in (((60, 40, 30), (230, 230, 220), (52, 62, 96)), ((200, 200, 200), (40, 50, 80), (60, 60, 64)),
                                  ((30, 26, 30), (190, 70, 60), (90, 80, 70)), ((140, 90, 50), (226, 200, 120), (70, 90, 120)),
                                  ((90, 70, 60), (60, 110, 90), (60, 50, 50)), ((210, 170, 90), (150, 120, 170), (80, 70, 90))):
        out.append(person(hair, shirt, trousers))
    return out


# ---------- the village layout ----------

# The shore, west to east. The sea is south of it; east of the harbour the coast turns
# north under the cliffs of the headland.
COAST = [(0, 716), (60, 710), (110, 714), (170, 708), (260, 712), (360, 706), (470, 704), (560, 694), (600, 680),
         (990, 680), (1012, 664), (1040, 610), (1066, 552), (1100, 508), (1150, 492), (1210, 484), (1280, 478)]
QUAY = [(596, 644), (1000, 644), (1016, 662), (996, 682), (600, 682)]
# Four walking cells wide each, so a person steps onto one without lining up exactly.
PIERS = [((712, 680), (743, 792)), ((864, 680), (895, 770))]
BREAKWATER = [(1004, 676), (990, 744), (956, 800), (906, 834)]
TAVERN_TERRACE = (104, 672, 168, 728)  # on posts over the water, west of the tavern
HEADLAND = [(1070, 240), (1150, 214), (1230, 220), (1272, 250), (1276, 470), (1200, 480), (1120, 496), (1080, 470), (1060, 380)]
MEADOW_POLY = [(20, 170), (120, 140), (240, 160), (300, 220), (290, 320), (210, 360), (90, 350), (30, 290)]
SQUARE = blob(512, 452, 84, 54, 21, jag=0.1, n=16)
VILLAGE = [(318, 344), (352, 262), (430, 196), (560, 136), (700, 120), (860, 140), (1000, 176), (1056, 250), (1066, 340),
           (1046, 430), (1024, 520), (1010, 640), (600, 640), (520, 676), (300, 680), (190, 684), (210, 600), (276, 480), (298, 400)]

DIRT = (176, 150, 106)
# streets: points, width, kind ('pave', 'stairs' for stepped lanes, 'dirt')
STREETS = [
    ([(196, 268), (260, 300), (330, 342)], 14, "dirt"),                                         # path from the landing
    ([(330, 342), (396, 388), (444, 432)], 20, "pave"),                                         # west lane to the square
    ([(470, 404), (528, 338), (620, 322), (720, 318), (860, 318), (1000, 332), (1060, 354)], 20, "pave"),  # upper street
    ([(1060, 354), (1110, 364), (1150, 372)], 14, "dirt"),                                      # path to the headland
    ([(652, 320), (672, 270), (694, 230)], 14, "stairs"),                                       # Opto's lane
    ([(528, 338), (500, 276), (518, 216)], 14, "stairs"),                                       # chapel lane
    ([(396, 388), (430, 300), (500, 276)], 14, "pave"),
    ([(592, 462), (700, 480), (820, 474), (930, 490), (1000, 540), (1010, 600), (1004, 648)], 20, "pave"),  # middle street
    ([(700, 480), (712, 560), (722, 646)], 14, "stairs"),                                       # harbour stairs
    ([(504, 504), (488, 590), (474, 690)], 16, "stairs"),                                       # south stairs
    ([(440, 484), (360, 560), (270, 640), (240, 692)], 14, "stairs"),                           # lane down to the tavern
    ([(168, 696), (330, 692), (470, 690), (600, 672)], 18, "pave"),                             # the shore street (riva)
    ([(860, 318), (880, 400), (860, 474)], 12, "stairs"),
    # narrow alleys through the blocks
    ([(772, 320), (762, 400), (776, 476)], 8, "pave"),
    ([(820, 476), (832, 560), (818, 646)], 8, "stairs"),
    ([(400, 520), (392, 600), (400, 680)], 8, "stairs"),
    ([(560, 150), (570, 230), (590, 322)], 8, "stairs"),
]

# The rooftop route: a row of houses on the north side of the upper street, east of Opto's lane.
# (x, w, floors, roof) - the rest of each spec is filled in below.
ROUTE_ROW = [(740, 46, 3, "flat"), (786, 42, 4, "tile"), (842, 48, 3, "flat"), (890, 40, 3, "flat"),
             (944, 46, 4, "tile"), (1004, 44, 3, "flat")]


def street_y(points, x):
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        if x0 <= x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return points[-1][1]


def route_houses():
    upper = STREETS[2][0]
    out = []
    for i, (x, w, floors, roof) in enumerate(ROUTE_ROW):
        feat = {"walkway"} if roof == "tile" else set()
        if i == 0:
            feat.add("stair_left")
        if i == len(ROUTE_ROW) - 1:
            feat.add("ladder")
        feat |= [{"flowers"}, {"traps"}, {"laundry"}, {"nets", "gallery"}, {"flowers"}, {"traps"}][i]
        bottom = int(min(street_y(upper, x), street_y(upper, x + w))) - 11
        out.append(dict(x=x, bottom=bottom, w=w, floors=floors, roof=roof, wall=[PLASTERS[0], "stone", PLASTERS[1], PLASTERS[3], "stone", PLASTERS[2]][i],
                        roofc=i, shutter=SHUTTERS[i % 4], seed=300 + i, feat=feat, route=i))
    return out


OPTO_HOUSE = dict(x=664, bottom=226, w=44, floors=3, roof="flat", wall="stone", roofc=0, shutter=SHUTTERS[1], seed=77,
                  feat={"balatura", "flowers"}, name="opto")
ARCH_HOUSE = dict(x=468, bottom=604, w=40, floors=3, roof="tile", wall=PLASTERS[4], roofc=2, shutter=SHUTTERS[0], seed=88,
                  feat={"arch", "laundry"})

# special buildings: (sprite function, x, bottom, label)
SPECIAL = {
    "tavern": (tavern, 160, 688),
    "loft": (net_loft, 628, 640),
    "fish": (fish_market, 860, 640),
    "chapel": (chapel, 486, 206),
    "tower": (tower_house, 1000, 446),
    "boat": (boat_house, 330, 470),
    "crooked": (crooked_house, 940, 262),
    "cistern": (cistern_house, 360, 610),
}


def sprite_rect(img, x, bottom):
    return (x, bottom - img.height + 1, x + img.width - 1, bottom)


def blocked_mask(placed):
    """White where no house may stand: outside the village, on streets, the square, the quay,
    the yards and the special buildings."""
    m = Image.new("L", (W, H), 255)
    d = ImageDraw.Draw(m)
    d.polygon(VILLAGE, fill=0)
    for pts, width, _ in STREETS:
        d.line(pts, fill=255, width=width + 3, joint="curve")
        for p in pts:
            d.ellipse((p[0] - width / 2 - 1, p[1] - width / 2 - 1, p[0] + width / 2 + 1, p[1] + width / 2 + 1), fill=255)
    d.polygon(blob(512, 452, 88, 58, 21, jag=0.1, n=16), fill=255)
    d.polygon(QUAY, fill=255)
    d.rectangle((640, 222, 730, 246), fill=255)  # Opto's yard
    d.rectangle((460, 200, 560, 236), fill=255)  # chapel yard
    for r in placed:
        d.rectangle(r, fill=255)
    return m


def fill_houses(placed):
    """Pack the village with narrow houses wall to wall. Rows go from the south up, so each house
    stands on the north side of a street or lane and the next ones step up the hill behind it.
    At each spot the tallest house that fits is taken. Returns the houses and the mask."""
    r = random.Random(41)
    mask = blocked_mask(placed)
    md = ImageDraw.Draw(mask)
    houses = []
    tall = [(widths, floors, ["tile", "tile", "gable", "flat"])
            for floors in (5, 4, 4, 3, 3, 2, 2) for widths in ([40, 44, 48, 52, 58], [28, 32, 36])]
    low = [([20, 24, 28, 32], floors, ["tile", "gable"]) for floors in (2, 1, 1)]  # sheds and annexes in the gaps
    for options in (tall, low):
        for bottom in range(690, 150, -2):
            x = 290
            while x < 1080:
                tries = [(r.choice(widths), floors, r.choice(roofs)) for widths, floors, roofs in options]
                for w, floors, roof in tries:
                    hgt = 10 + roof_height(roof) + floors * FH
                    rect = (x - 1, bottom - hgt + 8, x + w, bottom)
                    if mask.crop(rect).getbbox() is None:
                        break
                else:
                    x += 2
                    continue
                feat = set() if floors == 1 else set(r.sample(["gallery", "nets", "traps", "flowers", "laundry", "awning", "konoba", "balatura"], r.choice([0, 1, 2, 2])))
                houses.append(dict(x=x, bottom=bottom, w=w, floors=floors, roof=roof,
                                   wall=r.choice(["stone", "stone"] + PLASTERS), roofc=r.randrange(4),
                                   shutter=r.choice(SHUTTERS), seed=r.randrange(10 ** 6), feat=feat))
                md.rectangle(rect, fill=255)
                x += w + r.choice([0, 0, 0, 1, 5])
    return houses, mask


# ---------- ground ----------

def speckle(img, poly, colors, count, seed):
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).polygon(poly, fill=255)
    d = ImageDraw.Draw(img)
    r = random.Random(seed)
    xs = [p[0] for p in poly]
    ys = [p[1] for p in poly]
    for _ in range(count):
        x, y = r.randint(int(min(xs)), int(max(xs)) - 1), r.randint(int(min(ys)), int(max(ys)) - 1)
        if 0 <= x < W and 0 <= y < H and m.getpixel((x, y)):
            d.rectangle((x, y, x + r.randint(1, 3), y + r.randint(0, 2)), fill=r.choice(colors))


def ground(img):
    d = ImageDraw.Draw(img)
    rng = random.Random(3)
    d.rectangle((0, 0, W, H), fill=SEA)
    for _ in range(500):
        x, y = rng.randint(0, W), rng.randint(470, H)
        d.line((x, y, x + rng.randint(3, 7), y), fill=rng.choice((SEA_DARK, (90, 128, 156))))
    d.line(COAST, fill=SHALLOW, width=34, joint="curve")
    land = [(x, y - 4) for x, y in COAST] + [(W, 0), (0, 0)]
    d.line([(x, y - 2) for x, y in COAST], fill=FOAM, width=12, joint="curve")
    d.polygon(land, fill=MAQUIS)
    d.line([(x, y - 8) for x, y in COAST[:9]], fill=PEBBLE, width=10, joint="curve")
    speckle(img, land, (MAQUIS_DARK, MAQUIS_LIGHT, MAQUIS_DARK, (176, 92, 40), GREEN), 9000, 4)
    for k in range(26):  # patchy, faded areas
        pr = random.Random(100 + k)
        cx, cy = pr.randint(0, W), pr.randint(0, 460)
        patch = blob(cx, cy, pr.randint(20, 60), pr.randint(10, 26), 200 + k, jag=0.3)
        d.polygon(patch, fill=MAQUIS_FADED if k % 2 else MAQUIS_LIGHT)
        speckle(img, patch, (MAQUIS, MAQUIS_LIGHT), 120, 300 + k)
    # dry-stone terraces on the hills north of the village
    for y in range(40, 200, 22):
        pts = [(x, y + 10 * math.sin(x / 70 + y)) for x in range(0, W, 20)]
        d.line(pts, fill=MAQUIS_DARK, width=2)
        for x, yy in pts[::2]:
            d.point((x + 3, yy - 1), fill=STONE_DARK)
    # the meadow where the Lasta lands
    d.polygon(MEADOW_POLY, fill=MEADOW)
    speckle(img, MEADOW_POLY, (MEADOW_LIGHT, MAQUIS_FADED, MAQUIS, BRICK), 1800, 5)
    speckle(img, MEADOW_POLY, ((150, 120, 190), (226, 200, 110)), 25, 8)  # a few late flowers
    # the headland: bare rock with cliffs down to the sea
    d.polygon(HEADLAND, fill=ROCK)
    speckle(img, HEADLAND, (ROCK_DARK, ROCK_LIGHT, MAQUIS), 1500, 6)
    cliff = [(1066, 552), (1100, 508), (1150, 492), (1210, 484), (1280, 478)]
    d.line([(x, y - 6) for x, y in cliff], fill=ROCK_DARK, width=10)
    d.line([(1012, 664), (1040, 610), (1066, 552)], fill=ROCK_DARK, width=8)
    d.ellipse((1140, 330, 1236, 380), fill=(176, 172, 160), outline=ROCK_DARK)  # flat rock where the Kiwis land
    # the village floor between the houses
    d.polygon(VILLAGE, fill=FLOOR)
    speckle(img, VILLAGE, ((150, 140, 124), (184, 174, 156)), 6000, 7)
    # the quay, the piers and the breakwater
    d.polygon(QUAY, fill=PAVE, outline=PAVE_EDGE)
    for x in range(600, 1000, 12):
        d.line((x, 646, x, 680), fill=PAVE_DARK)
    d.line((600, 680, 992, 680), fill=PAVE_EDGE, width=3)
    for a, b in PIERS:
        d.rectangle((a[0], a[1], b[0], b[1]), fill=WOOD_LIGHT, outline=INK)
        for y in range(a[1] + 3, b[1], 4):
            d.line((a[0] + 1, y, b[0] - 1, y), fill=WOOD)
    d.line(BREAKWATER, fill=ROCK_DARK, width=22, joint="curve")
    d.line(BREAKWATER, fill=ROCK, width=16, joint="curve")
    for i in range(60):
        t = i / 60
        k = min(int(t * (len(BREAKWATER) - 1)), len(BREAKWATER) - 2)
        f = t * (len(BREAKWATER) - 1) - k
        (x0, y0), (x1, y1) = BREAKWATER[k], BREAKWATER[k + 1]
        x, y = x0 + (x1 - x0) * f + rng.randint(-7, 7), y0 + (y1 - y0) * f + rng.randint(-7, 7)
        d.ellipse((x - 3, y - 2, x + 3, y + 2), fill=rng.choice((ROCK_LIGHT, ROCK_DARK)), outline=INK)
    # the tavern terrace on posts
    x0, y0, x1, y1 = TAVERN_TERRACE
    for x in range(x0 + 2, x1, 10):
        d.line((x, y1, x, y1 + 8), fill=WOOD_DARK, width=2)
    d.rectangle(TAVERN_TERRACE, fill=WOOD_LIGHT, outline=INK)
    for y in range(y0 + 3, y1, 4):
        d.line((x0 + 1, y, x1 - 1, y), fill=WOOD)
    d.line((x0, y0, x0, y1), fill=WOOD_DARK, width=2)
    d.line((x0, y1, x1, y1), fill=WOOD_DARK, width=2)
    # streets
    for pts, width, kind in STREETS:
        if kind == "dirt":
            d.line(pts, fill=DIRT, width=width, joint="curve")
            continue
        d.line(pts, fill=PAVE_EDGE, width=width + 3, joint="curve")
        d.line(pts, fill=PAVE, width=width, joint="curve")
        if kind == "stairs":
            for (ax, ay), (bx, by) in zip(pts, pts[1:]):
                n = int(math.hypot(bx - ax, by - ay) / 4)
                nx, ny = -(by - ay), (bx - ax)
                ln = math.hypot(nx, ny)
                nx, ny = nx / ln * width / 2, ny / ln * width / 2
                for i in range(n):
                    x, y = ax + (bx - ax) * i / n, ay + (by - ay) * i / n
                    d.line((x - nx + 1, y - ny, x + nx - 1, y + ny), fill=PAVE_DARK)
    d.polygon(SQUARE, fill=PAVE_EDGE)
    d.polygon(blob(512, 452, 81, 51, 21, jag=0.1, n=16), fill=PAVE)
    for r in range(10, 80, 9):
        d.ellipse((512 - r, 452 - r * .62, 512 + r, 452 + r * .62), outline=PAVE_DARK)


# ---------- the whole village ----------

def marker(d, x, y, n, r=7):
    """A numbered connection point; the same number marks both ends on the levels sheet."""
    d.ellipse((x - r, y - r, x + r, y + r), fill=GOLD, outline=INK, width=2)
    t = str(n)
    d.text((x - d.textlength(t, font=FONT) / 2, y - 6), t, font=FONT, fill=INK)


def dashed(d, pts, color, dash=5, gap=4, width=2):
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = math.hypot(x1 - x0, y1 - y0)
        t = 0
        while t < n:
            a, b = t / n, min(n, t + dash) / n
            d.line((x0 + (x1 - x0) * a, y0 + (y1 - y0) * a, x0 + (x1 - x0) * b, y0 + (y1 - y0) * b), fill=color, width=width)
            t += dash + gap


def plank_bridge(d, xa, xb, y, half=4):
    """Planks across an alley between two roofs, `half` px to each side of y, with a rope on
    each side."""
    d.rectangle((xa, y - half, xb, y + half), fill=WOOD_LIGHT, outline=INK)
    for x in range(int(xa) + 3, int(xb), 3):
        d.line((x, y - half + 1, x, y + half - 1), fill=WOOD_DARK)
    d.line((xa, y - half - 2, xb, y - half - 2), fill=TRAP_DARK)
    d.line((xa, y + half + 2, xb, y + half + 2), fill=TRAP_DARK)


# The planks across the rooftop route, from top to bottom in roof_level's picture: five walking
# cells, so that several fighters can pass each other on them.
ROOF_PLANKS = (31, 53)


def roof_walk(spec):
    """Middle of a house's roof, in map coordinates."""
    ft = spec["bottom"] - spec["floors"] * FH
    return spec["x"] + spec["w"] / 2, ft - roof_height(spec["roof"]) / 2


def layout():
    """Every building of the village: the route row, Opto's house, the arch house, the special
    buildings and the packed houses filled in round them."""
    route = route_houses()
    named = route + [OPTO_HOUSE, ARCH_HOUSE]
    placed = []
    for s in named:
        img = house(s)
        placed.append(sprite_rect(img, s["x"] - M, s["bottom"]))
    for key, (fn, x, bottom) in SPECIAL.items():
        placed.append(sprite_rect(fn(), x, bottom))
    houses, mask = fill_houses(placed)
    return route, houses, mask


def village(img):
    """Draws the ground on img (with the pots in the corners) and returns everything that
    stands on it: the sprites as (bottom, image, x, kind), the route row, the packed houses
    and the mask of where leaves can lie. kind says what a sprite is, for the game's
    collision (tools/build_skamp_world.py): ("house", spec), "special", "tree", "prop",
    "flat" (lies on the ground), "boat", "kiwi_ship", "lasta" or "person"."""
    ground(img)
    route, houses, mask = layout()
    sprites = []

    def put(sprite, x, bottom, kind="prop"):
        if sprite is not None:
            sprites.append((bottom, sprite, x, kind))

    for s in route + [OPTO_HOUSE, ARCH_HOUSE] + houses:
        put(house(s), s["x"] - M, s["bottom"], ("house", s))
    for key, (fn, x, bottom) in SPECIAL.items():
        put(fn(), x, bottom, "special")
    put(lighthouse(), 896, 842, "special")
    # small things in the leftover corners between the houses: leaf piles, traps, pumpkins,
    # barrels, some firewood, pots
    r = random.Random(19)
    md = ImageDraw.Draw(mask)
    for _ in range(900):
        x, y = r.randint(300, 1060), r.randint(140, 680)
        if mask.crop((x - 6, y - 10, x + 14, y + 2)).getbbox() is None:
            k = r.random()
            prop = (fig_tree() if k < .06 else traps_prop(r.randint(2, 5)) if k < .3 else firewood() if k < .36
                    else leaf_pile() if k < .56 else pumpkins() if k < .64 else barrel() if k < .74
                    else crate() if k < .8 else cat() if k < .84 else None)
            if prop is None:
                pd = ImageDraw.Draw(img)
                pot(pd, x, y - 3, r.random() < .5)
                pot(pd, x + 6, y - 3, r.random() < .5)
            else:
                put(prop, x - prop.width // 2, y, "tree" if k < .06 else "flat" if .36 <= k < .56 or k >= .8 else "prop")
            md.rectangle((x - 10, y - 14, x + 18, y + 6), fill=255)
    put(stilt_hut(), 40, 740, "special")
    # the landing meadow and the Lasta
    ship = lasta()
    put(ship, 70, 300, "lasta")
    # Opto's yard: fig tree, a bench, Dalibor's pots
    put(fig_tree(), 718, 238, "tree")
    put(bench(), 642, 240)
    put(barrel(), 712, 234)
    put(fig_rack(), 726, 246)
    put(firewood(), 650, 230)
    put(pumpkins(), 734, 230)
    # the chapel's cypresses
    for x in (456, 566, 574):
        put(cypress(), x, 214, "tree")
    # the square: the nettle tree, the well, the market
    put(nettle_tree(), 470, 470, "tree")
    put(pumpkins(), 432, 470)
    put(leaf_pile(), 498, 432, "flat")
    put(leaf_pile(), 540, 512, "flat")
    put(firewood(), 214, 692)
    put(grape_tub(), 252, 704)
    put(well(), 552, 444)
    for i, (x, y) in enumerate(((454, 430), (560, 488), (510, 500), (446, 488))):
        goods = [[SKAMPI, SKAMPI, (170, 180, 196)], [(220, 60, 50), (120, 180, 80), (236, 160, 60)],
                 [GRAPE, PUMPKIN, (110, 60, 110)], [(236, 220, 160), (200, 160, 90)]][i]
        put(stall([(200, 70, 60), (70, 110, 160), (90, 150, 90), (220, 170, 60)][i], goods), x, y)
    # the harbour: boats, racks of drying fish and nets, traps, bollards, crates
    boats = [(boat(), 748, 708), (boat((230, 200, 140), (190, 70, 50), True), 752, 752), (boat(), 660, 724),
             (boat((210, 226, 236), (60, 120, 90)), 900, 712), (boat((240, 236, 226), (190, 70, 50), True), 902, 760),
             (boat(length=30), 800, 700), (boat((236, 230, 200), (70, 110, 160), length=34), 620, 704),
             (boat((240, 236, 226), (60, 120, 90), True), 250, 760)]
    for b, x, y in boats:
        put(b, x, y, "boat")
    for x, fish in ((604, False), (790, True), (936, False), (960, True)):
        put(drying_rack(fish), x, 670)
    # The traps leave the way onto both piers (PIERS) open.
    for x in (668, 760, 830, 900):
        put(traps_prop(), x, 676)
    for x in range(610, 990, 46):
        if not any(a[0] - 8 < x < b[0] for a, b in PIERS):
            put(bollard(), x, 682)
    for x, y in ((760, 660), (772, 664), (840, 658)):
        put(crate(), x, y)
    put(drying_rack(False), 300, 700)
    put(traps_prop(), 360, 700)
    # olives and cypresses (evergreen) and oaks and almonds in autumn colours round the village
    r = random.Random(12)
    for _ in range(70):
        x, y = r.randint(0, W - 30), r.randint(20, 470)
        inside_village = blocked_mask([]).getpixel((min(W - 1, x + 14), min(H - 1, y))) == 0
        if inside_village or 20 < x < 300 and 140 < y < 360 or x > 1060 and y > 220 or 290 < x < 1070 and y > 120:
            continue
        k = r.random()
        put(olive_tree(r.choice((22, 26, 30))) if k < .45 else cypress() if k < .65 else autumn_tree(r.randrange(10 ** 6)), x, y, "tree")
    # the Kiwis' ship on the headland
    put(kiwi_ship(), 1124, 372, "kiwi_ship")
    # people
    put(load_sprite(ROOT / "assets/art/player_blue.png"), 214, 296, "person")
    put(load_sprite(ROOT / "assets/art/smokva/donat.png"), 232, 304, "person")
    put(load_sprite(ROOT / "assets/art/engineeria/davor.png"), 196, 306, "person")
    put(load_sprite(ROOT / "assets/art/iskra/npcs/veki.png"), 160, 300, "person")
    put(opto(), 448, 446, "person")
    put(dalibor(), 700, 244, "person")
    for i, (x, y) in enumerate(((1130, 400), (1156, 410), (1196, 404), (1224, 396))):
        put(kiwi(), x, y, "person")
    vs = villagers()
    for i, (x, y) in enumerate(((520, 470), (580, 420), (640, 672), (680, 662), (850, 666), (920, 668), (300, 694),
                                (130, 690), (150, 712), (560, 330), (880, 470), (400, 400), (720, 400), (980, 600))):
        put(vs[i % len(vs)], x, y, "person")
    for x, y in ((596, 452), (764, 668), (186, 690), (700, 216)):
        put(cat(), x, y, "flat")
    for i, (x, y) in enumerate(((520, 432), (666, 300), (930, 486))):  # people sweeping leaves
        put(sweeper(vs[(i + 2) % len(vs)]), x, y, "person")
        put(leaf_pile(), x + 18, y + 2, "flat")

    # where leaves can lie: the ground, but not the house fronts; the roofs and terraces as well
    leafmask = Image.new("L", (W, H), 0)
    lm = ImageDraw.Draw(leafmask)
    lm.polygon(VILLAGE, fill=255)
    lm.polygon(QUAY, fill=255)
    for pts, width, _ in STREETS:
        lm.line(pts, fill=255, width=width, joint="curve")
    lm.rectangle(TAVERN_TERRACE, fill=255)
    all_specs = route + [OPTO_HOUSE, ARCH_HOUSE] + houses
    for hs in all_specs:
        ft = hs["bottom"] - hs["floors"] * FH
        lm.rectangle((hs["x"], ft, hs["x"] + hs["w"], hs["bottom"]), fill=0)
    for key, (fn, x, bottom) in SPECIAL.items():
        lm.rectangle(sprite_rect(fn(), x, bottom), fill=0)
    for hs in all_specs:
        ft = hs["bottom"] - hs["floors"] * FH
        rh = roof_height(hs["roof"])
        lm.rectangle((hs["x"] + 2, ft - rh + 2, hs["x"] + hs["w"] - 2, ft - 1), fill=255)
    return sprites, route, houses, leafmask


def exterior():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    sprites, route, houses, leafmask = village(img)
    all_specs = route + [OPTO_HOUSE, ARCH_HOUSE] + houses
    # a low sun from the west: long soft shadows to the east of each house
    sh = Image.new("RGBA", (W, H))
    sd = ImageDraw.Draw(sh)
    for hs in all_specs:
        ft = hs["bottom"] - hs["floors"] * FH
        sd.polygon([(hs["x"] + hs["w"], ft + 4), (hs["x"] + hs["w"] + 10, ft + 10), (hs["x"] + hs["w"] + 10, hs["bottom"] + 2),
                    (hs["x"] + hs["w"], hs["bottom"])], fill=(40, 30, 50, 46))
    img.alpha_composite(sh)

    sprites.sort(key=lambda s: s[0])
    chimneys = []
    for bottom, sprite, x, _kind in sprites:
        if sprite.width < 60:
            shadow(img, x + 4, bottom - 3, x + sprite.width + 4, bottom + 3)
        top = int(bottom - sprite.height + 1)
        img.alpha_composite(sprite, (int(x), top))
        if "chimney" in sprite.info:
            cx, cy = sprite.info["chimney"]
            chimneys.append((int(x) + cx, top + cy))
    scatter_leaves(img, leafmask, 3200, 51)
    # smoke from a few chimneys, blown east
    smoke = Image.new("RGBA", (W, H))
    smd = ImageDraw.Draw(smoke)
    sr = random.Random(23)
    for cx, cy in chimneys:
        if sr.random() < .45:
            for k in range(5, -1, -1):
                rr = 3 + k
                px, py = cx + k * 5, cy + 1 - k * 5
                smd.ellipse((px - rr, py - rr, px + rr, py + rr), fill=SMOKE + (230 - k * 30,),
                            outline=(110, 108, 122, 200 - k * 30))
    img.alpha_composite(smoke)
    d = ImageDraw.Draw(img)
    # leaves floating in the harbour by the quay, and a few blowing in the wind
    for _ in range(220):
        x, y = sr.randint(600, 1000), sr.randint(690, 750)
        if img.getpixel((x, y))[2] > 120:  # only on the water
            d.rectangle((x, y, x + 1, y + 1), fill=sr.choice(AUTUMN))
    for _ in range(45):
        x, y = sr.randint(280, 1100), sr.randint(120, 660)
        d.arc((x - 8, y - 3, x, y + 3), 200, 340, fill=(236, 226, 200))
        d.rectangle((x, y, x + 1, y + 1), fill=sr.choice(AUTUMN))
    autumn_light(img)
    d = ImageDraw.Draw(img)
    # plank bridges over the alleys of the route row, and the route itself
    pts = []
    first, last = route[0], route[-1]
    pts.append((last["x"] + last["w"] + 6, last["bottom"] + 6))  # foot of the ladder
    pts.append((last["x"] + last["w"] + 6, roof_walk(last)[1]))
    for a, b in zip(route[::-1], route[::-1][1:]):  # east to west
        ax, ay = roof_walk(a)
        bx, by = roof_walk(b)
        pts.append((ax, ay))
        gap = a["x"] - (b["x"] + b["w"])
        if gap > 2:
            plank_bridge(d, b["x"] + b["w"] - 3, a["x"] + 3, (ay + by) / 2)
            for k in range(4):  # leaves caught on the planks
                d.point((b["x"] + b["w"] + sr.randint(-2, gap + 2), (ay + by) / 2 + sr.randint(-2, 2)), fill=sr.choice(AUTUMN))
    pts.append(roof_walk(first))
    pts.append((first["x"] - 9, first["bottom"] - first["floors"] * FH))
    pts.append((first["x"] - 12, first["bottom"] + 6))
    dashed(d, pts, WHITE, 6, 3, 4)
    dashed(d, pts, ROUTE, 6, 3, 2)
    # the Kiwis' way into the village
    dashed(d, [(1130, 404), (1090, 380), (1060, 362), (1010, 344)], KIWI_GREEN, 6, 4, 3)
    d.polygon([(1010, 344), (1020, 338), (1018, 350)], fill=KIWI_GREEN, outline=INK)
    # connection points that start on the street
    ox, ob = OPTO_HOUSE["x"], OPTO_HOUSE["bottom"]
    marker(d, ox + 8, ob + 8, 1)
    marker(d, ox + OPTO_HOUSE["w"] + 14, ob + 6, 2)
    marker(d, 206, 700, 5)
    marker(d, 268, 694, 6)
    marker(d, 650, 652, 7)
    marker(d, last["x"] + last["w"] + 6, last["bottom"] + 12, 9)
    marker(d, first["x"] - 20, first["bottom"] + 8, 10)
    # names of the places
    for text, x, y in (("LANDING (the Lasta)", 150, 312), ("SQUARE: Opto at the stall", 512, 512), ("OPTO'S HOUSE", 686, 120),
                       ("HARBOUR", 800, 800), ("TAVERN", 190, 612), ("NET LOFT", 666, 568), ("FISH MARKET", 902, 590),
                       ("KIWIS' SHIP", 1186, 300), ("CHAPEL", 518, 116), ("ROOFTOP ROUTE", 890, 324), ("HEADLAND", 1200, 440),
                       ("TOWER HOUSE", 1024, 452), ("BOAT HOUSE", 358, 476), ("ARCH OVER THE STAIRS", 488, 612)):
        sign(img, x, y, text, bg=GOLD, fg=INK)
    sign(img, 70, 12, "SKAMP", bg=INK)
    return img, route, houses


def autumn_light(img):
    """Warm, low afternoon light from the west over a slightly grey sky."""
    warm = Image.new("RGBA", img.size)
    wd = ImageDraw.Draw(warm)
    for x in range(0, img.width, 8):
        a = int(34 - 22 * x / img.width)
        wd.rectangle((x, 0, x + 8, img.height), fill=(255, 168, 80, a))
    img.alpha_composite(warm)
    img.alpha_composite(Image.new("RGBA", img.size, (120, 120, 130, 14)))
    return img


# ---------- upper floors and rooms (separate areas, at 1x; the sheet shows them at 2x) ----------

def room(w, h, floor="wood"):
    img, d = canvas(w, h)
    if floor == "wood":
        for y in range(0, h, 4):
            d.rectangle((0, y, w, y + 3), fill=WOOD_LIGHT if (y // 4) % 2 else (156, 112, 72))
            d.line(((y * 7) % w, y, (y * 7) % w, y + 3), fill=WOOD)
    elif floor == "stone":
        r = random.Random(w * h)
        d.rectangle((0, 0, w, h), fill=STONE_DARK)
        for y in range(0, h, 6):
            for x in range(-(y % 12) // 2, w, 9):
                d.rectangle((x, y, x + 7, y + 4), fill=shade(STONE, r.choice((-20, -10, 0))))
    else:  # roof terrace tiles
        for y in range(0, h, 6):
            for x in range(0, w, 6):
                d.rectangle((x, y, x + 5, y + 5), fill=TERRACE if (x + y) // 6 % 2 else TERRACE_LINE)
    d.rectangle((0, 0, w - 1, 7), fill=STONE if floor != "terrace" else STONE_LIGHT)
    d.line((0, 7, w - 1, 7), fill=STONE_DARK)
    d.rectangle((0, 0, w - 1, h - 1), outline=INK, width=2)
    return img, d


def stairs(d, b, down=False):
    x0, y0, x1, y1 = b
    d.rectangle(b, fill=INK if down else STONE_DARK)
    for i, y in enumerate(range(y0 + 1, y1, 3)):
        c = shade(STONE_LIGHT, -i * 14) if down else shade(STONE, i * 6)
        d.rectangle((x0 + 1, y, x1 - 1, y + 1), fill=c)
    d.rectangle(b, outline=INK)


def ladder_v(d, x, y0, y1):
    d.line((x, y0, x, y1), fill=WOOD_DARK)
    d.line((x + 5, y0, x + 5, y1), fill=WOOD_DARK)
    for y in range(y0 + 1, y1, 3):
        d.line((x, y, x + 5, y), fill=WOOD_LIGHT)


def hatch_box(d, x, y):
    d.rectangle((x, y, x + 10, y + 8), fill=INK, outline=WOOD_DARK)
    ladder_v(d, x + 2, y + 1, y + 7)


def bed(d, x, y, cover):
    d.rectangle((x, y, x + 10, y + 16), fill=cover, outline=INK)
    d.rectangle((x + 1, y + 1, x + 9, y + 4), fill=WHITE)


def tbl(d, x, y, w=12, h=8, chairs=True):
    if chairs:
        for cx, cy in ((x - 4, y + 2), (x + w + 1, y + 2), (x + w // 2 - 1, y - 4), (x + w // 2 - 1, y + h + 1)):
            d.rectangle((cx, cy, cx + 3, cy + 3), fill=WOOD_DARK, outline=INK)
    d.rectangle((x, y, x + w, y + h), fill=WOOD, outline=INK)


def door_gap(d, x, y, w=8, side="bottom"):
    if side == "bottom":
        d.rectangle((x, y - 2, x + w, y), fill=DOOR)
    else:
        d.rectangle((x - 2, y, x, y + w), fill=DOOR)


def opto_cellar():
    """Ground floor: the cellar (konoba). Barrels, nets, traps, oars and an old locked chest."""
    img, d = room(70, 52, "stone")
    for i in range(4):
        b = barrel()
        img.alpha_composite(b, (4 + i * 10, 10))
    net_patch(d, (48, 10, 66, 22))
    for i in range(5):
        trap(d, 6 + (i % 3) * 9, 30 + (i // 3) * 6)
    d.line((40, 30, 62, 44), fill=WOOD_LIGHT, width=2)  # oars
    d.line((42, 28, 64, 42), fill=WOOD_LIGHT, width=2)
    d.rectangle((50, 26, 64, 34), fill=(96, 74, 60), outline=INK)  # Dalibor's old locked chest
    d.line((50, 29, 64, 29), fill=(70, 68, 76))
    d.point((57, 31), fill=GOLD)
    door_gap(d, 30, 51, 10)
    return img, [(35, 46, 1)], "GROUND FLOOR: CELLAR"


def opto_kitchen():
    """First floor: kitchen and table, reached by the outside stairs; inner stairs go up."""
    img, d = room(70, 52, "wood")
    d.rectangle((4, 8, 22, 18), fill=STONE, outline=INK)  # the open hearth
    d.rectangle((8, 10, 18, 16), fill=INK)
    d.ellipse((10, 11, 16, 16), fill=(240, 120, 40))
    d.rectangle((26, 8, 38, 14), fill=WOOD_DARK, outline=INK)  # cupboard
    d.rectangle((40, 8, 48, 13), fill=WHITE, outline=INK)  # sink under the window
    tbl(d, 22, 28, 16, 10)
    stairs(d, (54, 9, 66, 26))
    d.rectangle((2, 36, 10, 48), fill=(196, 120, 80), outline=INK)  # a bench with cushions
    door_gap(d, 54, 51, 10)
    return img, [(59, 44, 2), (60, 18, 3)], "1ST FLOOR: KITCHEN"


def opto_bedrooms():
    """Second floor: Opto's room and Dalibor's room, a landing with the stairs and the roof ladder."""
    img, d = room(70, 52, "wood")
    d.rectangle((32, 8, 34, 50), fill=STONE, outline=INK)  # the wall between the rooms
    d.rectangle((32, 32, 34, 42), fill=WOOD_LIGHT)  # doorway
    bed(d, 4, 10, (96, 150, 150))  # Opto's
    d.rectangle((18, 10, 28, 16), fill=WOOD, outline=INK)  # shelf of odds and ends
    d.point((20, 12), fill=SKAMPI)
    d.point((24, 12), fill=GLASS_LIGHT)
    d.rectangle((4, 38, 12, 46), fill=WOOD_DARK, outline=INK)  # chest
    bed(d, 41, 32, (66, 92, 70))  # Dalibor's
    d.rectangle((38, 10, 52, 18), fill=WOOD, outline=INK)  # desk with papers and a lamp
    d.rectangle((40, 11, 44, 14), fill=WHITE)
    d.point((50, 11), fill=GOLD)
    stairs(d, (54, 9, 66, 26), down=True)
    hatch_box(d, 54, 36)
    return img, [(60, 18, 3), (59, 40, 4)], "2ND FLOOR: BEDROOMS"


def opto_terrace():
    """Roof terrace: a vine pergola, pots, laundry, the water tank and two chairs."""
    img, d = room(70, 52, "terrace")
    d.rectangle((0, 0, 69, 51), outline=STONE, width=3)
    d.rectangle((0, 0, 69, 51), outline=INK)
    for x in range(8, 44, 8):  # pergola beams and the vine
        d.line((x, 10, x, 34), fill=WOOD_DARK)
    r = random.Random(8)
    for _ in range(60):
        d.point((r.randint(6, 44), r.randint(10, 34)), fill=r.choice((BRICK, ORANGE, DARK_RED, GRAPE)))
    d.rectangle((14, 20, 30, 26), fill=WOOD, outline=INK)
    laundry(d, 6, 40, 42, r)
    for x in (48, 54, 60):
        pot(d, x, 42, x % 2 == 0)
    d.ellipse((50, 8, 64, 20), fill=(170, 176, 186), outline=INK)
    hatch_box(d, 54, 26)
    return img, [(59, 30, 4)], "ROOF TERRACE"


def tavern_room():
    img, d = room(84, 54, "stone")
    d.rectangle((4, 9, 24, 20), fill=STONE, outline=INK)  # the grill under the chimney
    d.rectangle((7, 12, 21, 17), fill=INK)
    for x in range(8, 21, 3):
        d.point((x, 14), fill=(240, 120, 40))
    d.rectangle((28, 20, 56, 25), fill=WOOD_DARK, outline=INK)  # counter
    for i in range(3):
        img.alpha_composite(barrel(), (60 + i * 7, 9))
    tbl(d, 10, 34, 12, 8)
    tbl(d, 34, 36, 12, 8)
    tbl(d, 60, 34, 12, 8)
    door_gap(d, 36, 53, 12)
    d.rectangle((0, 24, 2, 40), fill=WOOD)  # side door to the terrace on posts
    return img, [(42, 47, 5)], "TAVERN: ROOM AND GRILL"


def tavern_upper():
    img, d = room(84, 54, "wood")
    d.rectangle((2, 40, 81, 51), fill=SEA)  # the sea below the balcony
    d.rectangle((2, 38, 81, 44), fill=WOOD, outline=INK)  # balcony
    for x in range(4, 82, 4):
        d.line((x, 44, x, 46), fill=WOOD_DARK)
    tbl(d, 10, 16, 12, 8)
    tbl(d, 36, 16, 12, 8)
    tbl(d, 60, 22, 12, 8)
    door_gap(d, 78, 12, 10, "right")
    d.rectangle((80, 12, 83, 22), fill=DOOR)
    return img, [(74, 17, 6)], "TAVERN: UPPER ROOM"


def loft_store():
    img, d = room(70, 52, "stone")
    b = boat(length=40)
    img.alpha_composite(b, (6, 20))
    for x in (10, 38):
        d.rectangle((x, 34, x + 3, 38), fill=WOOD_DARK)
    for i in range(6):
        trap(d, 50 + (i % 2) * 9, 10 + (i // 2) * 6)
    ladder_v(d, 58, 32, 48)
    d.rectangle((14, 49, 36, 51), fill=WOOD)
    return img, [(25, 44, 7), (52, 40, 8)], "NET LOFT: BOAT STORE"


def loft_upper():
    img, d = room(70, 52, "wood")
    for y in (14, 28):
        d.line((4, y, 52, y), fill=INK)
        net_patch(d, (6, y + 1, 50, y + 9))
    hatch_box(d, 54, 36)
    d.rectangle((30, 48, 46, 51), fill=WOOD_DARK)  # loft door over the quay, with the hoist
    return img, [(59, 40, 8)], "NET LOFT: UPPER LOFT"


def roof_level(route, figures=True):
    """The rooftop route as its own area: the roofs of the row seen from straight above, the
    alleys between them, plank bridges, short ladders where one roof is a storey higher, the
    ladder up from the street at the east end (9) and the stairs down at the west end (10).
    figures=False leaves out the people and the storey labels (for the game's map)."""
    x_start = route[0]["x"] - 24
    w = route[-1]["x"] + route[-1]["w"] - x_start + 24
    img, d = canvas(w, 96)
    d.rectangle((0, 0, w, 96), fill=FLOOR)
    d.rectangle((0, 70, w, 96), fill=PAVE)  # the upper street far below, seen past the roof edges
    d.line((0, 70, w, 70), fill=PAVE_EDGE)
    r = random.Random(61)
    marks = []
    for k, h in enumerate(route):
        x0, x1 = h["x"] - x_start, h["x"] + h["w"] - x_start - 1
        y0, y1 = 18, 66
        rc, rd = ROOFS[h["roofc"] % 4]
        if h["roof"] == "tile":
            d.rectangle((x0, y0, x1, y1), fill=rc, outline=INK)
            for y in range(y0 + 2, y1, 3):
                d.line((x0 + 1, y, x1 - 1, y), fill=rd)
            d.line((x0, (y0 + y1) // 2, x1, (y0 + y1) // 2), fill=shade(rc, 40), width=2)  # ridge
            d.rectangle((x0 + 1, ROOF_PLANKS[0], x1 - 1, ROOF_PLANKS[1]), fill=WOOD_LIGHT, outline=INK)  # planks along the ridge
            for x in range(x0 + 4, x1, 4):
                d.line((x, ROOF_PLANKS[0] + 1, x, ROOF_PLANKS[1] - 1), fill=WOOD_DARK)
            d.rectangle((x0 + 6, 22, x0 + 12, 30), fill=STONE, outline=INK)  # chimney
        else:
            d.rectangle((x0, y0, x1, y1), fill=TERRACE, outline=INK)
            for y in range(y0 + 3, y1, 5):
                d.line((x0 + 2, y, x1 - 2, y), fill=TERRACE_LINE)
            d.rectangle((x0, y0, x1, y1), outline=STONE, width=2)
            d.rectangle((x0, y0, x1, y1), outline=INK)
            if k % 2 == 0:
                d.ellipse((x1 - 14, y0 + 4, x1 - 3, y0 + 14), fill=(170, 176, 186), outline=INK)  # water tank
                pot(d, x0 + 4, y1 - 8, True)
            else:
                laundry(d, x0 + 3, x1 - 3, y0 + 8, r)
                pot(d, x1 - 8, y1 - 8)
        if figures:
            d.text((x0 + 3, y1 - 13 if h["roof"] == "tile" else y0 + 2), f"{h['floors']}F", font=FONT, fill=INK)
    for a, b in zip(route, route[1:]):
        xa, xb = a["x"] + a["w"] - x_start, b["x"] - x_start
        if xb - xa > 2:
            plank_bridge(d, xa - 3, xb + 3, sum(ROOF_PLANKS) // 2, (ROOF_PLANKS[1] - ROOF_PLANKS[0]) // 2)
        else:  # the roofs touch: a wide step over their low walls
            d.rectangle((xa - 5, ROOF_PLANKS[0], xb + 4, ROOF_PLANKS[1]), fill=WOOD, outline=INK)
            for y in range(ROOF_PLANKS[0] + 3, ROOF_PLANKS[1], 3):
                d.line((xa - 4, y, xb + 3, y), fill=WOOD_LIGHT)
    first, last = route[0], route[-1]
    ex = last["x"] + last["w"] - x_start
    ladder_v(d, ex + 4, 30, 80)
    marks.append((ex + 7, 86, 9))
    sx = first["x"] - x_start
    d.polygon([(sx - 2, 30), (sx - 12, 30), (sx - 12, 82), (sx - 2, 82)], fill=WOOD, outline=INK)
    for y in range(33, 82, 3):
        d.line((sx - 11, y, sx - 3, y), fill=WOOD_LIGHT)
    marks.append((sx - 7, 88, 10))
    for _ in range(w * 2):  # fallen leaves on the roofs, planks and the street below
        d.point((r.randrange(w), r.randrange(96)), fill=r.choice(AUTUMN))
    for x, y, who in ((ex - 30, 50, kiwi()), (ex - 90, 46, kiwi()), (sx + 60, 46, load_sprite(ROOT / "assets/art/player_blue.png")),
                      (sx + 80, 50, load_sprite(ROOT / "assets/art/smokva/donat.png"))) if figures else ():
        if who is not None:
            img.alpha_composite(who, (int(x), int(y - who.height)))
    return img, marks


def opto_section():
    """Opto's house cut through from the side: cellar, kitchen, bedrooms, roof terrace, and the
    outside stairs on the street side."""
    img, d = canvas(170, 160)
    d.rectangle((0, 0, 170, 160), fill=(204, 212, 218))  # grey autumn sky
    d.rectangle((0, 146, 170, 160), fill=PAVE)  # the street and the yard
    d.line((0, 146, 170, 146), fill=PAVE_EDGE)
    x0, x1 = 54, 150
    floors = [(146, 114), (114, 82), (82, 50)]
    stone_wall(d, (x0 - 4, 44, x1 + 4, 146), STONE, random.Random(4))
    for (yb, yt), col in zip(floors, ((150, 140, 124), (212, 180, 140), (222, 204, 170))):
        d.rectangle((x0, yt + 3, x1, yb - 1), fill=col)
        d.rectangle((x0 - 4, yb - 2, x1 + 4, yb + 1), fill=WOOD_DARK)  # floor beams
    # roof terrace: parapet, pergola, plants
    d.rectangle((x0 - 4, 46, x1 + 4, 50), fill=STONE_LIGHT, outline=INK)
    d.rectangle((x0 - 4, 38, x0, 46), fill=STONE, outline=INK)
    d.rectangle((x1, 38, x1 + 4, 46), fill=STONE, outline=INK)
    d.line((x0 + 20, 46, x0 + 20, 22), fill=WOOD_DARK, width=2)
    d.line((x0 + 60, 46, x0 + 60, 22), fill=WOOD_DARK, width=2)
    d.line((x0 + 16, 22, x0 + 64, 22), fill=WOOD_DARK, width=2)
    r = random.Random(2)
    for _ in range(50):
        d.point((r.randint(x0 + 14, x0 + 66), r.randint(16, 26)), fill=r.choice((BRICK, ORANGE, DARK_RED, GRAPE)))
    for x in (x0 + 70, x0 + 80):
        pot(d, x, 41, True)
    # cellar: barrels and the chest
    for x in range(x0 + 4, x0 + 40, 10):
        img.alpha_composite(barrel(), (x, 132))
    d.rectangle((x1 - 22, 136, x1 - 6, 144), fill=(96, 74, 60), outline=INK)
    # kitchen: hearth, table
    d.rectangle((x1 - 20, 92, x1 - 4, 112), fill=STONE_DARK, outline=INK)
    d.ellipse((x1 - 16, 104, x1 - 8, 111), fill=(240, 120, 40))
    d.rectangle((x0 + 30, 102, x0 + 54, 105), fill=WOOD, outline=INK)
    d.line((x0 + 34, 105, x0 + 34, 112), fill=WOOD_DARK)
    d.line((x0 + 50, 105, x0 + 50, 112), fill=WOOD_DARK)
    # inner stairs kitchen -> bedrooms
    for i in range(8):
        d.rectangle((x0 + 60 + i * 3, 110 - i * 4, x0 + 64 + i * 3, 112 - i * 4), fill=WOOD_LIGHT, outline=INK)
    # bedrooms: beds
    d.rectangle((x0 + 4, 74, x0 + 26, 80), fill=(96, 150, 150), outline=INK)
    d.rectangle((x1 - 30, 74, x1 - 8, 80), fill=(66, 92, 70), outline=INK)
    # ladder bedrooms -> roof hatch
    ladder_v(d, x0 + 40, 48, 81)
    # outside stairs (balatura) on the street side up to the kitchen door
    d.polygon([(x0 - 4, 113), (x0 - 18, 113), (x0 - 44, 146), (x0 - 4, 146)], fill=STONE_LIGHT, outline=INK)
    for k in range(1, 11):
        y = 113 + k * 3
        d.line((x0 - 18 - k * 26 // 11, y, x0 - 5, y), fill=STONE_DARK)
    d.rectangle((x0 - 4, 96, x0, 113), fill=DOOR, outline=INK)
    arched_door(d, x0 - 14, 145, 9, 16, WOOD_DARK)  # the cellar door, under the stair landing
    marks = [(x0 - 10, 152, 1), (x0 - 34, 132, 2), (x0 + 72, 96, 3), (x0 + 30, 64, 4)]
    for who, x, y in ((dalibor(), x0 + 8, 112), (opto(), x0 + 86, 46)):
        img.alpha_composite(who, (x, y - who.height))
    return img, marks


def plan_view(route, houses):
    """The ground level from straight above at half size: what is floor, street, water and building."""
    img = Image.new("RGBA", (W, H), SEA + (255,))
    d = ImageDraw.Draw(img)
    d.polygon([(x, y - 4) for x, y in COAST] + [(W, 0), (0, 0)], fill=MAQUIS)
    d.polygon(MEADOW_POLY, fill=MEADOW)
    d.polygon(HEADLAND, fill=ROCK)
    d.polygon(VILLAGE, fill=FLOOR)
    d.polygon(QUAY, fill=PAVE)
    for a, b in PIERS:
        d.rectangle((a[0], a[1], b[0], b[1]), fill=WOOD_LIGHT)
    d.line(BREAKWATER, fill=ROCK_DARK, width=18)
    d.rectangle(TAVERN_TERRACE, fill=WOOD_LIGHT)
    for pts, width, kind in STREETS:
        d.line(pts, fill=DIRT if kind == "dirt" else PAVE, width=width, joint="curve")
    d.polygon(SQUARE, fill=PAVE)
    for hs in houses + [OPTO_HOUSE, ARCH_HOUSE]:
        rc = ROOFS[hs["roofc"] % 4][0]
        d.rectangle((hs["x"], hs["bottom"] - house_height(hs), hs["x"] + hs["w"], hs["bottom"]), fill=shade(rc, -10), outline=INK, width=2)
    for hs in route:
        d.rectangle((hs["x"], hs["bottom"] - house_height(hs), hs["x"] + hs["w"], hs["bottom"]), fill=(236, 120, 100), outline=INK, width=2)
    for key, (fn, x, bottom) in SPECIAL.items():
        sp = fn()
        d.rectangle((x + 4, bottom - sp.height + 10, x + sp.width - 4, bottom), fill=(150, 120, 100), outline=INK, width=2)
    oh = OPTO_HOUSE
    d.rectangle((oh["x"], oh["bottom"] - house_height(oh), oh["x"] + oh["w"], oh["bottom"]), fill=GOLD, outline=INK, width=3)
    d.rectangle((70, 220, 235, 300), fill=(150, 150, 160), outline=INK, width=2)  # the Lasta
    d.ellipse((1124, 300, 1270, 372), fill=KIWI_BROWN, outline=INK, width=2)  # the Kiwis' ship
    return img.resize((W // 2, H // 2), Image.BOX)


LEGEND = [
    "1  Opto's front door: street -> cellar",
    "2  Outside stairs: street -> kitchen (1st floor)",
    "3  Inner stairs: kitchen <-> bedrooms (2nd floor)",
    "4  Ladder and hatch: bedrooms <-> roof terrace",
    "5  Tavern door: shore street -> tavern room",
    "6  Tavern outside stairs: shore street -> upper room",
    "7  Net loft door: quay -> boat store",
    "8  Net loft ladder: boat store <-> upper loft",
    "9  Ladder: upper street -> rooftop route (east end)",
    "10 Wooden stairs: rooftop route -> upper street (west end)",
]


def levels_sheet(concept, route, houses):
    sheet = Image.new("RGBA", (1460, 1200), (40, 34, 58, 255))
    d = ImageDraw.Draw(sheet)

    def label(x, y, title):
        d.rectangle((x, y, x + int(d.textlength(title, font=FONT)) + 8, y + 13), fill=GOLD, outline=INK)
        d.text((x + 4, y + 1), title, font=FONT, fill=INK)

    def panel(img, x, y, scale, title, marks=(), note=""):
        big = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
        sheet.alpha_composite(big, (x, y + 18))
        label(x, y, title)
        for mx, my, n in marks:
            marker(d, x + mx * scale, y + 18 + my * scale, n, 8)
        if note:
            d.text((x, y + 22 + big.height), note, font=FONT, fill=CREAM)
        return big

    # ground plan of the whole village at half size
    plan = plan_view(route, houses)
    sheet.alpha_composite(plan, (20, 28))
    label(20, 10, "GROUND LEVEL (plan, half size)")
    for text, x, y in (("LANDING", 150, 330), ("SQUARE", 512, 452), ("OPTO", 686, 110), ("TAVERN", 196, 620),
                       ("HARBOUR", 800, 760), ("KIWIS", 1196, 300), ("CHAPEL", 518, 120), ("NET LOFT", 666, 600),
                       ("ROOF ROW", 890, 190)):
        sign(sheet, 20 + x // 2, 28 + y // 2, text)
    first, last = route[0], route[-1]
    ox, ob = OPTO_HOUSE["x"], OPTO_HOUSE["bottom"]
    for n, (x, y) in {1: (ox + 8, ob + 10), 2: (ox + OPTO_HOUSE["w"] + 16, ob + 6), 5: (206, 700), 6: (268, 694),
                      7: (650, 652), 9: (last["x"] + last["w"] + 6, last["bottom"] + 12), 10: (first["x"] - 20, first["bottom"] + 8)}.items():
        marker(d, 20 + x // 2, 28 + y // 2, n, 7)
    d.text((20, 482), "Red: the row whose roofs make the rooftop route. Gold: Opto's house. Brown: tavern, net loft, fish market,\n"
                      "chapel and the odd houses. Numbers are the doors, stairs and ladders that lead to separate areas.",
           font=FONT, fill=CREAM)

    roof_img, roof_marks = roof_level(route)
    panel(roof_img, 700, 10, 2, "ROOF LEVEL: the rooftop route (separate area)", roof_marks,
          "Roofs of the row, from straight above. Flat terraces and tiled roofs with planks along the ridge.\n"
          "Plank bridges cross the alleys; a short ladder where a roof is one storey (F) higher.\n"
          "Up from the street by the ladder (9), down by the wooden stairs (10). Kiwis come from the east.")

    sec, sec_marks = opto_section()
    panel(sec, 700, 290, 2, "OPTO'S HOUSE, CUT THROUGH", sec_marks,
          "Cellar on the street; outside stone stairs\n(balatura) up to the kitchen door; inner\n"
          "stairs to the bedrooms; a ladder to the roof\nterrace. Dalibor in the kitchen, Opto on the roof.")
    for k, fn in enumerate((opto_cellar, opto_kitchen, opto_bedrooms, opto_terrace)):
        img, marks, title = fn()
        panel(img, 1060 + (k % 2) * 160, 290 + (k // 2) * 150, 2, title, marks)

    crop = concept.crop((600, 150, 1070, 350))
    panel(crop, 20, 730, 2, "A STREET, CLOSER: the upper street and the rooftop row (2x)", (),
          "Tall narrow houses wall to wall, galleries, nets and traps by the doors. The red line is the rooftop route: ladder (9) at the east end,\n"
          "plank bridges over the alleys, wooden stairs (10) down at the west end, by the stair lane that climbs to Opto's house.")
    for k, fn in enumerate((tavern_room, tavern_upper, loft_store, loft_upper)):
        img, marks, title = fn()
        panel(img, 990 + (k % 2) * 190, 730 + (k // 2) * 150, 2, title, marks)
    label(20, 530, "CONNECTIONS (numbers on both sheets)")
    d.text((20, 550), "\n".join(LEGEND), font=FONT, fill=CREAM, spacing=3)
    return sheet


def main():
    img, route, houses = exterior()
    sheet = Image.new("RGBA", (W, H + 70), (40, 34, 58, 255))
    sheet.alpha_composite(img, (0, 0))
    d = ImageDraw.Draw(sheet)
    d.text((12, H + 8), "Skamp, an independent fishing village with an autumn look. West: the meadow where the Lasta lands. Middle: the square and market (Opto at the langoustine stall).\n"
                        "North: Opto's house at the top of a stair lane, the chapel. South-west: the tavern on the shore. South-east: the harbour.\n"
                        "East: the headland where the Bordeu Kiwis land (green arrow: their way in). Red line: the rooftop route. Numbers: see the levels sheet.",
           font=FONT, fill=CREAM, spacing=4)
    sheet.convert("RGB").save(OUT)
    levels_sheet(img, route, houses).convert("RGB").save(LEVELS_OUT)
    print(OUT.relative_to(ROOT), LEVELS_OUT.relative_to(ROOT), len(houses), "houses")


if __name__ == "__main__":
    main()
