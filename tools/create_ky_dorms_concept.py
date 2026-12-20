#!/usr/bin/python3
"""Concept sheet for the KinderYouth school's dormitory floor redone like the teachers' floor
(art/concepts/ky_teachers_rooms_concept.png, approved 2026-11-28). Nothing here goes into the game yet.

One elliptical hall round the crater, the same size and at the same angle as the teachers' hall, with
the bridge straight across it. Every room is its own area: a door in the hall moves the party into
the room, and the room's own door takes it back. Each room is a plain rectangle with its back wall
seen from the front.

The rooms, the doors and their states come from create_phoenix_ky_floors.py's spec_dorms():

- Dormitories A, B and C: locked; Olgra's keys open them (kdorm_a, kdorm_b, kdorm_c).
- The matron's room: its hall door is bolted on the matron's side (kbolt_dorms_1); an open door
  joins it to the wash room, and a door bolted on both sides to the near stairs (kshut_dorms_2).
- The cooler: its hall door is bolted on both sides (kshut_dorms_1); the only way in is from the
  linen store, through a door bolted on the linen store's side (kbolt_dorms_2).
- The boot room has no hall door; it opens off the far stairs. The linen store has none either;
  it opens off the near stairs.

Writes art/concepts/ky_dorms_rooms_concept.png.
"""

import math
import pathlib
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

from create_phoenix_concept import (INK, BASALT, BASALT_LIGHT, BASALT_DARK, LAVA_DEEP, GLOW, FLAG, DOOR, WOOD,
                                    WOOD_LIGHT, WOOD_DARK, ASH, ASH_DARK, WHITE, WHITE_D, STEEL, STEEL_DARK, REDS,
                                    shade)
import create_phoenix_concept as c
import create_phoenix_ky_floors as kf
import create_phoenix_ky_wings as kw
import create_phoenix_ky_teachers as kt

BAND = kw.BAND
DOOR_W = kw.DOOR_W
# Below the dormitory floor there is only the drill yard, so the crater shows one ledge on its way down.
LEDGES = (0.46,)

# The colours of the dotted lines and the door numbers, by the door's state.
STATE_COL = {"open": (120, 220, 120), "locked": (245, 205, 80), "bolt": (245, 140, 60), "shut": (230, 70, 70)}
STATE_TEXT = {"open": "open", "locked": "LOCKED", "bolt": "BOLTED on one side", "shut": "BOLTED on both sides"}

# The rooms with a door in the hall: short name, title, kind, floor, size, the angle of the hall door
# (-90 north, 0 east, 90 south, 180 west) and the hall door's state.
HALL_ROOMS = [
    ("dorm_a", "Dormitory A", "dorm", "wood", (232, 140), -90, "locked"),
    ("dorm_b", "Dormitory B", "dorm", "wood", (200, 128), -44, "locked"),
    ("far_stairs", "The Far Stairs", "stairs", "plain", (128, 96), 0, "open"),
    ("dorm_c", "Dormitory C", "dorm", "wood", (176, 120), 40, "locked"),
    ("wash", "The Wash Room", "wash", "wash", (192, 116), 90, "open"),
    ("matron", "The Matron's Room", "matron", "wood", (156, 112), 140, "bolt"),
    ("near_stairs", "The Near Stairs", "stairs", "plain", (144, 104), 180, "open"),
    ("cooler", "The Cooler", "cell", "plain", (96, 84), 226, "shut"),
]
# The rooms with no hall door, reached through another room.
SIDE_ROOMS = [
    ("boots", "The Boot Room", "boots", "plain", (136, 108)),
    ("linen", "The Linen Store", "linen", "plain", (136, 108)),
]
# The doors between rooms: (room, wall, along), (room, wall, along), state, the room the bolt is in.
# "along" is a share of the wall's length.
LINKS = [
    (("far_stairs", "back", 0.72), ("boots", "front", 0.5), "open", None),
    (("near_stairs", "back", 0.78), ("linen", "front", 0.5), "open", None),
    (("linen", "right", 0.62), ("cooler", "left", 0.62), "bolt", "linen"),
    (("wash", "left", 0.62), ("matron", "right", 0.62), "open", None),
    (("matron", "left", 0.62), ("near_stairs", "front", 0.78), "shut", None),
]
# The stair flights in the stairwells (only the near stairs go down, to the drill yard).
FLIGHTS = {"far_stairs": [("kdorm_up_e", True)], "near_stairs": [("kdorm_up_w", True), ("kdorm_yard", False)]}
# Where each room sits on the sheet (its centre).
SHEET_W, SHEET_H = 1320, 1000
SHEET_AT = {
    "dorm_a": (660, 128), "dorm_b": (1010, 205), "boots": (1200, 345), "far_stairs": (1215, 520),
    "dorm_c": (1110, 805), "wash": (660, 890), "matron": (245, 800), "near_stairs": (110, 540),
    "linen": (120, 340), "cooler": (330, 200),
}
# Markers: (area, x, y, letter, colour, what it is). x and y are shares of the room's floor below the
# back wall, or hall pixels for the hall.
WHO = {"guard": (230, 70, 70), "teacher": (120, 170, 245), "child": (250, 230, 120), "hacker": (200, 120, 240),
       "opto": (120, 230, 220)}


