#!/usr/bin/python3
"""The inside of Dvornik's Istrator ship for the game map (tools/build_smokva_world.py).

The approved concept (tools/create_kizaru_interior_concept.py, option B) draws three decks on
one plan grid of MW x MH pixels, at half the game's size. This module draws the same decks for
the game (no figures, no mud prints yet, doorways 12 plan pixels wide so the 16-pixel walking
grid fits through) and gives, per deck:

- the art (RGBA, MW x MH, shown at 2x),
- a walk mask (L, 255 = open floor): the room and doorway pixels of the plan minus the
  furniture in BLOCKED,
- the points the world script needs, in plan pixels (POINTS).

The stairs and ladders between decks (LINKS in the concept) sit at the same plan point on
both decks they join, so the world moves the party straight down or up.

The shortcut door between the White Carpet Gallery (4) and the Trophy Room (10) is
SHORTCUT_DOOR: its cells go in a "Door kz_shortcut" layer that the world opens once the
party unlocks it from the Trophy Room side. BRIDGE_DOOR is the doorway from the Records
Office (11) to the Bridge (12); Mladen seals it when the fight starts ("Door kz_bridge").
"""
from __future__ import annotations

import numpy as np
from PIL import Image, ImageDraw

import create_kizaru_interior_concept as concept

MW, MH = concept.MW, concept.MH
DECKS = ("main", "upper", "lower")

# Furniture that blocks walking, as boxes in plan pixels. Small things (mats, signs, slippers,
# portraits on the walls, plants in corners) do not block.
BLOCKED = {
    "main": [
        (28, 58, 50, 72),        # 16 the bath
        (32, 96, 48, 102),       # 17 washtubs
        (48, 106, 58, 114),      # 17 steam press
        (191, 89, 197, 95),      # 10 the gold bust
        (184, 86, 188, 90), (202, 86, 206, 90), (184, 98, 188, 102), (202, 98, 206, 102),  # 10 plinths
        (194, 60, 204, 64),      # 9 the glass case of Banishing bolts
        (88, 62, 92, 66),        # 14 the empty armour stand
        (96, 70, 106, 72),       # 14 polishing bench
        # 11 Records Office: five rows of filing cabinets, the lectern and Mladen's desk
        (262, 74, 297, 80), (372, 74, 407, 80), (262, 160, 297, 166), (372, 160, 407, 166),
        (318, 116, 347, 122), (444, 104, 450, 112), (412, 172, 432, 180),
        # 12 Bridge: pillars, consoles, the chart table, Dvornik's chair, the wheel Krešo is chained to
        (536, 80, 544, 88), (536, 154, 544, 162), (660, 94, 668, 102), (660, 140, 668, 148),
        (540, 58, 554, 63), (600, 58, 614, 63), (540, 182, 554, 187), (600, 182, 614, 187),
        (660, 80, 674, 85), (660, 158, 674, 163),
        (548, 98, 558, 103), (548, 140, 558, 145), (650, 116, 660, 121),
        (500, 70, 516, 80), (714, 114, 726, 128), (594, 115, 606, 127),
        (202, 152, 214, 176),    # 36 the servants' table
    ],
    "upper": [
        (96, 80, 110, 86),       # 6 the white piano
        (118, 86, 124, 92), (130, 96, 136, 102), (114, 104, 120, 110),  # 6 tea tables
        (58, 88, 74, 106),       # 18 Dvornik's bed
        # 8 Radio Room: pillars, the microphone desk, speaker stacks, the mast, the sofa
        (210, 80, 218, 88), (386, 80, 394, 88), (226, 182, 234, 190), (368, 182, 376, 190),
        (282, 86, 318, 94), (206, 116, 216, 130), (386, 116, 396, 130), (240, 160, 250, 174),
        (352, 160, 362, 174), (294, 128, 306, 140), (264, 184, 336, 192),
        (118, 148, 136, 164),    # 32 the card table
    ],
    "lower": [
        (32, 54, 44, 58), (48, 54, 74, 57), (44, 64, 60, 72),  # 23 stove, counter, table
        # 24 bunks; the two by the door to the Mop Drying Room (40) leave it a clear way
        (32, 120, 40, 131), (44, 120, 48, 131), (60, 120, 64, 131), (68, 120, 76, 131),
        (54, 84, 64, 94),        # 19 the boiler
        (103, 86, 115, 98),      # 20 the engine core; the ring round it stays walkable
        (145, 55, 155, 65), (161, 55, 171, 65),  # 28 water tanks
        (196, 142, 208, 152), (216, 142, 228, 152), (196, 166, 208, 176), (218, 172, 230, 182),  # 38 crates
        (263, 65, 277, 79), (285, 79, 299, 93),  # 39 pumps
        (355, 145, 373, 159), (387, 143, 405, 157), (371, 165, 389, 179),  # 43 polish vats
        (520, 104, 534, 116), (520, 130, 534, 142),  # 29 winches
        (432, 68, 456, 92),      # 41 the anchor chain
        (665, 91, 679, 105), (665, 137, 679, 151), (693, 114, 707, 128),  # 44 springs
    ],
}

