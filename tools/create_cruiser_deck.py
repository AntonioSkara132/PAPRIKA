#!/usr/bin/env python3
"""The deck of Greblo's cruiser, the way out of the brig after BugBeard's ship hits it.

The approved plan is tools/create_cruiser_escape_concept.py (half size there); here it is at game
size, one pixel per game pixel, drawn like the brig (tools/create_cruiser_brig.py): navy and gold,
iron deck plates, and the north wall of every room seen as a face with lamps on it.

West to east: the brig (the brig area's own art, drawn in again; nobody walks it here), the crew
bunks, the crew passage and the lower passage down to the wardroom, the laundry and the pump room;
the hall, two decks high, with the catwalk along its north wall; the sick bay, the chart room and
the bridge stairs off the forward passage; the galley over the stores; the hangar with the escort.
BugBeard's ship has rammed the hull over the hall.

room() is the floor and walls; props() are the pieces that draw over whoever stands behind them
([foot_y, sprite, left_x, solid_height]); floor_mask() is where people can stand. ROOMS, DOORS and
the *_AT points are the build's (build_dijkhaven_world.py) and the game's (CruiserEscape).
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw

import create_armoury_gpt_concept as ar
from create_armoury_gpt_concept import (INK, NAVY, BLUE, DEEP, GOLD, BRASS, LIGHT, WHITE, SOOT, SHADE, SEAM, IRON, STEEL,
                                         TIN, SILVER, WINE, RED, GREEN, IVORY, BROWN, WOOD, TAN, SAND, LEATHER)
from create_cruiser_brig import drawing, porthole

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'art/concepts'
W, H = 2100, 880
FACE = 22          # the height of a room's north wall, seen from the front

ROOMS = {
    "brig": (20, 140, 580, 440),
    "bunks": (608, 112, 772, 236),
    "passage": (608, 260, 772, 420),
    "lower": (608, 460, 772, 824),
    "wardroom": (20, 500, 300, 808),
    "laundry": (324, 500, 572, 640),
    "pumps": (324, 664, 572, 824),
    "hall": (808, 144, 1296, 824),
    "sickbay": (1328, 112, 1600, 312),
    "chart": (1628, 128, 1816, 312),
    "forward": (1328, 332, 1950, 384),
    "galley": (1328, 404, 1632, 604),
    "stores": (1328, 628, 1632, 836),
    "hangar": (1664, 392, 2040, 824),
    "bridge": (1868, 128, 1996, 312),
}
CATWALK = (808, 144, 1296, 222)    # its walkable strip is under the hall's north wall
RAIL_Y = 220
# Gaps in the bulkheads: (l, t, r, b), all walkable. The numbers are the sheet's.
DOORS = {
    "brig": (580, 356, 608, 404),            # 1
    "bunks": (668, 236, 712, 260),
    "lower": (668, 420, 712, 460),           # 9
    "laundry": (572, 556, 608, 596),
    "pumps": (572, 736, 608, 776),
    "ward_laundry": (300, 556, 324, 596),
    "ward_pumps": (300, 716, 324, 756),
    "catwalk": (772, 168, 808, 208),         # 3
    "sickbay": (1296, 168, 1328, 208),       # 4
    "sick_back": (1440, 312, 1484, 332),
    "galley": (1440, 384, 1484, 404),        # 5
    "chart": (1700, 312, 1744, 332),
    "stores": (1460, 604, 1504, 628),
    "hangar": (1632, 470, 1664, 514),        # 6
}
BRIDGE_STAIRS = (1884, 312, 1932, 332)       # 7, shut: Sevina's way down
HALL_EAST = (1296, 744, 1328, 784)           # 10, the hall floor to the stores, shut by the fire
BREACH_X = 1052
# x, y (bottom row's top), stack size. Staggered along the right side, with a way
# round either side of each stack and the escort's ramp left open.
HANGAR_CARGO = [(1836, 468, 6), (1900, 612, 6), (1808, 738, 6)]
HANGAR_CABINET = (1920, 416)
# Solid screens separate an eastern service route from the cargo lanes, with three openings.
HANGAR_SCREENS = [(1980, 452, 12, 42), (1980, 548, 12, 80), (1980, 700, 12, 62)]
HANGAR_DOUBLES = [
    {"from": [1848, 540], "to": [1944, 540], "mechanical": False, "armed": False},
    {"from": [1820, 690], "to": [1940, 690], "mechanical": False, "armed": False},
    {"from": [1940, 740], "to": [1940, 740], "mechanical": True, "armed": True},
    {"from": [1880, 440], "to": [1880, 440], "mechanical": True, "armed": False},
]
ESCORT = (1740, 520)                         # the escort's middle, nose south
SICK_BEDS = [(1376, 150), (1452, 150), (1528, 150)]

def box(l, t, r, b, color, edge=None):
    ar.box(l, t, r, b, color, edge)


def plates(l, t, r, b, plate=None, seam=SEAM, step=16):
    plate = plate or IRON
    box(l, t, r, b, seam)
    for y in range(t + 2, b, step):
        for x in range(l + 4 + (y // step % 2) * 11, r, 24):
            box(x, y, min(x + 22, r), min(y + step - 2, b), plate)
            ar.dot(x + 2, y + 2, STEEL)


def wall_face(l, t, r, lamps=(), portholes=()):
    """A room's north wall, seen from the front: navy plating, a gold line, brass at its foot."""
    ar.block(l, t, r, t + FACE, 5, BLUE, NAVY)
    ar.line(GOLD, (l + 2, t + 8), (r - 2, t + 8))
    ar.line(BRASS, (l + 1, t + FACE - 3), (r - 1, t + FACE - 3))
    for x in lamps:
        ar.lamp(x, t + 12)
    for x in portholes:
        ar.disc(x, t + 12, 6, BRASS, INK)
        ar.disc(x, t + 12, 4, DEEP, INK)
        ar.dot(x + 1, t + 10, LIGHT)


