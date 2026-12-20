#!/usr/bin/python3
"""The KinderYouth school's floors as separate rooms, in the style of the first school rooms
(create_phoenix_ky_rooms.py in eee3e41): each room is its own area with a wall along the top,
a floor, and doorways in its walls; going through a door moves you to the room behind it.

The user (2026-11-28): "your structure of rooms is better but his cavern based rooms where you
are teleported to that place on map is better, you need to combine it". So the rooms, their
places round the crater and the doors between them (open, bolted on one side, bolted on both
sides, the locked dormitories) come from create_phoenix_ky_floors.py's specs; the look comes
from the first rooms.

Each floor is a gallery (the crater in a hall, with the doors to the rooms in its walls) and
the rooms round it. wing(floor_key) returns the areas: {area: Area} with the picture, the walk
mask and the points, all at 1x.

Run it with an output folder to write a preview of every floor (the gallery in the middle, the
rooms round it where they stand, and a line for every door).
"""

import math
import random

from PIL import Image, ImageDraw

import create_phoenix_concept as c
from create_phoenix_concept import (INK, BASALT, BASALT_LIGHT, BASALT_DARK, LAVA, LAVA_HOT, LAVA_DEEP, ASH,
                                    ASH_LIGHT, ASH_DARK, OBSIDIAN, OBS_MID, WHITE, WHITE_D, FLAG, FLAG_D, GLOW,
                                    WOOD, WOOD_LIGHT, WOOD_DARK, STEEL, STEEL_DARK, DOOR, REDS, shade)
import create_phoenix_ky_floors as kf

BAND = 22                 # the back wall seen from the front
GALLERY_W, GALLERY_H = 380, 250
CRATER_C = (190, 142)
CRATER_R = (112, 74)
DOOR_W = 16

# The size of a room by its place round the crater.
SIZES = {"n": (180, 104), "s": (180, 104), "ne": (140, 96), "nw": (140, 96), "se": (140, 96), "sw": (140, 96),
         "ene": (96, 110), "wnw": (96, 110), "ese": (96, 110), "wsw": (96, 110), "e": (96, 80), "w": (96, 80)}

WALLS = {  # the colour of the back wall by the room's kind
    "dorm": shade(REDS[3], -40), "class": shade(REDS[3], -30), "study": shade(REDS[3], -46), "library": WOOD_DARK,
    "maps": shade(REDS[3], -46), "store": BASALT_DARK, "wash": (70, 90, 104), "matron": shade(REDS[3], -40),
    "linen": BASALT_DARK, "cell": BASALT_DARK, "boots": BASALT_DARK, "hall": FLAG_D, "dining": shade(REDS[3], -40),
    "kitchen": BASALT_DARK, "chapel": OBSIDIAN, "headmaster": FLAG_D, "trophies": FLAG_D, "corridor": shade(REDS[3], -40),
    "records": BASALT_DARK, "stairs": BASALT_DARK,
}
FLOORS = {"tile": "red", "wood": "wood", "carpet": "obsidian", "plain": "plain"}


class Area:
    def __init__(self, key, title, w, h):
        self.key, self.title = key, title
        self.img, self.d = c.canvas(w, h)
        self.mask = Image.new("L", (w, h), 0)
        self.m = ImageDraw.Draw(self.mask)
        self.points = {}
        self.blocked = []
        self.r = random.Random(sum(map(ord, key)))
        self.w, self.h = w, h
        self.doors = []       # (wall, at, target, kind, name)


class Shim:
    """What kf's furniture needs of a room."""
    def __init__(self, box, ibox):
        self.box, self.ibox, self.outline = box, ibox, "rect"


