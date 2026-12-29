#!/usr/bin/python3
"""Build Phoenix, the capital of Breecia, from the approved concept
(create_phoenix_concept.py and its two sheets).

The outside is the concept at 1x, the size the people are drawn at: the spaceport in the
south-west where the Lasta lands beside the Breecian warship, the Grand Avenue over the
Great Bridge, through the trade square between the Bazaar and the Exchange and up to the
palace square; Gregorio's palace in the north, the Sport Arena in its old crater in the
north-west, the volcano and the obsidian quarry in the north-east, the lava field in the
east and the Lenovijan ghetto at its south end, behind the checkpoint bridge. The ground
(ash, paving, the squares, the lava channels and the bridges over them, the lava field,
the arena) is one backdrop image, with the glow of the lava and the falling ash drawn into
it. Every house, shack, special building and prop is a separate "phoenix_scenery" sprite,
sorted by its bottom edge like the actors, with its footprint cut out of the walk grid.

The separate areas of the levels sheet lie below the outside, each drawn at 1x and shown
at 2x, in the middle of its own 640 x 400 slot:
- the palace: the great hall, and the first floor (council room, balcony room with the
  balcony over the doors, Gregorio's study);
- under the arena: the tunnel, the changing rooms and the store;
- the Bazaar's stalls and its upper gallery;
- the Exchange's trading floor and its ring gallery;
- the warship's hold and its bridge;
- the President's Library, through a door in the great hall's east wall. It is not on the
  concept sheet: the user asked for a Breecian library after the sheet was drawn;
- the dinner (create_phoenix_dinner_concept.py): the portrait corridor from a second door in
  the great hall's east wall, the banquet hall, the kitchen, the pantry and the service yard.
  The banquet hall and the corridor are drawn at game size and shown at 1x (each area's
  "scale"); the rest are shown at 2x.
The connections of the levels sheet are pairs of markers: using one end puts the party at
the other end's "<name>_at" marker (PhoenixWorld.LINKS):
 1 palace_door / hall_door, 2 arena_tunnel / tunnel_door, 3 exchange_entrance /
 exchange_door, 4 bazaar_entrance / bazaar_door, 5 warship_ramp / hold_ramp,
 6 hall_stairs / upper_stairs, 8 arena_ramp / field_ramp, 9 bazaar_stairs /
 gallery_stairs, 10 exchange_stairs / ring_stairs, 11 hold_ladder / bridge_ladder,
 12 hall_library / library_door,
 13 shack_entrance / shack_door,
 dinner 1 hall_dinner / corridor_hall, dinner 2 corridor_banquet / banquet_door, dinner 3
 banquet_kitchen / kitchen_banquet, dinner 4 kitchen_pantry / pantry_door, dinner 5 kitchen_yard /
 yard_kitchen.
- the family's shack in the ghetto (create_phoenix_ghetto_concept.py, step 4 after Krpa),
  through the door of the last shack at the ghetto's far east end.
Connection 7 (the balcony door) is an open doorway inside the first floor's picture.
The arena's field is on the outside map but walled in by the stands, so it is its own
walkable region, reached only by the ramp from under the arena.

Changes from the concept for play:
- the people, the Lasta, the labels, the numbered circles and the parade line are left
  out; the world script (scripts/world/phoenix_world.gd) places the Lasta and the people,
  at the "crowd_", "square_guard_", "honour_guard_" and "checkpoint_" markers written
  here from the concept's own positions (only those on open ground);
- the dim ash sky is a CanvasModulate in the world script instead of a layer over the
  picture, so the rooms get the same light; the lava's glow is drawn into the ground;
- the Exchange's ring gallery has a smaller open well than on the sheet, so there is a
  ring of floor to walk round it;
- streets are walkable at least 24 px wide on the mask: a cell is open only if its centre
  and the points 2 px around it are, so a 16 px line leaves some 8 px necks where the
  8 px wide body cannot pass;
- for step 4 after Krpa (the ghetto sheet): a path along the west bank of the lava channel
  south of the checkpoint bridge, the cells of the ridge the MC raises across the channel
  (open here, blocked by the world script until it is raised), and the wall of names, the
  tent school and the family's shack on ground cleared of other shacks.

Walking is an 8-pixel grid in the "Walls" tile layer (1 = blocked). The build fails if a
point is more than 40 px from open ground, if a place to use is out of reach of where
the player stands, or if an area is not one walkable piece (unless --debug is given).

Also writes the people's sprites to assets/art/phoenix/: Malko, Gregorio and the two
soldier outfits from create_breecia_admins_concept.py (the whole 24 x 36 frame), and
Breecian citizens, Lenovijan refugees and a quarry worker (16 x 24).

The top of the volcano (create_phoenix_ky_summit.py) stands east of the school's rooms: the Oath
Terrace and the Robing Room under it, with the Oath Stair's foot drawn into the Phoenix Chapel. For
the fight on it (scripts/world/ky_summit.gd) it also writes maps/phoenix_summit.json (the terrace's
heights, the cells the lava takes at stages 2 and 3, the fallen mast's cells, the throat, the bell's
roll) and the stage overlays and props as assets/art/phoenix/summit_*.png.

Writes assets/art/phoenix/ and maps/phoenix*. With --debug it also writes the walk grid
over the map to /dev/shm/phoenix_walk.png and each room to /dev/shm/phoenix_<area>.png.
"""
from __future__ import annotations

from collections import deque
import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import create_breecia_admins_concept as admins
import create_gregorio_leader_concept as leader
import create_phoenix_dinner_cast_concept as cast
import create_phoenix_dinner_concept as dn
import create_phoenix_concept as c
import create_phoenix_council_concept as council
import create_phoenix_ghetto_concept as gc
import create_phoenix_ky_floors as kyf
import create_phoenix_ky_great_hall as kygh
import create_phoenix_ky_rooms as ky
import create_phoenix_ky_teachers as kyt
import create_phoenix_ky_dorms as kyd
import create_phoenix_ky_summit as kys

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets/art/phoenix"
MAPS = ROOT / "maps"
CELL = 8
SCALE = 2
OUT_W, OUT_H = c.W, c.H
SLOT_W, SLOT_H = 640, 400
ROWS = 8
# A fourth column east of the city's width holds rooms that would otherwise sit
# in rows 6 and 7: an actor's depth is z_index 100 + y, and Godot's z_index
# stops at 4096, so nobody can stand below y 3996.
# East of that column stand the three floors of the KinderYouth school round the
# crater (create_phoenix_ky_floors.py), each bigger than a slot, one above another.
# The teachers' floor is a hall and ten rooms, each its own area (create_phoenix_ky_teachers.py):
# the hall stands in the second floor's place, the rooms in two columns east of the floors.
# The great hall floor is a hall and ten rooms too (create_phoenix_ky_great_hall.py): the hall stands
# in the top floor's place, its rooms beside it and in a row below it (_great_hall_floor).
# The dormitory floor is a hall and ten rooms too (create_phoenix_ky_dorms.py): the hall stands in
# the bottom floor's place, its rooms beside it and in rows below it (_dorms_floor).
FLOORS_X = OUT_W + SLOT_W + 32
FLOOR_STEP = kyf.FLOOR_H * SCALE + 64
ROOMS_X = FLOORS_X + kyf.FLOOR_W * SCALE + 64
ROOM_COL = max(w for w, _h in kyt.SIZES.values()) * SCALE + 64
ROOM_ROW = max(h for _w, h in kyt.SIZES.values()) * SCALE + 64
# The school's rooms end here; the great hall floor's and the dormitory floor's rows of rooms wrap at it.
ROOMS_END = ROOMS_X + 2 * ROOM_COL
# East of the rooms, the top of the volcano (create_phoenix_ky_summit.py): the Oath Terrace, and the
# Robing Room below it (_summit). Both stand well above y 3996.
SUMMIT = kys.places()
SUMMIT_X = ROOMS_END + 64
SUMMIT_Y = 32
MAP_W = SUMMIT_X + max(p.img.width for p in SUMMIT.values()) * SCALE + 32
MAP_H = max(OUT_H + ROWS * SLOT_H, 32 + 3 * FLOOR_STEP)
W, H = MAP_W // CELL, MAP_H // CELL
RING = 6
# The narrowest a street is on the walk mask, in px (see the note on streets above).
STREET_OPEN = 24

PALACE_X, PALACE_BOTTOM = c.PALACE_AT
WARSHIP_X, WARSHIP_BOTTOM = 320, 1176
BAZAAR_X, BAZAAR_BOTTOM = c.BAZAAR_AT
EXCHANGE_X, EXCHANGE_BOTTOM = c.EXCHANGE_AT
# The arena's field, inside the stands: centre and radii.
FIELD = (c.ARENA[0], c.ARENA[1], c.ARENA[2] - 40, c.ARENA[3] - 36)
# The Lasta on the first pad (the Bavarin drawing, 165 x 84, the Otpornik one at 0.75).
LASTA_TOP_LEFT = (118, 1057)
LASTA_BLOCK = (136, 1126, 266, 1140)
# Step 4 after Krpa (create_phoenix_ghetto_concept.py, picks of 2026-11-25). The path along
# the west bank of the lava channel from the checkpoint bridge south to the crossing, and
# the ridge the MC raises across the channel there. Both are open on the walk grid; the
# world script blocks the ridge's cells until the MC has raised it (PhoenixGhetto.RIDGE_CELLS).
BANK_PATH = [(1158, 1076), (1164, 1160), (1170, 1240)]
RIDGE = [(1172, 1240), (1220, 1240)]
BANK_EDGE = 1150
# Ground cleared of shacks in the ghetto for the wall of names, the tent school and the
# family's shack: (x0, y0, x1, y1). The new buildings: (x, bottom).
CLEARINGS = [(1244, 1108, 1372, 1196), (1552, 1172, 1628, 1236), (1612, 1030, 1764, 1112), (1700, 1196, 1792, 1272), (1630, 1240, 1792, 1272)]
WALL_OF_NAMES = (1258, 1158)
TENT_SCHOOL = (1628, 1104)
FAMILY_SHACK = (1726, 1236)