def bulkheads():
    """Navy between the rooms, with a brass edge round each one."""
    for name, (l, t, r, b) in ROOMS.items():
        if name == "brig":
            continue
        box(l - 6, t - 6, r + 6, b + 6, NAVY, INK)
        box(l - 3, t - 3, r + 3, b + 3, None, BRASS)


def hull():
    box(0, 0, W - 1, H - 1, INK)
    top, bottom = 34, H - 22
    outline = [(10, top), (1990, top), (2060, 210), (2092, 470), (2060, 690), (1990, bottom), (10, bottom)]
    ar.poly(DEEP, *outline, edge=INK)
    inner = [(16, top + 6), (1986, top + 6), (2052, 212), (2084, 470), (2052, 688), (1986, bottom - 6), (16, bottom - 6)]
    ar.poly(NAVY, *inner, edge=BRASS)
    for i in range(len(inner) - 1):
        ar.line(GOLD, inner[i], inner[i + 1])
    # Plates and rivets on the hull from above.
    for y in range(top + 14, top + 70, 14):
        for x in range(30, 1980, 46):
            ar.line(BLUE, (x, y), (x + 40, y))
            ar.dot(x, y + 2, STEEL)
    for x in range(60, 1980, 140):
        porthole(x, top + 40)


def breach():
    """BugBeard's ship, rammed in from above over the hall: a green bow with a boarding claw."""
    cx, top = BREACH_X, 0
    # The torn hull round it.
    ar.poly(SOOT, (cx - 140, 30), (cx + 150, 30), (cx + 120, 150), (cx - 120, 150), edge=INK)
    for dx in range(-130, 140, 22):
        ar.poly(TIN, (cx + dx, 30 + abs(dx) % 17), (cx + dx + 10, 44), (cx + dx + 4, 60 + abs(dx) % 9), edge=INK)
    green, light = (52, 72, 44), (78, 104, 58)
    ar.poly(green, (cx - 120, top), (cx + 120, top), (cx + 84, top + 70), (cx + 30, top + 100), (cx - 30, top + 100),
            (cx - 84, top + 70), edge=INK)
    ar.poly(light, (cx - 84, top + 70), (cx - 30, top + 100), (cx + 30, top + 100), (cx + 84, top + 70),
            (cx + 56, top + 60), (cx - 56, top + 60), edge=INK)
    for x in range(cx - 96, cx + 97, 24):
        ar.disc(x, top + 22, 4, (120, 210, 80), INK)
        ar.dot(x - 1, top + 21, IVORY)
    for dx in (-45, -15, 15, 45):
        ar.poly(SILVER, (cx + dx - 8, top + 94), (cx + dx + 8, top + 94), (cx + dx, top + 128), edge=INK)
    # Ropes down to the hall floor.
    for dx in (-60, 70):
        ar.line(TAN, (cx + dx, top + 70), (cx + dx + 6, 300))
        ar.line(LEATHER, (cx + dx + 1, top + 70), (cx + dx + 7, 300))