def floor_fill(a, kind, box):
    x0, y0, x1, y1 = box
    r = a.r
    d = a.d
    if kind == "red":
        for y in range(y0, y1, 6):
            for x in range(x0 - (y % 12) // 2, x1, 10):
                d.rectangle((max(x, x0), y, min(x + 8, x1), min(y + 4, y1)), fill=shade(REDS[3], r.choice((-26, -16, -8))))
    elif kind == "wood":
        for y in range(y0, y1, 4):
            d.rectangle((x0, y, x1, min(y + 3, y1)), fill=WOOD_LIGHT if (y // 4) % 2 else (140, 96, 62))
            for _ in range(2):
                x = r.randrange(x0, x1)
                d.line((x, y, x, min(y + 3, y1)), fill=WOOD)
    elif kind == "obsidian":
        for y in range(y0, y1, 8):
            for x in range(x0, x1, 8):
                d.rectangle((x, y, min(x + 7, x1), min(y + 7, y1)), fill=OBSIDIAN if (x + y) // 8 % 2 else OBS_MID)
    elif kind == "stone":
        d.rectangle(box, fill=ASH_DARK)
        for y in range(y0, y1, 9):
            off = r.randrange(12)
            for x in range(x0 - off, x1, 14):
                d.rectangle((max(x + 1, x0), y + 1, min(x + 12, x1), min(y + 7, y1)), fill=shade(ASH, r.choice((-22, -14, -6, 0))))
    else:  # plain: square flagstones
        d.rectangle(box, fill=(70, 62, 60))
        for y in range(y0, y1, 8):
            for x in range(x0, x1, 8):
                d.rectangle((x + 1, y + 1, min(x + 7, x1), min(y + 7, y1)), fill=r.choice(((120, 108, 100), (110, 98, 92), (128, 116, 106))))


def band(a, colour):
    d = a.d
    d.rectangle((0, 0, a.w, BAND), fill=colour)
    d.line((0, BAND, a.w, BAND), fill=shade(colour, -30))
    d.line((0, BAND - 3, a.w, BAND - 3), fill=shade(colour, 16))
    for x in range(0, a.w, 24):                                  # the joints in the wall
        d.line((x, 2, x, BAND - 4), fill=shade(colour, -12))


def torch(d, x, y):
    d.rectangle((x, y, x + 1, y + 5), fill=WOOD_DARK)
    d.rectangle((x - 1, y - 3, x + 2, y), fill=LAVA_HOT)
    d.point((x, y - 4), fill=GLOW)


def draw_door(a, wall, at, kind, label=None, bolt_here=None):
    """A doorway in a wall. kind: open, bolt, shut or locked."""
    d = a.d
    if wall == "back":
        x = at
        d.rectangle((x - DOOR_W // 2 - 3, 3, x + DOOR_W // 2 + 3, BAND), fill=shade(WALLS["stairs"], 10), outline=INK)  # the frame
        if kind == "open":
            d.rectangle((x - DOOR_W // 2, 6, x + DOOR_W // 2, BAND), fill=INK)
        else:
            d.rectangle((x - DOOR_W // 2, 6, x + DOOR_W // 2, BAND), fill=DOOR, outline=INK)
            d.line((x, 7, x, BAND - 1), fill=shade(DOOR, -20))
            if kind == "locked":
                d.rectangle((x - 1, 13, x + 1, 15), fill=GLOW)
            if kind == "shut" or (kind == "bolt" and bolt_here):
                d.rectangle((x - DOOR_W // 2 - 1, 12, x + DOOR_W // 2 + 1, 14), fill=STEEL, outline=INK)
        if label:
            d.text((x - 3, -3), label, fill=WHITE_D)
        return (x, BAND + 8)
    if wall in ("left", "right"):
        y = at
        x0, x1 = (0, 4) if wall == "left" else (a.w - 5, a.w - 1)
        fill = INK if kind == "open" else DOOR
        d.rectangle((x0, y - DOOR_W // 2, x1, y + DOOR_W // 2), fill=fill, outline=INK)
        if kind == "shut" or (kind == "bolt" and bolt_here):
            d.rectangle((x0 - 1, y - 1, x1 + 1, y + 1), fill=STEEL)
        return ((10 if wall == "left" else a.w - 11), y)
    x = at                                                        # the front edge
    fill = INK if kind == "open" else DOOR
    d.rectangle((x - DOOR_W // 2, a.h - 5, x + DOOR_W // 2, a.h - 1), fill=fill, outline=INK)
    if kind == "shut" or (kind == "bolt" and bolt_here):
        d.rectangle((x - 1, a.h - 6, x + 1, a.h), fill=STEEL)
    return (x, a.h - 11)


def wall_toward(src, dst):
    """Which wall of the room at slot `src` faces `dst` ("gallery" is the crater)."""
    sx, sy = kf.centre(src)
    dx, dy = kf.SHAFT_C if dst == "gallery" else kf.centre(dst)
    vx, vy = dx - sx, dy - sy
    if abs(vx) > abs(vy) * 1.2:
        return "right" if vx > 0 else "left"
    return "front" if vy > 0 else "back"


def gallery_wall(slot):
    """Which wall of the gallery a room's door is in, and where along it."""
    x, y = kf.centre(slot)
    vx, vy = (x - kf.SHAFT_C[0]) / kf.GALLERY_R[0], (y - kf.SHAFT_C[1]) / kf.GALLERY_R[1]
    if abs(vx) > abs(vy) * 1.3:
        wall = "right" if vx > 0 else "left"
        return wall, int(CRATER_C[1] + vy * 70)
    wall = "front" if vy > 0 else "back"
    return wall, int(CRATER_C[0] + vx * 120)


def spread(doors, length, lo):
    """Moves doors on one wall apart so they do not overlap."""
    doors.sort(key=lambda dd: dd[1])
    for i in range(1, len(doors)):
        if doors[i][1] - doors[i - 1][1] < DOOR_W + 10:
            doors[i][1] = doors[i - 1][1] + DOOR_W + 10
    for dd in doors:
        dd[1] = max(lo, min(length - lo, dd[1]))


def portrait(d, x, y, big=False):
    """Gregorio on the wall."""
    w, h = (16, 16) if big else (10, 12)
    d.rectangle((x - w // 2, y, x + w // 2, y + h), fill=WOOD_DARK, outline=INK)
    d.rectangle((x - w // 2 + 2, y + 2, x + w // 2 - 2, y + h - 2), fill=(150, 60, 50))
    d.ellipse((x - w // 4, y + 3, x + w // 4, y + 3 + w // 2), fill=(222, 170, 130))
    d.rectangle((x - w // 4 - 1, y + h - 5, x + w // 4 + 1, y + h - 2), fill=FLAG)


def window(d, x, y):
    """A slot in the rock with the crater's glow behind it."""
    d.rectangle((x - 5, y, x + 5, y + 10), fill=(60, 52, 80), outline=INK)
    d.rectangle((x - 3, y + 2, x + 3, y + 8), fill=LAVA_DEEP)
    d.line((x - 3, y + 8, x + 3, y + 8), fill=LAVA)


def wall_decor(a, kind, skip):
    """Things on the back wall by the kind of room; `skip` are the door places to keep clear."""
    d, w = a.d, a.w

    def free(x, half=10):
        return all(abs(x - sx) > half + DOOR_W // 2 + 4 for sx in skip)

    for x in (14, w - 16):
        if free(x, 4):
            torch(d, x, 7)
    if kind in ("dorm", "matron", "cell"):
        for x in range(34, w - 30, 46):
            if free(x):
                window(d, x, 4)
    elif kind == "class":
        cx = w // 2
        if free(cx, 22):
            d.rectangle((cx - 22, 3, cx + 22, 17), fill=OBSIDIAN, outline=WOOD_DARK)      # the board
            d.text((cx - 19, 3), "PRESIDENT", fill=WHITE_D)
        if free(30):
            portrait(d, 30, 4)
    elif kind in ("study", "headmaster", "hall", "dining", "trophies", "corridor"):
        cx = w // 2
        if free(cx, 10):
            portrait(d, cx, 2, big=kind in ("hall", "headmaster"))
        for x in (cx - 30, cx + 26):
            if free(x, 4) and kind in ("hall", "trophies", "dining"):
                d.rectangle((x, 2, x + 5, BAND - 2), fill=FLAG, outline=INK)
                d.ellipse((x, 7, x + 5, 12), fill=GLOW)
        if kind in ("study", "headmaster") and free(w - 36):
            d.ellipse((w - 42, 4, w - 30, 16), fill=WHITE_D, outline=INK)                  # the clock
            d.line((w - 36, 10, w - 36, 6), fill=INK)
            d.line((w - 36, 10, w - 33, 10), fill=INK)
    elif kind in ("library", "records", "store", "linen", "boots", "maps"):
        for x in range(10, w - 20, 22):
            if free(x + 9, 9):
                d.rectangle((x, 3, x + 18, BAND - 2), fill=WOOD_DARK, outline=INK)
                for yy in (8, 14):
                    d.line((x + 1, yy, x + 17, yy), fill=INK)
                    for bx in range(x + 2, x + 17, 2):
                        d.line((bx, yy - 4, bx, yy - 1), fill=a.r.choice((FLAG_D, (60, 80, 120), (90, 110, 60), WHITE_D, WOOD)))
    elif kind == "chapel":
        cx = w // 2
        if free(cx, 12):
            d.ellipse((cx - 10, 2, cx + 10, 20), fill=OBSIDIAN, outline=INK)               # the phoenix
            d.polygon([(cx, 5), (cx - 7, 15), (cx, 12), (cx + 7, 15)], fill=LAVA_HOT)
    elif kind == "wash":
        for x in range(12, w - 10, 16):
            if free(x, 3):
                d.rectangle((x, 6, x + 3, 9), fill=STEEL)                                   # the hooks
                d.rectangle((x - 1, 10, x + 4, 18), fill=WHITE)                             # a towel


def stairs_flights(a, which):
    """Up flights go into the back wall; down flights are a hole in the floor. Returns {name: (spot, stand)}."""
    d = a.d
    out = {}
    for i, (name, up) in enumerate(which):
        x = 18 + i * 34 if a.w > 70 else 18
        if up:
            for k in range(6):                                    # steps climbing into the wall
                y = BAND + 10 - k * 3
                d.rectangle((x, y, x + 24, y + 3), fill=shade(REDS[3], k * 8), outline=INK)
            d.rectangle((x, 0, x + 24, BAND - 8), fill=INK)
            a.blocked.append((x, BAND, x + 24, BAND + 13))
            out[name] = ((x + 12, BAND + 8), (x + 12, BAND + 22))
        else:
            y0 = a.h - 40
            d.rectangle((x, y0, x + 24, y0 + 26), fill=INK, outline=INK)
            for k in range(6):                                    # steps going down into the dark
                d.rectangle((x + 1, y0 + 2 + k * 4, x + 23, y0 + 4 + k * 4), fill=shade(WHITE_D, -k * 22))
            a.blocked.append((x, y0, x + 24, y0 + 26))
            out[name] = ((x + 12, y0 + 4), (x + 12, y0 - 8))
    return out


def build_room(spec, room, links):
    w, h = SIZES[room.slot]
    key = f"{spec['prefix']}_{room.slot}"
    a = Area(key, room.name.upper(), w, h)
    floor_fill(a, FLOORS.get(room.floor, "plain"), (0, 0, w, h))
    band(a, WALLS.get(room.kind, BASALT_DARK))
    ibox = (8, BAND + 6, w - 9, h - 8)
    a.kind = room.kind
    if room.kind != "stairs":
        kf.FURNISH[room.kind](a, Shim((0, BAND, w, h), ibox))
    a.ibox = ibox
    return a


def lay_doors(a, doors, wall_len):
    """doors: [wall, along, name, kind, label, bolt_here]; draws them and returns {name: stand point}."""
    by_wall = {}
    for dd in doors:
        by_wall.setdefault(dd[0], []).append(dd)
    stands = {}
    for wall, list_ in by_wall.items():
        length = a.h if wall in ("left", "right") else a.w
        lo = BAND + 14 if wall in ("left", "right") else 18
        spread(list_, length, lo)
        for wall_, along, name, kind, label, bolt_here in list_:
            stand = draw_door(a, wall_, along, kind, label, bolt_here)
            stands[name] = (stand, wall_, along)
    return stands


def wing(floor_key):
    spec = kf.SPECS[floor_key]()
    prefix = spec["prefix"]
    rooms = {r.slot: r for r in spec["rooms"]}
    areas = {}
    for room in spec["rooms"]:
        areas[room.slot] = build_room(spec, room, spec["links"])
    flights = {}
    for name, _box, up, _spot, _at in spec.get("stairs", ()):
        side = "w" if name.endswith("_w") or name == "kdorm_yard" else "e"
        flights.setdefault(side, []).append((name, up))
    gal = Area(f"{prefix}_gallery", spec["title"], GALLERY_W, GALLERY_H)
    draw_gallery(gal, spec)
    areas["gallery"] = gal
    # The doors: (area slot, wall, along, door name, kind, label, bolt on this side).
    doors = {k: [] for k in areas}
    pairs = []
    n = 0
    for room in spec["rooms"]:
        if not room.gallery:
            continue
        n += 1
        kind = room.gallery.split(":")[0]
        bolt_in = room.gallery.split(":")[1] if ":" in room.gallery else None
        name = f"{prefix}_door{n}"
        wall, along = gallery_wall(room.slot)
        label = spec.get("labels", {}).get(room.slot)
        doors["gallery"].append([wall, along, name + "_g", kind, label if kind == "locked" else None, bolt_in == "gallery"])
        rw = wall_toward(room.slot, "gallery")
        ra = areas[room.slot]
        doors[room.slot].append([rw, (ra.h if rw in ("left", "right") else ra.w) // 2 + (6 if rw in ("left", "right") else 0),
                                 name + "_r", kind, None, bolt_in == room.slot])
        pairs.append((name + "_g", "gallery", name + "_r", room.slot, kind))
    for sa, sb, kind in spec["links"]:
        n += 1
        k = kind.split(":")[0]
        bolt_in = kind.split(":")[1] if ":" in kind else None
        name = f"{prefix}_door{n}"
        for s, o, suffix in ((sa, sb, "_a"), (sb, sa, "_b")):
            wall = wall_toward(s, o)
            ar = areas[s]
            length = ar.h if wall in ("left", "right") else ar.w
            doors[s].append([wall, length // 2 + (6 if wall in ("left", "right") else 0), name + suffix, k, None, bolt_in == s])
        pairs.append((name + "_a", sa, name + "_b", sb, kind.split(":")[0]))
    stands = {}
    for k, a in areas.items():
        stands[k] = lay_doors(a, doors[k], None)
        if k != "gallery":
            back = [along for (_st, wall, along) in stands[k].values() if wall == "back"]
            wall_decor(a, a.kind, back)
    for side, which in flights.items():
        for name, (spot, stand) in stairs_flights(areas[side], which).items():
            areas[side].points[name] = spot
            areas[side].points[name + "_at"] = stand
    # Walk masks: the floor under the wall band, less the furniture.
    for k, a in areas.items():
        a.m.rectangle((4, BAND + 2, a.w - 5, a.h - 5), fill=255)
        if k == "gallery":
            cx, cy = CRATER_C
            rx, ry = CRATER_R
            a.m.ellipse((cx - rx - 3, cy - ry - 3, cx + rx + 3, cy + ry + 3), fill=0)
            if spec["bridge"]:
                a.m.rectangle((cx - rx - 8, cy - 11, cx + rx + 8, cy + 11), fill=255)
        for b in a.blocked:
            a.m.rectangle(b, fill=0)
        for name, (stand, wall, along) in stands[k].items():
            a.points[name] = stand
    for side in flights:
        for b in areas[side].blocked:
            areas[side].m.rectangle(b, fill=0)
    return areas, pairs, spec, stands


def draw_gallery(a, spec):
    floor_fill(a, "stone", (0, 0, a.w, a.h))
    band(a, BASALT_DARK)
    d = a.d
    cx, cy = CRATER_C
    rx, ry = CRATER_R
    # The crater, as in create_phoenix_ky_floors.shaft, at this hall's centre.
    d.ellipse((cx - rx - 3, cy - ry - 3, cx + rx + 3, cy + ry + 3), fill=ASH_LIGHT, outline=INK)
    d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=BASALT_DARK, outline=INK)
    for k, col in enumerate(((44, 30, 36), (60, 34, 34), (90, 40, 30), LAVA_DEEP, LAVA, LAVA_HOT)):
        f = 0.88 - k * 0.13
        d.ellipse((cx - rx * f, cy - ry * f + 4, cx + rx * f, cy + ry * f + 4), fill=col)
    for f in (0.8, 0.66):
        d.ellipse((cx - rx * f, cy - ry * f + 2, cx + rx * f, cy + ry * f + 2), outline=(110, 66, 60))
    if spec["bridge"]:
        x0, y0, x1, y1 = cx - rx - 8, cy - 11, cx + rx + 8, cy + 11
        d.rectangle((x0, y0, x1, y1), fill=WOOD, outline=INK)
        for x in range(x0 + 3, x1, 5):
            d.line((x, y0 + 1, x, y1 - 1), fill=WOOD_DARK)
    for x in (30, a.w - 32, a.w // 2 - 60, a.w // 2 + 60):
        torch(d, x, 6)
    # Pillars in the corners, and banners on the back wall.
    for x, y in ((14, BAND + 8), (a.w - 22, BAND + 8), (14, a.h - 22), (a.w - 22, a.h - 22)):
        d.rectangle((x, y, x + 8, y + 12), fill=BASALT, outline=INK)
        d.rectangle((x, y, x + 8, y + 3), fill=BASALT_LIGHT)
        a.blocked.append((x, y, x + 8, y + 12))
    for x in (a.w // 2 - 30, a.w // 2 + 26):
        d.rectangle((x, 2, x + 5, BAND - 2), fill=FLAG, outline=INK)
        d.ellipse((x, 8, x + 5, 13), fill=GLOW)
    for vx, vy in ((cx, cy + ry + 20), (cx + rx + 26, cy - 30), (cx - rx - 24, cy + 30)):
        d.ellipse((vx - 4, vy - 3, vx + 4, vy + 3), fill=LAVA_DEEP, outline=INK)
        d.line((vx - 3, vy, vx + 3, vy), fill=INK)


def preview(floor_key, out):
    areas, pairs, spec, stands = wing(floor_key)
    k = 1.0
    # Lay the rooms out where they stand round the crater.
    W, H = 1180, 860
    img = Image.new("RGB", (W, H), (22, 18, 24))
    d = ImageDraw.Draw(img)
    gx, gy = (W - GALLERY_W) // 2, (H - GALLERY_H) // 2
    origin = {"gallery": (gx, gy)}
    for slot, a in areas.items():
        if slot == "gallery":
            continue
        cx, cy = kf.centre(slot)
        vx, vy = (cx - kf.SHAFT_C[0]) / kf.FLOOR_W, (cy - kf.SHAFT_C[1]) / kf.FLOOR_H
        px = W // 2 + vx * 1500 - a.w // 2
        py = H // 2 + vy * 1150 - a.h // 2
        origin[slot] = (int(max(4, min(W - a.w - 4, px))), int(max(30, min(H - a.h - 4, py))))
    for slot, a in areas.items():
        img.paste(a.img.convert("RGB"), origin[slot])
        ox, oy = origin[slot]
        d.text((ox, oy - 12), a.title, fill=(230, 220, 200))
    colours = {"open": (120, 220, 120), "bolt": (240, 200, 80), "shut": (230, 80, 80), "locked": (120, 170, 255)}
    for na, sa, nb, sb, kind in pairs:
        pa = areas[sa].points[na]
        pb = areas[sb].points[nb]
        A = (origin[sa][0] + pa[0], origin[sa][1] + pa[1])
        B = (origin[sb][0] + pb[0], origin[sb][1] + pb[1])
        d.line((A, B), fill=colours[kind], width=2)
    y = H - 70
    for kind, col in colours.items():
        label = {"open": "open door", "bolt": "bolted on one side (opens from the bar side)",
                 "shut": "bolted on both sides (never opens)", "locked": "locked dormitory (Olgra's keys)"}[kind]
        d.line((20, y, 50, y), fill=col, width=3)
        d.text((58, y - 6), label, fill=(230, 220, 200))
        y += 16
    d.text((20, 10), spec["title"] + " - every room is its own place; a door takes you to the room behind it", fill=(255, 240, 210))
    img.resize((W * 2 // 2, H * 2 // 2)).save(f"{out}/wing_{floor_key}.png")


if __name__ == "__main__":
    import sys
    out = sys.argv[1] if len(sys.argv) > 1 else "/tmp/check"
    for key in kf.SPECS:
        preview(key, out)
    print("ok")