# Points the world script needs, in plan pixels. Each is moved to the nearest open cell.
POINTS = {
    "main": {
        "entry": (138, 60),            # 1 the coat room, where the party climbs in
        "hole": (134, 54),             # back up the chain to the Lasta
        "boot_sign": (140, 80),
        "cupboard": (168, 60),         # 3 a soldier hides in it
        "gallery": (150, 116),         # 4 portraits of Dvornik
        "mirrors": (106, 104),         # 5
        "bath": (40, 76),              # 16 the gold duck
        "laundry": (44, 108),
        "armoury": (200, 66),          # 9 the Banishing bolts
        "trophies": (196, 84),         # 10
        "shortcut": (186, 106),         # 10 side of the locked door to the Gallery
        "shortcut_gallery": (166, 110),
        "desk": (422, 168),            # 11 Mladen's empty desk
        "bridge_door": (466, 124),     # 11 side of the door to the Bridge
        # 12 the Bridge fight
        "bridge_mc": (500, 124), "bridge_donat": (504, 104), "bridge_davor": (504, 144), "bridge_opto": (520, 124),
        "bridge_zvonko": (650, 92), "bridge_mladen": (650, 152), "bridge_wheel": (600, 136),
        "servants": (208, 184),
    },
    "upper": {
        "tea": (130, 112),
        "bedroom": (80, 112),
        "microphone": (300, 100),      # 8 Zvonko's microphone
        "scoreboard": (300, 78),
        "hats": (73, 160),
        "cards": (126, 172),
    },
    "lower": {
        "galley": (60, 76),
        "bunks": (40, 112),            # where the laundry chute drops you
        "engine": (124, 108),
        "dirty_water": (172, 118),
        "brig": (290, 150),
        "anchor": (380, 80),
        "springs": (656, 121),
    },
}
# The bridge, the room the fight is in, in plan pixels.
BRIDGE = (482, 54, 760, 188)
# The stairs, ladders and the chute between decks: (name, plan point, (deck, deck), one way). From the
# concept's LINKS; the laundry chute only goes down.
LINKS = [(name, at, (ends[0][0], ends[1][0]), kind == "laundry chute") for name, kind, at, ends, _ in concept.LINKS]
SHORTCUT_DOOR = ((170, 107), (178, 104))
BRIDGE_DOOR = ((460, 124), (490, 124))


def deck(name):
    """(art, walk mask, points) for deck `name`, all in plan pixels (half the game's size)."""
    concept.DRAW_PRINTS = False
    concept.DOOR_WIDTH = 12
    try:
        art = concept.render_plan(name, 1)
        ids = concept.room_ids(name)
    finally:
        concept.DRAW_PRINTS = True
        concept.DOOR_WIDTH = 5
    walk = Image.fromarray(((ids >= 10) | (ids == concept.DOOR_ID)).astype("uint8") * 255, "L")
    d = ImageDraw.Draw(walk)
    for box in BLOCKED[name]:
        d.rectangle(box, fill=0)
    points = dict(POINTS[name])
    for link, at, decks, _ in LINKS:
        if name in decks:
            points[link] = at
    return art, walk, points


def door_mask(door, size=(MW, MH)):
    """The pixels of a doorway (SHORTCUT_DOOR or BRIDGE_DOOR), as an L mask."""
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).line(door, fill=255, width=12)
    return mask


def fog_ids(name):
    """The room each plan pixel of deck `name` belongs to, for the fog over rooms the party has
    not seen yet: an L image, 10+ = a room (the concept's room id), 0 = space, never fogged.
    The hull, walls and doorways go to the nearest room, so a room shows with its own walls."""
    concept.DOOR_WIDTH = 12
    try:
        ids = concept.room_ids(name)
    finally:
        concept.DOOR_WIDTH = 5
    ids = ids.copy()
    # The hook's hole in the coat room is 0 in room_ids; it belongs to the coat room.
    for _ in range(64):
        todo = (ids == 1) | (ids == concept.DOOR_ID)
        if not todo.any():
            break
        grown = ids.copy()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            near = concept.shifted(ids, dx, dy)
            take = todo & (grown < 10) & (near >= 10)
            grown[take] = near[take]
        ids = grown
    ids[(ids == 1) | (ids == concept.DOOR_ID)] = 0
    return Image.fromarray(ids.astype("uint8"), "L")