def rooms_floor():
    for name, (l, t, r, b) in ROOMS.items():
        if name == "brig":
            continue
        plates(l, t, r, b, SHADE if name in ("lower", "passage", "forward") else IRON)
    for (l, t, r, b) in list(DOORS.values()) + [BRIDGE_STAIRS, HALL_EAST]:
        plates(l, t, r, b, IRON)


def faces():
    lamps = {"bunks": (640, 740), "passage": (690,), "lower": (690,), "wardroom": (80, 160, 240), "laundry": (400, 500),
             "pumps": (400, 500), "sickbay": (1400, 1530), "chart": (1720,), "galley": (1400, 1560), "stores": (1480,),
             "hangar": (1720, 1920), "bridge": (1930,)}
    for name, (l, t, r, b) in ROOMS.items():
        if name in ("brig", "hall", "forward"):
            continue
        wall_face(l, t, r, lamps.get(name, ()))
    wall_face(1328, 332, 1950, (1380, 1600, 1800))
    # The hall's north wall is two decks high: the catwalk runs along its foot.
    l, t, r, b = ROOMS["hall"]
    ar.block(l, t, r, t + FACE, 5, BLUE, NAVY)
    ar.line(GOLD, (l + 2, t + 8), (r - 2, t + 8))
    for x in range(l + 40, r, 110):
        ar.lamp(x, t + 12)


def catwalk():
    l, t, r, _ = CATWALK
    box(l, t + FACE, r, RAIL_Y, SEAM)
    for x in range(l + 2, r, 8):
        box(x, t + FACE + 2, x + 6, RAIL_Y - 2, STEEL)
        ar.line(SILVER, (x, t + FACE + 3), (x + 6, t + FACE + 3))
    ar.stripes(l, RAIL_Y - 4, r, 4)
    # Its shadow on the hall floor below.
    box(l, RAIL_Y + 1, r, RAIL_Y + 26, SOOT)
    for x in range(l, r, 6):
        ar.line(SHADE, (x, RAIL_Y + 2), (x + 3, RAIL_Y + 26))
    # Struts down to the floor.
    for x in range(l + 30, r, 90):
        box(x - 2, RAIL_Y + 2, x + 2, RAIL_Y + 30, IRON, INK)


def hall_floor():
    l, t, r, b = ROOMS["hall"]
    # A big gold rose in the middle, scorched; benches knocked over; Zeravica's burns.
    cx, cy = (l + r) // 2, 520
    ar.rose(cx, cy, 44, BRASS)
    ar.disc(cx, cy, 6, IRON, BRASS)
    for x, y in ((880, 420), (1180, 600), (960, 720), (1220, 360), (900, 610)):
        ar.blast_scar(x, y, 2)
    for x, y in ((850, 300), (1240, 470), (1010, 780), (1120, 330)):
        ar.oil(x, y)
    for x, y, flip in ((862, 360, False), (1226, 700, True), (1110, 770, False)):
        bench_down(x, y, flip)


def bench_down(x, y, flip):
    s = -1 if flip else 1
    ar.poly(WOOD, (x, y), (x + 40 * s, y - 6), (x + 42 * s, y + 2), (x + 2 * s, y + 8), edge=INK)
    ar.line(TAN, (x + 2 * s, y + 1), (x + 38 * s, y - 4))


