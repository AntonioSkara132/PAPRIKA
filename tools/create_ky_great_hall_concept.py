#!/usr/bin/python3
"""Concept sheet: the KinderYouth school's great hall floor ("ky_hall") redrawn in the style of the
approved teachers' floor (create_phoenix_ky_teachers.py, art/concepts/ky_teachers_rooms_concept.png).
Nothing here is built into the game; it only writes art/concepts/ky_great_hall_rooms_concept.png.

One elliptical hall round the crater, at the same size and in the same place as the teachers' hall
under it, so a body knocked over the edge lands on the teachers' floor below at the same spot. Ten
rooms round it, each its own area: nine are entered through a door in the hall, the trophy room
only through the headmaster's office. The rooms keep the doors between them that the floor has
today (create_phoenix_ky_floors.spec_hall), with the same bolts:

- the headmaster's hall door is bolted on his side;
- the kitchen's hall door is bolted on both sides and never opens (the kitchen is reached
  through the dining hall);
- the kitchen's door to the chapel is bolted on the kitchen side;
- the dining hall's door to the far stairs is bolted on the dining hall side;
- the trophy room's door to the near stairs is bolted on both sides;
- Opto's door is locked until he breaks it off its hinges.

No bridge on this floor. It has none today (PhoenixCrater.GEOMETRY), and leaving the crater open
keeps the near stairs and the far stairs apart: Opto comes out on the far side and walks a few
steps round the gallery to the far stairs, while the seniors on the near stairs are a whole half
ring away. Looking down through the open crater you see the bridges of the two floors below.
"""

import math
import pathlib

from PIL import Image, ImageDraw

from create_phoenix_concept import (INK, BASALT, BASALT_LIGHT, BASALT_DARK, LAVA, LAVA_HOT, LAVA_DEEP, GLOW, FLAG,
                                    FLAG_D, DOOR, WOOD, WOOD_LIGHT, WOOD_DARK, ASH, ASH_LIGHT, WHITE, WHITE_D,
                                    OBSIDIAN, OBS_MID, OBS_SHEEN, STEEL, STEEL_DARK, REDS, shade)
import create_phoenix_ky_floors as kf
import create_phoenix_ky_wings as kw
import create_phoenix_ky_teachers as kt

BAND = kw.BAND
DOOR_W = kw.DOOR_W
CENTRE, HALL_R, CRATER_R, FACE = kt.CENTRE, kt.HALL_R, kt.CRATER_R, kt.FACE
HALL_W, HALL_H = kt.HALL_W, kt.HALL_H
# Three floors below this one: the crater shows deeper, and the lava smaller, than from the teachers' floor.
CRATER_DEPTH = 124
LEDGES = (0.24, 0.47, 0.68)    # the teachers' gallery, the dormitory gallery, the drill yard's edge
BRIDGES_BELOW = (0.24, 0.47)   # the teachers' and the dormitory floors have bridges

# The rooms: short name -> (title, size, where its centre goes on the sheet).
ROOMS = {
    "great": ("THE GREAT HALL", (232, 130), (650, 150)),
    "headmaster": ("THE HEADMASTER", (180, 118), (362, 165)),
    "trophies": ("THE TROPHY ROOM", (136, 108), (150, 318)),
    "near_stairs": ("THE NEAR STAIRS", (112, 94), (140, 520)),
    "chapel": ("THE PHOENIX CHAPEL", (210, 126), (262, 770)),
    "kitchen": ("THE KITCHEN", (180, 114), (650, 846)),
    "dining": ("THE DINING HALL", (252, 146), (1046, 786)),
    "far_stairs": ("THE FAR STAIRS", (112, 94), (1170, 520)),
    "opto": ("OPTO'S ROOM", (124, 92), (1160, 318)),
    "seniors": ("THE SENIORS' CORRIDOR", (216, 86), (930, 150)),
}
# The doors in the hall: (number, room, angle on the rim, kind, the side the bar is on).
# kind: open, bolt (bolted on one side), shut (bolted on both sides, never opens), locked.
HALL_DOORS = [
    (1, "great", -90, "open", None),
    (2, "headmaster", -128, "bolt", "headmaster"),
    (3, "seniors", -62, "open", None),
    (4, "opto", -36, "locked", None),
    (5, "far_stairs", 0, "open", None),
    (6, "dining", 38, "open", None),
    (7, "kitchen", 90, "shut", None),
    (8, "chapel", 142, "open", None),
    (9, "near_stairs", 180, "open", None),
]
# Where each room's hall door is: the wall and the place along it (None: the middle).
HALL_DOOR_AT = {"great": ("front", None), "headmaster": ("front", None), "seniors": ("front", None),
                "opto": ("front", None), "far_stairs": ("left", None), "dining": ("back", None),
                "kitchen": ("back", 144), "chapel": ("back", 26), "near_stairs": ("right", None)}
