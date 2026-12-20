#!/usr/bin/python3
"""The rooms of the KinderYouth school under the volcano on Phoenix, drawn at 1x for
build_phoenix_world.py (the concept: create_phoenix_ky_volcano_concept.py, approved by the
user on 2026-11-27 with the three ways in joined into one route).

- volcano_adit: the old quarry drift, rails and a cart, from the quarry terraces into the mountain;
- lava_tube: a lava river in a tube, with a bank on each side joined by a crust bridge at the east
  end, rock pillars to hide behind and vents that spit;
- ky_yard: the drill yard in a cavern, with the flag, the doors to the tube storeroom, the
  dormitories, the hall and the front gate.

The three floors round the crater (the dormitories, the teachers' floor and the great hall
floor) are drawn by create_phoenix_ky_floors.py.

Each function returns (image, [], title) like the other rooms. Deterministic.
"""

import random

from PIL import ImageDraw

import create_phoenix_concept as c
from create_phoenix_concept import (INK, BASALT, BASALT_LIGHT, BASALT_DARK, LAVA, LAVA_HOT, LAVA_DEEP, CRUST, OBSIDIAN,
                                    OBS_MID, OBS_SHEEN, WHITE, WHITE_D, FLAG, FLAG_D, GLOW, WOOD, WOOD_LIGHT, WOOD_DARK,
                                    STEEL, STEEL_DARK, DOOR, REDS, ASH, ASH_DARK, shade)

ROCK = (58, 48, 56)
ROCK_D = (40, 32, 40)