# Points outside, in map pixels. Each connection has the place you use ("x") and the
# place you arrive at from the other end ("x_at").
OUTSIDE_POINTS = {
    "arrival": (210, 1184),  # first, so the outside's flood starts here
    "respawn": (210, 1184),
    "veki_post": (124, 1152),
    "lasta_door": (172, 1146),
    "malko_post": (262, 1192),
    "party_pad": (214, 1196),
    "palace_door": (900, 336), "palace_door_at": (900, 352),
    "arena_tunnel": (330, 450), "arena_tunnel_at": (330, 462),
    "exchange_entrance": (EXCHANGE_X + 110, EXCHANGE_BOTTOM + 4), "exchange_entrance_at": (EXCHANGE_X + 110, EXCHANGE_BOTTOM + 14),
    "bazaar_entrance": (736, BAZAAR_BOTTOM + 4), "bazaar_entrance_at": (736, BAZAAR_BOTTOM + 14),
    "warship_ramp": (WARSHIP_X + 124, WARSHIP_BOTTOM + 2), "warship_ramp_at": (WARSHIP_X + 124, WARSHIP_BOTTOM + 14),
    # places to look at
    "eternal_flame": (900, 420), "statue_w": (780, 418), "statue_e": (1020, 418),
    "great_bridge": (745, 884), "volcano": (1440, 300), "quarry": (1250, 330), "quarry_adit": (1300, 318), "quarry_adit_at": (1300, 330), "lava_pool": (1530, 600),
    "lava_channel": (560, 870), "warship": (WARSHIP_X + 200, WARSHIP_BOTTOM + 4), "soup_kitchen": (1486, 1204),
    "checkpoint": (1226, 1092), "tower": (226, 1020),
    # the parade: the route from the pad to the palace square, in order (PhoenixWorld.PARADE)
    "parade_0": (262, 1200), "parade_1": (300, 1244), "parade_2": (480, 1246), "parade_3": (636, 1240),
    "parade_4": (640, 1010), "parade_5": (690, 930), "parade_6": (745, 880), "parade_7": (790, 834),
    "parade_8": (900, 796), "parade_9": (900, 640), "parade_10": (900, 480), "parade_11": (900, 440),
    # where the party stops on the palace square, and where Malko stands to wave them in
    "square_party": (900, 446), "square_malko": (920, 360),
    # where the people walk once the parade is over (PhoenixWorld.WALKERS)
    "walk_trade_w": (820, 800), "walk_trade_e": (1000, 800), "walk_trade_s": (900, 824),
    "walk_avenue_n": (900, 520), "walk_avenue_m": (900, 700), "walk_square_w": (780, 440), "walk_square_e": (1020, 440),
    "walk_old_w": (200, 712), "walk_old_e": (520, 724), "walk_arena": (420, 520), "walk_lower_w": (860, 1100),
    "walk_lower_e": (1050, 1060), "walk_lower_s": (1000, 960), "walk_port_w": (120, 1240), "walk_port_e": (560, 1250),
    "walk_quarry": (1240, 380), "walk_palace_lane": (1060, 472),
    "walk_ghetto_w": (1330, 1096), "walk_ghetto_m": (1480, 1110), "walk_ghetto_e": (1700, 1124), "walk_ghetto_s": (1440, 1240),
    # step 4: the crossing, the wall of names, the tent school, the family's shack
    "ridge_west": (1166, 1240), "ridge_east": (1226, 1240), "bank_path": (1160, 1120),
    "wall_of_names": (1306, 1170), "tent_school": (1688, 1118),
    "shack_entrance": (FAMILY_SHACK[0] + 10, FAMILY_SHACK[1] + 4), "shack_entrance_at": (FAMILY_SHACK[0] + 10, FAMILY_SHACK[1] + 16),
}
# The arena's field: its own region (the first point starts its flood).
FIELD_POINTS = {
    "field_ramp_at": (FIELD[0], FIELD[1] + FIELD[3] - 16),
    "field_ramp": (FIELD[0], FIELD[1] + FIELD[3] - 6),
    "field_centre": (FIELD[0], FIELD[1]),
}
# Points that are places to stand, and so are moved to the nearest open cell.
# Points where the world script puts people (seats, the stage, the doors): kept where they
# are drawn, without a check that they are in reach of open ground.
# The summit's anchors (props, the ship, the pulpit, the throat; create_phoenix_ky_summit.py WIRING) are
# among them: they stand off the walk mask on purpose.
PEOPLE_PREFIXES = ("family_", "seat_", "musician_", "banquet_guard_", "servant_", "dinner_", "kitchen_cook", "kitchen_servant",
                   "ks_throat", "ks_ship", "ks_pulpit", "ks_gregorio", "ks_fire", "ks_bell", "ks_mast_", "ks_stone_",
                   "ks_notch", "ksh_robing", "ksr_robing", "ksr_up", "ks_hatch", "ks_stair", "cn_seat_", "cn_zuckrov")
STAND_PREFIXES = ("ks_party_", "ks_malko", "ks_bojko", "ks_stipki", "ks_kids_knoll", "ks_ramp", "ks_ladder_",
                  "ks_olgra", "ks_wait_", "ks_aside_", "ks_notch_land", "ks_crown_", "ks_ring_", "ksr_kids", "ksr_guard_", "walk_", "arrival", "respawn", "veki_post", "malko_post", "party_pad", "parade_", "square_",
                  "crowd_", "honour_guard_", "checkpoint_", "hall_", "upper_", "field_centre", "keeper_",
                  "bridge_party", "bridge_malko", "bridge_crew_", "ridge_", "bank_path", "ghetto_")


def boxes(*b):
    return list(b)


