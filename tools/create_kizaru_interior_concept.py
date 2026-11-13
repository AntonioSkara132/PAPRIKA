#!/usr/bin/env python3
"""Concept sheets: the inside of Dvornik's Kizaru ship (ship C), where the squad fights the Admins.

The Lasta's hook catches the worn-down Kizaru ship over Smokva. Veki stays on the Lasta holding the
chain; MC, Donat, Davor and Opto cross the chain and climb in through the hole the hook tore in the
port side. Dvornik is not aboard (he waits on the Smokva pad). Aboard are a few Republic soldiers
and the two Admins, Zvonko (commentates like a sports announcer) and Mladen (quotes the rules),
each at Martin's level: level 11, 700 health. Mladen holds Krešo on a chain.

Dvornik's taste: spotless, gold trim, white carpets, navy walls, polished floors. Against it:
boot-scrapers at the doors, "Wipe your feet" signs, a cleaning cupboard, and the mud the squad
tracks in. The ship is still damaged inside: scorch, loose plates, the hook's hole.

Plans are top views, nose right, port side at the top. A plan is drawn at half size and shown at
2x, with figures at 1x, as in the game; here plans are shown at 4x with figures at 2x.

Writes:
  art/concepts/kizaru_interior_concept.png  overview: main deck, upper deck, lower deck
  art/concepts/kizaru_interior_levels.png   the ship cut open from the side, links between decks
  art/concepts/kizaru_interior_fights.png   the Admin fights, option A and option B side by side

Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import math
import random

import numpy as np
from PIL import Image, ImageDraw

from create_skamp_cast_concept import place, wrap, sprite, party, WHITE, NAVY, GOLD, GOLD_DARK
from create_otpornik_ship_art import INK, CREAM, FONT, YELLOW
from create_turtle_boarding_concept import chain_line, hook_shape
from create_dvornik_concept import (zvonko, mladen, kreso_bound, txt, tag, fade,
                                    NAVY_DARK, NAVY_LIGHT, GOLD_LIGHT, GOLD_HI, LAVENDER,
                                    IRON, IRON_DARK, MUD, RED, TITLE_FONT)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/kizaru_interior_concept.png"
LEVELS_OUT = ROOT / "art/concepts/kizaru_interior_levels.png"
FIGHTS_OUT = ROOT / "art/concepts/kizaru_interior_fights.png"

BG = (40, 34, 58, 255)
PANEL = (52, 46, 72)
SKY = (120, 150, 190)
WHITE_SHADE = (226, 222, 210)
GLASS = (170, 210, 230)
STEEL = (104, 104, 116)
STEEL_LIGHT = (140, 142, 154)
STEEL_DARK = (70, 68, 78)
SOOT = (52, 46, 58)
SOOT_LIGHT = (86, 78, 88)
WOOD = (150, 104, 64)
WOOD_DARK = (104, 70, 42)
LINK = (240, 140, 60)  # the orange of the stair and ladder markers
MUD_LIGHT = (132, 98, 62)

MW, MH = 800, 228  # plan grid; every deck uses the same x and y, so stairs line up
# The furniture in decor_main, decor_upper and decor_lower and the numbers in OLD_NUM_AT were drawn
# 16 px further right and 16 px higher than the rooms they are in; DX, DY move them into place.
DX, DY = -16, 16

# ---------- the rooms ----------
# Numbers follow the party's way through the ship (option A). Shapes are in plan pixels:
# ("ell", box), ("poly", points), ("rect", box, radius), ("band", points, width).
# Rooms keep a wall of about 5 plan pixels to the hull and to each other, so they fill the hull.
# The bridge (12), the Records Office (11) and the Radio Room (8) are arena-sized (at least
# 220x130 plan, 440x260 game px); everything else is small.

ROOMS = [
    (1, "main", "Hook's Hole (coat room)", "parquet", [("poly", [(120, 48), (157, 48), (158, 66), (140, 74), (122, 68)])],
     "Where the party climbs in. The hook bit through the port wall here."),
    (2, "main", "Boot Room", "marble", [("poly", [(124, 77), (134, 80), (146, 80), (160, 72), (161, 92), (154, 104), (128, 104), (118, 92)])],
     "Doormats, boot-scrapers, a \"Wipe your feet\" sign, a rack of white slippers."),
    (3, "main", "Cleaning Cupboard", "boards", [("rect", (162, 49, 175, 69), 2)],
     "Mops, buckets, polish. A soldier hides in it."),
    (4, "main", "White Carpet Gallery", "carpet", [("band", [(170, 108), (160, 118), (140, 124), (124, 120), (120, 114)], 14)],
     "Portraits of Dvornik, velvet ropes. The mud shows best here."),
    (5, "main", "Hall of Mirrors", "marble", [("ell", (80, 88, 116, 128))],
     "Round, mirrors all round the wall, a spiral stair up in the middle."),
    (6, "upper", "Tea Salon", "carpet", [("poly", [(91, 77), (152, 77), (157, 100), (150, 124), (94, 124), (91, 100)])],
     "A white piano, tea tables with white cloths."),
    (7, "upper", "Promenade", "parquet", [("poly", [(49, 59), (158, 59), (161, 72), (49, 72)])],
     "The walk along the port rail under the striped awning."),
    (8, "upper", "Radio Room", "navy",
     [("poly", [(166, 64), (240, 58), (400, 58), (428, 90), (426, 170), (394, 198), (204, 198), (170, 170), (162, 110)])],
     "Zvonko's studio: microphone desk, speaker horns, a scoreboard. Option A: Zvonko fights here."),
    (9, "main", "Armoury", "parquet", [("poly", [(180, 49), (228, 49), (229, 72), (184, 76)])],
     "Racks of crossbow bolts, the Banishing bolts in a glass case."),
    (10, "main", "Trophy Room", "marble", [("ell", (176, 79, 226, 112))],
     "Polished boots on plinths, gold cups, a gold bust of Dvornik."),
    (11, "main", "Records Office", "carpet",
     [("poly", [(236, 49), (424, 49), (474, 74), (476, 166), (446, 193), (246, 193), (231, 150), (234, 100)])],
     "Rows of filing cabinets, the rulebook lectern. Option A: Mladen, with Krešo on his chain."),
    (12, "main", "Bridge", "navy",
     [("poly", [(490, 54), (640, 54), (752, 121), (640, 188), (490, 188), (482, 121)])],
     "Under the cockpit glass: the wheel, Dvornik's empty chair. Option B: both Admins, Krešo at the wheel."),
    (13, "main", "Polish Store", "boards", [("rect", (166, 73, 175, 90), 2)],
     "Shelves of gold polish. A dead end with a chest."),
    (14, "main", "Dressing Room", "parquet", [("poly", [(79, 49), (115, 49), (116, 72), (98, 84), (82, 82)])],
     "Wardrobes, an empty armour stand, a polishing bench."),
    (15, "main", "Back Stairs", "boards", [("ell", (64, 82, 80, 100))],
     "The servants' stairs down to the engines."),
    (16, "main", "Dvornik's Bath", "tile", [("poly", [(25, 49), (74, 49), (74, 68), (62, 84), (25, 88)])],
     "A gold-tapped bath, a gold duck. His ladder up to the bedroom."),
    (17, "main", "Laundry", "tile", [("poly", [(25, 93), (60, 92), (72, 106), (74, 133), (25, 133)])],
     "Steam press, washtubs, white shirts on a line, the laundry chute."),
    (18, "upper", "Dvornik's Bedroom", "carpet", [("poly", [(49, 77), (82, 77), (86, 86), (86, 120), (76, 125), (49, 125)])],
     "A four-poster bed with gold posts, a mirror over it."),
    (19, "lower", "Boiler Passage", "metal", [("rect", (25, 84, 79, 102), 3)], "Pipes and the boiler."),
    (20, "lower", "Engine Room", "metal", [("ell", (84, 70, 134, 114))], "The engine core, polished brass."),
    (21, "lower", "Port Engine Pod", "metal", [("ell", (82, 18, 136, 40))], "A round pod reached by a crawl tube."),
    (22, "lower", "Starboard Engine Pod", "metal", [("ell", (82, 202, 136, 224))], "The same as the port pod."),
    (23, "lower", "Galley", "boards", [("poly", [(30, 49), (99, 49), (99, 64), (88, 74), (78, 79), (25, 79), (25, 56)])],
     "Stove, pots, a soldier cooking."),
    (24, "lower", "Soldiers' Bunks", "boards", [("poly", [(25, 107), (84, 107), (86, 135), (25, 135)])],
     "Bunks. The laundry chute drops into a pile of towels here."),
    (25, "lower", "Pipe Corridor", "metal", [("poly", [(138, 84), (188, 84), (186, 102), (138, 102)])], "Pipes along both walls."),
    (26, "lower", "Brig", "carpet", [("rect", (244, 133, 332, 193), 2)], "Three cells, carpeted, a mint on each pillow."),
    (27, "lower", "Gold Store", "parquet", [("poly", [(189, 49), (238, 49), (238, 78), (228, 88), (204, 84), (192, 80)])],
     "Spare gold plates and polish."),
    (28, "lower", "Water Tanks", "metal", [("poly", [(120, 49), (184, 49), (184, 79), (146, 80), (132, 70), (120, 64)])],
     "Rainwater for the bath. Round tanks with gold gauges."),
    (29, "lower", "Winch Room", "boards", [("poly", [(492, 78), (600, 78), (636, 121), (600, 164), (492, 164), (484, 121)])],
     "The winches that draw the nose crossbows."),
    (30, "lower", "Dirty Water Room", "metal", [("poly", [(138, 107), (178, 107), (186, 120), (186, 135), (140, 135)])],
     "Where every bucket of mop water goes. Dvornik never comes down here."),
    (31, "upper", "Hat Room", "carpet", [("ell", (49, 129, 101, 197))], "Dvornik's hats on stands, one per day."),
    (32, "upper", "Card Room", "parquet", [("poly", [(106, 129), (156, 129), (162, 170), (150, 198), (108, 198)])],
     "A card table and a soldier who cheats."),
    (33, "main", "Linen Room", "tile", [("poly", [(25, 138), (70, 137), (74, 193), (25, 193)])], "White towels in stacks."),
    (34, "main", "Shoe Room", "marble", [("ell", (78, 137, 132, 193))], "Rows of polished boots, all the same."),
    (35, "main", "Ironing Room", "boards", [("poly", [(137, 137), (188, 137), (190, 193), (138, 193)])],
     "Ironing boards, a crease for every shirt."),
    (36, "main", "Servants' Hall", "boards", [("poly", [(186, 118), (226, 118), (226, 152), (234, 193), (195, 193), (193, 136), (186, 134)])],
     "Soldiers in aprons eat here."),
    (37, "lower", "Spare Parts", "metal", [("poly", [(118, 140), (180, 140), (186, 150), (186, 186), (176, 193), (122, 193)])], "Spare gears, all polished."),
    (38, "lower", "Bolt Store", "boards", [("rect", (191, 133, 239, 193), 2)], "Crates of crossbow bolts."),
    (39, "lower", "Pump Room", "metal", [("rect", (244, 49, 330, 109), 26)], "Pumps for the bath and the mop water."),
    (40, "lower", "Mop Drying Room", "boards", [("poly", [(30, 140), (92, 140), (99, 150), (99, 186), (88, 193), (25, 193), (25, 150)])],
     "Mops hang in rows to dry."),
    (41, "lower", "Anchor Locker", "boards", [("poly", [(340, 49), (410, 52), (470, 49), (476, 70), (472, 100), (446, 109), (346, 109), (336, 80)])],
     "A gold anchor nobody has ever dropped."),
    (42, "lower", "Keel Passage", "metal", [("band", [(197, 98), (236, 121), (478, 121)], 14)], "The long way forward."),
    (43, "lower", "Polish Vats", "parquet", [("poly", [(346, 133), (446, 133), (476, 142), (476, 176), (462, 193), (346, 193), (337, 176), (337, 150)])],
     "Where the gold polish is mixed."),
    (44, "lower", "Spring Room", "metal", [("poly", [(642, 58), (684, 58), (764, 121), (684, 184), (642, 184)])],
     "The crossbow springs, wound tight. Do not touch."),
    (45, "lower", "Lamp Room", "boards", [("poly", [(494, 49), (630, 49), (636, 56), (620, 73), (506, 73), (490, 64)])], "Spare lamps, all polished."),
    (46, "lower", "Rope Store", "boards", [("poly", [(506, 169), (620, 169), (636, 186), (630, 193), (494, 193), (490, 178)])], "Gold rope on drums."),
    # crawl tubes to the engine pods: no number
    (0, "lower", "", "metal", [("rect", (105, 36, 113, 74), 0)], ""),
    (0, "lower", "", "metal", [("rect", (105, 112, 113, 206), 0)], ""),
]

# Doors: (deck, from, to, kind). kind: "door", "mat" (doormat and boot-scraper), "locked".
# A door is a line across the wall between two rooms.
DOORS = [
    ("main", (138, 70), (140, 80), "mat"), ("main", (154, 58), (166, 58), "door"),
    ("main", (142, 100), (142, 120), "mat"), ("main", (112, 110), (124, 115), "mat"),
    ("main", (98, 90), (98, 78), "door"), ("main", (83, 100), (74, 94), "door"),
    ("main", (68, 86), (58, 78), "door"), ("main", (68, 96), (60, 104), "door"),
    ("main", (156, 84), (170, 82), "door"), ("main", (172, 106), (184, 100), "locked"),
    ("main", (196, 70), (196, 84), "mat"),
    ("upper", (114, 80), (114, 68), "mat"),
    ("upper", (68, 78), (68, 68), "door"), ("upper", (82, 96), (94, 96), "door"),
    ("lower", (64, 74), (64, 88), "door"), ("lower", (64, 110), (64, 98), "door"),
    ("lower", (76, 92), (88, 92), "door"), ("lower", (109, 36), (109, 46), "door"),
    ("lower", (109, 68), (109, 76), "door"), ("lower", (130, 93), (142, 93), "door"),
    ("lower", (160, 74), (160, 88), "door"),
    ("lower", (154, 98), (154, 110), "door"), ("lower", (186, 88), (198, 78), "door"),
    ("main", (220, 92), (240, 92), "mat"), ("main", (460, 124), (490, 124), "mat"),
    ("main", (44, 128), (44, 142), "door"), ("main", (98, 124), (100, 142), "door"),
    ("main", (150, 126), (156, 142), "door"), ("main", (186, 164), (198, 164), "door"),
    ("main", (68, 164), (82, 164), "door"), ("main", (128, 164), (140, 164), "door"),
    ("upper", (150, 66), (172, 72), "mat"), ("upper", (66, 120), (66, 134), "door"),
    ("upper", (124, 120), (124, 132), "door"), ("upper", (98, 154), (110, 154), "door"),
    ("lower", (109, 108), (109, 118), "door"), ("lower", (109, 198), (109, 208), "door"),
    ("lower", (54, 130), (54, 144), "door"), ("lower", (156, 130), (152, 144), "door"),
    ("lower", (182, 166), (194, 166), "door"), ("lower", (184, 92), (196, 98), "door"),
    ("lower", (282, 104), (282, 118), "door"), ("lower", (380, 104), (380, 118), "door"),
    ("lower", (286, 124), (286, 138), "door"), ("lower", (390, 124), (390, 138), "door"),
    ("lower", (480, 121), (492, 121), "door"), ("lower", (630, 121), (648, 121), "door"),
    ("lower", (540, 68), (540, 82), "door"), ("lower", (540, 160), (540, 174), "door"),
]

# Links between decks: (name, kind, plan point, ((deck, room), (deck, room)), note)
LINKS = [
    ("C1", "spiral stair", (98, 108), (("main", 5), ("upper", 6)), "Hall of Mirrors up to the Tea Salon."),
    ("C2", "stairs", (188, 68), (("upper", 8), ("main", 9)), "Radio Room down to the Armoury."),
    ("C3", "stairs", (72, 91), (("main", 15), ("lower", 19)), "Back Stairs down to the Boiler Passage."),
    ("C4", "laundry chute", (36, 116), (("main", 17), ("lower", 24)),
     "Laundry down to the Bunks, one way: you slide into the towels."),
    ("C5", "ladder", (56, 80), (("main", 16), ("upper", 18)), "Dvornik's own ladder, Bath up to the Bedroom."),
    ("C6", "ladder", (300, 172), (("main", 11), ("lower", 26)), "Records Office down to the Brig."),
]

ROOM = {r[0]: r for r in ROOMS if r[0]}
DOOR_ID = 2


def hull_shapes(deck):
    if deck == "upper":
        return [("rect", (44, 54, 440, 204), 8)]
    body = [("rect", (20, 44, 680, 198), 10), ("poly", [(660, 44), (680, 44), (790, 121), (680, 198), (660, 198)])]
    if deck == "lower":
        body += [("ell", (79, 15, 139, 43)), ("ell", (79, 199, 139, 227)), ("rect", (102, 34, 116, 76), 0),
                 ("rect", (102, 110, 116, 204), 0)]
    return body


def draw_shape(d, shape, fill):
    kind = shape[0]
    if kind == "ell":
        d.ellipse(shape[1], fill=fill)
    elif kind == "poly":
        d.polygon(shape[1], fill=fill)
    elif kind == "rect":
        d.rounded_rectangle(shape[1], radius=shape[2], fill=fill)
    elif kind == "band":
        pts, w = shape[1], shape[2]
        d.line(pts, fill=fill, width=w, joint="curve")
        for x, y in (pts[0], pts[-1]):
            d.ellipse((x - w // 2, y - w // 2, x + w // 2, y + w // 2), fill=fill)


# The game's map (tools/kizaru_interior_map.py) draws the plans without the squad's mud prints,
# which it has not made yet, and with doorways wide enough for the 16-pixel walking grid.
DRAW_PRINTS = True
DOOR_WIDTH = 5


def room_ids(deck):
    """An id per plan pixel: 0 outside, 1 hull and walls, 2 doorway, 10+ a room (index into ROOMS)."""
    img = Image.new("L", (MW, MH), 0)
    d = ImageDraw.Draw(img)
    for s in hull_shapes(deck):
        draw_shape(d, s, 1)
    for i, r in enumerate(ROOMS):
        if r[1] == deck:
            for s in r[4]:
                draw_shape(d, s, 10 + i)
    for dk, p0, p1, _ in DOORS:
        if dk == deck:
            d.line((p0, p1), fill=DOOR_ID, width=DOOR_WIDTH)
    if deck == "main":  # the hook's hole through the port wall
        d.polygon([(125, 41), (142, 41), (142, 47), (138, 49), (135, 47), (131, 50), (127, 48), (125, 49)], fill=0)
    return np.array(img, dtype=np.int32)


def shifted(a, dx, dy):
    out = np.zeros_like(a)
    h, w = a.shape
    out[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return out


NB8 = [(dx, dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy]


def floor_colour(style, x, y):
    if style == "carpet":
        return WHITE_SHADE if (x * 7 + y * 13) % 17 == 0 else WHITE
    if style == "parquet":
        if y % 4 == 0:
            return (164, 118, 70)
        if (x + (y // 4) * 5) % 9 == 0:
            return (174, 128, 80)
        return (226, 184, 128) if (x + y) % 13 == 0 else (196, 148, 92)
    if style == "marble":
        return (242, 238, 228) if (x // 4 + y // 4) % 2 else (228, 216, 184)
    if style == "navy":
        if x % 6 == 0 and y % 6 == 0:
            return GOLD
        return NAVY_LIGHT if (x // 3 + y // 3) % 2 else NAVY
    if style == "tile":
        return (236, 240, 244) if (x // 3 + y // 3) % 2 else (200, 220, 232)
    if style == "metal":
        return (96, 98, 110) if x % 3 == 0 or y % 3 == 0 else (124, 126, 138)
    if style == "boards":
        return (140, 108, 72) if y % 3 == 0 else (172, 140, 104)
    return CREAM


def render_ids(deck):
    """The bare plan: hull, walls with gold trim, floors. Returns (RGBA image, id array)."""
    ids = room_ids(deck)
    styles = {10 + i: r[3] for i, r in enumerate(ROOMS)}
    trims = {10 + i: (STEEL_LIGHT if r[1] == "lower" and r[0] not in (26, 27) else GOLD) for i, r in enumerate(ROOMS)}
    room = ids >= 10
    door = ids == DOOR_ID
    edge = np.zeros_like(room)
    near_out = np.zeros_like(room)
    near_floor = np.zeros_like(room)
    near_mass = np.zeros_like(room)
    for dx, dy in NB8:
        nb = shifted(ids, dx, dy)
        edge |= room & ((nb <= 1) | ((nb >= 10) & (nb != ids)))
        edge |= door & (nb <= 1)
        near_out |= nb == 0
        near_floor |= (nb >= 10) | (nb == DOOR_ID)
        near_mass |= nb == 1
    skin = (ids == 1) & near_out
    skin2 = np.zeros_like(skin)
    for dx, dy in NB8:
        skin2 |= (ids == 1) & shifted(skin.astype(np.int32), dx, dy).astype(bool) & ~skin
    img = Image.new("RGBA", (MW, MH))
    px = img.load()
    for y in range(MH):
        for x in range(MW):
            i = ids[y, x]
            if i == 0:
                if near_mass[y, x]:
                    px[x, y] = INK + (255,)
                continue
            if i == 1:
                c = GOLD if skin[y, x] else GOLD_DARK if skin2[y, x] else NAVY if near_floor[y, x] else NAVY_DARK
            elif i == DOOR_ID:
                c = GOLD_DARK if edge[y, x] else (232, 214, 170)
            else:
                c = trims[i] if edge[y, x] else floor_colour(styles[i], x, y)
            px[x, y] = c + (255,)
    return img, ids


# ---------- furniture, drawn in plan pixels ----------

def box(d, b, fill, outline=INK):
    d.rectangle(b, fill=fill, outline=outline)


def mirror(d, x, y, w=3, h=3):
    box(d, (x, y, x + w, y + h), GLASS, GOLD)
    d.point((x + 1, y + 1), fill=GOLD_HI)


def portrait(d, x, y):
    box(d, (x, y, x + 3, y + 4), NAVY_DARK, GOLD)
    d.point((x + 1, y + 2), fill=(234, 190, 156))
    d.point((x + 2, y + 2), fill=(234, 190, 156))
    d.point((x + 1, y + 3), fill=GOLD)
    d.point((x + 2, y + 3), fill=GOLD)


def plant(d, x, y):
    d.rectangle((x, y + 2, x + 2, y + 3), fill=GOLD_DARK)
    d.ellipse((x - 1, y - 1, x + 3, y + 2), fill=(70, 130, 90), outline=(40, 80, 56))


def chair(d, x, y, c=NAVY):
    box(d, (x, y, x + 2, y + 2), c, GOLD_DARK)


def table(d, b, cloth=WHITE):
    d.ellipse(b, fill=cloth, outline=WHITE_SHADE if cloth == WHITE else INK)


def mat(d, x, y, w=6, h=3):
    box(d, (x, y, x + w, y + h), (150, 96, 60), (110, 70, 42))
    for i in range(x + 1, x + w, 2):
        d.point((i, y + 1), fill=(176, 120, 74))


def scraper(d, x, y):
    d.line((x, y, x + 3, y), fill=STEEL_DARK)
    for i in range(4):
        d.point((x + i, y - 1), fill=(60, 52, 40))


def sign(d, x, y):
    box(d, (x, y, x + 6, y + 3), CREAM, GOLD_DARK)
    d.line((x + 2, y + 1, x + 4, y + 1), fill=INK)
    d.point((x + 3, y + 2), fill=INK)


def speaker(d, x, y):
    d.polygon([(x, y + 1), (x + 3, y - 1), (x + 3, y + 3)], fill=GOLD, outline=GOLD_DARK)


def scorch(d, x, y, r, seed):
    rng = random.Random(seed)
    for _ in range(r * r * 2):
        a, k = rng.random() * math.tau, rng.random() ** 0.7 * r
        d.point((round(x + math.cos(a) * k), round(y + math.sin(a) * k * 0.8)), fill=SOOT if k < r * 0.6 else SOOT_LIGHT)


def loose_plate(d, x, y, ang=0.4):
    pts = [(x + math.cos(ang + k * math.pi / 2) * 3, y + math.sin(ang + k * math.pi / 2) * 3) for k in range(4)]
    d.polygon(pts, fill=GOLD, outline=GOLD_DARK)
    d.point((x, y), fill=INK)


def footprints(d, pts, every=4):
    """The squad's muddy boots: pairs of dots along a path."""
    if not DRAW_PRINTS:
        return
    n = 0
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        steps = max(1, round(math.hypot(x1 - x0, y1 - y0)))
        ux, uy = (x1 - x0) / steps, (y1 - y0) / steps
        for i in range(steps):
            if n % every == 0:
                side = 1 if (n // every) % 2 else -1
                px, py = x0 + ux * i - uy * side, y0 + uy * i + ux * side
                d.point((round(px), round(py)), fill=MUD)
                d.point((round(px + ux), round(py + uy)), fill=MUD_LIGHT)
            n += 1


def stairs(d, b, down=True):
    x0, y0, x1, y1 = b
    box(d, b, (120, 84, 52), INK)
    for x in range(x0 + 1, x1, 2):
        shade = (150, 108, 68) if (x - x0) % 4 == 1 else (104, 70, 42)
        d.line((x, y0 + 1, x, y1 - 1), fill=shade if down else (shade[0] + 30, shade[1] + 30, shade[2] + 30))


def spiral(d, x, y, r=6):
    d.ellipse((x - r, y - r, x + r, y + r), fill=(150, 108, 68), outline=GOLD)
    for k in range(8):
        a = k * math.pi / 4
        d.line((x, y, x + math.cos(a) * r, y + math.sin(a) * r), fill=GOLD_DARK)
    d.ellipse((x - 1, y - 1, x + 1, y + 1), fill=GOLD)


def hatch(d, x, y, ladder=True):
    box(d, (x - 3, y - 3, x + 3, y + 3), INK, GOLD)
    if ladder:
        d.line((x - 1, y - 2, x - 1, y + 2), fill=STEEL_LIGHT)
        d.line((x + 1, y - 2, x + 1, y + 2), fill=STEEL_LIGHT)
        d.point((x, y - 1), fill=STEEL_LIGHT)
        d.point((x, y + 1), fill=STEEL_LIGHT)


def bed(d, b):
    x0, y0, x1, y1 = b
    box(d, b, WHITE, GOLD_DARK)
    d.rectangle((x0 + 1, y0 + 1, x1 - 1, y0 + 3), fill=(236, 232, 220))
    d.rectangle((x0 + 1, y0 + 5, x1 - 1, y1 - 1), fill=NAVY_LIGHT)
    for px, py in ((x0, y0), (x1, y0), (x0, y1), (x1, y1)):
        d.point((px, py), fill=GOLD)


def cabinet(d, x, y, w=4, h=3, c=NAVY):
    box(d, (x, y, x + w, y + h), c, INK)
    d.point((x + w // 2, y + h - 1), fill=GOLD)


def rack(d, x0, x1, y):
    """A rack of crossbow bolts with Banishing tips."""
    d.line((x0, y, x1, y), fill=WOOD_DARK)
    for x in range(x0 + 1, x1, 2):
        d.line((x, y + 1, x, y + 4), fill=(232, 216, 176))
        d.point((x, y + 5), fill=LAVENDER)


def wheel(d, x, y, r=4):
    d.ellipse((x - r, y - r, x + r, y + r), outline=GOLD)
    for k in range(8):
        a = k * math.pi / 4
        d.point((round(x + math.cos(a) * (r + 1)), round(y + math.sin(a) * (r + 1))), fill=GOLD_DARK)
    d.line((x - r, y, x + r, y), fill=GOLD_DARK)
    d.line((x, y - r, x, y + r), fill=GOLD_DARK)
    d.ellipse((x - 1, y - 1, x + 1, y + 1), fill=GOLD)


def tank(d, x, y, r=5):
    d.ellipse((x - r, y - r, x + r, y + r), fill=STEEL_LIGHT, outline=INK)
    d.ellipse((x - r + 2, y - r + 2, x + r - 2, y + r - 2), outline=STEEL)
    d.point((x, y), fill=GOLD)


def bucket(d, x, y, water=(110, 92, 70)):
    d.ellipse((x - 1, y - 1, x + 2, y + 2), fill=water, outline=STEEL_DARK)


def mop(d, x, y):
    d.line((x, y, x, y + 6), fill=WOOD)
    d.rectangle((x - 1, y + 6, x + 1, y + 7), fill=(210, 206, 196))


def pipe_run(d, x0, x1, y):
    d.line((x0, y, x1, y), fill=STEEL_DARK)
    d.line((x0, y + 1, x1, y + 1), fill=STEEL_LIGHT)
    for x in range(x0 + 4, x1, 8):
        d.point((x, y), fill=GOLD)


ROUTE_MAIN = [(149, 30), (151, 44), (155, 56), (157, 70), (158, 86), (158, 104), (146, 104), (134, 98), (122, 96), (116, 94)]


def decor_main(d, damage=True):
    # 1 coat room: coats on hooks, the hook in the floor, scorch and loose plates
    for x in (160, 163, 166):
        box(d, (x, 33, x + 2, 38), NAVY, INK)
        d.point((x + 1, 33), fill=GOLD)
    box(d, (137, 40, 139, 44), GOLD_DARK, INK)  # umbrella stand
    if damage:
        scorch(d, 146, 38, 5, 1)
        scorch(d, 155, 40, 4, 2)
        loose_plate(d, 143, 47, 0.5)
        loose_plate(d, 163, 47, 1.1)
        box(d, (166, 49, 169, 51), NAVY, INK)  # a coat on the floor
        d.polygon([(158, 30), (162, 24), (163, 26), (160, 31)], fill=GOLD, outline=INK)  # bent plates
        d.polygon([(141, 30), (136, 25), (138, 24), (142, 28)], fill=GOLD_DARK, outline=INK)
        chain_line(d, (150, 34), (112, 0), sag=4)
        hook_shape(d, 150, 38, up=False, color=(200, 200, 214))
        hook_shape(d, 151, 38, up=False, color=(150, 150, 162))
    footprints(d, ROUTE_MAIN)
    # 2 boot room
    mat(d, 152, 62)
    scraper(d, 160, 63)
    mat(d, 155, 84)
    scraper(d, 151, 86)
    sign(d, 141, 68)
    sign(d, 170, 76)
    for y in range(66, 82, 3):  # white slippers in pairs
        d.point((173, y), fill=WHITE)
        d.point((174, y), fill=WHITE)
    box(d, (142, 78, 150, 80), WOOD, INK)  # bench
    speaker(d, 162, 61)
    # 3 cleaning cupboard
    for x in (180, 182):
        mop(d, x, 36)
    bucket(d, 186, 47)
    bucket(d, 189, 47, (190, 210, 220))
    box(d, (185, 36, 190, 37), WOOD, INK)
    for x in (186, 188):
        d.point((x, 35), fill=GOLD)
    # 4 gallery: portraits on the walls, velvet ropes, a bust
    for x, y in ((174, 96), (162, 102), (148, 99)):
        portrait(d, x, y)
    for x, y in ((176, 107), (166, 111), (152, 110)):
        d.point((x, y), fill=GOLD)
        d.line((x + 1, y, x + 5, y), fill=(170, 40, 50))
    d.ellipse((138, 102, 142, 106), fill=GOLD, outline=GOLD_DARK)
    speaker(d, 182, 88)
    # 5 hall of mirrors
    for k in range(12):
        a = k * math.pi / 6
        mirror(d, round(114 + math.cos(a) * 15) - 1, round(92 + math.sin(a) * 17) - 1, 2, 2)
    spiral(d, 114, 92)
    # 14 dressing room
    for x in range(98, 124, 6):
        cabinet(d, x, 36, 4, 3)
    box(d, (104, 46, 108, 50), GOLD_DARK, INK)  # the empty armour stand
    d.point((106, 45), fill=GOLD)
    box(d, (112, 54, 122, 56), WOOD, INK)  # polishing bench
    d.point((114, 53), fill=GOLD_LIGHT)
    d.point((118, 53), fill=GOLD_LIGHT)
    mirror(d, 124, 42, 2, 8)
    # 15 back stairs
    stairs(d, (84, 71, 92, 79))
    # 16 bath
    d.ellipse((44, 42, 66, 56), fill=WHITE, outline=GOLD)
    d.ellipse((46, 44, 64, 54), fill=GLASS)
    d.point((55, 43), fill=GOLD)
    d.ellipse((57, 47, 59, 49), fill=GOLD)  # the gold duck
    d.point((60, 48), fill=(240, 140, 60))
    mat(d, 52, 59, 6, 2)
    hatch(d, 72, 64)
    plant(d, 72, 42)
    # 17 laundry
    for x in (48, 58):
        d.ellipse((x, 80, x + 6, 86), fill=STEEL_LIGHT, outline=INK)
        d.ellipse((x + 1, 81, x + 5, 85), fill=(200, 220, 232))
    box(d, (64, 92, 74, 98), STEEL, INK)  # steam press
    d.line((66, 90, 68, 88), fill=WHITE_SHADE)
    d.line((44, 110, 76, 108), fill=WOOD_DARK)
    for x in range(47, 74, 5):
        box(d, (x, 109, x + 3, 113), WHITE, WHITE_SHADE)
    hatch(d, 52, 100, ladder=False)
    scorch(d, 116, 108, 3, 4)
    # 13 polish store
    for y in (60, 64, 68):
        d.line((182, y, 190, y), fill=WOOD)
        for x in range(182, 191, 2):
            d.point((x, y - 1), fill=GOLD)
    # 9 armoury
    rack(d, 200, 226, 34)
    box(d, (210, 44, 220, 48), GLASS, GOLD)
    for x in range(211, 220, 2):
        d.point((x, 46), fill=LAVENDER)
    stairs(d, (200, 48, 208, 56), down=False)
    speaker(d, 226, 40)
    # 10 trophy room
    for x, y in ((200, 70), (218, 70), (200, 82), (218, 82)):
        box(d, (x, y, x + 3, y + 3), WHITE, GOLD_DARK)
        d.point((x + 1, y + 1), fill=INK)  # a polished boot
        d.point((x + 2, y + 1), fill=INK)
    d.ellipse((207, 73, 213, 79), fill=GOLD, outline=GOLD_DARK)  # gold bust of Dvornik
    d.point((210, 75), fill=GOLD_HI)


def decor_upper(d):
    for x in range(64, 216, 4):  # the striped awning over the promenade rail
        d.line((x, 38, x + 1, 38), fill=WHITE)
        d.line((x, 39, x + 1, 39), fill=WHITE)
    for x in (74, 90, 106, 144):
        box(d, (x, 47, x + 5, 50), WHITE, NAVY)  # deck chairs
    plant(d, 124, 46)
    plant(d, 156, 47)
    # tea salon
    box(d, (112, 64, 126, 70), WHITE, INK)  # the white piano
    d.line((113, 70, 125, 70), fill=INK)
    for x, y in ((134, 70), (146, 80), (130, 88)):
        table(d, (x, y, x + 6, y + 6))
        chair(d, x - 3, y + 2)
        chair(d, x + 7, y + 2)
        d.point((x + 3, y + 3), fill=GOLD)
    spiral(d, 114, 92)
    # bedroom
    bed(d, (74, 72, 90, 90))
    mirror(d, 92, 64, 4, 3)
    cabinet(d, 70, 96, 5, 3)
    cabinet(d, 86, 96, 5, 3)
    hatch(d, 72, 64)
    plant(d, 96, 98)


def decor_lower(d):
    # galley
    box(d, (48, 38, 60, 42), STEEL_DARK, INK)
    for x in (50, 54, 58):
        d.ellipse((x - 1, 39, x + 1, 41), fill=(240, 140, 60))
    box(d, (64, 38, 90, 41), (190, 184, 170), INK)
    for x in (70, 78, 84):
        d.ellipse((x, 38, x + 2, 40), fill=STEEL_LIGHT)
    table(d, (60, 48, 76, 56), (172, 140, 104))
    # bunks
    for x in (48, 60, 72, 84):
        bed(d, (x, 104, x + 8, 115))
    d.ellipse((47, 95, 57, 103), fill=WHITE, outline=WHITE_SHADE)  # towels under the chute
    hatch(d, 52, 99, ladder=False)
    # boiler passage
    d.ellipse((70, 68, 80, 78), fill=STEEL_DARK, outline=GOLD)
    d.point((75, 73), fill=(240, 140, 60))
    stairs(d, (84, 71, 92, 79), down=False)
    pipe_run(d, 70, 96, 83)
    # engine room
    d.ellipse((115, 66, 135, 86), fill=GOLD_DARK, outline=INK)
    d.ellipse((119, 70, 131, 82), fill=(255, 210, 120))
    d.ellipse((123, 74, 127, 78), fill=WHITE)
    for k in range(6):
        a = k * math.pi / 3
        d.line((125 + math.cos(a) * 11, 76 + math.sin(a) * 11, 125 + math.cos(a) * 17, 76 + math.sin(a) * 15), fill=STEEL_DARK)
    for cx, cy in ((125, 13),):  # the port pod's turbine
        d.ellipse((cx - 7, cy - 6, cx + 7, cy + 6), fill=STEEL_DARK, outline=GOLD)
        d.line((cx - 6, cy, cx + 6, cy), fill=STEEL_LIGHT)
        d.line((cx, cy - 5, cx, cy + 5), fill=STEEL_LIGHT)
    pipe_run(d, 156, 200, 72)
    pipe_run(d, 156, 202, 81)
    for x, y in ((166, 44), (182, 44)):
        tank(d, x, y)
    for x, y in ((160, 100), (170, 108), (182, 100), (178, 112)):
        bucket(d, x, y)
    d.ellipse((160, 104, 166, 108), fill=(110, 92, 70))  # spilled mop water
    # gold store
    for x, y in ((210, 40), (220, 40), (230, 42), (214, 50), (226, 52)):
        loose_plate(d, x, y, 0.0)
    for x in range(232, 240, 2):
        d.point((x, 56), fill=GOLD_LIGHT)


DECOR = {"main": decor_main, "upper": decor_upper, "lower": decor_lower}


# ---------- furniture in the grown plan (new coordinates) ----------

ROUTE_ARENA = [(188, 70), (194, 80), (200, 92), (240, 94), (300, 112), (380, 124), (470, 124), (520, 124)]


def cabinet_row(d, x, y, n):
    """A row of filing cabinets: cover in the Records Office."""
    for i in range(n):
        cabinet(d, x + i * 6, y, 5, 6)


def console(d, x, y, w=10):
    box(d, (x, y, x + w, y + 5), NAVY_DARK, INK)
    for i in range(2, w - 1, 3):
        d.point((x + i, y + 2), fill=(120, 220, 140) if i % 2 else (240, 90, 80))


def speaker_stack(d, x, y):
    box(d, (x, y, x + 10, y + 14), NAVY_DARK, GOLD)
    for cy in (y + 4, y + 10):
        d.ellipse((x + 2, cy - 3, x + 8, cy + 3), fill=INK, outline=GOLD_DARK)


def pillar(d, x, y):
    d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=GOLD, outline=GOLD_DARK)
    d.ellipse((x - 2, y - 2, x + 1, y + 1), fill=GOLD_LIGHT)


def rug(d, b, fill=NAVY_LIGHT):
    d.rectangle(b, fill=fill, outline=GOLD)
    x0, y0, x1, y1 = b
    d.rectangle((x0 + 3, y0 + 3, x1 - 3, y1 - 3), outline=GOLD_DARK)


def decor_main_new(d):
    rug(d, (290, 92, 420, 150))
    for x, y in ((252, 100), (252, 140), (446, 140)):
        plant(d, x, y)
    rose = (600, 121)
    d.ellipse((rose[0] - 26, rose[1] - 26, rose[0] + 26, rose[1] + 26), outline=GOLD)
    for k in range(8):
        a = k * math.pi / 4
        r = 26 if k % 2 == 0 else 16
        d.line((rose[0] + math.cos(a) * 10, rose[1] + math.sin(a) * 10, rose[0] + math.cos(a) * r,
                rose[1] + math.sin(a) * r), fill=GOLD_DARK)
    for x, y in ((540, 84), (540, 158), (664, 98), (664, 144)):
        pillar(d, x, y)
    footprints(d, ROUTE_ARENA)
    # 11 Records Office: rows of cabinets for cover, open floor between them
    for x, y, n in ((262, 74, 6), (372, 74, 6), (262, 160, 6), (372, 160, 6), (318, 116, 5)):
        cabinet_row(d, x, y, n)
    box(d, (444, 104, 450, 112), WOOD, INK)  # the rulebook lectern
    d.line((444, 106, 450, 106), fill=CREAM)
    box(d, (412, 172, 432, 180), WOOD, INK)  # Mladen's desk and his stamp
    d.ellipse((428, 174, 431, 177), fill=(222, 52, 44))
    for y in range(54, 60, 2):  # radiator on the top wall, with the ring Krešo is chained to
        d.line((340, y, 360, y), fill=STEEL_LIGHT)
    d.ellipse((348, 59, 352, 63), outline=IRON_DARK)
    for x, y in ((250, 60), (456, 80), (250, 180), (456, 150)):
        speaker(d, x, y)
    for x in (280, 340, 400):
        mat(d, x, 186, 10, 2)
    hatch(d, 300, 172)
    sign(d, 236, 82)
    # 12 Bridge: the wheel in the middle, consoles along the walls, low consoles for cover
    wheel(d, 600, 121, 6)
    d.ellipse((597, 118, 603, 124), outline=IRON_DARK)  # the ring on the wheel's pedestal
    for x, y in ((540, 58), (600, 58), (540, 182), (600, 182), (660, 80), (660, 158)):
        console(d, x, y, 14)
    for x, y in ((548, 98), (548, 140), (650, 116)):
        console(d, x, y, 10)
    box(d, (714, 114, 726, 128), NAVY_DARK, GOLD)  # Dvornik's chair, empty
    d.point((720, 121), fill=GOLD_HI)
    box(d, (500, 70, 516, 80), CREAM, WOOD)  # chart table
    d.line((503, 73, 513, 77), fill=NAVY_LIGHT)
    for x in range(690, 740, 6):  # the cockpit glass along the nose
        d.point((x, 72 + (x - 690) * 3 // 5), fill=GLASS)
        d.point((x, 170 - (x - 690) * 3 // 5), fill=GLASS)
    scorch(d, 520, 160, 5, 3)
    scorch(d, 690, 96, 4, 8)
    # bottom row of small rooms
    for x, y in ((32, 150), (44, 150), (56, 150), (36, 170), (50, 172)):  # linen
        box(d, (x, y, x + 7, y + 6), WHITE, WHITE_SHADE)
    for k in range(10):  # shoe room: boots in a ring
        a = k * math.tau / 10
        cx, cy = round(104 + math.cos(a) * 17), round(163 + math.sin(a) * 17)
        d.point((cx, cy), fill=INK)
        d.point((cx + 1, cy), fill=INK)
    for x, y in ((146, 152), (160, 168), (146, 176)):  # ironing boards
        d.polygon([(x, y), (x + 16, y), (x + 18, y + 2), (x + 16, y + 4), (x, y + 4)], fill=WHITE, outline=STEEL_DARK)
    box(d, (198, 150, 218, 178), WOOD, INK)  # servants' table
    for y in range(152, 178, 6):
        d.point((196, y), fill=WOOD_DARK)
        d.point((220, y), fill=WOOD_DARK)


def decor_upper_new(d):
    for x in range(200, 440, 4):  # the awning continues
        d.line((x, 54, x + 1, 55), fill=WHITE)
    # 8 Radio Room
    rug(d, (250, 104, 350, 150), (150, 40, 50))
    for x, y in ((214, 84), (390, 84), (230, 186), (372, 186)):
        pillar(d, x, y)
    box(d, (262, 62, 338, 72), NAVY_DARK, GOLD)  # scoreboard
    box(d, (282, 86, 318, 94), WOOD, INK)  # microphone desk
    d.ellipse((298, 87, 302, 91), fill=STEEL_LIGHT, outline=INK)
    d.point((340, 64), fill=(255, 60, 60))  # on-air light
    for x, y in ((206, 116), (386, 116), (240, 160), (352, 160)):
        speaker_stack(d, x, y)
    d.ellipse((294, 128, 306, 140), fill=STEEL_DARK, outline=GOLD)  # foot of the radio mast
    box(d, (264, 184, 336, 192), NAVY, GOLD)  # sofa for the studio audience
    for x, y in ((176, 100), (420, 100), (190, 176), (410, 170)):
        speaker(d, x, y)
    stairs(d, (184, 64, 192, 72))
    # 31 hat room, 32 card room
    for k in range(6):
        a = k * math.tau / 6
        cx, cy = round(73 + math.cos(a) * 14), round(153 + math.sin(a) * 14)
        d.line((cx, cy, cx, cy + 3), fill=GOLD_DARK)
        d.ellipse((cx - 2, cy - 2, cx + 2, cy + 1), fill=NAVY, outline=INK)
    table(d, (118, 148, 136, 164), (60, 120, 80))
    for x, y in ((114, 154), (138, 154), (126, 144), (126, 166)):
        chair(d, x, y)


def decor_lower_new(d):
    cx, cy = 109, 213  # starboard pod turbine
    d.ellipse((cx - 7, cy - 6, cx + 7, cy + 6), fill=STEEL_DARK, outline=GOLD)
    d.line((cx - 6, cy, cx + 6, cy), fill=STEEL_LIGHT)
    for x in range(34, 92, 6):  # mops drying
        mop(d, x, 150)
        mop(d, x + 2, 170)
    for x, y in ((132, 154), (150, 166), (138, 178), (160, 150)):  # spare gears
        d.ellipse((x - 4, y - 4, x + 4, y + 4), outline=STEEL_LIGHT)
        d.point((x, y), fill=GOLD)
    for x, y in ((196, 142), (216, 142), (196, 166), (218, 172)):  # bolt crates
        box(d, (x, y, x + 12, y + 10), WOOD, INK)
        d.point((x + 6, y + 5), fill=LAVENDER)
    pipe_run(d, 240, 470, 119)
    pipe_run(d, 240, 470, 129)
    for x, y in ((270, 72), (292, 86)):  # pumps
        tank(d, x, y, 7)
    d.polygon([(380, 66), (384, 66), (384, 86), (394, 80), (382, 94), (370, 80), (380, 86)], fill=GOLD, outline=GOLD_DARK)
    for x in (248, 276, 304):  # brig: three carpeted cells
        d.line((x + 26, 140, x + 26, 168), fill=STEEL_LIGHT)
        for bx in range(x + 1, x + 26, 2):
            d.point((bx, 168), fill=STEEL_LIGHT)
        bed(d, (x + 4, 144, x + 14, 156))
        d.point((x + 8, 145), fill=(120, 220, 160))  # the mint
    hatch(d, 300, 172)
    for x, y in ((364, 152), (396, 150), (380, 172)):  # polish vats
        d.ellipse((x - 9, y - 7, x + 9, y + 7), fill=GOLD_DARK, outline=INK)
        d.ellipse((x - 6, y - 4, x + 6, y + 4), fill=GOLD_LIGHT)
    for y in (104, 130):  # winches
        d.ellipse((520, y, 534, y + 12), fill=WOOD, outline=INK)
        d.line((534, y + 6, 596, 121), fill=(204, 170, 112))
    for r in (4, 8, 12):  # the anchor chain, coiled
        d.ellipse((444 - r, 80 - r, 444 + r, 80 + r), outline=IRON)
    for x, y in ((672, 98), (672, 144), (700, 121)):  # the springs, wound tight
        d.ellipse((x - 7, y - 7, x + 7, y + 7), outline=STEEL_LIGHT)
        d.ellipse((x - 3, y - 3, x + 3, y + 3), outline=STEEL_LIGHT)
    for x in range(498, 548, 8):
        d.ellipse((x, 56, x + 4, 62), fill=GOLD_LIGHT, outline=GOLD_DARK)
        d.ellipse((x, 178, x + 6, 186), outline=GOLD)


NEW_DECOR = {"main": decor_main_new, "upper": decor_upper_new, "lower": decor_lower_new}


# ---------- figures and labels on a plan ----------

def scaled(spr, k):
    return spr.resize((spr.width * k, spr.height * k), Image.NEAREST)


def soldier(n=1):
    return sprite("assets/art/artichoke/objects/republic_soldier%s.png" % ("" if n == 1 else "_%d" % n))


def cast():
    p = party()
    p["opto"] = sprite("assets/art/skamp/opto.png")
    return p


def render_plan(deck, scale, actors=(), damage=True):
    """The plan at `scale`, figures at scale/2. actors: (sprite, x, y[, alpha]) with feet at plan (x, y)."""
    img, _ = render_ids(deck)
    old = Image.new("RGBA", (MW, MH))
    od = ImageDraw.Draw(old)
    DECOR[deck](od) if deck != "main" else decor_main(od, damage)
    img.alpha_composite(old, dest=(0, DY), source=(-DX, 0))
    NEW_DECOR[deck](ImageDraw.Draw(img))
    big = img.resize((MW * scale, MH * scale), Image.NEAREST)
    k = scale // 2
    for a in sorted(actors, key=lambda a: a[2]):
        spr = scaled(a[0], k)
        if len(a) > 3:
            spr = fade(spr, a[3])
        place(big, spr, round(a[1] * scale), round(a[2] * scale))
    return big


def circle(d, x, y, text, fill=WHITE, r=9):
    d.ellipse((x - r, y - r, x + r, y + r), fill=fill, outline=INK, width=2)
    w = d.textlength(text, font=FONT)
    d.text((x - w / 2, y - 6), text, font=FONT, fill=INK)


# where each room's number goes, in plan pixels, when the middle of the room is taken
OLD_NUM_AT = {1: (142, 52), 2: (144, 74), 4: (170, 106), 5: (104, 80), 9: (226, 46), 10: (220, 88), 21: (140, 14),
              14: (100, 54), 16: (44, 64), 17: (68, 84), 6: (150, 96), 7: (98, 50), 18: (82, 66), 19: (72, 82),
              20: (110, 92), 24: (88, 96), 28: (172, 52), 30: (186, 114), 23: (88, 54), 27: (238, 48), 25: (190, 76),
              13: (186, 62)}
NUM_AT = {k: (x + DX, y + DY) for k, (x, y) in OLD_NUM_AT.items()}
NUM_AT.update({8: (190, 140), 11: (262, 100), 12: (510, 140), 22: (126, 213), 26: (318, 182), 29: (566, 121),
               31: (73, 153), 32: (146, 180), 33: (60, 180), 34: (104, 163), 35: (176, 176), 36: (208, 186),
               37: (166, 182), 38: (220, 182), 39: (306, 70), 40: (88, 182), 41: (410, 64), 42: (420, 124),
               43: (420, 180), 44: (656, 121), 45: (548, 61), 46: (548, 181), 3: (169, 52)})


def room_centre(r):
    xs, ys = [], []
    for s in r[4]:
        pts = s[1] if s[0] in ("poly", "band") else [(s[1][0], s[1][1]), (s[1][2], s[1][3])]
        xs += [p[0] for p in pts]
        ys += [p[1] for p in pts]
    return (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2


def number_rooms(d, deck, scale, ox=0, oy=0):
    for r in ROOMS:
        if r[1] == deck and r[0]:
            x, y = NUM_AT.get(r[0], room_centre(r))
            circle(d, ox + x * scale, oy + y * scale, str(r[0]), r=9 if scale >= 3 else 8)
    for name, kind, (x, y), ends, _ in LINKS:
        if any(e[0] == deck for e in ends):
            circle(d, ox + (x + 6) * scale, oy + (y - 6) * scale, name, LINK, r=10 if scale >= 3 else 9)


# ---------- sheet 1: the overview ----------

SW = 1640
SCREEN = (640, 360)  # one game screen, in game pixels
DASH = (255, 255, 255)


def main_actors(option_b=True):
    c = cast()
    acts = [(c["mc"], 130, 67), (c["donat"], 148, 66), (c["davor"], 118, 39), (c["opto"], 106, 31),
            (soldier(), 152, 98), (soldier(2), 170, 66), (soldier(3), 134, 125), (soldier(4), 160, 119),
            (kreso_bound(), 350, 76), (mladen(), 350, 132)]
    if option_b:
        acts += [(kreso_bound(), 600, 128), (zvonko(), 646, 104), (mladen(), 560, 150)]
    return acts


def upper_actors():
    return [(zvonko(), 300, 124), (soldier(5), 104, 71)]


def lower_actors():
    return [(soldier(6), 56, 74), (soldier(7), 74, 118), (soldier(3), 380, 130)]


def kreso_chain(d, at, ring, feet):
    """The short chain from a ring to Krešo's hands, in screen pixels via at()."""
    chain_line(d, at(*ring), at(feet[0], feet[1] - 7))


def scale_bar(d, x, y, k=1):
    """A bar one game screen wide (640 game px), drawn at k screen px per game px."""
    w = SCREEN[0] * k
    d.rectangle((x, y, x + w, y + 6), fill=CREAM, outline=INK)
    for i in range(0, w + 1, 80 * k):
        d.line((x + i, y - 3, x + i, y + 9), fill=CREAM)
    txt(d, (x + w + 10, y - 3), "one screen: 640 x 360 game px (the plan is drawn at game size here)", CREAM)


def screen_frame(d, x, y, k=1, label_=True, w=None, h=None):
    """A dashed 640x360 frame, the size of one game screen."""
    w, h = w or SCREEN[0] * k, h or SCREEN[1] * k
    for i in range(0, w, 12):
        d.line((x + i, y, x + min(i + 6, w), y), fill=DASH, width=2)
        d.line((x + i, y + h, x + min(i + 6, w), y + h), fill=DASH, width=2)
    for i in range(0, h, 12):
        d.line((x, y + i, x, y + min(i + 6, h)), fill=DASH, width=2)
        d.line((x + w, y + i, x + w, y + min(i + 6, h)), fill=DASH, width=2)
    if label_:
        tag(d, x + 6, y + 6, "one screen, 640x360")


def callout(d, x, y, tx, ty, text):
    """A yellow label at (tx, ty) with a short line to the point (x, y)."""
    w = int(d.textlength(text.replace("š", "s"), font=FONT)) + 8
    d.line((x, y, tx + w // 2, ty + 7), fill=YELLOW, width=2)
    d.ellipse((x - 3, y - 3, x + 3, y + 3), fill=YELLOW, outline=INK)
    tag(d, tx, ty, text)


def legend(d, x, y, deck, title, col_w, rows):
    txt(d, (x, y), title, YELLOW)
    y0 = y + 16
    entries = sorted([r for r in ROOMS if r[1] == deck and r[0]], key=lambda r: r[0])
    for i, r in enumerate(entries):
        cx, cy = x + (i // rows) * col_w, y0 + (i % rows) * 14
        txt(d, (cx, cy), "%2d  %s" % (r[0], r[2]), CREAM)
    return y0 + min(rows, len(entries)) * 14


def deck_panel(sheet, d, deck, actors, x, y, crop=None, title=""):
    img = render_plan(deck, 2, actors)
    cx0, cy0 = 0, 0
    if deck == "main" and not crop:
        crop = (0, 0, MW, 206)
    if crop:
        cx0, cy0 = crop[0] * 2, crop[1] * 2
        img = img.crop((cx0, cy0, crop[2] * 2, crop[3] * 2))
    d.rectangle((x, y, x + img.width, y + img.height), fill=SKY)
    sheet.alpha_composite(img, (x, y))
    number_rooms(d, deck, 2, x - cx0, y - cy0)
    txt(d, (x + 6, y + 4), title, INK)
    return lambda px, py: (x - cx0 + px * 2, y - cy0 + py * 2)


def build_overview():
    sheet = Image.new("RGBA", (SW, 1700), BG)
    d = ImageDraw.Draw(sheet)
    d.text((20, 10), "KIZARU SHIP, INSIDE: OVERVIEW", font=TITLE_FONT, fill=CREAM)
    txt(d, (20, 34), "The Lasta's hook holds the worn-down Kizaru ship over Smokva. Veki stays on the Lasta holding the "
        "chain; MC, Donat, Davor and Opto cross it and climb in through the hole the hook tore in the port side.", CREAM)
    txt(d, (20, 48), "Top views, nose right, port side at the top, all at game size: the plan at 2x, figures at 1x. "
        "The inside is drawn bigger than the outside sprite so the three fight rooms are arena-sized.", CREAM)
    txt(d, (20, 62), "White circles are rooms, orange circles are stairs and ladders between decks. Dvornik is not "
        "aboard: he waits on the Smokva pad.", CREAM)

    top = 84
    at = deck_panel(sheet, d, "main", main_actors(), 20, top, title="MAIN DECK")
    chain_line(d, at(350, 62), at(350, 68))
    chain_line(d, at(600, 121), at(600, 122))
    callout(d, *at(134, 42), *at(150, 14), "ENTRY: the hook's hole, port side")
    tag(d, *at(26, 6), "Chain up to the Lasta; Veki holds it")
    tag(d, *at(362, 60), "A: Krešo, chained to the wall ring")
    tag(d, *at(362, 120), "A: Mladen")
    tag(d, *at(612, 116), "B: Krešo, chained to the wheel")
    tag(d, *at(658, 92), "B: Zvonko")
    tag(d, *at(572, 140), "B: Mladen")
    tag(d, *at(248, 182), "11 RECORDS OFFICE: 490x288 game px")
    tag(d, *at(560, 176), "12 BRIDGE: 540x268 game px")
    row = top + 206 * 2 + 14
    scale_bar(d, 20, row)

    row += 26
    at = deck_panel(sheet, d, "upper", upper_actors(), 20, row, crop=(40, 48, 444, 208), title="UPPER DECK")
    tag(d, *at(312, 112), "A: Zvonko")
    tag(d, *at(250, 176), "8 RADIO ROOM: 532x280 game px")
    lx = 20 + 404 * 2 + 30
    y = legend(d, lx, row, "main", "MAIN DECK", 190, 11)
    y = legend(d, lx, y + 10, "upper", "UPPER DECK", 190, 3)
    legend(d, lx, y + 10, "lower", "LOWER DECK", 190, 9)

    row += 160 * 2 + 16
    deck_panel(sheet, d, "lower", lower_actors(), 20, row, title="LOWER DECK")
    row += MH * 2 + 16
    for para in (
        "ROUTE, OPTION A: 1 hole, 2 Boot Room, 4 Gallery, 5 Hall of Mirrors, up C1 to 6 Tea Salon, 7 Promenade, "
        "8 Radio Room (fight Zvonko), down C2 to 9 Armoury, 10 Trophy Room, 11 Records Office (fight Mladen, free "
        "Krešo), 12 Bridge (take the wheel).",
        "ROUTE, OPTION B: the same, but 8 has only Zvonko's empty microphone and 11 only Mladen's empty desk; both "
        "Admins wait on the 12 Bridge with Krešo chained to the wheel in the middle.",
        "Mud: the squad's boot prints from the hole onwards; everything else is spotless. Every door on the way has a "
        "doormat and a boot-scraper; the Boot Room has the \"Wipe your feet\" signs and a rack of white slippers. "
        "The door from 4 to 10 is locked from the 10 side (a shortcut back once opened).",
        "Damage from the air battle: scorch around the hole and on the bridge, loose plates in the coat room. Side "
        "rooms off the route hold chests, soldiers and the cleaning jokes. Each Admin: level 11, 700 health, like Martin.",
    ):
        for ln in wrap(d, para, SW - 40):
            txt(d, (20, row), ln, CREAM)
            row += 13
        row += 4
    return sheet.crop((0, 0, SW, row + 8))


# ---------- sheet 2: the cut-through ----------

CW, CH = MW, 124
DECK_Y = {"upper": (16, 36), "main": (42, 64), "lower": (70, 92)}  # inside: ceiling to floor
# The cut follows the party's way, so it shows rooms from both sides of the ship, each at its true x.
CUT = [
    ("upper", 46, 84, 18), ("upper", 84, 160, 6), ("upper", 160, 436, 8),
    ("main", 22, 44, 17), ("main", 44, 64, 16), ("main", 64, 80, 15), ("main", 80, 116, 5), ("main", 116, 140, 1),
    ("main", 140, 162, 2), ("main", 162, 176, 3), ("main", 176, 212, 9), ("main", 212, 232, 10),
    ("main", 232, 468, 11), ("main", 468, 790, 12),
    ("lower", 22, 52, 24), ("lower", 52, 84, 19), ("lower", 84, 134, 20), ("lower", 134, 184, 25),
    ("lower", 184, 240, 42), ("lower", 240, 334, 26), ("lower", 334, 470, 43), ("lower", 470, 610, 29),
    ("lower", 610, 680, 44),
]
OPEN = {(18, 6), (16, 15), (15, 5), (1, 2), (9, 10), (10, 11), (11, 12), (24, 19), (19, 20), (20, 25), (25, 42),
        (42, 26), (29, 44)}
BACK = {"carpet": NAVY, "parquet": NAVY, "marble": NAVY, "navy": NAVY_DARK, "tile": (90, 120, 150),
        "metal": STEEL_DARK, "boards": (96, 72, 52)}


def hull_mask():
    m = Image.new("L", (CW, CH), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle((20, 38, 680, 96), radius=8, fill=255)
    d.polygon([(660, 38), (680, 38), (790, 68), (680, 96), (660, 96)], fill=255)
    d.rounded_rectangle((44, 12, 440, 40), radius=4, fill=255)
    return m


def cut_side(actors=()):
    img = Image.new("RGBA", (CW, CH))
    d = ImageDraw.Draw(img)
    d.polygon([(22, 46), (4, 18), (0, 20), (10, 52)], fill=NAVY, outline=INK)
    d.polygon([(22, 88), (4, 116), (0, 114), (10, 82)], fill=NAVY, outline=INK)
    for x in (70, 300, 560):
        box(d, (x - 2, 96, x + 2, 114), NAVY_DARK)
        box(d, (x - 6, 114, x + 6, 117), STEEL)
    d.line((760, 58, 794, 38), fill=GOLD_DARK, width=2)
    d.line((760, 80, 794, 100), fill=GOLD_DARK, width=2)
    d.line((300, 12, 300, 0), fill=STEEL_DARK)
    d.polygon([(301, 0), (310, 2), (301, 5)], fill=NAVY, outline=INK)
    mask = hull_mask()
    img.paste(Image.new("RGBA", (CW, CH), GOLD + (255,)), (0, 0), mask)
    a = np.array(mask) > 0
    edge = np.zeros_like(a)
    for dx, dy in NB8:
        edge |= a & ~shifted(a.astype(np.int32), dx, dy).astype(bool)
    px = img.load()
    for y, x in zip(*np.nonzero(edge)):
        px[int(x), int(y)] = INK + (255,)
    d = ImageDraw.Draw(img)
    for x in range(45, 440, 4):  # awning over the promenade
        d.rectangle((x, 9, x + 1, 13), fill=WHITE)
        d.rectangle((x + 2, 9, x + 3, 13), fill=NAVY)
    d.line((44, 8, 440, 8), fill=INK)
    style = {r[0]: r[3] for r in ROOMS if r[0]}
    clip = np.array(mask)
    for deck, x0, x1, n in CUT:
        y0, y1 = DECK_Y[deck]
        room = Image.new("RGBA", (CW, CH))
        rd = ImageDraw.Draw(room)
        rd.rectangle((x0, y0, x1, y1), fill=BACK[style[n]])
        trim = GOLD if deck != "lower" else STEEL_LIGHT
        rd.line((x0, y0, x1, y0), fill=trim)
        rd.line((x0, y1 - 6, x1, y1 - 6), fill=trim)
        for x in range(x0, x1 + 1):
            for y in (y1 - 1, y1):
                rd.point((x, y), fill=floor_colour(style[n], x, y + 2))
        img.paste(room, (0, 0), Image.fromarray(np.minimum(np.array(room.getchannel("A")), clip)))
    d.polygon([(682, 41), (700, 41), (752, 58), (736, 60)], fill=GLASS, outline=INK)  # cockpit glass
    ends = {}
    for deck, x0, x1, n in CUT:
        ends.setdefault(deck, []).append((x0, x1, n))
    for deck, lst in ends.items():
        y0, y1 = DECK_Y[deck]
        for (a0, a1, an), (b0, b1, bn) in zip(lst, lst[1:]):
            d.rectangle((a1 - 1, y0, a1, y1), fill=NAVY_DARK)
            if (an, bn) in OPEN or (bn, an) in OPEN:
                d.rectangle((a1 - 1, y1 - 13, a1, y1), fill=floor_colour(style[bn], a1, y1))
                d.rectangle((a1 - 1, y1 - 13, a1, y1 - 13), fill=GOLD)
    cut_props(d)
    big = img.resize((CW * 2, CH * 2), Image.NEAREST)
    for act in sorted(actors, key=lambda a: a[1]):
        place(big, act[0], act[1] * 2, act[2] * 2)
    return big


def slab_hole(d, x, deck_top, deck_bottom, w=5):
    """Open the floor between two decks at x."""
    yb = DECK_Y[deck_bottom][0]
    yt = DECK_Y[deck_top][1]
    d.rectangle((x - w, yt + 1, x + w, yb - 1), fill=INK)
    return yt, yb


def cut_stairs(d, x, top, bottom, kind):
    yt, yb = slab_hole(d, x, top, bottom)
    y_floor = DECK_Y[bottom][1]
    if kind == "ladder":
        for lx in (x - 2, x + 2):
            d.line((lx, yt - 12, lx, y_floor), fill=STEEL_LIGHT)
        for y in range(yt - 10, y_floor, 3):
            d.line((x - 2, y, x + 2, y), fill=STEEL_LIGHT)
    elif kind == "laundry chute":
        d.rectangle((x - 3, yt - 6, x + 3, y_floor - 8), fill=STEEL_DARK, outline=INK)
        d.ellipse((x - 6, y_floor - 6, x + 6, y_floor), fill=WHITE, outline=WHITE_SHADE)
    elif kind == "spiral stair":
        d.rectangle((x, yt - 22, x + 1, y_floor), fill=GOLD_DARK)
        for i, y in enumerate(range(yt + 1, y_floor, 3)):
            off = (-5, -2, 2, 5, 2, -2)[i % 6]
            d.line((x, y, x + off, y), fill=(196, 148, 92))
    else:
        for i in range(30):
            sx, sy = x - 10 + i * 2, y_floor - i * 3
            if sy < yt:
                break
            d.rectangle((sx, sy, sx + 2, sy + 1), fill=(196, 148, 92), outline=WOOD_DARK)


def cut_props(d):
    for name, kind, (x, _), ends, _ in LINKS:
        decks = sorted((e[0] for e in ends), key=lambda k: DECK_Y[k][0])
        cut_stairs(d, x, decks[0], decks[1], kind)
    # stern rooms
    box(d, (24, 56, 29, 63), STEEL_LIGHT)
    d.line((24, 48, 42, 48), fill=WOOD_DARK)
    box(d, (30, 48, 33, 52), WHITE, WHITE_SHADE)
    d.rounded_rectangle((45, 56, 54, 63), radius=2, fill=WHITE, outline=GOLD)
    for x in range(82, 115, 6):
        mirror(d, x, 46, 3, 8)
    # coat room with the hook through the near wall, boot room, cupboard, armoury, trophy room
    box(d, (120, 46, 122, 53), NAVY)
    scorch(d, 130, 50, 4, 5)
    loose_plate(d, 134, 62, 0.3)
    sign(d, 142, 47)
    mat(d, 150, 62, 6, 1)
    scraper(d, 144, 63)
    mop(d, 164, 54)
    mop(d, 167, 54)
    bucket(d, 171, 62)
    rack(d, 178, 196, 45)
    box(d, (218, 56, 224, 63), WHITE, GOLD_DARK)
    d.ellipse((219, 50, 223, 55), fill=GOLD)
    # Records Office: cabinet rows as cover, the radiator and ring on the back wall, the lectern
    for x in (262, 318, 372):
        for i in range(5):
            cabinet(d, x + i * 6, 54, 5, 9)
    for y in range(46, 54, 2):
        d.line((340, y, 360, y), fill=STEEL_LIGHT)
    d.ellipse((348, 54, 352, 58), outline=IRON_DARK)
    box(d, (444, 54, 450, 63), WOOD)
    box(d, (412, 58, 432, 63), WOOD)
    # Bridge
    wheel(d, 600, 56, 5)
    d.line((600, 61, 600, 63), fill=GOLD_DARK)
    for x in (540, 650):
        console(d, x, 58, 14)
    box(d, (714, 54, 724, 63), NAVY_DARK, GOLD)
    for x in (540, 664):
        d.rectangle((x - 2, 42, x + 2, 63), fill=GOLD)
    # upper deck
    bed(d, (56, 28, 74, 35))
    for px_ in (56, 74):
        d.line((px_, 18, px_, 35), fill=GOLD)
    d.line((56, 18, 74, 18), fill=GOLD)
    box(d, (112, 28, 126, 35), WHITE)
    d.line((113, 30, 125, 30), fill=INK)
    box(d, (262, 18, 338, 23), NAVY_DARK, GOLD)  # scoreboard
    box(d, (282, 30, 318, 35), WOOD)
    d.line((300, 26, 300, 30), fill=STEEL_LIGHT)
    d.ellipse((299, 24, 301, 26), fill=STEEL_LIGHT)
    for x in (206, 386):
        speaker_stack(d, x, 22)
    for x in (214, 390):
        d.rectangle((x - 2, 16, x + 2, 35), fill=GOLD)
    box(d, (264, 32, 336, 35), NAVY, GOLD)
    # lower deck
    for x in (24, 36):
        box(d, (x, 80, x + 10, 84), WHITE, GOLD_DARK)
        box(d, (x, 87, x + 10, 91), WHITE, GOLD_DARK)
    d.ellipse((54, 74, 66, 91), fill=STEEL_DARK, outline=GOLD)
    d.ellipse((99, 72, 119, 92), fill=GOLD_DARK, outline=INK)
    d.ellipse((103, 76, 115, 88), fill=(255, 210, 120))
    pipe_run(d, 134, 240, 76)
    for x in (248, 276, 304):
        for bx in range(x + 1, x + 26, 2):
            d.line((bx, 74, bx, 92), fill=STEEL_LIGHT)
    for x in (364, 396):
        d.ellipse((x - 9, 78, x + 9, 92), fill=GOLD_DARK, outline=INK)
    for x in (520, 540):
        d.ellipse((x, 78, x + 8, 86), fill=WOOD, outline=INK)
    d.ellipse((632, 74, 650, 92), outline=STEEL_LIGHT)
    # starboard pod under the engines
    d.rectangle((105, 96, 113, 100), fill=STEEL, outline=INK)
    d.ellipse((82, 98, 136, 114), fill=GOLD, outline=INK)
    d.ellipse((88, 101, 130, 111), fill=STEEL_DARK)
    # the hook and chain leaving through the torn port wall
    chain_line(d, (131, 50), (112, 0), sag=3)
    hook_shape(d, 131, 54, up=False, color=(200, 200, 214))


CUT_NUM = {5: (90, 55), 1: (120, 58), 12: (500, 50), 6: (94, 22), 8: (180, 28), 20: (92, 76), 11: (250, 50),
           26: (256, 76), 3: (169, 47), 10: (226, 46)}


def cut_actors():
    c = cast()
    return [(c["mc"], 126, 64), (c["donat"], 152, 64), (zvonko(), 250, 36), (kreso_bound(), 350, 64),
            (mladen(), 300, 64), (soldier(), 200, 64), (soldier(6), 44, 92)]


def vignette(box_, actors, scale=6):
    """A room from the main deck plan, closer: plan at 6x, figures at 3x."""
    x0, y0, x1, y1 = box_
    img = render_plan("main", scale, actors)
    return img.crop((x0 * scale, y0 * scale, x1 * scale, y1 * scale))


def build_levels():
    sheet = Image.new("RGBA", (SW, 1300), BG)
    d = ImageDraw.Draw(sheet)
    d.text((20, 10), "KIZARU SHIP, INSIDE: DECKS AND HOW THEY CONNECT", font=TITLE_FONT, fill=CREAM)
    txt(d, (20, 34), "The ship cut open from the port side, nose right, at game size (2x, figures 1x). The cut "
        "follows the party's way, so it shows rooms from both sides of the ship, each at the same x as on the plans.", CREAM)
    txt(d, (20, 48), "Room numbers match the overview. Gaps in a wall are doors; a solid wall means the two rooms are "
        "not joined directly. Orange circles are the links between decks. Option A positions shown.", CREAM)
    top = 70
    d.rectangle((20, top, 20 + CW * 2, top + CH * 2), fill=SKY)
    sheet.alpha_composite(cut_side(cut_actors()), (20, top))
    for deck, x0, x1, n in CUT:
        x, y = CUT_NUM.get(n, ((x0 + x1) / 2, DECK_Y[deck][0] + 5))
        circle(d, 20 + x * 2, top + y * 2, str(n), r=8)
    circle(d, 20 + 90 * 2, top + 4 * 2, "7", r=8)
    for name, kind, (x, _), ends, _ in LINKS:
        decks = sorted((e[0] for e in ends), key=lambda k: DECK_Y[k][0])
        circle(d, 20 + (x + 8) * 2, top + (DECK_Y[decks[0]][1] + 3) * 2, name, LINK, r=9)
    for deck, label_ in (("upper", "UPPER DECK"), ("main", "MAIN DECK"), ("lower", "LOWER DECK")):
        y0, y1 = DECK_Y[deck]
        txt(d, (20 + 800 * 2 - 90 if deck != "upper" else 20 + 446 * 2, top + (y0 + y1) - 6), label_, INK)
    tag(d, 20 + 140 * 2, top + 2, "The hook bit through the port wall here; the cut removes that wall")
    tag(d, 20 + 250 * 2, top + 30 * 2 + 70, "A: Mladen")
    tag(d, 20 + 356 * 2, top + 30 * 2 + 70, "A: Krešo, chained to the wall ring")
    tag(d, 20 + 258 * 2, top + 24 * 2, "A: Zvonko")
    row = top + CH * 2 + 12
    scale_bar(d, 20, row)

    row += 30
    txt(d, (20, row), "CONNECTIONS BETWEEN DECKS", YELLOW)
    y = row + 18
    for name, kind, _, ends, note in LINKS:
        a, b = ends
        line = "%s  %s: %s (%d) to %s (%d). %s" % (name, kind, a[0], a[1], b[0], b[1], note)
        for ln in wrap(d, line, 700):
            txt(d, (20, y), ln, CREAM)
            y += 13
        y += 3
    y += 8
    txt(d, (20, y), "DOORS ON THE WAY THROUGH", YELLOW)
    y += 18
    for para in (
        "Every door on the party's way has a doormat and a boot-scraper on the clean side. The squad never uses them, "
        "so a trail of mud runs from the hole onwards.",
        "The door from the Gallery (4) to the Trophy Room (10) is locked from the Trophy Room side. The party "
        "reaches the Trophy Room from the Armoury, unlocks it, and from then on it is a shortcut back to the hole.",
        "The Tea Salon (6) reaches the Radio Room (8) along the Promenade (7), the open walk on the roof under the "
        "striped awning. Off the way: the laundry chute (C4) is one way, Dvornik's own ladder (C5) leads to his "
        "bedroom, and the Records Office ladder (C6) is how Mladen takes prisoners to the brig.",
        "The three fight rooms are arena-sized: Radio Room 532x280, Records Office 490x288, Bridge 540x268 game px. "
        "The rest stays small.",
    ):
        for ln in wrap(d, para, 700):
            txt(d, (20, y), ln, CREAM)
            y += 13
        y += 4
    low = y

    x = 760
    c = cast()
    vigs = [
        ((118, 72, 164, 106), [(c["davor"], 134, 88), (soldier(), 152, 100)], "2 Boot Room: mats, scrapers, the sign, white slippers"),
        ((160, 46, 178, 72), [(soldier(2), 170, 68)], "3 Cleaning Cupboard"),
        ((120, 36, 158, 74), [(c["mc"], 130, 67), (c["donat"], 148, 66)], "1 the hook's hole from inside: scorch, loose plates, coats"),
    ]
    for b, actors, cap in vigs:
        v = vignette(b, actors)
        sheet.alpha_composite(v, (x, row))
        d.rectangle((x - 1, row - 1, x + v.width, row + v.height), outline=INK)
        if b[0] == 118:
            tag(d, x + 4, row + 94, "WIPE YOUR FEET")
        j = 0
        for j, ln in enumerate(wrap(d, cap, v.width)):
            txt(d, (x, row + v.height + 4 + j * 13), ln, CREAM)
        low = max(low, row + v.height + 20 + 13 * j)
        x += v.width + 14
    return sheet.crop((0, 0, SW, low + 12))


# ---------- sheet 3: the Admin fights ----------

FS = 2  # fight panels at game size: plan at 2x, figures at 1x; each panel is one 640x360 screen


def grey(spr):
    return fade(spr, 1.0, (150, 150, 160))


def lying(spr):
    return spr.rotate(90, expand=True)


def club(d, x, y, name=None):
    d.ellipse((x - 2, y - 4, x + 2, y + 4), fill=WHITE, outline=INK)
    d.line((x - 2, y - 1, x + 2, y - 1), fill=(222, 52, 44), width=2)
    if name:
        tag(d, x + 6, y - 8, name)


def bounce(d, x, y):
    d.ellipse((x - 9, y - 4, x + 9, y + 4), fill=RED + (90,), outline=RED + (230,))


def seal_ring(d, x, y):
    d.ellipse((x - 12, y - 5, x + 12, y + 5), outline=(222, 52, 44), width=2)
    d.ellipse((x - 4, y - 34, x + 4, y - 26), fill=(222, 52, 44), outline=GOLD)


def broken_chain(d, x, y):
    for i, (dx, dy) in enumerate(((0, 0), (4, 2), (8, 1), (14, 4), (18, 3))):
        d.ellipse((x + dx, y + dy, x + dx + 3, y + dy + 2), outline=IRON if i % 2 else IRON_DARK)


def panel(deck, centre, actors, draw=None):
    """One game screen (640x360) of a deck plan, centred on a plan point."""
    cx, cy = centre
    x0, y0 = cx - SCREEN[0] // 4, cy - SCREEN[1] // 4
    x1, y1 = x0 + SCREEN[0] // 2, y0 + SCREEN[1] // 2
    big = Image.new("RGBA", SCREEN, (30, 28, 42, 255))
    full = render_plan(deck, FS, actors)
    big.alpha_composite(full.crop((max(0, x0) * FS, max(0, y0) * FS, min(MW, x1) * FS, min(MH, y1) * FS)),
                        (max(0, -x0) * FS, max(0, -y0) * FS))
    lay = Image.new("RGBA", big.size)
    ld = ImageDraw.Draw(lay)
    if draw:
        draw(ld, lambda px, py: ((px - x0) * FS, (py - y0) * FS))
    screen_frame(ld, 0, 0, w=SCREEN[0] - 1, h=SCREEN[1] - 1)
    big.alpha_composite(lay)
    return big


def fight_a1():
    c = cast()
    def draw(d, at):
        x, y = at(262, 62)
        d.text((x + 10, y + 4), "BRINE 10  ZVONKO 30", font=FONT, fill=YELLOW)
        club(d, *at(292, 146), "Mirko")
        club(d, *at(314, 150), "Slavko")
        bounce(d, *at(286, 172))
        bounce(d, *at(322, 174))
        tag(d, *at(312, 104), "Zvonko")
    return panel("upper", (296, 128),
                 [(zvonko(), 300, 116), (c["mc"], 286, 178), (c["donat"], 322, 182), (c["davor"], 250, 168),
                  (c["opto"], 350, 170)], draw)


def fight_a2():
    c = cast()
    def draw(d, at):
        kreso_chain(d, at, (350, 61), (350, 76))
        seal_ring(d, *at(310, 152))
        tag(d, *at(360, 64), "Krešo on the wall ring")
        tag(d, *at(362, 122), "Mladen")
        tag(d, *at(250, 160), "Davor SEALED: no power for 4 s")
    return panel("main", (350, 121),
                 [(kreso_bound(), 350, 76), (mladen(), 350, 132), (grey(c["davor"]), 310, 152),
                  (c["mc"], 380, 170), (c["donat"], 410, 150), (c["opto"], 290, 176)], draw)


def fight_a3():
    c = cast()
    def draw(d, at):
        broken_chain(d, *at(342, 66))
        tag(d, *at(360, 88), "Krešo, free")
    return panel("main", (350, 121),
                 [(lying(mladen()), 350, 136), (sprite("assets/art/smokva/kreso.png"), 350, 96),
                  (c["mc"], 330, 150), (c["davor"], 372, 150), (c["donat"], 396, 128)], draw)


def fight_b1():
    c = cast()
    def draw(d, at):
        kreso_chain(d, at, (600, 121), (600, 128))
        club(d, *at(630, 150), "Mirko")
        bounce(d, *at(628, 160))
        seal_ring(d, *at(540, 112))
        tag(d, *at(608, 130), "Krešo at the wheel")
        tag(d, *at(656, 92), "Zvonko")
        tag(d, *at(570, 152), "Mladen")
        tag(d, *at(500, 116), "Donat SEALED")
    return panel("main", (620, 121),
                 [(zvonko(), 646, 104), (mladen(), 560, 150), (kreso_bound(), 600, 128),
                  (grey(c["donat"]), 540, 112), (c["mc"], 630, 178), (c["davor"], 520, 172), (c["opto"], 690, 160)],
                 draw)


def say(d, x, y, who, line, width):
    tag(d, x, y, who)
    y += 18
    for ln in wrap(d, line, width):
        txt(d, (x, y), ln, CREAM)
        y += 13
    return y


def framed(sheet, d, img, x, y):
    sheet.alpha_composite(img, (x, y))
    d.rectangle((x - 1, y - 1, x + img.width, y + img.height), outline=INK)


def bullets(d, x, y, items, width):
    for it in items:
        for j, ln in enumerate(wrap(d, it, width - 12)):
            txt(d, (x + (12 if j else 0), y), ("- " if j == 0 else "") + ln, CREAM)
            y += 13
        y += 4
    return y


def build_fights():
    sheet = Image.new("RGBA", (SW, 2000), BG)
    d = ImageDraw.Draw(sheet)
    d.text((20, 10), "KIZARU SHIP, INSIDE: THE ADMIN FIGHTS", font=TITLE_FONT, fill=CREAM)
    txt(d, (20, 34), "Two ways to stage the Admins; pick one. Each Admin is level 11 with 700 health, like Martin. "
        "Dvornik is not aboard. Every panel is one game screen (640x360) at game size; the dashed line is the "
        "screen edge.", CREAM)
    txt(d, (20, 48), "Zvonko throws his clubs Mirko and Slavko (they bounce once) and stops to bow after a hit. Mladen "
        "seals a door or a companion for 4 seconds and stops to look things up when someone breaks a rule. Red on "
        "the floor is the warning before a hit.", CREAM)
    txt(d, (20, 62), "Fight rooms: Radio Room 532x280, Records Office 490x288, Bridge 540x268 game px, so each fits "
        "on one screen with some wall showing. Furniture is cover; the middle of each room is open floor.", CREAM)
    scale_bar(d, 20, 86)
    top = 110
    mid = 20 + 640 + 30
    right = mid + 640 + 16
    d.line((mid - 16, top, mid - 16, 1960), fill=PANEL, width=2)

    # option A
    txt(d, (20, top), "OPTION A: two fights in two rooms", YELLOW)
    y = top + 20
    for img, who, line in (
        (fight_a1(), "A1  Radio Room (8), upper deck: ZVONKO",
         "Zvonko: \"And the Brine walk in with mud on their boots! Mirko, Slavko: ten points each!\""),
        (fight_a2(), "A2  Records Office (11), main deck: MLADEN",
         "Mladen: \"Article 9: boarders are to wipe their feet. You are all in breach!\" Krešo hangs on the ring by "
         "the radiator on the back wall, out of the way of the fight."),
        (fight_a3(), "A3  Mladen is down: Krešo is free",
         "Krešo: \"About time. Article 1, Mladen: nobody chains up the barman.\""),
    ):
        framed(sheet, d, img, 20, y)
        y = say(d, 20, y + img.height + 8, who, line, 640) + 14
    ay = bullets(d, 20, y, [
        "Zvonko upstairs first, Mladen downstairs second; each fight teaches one Admin's pause on its own.",
        "Krešo walks with the squad to the bridge and can heal or cheer there.",
        "Longer: two boss fights in a row, with the upper deck in between.",
    ], 640)

    # option B
    txt(d, (mid, top), "OPTION B: both together on the bridge, Krešo in the middle", YELLOW)
    b1 = fight_b1()
    framed(sheet, d, b1, mid, top + 20)
    by = say(d, mid, top + 20 + b1.height + 8, "B1  Bridge (12): ZVONKO and MLADEN",
             "Zvonko: \"Folks, it's a double-header on the bridge!\"", 640)
    by = say(d, mid, by + 6, "Mladen", "\"Article 12: the hostage stays in the middle of the room. I checked.\"", 640)
    by = say(d, mid, by + 6, "Krešo, after", "\"Lovely. Now who is flying this thing?\"", 640)
    by = bullets(d, mid, by + 12, [
        "Krešo is chained to the wheel pedestal in the middle. He takes up one tile; the floor around him stays "
        "open, but clubs and seals that miss can land next to him, so the squad has to aim.",
        "The two Admins cover each other's pauses: while Zvonko bows, Mladen seals someone.",
        "One fight instead of two, but 1,400 health in all at level 11 is harder than Martin; it may need "
        "less health each or a heal before the door.",
        "Rooms 8 and 11 still hold the microphone and the empty desk, so the way there stays the same.",
    ], 640)
    low = max(ay, by)
    return sheet.crop((0, 0, right + 10, low + 14))


def main():
    for path, build in ((OUT, build_overview), (LEVELS_OUT, build_levels), (FIGHTS_OUT, build_fights)):
        path.parent.mkdir(parents=True, exist_ok=True)
        build().convert("RGB").save(path)
        print(path.relative_to(ROOT))


if __name__ == "__main__":
    main()