# The doors between rooms: ((room, wall, along), (room, wall, along), kind, the room the bar is in).
LINKS = [
    (("headmaster", "right", None), ("great", "left", None), "open", None),
    (("headmaster", "left", None), ("trophies", "right", None), "open", None),
    (("trophies", "front", None), ("near_stairs", "back", 80), "shut", None),
    (("near_stairs", "front", 80), ("chapel", "left", None), "open", None),
    (("chapel", "right", None), ("kitchen", "left", None), "bolt", "kitchen"),
    (("kitchen", "right", None), ("dining", "left", None), "open", None),
    (("dining", "right", None), ("far_stairs", "front", 40), "bolt", "dining"),
]
COLOURS = {"open": (120, 220, 120), "bolt": (240, 200, 80), "shut": (230, 80, 80), "locked": (120, 170, 255)}
NAMES = {"open": "open", "bolt": "bolted", "shut": "bolted both sides", "locked": "locked"}


# ---------- the hall ----------

def crater(img, centre):
    """The crater from the top floor: the far inside wall going down past the galleries of the
    teachers' floor and the dormitory floor, their bridges across it, and the lava at the bottom.
    kt.crater with a third ledge, the bridges below instead of one at the rim."""
    cx, cy = centre
    rx, ry = CRATER_R
    w, h = img.size
    layer = Image.new("RGBA", (w, h))
    ld = ImageDraw.Draw(layer)

    def ell(dy, k=1.0):
        return (cx - rx * k, cy - ry * k + dy, cx + rx * k, cy + ry * k + dy)

    def wall_colour(t, dark_by):
        dark = shade(BASALT_DARK, dark_by)
        glow = max(0.0, (t - 0.6) / 0.4)
        return tuple(int(dark[j] * (1 - glow) + (LAVA_DEEP[j] * 0.8) * glow) for j in range(3))

    steps = 60
    for i in range(steps + 1):
        t = i / steps
        col = wall_colour(t, int(-10 - 26 * math.sin(math.pi * min(t, 0.9))))
        ld.ellipse(ell(t * CRATER_DEPTH), fill=col)
        if i % 7 == 3:
            ld.arc(ell(t * CRATER_DEPTH), 200, 340, fill=shade(col, 12))
    for t in LEDGES:
        dy = t * CRATER_DEPTH
        ld.ellipse(ell(dy - 3, 1.0), fill=shade(ASH, -8 - int(40 * t)), outline=INK)
        ld.ellipse(ell(dy + 1, 0.93), fill=shade(BASALT_DARK, -20 - int(20 * t)))
        ld.arc(ell(dy + 1, 0.93), 180, 360, fill=shade(ASH_LIGHT, -30 - int(46 * t)))
        for j in range(steps // 2):
            tt = t + (1 - t) * j / (steps // 2)
            ld.ellipse(ell(tt * CRATER_DEPTH + 1, 0.93), fill=wall_colour(tt, int(-20 - 20 * tt)))
    for t in LEDGES:
        for deg in range(205, 340, 22):
            x = cx + rx * 0.965 * math.cos(math.radians(deg))
            y = cy + ry * 0.965 * math.sin(math.radians(deg)) + t * CRATER_DEPTH - 2
            ld.rectangle((x, y - 3, x, y), fill=WOOD_DARK)
            ld.point((x, y - 4), fill=LAVA_HOT)
            ld.point((x, y - 5), fill=GLOW)
    ld.ellipse(ell(CRATER_DEPTH, 0.86), fill=LAVA_DEEP)
    ld.ellipse(ell(CRATER_DEPTH + 2, 0.7), fill=LAVA)
    ld.ellipse(ell(CRATER_DEPTH + 4, 0.48), fill=LAVA_HOT)
    ld.ellipse(ell(CRATER_DEPTH + 5, 0.24), fill=GLOW)
    # The bridges of the floors below, the deepest first; each hides the wall and the lava under it.
    for t in sorted(BRIDGES_BELOW, reverse=True):
        dy = int(t * CRATER_DEPTH)
        half = 6 if t < 0.3 else 4
        x0, x1 = int(cx - rx * 0.93), int(cx + rx * 0.93)
        y0, y1 = cy + dy - half, cy + dy + half
        deck = shade(WOOD, -34 - int(40 * t))
        ld.rectangle((x0, y1, x1, y1 + 4), fill=shade(deck, -24), outline=INK)
        ld.rectangle((x0, y0, x1, y1), fill=deck, outline=INK)
        for x in range(x0 + 3, x1, 5):
            ld.line((x, y0 + 1, x, y1 - 1), fill=shade(deck, -16))
        for y in (y0, y1):
            for x in range(x0 + 2, x1, 12):
                ld.rectangle((x, y - 4, x, y), fill=shade(WOOD_DARK, -int(30 * t)))
            ld.line((x0, y - 3, x1, y - 3), fill=shade((170, 150, 110), -40 - int(50 * t)))
    clip = Image.new("L", (w, h), 0)
    ImageDraw.Draw(clip).ellipse(ell(0), fill=255)
    img.paste(layer, (0, 0), Image.composite(layer.getchannel("A"), Image.new("L", (w, h), 0), clip))
    d = ImageDraw.Draw(img)
    d.ellipse(ell(0), outline=INK)
    d.arc(ell(1), 0, 180, fill=ASH_LIGHT, width=3)
    d.arc(ell(4), 10, 170, fill=shade(ASH, -26), width=2)
    d.arc(ell(-1), 180, 360, fill=ASH_LIGHT)


def hall():
    """The great hall floor's gallery: picture, walk mask, and the hall side of each door {room: point}."""
    img = Image.new("RGBA", (HALL_W, HALL_H))
    d = ImageDraw.Draw(img)
    mask = Image.new("L", img.size, 0)
    m = ImageDraw.Draw(mask)
    cx, cy = CENTRE
    rx, ry = HALL_R
    wall = shade(REDS[3], -96)                    # the top floor's wall: dark red stone, not the teachers' basalt
    d.ellipse((cx - rx - 3, cy - ry - FACE - 3, cx + rx + 3, cy + ry + 3), fill=INK)
    d.ellipse((cx - rx, cy - ry - FACE, cx + rx, cy + ry), fill=wall)
    for am in range(-176, 0, 8):
        p = kt.rim(am)
        d.line((p[0], p[1] - FACE + 3, p[0], p[1] - 2), fill=shade(wall, -14))
    for am in range(-172, -4, 4):                 # a red stripe along the top of the wall
        p = kt.rim(am)
        d.point((p[0], p[1] - FACE + 4), fill=FLAG_D)
    stone = kf.texture("stone", 71).crop((0, 0, HALL_W, HALL_H))
    cut = Image.new("L", img.size, 0)
    ImageDraw.Draw(cut).ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=255)
    img.paste(stone, (0, 0), cut)
    carpet = kf.texture("carpet", 72).crop((0, 0, HALL_W, HALL_H))
    cut = Image.new("L", img.size, 0)
    cd = ImageDraw.Draw(cut)
    cd.ellipse((cx - rx * 0.88, cy - ry * 0.88, cx + rx * 0.88, cy + ry * 0.88), fill=255)
    cd.ellipse((cx - rx * 0.74, cy - ry * 0.74, cx + rx * 0.74, cy + ry * 0.74), fill=0)
    img.paste(carpet, (0, 0), cut)
    for k in (0.88, 0.74):                        # the carpet's pale edging
        d.ellipse((cx - rx * k, cy - ry * k, cx + rx * k, cy + ry * k), outline=WHITE_D)
    d.arc((cx - rx, cy - ry, cx + rx, cy + ry), 180, 360, fill=shade(wall, -30))
    crater(img, CENTRE)
    m.ellipse((cx - rx + 4, cy - ry + 4, cx + rx - 4, cy + ry - 4), fill=255)
    crx, cry = CRATER_R
    m.ellipse((cx - crx - 2, cy - cry - 2, cx + crx + 2, cy + cry + 2), fill=0)
    ends = {}
    for num, short, am, kind, _bar in HALL_DOORS:
        side = kt.side_of(am)
        x, y = kt.rim(am)
        if side == "north":
            frame = shade(wall, 22) if kind != "locked" else shade(STEEL_DARK, -20)
            d.rectangle((x - 11, y - 22, x + 11, y), fill=frame, outline=INK)
            d.rectangle((x - 8, y - 19, x + 8, y), fill=DOOR, outline=INK)
            d.line((x, y - 18, x, y - 1), fill=shade(DOOR, -20))
            if kind == "locked":                  # Opto's door: iron bands and a lock
                for yy in (y - 15, y - 6):
                    d.line((x - 7, yy, x + 7, yy), fill=STEEL_DARK)
                d.rectangle((x - 1, y - 11, x + 1, y - 9), fill=STEEL)
            else:
                d.rectangle((x + 4, y - 10, x + 5, y - 9), fill=GLOW)
            ends[short] = ((x, y + 2), (x, y + 12))
        elif side == "south":
            if kind == "shut":                    # the kitchen door, barred from both sides
                d.rectangle((x - 9, y - 5, x + 9, y + 2), fill=DOOR, outline=INK)
                d.rectangle((x - 10, y - 3, x + 10, y - 1), fill=STEEL, outline=INK)
            else:
                d.rectangle((x - 9, y - 4, x + 9, y + 2), fill=INK)
                d.rectangle((x - 9, y - 5, x - 7, y + 2), fill=WOOD_DARK)
                d.rectangle((x + 7, y - 5, x + 9, y + 2), fill=WOOD_DARK)
            ends[short] = ((x, y - 3), (x, y - 12))
        else:
            sx = 1 if side == "east" else -1
            d.rectangle((x - 3, y - 9, x + 3, y + 9), fill=INK)
            d.rectangle((x - 3, y - 11, x + 3, y - 9), fill=WOOD_DARK)
            d.rectangle((x - 3, y + 9, x + 3, y + 11), fill=WOOD_DARK)
            ends[short] = ((x - sx * 4, y), (x - sx * 14, y))
    for am in (-162, -110, -76, -49):             # torches between the doors
        x, y = kt.rim(am)
        kw.torch(d, int(x), int(y) - 14)
    for am in (-100, -80, -146):              # banners
        x, y = kt.rim(am)
        if am == -146:
            y += 2
        d.rectangle((x - 3, y - 22, x + 3, y - 4), fill=FLAG, outline=INK)
        d.ellipse((x - 2, y - 16, x + 2, y - 11), fill=GLOW)
    kw.portrait(d, cx, cy - ry - FACE + 3, big=True)
    for am in (-160, -20, 20, 60, 120, 160):      # pillars
        x, y = kt.rim(am, 0.92)
        d.rectangle((x - 4, y - 7, x + 4, y + 6), fill=BASALT, outline=INK)
        d.rectangle((x - 4, y - 7, x + 4, y - 5), fill=BASALT_LIGHT)
        m.rectangle((x - 5, y - 4, x + 5, y + 6), fill=0)
    for x, y in kt.VENTS:                         # the vents, where the teachers' floor has them
        d.ellipse((x - 4, y - 3, x + 4, y + 3), fill=LAVA_DEEP, outline=INK)
        d.line((x - 3, y, x + 3, y), fill=INK)
    return img, mask, ends


# ---------- the rooms ----------

class Room(kw.Area):
    pass


def block(a, box, fill, outline=INK):
    a.d.rectangle(box, fill=fill, outline=outline)
    a.blocked.append(box)


def pillar(a, x, y):
    block(a, (x, y, x + 9, y + 15), BASALT)
    a.d.rectangle((x, y, x + 9, y + 3), fill=BASALT_LIGHT, outline=INK)
    a.d.line((x + 2, y + 5, x + 2, y + 13), fill=BASALT_LIGHT)


def banner(d, x, y=2):
    d.rectangle((x, y, x + 5, BAND - 2), fill=FLAG, outline=INK)
    d.ellipse((x, y + 5, x + 5, y + 10), fill=GLOW)


def big_portrait(d, cx):
    """Gregorio, three times life size, a hand on the shoulder of a child with no face."""
    d.rectangle((cx - 18, 1, cx + 18, BAND - 1), fill=WOOD_DARK, outline=INK)
    d.rectangle((cx - 16, 3, cx + 16, BAND - 3), fill=(120, 50, 46))
    d.ellipse((cx - 8, 4, cx - 1, 11), fill=(222, 170, 130))            # Gregorio
    d.rectangle((cx - 11, 11, cx + 2, BAND - 3), fill=FLAG)
    d.ellipse((cx + 5, 10, cx + 10, 14), fill=(200, 160, 130))           # the child, no face
    d.rectangle((cx + 4, 14, cx + 11, BAND - 3), fill=FLAG_D)
    d.line((cx + 2, 12, cx + 6, 14), fill=FLAG)                           # the hand


def great(a):
    w, h, d = a.w, a.h, a.d
    cx = w // 2
    big_portrait(d, cx)
    for x in (cx - 44, cx - 30, cx + 25, cx + 39):
        banner(d, x)
    for x in (12, w - 14, 60, w - 62):
        kw.torch(d, x, 7)
    d.rectangle((cx - 10, BAND + 14, cx + 10, h - 1), fill=FLAG_D)       # the runner from the door
    d.line((cx - 10, BAND + 14, cx - 10, h), fill=WHITE_D)
    d.line((cx + 10, BAND + 14, cx + 10, h), fill=WHITE_D)
    d.rectangle((cx - 46, BAND + 1, cx + 46, BAND + 13), fill=BASALT_LIGHT, outline=INK)   # the dais
    d.line((cx - 46, BAND + 10, cx + 46, BAND + 10), fill=BASALT)
    block(a, (cx - 5, BAND + 2, cx + 5, BAND + 10), WOOD)                 # the lectern
    d.rectangle((cx - 3, BAND + 3, cx + 3, BAND + 5), fill=WHITE_D)
    for x in (34, 78, w - 87, w - 43):                                    # two rows of pillars
        for y in (BAND + 22, h - 34):
            pillar(a, x, y)
    for x in range(26, w - 20, 12):                                       # painted places to stand in line
        if abs(x - cx) < 16:
            continue
        for y in (BAND + 46, BAND + 58, BAND + 70):
            d.rectangle((x, y, x + 3, y + 1), fill=WHITE_D)
    a.look = ("kyh_portrait", (cx, BAND + 18))


def headmaster(a):
    w, h, d = a.w, a.h, a.d
    cx = w // 2
    big_portrait(d, cx)
    banner(d, cx - 30)
    banner(d, cx + 25)
    for x in (22, 44):                                                    # bookcases on the wall
        d.rectangle((x, 3, x + 18, BAND - 2), fill=WOOD_DARK, outline=INK)
        for yy in (8, 14):
            d.line((x + 1, yy, x + 17, yy), fill=INK)
            for bx in range(x + 2, x + 17, 2):
                d.line((bx, yy - 4, bx, yy - 1), fill=a.r.choice((FLAG_D, (60, 80, 120), WHITE_D, WOOD)))
    d.rectangle((w - 66, 4, w - 44, BAND), fill=BASALT_DARK, outline=INK)  # the hearth, a bed of lava
    d.rectangle((w - 62, 12, w - 48, BAND), fill=LAVA_DEEP)
    d.rectangle((w - 59, 15, w - 51, BAND), fill=LAVA)
    d.ellipse((w - 36, 4, w - 24, 16), fill=WHITE_D, outline=INK)         # the clock
    d.line((w - 30, 10, w - 30, 6), fill=INK)
    d.line((w - 30, 10, w - 27, 10), fill=INK)
    kw.torch(d, 10, 7)
    kw.torch(d, w - 12, 7)
    rug = (cx - 56, BAND + 16, cx + 56, h - 18)
    d.rectangle(rug, fill=FLAG_D, outline=WHITE_D)
    d.rectangle((rug[0] + 4, rug[1] + 4, rug[2] - 4, rug[3] - 4), outline=FLAG)
    block(a, (cx - 9, BAND + 18, cx + 9, BAND + 26), shade(FLAG_D, -30))  # his chair
    block(a, (cx - 32, BAND + 28, cx + 32, BAND + 40), WOOD)               # the desk
    d.line((cx - 32, BAND + 37, cx + 32, BAND + 37), fill=WOOD_DARK)
    d.rectangle((cx - 6, BAND + 30, cx + 6, BAND + 34), fill=WHITE)       # the half-written letter
    d.rectangle((cx + 14, BAND + 30, cx + 17, BAND + 33), fill=INK)       # the inkpot
    for x in (cx - 24, cx + 14):                                          # chairs for whoever is called in
        block(a, (x, BAND + 50, x + 10, BAND + 58), shade(FLAG_D, -20))
    block(a, (10, h - 30, 22, h - 12), WOOD_DARK)                         # cabinets in the corners
    block(a, (w - 23, h - 30, w - 11, h - 12), WOOD_DARK)
    a.look = ("kyh_headmaster", (cx, BAND + 44))
    a.npc = (cx, BAND + 14)


def trophies(a):
    w, h, d = a.w, a.h, a.d
    cx = w // 2
    for x in range(14, w - 14, 18):                                       # shields on the wall
        d.ellipse((x, 5, x + 10, 17), fill=FLAG, outline=INK)
        d.line((x + 5, 7, x + 5, 15), fill=WHITE_D)
    for y in (BAND + 8, BAND + 34, BAND + 60):                            # glass cases along the left wall
        block(a, (6, y, 20, y + 18), (150, 170, 190))
        d.ellipse((10, y + 5, 16, y + 11), fill=WHITE_D)
        d.line((8, y + 2, 8, y + 14), fill=WHITE)
    for x in (cx - 26, cx + 14):                                          # cups on stands in the middle
        for y in (BAND + 18, BAND + 46):
            block(a, (x, y + 6, x + 12, y + 14), BASALT_LIGHT)
            d.polygon([(x + 2, y), (x + 10, y), (x + 8, y + 5), (x + 4, y + 5)], fill=STEEL, outline=INK)
            d.rectangle((x + 5, y + 5, x + 7, y + 6), fill=STEEL_DARK)
    a.look = ("kyh_trophies", (cx - 6, BAND + 34))


def seniors(a):
    w, h, d = a.w, a.h, a.d
    for i, x in enumerate(range(30, w - 20, 40)):                         # the seniors' own rooms, shut
        d.rectangle((x - 8, 4, x + 8, BAND), fill=shade(REDS[3], -20), outline=INK)
        d.rectangle((x - 6, 9, x + 6, BAND), fill=DOOR, outline=INK)
        d.line((x, 10, x, BAND - 1), fill=shade(DOOR, -20))
        d.rectangle((x - 3, 5, x + 3, 8), fill=WHITE_D, outline=INK)     # a number plate
        d.point((x, 6), fill=INK)
        if i < 4:
            kw.torch(d, x + 20, 7)
    block(a, (10, h - 16, 44, h - 11), WOOD)                              # the guard's bench
    for x in range(w - 50, w - 16, 6):                                    # a rack of practice swords
        d.line((x, BAND + 4, x, BAND + 16), fill=WOOD_LIGHT)
    block(a, (w - 54, BAND + 14, w - 14, BAND + 18), WOOD_DARK)


def opto(a):
    w, h, d = a.w, a.h, a.d
    cx = w // 2
    d.rectangle((cx - 8, 3, cx + 8, 15), fill=(60, 52, 80), outline=INK)  # a slot of a window: lava glow
    d.rectangle((cx - 6, 5, cx + 6, 13), fill=LAVA_DEEP)
    d.line((cx - 6, 13, cx + 6, 13), fill=LAVA)
    d.rectangle((20, 5, 30, 15), fill=WHITE, outline=INK)                 # the drawing of the palace square
    d.point((24, 11), fill=INK)
    d.point((27, 10), fill=INK)
    kw.torch(d, w - 14, 7)
    block(a, (w - 36, BAND + 2, w - 8, BAND + 22), (200, 196, 210))       # the bed, made tight
    d.rectangle((w - 36, BAND + 2, w - 8, BAND + 7), fill=WHITE, outline=INK)
    block(a, (w - 32, BAND + 26, w - 12, BAND + 34), WOOD_DARK)           # a chest at its foot
    block(a, (10, BAND + 2, 34, BAND + 14), WOOD)                         # the desk, an exercise book open
    d.rectangle((15, BAND + 5, 25, BAND + 10), fill=WHITE_D)
    block(a, (18, BAND + 17, 26, BAND + 22), WOOD_DARK)
    a.look = ("opto_room_bed", (w - 42, BAND + 12))


def dining(a):
    w, h, d = a.w, a.h, a.d
    cx = w // 2
    for x in (40, w - 46):
        kw.portrait(d, x, 4)
    for x in (cx - 30, cx + 25):
        banner(d, x)
    for x in (12, 76, w - 80, w - 14):
        kw.torch(d, x, 7)
    for x0, x1 in ((24, cx - 14), (cx + 14, w - 24)):                     # two long tables a row, an aisle between
        for y in (BAND + 22, BAND + 58, BAND + 94):
            block(a, (x0, y - 6, x1, y - 3), WOOD_DARK)                   # bench
            block(a, (x0, y, x1, y + 7), WOOD)                            # table
            block(a, (x0, y + 10, x1, y + 13), WOOD_DARK)                 # bench
            for x in range(x0 + 4, x1 - 4, 8):
                d.ellipse((x, y + 1, x + 4, y + 4), fill=STEEL_DARK)      # tin bowls upside down
                d.line((x + 5, y + 2, x + 5, y + 5), fill=STEEL)          # a spoon beside each
    a.look = ("kyh_dining", (cx, BAND + 42))


def kitchen(a):
    w, h, d = a.w, a.h, a.d
    d.rectangle((20, 2, 82, BAND), fill=shade(BASALT_DARK, 10), outline=INK)    # the hood over the range
    for x in range(26, 80, 9):
        d.line((x, 4, x, BAND - 2), fill=BASALT)
    block(a, (20, BAND, 82, BAND + 12), BASALT_DARK)                        # the range, still warm
    d.rectangle((26, BAND + 5, 44, BAND + 10), fill=LAVA_DEEP)
    d.rectangle((60, BAND + 5, 76, BAND + 10), fill=LAVA_DEEP)
    d.ellipse((44, BAND - 6, 66, BAND + 8), fill=STEEL_DARK, outline=INK)   # porridge pot the size of a bathtub
    d.ellipse((47, BAND - 4, 63, BAND + 2), fill=WHITE_D)
    d.rectangle((92, 4, 108, 18), fill=WHITE, outline=INK)                  # how much each age is allowed
    for yy in range(7, 17, 3):
        d.line((95, yy, 105, yy), fill=WOOD_DARK)
    for x in (116, 124, 168):
        d.line((x, 3, x, 8), fill=INK)                                      # pans on hooks
        d.ellipse((x - 3, 8, x + 3, 14), fill=STEEL_DARK, outline=INK)
    kw.torch(d, 10, 7)
    block(a, (50, BAND + 40, 120, BAND + 50), WOOD_LIGHT)                   # the work table
    for x in range(56, 116, 12):
        d.rectangle((x, BAND + 42, x + 6, BAND + 46), fill=WHITE_D)
    for i, x in enumerate(range(14, 50, 12)):                               # sacks of oats
        block(a, (x, h - 24, x + 9, h - 12), (190, 170, 130))
    for x in (w - 46, w - 32):                                              # water barrels
        block(a, (x, h - 26, x + 11, h - 12), WOOD)
        a.d.line((x, h - 20, x + 11, h - 20), fill=STEEL_DARK)
    a.look = ("kyh_kitchen", (51, BAND + 20))


def chapel(a):
    w, h, d = a.w, a.h, a.d
    cx = w // 2 + 12
    d.text((48, 6), "FROM THE ASHES, THE STATE", fill=LAVA_HOT)
    block(a, (cx - 16, BAND + 4, cx + 16, BAND + 18), OBSIDIAN)            # the phoenix's bowl of lava
    d.ellipse((cx - 13, BAND + 6, cx + 13, BAND + 15), fill=LAVA_DEEP)
    d.ellipse((cx - 9, BAND + 7, cx + 9, BAND + 13), fill=LAVA)
    d.polygon([(cx, BAND - 6), (cx - 7, BAND + 9), (cx, BAND + 5), (cx + 7, BAND + 9)], fill=LAVA_HOT)
    for x in (cx - 30, cx + 26):                                          # candle stands
        block(a, (x, BAND + 8, x + 4, BAND + 16), STEEL_DARK)
        d.point((x + 2, BAND + 6), fill=GLOW)
    for y in range(BAND + 34, h - 12, 12):                                # pews facing the fire, an aisle up the middle
        block(a, (30, y, cx - 12, y + 5), WOOD_DARK)
        block(a, (cx + 12, y, w - 22, y + 5), WOOD_DARK)
    a.look = ("kyh_chapel", (cx, BAND + 24))


def stairs(a, side):
    """One flight going down into the floor; the far stairs have it on their right, away from the hall door."""
    w, h, d = a.w, a.h, a.d
    kw.torch(d, 12, 7)
    kw.torch(d, w - 14, 7)
    x = 18 if side == "w" else w - 44
    y0 = h - 54
    d.rectangle((x, y0, x + 26, y0 + 30), fill=INK, outline=INK)
    for k in range(7):
        d.rectangle((x + 1, y0 + 2 + k * 4, x + 25, y0 + 4 + k * 4), fill=shade(WHITE_D, -k * 20))
    a.blocked.append((x, y0, x + 26, y0 + 30))
    name = "kyh_down_w" if side == "w" else "kyh_down_e"
    a.look = (name, (x + 13, y0 - 8))


FURNISH = {"great": (great, "obsidian", FLAG_D), "headmaster": (headmaster, "wood", FLAG_D),
           "trophies": (trophies, "obsidian", FLAG_D), "seniors": (seniors, "red", shade(REDS[3], -40)),
           "opto": (opto, "wood", shade(REDS[3], -30)), "dining": (dining, "wood", shade(REDS[3], -40)),
           "kitchen": (kitchen, "plain", BASALT_DARK), "chapel": (chapel, "red", OBSIDIAN),
           "near_stairs": (lambda a: stairs(a, "w"), "plain", BASALT_DARK),
           "far_stairs": (lambda a: stairs(a, "e"), "plain", BASALT_DARK)}


def doors_of():
    """{room: [(wall, along, kind, bar here, the other end's name, line id)]}"""
    out = {k: [] for k in ROOMS}
    for num, short, _am, kind, bar in HALL_DOORS:
        wall, along = HALL_DOOR_AT[short]
        out[short].append((wall, along, kind, bar == short, "THE HALL", ("hall", num)))
    for i, ((ra, wa, aa), (rb, wb, ab), kind, bar) in enumerate(LINKS):
        out[ra].append((wa, aa, kind, bar == ra, ROOMS[rb][0], ("link", i)))
        out[rb].append((wb, ab, kind, bar == rb, ROOMS[ra][0], ("link", i)))
    return out


def room(short, doors):
    title, (w, h), _at = ROOMS[short]
    a = Room(f"ky_h_{short}", title, w, h)
    a.look, a.npc = None, None
    furnish, floor, wall = FURNISH[short]
    kw.floor_fill(a, floor, (0, 0, w, h))
    kw.band(a, wall)
    furnish(a)
    ends = {}
    for wall_, along, kind, bar_here, _other, lid in doors:
        if along is None:
            along = (h + BAND) // 2 if wall_ in ("left", "right") else w // 2
        stand = kw.draw_door(a, wall_, along, kind if kind != "locked" else "locked", None, bar_here)
        spot = {"front": (along, h - 3), "back": (along, BAND - 4), "left": (2, along), "right": (w - 3, along)}[wall_]
        ends[lid] = (spot, stand, wall_)
    ImageDraw.Draw(a.img).rectangle((0, 0, w - 1, h - 1), outline=INK, width=2)
    a.m.rectangle((4, BAND + 2, w - 5, h - 5), fill=255)
    for b in a.blocked:
        a.m.rectangle(b, fill=0)
    a.ends = ends
    return a


def check(name, mask, points):
    """Every door's standing place and every look point is on open floor, and all are joined."""
    problems = []
    for label, p in points.items():
        x, y = int(p[0]), int(p[1])
        if not (0 <= x < mask.width and 0 <= y < mask.height) or mask.getpixel((x, y)) == 0:
            problems.append(f"{name}: {label} at {x},{y} is not on open floor")
    good = [p for p in points.values() if mask.getpixel((int(p[0]), int(p[1]))) != 0]
    if good:
        flood = mask.copy()
        ImageDraw.floodfill(flood, (int(good[0][0]), int(good[0][1])), 128)
        for label, p in points.items():
            if mask.getpixel((int(p[0]), int(p[1]))) != 0 and flood.getpixel((int(p[0]), int(p[1]))) != 128:
                problems.append(f"{name}: {label} cannot be reached from the first door")
    return problems


def main():
    W, H = 1300, 970
    sheet = Image.new("RGBA", (W, H), (22, 18, 24, 255))
    hall_img, hall_mask, hall_ends = hall()
    hx, hy = (W - HALL_W) // 2, 490 - HALL_H // 2 - 10
    sheet.paste(hall_img, (hx, hy), hall_img)
    problems = check("hall", hall_mask, {k: v[1] for k, v in hall_ends.items()})
    all_doors = doors_of()
    rooms = {}
    origin = {}
    for short in ROOMS:
        a = room(short, all_doors[short])
        rooms[short] = a
        cxs, cys = ROOMS[short][2]
        ox, oy = cxs - a.w // 2, cys - a.h // 2
        origin[short] = (ox, oy)
        sheet.paste(a.img, (ox, oy), a.img)
        pts = {f"door {lid}": e[1] for lid, e in a.ends.items()}
        if a.look:
            pts[a.look[0]] = a.look[1]
        if a.npc:
            pts["headmaster"] = a.npc
        problems += check(short, a.mask, pts)
    d = ImageDraw.Draw(sheet)

    def dotted(p, q, col, gap=8):
        n = max(1, int(math.dist(p, q) // gap))
        for i in range(n):
            t = (i + 0.5) / n
            px, py = p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t
            d.rectangle((px - 1, py - 1, px, py), fill=col)

    def dashed(p, q, col):
        n = max(1, int(math.dist(p, q) // 10))
        for i in range(n):
            t0, t1 = i / n, (i + 0.55) / n
            d.line((p[0] + (q[0] - p[0]) * t0, p[1] + (q[1] - p[1]) * t0,
                    p[0] + (q[0] - p[0]) * t1, p[1] + (q[1] - p[1]) * t1), fill=col, width=2)

    def at(short, lid):
        spot = rooms[short].ends[lid][0]
        return (origin[short][0] + spot[0], origin[short][1] + spot[1])

    for num, short, _am, kind, _bar in HALL_DOORS:
        hp = hall_ends[short][0]
        dotted((hx + hp[0], hy + hp[1]), at(short, ("hall", num)), COLOURS[kind])
    for i, ((ra, _wa, _aa), (rb, _wb, _ab), kind, _bar) in enumerate(LINKS):
        dashed(at(ra, ("link", i)), at(rb, ("link", i)), COLOURS[kind])

    k = 2
    big = sheet.convert("RGB").resize((W * k, H * k), Image.NEAREST)
    bd = ImageDraw.Draw(big)
    txt = (255, 240, 210)
    dim = (200, 190, 175)
    bg = (22, 18, 24)

    def label(text, x, y, col=txt, anchor="m"):
        tw = bd.textlength(text)
        x0 = {"m": x - tw / 2, "l": x, "r": x - tw}[anchor]
        bd.rectangle((x0 - 3, y - 7, x0 + tw + 3, y + 7), fill=bg)
        bd.text((x0, y - 6), text, fill=col)

    number = {short: num for num, short, *_ in HALL_DOORS}
    for short, a in rooms.items():
        ox, oy = origin[short]
        title = a.title.title().replace("'S", "'s")
        tag = f"{number[short]}  {title}" if short in number else f"{title}  (no hall door)"
        label(f"{tag}   {a.w}x{a.h}", (ox + a.w / 2) * k, (oy - 20) * k)
        for lid, (spot, _stand, wall) in a.ends.items():
            for wall_, _along, kind, bar_here, other, lid_ in all_doors[short]:
                if lid_ == lid:
                    break
            text = "to " + other.title().replace(chr(39) + "S", chr(39) + "s").replace("The ", "the ") if other != "THE HALL" else f"hall door {lid[1]}"
            if kind == "bolt":
                text += ": BOLTED, bar this side" if bar_here else ": BOLTED from the other side"
            elif kind == "shut":
                text += ": BOLTED BOTH SIDES"
            elif kind == "locked":
                text += ": LOCKED (Opto breaks it)"
            col = COLOURS[kind] if kind != "open" else dim
            sx, sy = (ox + spot[0]) * k, (oy + spot[1]) * k
            if wall == "front":
                label(text, sx, sy + 14, col)
            elif wall == "back":
                label(text, sx, (oy - 8) * k, col, "l" if spot[0] < a.w / 2 else "r")
            elif wall == "left":
                label(text, sx - 8, sy - 26, col, "r")
            else:
                label(text, sx + 8, sy - 26, col, "l")
    for num, short, am, kind, _bar in HALL_DOORS:                          # numbers at the hall's doors
        p = hall_ends[short][1]
        x, y = (hx + p[0]) * k, (hy + p[1]) * k
        side = kt.side_of(am)
        y += {"north": 14, "south": -6}.get(side, 0)
        x += {"east": -14, "west": 14}.get(side, 0)
        bd.rectangle((x - 9, y - 9, x + 9, y + 9), fill=bg, outline=COLOURS[kind])
        bd.text((x - 3, y - 6), str(num), fill=txt)
    label("THE GREAT HALL FLOOR  (the gallery round the crater, 440x322; no bridge)", (hx + HALL_W / 2) * k,
          (hy + HALL_H + 8) * k)
    bd.text((20, 10), "THE GREAT HALL FLOOR (top floor): one elliptical hall round the crater, every room its own place, "
            "entered through its door. Dotted lines: hall door to room. Dashed lines: doors between rooms.", fill=txt)
    bd.text((20, 28), "Each room shows its back wall from the front. No bridge on this floor: the crater is open, and down "
            "through it you see the teachers' gallery and bridge, then the dormitories' gallery and bridge, then the lava.",
            fill=dim)
    bd.text((20, 46), "Story: Opto breaks out through door 4 on the far side, goes round to door 5 and down the far stairs; "
            "the near stairs (door 9) are half a ring away.", fill=dim)
    y = (H - 66) * k
    for kind, text in (("open", "open door"), ("bolt", "bolted on one side: opens only from the side with the bar"),
                       ("shut", "bolted on both sides: never opens"), ("locked", "locked: Opto's door, he breaks it")):
        bd.line((40, y, 100, y), fill=COLOURS[kind], width=4)
        bd.text((112, y - 6), text, fill=txt)
        y += 22
    out = pathlib.Path(__file__).resolve().parent.parent / "art" / "concepts" / "ky_great_hall_rooms_concept.png"
    big.save(out)
    print(out)
    for p in problems:
        print("PROBLEM", p)


if __name__ == "__main__":
    main()