def tbl_boxes(x, y, w=12, h=8):
    """A table and its four chairs, as create_phoenix_concept.tbl draws them."""
    return [(x, y, x + w, y + h)] + [(cx, cy, cx + 3, cy + 3) for cx, cy in
                                     ((x - 4, y + 2), (x + w + 1, y + 2), (x + w // 2 - 1, y - 4), (x + w // 2 - 1, y + h + 1))]


def exchange_ring_play():
    """The Exchange's ring gallery with a smaller open well than the sheet's, so a ring of
    floor goes round it."""
    img, d = c.room(120, 90, "red")
    d.ellipse((26, 22, 94, 78), fill=(48, 40, 48), outline=c.INK)
    d.ellipse((34, 30, 86, 70), fill=c.OBSIDIAN)
    d.ellipse((50, 42, 70, 58), fill=c.WHITE)
    d.ellipse((55, 46, 65, 54), fill=c.FLAG)
    d.arc((26, 22, 94, 78), 0, 360, fill=c.WHITE, width=2)
    for (x, y) in ((14, 14), (100, 14), (100, 74)):
        d.rectangle((x - 4, y - 4, x + 8, y + 6), fill=c.WOOD, outline=c.INK)
    c.stairs(d, (4, 60, 16, 84), down=True)
    return img, [], "EXCHANGE: RING GALLERY"


def great_hall_play():
    """The great hall with a door in the east wall, into the President's Library."""
    img = c.great_hall()[0]
    great_hall_dinner_door(img)
    d = ImageDraw.Draw(img)
    d.rectangle((144, 58, 149, 73), fill=c.DOOR, outline=c.INK)
    d.rectangle((143, 56, 149, 57), fill=c.OBSIDIAN)
    return img, [], "PALACE GROUND FLOOR: GREAT HALL"


def library():
    """The President's Library, beside the great hall: shelves along the walls, Gregorio's
    portrait on a stand, the founding declaration in a glass case, reading tables and a
    bust of the President."""
    img, d = c.room(150, 90, "red")
    rng = random.Random(41)
    spines = [c.FLAG, c.FLAG_D, c.WHITE_D, c.WOOD_LIGHT, c.OBS_SHEEN, c.REDS[3], c.CREAM]
    for x0, x1 in ((6, 56), (94, 144)):  # shelves along the north wall
        d.rectangle((x0, 8, x1, 16), fill=c.WOOD_DARK, outline=c.INK)
        for row in (9, 13):
            x = x0 + 1
            while x < x1 - 1:
                w = rng.choice((1, 1, 2))
                d.rectangle((x, row, x + w - 1, row + 2), fill=rng.choice(spines))
                x += w
    for y0 in (26, 46):  # and down the east wall
        d.rectangle((136, y0, 144, y0 + 14), fill=c.WOOD_DARK, outline=c.INK)
        for y in range(y0 + 1, y0 + 13, 2):
            d.line((137, y, 143, y), fill=rng.choice(spines))
    # Gregorio's portrait on a stand, under two banners
    for x in (57, 88):
        c.banner(d, x, 8, 12)
    d.rectangle((64, 8, 86, 22), fill=c.WOOD, outline=c.INK)
    d.rectangle((66, 9, 84, 20), fill=c.OBS_MID)
    d.ellipse((71, 10, 79, 17), fill=(214, 170, 140), outline=c.INK)   # the face
    d.rectangle((70, 16, 80, 20), fill=c.FLAG)                          # the red coat
    d.line((68, 23, 66, 25), fill=c.WOOD_DARK)
    d.line((82, 23, 84, 25), fill=c.WOOD_DARK)
    # the founding declaration in a glass case on a red cloth
    c.rug(d, (60, 38, 90, 58))
    d.rectangle((66, 42, 84, 52), fill=c.GLASS, outline=c.INK)
    d.rectangle((68, 44, 82, 50), fill=c.CREAM)
    for y in (45, 47, 49):
        d.line((70, y, 80, y), fill=c.WOOD_DARK)
    d.point((81, 49), fill=c.FLAG)
    # reading tables, a lamp on each
    for x in (24, 106):
        c.tbl(d, x, 64, 18, 8)
        d.ellipse((x + 7, 65, x + 11, 69), fill=c.GLOW, outline=c.INK)
    # the bust of the President on a plinth
    d.rectangle((118, 40, 128, 50), fill=c.WHITE_D, outline=c.INK)
    d.ellipse((120, 33, 126, 40), fill=c.WHITE, outline=c.INK)
    d.rectangle((119, 39, 127, 42), fill=c.WHITE, outline=c.INK)
    # the librarian's desk by the door
    d.rectangle((10, 24, 30, 31), fill=c.WOOD, outline=c.INK)
    d.rectangle((14, 25, 20, 28), fill=c.CREAM)
    # the door back to the great hall, in the west wall
    d.rectangle((0, 38, 5, 53), fill=c.DOOR, outline=c.INK)
    d.rectangle((0, 36, 6, 37), fill=c.OBSIDIAN)
    return img, [], "PALACE: THE PRESIDENT'S LIBRARY"



def great_hall_dinner_door(img):
    """The door in the great hall's east wall, by the north braziers, into the portrait corridor."""
    d = ImageDraw.Draw(img)
    d.rectangle((144, 15, 149, 30), fill=c.DOOR, outline=c.INK)
    d.rectangle((143, 13, 149, 14), fill=c.OBSIDIAN)


def banquet_hall():
    """The banquet hall of the dinner concept (create_phoenix_dinner_concept.py) without its
    people: the U-shaped table, the checked dance floor, the musicians' stage in the round bay,
    the braziers and the lights. Drawn at game size, so it is shown at 1x."""
    mask = dn.hall_mask()
    img = dn.floor_layer(mask)
    dn.walls(img, mask)
    dn.dance_floor(img)
    dn.draw_furniture(img)
    sprites = []
    dn.wall_features(img, sprites)
    for _feet, sprite, x, top in sprites:
        img.alpha_composite(sprite, (x, top))
    for (x, y) in [(xy[0], xy[1]) for xy in dn.SEATS.values()]:
        if (x, y) != dn.SEATS["GENERAL"]:
            img.alpha_composite(dn.high_chair(), (x - 9, y - 18))
    img.alpha_composite(dn.high_chair(True), (174 - 13, 54 - 22))
    glow = [(x, y, 22, 50) for x, y in ((24, 34), (276, 38), (28, 176), (254, 114))]
    glow += [(120, 48, 40, 34), (150, 48, 40, 34), (180, 48, 40, 34), (66, 110, 30, 28), (234, 110, 30, 28)]
    glow += [(x, 14, 14, 50) for x in (33, 69, 113, 193)]
    dn.light_layer(img, glow)
    return img, [], "PALACE: THE BANQUET HALL"


def portrait_corridor():
    """The portrait corridor from the great hall to the banquet hall: east from the great hall's
    door, then south to the banquet hall's door. Portraits of Breecian worthies on the walls, a
    red runner down the middle. Drawn at game size, shown at 1x."""
    w, h = 220, 150
    img, d = c.room(w, h, "red")
    dark = (30, 24, 32)
    d.rectangle((0, 0, w - 1, h - 1), fill=dark)
    floor = (14, 24, 206, 62), (166, 24, 206, 140)
    r = random.Random(77)
    for box in floor:
        d.rectangle(box, fill=(118, 76, 70))
        for y in range(box[1], box[3], 8):
            for x in range(box[0] - (y % 16) // 2, box[2], 16):
                d.rectangle((max(box[0], x), y, min(box[2], x + 14), min(box[3], y + 6)),
                            fill=dn.shade(c.REDS[3], r.choice((-34, -26, -18))))
    d.rectangle((14, 8, 206, 24), fill=c.REDS[1], outline=c.INK)               # the north wall
    d.rectangle((14, 40, 200, 44), fill=dn.RUNNER)                             # the runner east...
    d.rectangle((182, 40, 190, 140), fill=dn.RUNNER)                           # ...and south
    for x in range(30, 200, 26):                                               # portraits on the north wall
        d.rectangle((x, 10, x + 12, 22), fill=c.WOOD, outline=c.INK)
        d.rectangle((x + 2, 12, x + 10, 20), fill=r.choice((c.OBS_MID, (70, 60, 80), (90, 70, 60))))
        d.ellipse((x + 4, 13, x + 8, 17), fill=(214, 170, 140))
        d.rectangle((x + 3, 18, x + 9, 20), fill=r.choice((c.FLAG, c.WHITE_D, c.OBSIDIAN)))
    for y in range(70, 136, 22):                                               # and down the east wall
        d.rectangle((206, y, 212, y + 12), fill=c.WOOD, outline=c.INK)
        d.point((209, y + 5), fill=(214, 170, 140))
    for x, y in ((174, 96), (174, 126)):                                       # pedestals with vases
        dn.pedestal(d, x, y)
    dn.plant(d, 22, 60)
    dn.plant(d, 202, 66)
    d.line((14, 62, 166, 62), fill=c.INK)
    d.line((14, 24, 14, 62), fill=c.INK)
    d.line((206, 24, 206, 140), fill=c.INK)
    d.line((166, 62, 166, 140), fill=c.INK)
    d.rectangle((4, 32, 14, 54), fill=c.DOOR, outline=c.INK)                   # west door, to the great hall
    d.rectangle((174, 140, 198, 148), fill=c.DOOR, outline=c.INK)              # south door, to the banquet hall
    return img, [], "PALACE: PORTRAIT CORRIDOR"


def palace_kitchen():
    """The kitchen of the dinner concept without its cook and servants (the world places them)."""
    blank = lambda *_a, **_k: Image.new("RGBA", (16, 24), (0, 0, 0, 0))
    real = dn.cook, dn.servant
    dn.cook, dn.servant = blank, blank
    try:
        img, _doors = dn.kitchen()
    finally:
        dn.cook, dn.servant = real
    return img, [], "PALACE: KITCHEN"


def palace_pantry():
    img, _doors = dn.pantry()
    d = ImageDraw.Draw(img)
    d.rectangle((53, 11, 55, 21), fill=c.DOOR)                                  # the door to the kitchen, above the wine rack
    return img, [], "PALACE: PANTRY"


def service_yard():
    """The kitchen's service yard: grey paving, a supply cart, crates and sacks, a gate."""
    img, d = c.room(70, 52, "red")
    d.rectangle((0, 0, 69, 51), fill=(96, 92, 100))
    for x in range(4, 68, 8):
        d.line((x, 2, x, 49), fill=(82, 78, 88))
    d.rectangle((0, 0, 69, 6), fill=c.REDS[2])
    d.ellipse((16, 12, 40, 28), fill=c.WOOD, outline=c.INK)                    # the cart
    d.rectangle((20, 14, 36, 24), fill=c.WOOD_LIGHT, outline=c.INK)
    for x in (22, 28):
        d.ellipse((x, 15, x + 5, 19), fill=(196, 176, 130), outline=c.INK)
    d.ellipse((14, 24, 22, 32), fill=c.INK)
    d.ellipse((34, 24, 42, 32), fill=c.INK)
    for x, y in ((50, 30), (58, 30), (54, 22)):                                # crates
        d.rectangle((x, y, x + 8, y + 8), fill=c.WOOD_LIGHT, outline=c.INK)
        d.line((x, y, x + 8, y + 8), fill=c.WOOD)
    d.rectangle((28, 46, 46, 51), fill=c.STEEL_DARK, outline=c.INK)            # the gate, shut
    d.rectangle((0, 0, 69, 51), outline=c.INK, width=2)
    d.rectangle((0, 18, 2, 32), fill=c.DOOR)                                   # door 5, to the kitchen
    return img, [], "PALACE: SERVICE YARD"


def family_shack_room():
    """The student's family's shack from the ghetto sheet, without the people (the world
    places the mother and the sister)."""
    real = gc.put
    gc.put = lambda *_a, **_k: None
    try:
        img = gc.family_shack()
    finally:
        gc.put = real
    return img, [], "GHETTO: THE FAMILY'S SHACK"


# The separate areas: what draws each (at 1x), its slot (column, row) below the outside,
# the open floor (x0, y0, x1, y1), what blocks it, and its points, all at 1x from the
# area's top left. The first point is where the area's flood starts.
AREAS = {
    "great_hall": dict(draw=great_hall_play, slot=(0, 0), walk=[(3, 9, 146, 86)],
                       blocked=[(x - 3, y - 3, x + 3, y + 3) for y in (22, 44, 66) for x in (40, 110)]
                       + [(62, 8, 88, 16), (9, 44, 15, 50), (135, 44, 141, 50), (4, 50, 26, 80)],
                       points={"hall_door_at": (75, 78), "hall_door": (75, 87), "hall_stairs": (15, 66), "hall_stairs_at": (32, 66),
                               "hall_gregorio": (75, 22), "hall_malko": (54, 40), "hall_olgra": (96, 40), "hall_party": (75, 54), "throne": (75, 18),
                               "hall_library": (143, 66), "hall_library_at": (128, 66),
                               "hall_dinner": (143, 22), "hall_dinner_at": (128, 22)}),
    "palace_upper": dict(draw=c.palace_upper, slot=(1, 0), walk=[(3, 9, 146, 86)],
                         blocked=[(54, 8, 56, 35), (54, 47, 56, 70), (94, 8, 96, 35), (94, 47, 96, 70),
                                  (38, 68, 67, 72), (83, 68, 112, 72), (38, 72, 40, 88), (110, 72, 112, 88),
                                  (10, 20, 44, 40), (6, 46, 42, 54), (104, 20, 132, 30), (134, 10, 144, 40), (120, 52, 134, 62), (4, 64, 26, 86)],
                         points={"upper_stairs_at": (34, 76), "upper_stairs": (15, 76), "balcony": (75, 84), "council_table": (28, 44),
                                 "front_map": (26, 64), "study_desk": (118, 34), "strongbox": (127, 66), "upper_gregorio": (75, 30),
                                "upper_malko": (59, 33), "upper_bojko": (46, 36), "upper_olgra": (91, 33),
                                "upper_stipki": (104, 36), "upper_mc": (75, 60)}),
    "under_arena": dict(draw=c.under_arena, slot=(0, 1), walk=[(3, 9, 146, 66)],
                        blocked=[b for x0 in (6, 52, 98) for b in ((x0, 8, x0 + 1, 26), (x0 + 39, 8, x0 + 40, 26), (x0, 24, x0 + 15, 26),
                                                                    (x0 + 27, 24, x0 + 40, 26), (x0 + 3, 9, x0 + 38, 14))]
                        + [(10, 18, 42, 21), (56, 18, 88, 21), (120, 48, 146, 66)],
                        points={"tunnel_door_at": (14, 36), "tunnel_door": (5, 36), "arena_ramp": (133, 57), "arena_ramp_at": (112, 56),
                                "lockers": (26, 16), "kit_store": (118, 18), "cell_mc": (118, 19)}),
    "bazaar_ground": dict(draw=c.bazaar_ground, slot=(1, 1), walk=[(3, 9, 146, 56)],
                          blocked=[(x, y - 3, x + 14, y + 8) for y in (14, 34) for x in range(8, 112, 20)] + [(132, 10, 146, 30)],
                          points={"bazaar_door_at": (60, 50), "bazaar_door": (60, 57), "bazaar_stairs": (139, 20), "bazaar_stairs_at": (139, 38),
                                  "keeper_food": (34, 27), "keeper_cloth": (94, 27), "bazaar_stalls": (54, 18)}),
    "bazaar_gallery": dict(draw=c.bazaar_gallery, slot=(0, 2), walk=[(3, 9, 146, 56)],
                           blocked=[(20, 26, 116, 44), (60, 9, 100, 14), (132, 10, 146, 30)] + tbl_boxes(8, 48, 10, 6) + tbl_boxes(32, 48, 10, 6),
                           points={"gallery_stairs_at": (139, 38), "gallery_stairs": (139, 20), "gallery_rail": (72, 46), "cloth_bales": (80, 18)}),
    "exchange_floor": dict(draw=c.exchange_floor, slot=(1, 2), walk=[(3, 9, 116, 86)],
                           blocked=[(10, 8, 110, 14), (4, 60, 16, 84)]
                           + [(60 + math.cos(math.radians(a)) * 34 - 3, 50 + math.sin(math.radians(a)) * 26 - 2,
                               60 + math.cos(math.radians(a)) * 34 + 3, 50 + math.sin(math.radians(a)) * 26 + 2) for a in range(0, 360, 30)],
                           points={"exchange_door_at": (60, 80), "exchange_door": (60, 87), "exchange_stairs": (10, 72), "exchange_stairs_at": (24, 72),
                                   "price_boards": (60, 18), "seal": (60, 50)}),
    "exchange_ring": dict(draw=exchange_ring_play, slot=(0, 3), walk=[(3, 9, 116, 86)],
                          blocked=[(26, 22, 94, 78), (10, 10, 22, 20), (96, 10, 108, 20), (96, 70, 108, 80), (4, 60, 16, 84)],
                          points={"ring_stairs_at": (22, 70), "ring_stairs": (10, 72), "ring_rail": (60, 84)}),
    "warship_hold": dict(draw=c.warship_hold, slot=(1, 3), walk=[(3, 9, 156, 56)],
                         blocked=[(10, 12, 88, 36), (100, 12, 141, 40), (145, 10, 152, 50)],
                         points={"hold_ramp_at": (78, 44), "hold_ramp": (78, 55), "hold_ladder": (149, 44), "hold_ladder_at": (138, 48),
                                 "landing_craft": (118, 44), "crates": (48, 40)}),
    "warship_bridge": dict(draw=c.warship_bridge, slot=(0, 4), walk=[(3, 9, 156, 56)],
                           blocked=[(10, 9, 150, 18), (70, 34, 90, 50), (145, 30, 152, 54)] + [(x, 22, x + 14, 28) for x in range(20, 140, 24)],
                           points={"bridge_ladder_at": (138, 46), "bridge_ladder": (149, 44), "bridge_window": (60, 21), "captain_chair": (80, 52),
                                   # the greeting: the party by the ladder, Malko by the window, three of the crew at the consoles
                                   "bridge_party": (116, 46), "bridge_malko": (58, 42), "bridge_crew_0": (27, 32),
                                   "bridge_crew_1": (99, 32), "bridge_crew_2": (123, 32)}),
    "library": dict(draw=library, slot=(1, 4), walk=[(3, 9, 146, 86)],
                    blocked=[(6, 8, 56, 17), (94, 8, 144, 17), (136, 26, 144, 60), (64, 8, 86, 25), (66, 42, 84, 52),
                             (118, 33, 128, 50), (10, 24, 30, 31)] + tbl_boxes(24, 64, 18, 8) + tbl_boxes(106, 64, 18, 8),
                    points={"library_door_at": (14, 46), "library_door": (4, 46), "library_shelves": (30, 20),
                            "library_shelves_e": (118, 20), "library_desk": (20, 34), "library_portrait": (75, 28),
                            "founding_case": (75, 56), "library_bust": (123, 54)}),
    # The dinner (create_phoenix_dinner_concept.py): the portrait corridor from the great hall's
    # east door, the banquet hall, and the kitchen with its pantry and service yard. The banquet
    # hall and the corridor are drawn at game size (scale 1).
    "banquet_hall": dict(draw=banquet_hall, slot=(0, 5), scale=1, walk=[(18, 30, 282, 184), (6, 150, 20, 170)],
                         # the tables, the sideboard, the pedestals and the stage; the chairs are left
                         # open, since the people sitting on them block the way
                         blocked=[(64, 40, 236, 56), (58, 54, 74, 160), (226, 54, 242, 160),
                                  (16, 58, 28, 104), (267, 48, 277, 58), (265, 84, 279, 98), (258, 132, 304, 184)]
                         + [(x - 4, y - 10, x + 4, y) for x, y in ((20, 140), (300, 40), (20, 186), (40, 36), (236, 186))]
                         + [(x - 5, y - 5, x + 5, y + 5) for x, y in ((24, 34), (276, 38), (28, 176), (254, 114))],
                         points={"banquet_door_at": (22, 160), "banquet_door": (6, 160),
                                 "banquet_kitchen": (238, 28), "banquet_kitchen_at": (246, 36),
                                 "seat_opto": (106, 54), "seat_mc": (128, 54), "seat_gregorio": (150, 54), "seat_general": (174, 53),
                                 "seat_stipki": (198, 54), "seat_donat": (88, 88), "seat_veki": (88, 114), "seat_treasury": (46, 88),
                                 "seat_bojko": (46, 114), "seat_malko": (212, 88), "seat_olgra": (212, 114), "seat_interior": (254, 88),
                                 "dinner_dance": (150, 132), "dinner_soldier_stop": (150, 66),
                                 "musician_0": (268, 150), "musician_1": (282, 172), "musician_2": (296, 146),
                                 "banquet_guard_0": (28, 150), "banquet_guard_1": (30, 182), "banquet_guard_2": (254, 36), "banquet_guard_3": (222, 34),
                                 "servant_0": (252, 62), "servant_1": (262, 120), "banquet_roast": (22, 70)}),
    "portrait_corridor": dict(draw=portrait_corridor, slot=(1, 5), scale=1, walk=[(18, 28, 204, 60), (170, 28, 204, 138)],
                              blocked=[(169, 82, 180, 97), (169, 112, 180, 127), (16, 48, 28, 61), (196, 54, 208, 67)],
                              points={"corridor_hall_at": (30, 44), "corridor_hall": (8, 44),
                                      "corridor_banquet": (186, 146), "corridor_banquet_at": (186, 128),
                                      "corridor_portraits": (90, 30)}),
    "palace_kitchen": dict(draw=palace_kitchen, slot=(0, 6), walk=[(3, 24, 126, 96)],
                           blocked=[(29, 39, 101, 55), (5, 61, 26, 79), (107, 65, 121, 88), (55, 69, 85, 81)],
                           points={"kitchen_banquet_at": (64, 88), "kitchen_banquet": (64, 97),
                                   "kitchen_pantry": (3, 47), "kitchen_pantry_at": (12, 47),
                                   "kitchen_yard": (127, 44), "kitchen_yard_at": (118, 44),
                                   "kitchen_cook": (20, 32), "kitchen_servant": (70, 62), "kitchen_hearth": (24, 24), "kitchen_range": (68, 24)}),
    "palace_pantry": dict(draw=palace_pantry, slot=(1, 6), walk=[(3, 11, 53, 47)],
                          blocked=[(37, 21, 55, 47), (5, 33, 25, 45)],
                          points={"pantry_door_at": (46, 16), "pantry_door": (53, 16), "pantry_hams": (22, 20), "pantry_wine": (46, 34)}),
    "service_yard": dict(draw=service_yard, slot=(0, 7), walk=[(3, 8, 67, 48)],
                         blocked=[(13, 11, 43, 33), (49, 21, 67, 39)],
                         points={"yard_kitchen_at": (8, 25), "yard_kitchen": (1, 25), "yard_cart": (28, 30),
                                 "yard_crates": (56, 30), "yard_gate": (37, 47)}),
    "family_shack": dict(draw=family_shack_room, slot=(2, 0), walk=[(4, 16, 196, 106)],
                         blocked=[(8, 58, 62, 82), (88, 78, 132, 98), (148, 16, 188, 42), (38, 28, 62, 42)],
                         points={"shack_door_at": (106, 102), "shack_door": (106, 107), "shack_cot": (110, 100),
                                 "shack_drawing": (100, 44), "shack_stove": (168, 46),
                                 "family_mother": (66, 56), "family_sister": (82, 58)}),
    # The KinderYouth school under the volcano (create_phoenix_ky_volcano_concept.py, approved
    # 2026-11-27): the quarry adit, the lava tube, the drill yard, the dormitories, the hall and
    # Opto's room, in the third column.
    "volcano_adit": dict(draw=ky.volcano_adit, slot=(2, 1), walk=[(3, 14, 216, 48)],
                         blocked=[(92, 12, 112, 26), (40, 12, 54, 21), (150, 40, 162, 48)]
                         + [b for x in range(10, 216, 26) for b in ((x, 16, x + 3, 21), (x, 45, x + 3, 48))],
                         points={"adit_out_at": (14, 34), "adit_out": (3, 34), "adit_tube": (217, 34), "adit_tube_at": (204, 34),
                                 "adit_cart": (102, 28), "adit_picks": (47, 24)}),
    "lava_tube": dict(draw=ky.lava_tube, slot=(2, 2), walk=[(3, 10, 236, 52), (3, 86, 236, 130), (208, 50, 224, 88)],
                      blocked=[(x - 7, y - 6, x + 7, y + 6) for x, y in ((44, 100), (98, 112), (150, 98), (176, 118), (60, 24), (120, 34), (172, 22))],
                      points={"tube_adit_at": (12, 112), "tube_adit": (3, 112), "tube_store": (3, 26), "tube_store_at": (14, 26),
                              "tube_bridge": (216, 70)}),
    "ky_yard": dict(draw=ky.ky_yard, slot=(2, 3), walk=[(5, 11, 235, 143)],
                    blocked=[(114, 66, 126, 78), (30, 14, 50, 28), (186, 14, 206, 28)],
                    points={"kyard_store_at": (226, 126), "kyard_store": (237, 126), "kyard_dorms": (3, 48), "kyard_dorms_at": (14, 48),
                            "kyard_hall": (120, 11), "kyard_hall_at": (120, 22), "kyard_gate": (75, 144), "kyard_flag": (120, 80)}),
}


def _teachers_floor():
    """The teachers' hall in the second floor's place and its ten rooms east of the floors, two to a row."""
    places = kyt.places()
    out = {}
    for k, (name, place) in enumerate(places.items()):
        if name == "ky_classes":
            at = (FLOORS_X, 32 + FLOOR_STEP)
        else:
            col, row = (k - 1) % 2, (k - 1) // 2
            at = (ROOMS_X + col * ROOM_COL, 32 + FLOOR_STEP + row * ROOM_ROW)
        out[name] = dict(draw=lambda place=place: (place.img, [], place.title), at=at, walk_mask=place.mask,
                         walk=[], blocked=[], points=place.points)
    return out


AREAS.update(_teachers_floor())


def _great_hall_floor():
    """The great hall in the top floor's place; its rooms (Opto's room among them) beside it in rows
    as wide as the map, then in a row below it, all above the teachers' floor's row."""
    places = kygh.places()
    hall = places["ky_hall"]
    hall_at = (FLOORS_X, 32)
    hall_bottom = hall_at[1] + hall.img.height * SCALE
    out = {"ky_hall": dict(draw=lambda: (hall.img, [], hall.title), at=hall_at, walk_mask=hall.mask,
                           walk=[], blocked=[], points=hall.points)}
    beside_x = FLOORS_X + hall.img.width * SCALE + 64
    x, y, row_h, beside = beside_x, hall_at[1], 0, True
    for name, place in places.items():
        if name == "ky_hall":
            continue
        if name == "ky_gh_chapel":
            kys.oath_stair(place)           # the flight up to the summit (create_phoenix_ky_summit.py)
        w, h = place.img.width * SCALE, place.img.height * SCALE
        if x + w > ROOMS_END:
            x, y, row_h = beside_x if beside else FLOORS_X, y + row_h + 64, 0
        if beside and y + h > hall_bottom:
            beside = False
            x, y, row_h = FLOORS_X, max(hall_bottom, y) + 64, 0
        assert y + h <= 32 + FLOOR_STEP - 64, f"{name} would reach the teachers' floor's row"
        out[name] = dict(draw=lambda place=place: (place.img, [], place.title), at=(x, y), walk_mask=place.mask,
                         walk=[], blocked=[], points=place.points)
        x += w + 64
        row_h = max(row_h, h)
    return out


AREAS.update(_great_hall_floor())


def _dorms_floor():
    """The dormitory hall in the bottom floor's place; its rooms beside it, as far as the teachers' rooms'
    columns, then in rows below it, as wide as the map. Nobody may stand below y 3996 (see above)."""
    places = kyd.places()
    hall = places["ky_dorms"]
    hall_at = (FLOORS_X, 32 + 2 * FLOOR_STEP)
    hall_bottom = hall_at[1] + hall.img.height * SCALE
    out = {"ky_dorms": dict(draw=lambda: (hall.img, [], hall.title), at=hall_at, walk_mask=hall.mask,
                            walk=[], blocked=[], points=hall.points)}
    beside_x = FLOORS_X + hall.img.width * SCALE + 64
    x, y, row_h, beside = beside_x, hall_at[1], 0, True
    for name, place in places.items():
        if name == "ky_dorms":
            continue
        w, h = place.img.width * SCALE, place.img.height * SCALE
        if beside and (x + w > ROOMS_X - 64 or y + h > hall_bottom):
            beside = False
            x, y, row_h = FLOORS_X, max(hall_bottom, y) + 64, 0
        if not beside and x + w > ROOMS_END:
            x, y, row_h = FLOORS_X, y + row_h + 64, 0
        assert y + h < 3996, f"{name} would stand below y 3996"
        out[name] = dict(draw=lambda place=place: (place.img, [], place.title), at=(x, y), walk_mask=place.mask,
                         walk=[], blocked=[], points=place.points)
        if beside:
            y += h + 64
        else:
            x += w + 64
            row_h = max(row_h, h)
    return out


AREAS.update(_dorms_floor())


def _summit():
    """The Oath Terrace east of the school's rooms, the Robing Room below it. The terrace's map mask is
    stage 1's with the fallen mast's bridge added: KySummit shuts the mast's cells until the mast falls,
    and the lava's cells at stages 2 and 3 (summit_data). Its walk mask has three patches joined only
    by links (the terrace, the knoll's top by the hatch, the Quarry Ledge by the ladder), so each is
    flooded from its own point ("starts")."""
    terrace, robing = SUMMIT["ky_summit"], SUMMIT["ky_summit_robing"]
    mask = Image.fromarray(np.maximum(np.asarray(terrace.mask), np.asarray(terrace.props["mast_fallen"].walk)))
    top = (SUMMIT_X, SUMMIT_Y)
    below = (SUMMIT_X, SUMMIT_Y + terrace.img.height * SCALE + 64)
    return {
        "ky_summit": dict(draw=lambda: (terrace.img, [], terrace.title), at=top, walk_mask=mask, walk=[], blocked=[],
                          points=terrace.points, starts=["ks_hatch_at", "ks_kids_knoll", "ks_ladder_low"]),
        "ky_summit_robing": dict(draw=lambda: (robing.img, [], robing.title), at=below, walk_mask=robing.mask,
                                 walk=[], blocked=[], points=robing.points),
    }


AREAS.update(_summit())


def _council_chamber():
    """The council chamber of the council sheet (create_phoenix_council_concept.py, approved
    2026-12-13): the main chamber and its bays, the 13-place table, Gregorio's empty chair, the
    map of Breecia, the Istrator armour and the stairs down to the great hall. Drawn at game size
    and shown at 1x. The world places the people at the "cn_seat_<id>" points."""
    img, _seats = council.build_room(None, people=False)
    mask = council.room_mask()
    d = ImageDraw.Draw(mask)
    for box in COUNCIL_BLOCKED:
        d.rectangle(box, fill=0)
    return img, mask


# What blocks the council chamber's floor: the table (its north edge left open for the people on
# the north side), Gregorio's chair, the map table and the map, the armour, the candle shelf and the
# cold brazier, the side table, the pot plants and the stairs themselves.
COUNCIL_BLOCKED = [(80, 87, 234, 110), (64, 86, 82, 100), (10, 82, 36, 116), (4, 58, 42, 86), (53, 14, 79, 50),
                   (270, 76, 287, 126), (251, 92, 262, 108), (78, 148, 114, 170), (184, 160, 224, 196)]
COUNCIL_BLOCKED += [(x - 4, y - 3, x + 4, y + 5) for x, y in ((50, 60), (252, 60), (50, 140), (234, 146), (124, 50), (194, 50))]
COUNCIL_IMG, COUNCIL_MASK = _council_chamber()
AREAS["council_chamber"] = dict(
    draw=lambda: (COUNCIL_IMG, [], "PALACE: THE COUNCIL CHAMBER"), slot=(2, 4), scale=1, walk_mask=COUNCIL_MASK,
    walk=[], blocked=[],
    points={"cn_stairs_at": (204, 146), "cn_stairs": (204, 160),
            **{"cn_seat_" + name.lower(): (x, y) for name, (x, y, _n) in council.seat_layout().items()},
            "cn_zuckrov": council.ZUCK, "cn_map": (24, 90), "cn_armour": (66, 52), "cn_empty_chair": (74, 101),
            "cn_food": (96, 172), "cn_brazier": (253, 110), "cn_balcony": (158, 18)})


def summit_data(walk):
    """Writes what KySummit reads: maps/phoenix_summit.json (create_phoenix_ky_summit.runtime_data) and
    the stage overlays and props as pictures (1x; the game draws them at SCALE)."""
    terrace = SUMMIT["ky_summit"]
    info = AREAS["ky_summit"]
    data = kys.runtime_data(terrace, info["origin"], SCALE, CELL, lambda col, row: 0 <= row < H and 0 <= col < W and walk[row][col])
    data["origin"] = list(info["origin"])
    data["scale"] = SCALE
    for stage, st in terrace.stages.items():
        st.overlay.save(ASSETS / f"summit_stage{stage}.png")
    data["props"] = {}
    for name, prop in terrace.props.items():
        prop.img.save(ASSETS / f"summit_{name}.png")
        data["props"][name] = {"art": f"summit_{name}.png", "foot": list(prop.foot)}
    (MAPS / "phoenix_summit.json").write_text(json.dumps(data, separators=(",", ":")) + "\n")


def footprint(kind, x, bottom, img):
    """The ground a sprite stands on, blocked for walking."""
    w, h = img.size
    top = bottom - h + 1
    if isinstance(kind, tuple):  # ("house", spec): the facade and roof, and the outside stairs on the right
        s = kind[1]
        right = s["x"] + s["w"] + (11 if "stair" in s["feat"] and s["floors"] > 1 else 0)
        return (s["x"], top + 10, right, bottom)
    if kind == "palace":
        return (x + 14, top + 10, x + 426, bottom - 1)
    if kind == "warship":
        return (x + 6, top + 62, x + 292, bottom - 6)
    if kind == "special":
        return (x + 4, top + 10, x + w - 4, bottom)
    if kind == "shack":
        return (x + 2, bottom - min(h - 8, 26), x + w - 3, bottom)
    if kind == "flat":
        return None
    if kind == "wall":  # a free-standing wall: only its foot
        return (x, bottom - 8, x + w, bottom)
    return (x + 1, bottom - min(h * 0.5, 8), x + w - 1, bottom)


def scenery():
    """The concept's buildings and props without the people: (bottom, image, x, kind)."""
    sprites = []

    def put(sprite, x, bottom, kind="prop"):
        sprites.append((bottom, sprite, int(x), kind))

    for hs in c.city_houses():
        img = c.house(hs)
        x = hs["x"] - c.M
        # The houses that back onto the bank path are left out: the game puts a collision
        # box under every scenery sprite, and theirs would cut the path.
        if x + img.width > BANK_EDGE and BANK_PATH[0][1] < hs["bottom"] < BANK_PATH[-1][1] + 16:
            continue
        put(img, x, hs["bottom"], ("house", hs))
    for x, bottom, sp in c.ghetto_shacks():
        if not any(x < x1 and x + sp.width > x0 and bottom - 20 < y1 and bottom > y0 for x0, y0, x1, y1 in CLEARINGS):
            put(sp, x, bottom, "shack")
    put(gc.wall_of_names(96, 44), *WALL_OF_NAMES, "wall")
    put(gc.tent_school(), *TENT_SCHOOL, "special")
    put(c.shack(4242), *FAMILY_SHACK, "shack")
    put(c.palace(), PALACE_X, PALACE_BOTTOM, "palace")
    put(c.bazaar(), BAZAAR_X, BAZAAR_BOTTOM, "special")
    put(c.exchange(), EXCHANGE_X, EXCHANGE_BOTTOM, "special")
    put(c.tower(), 200, 1012, "special")
    put(c.hangar(), 40, 1012, "special")
    put(c.warship(), WARSHIP_X, WARSHIP_BOTTOM, "warship")
    put(c.soup_kitchen(), 1440, 1196, "special")
    for x in (780, 1020):
        put(c.statue(), x - 15, 412)
    for x in (684, 1116):
        put(c.brazier(), x - 6, 352)
    r = random.Random(5)
    crowd = []
    for (ax, ay), (bx, by) in zip(c.AVENUE, c.AVENUE[1:]):
        ln = math.hypot(bx - ax, by - ay)
        nx, ny = -(by - ay) / ln, (bx - ax) / ln
        for i in range(0, int(ln), 34):
            x, y = ax + (bx - ax) * i / ln, ay + (by - ay) * i / ln
            for sgn in (-1, 1):
                px, py = x + nx * sgn * 22, y + ny * sgn * 22
                put(c.flagpole() if (i // 34) % 2 else c.brazier(), px - 3, py)
                for k in range(2):
                    crowd.append((px + nx * sgn * (8 + 8 * k) + r.randint(-6, 6), py + ny * sgn * (8 + 8 * k) + r.randint(-3, 3)))
    for i, (x, y) in enumerate(((830, 790), (960, 808), (870, 818), (1000, 790))):
        put(c.stall((c.FLAG, (70, 60, 70), c.FLAG, (120, 150, 100))[i]), x, y)
    put(c.crane(), 1196, 300, "special")
    for k in range(7):
        put(c.obsidian_block(k), 1200 + (k % 4) * 20, 330 + (k // 4) * 12)
    put(c.cart(), 1258, 340)
    put(c.cart(), 1322, 310)
    r = random.Random(5)
    for k in range(18):
        x, y = r.randint(1290, 1760), r.randint(400, 960)
        if c.point_in(c.LAVA_FIELD, x, y) and not (1520 < x < 1680 and 520 < y < 600):
            put(c.hornito(k) if k % 3 else c.steam_vent(k), x, y)
    put(c.flagpole(30), 1276, 1066)
    return sprites, crowd


def walk_mask(sprites):
    """255 where people can walk outside."""
    mask = Image.new("L", (OUT_W, OUT_H), 255)
    md = ImageDraw.Draw(mask)
    cx, cy = c.VOLCANO
    md.polygon(c.blob(cx, cy + 4, 190, 124, 502, jag=0.08, n=24), fill=0)  # the upper slopes and the crater
    for pts in ([(cx - 50, cy - 18), (cx - 80, cy + 20), (1540, 196)],
                [(cx + 10, cy - 8), (cx + 30, cy + 70), (cx + 10, cy + 150), (cx - 20, 360)],
                [(cx + 46, cy - 20), (cx + 110, cy + 40), (cx + 150, cy + 130)]):
        md.line(pts, fill=0, width=16, joint="curve")
    for pts, width in c.CHANNELS:
        md.line(pts, fill=0, width=width + 10, joint="curve")
    md.polygon(c.blob(1600, 560, 74, 40, 904), fill=0)  # the open lava pool
    ax, ay, rx, ry = c.ARENA
    md.polygon(c.blob(ax, ay, rx + 30, ry + 24, 602, jag=0.04, n=26), fill=0)  # the rim and the stands
    x0, y0, x1, y1 = c.GROUNDS
    md.rectangle(c.GROUNDS, outline=0, width=7)  # the wall round the palace grounds
    md.rectangle((872, y1 - 8, 928, y1 + 2), fill=255)  # its gate
    md.rectangle(LASTA_BLOCK, fill=0)
    for bottom, sprite, x, kind in sprites:
        rect = footprint(kind, x, bottom, sprite)
        if rect:
            md.rectangle(rect, fill=0)
    for pts, width, _ in c.STREETS:
        md.line(pts, fill=255, width=max(width, STREET_OPEN), joint="curve")
        for p in pts[1:-1]:
            r = max(width, STREET_OPEN) / 2
            md.ellipse((p[0] - r, p[1] - r, p[0] + r, p[1] + r), fill=255)
    # Props that stand on a street are walked round all the same, and the parapets of the
    # Great Bridge and the others stay walls: only the deck is open.
    for bottom, sprite, x, kind in sprites:
        if kind in ("special", "palace", "warship"):
            md.rectangle(footprint(kind, x, bottom, sprite), fill=0)
    md.line(BANK_PATH, fill=255, width=16, joint="curve")
    md.line(RIDGE, fill=255, width=16)
    fx, fy, frx, fry = FIELD
    md.ellipse((fx - frx + 4, fy - fry + 4, fx + frx - 4, fy + fry - 4), fill=255)
    return mask


def ground_picture(sprites):
    """The ground with shadows, the glow of the lava and the fires, the volcano's plume and
    the falling ash."""
    import numpy as np
    img = Image.new("RGBA", (OUT_W, OUT_H), (0, 0, 0, 255))
    c.ground(img)
    fires = []
    for bottom, sprite, x, kind in sorted(sprites, key=lambda s: s[0]):
        top = int(bottom - sprite.height + 1)
        if sprite.width < 60:
            c.shadow(img, x + 3, bottom - 3, x + sprite.width + 3, bottom + 3)
        if "fire" in sprite.info:
            fx, fy = sprite.info["fire"]
            fires.append((x + fx, top + fy))
    a = np.array(img)
    hot = ((a[..., 0] > 200) & (a[..., 1] > 70) & (a[..., 1] < 230) & (a[..., 2] < 90)).astype("uint8") * 255
    m = Image.fromarray(hot, "L")
    md = ImageDraw.Draw(m)
    for x, y in fires:
        md.ellipse((x - 3, y - 3, x + 3, y + 3), fill=255)
    glow = m.filter(ImageFilter.GaussianBlur(10)).point(lambda v: min(150, v * 2))
    layer = Image.new("RGBA", (OUT_W, OUT_H), (255, 120, 40, 0))
    layer.putalpha(glow)
    img.alpha_composite(layer)
    c.overlays(img)
    return img


def slot_origin(area):
    info = AREAS[area]
    img = info["image"]
    col, row = info["slot"]
    cx = SLOT_W * col + SLOT_W / 2 if col < 3 else OUT_W + SLOT_W / 2
    cy = OUT_H + SLOT_H * row + SLOT_H / 2
    k = info.get("scale", SCALE)
    # The third column only partly fits under the city: its rooms keep a cell clear of the city's east edge.
    x = int(cx - img.width * k / 2)
    if col < 3:
        x = min(x, OUT_W - CELL - img.width * k)
    return (x // CELL * CELL, int(cy - img.height * k / 2) // CELL * CELL)


def area_mask(info):
    if "walk_mask" in info:
        return info["walk_mask"]
    img = info["image"]
    mask = Image.new("L", img.size, 0)
    d = ImageDraw.Draw(mask)
    for box in info["walk"]:
        d.rectangle(box, fill=255)
    for box in info["blocked"]:
        d.rectangle(box, fill=0)
    return mask


def people():
    """The people's sprites: (name, image)."""
    out = [("malko", admins.highlander()), ("gregorio", leader.president()),
           ("soldier_cossack", admins.cossack()), ("soldier_chokha", admins.chokha()), ("worker", c.worker(0))]
    out += [(f"citizen_{k}", c.citizen(1000 + k * 37)) for k in range(8)]
    out += [(f"refugee_{k}", c.refugee(k * 11)) for k in range(6)]
    # the dinner: the rest of the KUD, the ministers, the dancers and musicians, the palace staff
    # and General, Gregorio's dog
    out += [("stipki", admins.lika()), ("olgra", admins.kokoshnik()), ("bojko", admins.sukmana()),
            ("minister_treasury", cast.minister_treasury()), ("minister_interior", cast.minister_interior()),
            ("dancer_woman", cast.dancer_woman()), ("dancer_man", cast.dancer_man()), ("musician", cast.musician()),
            ("servant", dn.servant()), ("servant_jug", dn.servant(tray=False, jug=True)), ("cook", dn.cook()),
            ("courier", dn.soldier()), ("general", dn.dog())]
    # the KY hackers on the galleries round the crater (create_ky_crater_concept.py)
    import create_ky_crater_concept as crater
    out += [("ky_hutsul", crater.hutsul()), ("ky_kapa", crater.montenegrin()), ("ky_ie", crater.romanian()),
            ("ky_csikos", crater.csikos()), ("ky_valach", crater.janosik()), ("ky_sukman", crater.bulgarian())]
    # Opto's night walk on the great hall floor (create_ky_great_hall_people.py)
    import create_ky_great_hall_people as ghp
    out += [("ky_cucha", ghp.cucha()), ("ky_night_cook", ghp.night_cook())]
    # the teachers' floor at night (create_ky_teachers_people.py)
    import create_ky_teachers_people as ktp
    out += [("ky_jecerma", ktp.jecerma()), ("ky_opanak", ktp.opanak()), ("ky_librarian", ktp.librarian()),
            ("ky_drill_instructor", ktp.drill_instructor()), ("ky_stairs_sergeant", ktp.stairs_sergeant())]
    # the council after Gregorio's death (create_phoenix_council_concept.py): Zuckrov and the two
    # officials, padded to the plain player sprite's 16 x 24 with the feet on the bottom row
    def padded(img):
        out_img = Image.new("RGBA", (16, 24), (0, 0, 0, 0))
        out_img.alpha_composite(img, ((16 - img.width) // 2, 24 - img.height))
        return out_img
    out += [("council_zuckrov", padded(council.zuckrov())), ("council_guard_head", padded(council.guard_head())),
            ("council_harbour_head", padded(council.harbour_head())),
            ("council_old_man", padded(council.person((200, 196, 190), council.WHITE, (50, 44, 52))))]
    # The armour niche with the stand empty, laid over the room once Bojko has taken the armour.
    empty, _ = council.build_room(None, people=False, armour=False)
    ax, ay = council.ARMOUR_AT
    out.append(("council_empty_stand", empty.crop((ax, ay, ax + 22, ay + 34))))
    return out


def widen_summit_steps(walk, owner):
    """The MC's body is 8 px wide, one cell, so he steps from a cell to the one below (or above)
    only when the column beside the step on his left or on his right is open in both rows; with
    neither, the body would have to stand exactly on the cell's column, which collision never lets
    it do, though the walk grid joins the two cells. On the summit's terrace, where such steps
    join the tiers, the shut cell beside the step whose centre pixel is on the walk mask (a cell
    shut only by a neighbouring pixel) is opened, so the step is two cells wide."""
    info = AREAS["ky_summit"]
    x0, y0 = info["rect"][0], info["rect"][1]
    k, m = info["scale"], info["mask"]

    def on_mask(col, row):
        sx, sy = (col * CELL + CELL // 2 - x0) // k, (row * CELL + CELL // 2 - y0) // k
        return 0 <= sx < m.width and 0 <= sy < m.height and m.getpixel((sx, sy)) > 0

    def open_(col, row):
        return 0 <= row < H and 0 <= col < W and walk[row][col]

    widened = 0
    for (col, row), name in list(owner.items()):
        if name != "ky_summit" or not (open_(col, row) and open_(col, row + 1)):
            continue
        sides = [(side, [r for r in (row, row + 1) if not open_(col + side, r)]) for side in (1, -1)]
        if any(not shut for _side, shut in sides):
            continue
        for side, shut in sorted(sides, key=lambda s: len(s[1])):
            if all(owner.get((col + side, r)) == "ky_summit" and on_mask(col + side, r) for r in shut):
                for r in shut:
                    walk[r][col + side] = True
                widened += 1
                break
    print(f"summit: {widened} steps between cells widened to two cells")


def main():
    ASSETS.mkdir(parents=True, exist_ok=True)
    for old in ASSETS.glob("sprite_*.png"):
        old.unlink()
    for name, img in people():
        img.save(ASSETS / f"{name}.png")
    sprites, crowd = scenery()
    sprites.sort(key=lambda s: s[0])
    walk_out = walk_mask(sprites)
    ground = ground_picture(sprites)
    # The rooms are drawn without their people: the world script places them.
    real_place = c.place
    c.place = lambda *_args: None
    for name, info in AREAS.items():
        info["image"] = info["draw"]()[0]
        info["mask"] = area_mask(info)
        info["origin"] = info["at"] if "at" in info else slot_origin(name)
        x, y = info["origin"]
        k = info.setdefault("scale", SCALE)
        info["rect"] = (x, y, x + info["image"].width * k, y + info["image"].height * k)
    c.place = real_place

    def open_out(px, py):
        return all(0 <= px + dx < OUT_W and 0 <= py + dy < OUT_H and walk_out.getpixel((px + dx, py + dy))
                   for dx, dy in ((0, 0), (-2, 0), (2, 0), (0, -2), (0, 2)))

    fx, fy, frx, fry = FIELD
    walk = [[False] * W for _ in range(H)]
    owner = {}
    for row in range(H):
        for col in range(W):
            x, y = col * CELL + CELL // 2, row * CELL + CELL // 2
            if y < OUT_H and x < OUT_W:
                in_field = ((x - fx) / (frx + 8)) ** 2 + ((y - fy) / (fry + 8)) ** 2 < 1
                owner[(col, row)] = "field" if in_field else "outside"
                walk[row][col] = 0 < col < W - 1 and 0 < row < OUT_H // CELL - 1 and open_out(x, y)
                continue
            # Cells no area owns are open but unreachable, and need no collision; a column of
            # them along the city's east edge is shut so the city cannot open onto them.
            walk[row][col] = not (col == OUT_W // CELL and y < OUT_H + CELL)
            for name, info in AREAS.items():
                x0, y0, x1, y1 = info["rect"]
                if x0 - RING * CELL <= x < x1 + RING * CELL and y0 - RING * CELL <= y < y1 + RING * CELL:
                    owner[(col, row)] = name
                    sx, sy = (x - x0) // info["scale"], (y - y0) // info["scale"]
                    m = info["mask"]
                    walk[row][col] = x0 <= x < x1 and y0 <= y < y1 and all(
                        0 <= sx + dx < m.width and 0 <= sy + dy < m.height and m.getpixel((sx + dx, sy + dy))
                        for dx, dy in ((0, 0), (-1, 0), (1, 0), (0, -1), (0, 1)))
    widen_summit_steps(walk, owner)

    def flood(start):
        seen = {start}
        todo = deque([start])
        while todo:
            x, y = todo.popleft()
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if (nx, ny) not in seen and 0 <= nx < W and 0 <= ny < H and walk[ny][nx]:
                    seen.add((nx, ny))
                    todo.append((nx, ny))
        return seen

    def cell_of(p):
        return (int(p[0]) // CELL, int(p[1]) // CELL)

    debug = "--debug" in sys.argv
    markers = []
    problems = []

    def marker(name, x, y):
        markers.append(dict(id=0, name=name, type="marker", point=True, x=x, y=y, width=0, height=0, visible=True))

    def region(name, points, origin, scale, starts=()):
        first = next(iter(points.values()))
        start = cell_of((origin[0] + first[0] * scale, origin[1] + first[1] * scale))
        if not walk[start[1]][start[0]]:
            problems.append(f"{name}: the first point {first} is blocked")
            return set()
        reached = flood(start)
        for other in starts:            # patches joined to the rest only by links
            px, py = points[other]
            cell = cell_of((origin[0] + px * scale, origin[1] + py * scale))
            if not walk[cell[1]][cell[0]]:
                problems.append(f"{name}: the start {other} is blocked")
            elif cell not in reached:
                reached |= flood(cell)
        for cell, who in owner.items():
            if who == name and cell not in reached:
                walk[cell[1]][cell[0]] = False
        for pname, (px, py) in points.items():
            x, y = origin[0] + px * scale, origin[1] + py * scale
            best = min(reached, key=lambda q: (q[0] * CELL + 4 - x) ** 2 + (q[1] * CELL + 4 - y) ** 2)
            bx, by = best[0] * CELL + 4, best[1] * CELL + 4
            distance = math.hypot(bx - x, by - y)
            if pname.endswith("_at") or pname.startswith(STAND_PREFIXES):
                if distance > 40:
                    problems.append(f"{pname} is {distance:.0f}px from open ground")
                marker(pname, bx, by)
            elif not pname.startswith(PEOPLE_PREFIXES):
                if distance > 26:
                    problems.append(f"{pname} is {distance:.0f}px from the nearest place to stand (the reach is 31)")
                marker(pname, round(x), round(y))
            else:
                marker(pname, round(x), round(y))
        return reached

    # The people of the parade and the guards, from the concept's own positions: each
    # only where it stands on open ground, away from the avenue's middle.
    people_points = {}
    for k, (x, y) in enumerate(crowd):
        if open_out(int(x), int(y)) and min(math.dist((x, y), p) for p in c.AVENUE) > 14:
            people_points[f"crowd_{len(people_points):02d}"] = (x, y)
    guards = {}
    for i, x in enumerate(range(752, 1060, 26)):
        if abs(x - 900) > 30:
            guards[f"square_guard_{len(guards):02d}"] = (x, 452)
    for k, x in enumerate(range(300, 620, 24)):
        guards[f"honour_guard_{k:02d}"] = (x + 8, 1222)
    guards["checkpoint_0"] = (1236, 1082)
    guards["checkpoint_1"] = (1266, 1082)
    reached_out = region("outside", {**OUTSIDE_POINTS}, (0, 0), 1)
    counts = {"outside": len(reached_out)}
    for pname, (x, y) in {**people_points, **guards}.items():
        if cell_of((x, y)) in reached_out or pname.startswith(("square_guard", "checkpoint", "honour")):
            best = min(reached_out, key=lambda q: (q[0] * CELL + 4 - x) ** 2 + (q[1] * CELL + 4 - y) ** 2)
            if pname.startswith("crowd_"):
                marker(pname, round(x), round(y))
            else:
                marker(pname, best[0] * CELL + 4, best[1] * CELL + 4)
    counts["field"] = len(region("field", FIELD_POINTS, (0, 0), 1))
    for name, info in AREAS.items():
        counts[name] = len(region(name, info["points"], info["origin"], info["scale"], info.get("starts", ())))
        marker(f"{name}_rect_origin", *info["origin"])
        marker(f"{name}_rect_end", *info["rect"][2:])
    marker("lasta_at", *LASTA_TOP_LEFT)
    pal_h = c.palace().height
    bx, by = c.palace().info["balcony"]
    marker("balcony_gregorio", PALACE_X + bx, PALACE_BOTTOM - pal_h + by + 1)
    marker("palace_bottom", PALACE_X + 220, PALACE_BOTTOM)
    for m in markers:
        if m["name"].endswith("_at") and not walk[int(m["y"]) // CELL][int(m["x"]) // CELL]:
            problems.append(f"{m['name']} is on a blocked cell")
    if problems and not debug:
        raise AssertionError("\n".join(problems))
    for p in problems:
        print("WARNING", p)
    summit_data(walk)

    objects, tiles, images = [], [], {}

    def gid(name, img):
        if name not in images:
            images[name] = len(images) + 100
            img.save(ASSETS / name)
            tiles.append(dict(id=len(images) - 1, image=f"../assets/art/phoenix/{name}", imagewidth=img.width, imageheight=img.height))
        return images[name]

    def obj(name, image_name, img, x, bottom, scale=1):
        objects.append(dict(id=0, name=name, gid=gid(image_name, img), x=x, y=bottom, width=img.width * scale,
                            height=img.height * scale, rotation=0, visible=True))

    obj("ground_backdrop", "ground.png", ground, 0, OUT_H)
    for name, info in AREAS.items():
        obj("ground_backdrop", f"area_{name}.png", info["image"], info["origin"][0], info["rect"][3], info["scale"])
    for index, (bottom, sprite, x, _kind) in enumerate(sprites):
        obj("phoenix_scenery", f"sprite_{index:03d}.png", sprite, round(x), round(bottom))

    blockers = [0 if walk[y][x] else 1 for y in range(H) for x in range(W)]
    Image.new("RGBA", (CELL, CELL)).save(ASSETS / "collision.png")
    layers = [dict(id=1, name="Background", type="objectgroup", objects=[o for o in objects if o["name"] == "ground_backdrop"], visible=True, opacity=1),
              dict(id=2, name="Walls", type="tilelayer", width=W, height=H, x=0, y=0, opacity=1, visible=True, data=blockers),
              dict(id=3, name="City", type="objectgroup", objects=[o for o in objects if o["name"] != "ground_backdrop"], visible=True, opacity=1, draworder="topdown"),
              dict(id=4, name="Markers", type="objectgroup", objects=markers, visible=True, opacity=1)]
    everything = [o for layer in layers if layer["type"] == "objectgroup" for o in layer["objects"]]
    for i, item in enumerate(everything, 1):
        item["id"] = i
    terrain = dict(type="tileset", version="1.10", name="phoenix_terrain", tilewidth=CELL, tileheight=CELL, tilecount=1, columns=1,
                   image="../assets/art/phoenix/collision.png", imagewidth=CELL, imageheight=CELL, margin=0, spacing=0)
    objectset = dict(type="tileset", version="1.10", name="phoenix_objects", tilewidth=MAP_W, tileheight=MAP_H,
                     tilecount=len(tiles), columns=0, tiles=tiles)
    world = dict(type="map", version="1.10", tiledversion="1.11.0", orientation="orthogonal", renderorder="right-down",
                 infinite=False, width=W, height=H, tilewidth=CELL, tileheight=CELL, nextlayerid=5, nextobjectid=len(everything) + 1,
                 layers=layers, tilesets=[dict(firstgid=1, source="phoenix_terrain.tsj"), dict(firstgid=100, source="phoenix_objects.tsj")])
    for name, data in (("phoenix.tmj", world), ("phoenix_terrain.tsj", terrain), ("phoenix_objects.tsj", objectset)):
        (MAPS / name).write_text(json.dumps(data, indent=2) + "\n")
    print(f"Phoenix: {W}x{H} tiles of {CELL} px, {len(objects)} objects, {sum(blockers)} blocked cells, {len(markers)} markers"
          f" ({len([m for m in markers if m['name'].startswith('crowd_')])} in the crowd)")
    print("  " + ", ".join(f"{k} {v}" for k, v in counts.items()) + " open cells")

    if debug:
        view = Image.new("RGBA", (MAP_W, MAP_H), (0, 0, 0, 255))
        view.alpha_composite(ground)
        for name, info in AREAS.items():
            big = info["image"].resize((info["image"].width * info["scale"], info["image"].height * info["scale"]), Image.NEAREST)
            view.alpha_composite(big, info["origin"])
        for bottom, sprite, x, _k in sprites:
            view.alpha_composite(sprite, (int(x), int(bottom - sprite.height + 1)))
        layer = Image.new("RGBA", view.size, (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        for row in range(H):
            for col in range(W):
                if not walk[row][col] and (col, row) in owner:
                    ld.rectangle((col * CELL, row * CELL, col * CELL + CELL - 1, row * CELL + CELL - 1), fill=(255, 0, 0, 110))
        for m in markers:
            ld.ellipse((m["x"] - 2, m["y"] - 2, m["x"] + 2, m["y"] + 2), fill=(0, 255, 0, 255))
            if not m["name"].startswith(("crowd_", "walk_")):
                ld.text((m["x"] + 3, m["y"] - 4), m["name"], fill=(255, 255, 255, 255))
        view.alpha_composite(layer)
        view.convert("RGB").crop((0, 0, OUT_W, OUT_H)).save("/dev/shm/phoenix_walk.png")
        for name, info in AREAS.items():
            x0, y0, x1, y1 = info["rect"]
            part = view.crop((x0 - 16, y0 - 16, x1 + 16, y1 + 16)).convert("RGB")
            part.resize((part.width * 2, part.height * 2), Image.NEAREST).save(f"/dev/shm/phoenix_{name}.png")


if __name__ == "__main__":
    main()
