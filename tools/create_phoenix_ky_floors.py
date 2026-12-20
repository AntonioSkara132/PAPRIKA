#!/usr/bin/python3
"""The three floors of the KinderYouth school round the crater (concept: create_ky_crater_rooms_concept.py,
approved by the user on 2026-11-28, "some rooms could be bolted from both sides / dead ends, so it is like a
labyrinth").

Every floor has the same frame, so a body knocked off one gallery lands on the gallery below at the same place:

- the crater in the middle, SHAFT_R across (about 3.6 rooms), with the lava far below;
- a gallery round its edge, out to GALLERY_R;
- up to twelve rooms round the outside, in the places named in SLOTS, each joined to the gallery by a
  short passage, to its neighbours by passages, or to nothing;
- the near stairs in the west room ("w") and the far stairs in the east room ("e").

The doors on the passages make the floor a labyrinth:

- "bolt": bolted on one side. The door is not drawn into the floor: PhoenixCrater draws it and blocks it
  until somebody draws the bolt from the bolt side; then it stays open (a shortcut). The floor gets two
  markers, kbolt_<floor>_<n> at the door and kbolt_<floor>_<n>_side a little way onto the bolt side;
- "shut": bolted on both sides, drawn into the floor and never opens (marker kshut_<floor>_<n>, to try it);
- "locked": a dormitory door, drawn shut; Olgra's keys open it (PhoenixStorm._open_dorm).

floor(key) returns a Floor with the picture, the walk mask (255 = open floor) and the points, all at 1x.
Deterministic.
"""

import math
import random

from PIL import Image, ImageDraw

import create_phoenix_concept as c
from create_phoenix_concept import (INK, BASALT, BASALT_LIGHT, BASALT_DARK, LAVA, LAVA_HOT, LAVA_DEEP, ASH,
                                    ASH_LIGHT, ASH_DARK, OBSIDIAN, OBS_MID, WHITE, WHITE_D, FLAG, FLAG_D, GLOW,
                                    WOOD, WOOD_LIGHT, WOOD_DARK, STEEL, STEEL_DARK, DOOR, REDS, shade)

FLOOR_W, FLOOR_H = 720, 540
SHAFT_C = (360, 270)
SHAFT_R = (112, 74)
GALLERY_R = (160, 112)
BRIDGE = (SHAFT_C[0] - SHAFT_R[0] - 8, SHAFT_C[1] - 11, SHAFT_C[0] + SHAFT_R[0] + 8, SHAFT_C[1] + 11)
PASS = 12            # a passage's open width
WALL = 4             # a room's wall
ROCK = (58, 48, 56)
ROCK_D = (40, 32, 40)
WALL_COL = shade(REDS[3], -52)
WALL_TOP = shade(REDS[3], -30)

# The places round the ring: (x0, y0, x1, y1). Going round clockwise from the north.
SLOTS = {
    "n": (266, 14, 454, 140),
    "ne": (482, 26, 624, 150),
    "ene": (640, 32, 712, 204),
    "e": (616, 218, 712, 322),
    "ese": (640, 336, 712, 508),
    "se": (482, 390, 624, 514),
    "s": (266, 400, 454, 526),
    "sw": (96, 390, 238, 514),
    "wsw": (8, 336, 80, 508),
    "w": (8, 218, 104, 322),
    "wnw": (8, 32, 80, 204),
    "nw": (96, 26, 238, 150),
}
# PhoenixCrater.SLOTS mirrors these (the fog of war covers each room's box).
# The vents on every gallery (PhoenixCrater.GALLERY_VENTS mirrors these).
GALLERY_VENTS = ((360, 362), (480, 214), (250, 324))


def centre(slot):
    x0, y0, x1, y1 = SLOTS[slot]
    return ((x0 + x1) / 2, (y0 + y1) / 2)


def gallery_value(p):
    return math.hypot((p[0] - SHAFT_C[0]) / GALLERY_R[0], (p[1] - SHAFT_C[1]) / GALLERY_R[1])


def lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def inside_box(p, box, pad=0):
    return box[0] - pad <= p[0] <= box[2] + pad and box[1] - pad <= p[1] <= box[3] + pad


def shape(kind, box):
    """The outline of a room in `box`, as a polygon."""
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    if kind == "round":
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        return [(cx + math.cos(a) * w / 2, cy + math.sin(a) * h / 2) for a in (2 * math.pi * k / 28 for k in range(28))]
    if kind == "oct":
        k = min(w, h) * 0.26
    elif kind == "chamfer":
        k = 3
    else:
        k = 0
    return [(x0 + k, y0), (x1 - k, y0), (x1, y0 + k), (x1, y1 - k), (x1 - k, y1), (x0 + k, y1), (x0, y1 - k), (x0, y0 + k)]


def shrink(poly, box, by):
    x0, y0, x1, y1 = box
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    sx, sy = (x1 - x0 - 2 * by) / (x1 - x0), (y1 - y0 - 2 * by) / (y1 - y0)
    return [(cx + (x - cx) * sx, cy + (y - cy) * sy) for x, y in poly]


