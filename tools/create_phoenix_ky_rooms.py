#!/usr/bin/python3
"""The rooms of the KinderYouth school under the volcano on Phoenix, drawn at 1x for
build_phoenix_world.py (the concept: create_phoenix_ky_volcano_concept.py, approved by the
user on 2026-11-27 with the three ways in joined into one route).

- volcano_adit: the old quarry drift, rails and a cart, from the quarry terraces into the mountain;
- lava_tube: a lava river in a tube, with a bank on each side joined by a crust bridge at the east
  end, rock pillars to hide behind and vents that spit;
- ky_yard: the drill yard in a cavern, with the flag, the doors to the tube storeroom, the
  dormitories, the hall and the front gate;
- ky_dorms: the dormitory corridor, three doors;
- ky_hall: the school hall, benches facing Gregorio's portrait, the door to Opto's room;
- ky_opto: Opto's room.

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


def ky_dorms():
    w, h = 220, 80
    img, d = c.room(w, h, "wood")
    d.rectangle((0, 0, w, 24), fill=shade(REDS[3], -40))
    for k, x in enumerate((40, 110, 180)):
        d.rectangle((x - 14, 4, x + 14, 22), fill=shade(REDS[3], -20), outline=INK)
        d.rectangle((x - 5, 12, x + 5, 24), fill=DOOR, outline=INK)
        d.rectangle((x - 2, 6, x + 2, 9), fill=GLOW)
        d.text((x - 3, -1), "ABC"[k], fill=WHITE_D)
    d.rectangle((0, 44, 3, 60), fill=DOOR)                     # back down to the yard
    d.rectangle((90, 56, 130, 62), fill=WOOD_DARK, outline=INK)  # a bench with boots under it
    for x in range(92, 128, 6):
        d.rectangle((x, 64, x + 3, 67), fill=BASALT_DARK)
    torch(d, 75, 26)
    torch(d, 145, 26)
    return img, [], "THE DORMITORIES"


def ky_hall():
    w, h = 200, 110
    img, d = c.room(w, h, "obsidian")
    d.rectangle((0, 0, w, 10), fill=FLAG_D)
    d.rectangle((80, 2, 120, 26), fill=WOOD_DARK, outline=INK)   # Gregorio's portrait
    d.rectangle((84, 5, 116, 23), fill=(150, 60, 50))
    d.ellipse((94, 8, 106, 18), fill=(222, 170, 130))
    d.rectangle((92, 17, 108, 23), fill=FLAG)
    d.rectangle((60, 28, 140, 36), fill=REDS[2], outline=INK)     # the stage
    for y in range(46, 92, 12):                                    # benches
        for x0 in (20, 110):
            d.rectangle((x0, y, x0 + 70, y + 4), fill=WOOD, outline=INK)
    d.rectangle((w - 4, 34, w, 50), fill=DOOR)                     # Opto's room (east)
    d.rectangle((90, h - 4, 110, h), fill=DOOR)                    # down to the yard (south)
    for x in (12, 188):
        d.rectangle((x - 3, 12, x + 3, 40), fill=FLAG, outline=INK)   # banners
    return img, [], "THE SCHOOL HALL"


def ky_opto():
    w, h = 90, 60
    img, d = c.room(w, h, "wood")
    d.rectangle((0, 0, w, 12), fill=shade(REDS[3], -30))
    d.rectangle((60, 14, 84, 30), fill=(200, 196, 210), outline=INK)   # the bed
    d.rectangle((60, 14, 84, 19), fill=WHITE)
    d.rectangle((10, 14, 28, 24), fill=WOOD, outline=INK)               # desk, a book open on it
    d.rectangle((14, 16, 22, 20), fill=WHITE_D)
    d.rectangle((36, 2, 50, 10), fill=(60, 52, 80), outline=INK)        # a slot of a window: lava glow
    d.rectangle((38, 4, 48, 8), fill=LAVA_DEEP)
    d.rectangle((0, 34, 3, 50), fill=DOOR)
    return img, [], "OPTO'S ROOM"