def lower_rooms():
    # Wardroom: officers' long table, chairs, a portrait of the President, a sideboard.
    l, t, r, b = ROOMS["wardroom"]
    box(l + 30, t + 4, l + 70, t + 18, BRASS, INK)
    box(l + 33, t + 6, l + 67, t + 16, NAVY)
    ar.disc(l + 50, t + 11, 3, GOLD)
    ar.stripes(l + 10, b - 8, r - 10, 4)
    # Laundry: drying lines.
    l, t, r, b = ROOMS["laundry"]
    for y in (t + 34, t + 60):
        ar.line(TIN, (l + 10, y), (r - 10, y))
        for x in range(l + 20, r - 20, 26):
            box(x, y, x + 14, y + 14, (IVORY, WHITE, (110, 130, 180))[(x // 26) % 3], INK)
    # Pump room: pipes along the wall.
    l, t, r, b = ROOMS["pumps"]
    for j, c in ((t + FACE + 6, IRON), (t + FACE + 12, STEEL)):
        ar.line(INK, (l, j), (r, j), width=5)
        ar.line(c, (l, j), (r, j), width=3)
    ar.grating(l + 20, b - 40, l + 80, b - 10)
    # The lower passage: a grating down its middle and oil.
    l, t, r, b = ROOMS["lower"]
    ar.grating(l + 60, t + 60, l + 104, b - 30)
    ar.oil(l + 40, t + 200)
    # Crew passage: the stripe and a dropped cap.
    l, t, r, b = ROOMS["passage"]
    ar.oil(l + 120, t + 120)
    box(l + 30, t + 110, l + 40, t + 114, NAVY, INK)
    box(l + 32, t + 108, l + 38, t + 110, GOLD)


def sick_bay_floor():
    l, t, r, b = ROOMS["sickbay"]
    box(l, t + FACE, r, b, (196, 204, 214))
    for y in range(t + FACE, b, 12):
        ar.line((176, 184, 198), (l, y), (r, y))
    for x in range(l, r, 12):
        ar.line((176, 184, 198), (x, t + FACE), (x, b))
    # A red cross on the wall, the medicine cabinet.
    box(r - 46, t + 4, r - 20, t + 18, WHITE, INK)
    box(r - 36, t + 6, r - 30, t + 16, RED)
    box(r - 41, t + 9, r - 25, t + 13, RED)


def chart_room_floor():
    l, t, r, b = ROOMS["chart"]
    # Star charts pinned to the wall and a spilt box of pins.
    for x in range(l + 16, r - 30, 44):
        box(x, t + 3, x + 30, t + 18, (230, 214, 180), INK)
        ar.line(RED, (x + 4, t + 14), (x + 26, t + 6))
        ar.dot(x + 10, t + 8, NAVY)


def bridge_stairs():
    l, t, r, b = ROOMS["bridge"]
    # Stairs up, seen from above, behind a shut grille: the bridge is up there.
    for i, y in enumerate(range(t + FACE + 6, b - 4, 12)):
        box(l + 14, y, r - 14, y + 10, STEEL if i % 2 else TIN, INK)
    l, t, r, b = BRIDGE_STAIRS
    box(l, t - 4, r, b + 4, IRON, INK)
    for x in range(l + 3, r, 5):
        ar.line(SILVER, (x, t - 3), (x, b + 3))
    ar.stripes(l, b + 5, r, 4)


def galley_floor():
    l, t, r, b = ROOMS["galley"]
    # Black and white tiles, water on the floor later; the stoves along the wall.
    for y in range(t + FACE, b, 12):
        for x in range(l, r, 12):
            box(x, y, x + 11, y + 11, WHITE if ((x - l) // 12 + (y - t) // 12) % 2 else (70, 70, 84))
    for x in (l + 16, l + 76):
        ar.block(x, t + FACE - 4, x + 52, t + FACE + 22, 10, STEEL, IRON)
        for k in (12, 36):
            ar.disc(x + k, t + FACE + 1, 6, SOOT, INK)
            ar.disc(x + k, t + FACE + 1, 3, (230, 110, 50))


def stores_floor():
    l, t, r, b = ROOMS["stores"]
    ar.stripes(l + 10, b - 10, r - 10, 4)
    for x, y in ((l + 60, t + 120), (l + 200, t + 160)):
        ar.oil(x, y)
    # The burn coming in from the hall's east door.
    for k in range(8):
        ar.blast_scar(l + 14 + k * 9, HALL_EAST[1] + 20 - k * 3, 1)


def hangar_floor():
    l, t, r, b = ROOMS["hangar"]
    for x in range(l + 20, r - 20, 60):
        ar.line(GOLD, (x, t + 60), (x, b - 40))
    ar.disc(ESCORT[0], ESCORT[1] + 30, 70, None, GOLD)
    ar.disc(ESCORT[0], ESCORT[1] + 30, 66, None, BRASS)
    # The cardboard trolleys run on exposed rails. They repeat this route, unlike a person.
    for double in HANGAR_DOUBLES:
        if double["mechanical"]:
            x, y = double["from"]
            ar.disc(x, y, 7, None, BRASS)
            continue
        x, y = double["from"]
        end = double["to"][0]
        for dy in (-2, 2):
            ar.line(STEEL, (x, y + dy), (end, y + dy))
        for bx in range(x, end + 1, 10):
            ar.line(SOOT, (bx, y - 3), (bx, y + 3))
    # The route round the screens joins the cargo lanes at each gap. Anyone can use it.
    ar.line(BRASS, (2016, 430), (2016, 788))
    for y in (516, 666, 788):
        ar.poly(GOLD, (2009, y - 4), (2016, y), (2009, y + 4))
    # The hangar doors to space, along the bottom.
    box(l + 20, b - 24, r - 20, b, DEEP, INK)
    for x in range(l + 24, r - 20, 18):
        ar.poly(GOLD, (x, b - 4), (x + 8, b - 20), (x + 12, b - 20), (x + 4, b - 4))
    box(r - 60, t + FACE + 6, r - 20, t + FACE + 60, IRON, INK)     # the launch lever's box
    ar.line(SILVER, (r - 40, t + FACE + 30), (r - 58, t + FACE + 70), width=3)


def brig_block(img):
    import create_cruiser_brig as brig_art
    brig = brig_art.room()
    for foot, s, x, _ in sorted(brig_art.props(), key=lambda p: p[0]):
        brig.alpha_composite(s, (x, foot - s.height))
    l, t, _, _ = ROOMS["brig"]
    img.alpha_composite(brig, (l, t))


def room():
    img = Image.new('RGB', (W, H), INK)
    ar.d = ImageDraw.Draw(img)
    hull()
    bulkheads()
    rooms_floor()
    faces()
    hall_floor()
    catwalk()
    lower_rooms()
    sick_bay_floor()
    chart_room_floor()
    bridge_stairs()
    galley_floor()
    stores_floor()
    hangar_floor()
    ar.snap(img)
    ar.d = ImageDraw.Draw(img)
    breach()                       # after the snap: the palette has no green for BugBeard's ship
    img = img.convert('RGBA')
    brig_block(img)
    return img


# ---------- props: drawn over whoever stands behind them ----------

def sprite(w, h, draw, ox, oy):
    s = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    with drawing(s, -ox, -oy):
        draw()
    return s


def railing():
    l, _, r, _ = CATWALK
    def draw():
        for x in range(l, r + 1, 24):
            ar.line(INK, (x, RAIL_Y - 14), (x, RAIL_Y), width=3)
            ar.line(STEEL, (x, RAIL_Y - 14), (x, RAIL_Y))
        ar.line(INK, (l, RAIL_Y - 14), (r, RAIL_Y - 14), width=4)
        ar.line(TIN, (l, RAIL_Y - 14), (r, RAIL_Y - 14), width=2)
        ar.line(GOLD, (l, RAIL_Y - 15), (r, RAIL_Y - 15))
        ar.line(INK, (l, RAIL_Y - 6), (r, RAIL_Y - 6), width=2)
    return sprite(r - l + 2, 18, draw, l, RAIL_Y - 16)


def bunk_bed(x, y):
    def draw():
        box(x + 2, y + 4, x + 64, y + 30, SHADE)
        ar.block(x, y, x + 62, y + 26, 14, TIN, IRON)
        box(x + 3, y + 3, x + 59, y + 13, NAVY, INK)
        ar.plate(x + 5, y + 3, x + 19, y + 12, 3, IVORY)
        for i in (x + 1, x + 58):
            box(i, y + 14, i + 3, y + 26, STEEL, INK)
    return sprite(68, 32, draw, x, y)


def sick_bed(x, y):
    def draw():
        box(x + 2, y + 4, x + 52, y + 92, SHADE)
        ar.block(x, y, x + 50, y + 88, 74, WHITE, SILVER)
        box(x + 6, y + 4, x + 44, y + 20, (220, 230, 240), INK)
        ar.line((200, 210, 226), (x + 6, y + 40), (x + 44, y + 40))
        for i in (x + 2, x + 46):
            box(i, y + 76, i + 3, y + 88, STEEL, INK)
    return sprite(56, 96, draw, x, y)


def long_table(x, y, w, h, top=TAN, face=WOOD):
    def draw():
        box(x + 3, y + 4, x + w + 3, y + h + 4, SHADE)
        ar.block(x, y, x + w, y + h, h - 8, top, face)
        ar.line(SAND, (x + 1, y + 1), (x + w - 1, y + 1))
    return sprite(w + 8, h + 8, draw, x, y)


def wardroom_table():
    x, y, w, h = 70, 620, 160, 40
    def draw():
        box(x + 3, y + 4, x + w + 3, y + h + 4, SHADE)
        ar.block(x, y, x + w, y + h, h - 8, (150, 34, 40), WOOD)
        ar.line(GOLD, (x + 2, y + 2), (x + w - 2, y + 2))
        for i in range(x + 14, x + w - 8, 26):
            ar.disc(i, y + 14, 4, WHITE, INK)
            ar.dot(i, y + 14, BROWN)
        ar.disc(x + w // 2, y + 10, 6, GOLD, INK)
    return sprite(w + 8, h + 8, draw, x, y)


def machine(x, y, kind):
    def draw():
        box(x + 2, y + 4, x + 44, y + 50, SHADE)
        ar.block(x, y, x + 42, y + 46, 12, TIN, STEEL)
        if kind == "wash":
            ar.disc(x + 21, y + 30, 11, INK)
            ar.disc(x + 21, y + 30, 9, (110, 150, 200), INK)
            ar.dot(x + 18, y + 27, WHITE)
        else:
            ar.disc(x + 21, y + 28, 12, BRASS, INK)
            ar.disc(x + 21, y + 28, 7, IRON, INK)
            ar.line(RED, (x + 21, y + 28), (x + 26, y + 22))
    return sprite(48, 54, draw, x, y)


def tank(x, y):
    def draw():
        ar.oval(x + 20, y + 74, 22, 6, SHADE)
        box(x, y, x + 40, y + 72, (90, 120, 170), INK)
        ar.oval(x + 20, y, 20, 6, (120, 150, 200), INK)
        for j in (y + 20, y + 50):
            ar.line(BRASS, (x, j), (x + 40, j))
        ar.line(SILVER, (x + 6, y + 6), (x + 6, y + 68))
    return sprite(46, 84, draw, x, y - 8)


def counter(x, y, w):
    def draw():
        box(x + 2, y + 4, x + w + 2, y + 30, SHADE)
        ar.block(x, y, x + w, y + 26, 12, STEEL, IRON)
        ar.line(SILVER, (x + 1, y + 1), (x + w - 1, y + 1))
        for i in range(x + 14, x + w - 10, 40):
            ar.oval(i, y + 6, 9, 4, WHITE, INK)                         # plates of the officers' duck
            ar.oval(i, y + 5, 5, 2, (200, 120, 60))
    return sprite(w + 6, 34, draw, x, y)


def duck_rack(x, y, w):
    def draw():
        ar.line(INK, (x, y), (x + w, y), width=3)
        ar.line(WOOD, (x, y), (x + w, y))
        for i in range(x + 10, x + w - 4, 22):
            ar.line(SILVER, (i, y), (i, y + 6))
            ar.oval(i, y + 14, 7, 9, (220, 150, 80), INK)
            ar.oval(i - 2, y + 11, 2, 3, (245, 200, 120))
    return sprite(w + 4, 28, draw, x, y - 2)


def crate_stack(x, y, n):
    def draw():
        for k in range(n):
            ar.case(x + (k % 2) * 30, y - (k // 2) * 14, k % 3 == 2)
    return sprite(64, 36 + (n // 2) * 14, draw, x, y - (n // 2) * 14)


def chart_table(x, y):
    def draw():
        box(x + 3, y + 4, x + 83, y + 40, SHADE)
        ar.block(x, y, x + 80, y + 36, 26, (230, 214, 180), WOOD)
        ar.line(RED, (x + 10, y + 20), (x + 40, y + 8), (x + 70, y + 16))
        for i, j in ((x + 10, y + 20), (x + 40, y + 8), (x + 70, y + 16)):
            ar.disc(i, j, 2, NAVY)
        box(x + 56, y + 3, x + 70, y + 10, BRASS, INK)                  # a compass box
    return sprite(88, 46, draw, x, y)


def maintenance_cabinet(x, y):
    def draw():
        box(x + 2, y + 4, x + 42, y + 58, SHADE)
        ar.block(x, y, x + 40, y + 54, 42, BLUE, IRON)
        box(x + 4, y + 6, x + 36, y + 40, NAVY, STEEL)
        ar.line(GOLD, (x + 20, y + 8), (x + 20, y + 38))
        for dx in (16, 24):
            box(x + dx, y + 20, x + dx + 1, y + 26, BRASS)
        for dy in (10, 14, 18):
            ar.line(STEEL, (x + 6, y + dy), (x + 14, y + dy))
    return sprite(44, 60, draw, x, y)


def maintenance_screen(x, y, w, h):
    def draw():
        ar.block(x, y - 20, x + w, y + h, 22, BLUE, IRON)
        ar.line(GOLD, (x + 2, y - 20), (x + 2, y + h - 4))
        for dy in range(y - 12, y + h - 8, 12):
            ar.line(STEEL, (x + 4, dy), (x + w - 3, dy))
    return sprite(w + 4, h + 24, draw, x - 2, y - 22)


def hangar_cover():
    """The solid footprints and Greblo's positions round them, in deck coordinates.

    Also written by the map builder, so the AI uses the same obstacles as the map.
    He and the player use the ordinary paths round them; the points aren't teleports.
    """
    rects = [[ESCORT[0] - 65, ESCORT[1] - 40, 130, 150]]
    for x, y, _ in HANGAR_CARGO:
        rects.append([x + 2, y - 18, 60, 42])
    x, y = HANGAR_CABINET
    rects.append([x + 2, y + 30, 40, 24])
    rects.extend([list(rect) for rect in HANGAR_SCREENS])
    points = []
    for x, y, w, h in rects:
        points.extend([[x + w / 2, y - 18], [x + w / 2, y + h + 18],
                       [x - 18, y + h / 2], [x + w + 18, y + h / 2]])
    return {"rects": rects, "points": points, "doubles": HANGAR_DOUBLES}


def escort():
    """A Republic escort from above, nose to the south: navy and gold, the canopy open."""
    cx, cy = ESCORT
    w, h = 130, 220
    def draw():
        l, t = cx - w // 2, cy - h // 2
        ar.oval(cx, t + h - 6, 52, 10, SHADE)
        ar.poly(NAVY, (cx, t + h), (cx + 30, t + h - 60), (cx + 34, t + 50), (cx + 20, t + 6), (cx - 20, t + 6),
                (cx - 34, t + 50), (cx - 30, t + h - 60), edge=INK)
        ar.poly(DEEP, (cx - 32, t + 80), (cx - 62, t + 140), (cx - 58, t + 160), (cx - 30, t + 146), edge=INK)
        ar.poly(DEEP, (cx + 32, t + 80), (cx + 62, t + 140), (cx + 58, t + 160), (cx + 30, t + 146), edge=INK)
        ar.line(GOLD, (cx, t + 12), (cx, t + h - 14))
        ar.line(BRASS, (cx - 22, t + 40), (cx - 22, t + h - 64))
        ar.line(BRASS, (cx + 22, t + 40), (cx + 22, t + h - 64))
        ar.poly((150, 210, 236), (cx, t + h - 10), (cx + 14, t + h - 40), (cx - 14, t + h - 40), edge=INK)
        for ex in (cx - 14, cx + 14):
            box(ex - 8, t, ex + 8, t + 12, IRON, INK)
            box(ex - 4, t - 2, ex + 4, t, (250, 180, 80))
        ar.disc(cx, t + 100, 8, GOLD, INK)
        ar.dot(cx - 2, t + 98, LIGHT)
    return sprite(w + 4, h + 8, draw, cx - w // 2 - 2, cy - h // 2 - 4)


def props():
    out = []
    out.append([RAIL_Y + 2, railing(), CATWALK[0], 0])
    l, t, r, b = ROOMS["bunks"]
    for i, (x, y) in enumerate(((l + 8, t + FACE + 4), (l + 92, t + FACE + 4))):
        out.append([y + 30, bunk_bed(x, y), x, 14])
    for x, y in SICK_BEDS:
        out.append([y + 94, sick_bed(x - 25, y - 6), x - 25, 20])
    out.append([668, wardroom_table(), 70, 30])
    l, t, r, b = ROOMS["laundry"]
    for x in (l + 20, l + 76, l + 132):
        out.append([b - 6, machine(x, b - 56, "wash"), x, 14])
    l, t, r, b = ROOMS["pumps"]
    for x in (l + 100, l + 160):
        out.append([t + FACE + 80, tank(x, t + FACE + 10), x, 16])
    out.append([b - 14, machine(l + 196, b - 62, "pump"), l + 196, 14])
    l, t, r, b = ROOMS["galley"]
    out.append([t + 150, counter(l + 60, t + 120, 180), l + 60, 16])
    out.append([t + FACE + 28, duck_rack(l + 140, t + FACE + 6, 150), l + 140, 0])
    l, t, r, b = ROOMS["stores"]
    for x, y, n in ((l + 30, t + 90, 4), (l + 180, t + 80, 5), (l + 100, t + 170, 3), (l + 230, t + 170, 2)):
        out.append([y + 24, crate_stack(x, y, n), x, 16])
    l, t, r, b = ROOMS["chart"]
    out.append([t + 106, chart_table(l + 50, t + 64), l + 50, 18])
    for x, y, n in HANGAR_CARGO:
        out.append([y + 24, crate_stack(x, y, n), x, 42])
    x, y = HANGAR_CABINET
    out.append([y + 54, maintenance_cabinet(x, y), x, 24])
    for x, y, w, h in HANGAR_SCREENS:
        out.append([y + h, maintenance_screen(x, y, w, h), x - 2, h])
    s = escort()
    out.append([ESCORT[1] + 110, s, ESCORT[0] - 67, 150])
    return out


# ---------- where people can stand ----------

def floor_mask():
    mask = Image.new('L', (W, H), 0)
    d = ImageDraw.Draw(mask)
    for name, (l, t, r, b) in ROOMS.items():
        if name in ("brig", "hall", "bridge"):
            continue
        d.rectangle((l + 4, t + FACE + 6, r - 4, b - 6), fill=255)
    l, t, r, _ = CATWALK
    d.rectangle((l, t + FACE + 4, r, RAIL_Y - 10), fill=255)
    d.rectangle((1332, 332 + FACE - 6, 1946, 380), fill=255)       # the forward passage: people stand against its wall
    for l, t, r, b in DOORS.values():
        d.rectangle((l - 10, t, r + 10, b), fill=255)         # reaching into the rooms past their edges
    for name, (l, t, r, b) in ROOMS.items():
        if name in ("wardroom", "laundry", "pumps", "lower", "passage", "bunks", "sickbay", "chart", "galley", "stores", "hangar"):
            d.rectangle((l + 4, t + FACE + 6, r - 4, b - 6), fill=255)
    # Doors into rooms whose north wall is in the way: open through the wall face.
    for key in ("bunks", "lower", "sick_back", "galley", "chart", "stores"):
        l, t, r, b = DOORS[key]
        d.rectangle((l + 4, t - 8, r - 4, b + FACE + 8), fill=255)
    hl, ht, hr, hb = ROOMS["hangar"]
    d.rectangle((hl + 20, hb - 30, hr - 20, hb), fill=0)           # the hangar doors to space
    return mask


def main():
    img = room()
    for foot, s, x, _ in sorted(props(), key=lambda p: p[0]):
        img.alpha_composite(s, (x, foot - s.height))
    img.save(OUT / 'cruiser_deck_concept.png')
    mask = floor_mask().convert('RGBA')
    mask.putalpha(90)
    view = img.copy()
    view.alpha_composite(mask)
    view.save('/dev/shm/cruiser_deck_mask.png')


if __name__ == '__main__':
    main()