def rock_floor(w, h, seed):
    img, d = c.canvas(w, h)
    r = random.Random(seed)
    d.rectangle((0, 0, w, h), fill=ROCK)
    for _ in range(w * h // 24):
        x, y = r.randrange(w), r.randrange(h)
        d.point((x, y), fill=r.choice((ROCK_D, BASALT_LIGHT, BASALT)))
    return img, d, r


def wall_band(d, w, y0, y1, r):
    d.rectangle((0, y0, w, y1), fill=ROCK_D)
    for x in range(0, w, 7):
        d.polygon([(x, y1), (x + 3, y1 + r.randrange(2, 6)), (x + 6, y1)], fill=ROCK_D)


def torch(d, x, y):
    d.rectangle((x, y, x + 1, y + 4), fill=WOOD_DARK)
    d.rectangle((x - 1, y - 3, x + 2, y), fill=LAVA_HOT)


def volcano_adit():
    w, h = 220, 60
    img, d, r = rock_floor(w, h, 11)
    wall_band(d, w, 0, 14, r)
    d.rectangle((0, 50, w, h), fill=ROCK_D)
    for x in range(10, w - 4, 26):                     # the timber sets
        d.rectangle((x, 8, x + 3, 50), fill=WOOD, outline=INK)
        d.rectangle((x - 2, 6, x + 30 if x + 30 < w else w - 1, 10), fill=WOOD_LIGHT, outline=INK)
    for y in (30, 38):                                 # the rails
        d.line((0, y, w, y), fill=STEEL_DARK, width=1)
    for x in range(2, w, 6):
        d.line((x, 29, x, 39), fill=WOOD_DARK)
    d.rectangle((92, 14, 112, 24), fill=(150, 100, 70), outline=INK)   # the cart, pushed off the rails against the wall
    d.rectangle((94, 12, 110, 16), fill=BASALT_DARK)
    for x in (95, 109):
        d.ellipse((x - 2, 22, x + 2, 26), fill=STEEL_DARK, outline=INK)
    d.rectangle((40, 14, 54, 20), fill=WOOD_DARK, outline=INK)         # picks and a crate
    d.line((44, 13, 52, 20), fill=STEEL)
    d.rectangle((150, 40, 162, 48), fill=WOOD, outline=INK)
    d.rectangle((0, 24, 2, 44), fill=(110, 96, 110))                   # the mouth: night outside
    d.rectangle((w - 4, 22, w - 1, 46), fill=LAVA_DEEP)                 # the far end glows
    for k in range(6):
        d.line((w - 8 - k * 4, 20, w - 8 - k * 4, 48), fill=shade(LAVA_DEEP, -k * 12))
    return img, [], "THE QUARRY ADIT"


def lava_tube():
    w, h = 240, 140
    img, d, r = rock_floor(w, h, 23)
    wall_band(d, w, 0, 8, r)
    d.rectangle((0, 132, w, h), fill=ROCK_D)
    # the river across the middle, and the crust bridge at the east end
    d.rectangle((0, 54, w, 84), fill=LAVA_DEEP)
    for y in range(58, 82, 6):
        for x in range((y * 5) % 17, w, 17):
            d.line((x, y, x + 7, y), fill=LAVA if (x + y) % 3 else LAVA_HOT)
    d.line((0, 54, w, 54), fill=INK)
    d.line((0, 84, w, 84), fill=INK)
    d.rectangle((206, 52, 226, 86), fill=CRUST, outline=INK)
    for y in range(56, 84, 5):
        d.line((208, y, 224, y), fill=shade(CRUST, 18))
    # pillars on both banks (cover from the patrols)
    for x, y in ((44, 100), (98, 112), (150, 98), (176, 118), (60, 24), (120, 34), (172, 22)):
        d.ellipse((x - 7, y - 6, x + 7, y + 6), fill=BASALT_DARK, outline=INK)
        d.ellipse((x - 4, y - 5, x + 3, y), fill=BASALT_LIGHT)
    # vents that spit
    for x, y in ((80, 92), (130, 92), (96, 46), (156, 46)):
        d.ellipse((x - 4, y - 3, x + 4, y + 3), fill=LAVA_DEEP, outline=INK)
        d.point((x, y), fill=LAVA_HOT)
    d.rectangle((0, 100, 2, 122), fill=ROCK_D)            # from the adit (west, south bank)
    d.rectangle((0, 16, 3, 36), fill=DOOR)                # the storeroom door (west, north bank)
    for x in (30, 200):
        torch(d, x, 10)
    return img, [], "THE LAVA TUBE"


def ky_yard():
    w, h = 240, 150
    img, d = c.room(w, h, "red")
    d.rectangle((0, 0, w, 10), fill=ROCK_D)
    d.rectangle((0, 0, 4, h), fill=ROCK_D)
    d.rectangle((w - 4, 0, w, h), fill=ROCK_D)
    d.rectangle((0, h - 6, w, h), fill=ROCK_D)
    d.rectangle((20, 20, 220, 130), outline=WHITE_D)          # the drill square
    d.ellipse((114, 66, 126, 78), fill=WHITE_D, outline=INK)  # the flagpole's foot
    d.line((120, 30, 120, 72), fill=STEEL_DARK, width=2)
    d.rectangle((121, 30, 137, 40), fill=FLAG, outline=INK)
    d.ellipse((126, 32, 132, 38), fill=GLOW)
    for x in range(30, 210, 30):                              # painted places to stand
        for y in (98, 112):
            d.rectangle((x, y, x + 3, y + 2), fill=WHITE)
    for x in (40, 196):                                       # weapon racks: wooden practice swords
        d.rectangle((x - 10, 22, x + 10, 28), fill=WOOD, outline=INK)
        for k in range(-8, 10, 4):
            d.line((x + k, 14, x + k, 24), fill=WOOD_LIGHT)
    c.door_gap(d, 114, 10, 12)                                # the hall door (north)
    d.rectangle((114, 6, 126, 10), fill=DOOR)
    d.rectangle((0, 40, 4, 56), fill=DOOR)                    # the dormitory stair (west)
    d.rectangle((w - 4, 118, w, 136), fill=DOOR)              # the storeroom, to the tube (east)
    d.rectangle((60, h - 6, 90, h), fill=STEEL_DARK, outline=INK)   # the front gate (south)
    for x in (14, 226):
        torch(d, x, 60)
    return img, [], "THE DRILL YARD"