def floor(a, kind):
    if kind == "wash":                                          # pale glazed tiles with grout lines
        d = a.d
        d.rectangle((0, BAND, a.w, a.h), fill=(120, 132, 140))
        for y in range(BAND, a.h, 7):
            for x in range(0, a.w, 7):
                d.rectangle((x + 1, y + 1, x + 6, y + 6), fill=a.r.choice(((196, 206, 210), (186, 198, 204), (204, 212, 214))))
    else:
        kw.floor_fill(a, kw.FLOORS.get(kind, "plain"), (0, BAND, a.w, a.h))


# ---------- the furniture ----------

def bed(a, x, y, head_up=True, small=False, num=None):
    """A child's bed seen from above: frame, grey blanket, white pillow at the head, a chest at the foot."""
    d = a.d
    bw, bl = (10, 17) if small else (12, 20)
    d.rectangle((x, y, x + bw, y + bl), fill=WOOD_DARK, outline=INK)
    d.rectangle((x + 1, y + 1, x + bw - 1, y + bl - 1), fill=(150, 150, 162))
    py = y + 1 if head_up else y + bl - 5
    d.rectangle((x + 2, py, x + bw - 2, py + 3), fill=WHITE)
    d.line((x + 1, y + bl // 2 + (1 if head_up else -1), x + bw - 1, y + bl // 2 + (1 if head_up else -1)), fill=(124, 124, 138))  # the fold
    cy = y + bl + 2 if head_up else y - 7
    d.rectangle((x + 1, cy, x + bw - 1, cy + 5), fill=WOOD, outline=INK)             # the chest at the foot
    d.point((x + bw // 2, cy + 2), fill=GLOW)
    a.blocked.append((x, min(y, cy), x + bw, max(y + bl, cy + 5)))


def washstand(a, x, y):
    d = a.d
    d.rectangle((x, y, x + 14, y + 9), fill=WOOD, outline=INK)
    d.ellipse((x + 2, y + 1, x + 10, y + 7), fill=STEEL, outline=INK)
    d.ellipse((x + 4, y + 2, x + 8, y + 6), fill=(110, 140, 170))
    d.rectangle((x + 11, y - 3, x + 13, y + 3), fill=WHITE_D, outline=INK)           # the jug
    a.blocked.append((x, y - 3, x + 14, y + 9))


def dorm_windows(a, doors):
    """The windows on a dormitory's back wall: either side of the rules board in the middle, clear of the doors."""
    cx = a.w // 2
    return [x for x in (cx - 72, cx - 40, cx + 40, cx + 72)
            if 30 <= x <= a.w - 30 and all(abs(x - at) > DOOR_W // 2 + 12 for at in doors)]


def dormitory(a, beds_back, beds_front, small=False, skip=(), luka=False):
    """Beds with their heads to the back wall and to the front wall, chests at their feet, an open floor
    between the two rows, and a washstand by the side wall. `skip` are door places along the back or front.
    With `luka`, the bed under the first window is ringed in yellow: Luka's, by the window."""
    bw = 10 if small else 12
    step = bw + 8

    def row(n, wall):
        doors = [at for w, at in skip if w == wall]
        if not doors:
            width = n * step - 8
            return [a.w // 2 - width // 2 + i * step for i in range(n)]
        dx = doors[0]
        left = n if dx > a.w - 50 else n // 2
        right = n - left
        end = dx - DOOR_W // 2 - 8                              # the beds stop short of the door on each side
        start = dx + DOOR_W // 2 + 8
        return [end - (left - i) * step + 8 for i in range(left)] + [start + i * step for i in range(right)]

    back = row(beds_back, "back")
    for x in back:
        bed(a, x, BAND + 3, True, small)
    bl = 17 if small else 20
    for x in row(beds_front, "front"):
        bed(a, x, a.h - bl - 6, False, small)
    washstand(a, 8, (BAND + a.h) // 2 - 4)
    windows = dorm_windows(a, [at for w, at in skip if w == "back"])
    if luka and windows:
        x = min(back, key=lambda bx: abs(bx + bw / 2 - windows[0]))
        windows[0] = x + bw // 2                                # the window straight above his bed
        a.d.rectangle((x - 2, BAND + 1, x + bw + 2, BAND + bl + 11), outline=(245, 205, 80))
    for x in windows:
        kw.window(a.d, x, 4)


def wash_room(a, door_x):
    d = a.d
    # Two long troughs on legs down the middle, a pump, tubs in the corners and drains in the floor.
    for y in (BAND + 30, BAND + 62):
        for x0, x1 in ((22, a.w // 2 - 10), (a.w // 2 + 10, a.w - 22)):
            d.rectangle((x0, y, x1, y + 8), fill=STEEL_DARK, outline=INK)
            d.rectangle((x0 + 2, y + 2, x1 - 2, y + 6), fill=(96, 130, 160))
            for x in range(x0 + 6, x1 - 4, 10):
                d.line((x, y + 3, x + 3, y + 3), fill=(150, 180, 200))
            a.blocked.append((x0, y, x1, y + 8))
    d.rectangle((a.w // 2 - 3, BAND + 44, a.w // 2 + 3, BAND + 52), fill=STEEL, outline=INK)   # the pump
    d.line((a.w // 2 + 3, BAND + 45, a.w // 2 + 9, BAND + 42), fill=STEEL_DARK)
    for x in (10, a.w - 30):
        d.ellipse((x, a.h - 24, x + 20, a.h - 8), fill=STEEL_DARK, outline=INK)               # a tub
        d.ellipse((x + 3, a.h - 21, x + 17, a.h - 11), fill=(110, 140, 170))
        a.blocked.append((x, a.h - 24, x + 20, a.h - 8))
    for x in (a.w // 2 - 40, a.w // 2 + 40):
        d.rectangle((x - 3, a.h - 16, x + 3, a.h - 12), fill=INK)                               # a drain
        d.line((x - 2, a.h - 14, x + 2, a.h - 14), fill=STEEL)


def matron_room(a):
    d = a.d
    w, h = a.w, a.h
    d.rectangle((w - 34, BAND + 3, w - 18, BAND + 27), fill=WOOD_DARK, outline=INK)            # her bed
    d.rectangle((w - 33, BAND + 4, w - 19, BAND + 26), fill=(200, 196, 210))
    d.rectangle((w - 32, BAND + 5, w - 20, BAND + 8), fill=WHITE)
    a.blocked.append((w - 34, BAND + 3, w - 18, BAND + 27))
    cx, cy = w // 2 - 6, BAND + 46                                                              # her desk and the ledger
    c.tbl(d, cx - 12, cy, 24, 10)
    d.rectangle((cx - 6, cy + 2, cx + 4, cy + 7), fill=WHITE_D, outline=INK)
    d.line((cx - 1, cy + 2, cx - 1, cy + 7), fill=INK)
    a.blocked.append((cx - 16, cy - 4, cx + 16, cy + 14))
    d.rectangle((14, h - 22, 40, h - 10), fill=(110, 80, 60), outline=INK)                    # a rag rug and a chair
    d.rectangle((22, h - 32, 28, h - 26), fill=WOOD_DARK, outline=INK)


def boot_room(a):
    d = a.d
    # Benches round the walls with the boots in pairs under them, numbers on the heels.
    for y in range(BAND + 14, a.h - 14, 16):
        for x0, x1 in ((6, 16), (a.w - 17, a.w - 7)):
            d.rectangle((x0, y, x1, y + 10), fill=WOOD, outline=INK)
            a.blocked.append((x0, y, x1, y + 10))
    for x in range(26, a.w - 28, 12):
        d.rectangle((x, BAND + 3, x + 9, BAND + 7), fill=WOOD, outline=INK)                   # the bench under the pegs
        for k in (0, 5):
            d.rectangle((x + k, BAND + 9, x + k + 3, BAND + 13), fill=BASALT_DARK, outline=INK)
            d.point((x + k + 1, BAND + 12), fill=WHITE_D)
    a.blocked.append((24, BAND + 3, a.w - 26, BAND + 13))
    d.rectangle((a.w // 2 - 10, (BAND + a.h) // 2 + 4, a.w // 2 + 10, (BAND + a.h) // 2 + 12), fill=STEEL_DARK, outline=INK)  # the polish box
    d.rectangle((a.w // 2 - 7, (BAND + a.h) // 2 + 6, a.w // 2 - 2, (BAND + a.h) // 2 + 10), fill=INK)


def linen_store(a):
    d = a.d
    # Rows of shelves of folded blankets and sheets, each pile the same height, aisles between them.
    for y in (BAND + 22, BAND + 52):
        for x0 in (14, a.w // 2 + 6):
            x1 = x0 + a.w // 2 - 26
            d.rectangle((x0, y, x1, y + 10), fill=WOOD_DARK, outline=INK)
            for x in range(x0 + 2, x1 - 4, 7):
                d.rectangle((x, y + 2, x + 5, y + 8), fill=(150, 150, 162) if (x // 7) % 2 else WHITE)
                d.line((x, y + 5, x + 5, y + 5), fill=INK)
            a.blocked.append((x0, y, x1, y + 10))
    d.rectangle((a.w // 2 - 8, a.h - 26, a.w // 2 + 8, a.h - 18), fill=WOOD, outline=INK)     # a laundry basket
    d.rectangle((a.w // 2 - 6, a.h - 24, a.w // 2 + 6, a.h - 22), fill=WHITE)


def cooler(a):
    d = a.d
    d.rectangle((10, BAND + 4, 20, BAND + 34), fill=WOOD_DARK, outline=INK)                    # a plank to sleep on
    a.blocked.append((10, BAND + 4, 20, BAND + 34))
    d.ellipse((a.w - 24, a.h - 24, a.w - 14, a.h - 14), fill=STEEL_DARK, outline=INK)          # a bucket
    d.ellipse((a.w - 22, a.h - 22, a.w - 16, a.h - 18), fill=(60, 54, 50))


def wall_extras(a, kind):
    """What the back wall carries beyond kw.wall_decor."""
    d = a.d
    if kind == "cell":                                          # twenty-three days scratched in fives
        x = 26
        for group in range(5):
            n = 5 if group < 4 else 3
            for k in range(min(n, 4)):
                d.line((x + k * 2, 6, x + k * 2, 13), fill=WHITE_D)
            if n == 5:
                d.line((x - 1, 12, x + 7, 7), fill=WHITE_D)
            x += 11
    elif kind == "matron":
        x = 12 + 18                                             # the medicine cabinet with the red cross
        d.rectangle((x, 4, x + 16, BAND - 3), fill=WHITE_D, outline=INK)
        d.line((x + 8, 7, x + 8, 15), fill=FLAG)
        d.line((x + 4, 11, x + 12, 11), fill=FLAG)
        x = a.w - 60                                            # the key board, one hook empty
        d.rectangle((x, 5, x + 18, 14), fill=WOOD, outline=INK)
        for k in range(4):
            d.point((x + 3 + k * 4, 8), fill=STEEL)
            if k != 2:
                d.line((x + 3 + k * 4, 9, x + 3 + k * 4, 12), fill=(220, 190, 90))
    elif kind == "dorm":
        x = a.w // 2                                            # the rules painted on the wall
        d.rectangle((x - 20, 4, x + 20, 15), fill=(220, 206, 176), outline=INK)
        for k in range(3):
            d.line((x - 16, 7 + k * 3, x + 14 - k * 6, 7 + k * 3), fill=INK)
    elif kind == "boots":
        for x in range(26, a.w - 28, 12):                       # coats on pegs
            d.point((x + 4, 5), fill=STEEL)
            d.rectangle((x + 1, 6, x + 8, BAND - 3), fill=(70, 70, 86), outline=INK)
            d.line((x + 4, 7, x + 4, BAND - 4), fill=(52, 52, 66))


# ---------- the rooms ----------

def wall_length(a, wall):
    return a.w if wall in ("back", "front") else a.h - BAND


def wall_pos(a, wall, share):
    if wall in ("back", "front"):
        return int(a.w * share)
    return int(BAND + (a.h - BAND) * share)


def room(short, title, kind, flr, size, doors):
    """`doors`: [(wall, along, state, bolt_here, number)]. Returns the area and {number: door spot}."""
    w, h = size
    a = kw.Area(f"ky_dorm_{short}", title, w, h)
    floor(a, flr)
    kw.band(a, kw.WALLS.get(kind, BASALT_DARK))
    skip_back = [at for wall, at, *_ in doors if wall == "back"]
    if short in FLIGHTS:
        # The flights stand at the left of the stairwell; its doors are kept to the right.
        flights = kw.stairs_flights(a, FLIGHTS[short])
        for name, (spot, _stand) in flights.items():
            a.points[name] = spot
    if kind == "dorm":
        skips = [(wall, at) for wall, at, *_ in doors if wall in ("back", "front")]
        if short == "dorm_a":
            dormitory(a, 6, 6, skip=skips)
        elif short == "dorm_b":
            dormitory(a, 6, 6, small=True, skip=skips)
        else:
            dormitory(a, 4, 4, skip=skips, luka=True)
    elif kind == "wash":
        wash_room(a, skip_back)
    elif kind == "matron":
        matron_room(a)
    elif kind == "boots":
        boot_room(a)
    elif kind == "linen":
        linen_store(a)
    elif kind == "cell":
        cooler(a)
    decor = {"cell": "", "stairs": "", "boots": "", "dorm": ""}.get(kind, kind)
    kw.wall_decor(a, decor, skip_back)
    wall_extras(a, kind)
    spots = {}
    for wall, at, state, bolt_here, number in doors:
        kw.draw_door(a, wall, at, "open" if state == "open" else state, bolt_here=bolt_here)
        spots[number] = {"back": (at, 0), "front": (at, h - 3), "left": (2, at), "right": (w - 3, at)}[wall]
    ImageDraw.Draw(a.img).rectangle((0, 0, w - 1, h - 1), outline=INK, width=2)
    return a, spots


# ---------- the hall ----------

def hall(doors):
    """The dormitory hall, drawn like the teachers' hall. `doors`: [(angle, state, number)]."""
    W, H = kt.HALL_W, kt.HALL_H
    img = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(img)
    cx, cy = kt.CENTRE
    rx, ry = kt.HALL_R
    face = kt.FACE
    wall = shade(shade(REDS[3], -40), -6)                       # plaster-red, like the dormitories
    d.ellipse((cx - rx - 3, cy - ry - face - 3, cx + rx + 3, cy + ry + 3), fill=INK)
    d.ellipse((cx - rx, cy - ry - face, cx + rx, cy + ry), fill=wall)
    for am in range(-176, 0, 8):
        p = kt.rim(am)
        d.line((p[0], p[1] - face + 3, p[0], p[1] - 2), fill=shade(wall, -14))
    stone = kf.texture("stone", 41).crop((0, 0, W, H))
    cut = Image.new("L", img.size, 0)
    ImageDraw.Draw(cut).ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=255)
    img.paste(stone, (0, 0), cut)
    # A white line painted on the floor where the children line up for the count.
    for k in (0.84, 0.845):
        d.ellipse((cx - rx * k, cy - ry * k, cx + rx * k, cy + ry * k), outline=(218, 210, 196))
    d.arc((cx - rx, cy - ry, cx + rx, cy + ry), 180, 360, fill=shade(wall, -30))
    teachers_ledges = kt.LEDGES                                 # kt.crater() reads the ledges from its module
    kt.LEDGES = LEDGES
    try:
        kt.crater(img, kt.CENTRE)
    finally:
        kt.LEDGES = teachers_ledges
    spots = {}
    for am, state, number in doors:
        side = kt.side_of(am)
        x, y = kt.rim(am)
        if side == "north":
            d.rectangle((x - 11, y - 22, x + 11, y), fill=shade(wall, 16), outline=INK)
            if state == "open":
                d.rectangle((x - 8, y - 19, x + 8, y), fill=INK)
            else:
                d.rectangle((x - 8, y - 19, x + 8, y), fill=DOOR, outline=INK)
                d.line((x, y - 18, x, y - 1), fill=shade(DOOR, -20))
            if state == "locked":
                d.rectangle((x + 3, y - 11, x + 5, y - 8), fill=GLOW)                 # the keyhole
            if state in ("shut", "bolt"):
                d.rectangle((x - 10, y - 11, x + 10, y - 9), fill=STEEL, outline=INK)
            spots[number] = (x, y - 22)
        elif side == "south":
            d.rectangle((x - 9, y - 4, x + 9, y + 2), fill=INK)
            d.rectangle((x - 9, y - 5, x - 7, y + 2), fill=WOOD_DARK)
            d.rectangle((x + 7, y - 5, x + 9, y + 2), fill=WOOD_DARK)
            if state != "open":
                d.rectangle((x - 7, y - 4, x + 7, y + 1), fill=DOOR, outline=INK)
                if state == "locked":
                    d.point((x + 4, y - 2), fill=GLOW)
            spots[number] = (x, y)
        else:
            d.rectangle((x - 3, y - 9, x + 3, y + 9), fill=INK)
            d.rectangle((x - 3, y - 11, x + 3, y - 9), fill=WOOD_DARK)
            d.rectangle((x - 3, y + 9, x + 3, y + 11), fill=WOOD_DARK)
            spots[number] = (x, y)
    for am in (-150, -118, -64, -24):                           # torches between the doors
        x, y = kt.rim(am)
        kw.torch(d, int(x), int(y) - 14)
    kw.portrait(d, cx + 34, cy - ry - face + 5)
    kw.portrait(d, cx - 34, cy - ry - face + 5)
    for am in (-160, -20, 20, 62, 118, 160):                    # pillars
        x, y = kt.rim(am, 0.92)
        d.rectangle((x - 4, y - 7, x + 4, y + 6), fill=BASALT, outline=INK)
        d.rectangle((x - 4, y - 7, x + 4, y - 5), fill=BASALT_LIGHT)
    for x, y in kt.VENTS:                                       # the vents
        d.ellipse((x - 4, y - 3, x + 4, y + 3), fill=LAVA_DEEP, outline=INK)
        d.line((x - 3, y, x + 3, y), fill=INK)
    return img, spots


# ---------- the sheet ----------

def dotted(d, p, q, col, step=8):
    n = max(1, int(math.dist(p, q) // step))
    for i in range(n):
        t = (i + 0.5) / n
        x, y = p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t
        d.rectangle((x - 1, y - 1, x, y), fill=col)


def off(p, q, by=16):
    """A point `by` pixels from `p` towards `q`: where a door's number goes, so it does not cover the door."""
    dist = math.dist(p, q) or 1
    return (p[0] + (q[0] - p[0]) * by / dist, p[1] + (q[1] - p[1]) * by / dist)


def main():
    W, H = SHEET_W, SHEET_H
    sheet = Image.new("RGBA", (W, H), (22, 18, 24, 255))
    # Number every door: the hall doors 1-8 going round from the north, the doors between rooms after them.
    doors = {short: [] for short, *_ in HALL_ROOMS + SIDE_ROOMS}
    hall_doors, notes = [], []
    number = 0
    for short, title, kind, flr, size, am, state in HALL_ROOMS:
        number += 1
        wall = kt.door_wall(am)
        w, h = size
        if wall in ("left", "right"):
            at = BAND + (h - BAND) // 2
        elif short == "dorm_c":
            at = w - 34                                         # at the right, so the window and Luka's bed are clear
        elif short == "matron":
            at = w // 2 + 4
        else:
            at = w // 2
        # A bolt on one side is drawn on the matron's side of her door.
        doors[short].append((wall, at, state, state == "shut" or (state == "bolt"), number))
        hall_doors.append((am, state, number))
    sizes = {short: size for short, _t, _k, _f, size, *_ in HALL_ROOMS + SIDE_ROOMS}
    links = []
    for (ra, wa, sa), (rb, wb, sb), state, bolt_in in LINKS:
        number += 1
        for r, wall, share in ((ra, wa, sa), (rb, wb, sb)):
            w, h = sizes[r]
            at = int(w * share) if wall in ("back", "front") else int(BAND + (h - BAND) * share)
            doors[r].append((wall, at, state, state == "shut" or bolt_in == r, number))
        links.append((ra, rb, state, number))
    hall_img, hall_spots = hall(hall_doors)
    hx, hy = (W - hall_img.width) // 2, (H - hall_img.height) // 2 + 20
    sheet.paste(hall_img, (hx, hy), hall_img)
    labels = [("THE DORMITORY HALL  (same frame as the teachers' hall)", hx + hall_img.width // 2 - 150, hy + hall_img.height + 4, False)]
    origin, spots = {}, {}
    for short, title, kind, flr, size, *_ in HALL_ROOMS + SIDE_ROOMS:
        a, sp = room(short, title, kind, flr, size, doors[short])
        cx, cy = SHEET_AT[short]
        x, y = cx - a.w // 2, cy - a.h // 2
        sheet.paste(a.img, (x, y), a.img)
        origin[short] = (x, y)
        spots[short] = {n: (x + p[0], y + p[1]) for n, p in sp.items()}
        labels.append((f"{title}   {a.w} x {a.h}", x, y - 9, True))   # from the left edge, clear of the door numbers
    d = ImageDraw.Draw(sheet)
    ends = []                                                   # (number, state, point) for the number badges
    for (short, title, kind, flr, size, am, state), (_am, _s, n) in zip(HALL_ROOMS, hall_doors):
        p = (hx + hall_spots[n][0], hy + hall_spots[n][1])
        q = spots[short][n]
        dotted(d, p, q, STATE_COL[state])
        ends += [(n, state, off(p, q)), (n, state, off(q, p))]
    for ra, rb, state, n in links:
        p, q = spots[ra][n], spots[rb][n]
        dotted(d, p, q, STATE_COL[state], 5)
        ends += [(n, state, off(p, q)), (n, state, off(q, p))]
    # Who is where (shares of a room's floor, or hall pixels).
    marks = [
        ("hall", 220, 174, "O", "opto", "Opto waits on the bridge (later in the story)"),
        ("hall", 60, 130, "H", "hacker", "Hutsul waits on the near gallery"),
        ("hall", 60, 222, "Cs", "hacker", "Csikós waits on the near gallery"),
        ("matron", 0.3, 0.55, "M", "teacher", "the Matron (teacher), with the dormitory keys"),
        ("matron", 0.55, 0.85, "G", "guard", "guard post dorms_matron: 1 guard"),
        ("wash", 0.3, 0.5, "G", "guard", "guard post dorms_wash: swordsman + guard"),
        ("wash", 0.7, 0.5, "G", "guard", None),
        ("boots", 0.35, 0.55, "G", "guard", "guard post dorms_boots: guard + archer"),
        ("boots", 0.65, 0.55, "G", "guard", None),
        ("dorm_a", 0.5, 0.5, "k", "child", "children behind the locked doors (12 in A, younger ones in B, C is the smallest)"),
        ("dorm_b", 0.5, 0.5, "k", "child", None),
        ("dorm_c", 0.5, 0.5, "L", "child", "Luka, in Dormitory C (his bed under the window, marked yellow)"),
    ]
    marker_px = []
    for where, fx, fy, letter, who, _text in marks:
        if where == "hall":
            px, py = hx + fx, hy + fy
        else:
            x, y = origin[where]
            w, h = sizes[where]
            px, py = x + 8 + (w - 16) * fx, y + BAND + 4 + (h - BAND - 12) * fy
        marker_px.append((px, py, letter, WHO[who]))

    k = 2
    big = sheet.convert("RGB").resize((W * k, H * k), Image.NEAREST)
    bd = ImageDraw.Draw(big)
    for px, py, letter, col in marker_px:
        bd.ellipse((px * k - 8, py * k - 8, px * k + 8, py * k + 8), fill=col, outline=(0, 0, 0), width=2)
        tw = bd.textlength(letter)
        bd.text((px * k - tw / 2, py * k - 6), letter, fill=(0, 0, 0))
    for n, state, (px, py) in ends:
        col = STATE_COL[state]
        bd.rectangle((px * k - 9, py * k - 9, px * k + 9, py * k + 9), fill=(22, 18, 24), outline=col, width=2)
        text = str(n)
        tw = bd.textlength(text)
        bd.text((px * k - tw / 2, py * k - 6), text, fill=col)
    for text, x, y, left in labels:
        tw = bd.textlength(text)
        x0 = x * k if left else x * k - tw / 2
        bd.rectangle((x0 - 3, y * k - 8, x0 + tw + 3, y * k + 6), fill=(22, 18, 24))
        bd.text((x0, y * k - 7), text, fill=(255, 240, 210))
    bd.text((20, 10), "THE DORMITORY FLOOR: one elliptical hall round the crater; every room is its own place, entered through its door.", fill=(255, 240, 210))
    bd.text((20, 26), "Dotted lines and numbers: which door leads where. Colour = the door's state. Rooms north of the hall are entered at their bottom edge,", fill=(200, 190, 175))
    bd.text((20, 42), "rooms south of it through their back wall, the stairs from the side. The boot room and the linen store have no hall door.", fill=(200, 190, 175))
    # The key: every door, then the colours and the markers.
    key = []
    for (short, title, *_r, state), (_am, _s, n) in zip(HALL_ROOMS, hall_doors):
        extra = {"dorm_a": " (kdorm_a, Olgra's keys)", "dorm_b": " (kdorm_b, Olgra's keys)", "dorm_c": " (kdorm_c, Olgra's keys)",
                 "matron": ", the bolt is on the matron's side (kbolt_dorms_1)", "cooler": ", never opens (kshut_dorms_1)",
                 "near_stairs": "; up to the teachers' floor, down to the drill yard", "far_stairs": "; up to the teachers' floor"}.get(short, "")
        key.append((n, state, f"hall - {title}: {STATE_TEXT[state]}{extra}"))
    names = {short: title for short, title, *_ in HALL_ROOMS + SIDE_ROOMS}
    for ra, rb, state, n in links:
        extra = {"linen": ", the bolt is on the linen store's side (kbolt_dorms_2)"}
        bolt_in = next(b for (r1, *_), (r2, *_), s, b in LINKS if r1 == ra and r2 == rb)
        text = f"{names[ra]} - {names[rb]}: {STATE_TEXT[state]}"
        if bolt_in:
            text += extra[bolt_in]
        if state == "shut":
            text += " (kshut_dorms_2)"
        key.append((n, state, text))
    kx, ky = 20, H * k - 18 * len(key) - 30
    bd.text((kx, ky - 20), "DOORS", fill=(255, 240, 210))
    for i, (n, state, text) in enumerate(key):
        col = STATE_COL[state]
        y = ky + i * 18
        bd.rectangle((kx, y - 1, kx + 18, y + 13), fill=(22, 18, 24), outline=col, width=2)
        bd.text((kx + 9 - bd.textlength(str(n)) / 2, y), str(n), fill=col)
        bd.text((kx + 26, y), text, fill=(230, 220, 200))
    mx, my = W * k - 560, H * k - 18 * 9 - 30
    bd.text((mx, my - 20), "WHO IS WHERE", fill=(255, 240, 210))
    i = 0
    for _w, _x, _y, letter, who, text in marks:
        if text is None:
            continue
        y = my + i * 18
        bd.ellipse((mx, y - 1, mx + 14, y + 13), fill=WHO[who], outline=(0, 0, 0))
        bd.text((mx + 7 - bd.textlength(letter) / 2, y), letter, fill=(0, 0, 0))
        bd.text((mx + 22, y), text, fill=(230, 220, 200))
        i += 1
    for j, (x0, text) in enumerate([(0, "the vents: the three dark slots on the hall floor, where they are on the teachers' floor")]):
        bd.text((mx + 22, my + i * 18), text, fill=(230, 220, 200))
    out = pathlib.Path(__file__).resolve().parent.parent / "art" / "concepts" / "ky_dorms_rooms_concept.png"
    big.save(out)
    print(out)


if __name__ == "__main__":
    main()