def texture(kind, seed):
    img = Image.new("RGBA", (FLOOR_W, FLOOR_H))
    d = ImageDraw.Draw(img)
    r = random.Random(seed)
    w, h = FLOOR_W, FLOOR_H
    if kind == "tile":
        d.rectangle((0, 0, w, h), fill=shade(REDS[3], -60))
        for y in range(0, h, 6):
            for x in range(-(y % 12) // 2, w, 10):
                d.rectangle((x, y, x + 8, y + 4), fill=shade(REDS[3], r.choice((-26, -16, -8))))
    elif kind == "wood":
        for y in range(0, h, 4):
            d.rectangle((0, y, w, y + 3), fill=WOOD_LIGHT if (y // 4) % 2 else (140, 96, 62))
            for _ in range(3):
                x = r.randrange(w)
                d.line((x, y, x, y + 3), fill=WOOD)
    elif kind == "stone":                      # the gallery: worn slabs
        d.rectangle((0, 0, w, h), fill=ASH_DARK)
        for y in range(0, h, 9):
            off = r.randrange(12)
            for x in range(-off, w, 14):
                d.rectangle((x + 1, y + 1, x + 12, y + 7), fill=shade(ASH, r.choice((-22, -14, -6, 0))))
    elif kind == "carpet":
        d.rectangle((0, 0, w, h), fill=FLAG_D)
        for y in range(0, h, 8):
            for x in range((y // 8) % 2 * 4, w, 8):
                d.point((x, y), fill=shade(FLAG, -10))
    elif kind == "plain":                      # the stairwells, the cupboards and the passages: square flagstones
        d.rectangle((0, 0, w, h), fill=(70, 62, 60))
        for y in range(0, h, 8):
            for x in range(0, w, 8):
                d.rectangle((x + 1, y + 1, x + 7, y + 7), fill=r.choice(((120, 108, 100), (110, 98, 92), (128, 116, 106))))
    return img


class Room:
    def __init__(self, slot, name, kind, floor="tile", outline="chamfer", look=None):
        self.slot, self.name, self.kind, self.floor, self.outline, self.look = slot, name, kind, floor, outline, look
        self.box = SLOTS[slot]
        self.poly = shape(outline, self.box)
        self.inner = shrink(self.poly, self.box, WALL)
        x0, y0, x1, y1 = self.box
        self.ibox = (x0 + WALL, y0 + WALL, x1 - WALL, y1 - WALL)


def top_wall(room):
    """The flat part of a room's back wall, (x0, x1), for things that stand along it."""
    x0, y0, x1, y1 = room.ibox
    w, h = room.box[2] - room.box[0], room.box[3] - room.box[1]
    k = {"oct": min(w, h) * 0.26 + 2, "round": w * 0.22}.get(room.outline, 2)
    return int(room.box[0] + k), int(room.box[2] - k)


class Floor:
    def __init__(self, key, title, seed):
        self.key, self.title, self.seed = key, title, seed
        self.img = Image.new("RGBA", (FLOOR_W, FLOOR_H))
        self.d = ImageDraw.Draw(self.img)
        self.mask = Image.new("L", (FLOOR_W, FLOOR_H), 0)
        self.m = ImageDraw.Draw(self.mask)
        self.points = {}
        self.rooms = {}
        self.passages = []        # (a, b, width)
        self.doors = []           # (kind, at, along, bolt_toward)
        self.blocked = []
        self.r = random.Random(seed)


# ---------- the furniture (one design per kind of room, used again wherever it fits) ----------

def bunks(f, room):
    x0, y0, x1, y1 = room.ibox
    for x in range(x0 + 6, x1 - 10, 12):
        for y in (y0 + 8, y1 - 18):
            f.d.rectangle((x, y, x + 7, y + 11), fill=(200, 196, 210), outline=INK)
            f.d.rectangle((x, y, x + 7, y + 3), fill=WHITE)
            f.blocked.append((x, y, x + 7, y + 11))


def desks(f, room):
    x0, y0, x1, y1 = room.ibox
    cx = (x0 + x1) // 2
    f.d.rectangle((cx - 14, y0, cx + 14, y0 + 5), fill=OBSIDIAN, outline=INK)          # the board
    for k in range(3):
        f.d.line((cx - 10 + k * 8, y0 + 2, cx - 6 + k * 8, y0 + 2), fill=WHITE_D)
    f.d.rectangle((x0 + 4, y0 + 2, x0 + 12, y0 + 8), fill=(150, 120, 90), outline=INK)  # Gregorio's portrait
    f.d.ellipse((x0 + 6, y0 + 3, x0 + 10, y0 + 7), fill=(210, 170, 140))
    for row, y in enumerate(range(y0 + 16, y1 - 10, 11)):
        for x in range(x0 + 8, x1 - 12, 14):
            f.d.rectangle((x, y, x + 8, y + 4), fill=WOOD, outline=INK)
            f.d.rectangle((x + 2, y + 6, x + 6, y + 8), fill=WOOD_DARK)
            f.blocked.append((x, y, x + 8, y + 4))


def study(f, room):
    x0, y0, x1, y1 = room.ibox
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    c.tbl(f.d, cx - 10, cy - 4, 20, 9)
    f.d.ellipse((cx - 3, cy - 3, cx + 2, cy + 2), fill=STEEL, outline=INK)              # the samovar
    f.blocked.append((cx - 14, cy - 8, cx + 14, cy + 9))
    shelves(f, (*top_wall(room)[:1], y0, top_wall(room)[1], y0 + 5))


def shelves(f, b, books=True):
    x0, y0, x1, y1 = b
    f.d.rectangle(b, fill=WOOD_DARK, outline=INK)
    if books:
        for x in range(x0 + 1, x1 - 1, 2):
            f.d.line((x, y0 + 1, x, y1 - 1), fill=f.r.choice((FLAG_D, (60, 80, 120), (90, 110, 60), WHITE_D, WOOD)))
    f.blocked.append(b)


def library(f, room):
    x0, y0, x1, y1 = room.ibox
    tx0, tx1 = top_wall(room)
    shelves(f, (tx0, y0, tx1, y0 + 5))
    for y in range(y0 + 14, y1 - 12, 12):
        shelves(f, (x0 + 10, y, (x0 + x1) // 2 - 4, y + 4))
        shelves(f, ((x0 + x1) // 2 + 4, y, x1 - 10, y + 4))
    c.tbl(f.d, (x0 + x1) // 2 - 6, y1 - 10, 12, 6, chairs=False)
    f.blocked.append(((x0 + x1) // 2 - 6, y1 - 10, (x0 + x1) // 2 + 6, y1 - 4))


def map_room(f, room):
    x0, y0, x1, y1 = room.ibox
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    f.d.rectangle((cx - 16, cy - 9, cx + 16, cy + 9), fill=WOOD, outline=INK)
    f.d.rectangle((cx - 14, cy - 7, cx + 14, cy + 7), fill=(222, 208, 170))
    f.d.polygon([(cx - 10, cy - 4), (cx - 2, cy - 6), (cx + 4, cy - 1), (cx - 4, cy + 4)], outline=(120, 90, 60))
    f.d.polygon([(cx + 2, cy + 2), (cx + 11, cy), (cx + 10, cy + 5)], fill=FLAG)       # LENOVIJA, painted red
    for k in range(4):
        f.d.point((cx - 8 + k * 5, cy + 5), fill=(60, 80, 160))
    f.blocked.append((cx - 16, cy - 9, cx + 16, cy + 9))
    tx0, tx1 = top_wall(room)
    f.d.rectangle((tx0, y0, tx1, y0 + 4), fill=(222, 208, 170), outline=INK)           # a map along the wall


def store(f, room):
    x0, y0, x1, y1 = room.ibox
    for k, (fx, fy) in enumerate(((0.25, 0.3), (0.7, 0.28), (0.3, 0.72), (0.72, 0.7))):
        x, y = int(x0 + (x1 - x0) * fx), int(y0 + (y1 - y0) * fy)
        if k % 2:
            f.d.ellipse((x - 4, y - 3, x + 4, y + 4), fill=(170, 150, 110), outline=INK)  # a sack
        else:
            f.d.rectangle((x - 5, y - 4, x + 5, y + 4), fill=WOOD, outline=INK)
            f.d.line((x - 5, y, x + 5, y), fill=WOOD_DARK)
        f.blocked.append((x - 5, y - 4, x + 5, y + 4))


def washroom(f, room):
    x0, y0, x1, y1 = room.ibox
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2 + 4
    f.d.rectangle((cx - 30, cy - 3, cx + 30, cy + 3), fill=STEEL_DARK, outline=INK)
    f.d.rectangle((cx - 28, cy - 1, cx + 28, cy + 1), fill=(90, 120, 150))
    f.blocked.append((cx - 30, cy - 3, cx + 30, cy + 3))
    tx0, tx1 = top_wall(room)
    for x in range(tx0, tx1 - 3, 6):                         # the towels, folded the same way
        f.d.rectangle((x, y0 + 1, x + 3, y0 + 5), fill=WHITE)


def matron(f, room):
    x0, y0, x1, y1 = room.ibox
    tx0, tx1 = top_wall(room)
    f.d.rectangle((tx1 - 14, y0 + 4, tx1 - 2, y0 + 22), fill=(200, 196, 210), outline=INK)   # her bed
    f.d.rectangle((tx1 - 14, y0 + 4, tx1 - 2, y0 + 8), fill=WHITE)
    f.blocked.append((tx1 - 14, y0 + 4, tx1 - 2, y0 + 22))
    f.d.rectangle((tx0 + 2, y0 + 2, tx0 + 16, y0 + 8), fill=WHITE_D, outline=INK)         # the medicine cabinet
    f.d.line((tx0 + 7, y0 + 3, tx0 + 7, y0 + 7), fill=FLAG)
    f.d.line((tx0 + 5, y0 + 5, tx0 + 9, y0 + 5), fill=FLAG)
    f.blocked.append((tx0 + 2, y0 + 2, tx0 + 16, y0 + 8))
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    c.tbl(f.d, cx - 6, cy + 10, 12, 7, chairs=False)
    f.blocked.append((cx - 6, cy + 10, cx + 6, cy + 17))


def linen(f, room):
    x0, y0, x1, y1 = room.ibox
    for y in range(y0 + 6, y1 - 8, 16):
        f.d.rectangle((x0 + 2, y, x0 + 9, y + 10), fill=WOOD_DARK, outline=INK)
        for k in range(3):
            f.d.rectangle((x0 + 3, y + 1 + k * 3, x0 + 8, y + 2 + k * 3), fill=WHITE)
        f.blocked.append((x0 + 2, y, x0 + 9, y + 10))


def cell(f, room):
    x0, y0, x1, y1 = room.ibox
    f.d.rectangle((x0 + 3, y0 + 3, x0 + 9, y0 + 15), fill=WOOD_DARK, outline=INK)       # a plank for a bed
    f.blocked.append((x0 + 3, y0 + 3, x0 + 9, y0 + 15))
    f.d.ellipse((x1 - 9, y1 - 9, x1 - 3, y1 - 3), fill=STEEL_DARK, outline=INK)         # a bucket
    for k in range(5):                                                                  # days scratched in the wall
        f.d.line((x0 + 14 + k * 2, y0 + 1, x0 + 14 + k * 2, y0 + 4), fill=WHITE_D)
    f.d.line((x0 + 13, y0 + 4, x0 + 23, y0 + 1), fill=WHITE_D)


def boots(f, room):
    x0, y0, x1, y1 = room.ibox
    for y in range(y0 + 6, y1 - 6, 10):
        f.d.rectangle((x0 + 2, y, x0 + 8, y + 3), fill=WOOD, outline=INK)
        f.blocked.append((x0 + 2, y, x0 + 8, y + 3))
        for k in range(2):
            f.d.rectangle((x1 - 8, y + k * 3, x1 - 4, y + k * 3 + 2), fill=BASALT_DARK)


def great_hall(f, room):
    x0, y0, x1, y1 = room.ibox
    cx = (x0 + x1) // 2
    f.d.rectangle((cx - 9, y0, cx + 9, y0 + 9), fill=(150, 120, 90), outline=INK)       # Gregorio, larger than life
    f.d.ellipse((cx - 4, y0 + 1, cx + 4, y0 + 7), fill=(210, 170, 140))
    f.d.rectangle((cx - 6, y0 + 6, cx + 6, y0 + 9), fill=FLAG_D)
    for x in (cx - 24, cx + 20):
        f.d.rectangle((x, y0, x + 4, y0 + 12), fill=FLAG, outline=INK)
        f.d.ellipse((x, y0 + 3, x + 4, y0 + 7), fill=GLOW)
    f.blocked.append((cx - 26, y0, cx + 26, y0 + 12))
    for x in (x0 + 10, x1 - 30):
        f.d.rectangle((x, y0 + 18, x + 20, y0 + 24), fill=WOOD, outline=INK)
        f.blocked.append((x, y0 + 18, x + 20, y0 + 24))


def dining(f, room):
    x0, y0, x1, y1 = room.ibox
    for y in (y0 + 10, y1 - 16):
        f.d.rectangle((x0 + 10, y, x1 - 10, y + 6), fill=WOOD, outline=INK)
        for x in range(x0 + 12, x1 - 12, 6):
            f.d.ellipse((x, y + 2, x + 2, y + 4), fill=WHITE_D)
        f.blocked.append((x0 + 10, y, x1 - 10, y + 6))


def kitchen(f, room):
    x0, y0, x1, y1 = room.ibox
    cx = (x0 + x1) // 2
    f.d.rectangle((cx - 16, y0, cx + 16, y0 + 8), fill=BASALT_DARK, outline=INK)        # the range, still warm
    f.d.rectangle((cx - 12, y0 + 3, cx - 4, y0 + 7), fill=LAVA_DEEP)
    f.d.ellipse((cx + 2, y0 + 1, cx + 10, y0 + 7), fill=STEEL_DARK, outline=INK)
    f.blocked.append((cx - 16, y0, cx + 16, y0 + 8))
    c.tbl(f.d, cx - 12, y1 - 18, 24, 8, chairs=False)
    f.blocked.append((cx - 12, y1 - 18, cx + 12, y1 - 10))


def chapel(f, room):
    x0, y0, x1, y1 = room.ibox
    cx = (x0 + x1) // 2
    f.d.rectangle((cx - 8, y0, cx + 8, y0 + 7), fill=OBSIDIAN, outline=INK)             # the phoenix's bowl
    f.d.ellipse((cx - 5, y0 + 1, cx + 5, y0 + 6), fill=LAVA)
    f.d.ellipse((cx - 2, y0 + 2, cx + 2, y0 + 5), fill=LAVA_HOT)
    f.blocked.append((cx - 8, y0, cx + 8, y0 + 7))
    for y in range(y0 + 16, y1 - 8, 9):
        for x in (x0 + 8, cx + 6):
            f.d.rectangle((x, y, x + (cx - 6 - x0 - 8), y + 3), fill=WOOD_DARK, outline=INK)
            f.blocked.append((x, y, x + (cx - 6 - x0 - 8), y + 3))


def headmaster(f, room):
    x0, y0, x1, y1 = room.ibox
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    f.d.rectangle((cx - 16, cy - 8, cx + 16, cy + 12), fill=FLAG_D, outline=INK)        # the rug
    f.d.rectangle((cx - 12, cy - 6, cx + 12, cy), fill=WOOD, outline=INK)               # the desk
    f.d.rectangle((cx - 3, cy - 5, cx + 3, cy - 2), fill=WHITE_D)
    f.blocked.append((cx - 12, cy - 6, cx + 12, cy))
    tx0 = top_wall(room)[0]
    shelves(f, (tx0, y0, tx0 + 28, y0 + 5))


def trophies(f, room):
    x0, y0, x1, y1 = room.ibox
    for y in range(y0 + 6, y1 - 8, 18):
        f.d.rectangle((x0 + 2, y, x0 + 10, y + 12), fill=(150, 170, 190), outline=INK)  # a glass case
        f.d.ellipse((x0 + 4, y + 3, x0 + 8, y + 7), fill=GLOW)
        f.blocked.append((x0 + 2, y, x0 + 10, y + 12))
    for y in range(y0 + 10, y1 - 6, 14):                                                # shields on the wall
        f.d.ellipse((x1 - 6, y, x1 - 1, y + 6), fill=FLAG, outline=INK)


def corridor(f, room):
    x0, y0, x1, y1 = room.ibox
    f.d.rectangle((x0 + 6, y1 - 8, x0 + 26, y1 - 4), fill=WOOD, outline=INK)            # a bench for the guard
    f.blocked.append((x0 + 6, y1 - 8, x0 + 26, y1 - 4))
    for x in range(x0 + 34, x1 - 6, 10):                                                # the seniors' doors
        f.d.rectangle((x, y0, x + 6, y0 + 5), fill=DOOR, outline=INK)


def records(f, room):
    x0, y0, x1, y1 = room.ibox
    for y in range(y0 + 4, y1 - 6, 12):
        f.d.rectangle((x0 + 2, y, x0 + 10, y + 8), fill=STEEL_DARK, outline=INK)
        for k in range(3):
            f.d.line((x0 + 3, y + 2 + k * 2, x0 + 9, y + 2 + k * 2), fill=STEEL)
        f.blocked.append((x0 + 2, y, x0 + 10, y + 8))


FURNISH = {
    "dorm": bunks, "class": desks, "study": study, "library": library, "maps": map_room, "store": store,
    "wash": washroom, "matron": matron, "linen": linen, "cell": cell, "boots": boots, "hall": great_hall,
    "dining": dining, "kitchen": kitchen, "chapel": chapel, "headmaster": headmaster, "trophies": trophies,
    "corridor": corridor, "records": records, "stairs": lambda f, room: None,
}


# ---------- the floor ----------

def gallery_end(a):
    """The point where a passage from `a` towards the shaft is well onto the gallery."""
    t = 0.0
    while gallery_value(lerp(a, SHAFT_C, t)) > 0.86 and t < 1:
        t += 0.005
    return lerp(a, SHAFT_C, t)


def exits(a, b, box_a, box_b):
    """Where the line a-b leaves box_a and enters box_b, as fractions of its length."""
    ta = 0.0
    while ta < 1 and inside_box(lerp(a, b, ta), box_a):
        ta += 0.005
    tb = 1.0
    while tb > 0 and inside_box(lerp(a, b, tb), box_b):
        tb -= 0.005
    return ta, tb


def stair_flight(d, box, up):
    x0, y0, x1, y1 = box
    d.rectangle(box, fill=INK if not up else REDS[2])
    for i, x in enumerate(range(x0 + 1, x1, 3)):
        col = shade(WHITE_D, -i * 14) if not up else shade(REDS[3], i * 6)
        d.rectangle((x, y0 + 1, x + 1, y1 - 1), fill=col)
    d.rectangle(box, outline=INK)


def door_poly(at, along, length, thick):
    ux, uy = along
    px, py = -uy, ux
    x, y = at
    hl, ht = length / 2, thick / 2
    return [(x + px * hl + ux * ht, y + py * hl + uy * ht), (x - px * hl + ux * ht, y - py * hl + uy * ht),
            (x - px * hl - ux * ht, y - py * hl - uy * ht), (x + px * hl - ux * ht, y + py * hl - uy * ht)]


def build(spec):
    f = Floor(spec["key"], spec["title"], spec["seed"])
    d, m = f.d, f.m
    prefix = spec["prefix"]
    # The rock the school is cut into.
    d.rectangle((0, 0, FLOOR_W, FLOOR_H), fill=ROCK_D)
    for _ in range(FLOOR_W * FLOOR_H // 20):
        x, y = f.r.randrange(FLOOR_W), f.r.randrange(FLOOR_H)
        d.point((x, y), fill=f.r.choice((ROCK, BASALT, BASALT_DARK)))
    for room in spec["rooms"]:
        f.rooms[room.slot] = room
    # The passages: to the gallery, and from room to room.
    lines = []
    for room in spec["rooms"]:
        if room.gallery:
            a = centre(room.slot)
            g = gallery_end(a)
            lines.append((a, g, room.gallery, room.slot, None))
    for sa, sb, kind in spec["links"]:
        a, b = centre(sa), centre(sb)
        lines.append((a, b, kind, sa, sb))
    for a, b, *_ in lines:
        d.line((a, b), fill=WALL_COL, width=PASS + 6)
    # The gallery's wall and the rooms' walls.
    gx, gy = GALLERY_R
    cx, cy = SHAFT_C
    d.ellipse((cx - gx - 3, cy - gy - 3, cx + gx + 3, cy + gy + 3), fill=WALL_COL)
    for room in spec["rooms"]:
        d.polygon(room.poly, fill=WALL_COL, outline=INK)
    pave = texture("plain", f.seed + 1)
    stone = texture("stone", f.seed + 2)
    textures = {k: texture(k, f.seed + 3 + i) for i, k in enumerate(("tile", "wood", "carpet", "plain"))}
    cut = Image.new("L", (FLOOR_W, FLOOR_H), 0)
    cd = ImageDraw.Draw(cut)
    for a, b, *_ in lines:
        cd.line((a, b), fill=255, width=PASS)
    f.img.paste(pave, (0, 0), cut)
    cut = Image.new("L", (FLOOR_W, FLOOR_H), 0)
    ImageDraw.Draw(cut).ellipse((cx - gx, cy - gy, cx + gx, cy + gy), fill=255)
    f.img.paste(stone, (0, 0), cut)
    for room in spec["rooms"]:
        cut = Image.new("L", (FLOOR_W, FLOOR_H), 0)
        ImageDraw.Draw(cut).polygon(room.inner, fill=255)
        f.img.paste(textures[room.floor], (0, 0), cut)
    # The walk mask: rooms, passages, the gallery.
    for room in spec["rooms"]:
        m.polygon(room.inner, fill=255)
    for a, b, *_ in lines:
        m.line((a, b), fill=255, width=PASS)
    m.ellipse((cx - gx, cy - gy, cx + gx, cy + gy), fill=255)
    # The edge of the gallery: a worn line of darker stone, the drop beyond it.
    shaft(d)
    rx, ry = SHAFT_R
    m.ellipse((cx - rx - 3, cy - ry - 3, cx + rx + 3, cy + ry + 3), fill=0)
    if spec["bridge"]:
        bridge(d)
        m.rectangle(BRIDGE, fill=255)
        f.points[prefix + "_bridge"] = SHAFT_C
        f.points[prefix + "_bridge_w"] = (BRIDGE[0] + 18, SHAFT_C[1])
        f.points[prefix + "_bridge_e"] = (BRIDGE[2] - 18, SHAFT_C[1])
    for x, y in GALLERY_VENTS:
        d.ellipse((x - 4, y - 3, x + 4, y + 3), fill=LAVA_DEEP, outline=INK)
        d.line((x - 3, y, x + 3, y), fill=INK)
    # Furniture and stairs. Each room's furniture is drawn on its own layer and cut to the room's floor,
    # so nothing stands out past a cut corner.
    for room in spec["rooms"]:
        layer = Image.new("RGBA", (FLOOR_W, FLOOR_H))
        f.d = ImageDraw.Draw(layer)
        x0, y0, x1, y1 = room.ibox
        f.d.rectangle((x0, y0, x1, y0 + 2), fill=WALL_TOP)      # the back wall's top, a strip seen from above
        FURNISH[room.kind](f, room)
        cut = Image.new("L", (FLOOR_W, FLOOR_H), 0)
        ImageDraw.Draw(cut).polygon(room.inner, fill=255)
        f.img.paste(layer, (0, 0), Image.composite(layer.getchannel("A"), Image.new("L", layer.size, 0), cut))
    f.d = d
    for name, box, up, spot, at in spec.get("stairs", ()):
        stair_flight(d, box, up)
        f.blocked.append(box)
        f.points[name + "_at"] = at
        f.points[name] = spot
    # The doors.
    n_bolt = n_shut = 0
    for a, b, kind, sa, sb in lines:
        if kind in ("open", True):
            continue
        if sb is None:                                          # to the gallery
            tg = 0.0
            while gallery_value(lerp(a, b, tg)) > 1.0 and tg < 1:
                tg += 0.005
            # the door stands just outside the room
            ta2 = 0.0
            while ta2 < 1 and inside_box(lerp(a, b, ta2), SLOTS[sa]):
                ta2 += 0.005
            # a dormitory door sits just outside its room, the others half way to the gallery
            t = ta2 + 4 / math.dist(a, b) if kind == "locked" else (ta2 + tg) / 2
        else:
            ta, tb = exits(a, b, SLOTS[sa], SLOTS[sb])
            t = (ta + tb) / 2
        at = lerp(a, b, t)
        length = math.dist(a, b)
        along = ((b[0] - a[0]) / length, (b[1] - a[1]) / length)
        kind_name, bolt_side = (kind.split(":") + [None])[:2]
        poly = door_poly(at, along, PASS + 6, 5)
        if kind_name == "bolt":
            # The bolt is on the side of the room named after the colon.
            n_bolt += 1
            toward = centre(bolt_side)
            sgn = 1 if (toward[0] - at[0]) * along[0] + (toward[1] - at[1]) * along[1] > 0 else -1
            name = f"kbolt_{spec['key']}_{n_bolt}"
            f.points[name] = (round(at[0]), round(at[1]))
            f.points[name + "_side"] = (round(at[0] + along[0] * sgn * 10), round(at[1] + along[1] * sgn * 10))
            for side in (-1, 1):                                # the frame only; PhoenixCrater draws the door
                px, py = -along[1] * side * (PASS / 2 + 1), along[0] * side * (PASS / 2 + 1)
                d.rectangle((at[0] + px - 1.5, at[1] + py - 1.5, at[0] + px + 1.5, at[1] + py + 1.5), fill=WOOD_DARK, outline=INK)
            continue
        d.polygon(poly, fill=WOOD_DARK, outline=INK)
        d.polygon(door_poly(at, along, PASS + 2, 2), fill=WOOD)
        m.polygon(door_poly(at, along, PASS + 8, 7), fill=0)
        if kind_name == "shut":
            n_shut += 1
            for k in (-1, 1):                                   # a bolt on each face
                ox, oy = along[0] * k * 2.5, along[1] * k * 2.5
                d.line((at[0] + ox - along[1] * 3, at[1] + oy + along[0] * 3, at[0] + ox + along[1] * 3, at[1] + oy - along[0] * 3), fill=STEEL, width=1)
            # The spot to try it: on the gallery side, or on both sides between two rooms.
            name = f"kshut_{spec['key']}_{n_shut}"
            f.points[name] = (round(at[0] + along[0] * 9), round(at[1] + along[1] * 9))
            if sb is not None:
                f.points[name + "_b"] = (round(at[0] - along[0] * 9), round(at[1] - along[1] * 9))
        elif kind_name == "locked":
            d.ellipse((at[0] - 1, at[1] - 1, at[0] + 1, at[1] + 1), fill=GLOW)          # the keyhole
            f.points[spec["doors"][sa]] = (round(at[0] + along[0] * 8), round(at[1] + along[1] * 8))
            f.door_at = getattr(f, "door_at", {})
            f.door_at[spec["doors"][sa]] = (at, along)
            # the letter over the door
            label = spec.get("labels", {}).get(sa)
            if label:
                lx, ly = at[0] - along[1] * 12, at[1] + along[0] * 12
                d.text((lx - 2, ly - 5), label, fill=WHITE_D)
    for b in f.blocked:
        m.rectangle(b, fill=0)
    for name, (slot, fx, fy) in spec.get("looks", {}).items():
        x0, y0, x1, y1 = f.rooms[slot].ibox
        f.points[name] = (round(x0 + (x1 - x0) * fx), round(y0 + (y1 - y0) * fy))
    for x in (cx - gx + 10, cx + gx - 10):                      # torches on the gallery wall
        torch(d, x, cy - 30)
    # The first point is where the build's flood starts.
    first = spec["first"]
    f.points = {first: f.points.pop(first), **f.points}
    return f


def torch(d, x, y):
    d.rectangle((x, y, x + 1, y + 4), fill=WOOD_DARK)
    d.rectangle((x - 1, y - 3, x + 2, y), fill=LAVA_HOT)


def shaft(d):
    """The crater seen from above: the lip, the black walls going down, the floors below as rings, the lava."""
    cx, cy = SHAFT_C
    rx, ry = SHAFT_R
    d.ellipse((cx - rx - 3, cy - ry - 3, cx + rx + 3, cy + ry + 3), fill=ASH_LIGHT, outline=INK)
    d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=BASALT_DARK, outline=INK)
    for k, col in enumerate(((44, 30, 36), (60, 34, 34), (90, 40, 30), LAVA_DEEP, LAVA, LAVA_HOT)):
        f = 0.88 - k * 0.13
        d.ellipse((cx - rx * f, cy - ry * f + 4, cx + rx * f, cy + ry * f + 4), fill=col)
    for f in (0.8, 0.66):                                       # the galleries of the floors below
        d.ellipse((cx - rx * f, cy - ry * f + 2, cx + rx * f, cy + ry * f + 2), outline=(110, 66, 60))
    r = random.Random(5)
    for _ in range(60):
        a = r.uniform(0, 2 * math.pi)
        k = r.uniform(0.82, 0.98)
        x, y = cx + math.cos(a) * rx * k, cy + math.sin(a) * ry * k
        d.point((x, y), fill=(70, 52, 56))


def bridge(d):
    x0, y0, x1, y1 = BRIDGE
    d.rectangle(BRIDGE, fill=WOOD, outline=INK)
    for x in range(x0 + 3, x1, 5):
        d.line((x, y0 + 1, x, y1 - 1), fill=WOOD_DARK)
    for y in (y0, y1):                                          # rope rails on posts, with a gap in the middle
        for x in range(x0 + 2, x1, 12):
            if abs(x - SHAFT_C[0]) > 10:
                d.rectangle((x, y - 1, x + 1, y + 1), fill=WOOD_DARK)
        d.line((x0, y, SHAFT_C[0] - 10, y), fill=(170, 150, 110))
        d.line((SHAFT_C[0] + 10, y, x1, y), fill=(170, 150, 110))


def stair_boxes(side):
    """The up and down flights in the west ("w") or east ("e") stairwell, with the spot and the place to stand."""
    if side == "w":
        up, down = (14, 228, 40, 258), (14, 282, 40, 312)
        return (up, (36, 243), (58, 243)), (down, (36, 297), (58, 297))
    up, down = (680, 228, 706, 258), (680, 282, 706, 312)
    return (up, (684, 243), (662, 243)), (down, (684, 297), (662, 297))


def stairs(prefix, which):
    out = []
    for key in which:
        direction, side = key.split("_")
        (up, up_spot, up_at), (down, down_spot, down_at) = stair_boxes(side)
        if direction == "up":
            out.append((f"{prefix}_{key}", up, True, up_spot, up_at))
        else:
            out.append((f"{prefix}_{key}" if prefix != "kdorm" or side != "w" else "kdorm_yard", down, False, down_spot, down_at))
    return out


def room(slot, name, kind, floor="tile", outline="chamfer", gallery="open"):
    r = Room(slot, name, kind, floor, outline)
    r.gallery = gallery
    return r


# ---------- the three floors ----------
# A link is (room, room, kind): "open", "bolt:<the room the bolt is in>", or "shut".

def spec_dorms():
    return dict(
        key="dorms", prefix="kdorm", title="THE DORMITORY FLOOR", seed=41, bridge=True, first="kdorm_yard_at",
        rooms=[
            room("n", "Dormitory A", "dorm", "wood", gallery="locked"),
            room("ne", "Dormitory B", "dorm", "wood", "oct", gallery="locked"),
            room("ene", "Boot room", "boots", "plain", gallery=None),
            room("e", "Far stairs", "stairs", "plain"),
            room("se", "Dormitory C", "dorm", "wood", "oct", gallery="locked"),
            room("s", "Washroom", "wash", "tile", "round"),
            room("sw", "Matron", "matron", "wood", "oct", gallery="bolt:sw"),
            room("w", "Near stairs", "stairs", "plain"),
            room("wnw", "Linen store", "linen", "plain", gallery=None),
            room("nw", "The cooler", "cell", "plain", gallery="shut"),
        ],
        links=[("ene", "e", "open"), ("s", "sw", "open"), ("sw", "w", "shut"), ("w", "wnw", "open"),
               ("wnw", "nw", "bolt:wnw")],
        doors={"n": "kdorm_a", "ne": "kdorm_b", "se": "kdorm_c"},
        labels={"n": "A", "ne": "B", "se": "C"},
        stairs=stairs("kdorm", ("down_w", "up_w", "up_e")),
        looks={"kdorm_wash": ("s", .5, .75), "kdorm_matron": ("sw", .6, .5), "kdorm_linen": ("wnw", .6, .5),
               "kdorm_cell": ("nw", .5, .5), "kdorm_boots": ("ene", .5, .5)},
    )


def spec_classes():
    return dict(
        key="classes", prefix="kcl", title="THE TEACHERS' FLOOR", seed=43, bridge=True, first="kcl_down_w_at",
        rooms=[
            room("n", "Classroom 1", "class", "tile"),
            room("ne", "Teachers' study", "study", "wood", "oct"),
            room("ene", "Records", "records", "plain", gallery=None),
            room("e", "Far stairs", "stairs", "plain"),
            room("se", "Map room", "maps", "wood", "oct", gallery="bolt:se"),
            room("s", "Classroom 2", "class", "tile"),
            room("sw", "Library", "library", "wood", "oct", gallery=None),
            room("w", "Near stairs", "stairs", "plain"),
            room("wnw", "Store", "store", "plain", gallery=None),
            room("nw", "Instructors' room", "study", "wood", "oct", gallery="shut"),
        ],
        links=[("n", "ne", "shut"), ("ne", "ene", "open"), ("ene", "e", "shut"), ("e", "se", "open"),
               ("se", "s", "open"), ("s", "sw", "open"), ("sw", "w", "bolt:sw"), ("w", "wnw", "bolt:wnw"),
               ("wnw", "nw", "open"), ("nw", "n", "open")],
        stairs=stairs("kcl", ("down_w", "up_w", "down_e", "up_e")),
        looks={"kcl_classroom": ("n", .5, .12), "kcl_classroom_2": ("s", .5, .12), "kcl_teachers": ("ne", .5, .75),
               "kcl_teachers_2": ("nw", .5, .75), "kcl_maps": ("se", .5, .8), "kcl_library": ("sw", .5, .92),
               "kcl_store": ("wnw", .5, .5), "kcl_records": ("ene", .6, .5)},
    )


def spec_hall():
    return dict(
        key="hall", prefix="kyh", title="THE GREAT HALL FLOOR", seed=47, bridge=False, first="kyh_down_w_at",
        rooms=[
            room("n", "Great hall", "hall", "carpet"),
            room("ne", "Seniors' corridor", "corridor", "tile"),
            room("e", "Far stairs", "stairs", "plain"),
            room("se", "Dining hall", "dining", "wood", "oct"),
            room("s", "Kitchen", "kitchen", "tile", gallery="shut"),
            room("sw", "Phoenix chapel", "chapel", "tile", "oct"),
            room("w", "Near stairs", "stairs", "plain"),
            room("wnw", "Trophy room", "trophies", "carpet", gallery=None),
            room("nw", "Headmaster", "headmaster", "wood", "oct", gallery="bolt:nw"),
        ],
        links=[("se", "e", "bolt:se"), ("se", "s", "open"), ("s", "sw", "bolt:s"), ("sw", "w", "open"),
               ("w", "wnw", "shut"), ("wnw", "nw", "open"), ("nw", "n", "open")],
        stairs=stairs("kyh", ("down_w", "down_e")),
        looks={"kyh_portrait": ("n", .5, .4), "kyh_dining": ("se", .5, .5), "kyh_kitchen": ("s", .5, .45),
               "kyh_chapel": ("sw", .5, .3), "kyh_headmaster": ("nw", .5, .8), "kyh_trophies": ("wnw", .55, .5)},
        opto=True,
    )


SPECS = {"ky_dorms": spec_dorms, "ky_classes": spec_classes, "ky_hall": spec_hall}
_CACHE = {}


def floor(area):
    if area not in _CACHE:
        spec = SPECS[area]()
        f = build(spec)
        if spec.get("opto"):
            # Opto's door, at the end of the seniors' corridor.
            x0, y0, x1, y1 = SLOTS["ne"]
            dx = x1 - 14
            f.d.rectangle((dx - 6, y0 + WALL - 1, dx + 6, y0 + WALL + 6), fill=DOOR, outline=INK)
            f.d.rectangle((dx - 1, y0 + WALL + 1, dx + 1, y0 + WALL + 3), fill=GLOW)
            f.m.rectangle((dx - 6, y0, dx + 6, y0 + WALL + 6), fill=0)
            f.points["kyh_opto"] = (dx, y0 + WALL + 8)
            f.points["kyh_opto_at"] = (dx, y0 + WALL + 16)
        _CACHE[area] = f
    return _CACHE[area]


def ky_dorms():
    f = floor("ky_dorms")
    return f.img, [], f.title


def ky_classes():
    f = floor("ky_classes")
    return f.img, [], f.title


def ky_hall():
    f = floor("ky_hall")
    return f.img, [], f.title


if __name__ == "__main__":
    import sys
    out = sys.argv[1] if len(sys.argv) > 1 else "/tmp/check"
    for area in SPECS:
        f = floor(area)
        big = f.img.resize((FLOOR_W * 2, FLOOR_H * 2), Image.NEAREST)
        big.save(f"{out}/{area}.png")
        view = f.img.convert("RGB").copy()
        red = Image.new("RGB", view.size, (255, 0, 0))
        view = Image.composite(view, Image.blend(view, red, 0.45), f.mask)
        vd = ImageDraw.Draw(view)
        for name, (x, y) in f.points.items():
            vd.ellipse((x - 1, y - 1, x + 1, y + 1), fill=(0, 255, 0))
            vd.text((x + 2, y - 4), name.replace("kdorm_", "").replace("kcl_", "").replace("kyh_", ""), fill=(255, 255, 255))
        view.resize((FLOOR_W * 3, FLOOR_H * 3), Image.NEAREST).save(f"{out}/{area}_mask.png")
    print("ok")
