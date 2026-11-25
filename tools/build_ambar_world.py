#!/usr/bin/python3
"""Build Pajser, the city on the mushroom planet Ambar, from the approved concept
(create_ambar_concept.py and its two sheets), with the city outside and the rooms below it.

The outside is the concept at 1x, the size the people are drawn at: the meadow where
the Lasta lands in the west, the market, the streets, the mushroom houses, the row of six
tall mushrooms whose caps are joined by rope bridges (the cap walk), the inn, the bakery,
the apothecary, Amber Trinkets, the Mayor's house up its lane, the watch post, the two
mushroom farms, the north, east and south gates, and the palace square with Julius's
walled grounds up to the palace front door. The ground (grass, streets, the market, the
square, the farms' soil, the palace grounds' paving and garden, and the palace itself,
which nobody can walk behind) is one backdrop image. Every mushroom house, giant
mushroom, stall and prop, and the palace grounds' front wall, statues, hedges, lanterns
and yew cones are separate "ambar_scenery" sprites, sorted by their bottom edge like the
actors, with their footprints cut out of the walk grid.

The separate areas of the levels sheet lie below the outside, each drawn at 1x and shown
at 2x, each in the middle of its own 640 x 400 slot so that the camera, which shows a
whole 640 x 360 screen round a small room, sees nothing of the next one:
- the cap walk, the caps and rope bridges seen from above (a whole row, it is wider
  than a slot);
- the inn room and the inn's upper room;
- the east farm's cellar and the Mayor's office;
- the palace rooms: the entrance hall, the basement kitchen, the portrait gallery and the
  ballroom;
- the two optional rooms of ambar_ledger_concept.png (create_ambar_ledger_concept.py):
  Julius's office, behind a green door in the gallery's back wall, and the empty cell,
  behind a low door in the kitchen's pantry shelf. Their furniture and both doors are
  drawn by functions of that script, so the sheet and the map match. The ledger on the
  office desk is not in the backdrop: it is assets/art/ambar/office_ledger.png, placed by
  the world script at the marker "office_ledger_top_left" so that it can go once taken,
  and its open pages are assets/art/ambar/ledger_pages.png.
The connections of the levels sheet are pairs of markers: walking up to one end and using
it puts the party at the other end's "<name>_at" marker (LINKS below, for the world
script). The palace front door is the marker "palace_door".

Changes from the concept for play:
- the people, the Lasta, the labels, the numbered circles, the red route line and the
  green and cyan arrows are left out; the world script places the Lasta and the people;
- the map has a 112 px strip of outskirts (grass, giant mushrooms, bushes) above the
  concept's top edge, and the palace grounds reach into it: the palace stands 112 px
  further back from its front wall than in the concept, so that the paving between the
  palace steps and the front garden is about 380 x 140 px of open ground for the fight
  with Luster. Everything of the concept is 112 px lower on the map than on the sheet;
- each fight spot needs about 160 x 120 px of open ground: the filler houses, bushes and
  small mushrooms whose footprint reaches into a fight rectangle move to the nearest free
  place outside it (a house with no room left anywhere in the town goes to the outskirts
  strip), and the market's stalls, barrels and crates move to the market's edges;
- the front garden's lawns and flower beds can be walked on; the statues, the hedges,
  the lanterns and the yew cones are in the way;
- the puffballs and the bouncy caps are not in the map's scenery: they are written as
  assets/art/ambar/puffball.png, puffball_burst.png and bouncy_cap.png, and the world
  script puts them at the markers "puffball_N" and "bouncy_cap_N" (their feet), so that
  it can burst them and launch people from them. Their cells stay open in the walk grid;
  every puffball is whole at the start (the concept shows two burst);
- streets are walkable at least 16 px wide, so the 12 px alleys let the player through;
  their edges overlap the house stalks by a few pixels;
- the farms' fences are drawn on the ground and can be walked over.

Walking is an 8-pixel grid in the "Walls" tile layer (1 = blocked). Points the world
script needs are in the "Markers" layer, each place to stand moved to the nearest open
cell of its own area; the build fails if a point is more than 40 px from open ground, if
a spot cannot be reached from "player_start" (or the area's first point), if an area is
not one walkable piece, or if a fight spot has less than FIGHT_OPEN of a 160 x 120 px
rectangle round it open. Cells round each area that nobody can reach are closed; the
empty space between the slots stays open but cannot be reached from any area.

Writes assets/art/ambar/ and maps/ambar*. With --debug it also writes the walk grid
over the map to /dev/shm/ambar_walk.png and each area to /dev/shm/ambar_<area>.png.
"""
from __future__ import annotations

from collections import deque
import json
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

import create_ambar_concept as c
import create_ballroom_concept as bc

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets/art/ambar"
MAPS = ROOT / "maps"
CELL = 8
SCALE = 2
OFF = 112                          # the strip added above the concept's top edge
OUT_W, OUT_H = c.W, c.H + OFF
SLOT_W, SLOT_H = 640, 400
MAP_W = OUT_W
MAP_H = OUT_H + 7 * SLOT_H
W, H = MAP_W // CELL, MAP_H // CELL
RING = 6
FIGHT_W, FIGHT_H = 160, 120
FIGHT_OPEN = 0.85
# The market's stalls, barrels and crates stand in its fight area; no houses do.
FIGHT_OPEN_AT = {"market_center": 0.78}

PX = c.PALACE_X                    # the palace grounds' left edge on the map
PH2 = c.PH + OFF                   # the grounds' height on the map, from y 0
G = c.GB + c.DY                    # the foot of the palace's facade, from the grounds' top

# Each place you use, and the marker it takes you to (for the world script).
LINKS = {
    "capwalk_west": "capwalk_west_end_at", "capwalk_west_end": "capwalk_west_at",
    "capwalk_east": "capwalk_east_end_at", "capwalk_east_end": "capwalk_east_at",
    "inn_door": "inn_room_door_at", "inn_room_door": "inn_door_at",
    "inn_stairs": "inn_upper_stairs_at", "inn_room_stairs": "inn_upper_stairs_at",
    "inn_upper_stairs": "inn_room_stairs_at",
    "farm_hatch": "cellar_hatch_at", "cellar_hatch": "farm_hatch_at",
    "mayor_house_door": "mayor_office_door_at", "mayor_office_door": "mayor_house_door_at",
    "tower_top_down": "tower_down_at",
    "palace_door": "palace_hall_arrive_at", "palace_hall_door": "palace_door_at",
    "kitchen_stairs_top": "kitchen_arrive_at", "kitchen_stairs_up": "kitchen_stairs_top_at",
    "turtles_split_exit": "gallery_arrive_at", "gallery_door": "turtles_split_exit_at",
    "gallery_ballroom_door": "ballroom_arrive_at", "ballroom_stairs": "gallery_ballroom_door_at",
    "gallery_office_door": "office_door_at", "office_door": "gallery_office_door_at",
    "kitchen_cell_door": "cell_door_at", "cell_door": "kitchen_cell_door_at",
}
# Points that are used from close by (doors, stairs, hatches, props): kept where they are,
# and only have to be in reach (26 px) of a place to stand. All others are places to
# stand and move to the nearest open cell.
FIGHT_SPOTS = ("market_center", "eastgate_fight", "farm_south_fight", "luster_spot")

# Luster's watch tower stands in the west of the city, left of the north gate road (the
# middle of its foot, in concept pixels). The concept draws it by the east gate; there the
# map keeps a small lookout instead, the watch post Puffa and Ruff drop from.
TOWER_CX, TOWER_BOTTOM = 205, 328
# The open ground in front of the tower's foot, in concept pixels: room for a small fight
# (two fighters and up to four hackers). Houses and bushes move out of it and out of the
# tower's own picture; TOWER_FOOT_OPEN of it must be walkable.
TOWER_FOOT = (TOWER_CX - 70, TOWER_BOTTOM + 2, TOWER_CX + 70, TOWER_BOTTOM + 92)
TOWER_FOOT_OPEN = 0.85


# Points that stand on something nobody walks on and are kept exactly where they are, with
# no check: where Luster stands on the watch tower's cap, seen from the street.
# The cook's dishes appear on the kitchen tables, also kept where they are.
RAW_POINTS = ("luster_tower_seen", "pjeskers_dish_1", "pjeskers_dish_2", "pjeskers_dish_3",
              # the ballroom's street wall where it breaks, and where the two leave down the street
              "ballroom_wall_break", "ballroom_street_out",
              # the top left of the ledger on the office desk, a sprite the world script places
              "office_ledger_top_left")


def use_point(name):
    return name in LINKS or name in ("palace_door", "tower_bounce", "service_stairs", "cena_escape") or name.startswith(("bouncy_cap_", "puffball_"))


T = None   # the concept's town, built once


def town():
    global T
    if T is None:
        T = c.build_town()
        c.put_decor(T)
    return T


def marks():
    """The concept's numbered connection points, on the map."""
    return {n: (x, y + OFF) for n, (x, y) in c.marks(town()).items()}


def outside_points():
    """Points outside, in map pixels; the first is where the outside's flood starts."""
    m = marks()
    P = lambda x, y: (x, y + OFF)  # noqa: E731
    pts = {
        "player_start": P(150, 732),
        "respawn": P(150, 732),
        "lasta_landing": P(128, 700),
        "lasta_door": P(100, 712),
        "julius_meet": P(232, 650),
        # the market and the gang waves that come at it, and where the Turtles go their own way
        "market_center": P(520, 552),
        "market_wave_1": P(410, 630), "market_wave_2": P(650, 510), "market_wave_3": P(590, 640),
        "turtles_split": P(530, 604),
        # the cap walk's stairs (7 and 9 of the levels sheet)
        "capwalk_west": m[7], "capwalk_west_at": (m[7][0], m[7][1] + 8),
        "capwalk_east": m[9], "capwalk_east_at": (m[9][0], m[9][1] + 8),
        # doors
        "mayor_house_door": m[13], "mayor_house_door_at": (m[13][0], m[13][1] + 8),
        "inn_door": m[10], "inn_door_at": (m[10][0], m[10][1] + 8),
        "inn_stairs": m[11], "inn_stairs_at": (m[11][0] + 2, m[11][1] + 8),
        "farm_hatch": m[12], "farm_hatch_at": (m[12][0], m[12][1] + 8),
        "palace_door": (PX + c.PCX, G + 6), "palace_door_at": (PX + c.PCX, G + 18),
        "palace_gate": (PX + c.PCX, PH2 - 6), "palace_gate_inside": (PX + c.PCX, PH2 - 30),
        "palace_gate_outside": (PX + c.PCX, PH2 + 12),
        # the fights in the city
        "eastgate_fight": P(1150, 405),
        # Puffa and Ruff fight the Lastans together, either side of the east gate fight
        "puffa_spot": P(1120, 405),
        "ruff_spot": P(1180, 405),
        "farm_south_fight": P(900, 830),
        "kiwi_1": P(930, 816), "kiwi_2": P(960, 840), "kiwi_3": P(990, 820), "kiwi_4": P(950, 862),
        "turtle_1": P(836, 804), "turtle_2": P(850, 820), "turtle_3": P(864, 806), "turtle_4": P(850, 840), "turtle_5": P(870, 826),
        "luster_spot": (PX + c.PCX, (G + 12 + PH2 - 26) // 2),
        # places to look at, and where the gangs come in
        "fountain": P(920, 392), "square_center": P(920, 410),
        "watch_post": P(1246, 300), "bakery": P(840, 710), "apothecary": P(294, 636), "trinkets": P(398, 478),
        "mayor_house": P(498, 222),
        "north_gate": P(312, 30), "east_gate": P(1258, 540), "south_gate": P(690, 880),
        "parrots_enter": P(1250, 120), "kiwis_enter": P(1105, 880),
        # Luster on the watch tower in the west: the way down from its top lands at the
        # tower's foot; a bouncy cap there launches you up; where he stands on the cap as
        # seen from the street; open ground round the foot where the hackers come running in
        "tower_down_at": P(TOWER_CX, TOWER_BOTTOM + 10), "tower_bounce": P(TOWER_CX + 26, TOWER_BOTTOM + 8),
        "luster_tower_seen": P(TOWER_CX, TOWER_BOTTOM - watch_tower().height + 5),
        "tower_street_1": P(TOWER_CX - 50, TOWER_BOTTOM + 30), "tower_street_2": P(TOWER_CX + 52, TOWER_BOTTOM + 32),
        "tower_street_3": P(TOWER_CX - 36, TOWER_BOTTOM + 74), "tower_street_4": P(TOWER_CX + 40, TOWER_BOTTOM + 76),
        # ordinary hacker groups in the side streets between the market, the east gate and
        # the south farm, off the main routes and away from the fight spots
        "street_hackers_1": P(893, 495), "street_hackers_2": P(735, 690), "street_hackers_3": P(1130, 560),
        "street_hackers_4": P(1048, 730),
    }
    for i, (x, y) in enumerate(BOUNCY, 1):
        pts[f"bouncy_cap_{i}"] = P(x, y - 4)
    for i, (x, y) in enumerate(PUFFBALLS, 1):
        pts[f"puffball_{i}"] = P(x, y)
    return pts


# The concept's puffballs and bouncy caps (create_ambar_concept.put_decor), feet in concept pixels.
PUFFBALLS = ((414, 590), (655, 520), (366, 368), (700, 420), (610, 640), (1040, 470))
BOUNCY = ((356, 432), (452, 632), (690, 368))

LEFTOVER = []   # houses that found no room in the town; strip_items() places them
MOVED = []   # what outside() moves out of the fight spots: (kind, x, bottom, new x, new bottom)

# The Lasta stands on the meadow where the concept draws her (placed by the world script,
# as on Skamp: the Otpornik drawing at 0.75, 165 x 84); her hull blocks this strip.
LASTA_TOP_LEFT = (46, 622 + OFF)
LASTA_BLOCK = (64, 691 + OFF, 194, 705 + OFF)


# ---------- the separate areas ----------

def capwalk_area():
    img, _mk = c.cap_level(town(), figures=False)
    xs = []
    for i, (cx, w, fl, col, over) in enumerate(c.CAP_ROW):
        xs.append((cx - 285, 52 + (6 if i % 2 else -4), (w + over) // 2))
    walk = []
    for x, y, rw in xs:
        walk.append(("ellipse", (x - rw + 2, y - 20, x + rw - 2, y + 20)))
    for (xa, ya, ra), (xb, yb, rb) in zip(xs, xs[1:]):
        walk.append((xa + ra - 8, min(ya, yb) - 2, xb - rb + 8, max(ya, yb) + 2))
    x0 = xs[0][0] - xs[0][2]
    x1 = xs[-1][0] + xs[-1][2]
    walk.append((x0 - 16, 34, x0 + 6, 58))       # stairs 7
    walk.append((x1 - 6, 40, x1 + 18, 64))       # stairs 9
    gx = (xs[2][0] + xs[3][0]) // 2
    points = {"capwalk_west_end_at": (x0 + 6, 46), "capwalk_west_end": (x0 - 10, 46),
              "capwalk_east_end_at": (x1 - 6, 52), "capwalk_east_end": (x1 + 12, 52),
              "capwalk_bounce_at": (xs[0][0], xs[0][1] + 4),
              "capwalk_bridge": (gx, (xs[2][1] + xs[3][1]) // 2)}
    for k, i in enumerate((1, 2, 4, 5), 1):
        points[f"capwalk_hacker_{k}"] = (xs[i][0], xs[i][1] + 2)
    return dict(image=img, slot=(0, 0), wide=True, walk=walk, blocked=[], points=points)


def room_walk():
    return [(3, 3, 86, 60)]


# ---------- the ballroom ----------
# Game pixels inside the ballroom's picture. The east wall is one tile column, straight from
# BALL_WALL_Y0 to BALL_WALL_Y1; it breaks at BALL_HOLE (the world script draws the hole).
BALL_W, BALL_H = 464, 300
BALL_WALL_X0, BALL_WALL_X1 = 416, 424          # the street wall: x 416..423
BALL_WALL_Y0, BALL_WALL_Y1 = 64, 240
BALL_HOLE = (156, 198)
BALL_STREET = (424, 464)


BALLROOM_POINTS = {
    "ballroom_arrive_at": (230, 260), "ballroom_stairs_at": (230, 270), "ballroom_stairs": (230, 281),
    "julius_ballroom": (230, 52),
    "flasta_ballroom": (190, 90), "pjeskers_ballroom": (231, 100), "cena_ballroom": (272, 90),
    "nikola_ballroom": (394, 108),
    "ballroom_mc": (290, 228), "ballroom_donat": (236, 218), "ballroom_opto": (203, 224), "ballroom_pumpoo": (172, 232),
    "ballroom_fight_center": (230, 150),
    "ballroom_buffet": (308, 236),                                # north side of the west buffet table
    "ballroom_wall_break": ((BALL_WALL_X0 + BALL_WALL_X1) / 2, sum(BALL_HOLE) / 2),
    "ballroom_street_out": ((BALL_STREET[0] + BALL_STREET[1]) / 2 + 2, 4),
}


AREAS = {
    "capwalk": None,  # filled in by main(): it needs the town
    "inn_room": dict(draw=lambda: c.inn_room(figures=False), slot=(0, 1), walk=room_walk(),
                     blocked=[(6, 3, 64, 16), (13, 29, 25, 38), (39, 33, 51, 42), (63, 27, 75, 36), (19, 49, 31, 58), (55, 49, 67, 58),
                              (73, 17, 85, 50), (67, 45, 86, 60)],
                     points={"inn_room_door_at": (44, 52), "inn_room_door": (44, 60), "inn_room_stairs_at": (62, 52),
                             "inn_room_stairs": (75, 52), "inn_bar": (36, 20)}),
    "inn_upper": dict(draw=c.inn_upper, slot=(1, 1), walk=room_walk(),
                      blocked=[(7, 3, 25, 25), (29, 3, 47, 25), (51, 3, 69, 25), (61, 35, 85, 59), (69, 3, 86, 17)],
                      points={"inn_upper_stairs_at": (77, 26), "inn_upper_stairs": (77, 10), "inn_upper_rug": (17, 46)}),
    "farm_cellar": dict(draw=c.farm_cellar, slot=(0, 2), walk=room_walk(),
                        blocked=[(10, 9, 80, 17), (10, 25, 80, 33), (10, 41, 80, 48), (3, 52, 20, 60), (59, 53, 79, 60)],
                        points={"cellar_hatch_at": (28, 56), "cellar_hatch": (12, 56), "cellar_shelves": (45, 22)}),
    "mayor_office": dict(draw=lambda: c.mayor_office(figures=False), slot=(1, 2), walk=room_walk(),
                         blocked=[(3, 3, 86, 11), (25, 19, 65, 33), (69, 15, 86, 41)],
                         points={"mayor_office_door_at": (22, 52), "mayor_office_door": (22, 60), "mayor_seat": (45, 15),
                                 "mayor_desk_front": (45, 40)}),
    # the flat top of Luster's watch tower in the west, 80 x 60 px of deck (160 x 120 on the map)
    "tower_top": dict(draw=lambda: tower_top(), slot=(0, 3), walk=[(12, 10, 91, 69)],
                      blocked=[(14, 54, 29, 69), (82, 10, 91, 19)],
                      points={"tower_top_arrive_at": (52, 46), "luster_tower_spot": (52, 22), "tower_top_down": (21, 61)}),
    # the palace's entrance hall (room 1 of the levels sheet), 200 x 140 px (400 x 280 on the map)
    "palace_hall": dict(draw=lambda: palace_hall(), slot=(1, 3),
                        walk=[(27, 25, 173, 131), (7, 73, 193, 117)],
                        blocked=[(26, 4, 50, 82), (150, 4, 174, 82), (40, 4, 160, 26),      # the two flights and the landing
                                 (66, 42, 78, 54), (122, 42, 134, 54), (66, 94, 78, 106), (122, 94, 134, 106),   # pillars
                                 (32, 80, 44, 92), (156, 80, 168, 92),                      # statues at the stairs' feet
                                 (26, 122, 62, 133), (138, 122, 174, 133),                  # benches by the front wall, to the corners
                                 (6, 72, 26, 82), (6, 110, 16, 118),                        # urns and a bench in the west alcove
                                 (180, 82, 196, 119), (174, 72, 196, 82)],                 # the stairs down, two cabinets
                        points={"palace_hall_arrive_at": (100, 118), "palace_hall_door": (100, 131),
                                "guard_1": (76, 34), "guard_2": (124, 34), "guard_3": (58, 66), "guard_4": (142, 66),
                                "guard_5": (100, 76),
                                "turtles_split_exit": (10, 96), "kitchen_stairs_top": (181, 97),
                                "kitchen_stairs_top_at": (168, 100), "turtles_split_exit_at": (22, 96)}),
    # the portrait gallery (room 2), 300 x 130 px (600 x 260 on the map)
    "palace_gallery": dict(draw=lambda: palace_gallery(), slot=(1, 4),
                           walk=[(7, 17, 293, 117)],
                           blocked=[(52, 14, 68, 31), (232, 14, 248, 31),               # busts by the back wall
                                    (24, 26, 92, 31), (208, 26, 276, 31),               # velvet ropes before the portraits
                                    (92, 104, 120, 118), (184, 104, 212, 118), (236, 104, 264, 118),   # benches
                                    (100, 78, 114, 90),                                 # the knocked-over bust
                                    (290, 52, 296, 80)],                                # the little door at the far end
                           points={"gallery_arrive_at": (20, 66), "gallery_door": (8, 66),
                                   "dead_turtle_1": (58, 84), "dead_turtle_2": (80, 96), "pumpoo_gallery": (70, 78),
                                   "cena_start": (268, 66), "cena_escape": (291, 66),
                                   # the same side door later leads up to the ballroom
                                   "gallery_ballroom_door": (292, 70), "gallery_ballroom_door_at": (280, 70),
                                   # the green door into Julius's office, in the middle of the back wall
                                   "gallery_office_door": (150, 15), "gallery_office_door_at": (150, 27)}),
    # the ballroom (art/concepts/ballroom_concept.png), drawn at game size like the outside:
    # 464 x 300 px with the street strip east of the street wall
    "palace_ballroom": dict(draw=lambda: ballroom(), slot=(0, 5), scale=1, mask=lambda: ballroom_walk(), no_narrow=True,
                            walk=[], blocked=[], points=BALLROOM_POINTS),
    # the basement kitchen (room 3), 200 x 140 px
    "palace_kitchen": dict(draw=lambda: palace_kitchen(), slot=(0, 4),
                           walk=[(5, 5, 195, 123), (5, 104, 53, 135)],
                           blocked=[(4, 4, 156, 25), (156, 4, 196, 29),                  # stoves; the stairs up to the hall
                                    (4, 30, 15, 99),                                     # shelves on the west wall
                                    (30, 48, 100, 61), (112, 48, 182, 61), (60, 82, 150, 95),   # the long tables
                                    (4, 100, 14, 108),                                   # the stub of the pantry's wall
                                    (4, 109, 13, 136), (14, 128, 28, 136), (42, 128, 53, 136), (46, 118, 56, 128),  # pantry shelves cut for the cell door, a sack
                                    (181, 62, 196, 100),                                 # barrels on the east wall
                                    (100, 113, 144, 124),                                # sacks by the front wall
                                    (156, 110, 196, 124)],                               # the service stairs, boarded up
                           points={"kitchen_arrive_at": (176, 36), "kitchen_stairs_up": (176, 27),
                                   "kitchen_cook_seen": (160, 42), "pjeskers_stove": (80, 30),
                                   "pjeskers_dish_1": (64, 54), "pjeskers_dish_2": (146, 54), "pjeskers_dish_3": (104, 88),
                                   "trap_1": (40, 32), "trap_2": (124, 34), "trap_3": (30, 76), "trap_4": (166, 102),
                                   "service_stairs": (176, 107),
                                   # Pjeskers, unmasked, runs to the far corner from the stairs; his
                                   # soldiers and two more traps lie on the way there
                                   "pjeskers_corner": (30, 114),
                                   "kitchen_guard_1": (106, 54), "kitchen_guard_2": (140, 102), "kitchen_guard_3": (54, 94),
                                   "kitchen_trap_5": (70, 72), "kitchen_trap_6": (46, 101),
                                   # the low door into the empty cell, in the gap cut in the pantry shelf
                                   "kitchen_cell_door": (35, 136), "kitchen_cell_door_at": (35, 125)}),
    # Julius's office, through the green door in the gallery's back wall, 160 x 126 px
    # (create_ambar_ledger_concept.py, sheet B); the ledger on the desk is a sprite
    "palace_office": dict(draw=lambda: office_area(), slot=(1, 5), walk=[(7, 15, 153, 119)],
                          blocked=[(7, 15, 22, 30), (135, 15, 153, 30),                # plants in the north corners
                                   (8, 36, 20, 112), (140, 60, 152, 96),               # ledger shelves, the cabinet
                                   (124, 28, 134, 41), (68, 15, 88, 25), (46, 26, 114, 44),   # globe, chair, desk
                                   (62, 56, 72, 66), (90, 56, 100, 66), (30, 94, 38, 102)],   # visitor chairs, the bin
                          points={"office_door_at": (77, 108), "office_door": (77, 121),
                                  "office_desk": (88, 48), "office_shelves": (26, 74), "office_cabinet": (134, 78),
                                  "office_globe": (129, 46), "office_ledger_top_left": (79, 29)}),
    # the empty cell behind the kitchen's low door, 84 x 68 px (sheet E); the door is in
    # the north wall, the walls are drawn folded out round the floor
    "palace_cell": dict(draw=lambda: (cell_area(),), slot=(0, 6), walk=[(10, 10, 73, 56)],
                        blocked=[(13, 42, 30, 56), (35, 44, 47, 54), (51, 13, 69, 26), (63, 45, 73, 55)],
                        points={"cell_door_at": (40, 17), "cell_door": (40, 8),
                                "cell_blanket": (22, 38), "cell_horse": (41, 40), "cell_drawings": (40, 55),
                                "cell_hopscotch": (57, 36), "cell_bowls": (60, 30), "cell_bucket": (60, 50),
                                "cell_vent": (70, 40)}),
}


def office_area():
    """Julius's office for the map: the concept's room without the party and without the
    ledger on the desk."""
    import create_ambar_ledger_concept as lc
    return (lc.office(people=False, ledger=False),)


def cell_area():
    """The empty cell for the map: the concept's room without the party member drawn for scale."""
    import create_ambar_ledger_concept as lc
    return lc.cell(people=False)


def ledger_sprite():
    """The open ledger on the office desk, alone, for the world script to place and take away."""
    import create_ambar_ledger_concept as lc
    img = Image.new("RGBA", lc.LEDGER_SIZE, (0, 0, 0, 0))
    lc.ledger_on_desk(ImageDraw.Draw(img), 0, 0)
    return img


def ledger_pages():
    """Pages 14 and 15 of the ledger, as the concept's sheet C draws them (3x), for reading."""
    import create_ambar_ledger_concept as lc
    img = lc.ledger_book()
    return img.crop(img.getbbox())


def palace_hall():
    """The palace's entrance hall seen from above, after room 1 of the levels sheet: marble
    floor, a wine carpet from the front door to the landing, the double staircase along the
    side walls up to the landing and the barred ballroom doors, four pillars, statues at the
    stairs' feet, banners in bottle green and wine, benches, and two alcoves: the west one
    with the door to the gallery, the east one with the stairs down to the kitchen."""
    poly = [(24, 18), (38, 4), (162, 4), (176, 18), (176, 70), (196, 70), (196, 120), (176, 120), (176, 136),
            (24, 136), (24, 120), (4, 120), (4, 70), (24, 70)]
    img = c.shaped_floor(200, 140, poly, c.MARBLE, "marble", seed=21)
    d = ImageDraw.Draw(img)
    # the carpet, cream-edged, with a wider mat inside the front door
    d.rectangle((91, 24, 109, 133), fill=c.WINE_D)
    d.rectangle((92, 24, 108, 133), fill=c.WINE)
    d.line((94, 24, 94, 133), fill=c.CREAM_STS)
    d.line((106, 24, 106, 133), fill=c.CREAM_STS)
    for y in range(30, 130, 12):
        d.point((100, y), fill=c.CREAM_STL)
        d.point((99, y + 1), fill=c.WINE_L)
        d.point((101, y + 1), fill=c.WINE_L)
    d.rectangle((84, 120, 116, 133), fill=c.WINE, outline=c.WINE_D)
    d.rectangle((86, 122, 114, 131), outline=c.CREAM_STS)
    # the landing and the barred ballroom doors
    d.rectangle((40, 7, 160, 25), fill=c.MARBLE_D, outline=c.INK)
    d.rectangle((92, 7, 108, 25), fill=c.WINE)
    d.rectangle((90, 5, 110, 8), fill=c.BOTTLE_D, outline=c.INK)
    d.line((88, 6, 112, 6), fill=c.IRON, width=2)
    for x in range(42, 159, 4):                                    # the landing's balustrade
        if not 90 <= x <= 110:
            d.point((x, 24), fill=c.SILVER)
    d.line((40, 25, 89, 25), fill=c.SILVER_D)
    d.line((111, 25, 160, 25), fill=c.SILVER_D)
    # the two flights, along the side walls, up to the landing
    for xa, xb in ((27, 49), (151, 173)):
        for k in range(14):
            y = 80 - k * 4
            d.rectangle((xa, y - 3, xb, y), fill=c.CREAM_STL if k % 2 else c.MARBLE_D, outline=c.CREAM_STD)
        d.rectangle((xa + 7, 24, xb - 7, 80), fill=c.WINE)              # the carpet runs up them
        for k in range(14):
            d.line((xa + 7, 80 - k * 4, xb - 7, 80 - k * 4), fill=c.WINE_D)
        rail = xb + 1 if xa < 100 else xa - 1
        d.line((rail, 24, rail, 82), fill=c.SILVER, width=2)
        d.ellipse((rail - 2, 80, rail + 2, 84), fill=c.SILVER_L, outline=c.INK)
    # pillars
    for x, y in ((72, 48), (128, 48), (72, 100), (128, 100)):
        d.ellipse((x - 6, y + 3, x + 8, y + 9), fill=c.MARBLE_D)
        c.pillar(d, x, y)
    # statues at the foot of the stairs, on cream plinths
    for x in (38, 162):
        c.statue_top(d, x, 86)
    # banners on the back wall and in the alcoves: bottle green and wine, silver trim
    for k, x in enumerate((50, 64, 78, 122, 136, 150)):
        col = c.BOTTLE if k % 2 == 0 else c.WINE
        d.rectangle((x - 3, 1, x + 3, 12), fill=col, outline=c.INK)
        d.polygon([(x - 3, 12), (x, 15), (x + 3, 12)], fill=col, outline=c.INK)
        d.line((x - 2, 2, x + 2, 2), fill=c.SILVER_L)
        d.ellipse((x - 1, 5, x + 1, 7), fill=c.CREAM_STL)
    for x, y, col in ((5, 84, c.WINE), (5, 106, c.BOTTLE), (195, 76, c.BOTTLE), (195, 116, c.WINE)):
        d.rectangle((x - 1, y - 5, x + 1, y + 5), fill=col, outline=c.INK)
        d.point((x, y), fill=c.SILVER_L)
    # benches by the front wall: dark wood, wine cushions
    for x0 in (38, 138):
        d.rectangle((x0, 124, x0 + 24, 132), fill=c.WOOD_D, outline=c.INK)
        d.rectangle((x0 + 2, 125, x0 + 22, 129), fill=c.WINE_L)
        for x in range(x0 + 6, x0 + 22, 6):
            d.line((x, 125, x, 129), fill=c.WINE)
    # the west alcove: the door to the gallery, a small bench, silver urns with magenta roses
    d.rectangle((4, 88, 7, 104), fill=c.BOTTLE, outline=c.INK)
    d.point((6, 96), fill=c.SILVER_L)
    d.rectangle((12, 72, 22, 76), fill=c.WOOD_D, outline=c.INK)
    for x, y in ((11, 76), (11, 114)):
        d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=c.SILVER, outline=c.INK)
        d.point((x, y - 1), fill=c.MAGENTA)
        d.point((x + 1, y + 1), fill=c.MAGENTA)
        d.point((x - 1, y), fill=c.BOTTLE_L)
    # the east alcove: the stairs down to the kitchen, darker as they go down, a cabinet
    for k in range(7):
        sh = 210 - k * 22
        d.rectangle((181, 83 + k * 4, 195, 86 + k * 4), fill=(sh, sh - 6, sh - 14), outline=c.INK)
    d.line((180, 82, 180, 112), fill=c.SILVER, width=2)
    d.rectangle((184, 72, 195, 80), fill=c.WOOD_D, outline=c.INK)
    d.rectangle((186, 74, 189, 78), fill=c.GLASS_L)
    d.rectangle((190, 74, 193, 78), fill=c.GLASS_L)
    d.rectangle((184, 113, 195, 119), fill=c.WOOD, outline=c.INK)
    # the front door
    c.dbl_door(d, 100, 135)
    # sconces on the side walls
    for x, y in ((25, 30), (175, 30), (25, 124), (175, 124)):
        c.glow(img, x, y, 6, a=60)
        d = ImageDraw.Draw(img)
        d.rectangle((x - 1, y - 1, x + 1, y + 1), fill=c.AMBER, outline=c.INK)
    return (img,)


def palace_gallery(office_door=True):
    """The palace's portrait gallery seen from above, after room 2 of the levels sheet: a long
    hall with a pale marble floor (so dark footprints show), a bottle-green runner down its
    length, gilded portraits of Julius and his family on the long walls, busts on plinths and
    in two niches, velvet ropes, benches, tall windows with wine curtains on the front wall,
    the door from the hall at the west end and a little side door at the east end. Where two
    Turtles lost their fight a curtain is torn down and a bust lies knocked over.

    With office_door, the green door into Julius's office is in the middle of the back wall
    (create_ambar_ledger_concept.py, sheet A): the two portraits that hung there move out to
    x=126 and x=162, and the sconce at x=146 becomes two lamps at x=137 and x=163."""
    W_, H_ = 300, 130
    poly = [(4, 14), (104, 14), (104, 4), (124, 4), (124, 14), (176, 14), (176, 4), (196, 4), (196, 14),
            (296, 14), (296, 120), (4, 120)]
    img = c.shaped_floor(W_, H_, poly, (246, 244, 238), "marble", seed=25)
    d = ImageDraw.Draw(img)
    GILT, GILT_D = (222, 186, 96), (160, 124, 52)
    # the runner: bottle green with a cream edge, end to end
    d.rectangle((8, 59, 292, 73), fill=c.BOTTLE_D)
    d.rectangle((8, 60, 292, 72), fill=c.BOTTLE)
    d.line((8, 62, 292, 62), fill=c.CREAM_STS)
    d.line((8, 70, 292, 70), fill=c.CREAM_STS)
    for x in range(16, 290, 14):
        d.point((x, 66), fill=c.SILVER_L)
        d.point((x + 7, 65), fill=c.BOTTLE_L)
        d.point((x + 7, 67), fill=c.BOTTLE_L)

    def portrait(x, y, w=12, h=10, k=0):
        """A gilded frame round a portrait: Julius in cream, or one of his family."""
        d.rectangle((x, y, x + w, y + h), fill=GILT, outline=c.INK)
        d.rectangle((x + 1, y + 1, x + w - 1, y + h - 1), outline=GILT_D)
        d.rectangle((x + 2, y + 2, x + w - 2, y + h - 2), fill=((60, 50, 64), (40, 60, 52), (70, 40, 50))[k % 3])
        mx = x + w // 2
        suit = (c.CREAM_ST, c.WINE_L, c.BOTTLE_L, c.SILVER)[k % 4]
        d.rectangle((mx - 1, y + 3, mx + 1, y + 4), fill=(222, 170, 130))
        d.rectangle((mx - 2, y + 5, mx + 2, y + h - 2), fill=suit)
        if k % 4 == 0:
            d.rectangle((mx - 2, y + 2, mx + 2, y + 2), fill=c.CREAM_ST)          # Julius's hat
            d.point((mx, y + 6), fill=c.WINE)

    # portraits on the back wall, and smaller ones between the windows on the front wall
    back = (14, 34, 54, 74, 126, 162, 214, 234, 254, 274) if office_door else (14, 34, 54, 74, 134, 154, 214, 234, 254, 274)
    for k, x in enumerate(back):
        portrait(x, 3, k=k)
    for k, x in enumerate((36, 96, 186, 246)):
        portrait(x, 121, w=10, h=8, k=k + 1)
    # the niches with a bust each, and busts on plinths by the back wall
    def bust(x, y):
        d.rectangle((x - 6, y - 4, x + 6, y + 6), fill=c.CREAM_STS, outline=c.INK)
        d.rectangle((x - 5, y - 3, x + 5, y + 5), fill=c.CREAM_STL)
        d.ellipse((x - 4, y - 3, x + 4, y + 3), fill=c.STONE_L, outline=c.INK)
        d.ellipse((x - 2, y - 2, x + 2, y + 1), fill=c.WHITE)
    for x in (114, 186):
        d.rectangle((105, 5, 123, 14) if x < 150 else (177, 5, 195, 14), fill=c.CREAM_STS)
        bust(x, 9)
    for x in (60, 240):
        bust(x, 22)
    # velvet ropes on silver posts before the portraits
    for x0, x1 in ((24, 92), (208, 276)):
        for x in range(x0, x1 + 1, 17):
            d.ellipse((x - 2, 26, x + 2, 30), fill=c.SILVER, outline=c.INK)
        for x in range(x0, x1, 17):
            d.arc((x, 24, x + 17, 32), 20, 160, fill=c.WINE)
    # tall windows on the front wall, wine curtains either side; the second one's west
    # curtain is torn down and lies on the floor
    for k, x in enumerate((16, 66, 126, 166, 216, 266)):
        d.rectangle((x, 117, x + 14, 121), fill=c.GLASS_L, outline=c.INK)
        d.line((x + 7, 117, x + 7, 121), fill=c.SILVER_D)
        c.glow(img, x + 7, 112, 8, color=(250, 244, 220), a=45)
        d = ImageDraw.Draw(img)
        if k == 1:
            d.rectangle((x + 13, 112, x + 16, 120), fill=c.WINE, outline=c.INK)
            d.polygon([(x - 6, 108), (x + 6, 104), (x + 10, 112), (x + 2, 116), (x - 8, 114)], fill=c.WINE, outline=c.INK)
            d.line((x - 4, 110, x + 6, 108), fill=c.WINE_L)
            d.line((x - 2, 113, x + 4, 111), fill=c.WINE_D)
            d.rectangle((x - 3, 117, x - 1, 120), fill=c.WINE_D)                 # the torn stub
        else:
            d.rectangle((x - 3, 112, x, 120), fill=c.WINE, outline=c.INK)
            d.rectangle((x + 14, 112, x + 17, 120), fill=c.WINE, outline=c.INK)
    # benches along the front wall
    for x0 in (92, 184, 236):
        d.rectangle((x0, 106, x0 + 28, 113), fill=c.WOOD_D, outline=c.INK)
        d.rectangle((x0 + 2, 107, x0 + 26, 111), fill=c.BOTTLE_L)
    # the knocked-over bust: an empty plinth on its side and the head rolled away, chips of marble
    d.rectangle((100, 80, 113, 87), fill=c.CREAM_STS, outline=c.INK)
    d.line((101, 82, 112, 82), fill=c.CREAM_STL)
    d.ellipse((90, 88, 97, 94), fill=c.STONE_L, outline=c.INK)
    d.point((93, 90), fill=c.WHITE)
    for x, y in ((98, 92), (104, 91), (88, 84), (110, 92)):
        d.point((x, y), fill=c.STONE)
    # the door from the hall, and the little side door at the far end
    d.rectangle((3, 58, 7, 74), fill=c.BOTTLE, outline=c.INK)
    d.point((6, 66), fill=c.SILVER_L)
    d.rectangle((292, 56, 297, 76), fill=c.WOOD_D, outline=c.INK)
    d.point((293, 66), fill=c.SILVER_L)
    # sconces along the back wall
    for x in (44, 94, 137, 163, 204, 264) if office_door else (44, 94, 146, 204, 264):
        c.glow(img, x, 17, 6, a=55)
        d = ImageDraw.Draw(img)
        d.rectangle((x - 1, 15, x + 1, 17), fill=c.AMBER, outline=c.INK)
    if office_door:
        import create_ambar_ledger_concept as lc
        lc.office_door(d)
    return (img,)


def ballroom_outline():
    """The room's outline after the concept: a round hall, two west alcoves, the stage bay in
    the north, the north-east nook, the foyer in the south and the straight street wall east."""
    m = Image.new("L", (BALL_W, BALL_H), 0)
    d = ImageDraw.Draw(m)
    d.ellipse((40, 30, 400, 270), fill=255)
    d.rounded_rectangle((300, 40, BALL_WALL_X1 - 1, 264), 24, fill=255)
    d.ellipse((14, 68, 74, 134), fill=255)
    d.ellipse((14, 168, 74, 234), fill=255)
    d.ellipse((150, 6, 290, 84), fill=255)
    d.rounded_rectangle((188, 250, 292, 296), 12, fill=255)
    d.ellipse((330, 18, 400, 70), fill=255)
    return m


def ballroom_floor_mask():
    return ballroom_outline().filter(ImageFilter.MinFilter(11))


# What stands on the floor (game pixels): boxes, circles (x, y, r) and the balcony's polygon.
BALL_COLUMNS = ((146, 72), (294, 72), (80, 128), (80, 172), (130, 232), (330, 238), (178, 254), (284, 254),
                (410, 82), (410, 128), (410, 226), (355, 48), (112, 100), (108, 218))
BALL_TABLES = ((44, 201), (96, 204), (364, 84), (372, 228))
BALL_PLANTS = ((100, 76), (368, 32), (178, 58), (262, 58), (198, 280), (262, 280))
BALL_PEDESTALS = ((66, 152), (386, 150))
BALL_BUFFET = ((278, 244, 322, 254), (330, 254, 388, 260))


def balcony_polygon():
    pts_o, pts_i = [], []
    for a in range(106, 142, 3):
        cs, sn = math.cos(math.radians(a)), math.sin(math.radians(a))
        pts_o.append((220 + 170 * cs, 150 + 110 * sn))
        pts_i.append((220 + 158 * cs, 150 + 98 * sn))
    return pts_o, pts_i


def ballroom_walk():
    """Open floor: the outline's floor west of the street wall, less what stands on it."""
    m = ballroom_floor_mask()
    d = ImageDraw.Draw(m)
    d.rectangle((BALL_WALL_X0, 0, BALL_W, BALL_H), fill=0)
    d.rectangle((168, 4, 272, 25), fill=0)                       # the stage's back curtain
    d.rectangle((216, 24, 244, 44), fill=0)                      # Julius's armchair
    d.rounded_rectangle((18, 84, 62, 120), 6, fill=0)            # the orchestra's platform
    for x, y in BALL_COLUMNS:
        d.rectangle((x - 6, y - 7, x + 6, y + 6), fill=0)
    for x, y in BALL_TABLES:
        d.ellipse((x - 17, y - 17, x + 17, y + 17), fill=0)
    for x, y in BALL_PLANTS:
        d.rectangle((x - 6, y - 5, x + 6, y + 7), fill=0)
    for x, y in BALL_PEDESTALS:
        d.rectangle((x - 5, y - 10, x + 5, y + 7), fill=0)
    for box in BALL_BUFFET:
        d.rectangle((box[0] - 2, box[1] - 2, box[2] + 2, box[3] + 3), fill=0)
    po, pi = balcony_polygon()
    d.polygon(po + pi[::-1], fill=0)
    d.line(po, fill=0, width=6)
    d.rectangle((212, 276, 248, 296), fill=0)                    # the service stairs down
    return m


def ballroom():
    """The ballroom seen from above, after the approved concept: marble floor, a dance floor of
    cream and green diamonds in a wine ring, a wine runner from the service stairs to the stage,
    the stage bay with Julius's armchair and a wine curtain, the orchestra corner (piano, harp),
    the table alcove, the north-east nook, the balcony along the south-west wall, the buffet,
    silver columns, three chandeliers, plants, pedestals, and the straight street wall in the
    east with windows and wine curtains. East of it the street: a grass verge, cobbles, lamp
    posts and the edges of mushroom-cap houses."""
    rng = random.Random(5)
    img = Image.new("RGBA", (BALL_W, BALL_H), (0, 0, 0, 0))
    # the street
    sd = ImageDraw.Draw(img)
    x0, x1 = BALL_STREET
    sd.rectangle((x0, 0, x1 - 1, BALL_H - 1), fill=bc.COBBLE)
    sd.rectangle((x0, 0, x0 + 5, BALL_H - 1), fill=bc.GRASS)
    for y in range(6, BALL_H, 22):
        sd.ellipse((x0 + 1, y, x0 + 6, y + 5), fill=(60, 120, 56))
    for _ in range(700):
        x, y = rng.randrange(x0 + 6, x1), rng.randrange(BALL_H)
        sd.rectangle((x, y, x + 2, y + 1), fill=rng.choice([bc.COBBLE_D, (150, 138, 124), (112, 100, 90)]))
    for y in range(0, BALL_H, 7):                                 # cobble joints
        sd.line((x0 + 6, y, x1 - 1, y), fill=(118, 106, 96))
    for y, col in ((22, (214, 90, 64)), (118, (230, 170, 60)), (286, (120, 80, 170))):   # houses' caps at the edge
        sd.ellipse((x1 - 14, y - 16, x1 + 18, y + 16), fill=col, outline=bc.INK)
        sd.ellipse((x1 - 9, y - 8, x1 - 4, y - 3), fill=bc.CREAM_C)
        sd.ellipse((x1 - 6, y + 4, x1 - 2, y + 8), fill=bc.CREAM_C)
    for y in (66, 250):                                           # lamp posts
        sd.ellipse((x1 - 17, y + 6, x1 - 9, y + 10), fill=(90, 82, 76))
        sd.rectangle((x1 - 14, y - 6, x1 - 12, y + 8), fill=bc.IRONLAMP)
        sd.ellipse((x1 - 17, y - 10, x1 - 9, y - 3), fill=bc.AMBER, outline=bc.INK)
    # the room: outline, stone wall band, floor
    out = ballroom_outline()
    fl = ballroom_floor_mask()
    room = Image.new("RGBA", (BALL_W, BALL_H), bc.INK + (255,))
    stone = Image.new("RGBA", (BALL_W, BALL_H), bc.STONE + (255,))
    floor = Image.new("RGBA", (BALL_W, BALL_H))
    px = floor.load()
    for y in range(BALL_H):
        for x in range(BALL_W):
            px[x, y] = bc.floor_tile(x, y) + (255,)
    img.paste(room, (0, 0), out)
    img.paste(stone, (0, 0), out.filter(ImageFilter.MinFilter(3)))
    img.paste(floor, (0, 0), fl)
    d = ImageDraw.Draw(img, "RGBA")
    # the street wall, one tile thick and straight along the outline's straight run: stone
    # courses, ink on both faces
    y0, y1 = BALL_WALL_Y0, BALL_WALL_Y1 - 1
    d.rectangle((BALL_WALL_X0, y0, BALL_WALL_X1 - 1, y1), fill=bc.STONE)
    for y in range(y0 + 2, y1, 6):
        d.line((BALL_WALL_X0 + 1, y, BALL_WALL_X1 - 2, y), fill=bc.MORTAR)
        xo = BALL_WALL_X0 + (2 if (y // 6) % 2 else 5)
        d.line((xo, y + 1, xo, y + 5), fill=bc.MORTAR)
    d.line((BALL_WALL_X0, y0, BALL_WALL_X0, y1), fill=bc.INK)
    d.line((BALL_WALL_X1 - 1, y0, BALL_WALL_X1 - 1, y1), fill=bc.INK)
    d.line((BALL_WALL_X0 + 1, y0, BALL_WALL_X0 + 1, y1), fill=bc.STONE_L)
    # windows in the street wall, wine curtains either side (none where it will break)
    for y in (70, 98, 126, 210, 234):
        d.rectangle((BALL_WALL_X0 + 2, y, BALL_WALL_X1 - 3, y + 13), fill=(190, 226, 236), outline=bc.SILVER_D)
        d.line((BALL_WALL_X0 + 4, y, BALL_WALL_X0 + 4, y + 13), fill=bc.SILVER_D)
        bc.curtain_v(d, BALL_WALL_X0 - 4, y - 3, y + 3, 3)
        bc.curtain_v(d, BALL_WALL_X0 - 4, y + 11, y + 17, 3)
    for y in (146, 208):                                          # silver wall lamps either side of the break
        d.ellipse((BALL_WALL_X0 - 4, y - 2, BALL_WALL_X0, y + 2), fill=bc.AMBER, outline=bc.INK)
    bc.carpet(d)
    bc.stage(d)
    bc.orchestra(d)
    bc.balcony(d)
    # the service stairs down in the foyer
    for k in range(5):
        sh = 210 - k * 26
        d.rectangle((214, 278 + k * 3, 246, 280 + k * 3), fill=(sh, sh - 8, sh - 20), outline=bc.INK)
    d.line((212, 277, 212, 294), fill=bc.SILVER, width=2)
    d.line((248, 277, 248, 294), fill=bc.SILVER, width=2)
    for x, y in BALL_TABLES:
        bc.table(d, x, y)
    for box, seed in zip(BALL_BUFFET, (11, 12)):
        bc.long_table(d, *box, seed)
    for x, y in BALL_PLANTS:
        if (x, y) not in ((178, 58), (262, 58)):                  # the stage's two are drawn with it
            bc.plant(d, x, y)
    for x, y in BALL_PEDESTALS:
        bc.pedestal(d, x, y)
    lights = Image.new("RGBA", img.size, (0, 0, 0, 0))            # the chandeliers' light, blended over the floor
    for x, y in ((135, 150), (325, 150), (230, 150)):
        bc.chandelier(ImageDraw.Draw(lights, "RGBA"), x, y)
    img.alpha_composite(lights)
    d = ImageDraw.Draw(img, "RGBA")
    for x, y in BALL_COLUMNS:
        bc.column(d, x, y)
    return (img,)


def palace_kitchen(low_door=True):
    """The palace's basement kitchen seen from above, after room 3 of the levels sheet: a row
    of stoves along the back wall, the stairs up to the hall beside them, three long tables
    with a pot rack hanging over the middle one, shelves on the west wall, barrels and sacks,
    a pantry nook open to the kitchen in the south-west corner and the service stairs up to the ballroom, boarded up.
    With low_door, the pantry shelf is cut at x 29-41 and a low door into the empty cell is in
    the wall behind the gap (create_ambar_ledger_concept.py, sheet D)."""
    poly = [(4, 4), (196, 4), (196, 124), (54, 124), (54, 136), (4, 136)]
    img = c.shaped_floor(200, 140, poly, (206, 202, 192), "tiles", seed=23)
    d = ImageDraw.Draw(img)
    # the stoves: iron ranges with burners, oven doors and a copper hood strip
    d.rectangle((6, 6, 155, 24), fill=c.IRON, outline=c.INK)
    d.line((6, 7, 155, 7), fill=c.COPPER)
    for k, x in enumerate(range(8, 150, 18)):
        d.rectangle((x, 9, x + 16, 23), fill=(66, 70, 78), outline=c.INK)
        for bx in (x + 2, x + 9):
            d.ellipse((bx, 10, bx + 5, 15), fill=(30, 26, 30), outline=c.COPPER)
            d.point((bx + 2, 12), fill=c.ORANGE if (k + bx) % 3 else c.RED)
        d.rectangle((x + 3, 17, x + 13, 22), fill=(40, 40, 46), outline=c.INK)
        d.line((x + 5, 19, x + 11, 19), fill=c.ORANGE)
        if k % 2:
            d.ellipse((x + 2, 9, x + 8, 15), fill=c.COPPER, outline=c.INK)       # a pot on the burner
            d.point((x + 4, 11), fill=c.COPPER_L)
    for x in range(14, 150, 22):                                              # steam
        c.glow(img, x, 8, 4, color=(250, 250, 246), a=70)
    d = ImageDraw.Draw(img)
    # the stairs up to the hall, beside the stoves
    for k in range(6):
        sh = 120 + k * 18
        d.rectangle((158, 6 + k * 4, 194, 9 + k * 4), fill=(sh, sh - 10, sh - 22), outline=c.INK)
    d.line((157, 6, 157, 28), fill=c.SILVER, width=2)
    # the long tables, scrubbed wood, with bowls, boards and knives
    rng = random.Random(23)
    for x0, y0, x1, y1 in ((30, 48, 100, 60), (112, 48, 182, 60), (60, 82, 150, 94)):
        d.rectangle((x0, y0, x1, y1), fill=c.WOOD_L, outline=c.INK)
        d.line((x0 + 1, y0 + 4, x1 - 1, y0 + 4), fill=c.WOOD)
        d.line((x0 + 1, y0 + 8, x1 - 1, y0 + 8), fill=c.WOOD)
        for x in range(x0 + 4, x1 - 6, 13):
            what = rng.randint(0, 3)
            if what == 0:
                d.ellipse((x, y0 + 3, x + 6, y0 + 8), fill=c.WHITE, outline=c.INK)
                d.point((x + 3, y0 + 5), fill=rng.choice((c.RED, c.ORANGE, c.YELLOW, c.KIWI_G)))
            elif what == 1:
                d.rectangle((x, y0 + 3, x + 7, y0 + 8), fill=c.WOOD, outline=c.INK)
                d.point((x + 2, y0 + 5), fill=c.KIWI_G)
            elif what == 2:
                d.line((x, y0 + 6, x + 6, y0 + 6), fill=c.SILVER_L)
                d.point((x + 6, y0 + 6), fill=c.INK)
    # the pot rack hanging over the middle table
    d.rectangle((70, 78, 140, 98), outline=c.IRON)
    for x in range(74, 138, 9):
        d.line((x + 2, 78, x + 2, 80), fill=c.INK)
        d.ellipse((x, 80, x + 6, 86), fill=c.COPPER, outline=c.INK)
        d.point((x + 2, 81), fill=c.COPPER_L)
    for x in range(78, 138, 12):
        d.ellipse((x, 92, x + 5, 97), fill=c.COPPER, outline=c.INK)
    # shelves on the west wall: jars, plates, herbs
    d.rectangle((5, 30, 15, 99), fill=c.WOOD_D, outline=c.INK)
    for y in range(34, 98, 7):
        d.line((6, y, 14, y), fill=c.WOOD_L)
        d.rectangle((7, y - 4, 9, y - 1), fill=rng.choice((c.GLASS_L, c.YELLOW, c.KIWI_G, c.WINE_L)), outline=c.INK)
        d.point((12, y - 2), fill=c.WHITE)
    # barrels on the east wall
    for y in (62, 75, 88):
        img.alpha_composite(c.barrel(), (184, y))
    d = ImageDraw.Draw(img)
    # sacks of flour and mushrooms by the front wall
    def sack(x, y):
        d.ellipse((x, y, x + 9, y + 10), fill=(210, 190, 150), outline=c.INK)
        d.line((x + 3, y + 2, x + 6, y + 2), fill=(160, 140, 100))
    for x in range(100, 142, 9):
        sack(x, 114)
    # the pantry nook: the stub of a wall, shelves of jars and a sack, open to the kitchen
    d.rectangle((4, 100, 14, 107), fill=c.CREAM_STS, outline=c.INK)
    d.rectangle((5, 110, 12, 135), fill=c.WOOD_D, outline=c.INK)
    for y in range(114, 134, 5):
        d.rectangle((6, y - 3, 11, y), fill=rng.choice((c.YELLOW, c.RED, c.KIWI_G, c.ORANGE)), outline=c.INK)
    d.rectangle((14, 128, 52, 135), fill=c.WOOD_D, outline=c.INK)
    for x in range(16, 50, 6):
        d.ellipse((x, 128, x + 4, 132), fill=rng.choice((c.WHITE, c.YELLOW, c.COPPER)), outline=c.INK)
    sack(46, 117)
    d.line((5, 104, 13, 104), fill=c.KIWI_G)                                  # herbs drying on the wall
    for x in range(6, 13, 3):
        d.line((x, 104, x, 107), fill=c.BOTTLE_L)
    # the service stairs up to the ballroom, boarded up
    for k in range(4):
        sh = 190 - k * 20
        d.rectangle((158, 111 + k * 3, 194, 113 + k * 3), fill=(sh, sh - 10, sh - 22), outline=c.INK)
    d.line((158, 111, 194, 122), fill=c.WOOD_L, width=2)
    d.line((158, 122, 194, 111), fill=c.WOOD_L, width=2)
    for x, y in ((160, 112), (192, 112), (160, 120), (192, 120)):
        d.point((x, y), fill=c.INK)
    # lamps on the walls
    for x, y in ((40, 28), (140, 28), (196, 44), (4, 116)):
        c.glow(img, x, y, 6, a=60)
        d = ImageDraw.Draw(img)
        d.rectangle((x - 1, y - 1, x + 1, y + 1), fill=c.AMBER, outline=c.INK)
    if low_door:
        import create_ambar_ledger_concept as lc
        img = lc.add_low_door(img)
    return (img,)


def tower_top():
    """The watch tower's top seen from above, in the cap walk's manner: the blue cap round a
    wooden deck inside a low stalk-stone parapet, a hatch with a ladder down, a lantern."""
    rng = random.Random(41)
    img = Image.new("RGBA", (104, 80), (196, 224, 236, 255))
    d = ImageDraw.Draw(img)
    for x, y in ((14, 76), (90, 4), (98, 70)):                               # the street far below
        d.ellipse((x - 18, y - 5, x + 18, y + 6), fill=c.GRASS_S)
    d.ellipse((1, 1, 102, 78), fill=c.BLUE, outline=c.INK)
    d.ellipse((5, 4, 98, 75), outline=c.shade(c.BLUE, 40))
    for _ in range(10):
        a = rng.uniform(0, 2 * math.pi)
        sx, sy = 52 + 46 * math.cos(a), 40 + 35 * math.sin(a)
        d.ellipse((sx - 2, sy - 2, sx + 2, sy + 2), fill=c.shade(c.BLUE, 80))
    d.rectangle((8, 6, 95, 73), fill=c.STALK, outline=c.INK)                 # the parapet
    d.rectangle((8, 6, 95, 8), fill=c.STALK_S)
    for x in range(12, 94, 8):
        d.line((x, 6, x, 8), fill=c.STALK_D)
    d.rectangle((11, 9, 92, 70), fill=c.WOOD_L, outline=c.INK)                # the deck
    for x in range(15, 92, 4):
        d.line((x, 10, x, 69), fill=c.WOOD)
    for k, y in enumerate(range(18, 69, 12)):
        for x in range(13 + (k % 2) * 8, 90, 16):
            d.point((x, y), fill=c.WOOD_D)
    d.rectangle((15, 55, 28, 68), fill=c.WOOD_D, outline=c.INK)               # the hatch and its ladder
    for y in range(57, 68, 3):
        d.line((17, y, 26, y), fill=c.WOOD_L)
    d.line((17, 56, 17, 67), fill=c.WOOD)
    d.line((26, 56, 26, 67), fill=c.WOOD)
    d.rectangle((84, 11, 90, 18), fill=c.STONE, outline=c.INK)                # a lantern on the corner
    d.rectangle((85, 12, 89, 16), fill=c.AMBER)
    d.point((87, 14), fill=c.AMBER_L)
    c.glow(img, 87, 14, 6, a=60)
    return (img,)



# ---------- the palace grounds ----------

def palace_parts():
    """Julius's walled grounds as in create_ambar_concept.palace(), OFF px deeper: the palace,
    its back garden and side walls stay at the top, the front garden and the front wall
    move down. Returns the floor (for the backdrop), the standing sprites as (bottom, image,
    x, kind) in grounds pixels, and the blocked shapes."""
    PW, PCX = c.PW, c.PCX
    rng = random.Random(11)
    floor, d = c.canvas(PW, PH2)
    back = 6
    G2 = G + OFF                  # where the concept's front garden starts, moved down
    grounds = [(0, back), (PW - 1, back), (PW - 1, PH2 - 31), (PW - 31, PH2 - 1), (30, PH2 - 1), (0, PH2 - 31)]
    pave = Image.new("RGBA", (PW, PH2), c.CREAM_ST)
    pd = ImageDraw.Draw(pave)
    for y in range(0, PH2, 8):
        pd.line((0, y, PW, y), fill=c.CREAM_STS)
        for x in range((y // 8 % 2) * 8, PW, 16):
            pd.line((x, y, x, y + 8), fill=c.CREAM_STS)
    for _ in range(260 * PH2 // c.PH):
        x, y = rng.randint(0, PW), rng.randint(0, PH2)
        pd.rectangle((x, y, x + 2, y + 1), fill=rng.choice((c.CREAM_STL, c.CREAM_STL, c.CREAM_STS)))
    m = Image.new("L", (PW, PH2), 0)
    ImageDraw.Draw(m).polygon(grounds, fill=255)
    floor.paste(pave, (0, 0), m)
    d = ImageDraw.Draw(floor)
    # back wall and side walls
    d.rectangle((0, back, PW - 1, back + 10), fill=c.CREAM_ST, outline=c.INK)
    d.rectangle((0, back, PW - 1, back + 3), fill=c.CREAM_STL, outline=c.INK)
    d.line((1, back + 1, PW - 2, back + 1), fill=c.SILVER)
    for x in range(10, PW - 4, 10):
        d.line((x, back + 4, x, back + 9), fill=c.CREAM_STS)
    for x in (0, PW - 7):
        d.rectangle((x, back, x + 6, PH2 - 31), fill=c.CREAM_STL, outline=c.INK)
        d.line((x + 3, back + 1, x + 3, PH2 - 32), fill=c.SILVER)
    # the back garden, as in the concept (nobody gets behind the palace)
    c.lawn(d, 22, 24, 78, 44)
    c.lawn(d, 88, 24, 146, 44)
    c.topiary(d, 50, 40)
    c.topiary(d, 117, 40)
    c.pool(d, 30, 54, 140, 66)
    c.statue(d, 20, 76)
    c.statue(d, 150, 76)
    c.flower_bed(d, 30, 72, 140, 80, 1)
    c.lawn(d, 294, 24, 350, 44)
    c.lawn(d, 360, 24, 418, 44)
    c.topiary(d, 322, 40)
    c.topiary(d, 389, 40)
    c.flower_bed(d, 294, 56, 330, 80, 2)
    c.flower_bed(d, 384, 56, 420, 80, 3)
    c.gazebo(d, 357, 80)
    c.flower_bed(d, 160, 22, 280, 30, 4)
    for x in (156, 284):
        c.topiary(d, x, 34, 4)
    sprites, blocked = [], []

    def standing(draw, bottom, box):
        """Draws one standing thing on its own layer and keeps it as a sprite."""
        layer, ld = c.canvas(PW, PH2)
        draw(ld, layer)
        bb = layer.getbbox()
        if bb:
            sprites.append((bottom, layer.crop(bb), bb[0], "palace"))
        if box:
            blocked.append(box)

    cones = []
    for x in (16, PW - 16):
        for base in range(100, PH2 - 40, 30):
            cones.append((x, base))
    for x, base in cones:
        if base <= G + 2:
            c.cone_tree(d, x, base, 18)
        else:
            standing(lambda ld, _l, x=x, base=base: c.cone_tree(ld, x, base, 18), base, (x - 4, base - 5, x + 4, base))
    # the palace
    h = c.house()
    floor.alpha_composite(h, (0, c.DY))
    d = ImageDraw.Draw(floor)
    floor.info["chimneys"] = [(x, y + c.DY) for x, y in h.info["chimneys"]]
    c.flower_bed(d, 36, G + 2, 180, G + 7, 5)
    c.flower_bed(d, PW - 181, G + 2, PW - 37, G + 7, 6)
    # the wine carpet from the steps to the gate
    d.rectangle((PCX - 7, G + 9, PCX + 7, PH2 - 14), fill=c.WINE)
    d.line((PCX - 7, G + 9, PCX - 7, PH2 - 14), fill=c.WINE_D)
    d.line((PCX + 7, G + 9, PCX + 7, PH2 - 14), fill=c.WINE_D)
    d.line((PCX - 5, G + 10, PCX - 5, PH2 - 14), fill=c.SILVER_D)
    d.line((PCX + 5, G + 10, PCX + 5, PH2 - 14), fill=c.SILVER_D)
    # the front garden, either side of the carpet, in front of the wall
    for side in (-1, 1):
        def X(a, b):
            return (PCX + side * a, PCX + side * b) if side > 0 else (PCX - b, PCX - a)
        xa, xb = X(112, 180)
        c.lawn(d, xa, G2 + 12, xb, PH2 - 18)
        sx = (xa + xb) // 2
        standing(lambda ld, _l, sx=sx: c.statue(ld, sx, PH2 - 22), PH2 - 22, (sx - 6, PH2 - 31, sx + 6, PH2 - 22))
        xa, xb = X(32, 104)
        c.flower_bed(d, xa, G2 + 12, xb, G2 + 22, 7 + side)

        def hedge_row(ld, _l, xa=xa, xb=xb):
            ld.rectangle((xa, PH2 - 26, xb, PH2 - 20), fill=c.HEDGE_D, outline=c.INK)
            ld.line((xa + 1, PH2 - 25, xb - 1, PH2 - 25), fill=c.HEDGE_L)
            for x in (xa + 8, (xa + xb) // 2, xb - 8):
                c.topiary(ld, x, PH2 - 24, 4)
        standing(hedge_row, PH2 - 20, (xa, PH2 - 27, xb, PH2 - 20))
    for x in (-20, 20):
        for base in (G + 14, PH2 - 16):
            standing(lambda ld, layer, x=x, base=base: c.lantern(ImageDraw.Draw(layer), layer, PCX + x, base, 10),
                     base, (PCX + x - 2, base - 3, PCX + x + 2, base))

    # the low front wall with the iron gate, standing open; the paving in the gap is floor
    def front_wall(ld, layer):
        ld.rectangle((30, PH2 - 13, PW - 31, PH2 - 1), fill=c.CREAM_ST, outline=c.INK)
        ld.rectangle((30, PH2 - 13, PW - 31, PH2 - 10), fill=c.CREAM_STL, outline=c.INK)
        ld.line((31, PH2 - 12, PW - 32, PH2 - 12), fill=c.SILVER)
        for x in range(34, PW - 31, 10):
            ld.line((x, PH2 - 9, x, PH2 - 2), fill=c.CREAM_STS)
        ld.line((31, PH2 - 6, PW - 32, PH2 - 6), fill=c.CREAM_STS)
        for sx, ex in ((0, 30), (PW - 1, PW - 31)):
            ld.polygon([(sx, PH2 - 31), (ex, PH2 - 13), (ex, PH2 - 1), (sx, PH2 - 19)], fill=c.CREAM_ST, outline=c.INK)
            ld.line((sx, PH2 - 30, ex, PH2 - 12), fill=c.SILVER)
        ld.rectangle((PCX - 15, PH2 - 14, PCX + 15, PH2 - 1), fill=(0, 0, 0, 0))
        for x in (PCX - 23, PCX + 15):
            ld.rectangle((x, PH2 - 30, x + 8, PH2 - 1), fill=c.CREAM_ST, outline=c.INK)
            ld.rectangle((x - 1, PH2 - 32, x + 9, PH2 - 29), fill=c.SILVER, outline=c.INK)
            ld.rectangle((x + 6, PH2 - 29, x + 7, PH2 - 2), fill=c.CREAM_STS)
            c.lantern(ImageDraw.Draw(layer), layer, x + 4, PH2 - 32, 2)
        for side in (-1, 1):
            xa, xb = PCX + side * 15, PCX + side * 9
            for x in range(min(xa, xb), max(xa, xb) + 1, 2):
                ld.line((x, PH2 - 26 + abs(x - xa) // 2, x, PH2 - 3), fill=c.IRON)
                ld.point((x, PH2 - 27 + abs(x - xa) // 2), fill=c.SILVER_L)
            ld.line((xa, PH2 - 20, xb, PH2 - 18), fill=c.IRON)
            ld.line((xa, PH2 - 8, xb, PH2 - 7), fill=c.IRON)
    standing(front_wall, PH2 - 1, None)
    d.rectangle((PCX - 15, PH2 - 14, PCX + 15, PH2 - 1), fill=c.CREAM_ST)
    d.rectangle((PCX - 13, PH2 - 14, PCX + 13, PH2 - 1), fill=c.CREAM_STS)
    for x in range(PCX - 13, PCX + 14, 6):
        d.line((x, PH2 - 14, x, PH2 - 1), fill=c.CREAM_ST)
    # what blocks: the palace and everything behind it, the walls, the gate pillars
    blocked += [(0, 0, PW - 1, G + 1), (0, back, 7, PH2 - 31), (PW - 8, back, PW - 1, PH2 - 31),
                (30, PH2 - 13, PCX - 12, PH2 - 1), (PCX + 12, PH2 - 13, PW - 31, PH2 - 1),
                (PCX - 24, PH2 - 31, PCX - 14, PH2 - 1), (PCX + 14, PH2 - 31, PCX + 24, PH2 - 1)]
    for sx, ex in ((0, 30), (PW - 1, PW - 31)):
        blocked.append(("polygon", [(sx, PH2 - 32), (ex, PH2 - 14), (ex, PH2 - 1), (sx, PH2 - 18)]))
    return floor, sprites, blocked


# ---------- the outside ----------

def prop_kind(spr):
    """What a concept prop is, from its size (create_ambar_concept.put_decor)."""
    return {(11, 26): "lamp", (16, 16): "box_hedge", (10, 28): "banner", (22, 18): "puffball", (40, 34): "puffball",
            (34, 22): "bouncy", (10, 12): "barrel", (18, 14): "crates", (14, 30): "scarecrow", (30, 18): "bush",
            (30, 16): "cluster"}.get(spr.size, "prop")


def footprint(kind, x, bottom, spr):
    """The ground a prop stands on, blocked for walking; None if it can be walked over."""
    w, h = spr.size
    return {"lamp": (x + 3, bottom - 3, x + 7, bottom), "banner": (x + 3, bottom - 3, x + 7, bottom),
            "box_hedge": (x + 1, bottom - 7, x + 14, bottom), "barrel": (x + 1, bottom - 6, x + 8, bottom),
            "crates": (x, bottom - 7, x + 17, bottom), "scarecrow": (x + 5, bottom - 3, x + 9, bottom),
            "bush": (x + 5, bottom - 8, x + 25, bottom - 1), "stall": (x + 3, bottom - 12, x + 35, bottom),
            "fountain": (x + 2, bottom - 18, x + w - 3, bottom)}.get(kind)


def strip_items(taken, rng):
    """The outskirts above the concept's top edge: giant mushrooms and bushes on grass."""
    out = []

    def free(r):
        if r[0] < -20 or r[2] > OUT_W + 20 or r[1] < -6:
            return False
        if r[2] > PX - 20 and r[0] < PX + c.PW + 20:
            return False
        if 280 < r[2] and r[0] < 344:                     # the north gate road
            return False
        return not any(r[0] < q[2] and r[2] > q[0] and r[1] < q[3] and r[3] > q[1] for q in taken)
    for spr in LEFTOVER:
        for _ in range(4000):
            x = rng.randint(0, OUT_W - spr.width)
            b = rng.randint(spr.height - 6, OFF + 30)
            r = (x + c.M, b - spr.height + 1, x + spr.width - c.M, b + 2)
            if free(r):
                out.append((b, spr, x, "house"))
                taken.append(r)
                break
        else:
            raise AssertionError("no room in the outskirts for a house")
    bushes = 0
    for i in range(3000):
        is_bush = i % 5 == 0
        if is_bush and bushes >= 30:
            continue
        if is_bush:
            spr = c.bush(1500 + i)
        else:   # a wild mushroom of the outskirts, low enough that its cap is on the map
            spr = c.mush({"w": rng.randint(20, 34), "floors": rng.choice((1, 2, 2, 3)), "cap": rng.choice(c.CAPS),
                          "over": rng.randint(20, 40), "ch": rng.randint(16, 26), "seed": 1500 + i, "feat": {"wild"}})
        x = rng.randint(-20, OUT_W - spr.width + 20)
        b = rng.randint(14, OFF + 30)
        r = (x + (0 if is_bush else c.M), b - spr.height + 1, x + spr.width - (0 if is_bush else c.M), b + 2)
        if free(r):
            out.append((b, spr, x, "bush" if is_bush else "giant"))
            taken.append(r)
            bushes += is_bush
    return out


def watch_tower():
    """The concept's watch tower picture (create_ambar_concept.build_town, "watch")."""
    return town().named["watch"][4]


def lookout():
    """The small lookout that stays by the east gate: a short blue-capped post with a ladder."""
    return c.mush({"w": 20, "floors": 2, "cap": c.BLUE, "over": 16, "ch": 14, "seed": 7, "feat": {"lamp", "ladder"}})


def outside():
    """The outside: the ground picture, the sprites as (bottom, image, x, kind) and the walk
    mask (255 = open)."""
    t = town()
    # The watch tower moves to the west; the east gate keeps a small lookout on its spot.
    for i, (bottom, spr, x, kind, name) in enumerate(t.items):
        if name == "watch":
            post = lookout()
            t.items[i] = (bottom, post, x + spr.width // 2 - post.width // 2, kind, "lookout")
            tower = spr
    t.items.append((TOWER_BOTTOM, tower, TOWER_CX - tower.width // 2, "house", "watch"))
    # The fight spots get their open ground: filler houses, bushes and the market's stalls,
    # barrels and crates (none of the named places) whose footprint reaches into a spot's
    # rectangle move to the nearest free place just outside it.
    pts = outside_points()
    rects = [(pts[n][0] - FIGHT_W / 2, pts[n][1] - OFF - FIGHT_H / 2, pts[n][0] + FIGHT_W / 2, pts[n][1] - OFF + FIGHT_H / 2)
             for n in FIGHT_SPOTS if n != "luster_spot"]
    tx = TOWER_CX - tower.width // 2
    rects += [TOWER_FOOT, (tx + c.M, TOWER_BOTTOM - tower.height + 1, tx + tower.width - c.M, TOWER_BOTTOM)]

    def kind_of(item):
        _b, spr, _x, kind, name = item
        if name is not None and kind != "stall":
            return None
        if kind in ("house", "giant", "stall"):
            return kind
        if kind == "prop" and prop_kind(spr) in ("bush", "cluster", "barrel", "crates"):
            return prop_kind(spr)
        return None

    def ground_box(item):
        """What has to stay out of the fight rectangles: the stalk or the base."""
        bottom, spr, x, _kind, _name = item
        k = kind_of(item)
        if k in ("house", "giant"):
            return (x + c.M, bottom - spr.height + 9, x + spr.width - c.M, bottom)
        if k == "stall":
            return (x + 3, bottom - 12, x + 35, bottom)
        return (x, bottom - spr.height + 1, x + spr.width, bottom)

    def draw_box(item):
        """What must not overlap another sprite."""
        bottom, spr, x, kind, _name = item
        pad = c.M if kind in ("house", "giant") else 0
        return (x + pad, bottom - spr.height + 1, x + spr.width - pad, bottom + 1)

    def hits(a, b, grow=0):
        return a[0] - grow < b[2] and a[2] + grow > b[0] and a[1] - grow < b[3] and a[3] + grow > b[1]

    # Stalls may stand on the market, and on the edge of the square and the wide streets but
    # never within 12 px of their middle, nor on a narrow street.
    wide = Image.new("L", (c.W, c.H), 0)
    wd_ = ImageDraw.Draw(wide)
    narrow = Image.new("L", (c.W, c.H), 0)
    nd = ImageDraw.Draw(narrow)
    for pts_, w_ in c.road_paths():
        dr = wd_ if w_ >= 30 else nd
        dr.line(pts_, fill=255, width=w_ + 4, joint="curve")
        for px_, py_ in pts_:
            dr.ellipse((px_ - w_ / 2 - 2, py_ - w_ / 2 - 2, px_ + w_ / 2 + 2, py_ + w_ / 2 + 2), fill=255)
    wd_.polygon(c.PLAZA, fill=255)
    wd_.polygon(c.SQUARE, fill=255)
    core = wide.filter(ImageFilter.MinFilter(25))
    stall_block = ImageChops.lighter(core, narrow)
    plaza = Image.new("L", (c.W, c.H), 0)
    ImageDraw.Draw(plaza).polygon(c.PLAZA, fill=255)
    stall_block.paste(0, (0, 0), plaza)        # on the market itself the fight rectangle's band decides

    moving, kept = [], []
    for item in t.items:
        if kind_of(item) and any(hits(ground_box(item), r) for r in rects):
            moving.append(item)
        else:
            kept.append(item)
    boxes = [draw_box(i) for i in kept if i[3] != "special" or i[4] != "palace"]
    boxes.append((c.PALACE_X - 6, 0, c.PALACE_X + c.PW + 6, c.PALACE_BOTTOM + 2))
    def find_place(item, band):
        bottom, spr, x, kind, name = item
        small = kind_of(item) not in ("house", "giant")
        best = None
        for radius in range(4, 200 if kind_of(item) == "stall" else 480, 4):
            for dx in range(-radius, radius + 1, 4):
                for dy in (-radius, radius) if abs(dx) != radius else range(-radius, radius + 1, 4):
                    cand = (bottom + dy, spr, x + dx, kind, name)
                    g, b = ground_box(cand), draw_box(cand)
                    if b[0] < 4 or b[2] > c.W - 4 or b[1] < 4 or b[3] > c.H - 4:
                        continue
                    # a stall stays within 40 px of the market's rectangle and may stand in its
                    # outer band (24 px, or 40 px when nothing else is free)
                    if kind_of(item) == "stall" and not hits(g, rects[0], 40):
                        continue
                    if any(hits(g, r, band) for r in rects):
                        continue
                    if any(hits(b, q, 1 if small else 2) for q in boxes):
                        continue
                    # off the streets, the market and the square (stalls: at their edges), and in the town
                    gi = tuple(int(v) for v in g)
                    if (stall_block if kind_of(item) == "stall" else T.block).crop(gi).getbbox():
                        continue
                    if not small and T.allowed.crop(tuple(int(v) for v in g)).getextrema()[0] < 255:
                        continue
                    best = cand
                    break
                if best:
                    break
            if best:
                break
        return best

    for item in sorted(moving, key=lambda i: -i[1].width * i[1].height):
        bottom, spr, x, kind, name = item
        small = kind_of(item) not in ("house", "giant")
        best = None
        for band in ((-24, -40) if kind_of(item) == "stall" else (8,)):
            best = best or find_place(item, band)
        if best is None:
            if kind_of(item) in ("house", "giant"):
                LEFTOVER.append(spr)          # it goes to the outskirts strip instead
                MOVED.append((kind_of(item), x, bottom, "strip", ""))
            else:
                print("no place for", kind_of(item), "from", x, bottom)
            continue
        MOVED.append((kind_of(item), x, bottom, best[2], best[0]))
        kept.append(best)
        boxes.append(draw_box(best))
    t.items = kept
    concept_ground = Image.new("RGBA", (c.W, c.H), (0, 0, 0, 255))
    c.ground(concept_ground, t)
    ground = Image.new("RGBA", (OUT_W, OUT_H), (0, 0, 0, 255))
    # the outskirts strip, drawn like the concept's grass
    gd = ImageDraw.Draw(ground)
    gd.rectangle((0, 0, OUT_W, OFF + 40), fill=c.GRASS)
    rng = random.Random(512)
    for i in range(14):
        pts = c.blob(rng.randint(0, OUT_W), rng.randint(0, OFF), rng.randint(30, 100), rng.randint(18, 40), 700 + i)
        gd.polygon(pts, fill=rng.choice((c.GRASS_L, c.GRASS_S, c.GRASS_S, c.GRASS_D)))
    for _ in range(1200):
        x, y = rng.randint(0, OUT_W - 1), rng.randint(0, OFF + 20)
        col = rng.choice((c.GRASS_L, c.GRASS_S, c.GRASS_S, c.GRASS_D))
        gd.line((x, y, x, y - 2), fill=col)
        gd.point((x + 1, y - 1), fill=col)
    for _ in range(120):
        x, y = rng.randint(0, OUT_W - 1), rng.randint(0, OFF + 20)
        gd.rectangle((x, y, x + 1, y + 1), fill=rng.choice((c.WHITE, c.YELLOW, c.PINK, c.WHITE, (200, 150, 240))))
    # The concept's ground below; its top 24 rows fade into the strip over the grass, so
    # there is no straight seam (the streets stay as they are).
    road = c.road_mask()
    fade = Image.new("L", (c.W, c.H), 255)
    fdraw = ImageDraw.Draw(fade)
    for y in range(24):
        fdraw.line((0, y, c.W, y), fill=int(255 * y / 24))
    fade.paste(255, (0, 0), road)
    fade.paste(255, (PX, 0, PX + c.PW, 30))
    ground.paste(concept_ground, (0, OFF), fade)
    # the north gate road goes on to the top edge
    gd = ImageDraw.Draw(ground)
    top = c.road_paths()[7][0][-1]
    for extra, col in ((4, c.PATH_E), (0, c.PATH)):
        gd.line((top[0], OFF + 6, top[0] - 4, OFF // 2, top[0], -10), fill=col, width=28 + extra, joint="curve")
    for _ in range(300):
        x, y = rng.randint(int(top[0]) - 12, int(top[0]) + 10), rng.randint(0, OFF + 4)
        if ground.getpixel((x, y))[:3] == c.PATH:
            gd.rectangle((x, y, x + rng.randint(1, 3), y + 1), fill=rng.choice((c.PATH_D, c.PATH_L, c.PATH_L)))

    # the palace grounds
    floor, palace_sprites, palace_blocked = palace_parts()
    ground.alpha_composite(floor, (PX, 0))

    sprites = []   # (bottom, image, x, kind) on the map
    taken = []
    for bottom, spr, x, kind, name in t.items:
        if name == "palace":
            continue
        b = bottom + OFF
        if kind == "prop":
            kind = prop_kind(spr)
            if kind in ("puffball", "bouncy"):
                continue
        elif name == "fountain":
            kind = "fountain"
        elif name and name.startswith("lean"):
            kind = "lean"
        sprites.append((b, spr, x, kind))
        taken.append((x, b - spr.height + 1, x + spr.width, b))
    sprites += strip_items(taken, random.Random(99))
    for bottom, spr, x, kind in palace_sprites:
        sprites.append((bottom, spr, PX + x, kind))
    # shadows under the houses, as in the concept
    for bottom, spr, x, kind in sprites:
        if kind in ("house", "special", "giant", "lean", "fountain"):
            c.shadow(ground, x + c.M - 2, bottom - 4, x + spr.width - c.M + 10, bottom + 4)
    # chimney smoke from the first 40 chimneys, as in the concept, one picture each
    out = list(sprites)
    chimneys = []
    for bottom, spr, x, kind in sorted(sprites, key=lambda s: s[0]):
        if spr.info.get("chimney"):
            top_y = bottom - spr.height + 1
            chimneys.append((x + spr.info["chimney"][0], top_y + spr.info["chimney"][1], bottom))
    for cx, cy, bottom in chimneys[:40]:
        img, d = c.canvas(26, 26)
        ox, oy = cx - 7, cy - 22
        for k in range(4, -1, -1):
            r = 2 + k
            px, py = cx + k * 3 - ox, cy - k * 4 - oy
            d.ellipse((px - r, py - r, px + r, py + r), fill=(244, 244, 240, 200 - k * 30))
        out.append((bottom + 1, img, ox, "flat"))
    gsm = ImageDraw.Draw(ground)
    for cx, cy in floor.info["chimneys"]:
        sm = Image.new("RGBA", (40, 50), (0, 0, 0, 0))
        sd = ImageDraw.Draw(sm)
        for k in range(5):
            sd.ellipse((10 + k * 4 - 5, 40 - k * 6 - 5, 10 + k * 4 + 5, 40 - k * 6 + 5), fill=(250, 250, 246, 210 - k * 35))
        ground.alpha_composite(sm, (PX + cx - 10, cy - 40))
    # the rope bridges between the caps of the cap-walk row, drawn over both caps
    row = t.row
    for (cxa, ba, sa), (cxb, bb, sb) in zip(row, row[1:]):
        ya = ba - sa.height + 1 + sa.info["cap"][0] - sa.info["cap"][1] * 0.55
        yb = bb - sb.height + 1 + sb.info["cap"][0] - sb.info["cap"][1] * 0.55
        ra, rb = cxa + sa.width // 2 - c.M - 2, cxb - sb.width // 2 + c.M + 2
        yy = (ya + yb) / 2 + 6
        img, d = c.canvas(int(rb - ra) + 4, 12)
        d.line((0, 8, rb - ra, 8), fill=c.ROPE)
        d.line((0, 2, rb - ra, 2), fill=c.ROPE)
        n = max(2, int((rb - ra) // 3))
        for k in range(n):
            px = (rb - ra) * k / n
            d.rectangle((px, 5, px + 2, 9), fill=c.WOOD_L, outline=c.WOOD_D)
        bottom = max(ba, bb) + OFF + 1
        img2, _ = c.canvas(img.width, int(bottom - (yy + OFF - 6)) + 1)
        img2.alpha_composite(img, (0, 0))
        out.append((bottom, img2, int(ra), "flat"))

    # the walk mask
    mask = Image.new("L", (OUT_W, OUT_H), 255)
    md = ImageDraw.Draw(mask)
    md.rectangle(LASTA_BLOCK, fill=0)
    for b in palace_blocked:
        if b[0] == "polygon":
            md.polygon([(PX + x, y) for x, y in b[1]], fill=0)
        else:
            md.rectangle((PX + b[0], b[1], PX + b[2], b[3]), fill=0)
    for bottom, spr, x, kind in out:
        if kind in ("house", "giant", "special"):
            top_y = bottom - spr.height + 1
            solid = spr.getchannel("A").point(lambda a: 255 if a > 100 else 0)
            mask.paste(0, (int(x), int(top_y)), solid)
        elif kind == "lean":
            # The leaning giants by the palace walls block only their stalks: their caps
            # hang over the grounds and the street.
            top_y = bottom - spr.height + 1
            cbot = spr.info["cap"][0]
            solid = spr.getchannel("A").point(lambda a: 255 if a > 100 else 0).crop((0, cbot + 2, spr.width, spr.height))
            mask.paste(0, (int(x), int(top_y + cbot + 2)), solid)
        else:
            r = footprint(kind, x, bottom, spr)
            if r:
                md.rectangle(r, fill=0)
    # The streets stay open at least 16 px wide, through the stalks' edges if need be.
    for pts, width in c.road_paths():
        pts = [(x, y + OFF) for x, y in pts]
        wd = max(width, 16)
        md.line(pts, fill=255, width=wd, joint="curve")
        for p in pts:
            md.ellipse((p[0] - wd / 2, p[1] - wd / 2, p[0] + wd / 2, p[1] + wd / 2), fill=255)
    md.polygon([(x, y + OFF) for x, y in c.PLAZA], fill=255)
    md.polygon([(x, y + OFF) for x, y in c.SQUARE], fill=255)
    md.line((top[0], OFF + 6, top[0] - 4, OFF // 2, top[0], -10), fill=255, width=24)
    # Props that stand on a street are walked round all the same, and the palace grounds'
    # walls stay closed where a street meets them.
    for bottom, spr, x, kind in out:
        r = footprint(kind, x, bottom, spr)
        if r and kind != "bush":
            md.rectangle(r, fill=0)
    for b in palace_blocked:
        if b[0] == "polygon":
            md.polygon([(PX + x, y) for x, y in b[1]], fill=0)
        else:
            md.rectangle((PX + b[0], b[1], PX + b[2], b[3]), fill=0)
    md.rectangle(LASTA_BLOCK, fill=0)
    return ground, out, mask


def area_mask(info):
    img = info["image"]
    mask = Image.new("L", img.size, 0)
    d = ImageDraw.Draw(mask)
    for box in info["walk"]:
        if box[0] == "ellipse":
            d.ellipse(box[1], fill=255)
        else:
            d.rectangle(box, fill=255)
    for box in info["blocked"]:
        d.rectangle(box, fill=0)
    return mask


def slot_origin(info):
    img = info["image"]
    SCALE = info.get("scale", 2)  # noqa: N806
    col, row = info["slot"]
    cx = MAP_W / 2 if info.get("wide") else SLOT_W * col + SLOT_W / 2
    cy = OUT_H + SLOT_H * row + SLOT_H / 2
    return (int(cx - img.width * SCALE / 2) // CELL * CELL, int(cy - img.height * SCALE / 2) // CELL * CELL)


# Ambar's outdoor ground in the teal and mint of the user's reference picture
# (art/concepts/ambar_teal_concept.png): the concept palette's yellow-green grass becomes
# dark teal and its sand street becomes pale mint. The street colours are also the palace's
# cream marble, so the street half applies to ground.png only; the scenery and the outdoor
# areas get the grass half, and the palace interiors keep their colours.
GRASS_TEAL = {
    # light to dark
    (184, 217, 90): (72, 150, 132),
    (129, 149, 75): (58, 122, 114),
    (141, 187, 60): (44, 114, 110),
    (101, 129, 56): (36, 98, 96),
    (94, 143, 50): (32, 90, 92),
    (71, 101, 49): (26, 74, 78),
    (63, 107, 52): (22, 66, 72),
    (46, 92, 44): (20, 62, 68),
    (34, 96, 64): (18, 70, 74),
    (20, 62, 42): (12, 46, 54),
}
GROUND_TEAL = GRASS_TEAL | {
    # street and paving, light to dark
    (248, 242, 224): (236, 250, 238),
    (240, 224, 172): (220, 244, 222),
    (236, 226, 200): (218, 240, 226),
    (228, 218, 192): (206, 234, 216),
    (226, 204, 146): (196, 232, 206),
    (214, 200, 168): (184, 222, 200),
    (194, 168, 110): (160, 210, 182),
    (178, 162, 128): (140, 192, 166),
    (150, 124, 82): (96, 150, 128),
}
TEAL_GRASS_ONLY = {"area_capwalk.png", "area_tower_top.png"}


def teal(img, mapping):
    """A copy of img with every pixel whose colour is a key of mapping set to its value."""
    if not mapping:
        return img
    img = img.convert("RGBA")
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            new = mapping.get((r, g, b))
            if new:
                px[x, y] = new + (a,)
    return img


def main():
    ASSETS.mkdir(parents=True, exist_ok=True)
    for old in ASSETS.glob("sprite_*.png"):
        old.unlink()
    # the props the world script places and animates itself
    c.puffball().save(ASSETS / "puffball.png")
    c.puffball(burst=True).save(ASSETS / "puffball_burst.png")
    c.bouncy().save(ASSETS / "bouncy_cap.png")
    ledger_sprite().save(ASSETS / "office_ledger.png")
    ledger_pages().save(ASSETS / "ledger_pages.png")
    AREAS["capwalk"] = capwalk_area()
    ground, sprites, walk_out = outside()
    for name, info in AREAS.items():
        if "draw" in info:
            info["image"] = info["draw"]()[0]
        info["mask"] = info["mask"]() if callable(info.get("mask")) else area_mask(info)
        info["origin"] = slot_origin(info)
        x, y = info["origin"]
        sc = info.get("scale", SCALE)
        info["rect"] = (x, y, x + info["image"].width * sc, y + info["image"].height * sc)

    def open_out(px, py):
        return all(0 <= px + dx < OUT_W and 0 <= py + dy < OUT_H and walk_out.getpixel((px + dx, py + dy))
                   for dx, dy in ((0, 0), (-2, 0), (2, 0), (0, -2), (0, 2)))

    walk = [[False] * W for _ in range(H)]
    owner = {}
    for row in range(H):
        for col in range(W):
            x, y = col * CELL + CELL // 2, row * CELL + CELL // 2
            if y < OUT_H:
                owner[(col, row)] = "outside"
                walk[row][col] = 0 < col < W - 1 and 0 < row < OUT_H // CELL - 1 and open_out(x, y)
                continue
            walk[row][col] = True
            for name, info in AREAS.items():
                x0, y0, x1, y1 = info["rect"]
                if x0 - RING * CELL <= x < x1 + RING * CELL and y0 - RING * CELL <= y < y1 + RING * CELL:
                    owner[(col, row)] = name
                    sc = info.get("scale", SCALE)
                    sx, sy = (x - x0) // sc, (y - y0) // sc
                    m = info["mask"]
                    walk[row][col] = x0 <= x < x1 and y0 <= y < y1 and all(
                        0 <= sx + dx < m.width and 0 <= sy + dy < m.height and m.getpixel((sx + dx, sy + dy))
                        for dx, dy in ((0, 0), (-1, 0), (1, 0), (0, -1), (0, 1)))

    # In the rooms marked so, close every open cell in a run of 1-2 cells across or 1 cell
    # down: a 12 px wide body cannot pass there, so paths have to go round.
    def run(col, row, dc, dr):
        n = 1
        for sgn in (1, -1):
            k = 1
            while 0 <= col + dc * sgn * k < W and 0 <= row + dr * sgn * k < H and walk[row + dr * sgn * k][col + dc * sgn * k]:
                k += 1
                n += 1
        return n
    for name, info in AREAS.items():
        if not info.get("no_narrow"):
            continue
        cells = [q for q, who in owner.items() if who == name]
        changed = True
        while changed:
            changed = False
            for col, row in cells:
                if walk[row][col] and (run(col, row, 1, 0) <= 2 or run(col, row, 0, 1) <= 1):
                    walk[row][col] = False
                    changed = True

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
    reached_by = {}

    def marker(name, x, y):
        markers.append(dict(id=0, name=name, type="marker", point=True, x=x, y=y, width=0, height=0, visible=True))

    def region(name, points, origin, scale):
        first = next(iter(points.values()))
        start = cell_of((origin[0] + first[0] * scale, origin[1] + first[1] * scale))
        if not walk[start[1]][start[0]]:
            problems.append(f"{name}: the first point {first} is blocked")
            return set()
        reached = flood(start)
        for cell, who in owner.items():
            if who == name and cell not in reached:
                walk[cell[1]][cell[0]] = False
        for pname, (px, py) in points.items():
            x, y = origin[0] + px * scale, origin[1] + py * scale
            best = min(reached, key=lambda q: (q[0] * CELL + 4 - x) ** 2 + (q[1] * CELL + 4 - y) ** 2)
            bx, by = best[0] * CELL + 4, best[1] * CELL + 4
            distance = math.hypot(bx - x, by - y)
            if pname in RAW_POINTS:
                marker(pname, round(x), round(y))
            elif use_point(pname):
                if distance > 26:
                    problems.append(f"{pname} is {distance:.0f}px from the nearest place to stand (the reach is 31)")
                marker(pname, round(x), round(y))
            else:
                if distance > 40:
                    problems.append(f"{pname} is {distance:.0f}px from open ground")
                marker(pname, bx, by)
        return reached

    reached_by["outside"] = region("outside", outside_points(), (0, 0), 1)
    counts = {"outside": len(reached_by["outside"])}
    for name, info in AREAS.items():
        reached_by[name] = region(name, info["points"], info["origin"], info.get("scale", SCALE))
        counts[name] = len(reached_by[name])
        marker(f"{name}_rect_origin", *info["origin"])
        marker(f"{name}_rect_end", *info["rect"][2:])
    marker("lasta_at", *LASTA_TOP_LEFT)
    for m in markers:
        if m["name"].endswith("_at") and m["name"] != "lasta_at" and not walk[int(m["y"]) // CELL][int(m["x"]) // CELL]:
            problems.append(f"{m['name']} is on a blocked cell")
    # every link's two ends exist
    names = {m["name"] for m in markers}
    for a, b in LINKS.items():
        for n in (a, b):
            if n not in names:
                problems.append(f"link {a} -> {b}: no marker {n}")
    # each fight spot has a large open area round it
    by_name = {m["name"]: m for m in markers}
    fights = {}
    for name in FIGHT_SPOTS:
        mx, my = by_name[name]["x"], by_name[name]["y"]
        cells = [(col, row) for col in range(int(mx - FIGHT_W / 2) // CELL, int(mx + FIGHT_W / 2) // CELL)
                 for row in range(int(my - FIGHT_H / 2) // CELL, int(my + FIGHT_H / 2) // CELL)]
        share = sum(1 for q in cells if q in reached_by["outside"] and walk[q[1]][q[0]]) / len(cells)
        fights[name] = share
        if share < FIGHT_OPEN_AT.get(name, FIGHT_OPEN):
            problems.append(f"{name}: only {share:.0%} of the {FIGHT_W}x{FIGHT_H} px round it is open")
    # and so does the tower's foot
    foot = (TOWER_FOOT[0], TOWER_FOOT[1] + OFF, TOWER_FOOT[2], TOWER_FOOT[3] + OFF)
    cells = [(col, row) for col in range(foot[0] // CELL, foot[2] // CELL) for row in range(foot[1] // CELL, foot[3] // CELL)]
    share = sum(1 for q in cells if q in reached_by["outside"] and walk[q[1]][q[0]]) / len(cells)
    fights["tower_foot"] = share
    if share < TOWER_FOOT_OPEN:
        problems.append(f"the tower's foot: only {share:.0%} of it is open")
    if problems and not debug:
        raise AssertionError("\n".join(problems))
    for p in problems:
        print("WARNING", p)

    objects, tiles, images = [], [], {}

    def gid(name, img):
        if name not in images:
            images[name] = len(images) + 100
            img = teal(img, GROUND_TEAL if name == "ground.png" else GRASS_TEAL if name in TEAL_GRASS_ONLY
                       or name.startswith("sprite_") else {})
            img.save(ASSETS / name)
            tiles.append(dict(id=len(images) - 1, image=f"../assets/art/ambar/{name}", imagewidth=img.width, imageheight=img.height))
        return images[name]

    def obj(name, image_name, img, x, bottom, scale=1):
        objects.append(dict(id=0, name=name, gid=gid(image_name, img), x=x, y=bottom, width=img.width * scale,
                            height=img.height * scale, rotation=0, visible=True))

    obj("ground_backdrop", "ground.png", ground, 0, OUT_H)
    for name, info in AREAS.items():
        obj("ground_backdrop", f"area_{name}.png", info["image"], info["origin"][0], info["rect"][3], info.get("scale", SCALE))
    sprites.sort(key=lambda s: s[0])
    for index, (bottom, sprite, x, _kind) in enumerate(sprites):
        obj("ambar_scenery", f"sprite_{index:03d}.png", sprite, round(x), round(bottom))

    blockers = [0 if walk[y][x] else 1 for y in range(H) for x in range(W)]
    Image.new("RGBA", (CELL, CELL)).save(ASSETS / "collision.png")
    layers = [dict(id=1, name="Background", type="objectgroup", objects=[o for o in objects if o["name"] == "ground_backdrop"], visible=True, opacity=1),
              dict(id=2, name="Walls", type="tilelayer", width=W, height=H, x=0, y=0, opacity=1, visible=True, data=blockers),
              dict(id=3, name="City", type="objectgroup", objects=[o for o in objects if o["name"] != "ground_backdrop"], visible=True, opacity=1, draworder="topdown"),
              dict(id=4, name="Markers", type="objectgroup", objects=markers, visible=True, opacity=1)]
    everything = [o for layer in layers if layer["type"] == "objectgroup" for o in layer["objects"]]
    for i, item in enumerate(everything, 1):
        item["id"] = i
    terrain = dict(type="tileset", version="1.10", name="ambar_terrain", tilewidth=CELL, tileheight=CELL, tilecount=1, columns=1,
                   image="../assets/art/ambar/collision.png", imagewidth=CELL, imageheight=CELL, margin=0, spacing=0)
    objectset = dict(type="tileset", version="1.10", name="ambar_objects", tilewidth=MAP_W, tileheight=MAP_H,
                     tilecount=len(tiles), columns=0, tiles=tiles)
    world = dict(type="map", version="1.10", tiledversion="1.11.0", orientation="orthogonal", renderorder="right-down",
                 infinite=False, width=W, height=H, tilewidth=CELL, tileheight=CELL, nextlayerid=5, nextobjectid=len(everything) + 1,
                 layers=layers, tilesets=[dict(firstgid=1, source="ambar_terrain.tsj"), dict(firstgid=100, source="ambar_objects.tsj")])
    for name, data in (("ambar.tmj", world), ("ambar_terrain.tsj", terrain), ("ambar_objects.tsj", objectset)):
        (MAPS / name).write_text(json.dumps(data, indent=2) + "\n")
    print(f"Ambar: {W}x{H} tiles of {CELL} px ({MAP_W}x{MAP_H}, outside {OUT_W}x{OUT_H}), {len(objects)} objects, "
          f"{sum(blockers)} blocked cells, {len(markers)} markers")
    print("  " + ", ".join(f"{k} {v}" for k, v in counts.items()) + " open cells")
    print(f"  moved out of the fight spots: {len(MOVED)} " + ", ".join(f"{k} {x},{b}->{nx},{nb}" for k, x, b, nx, nb in MOVED))
    print("  fight spots open: " + ", ".join(f"{k} {v:.0%}" for k, v in fights.items()))
    for name, info in AREAS.items():
        print(f"  {name}: {info['rect']}")

    if debug:
        view = Image.new("RGBA", (MAP_W, MAP_H), (0, 0, 0, 255))
        view.alpha_composite(ground)
        for name, info in AREAS.items():
            sc = info.get("scale", SCALE)
            big = info["image"].resize((info["image"].width * sc, info["image"].height * sc), Image.NEAREST)
            view.alpha_composite(big, info["origin"])
        for bottom, sprite, x, _k in sprites:
            view.alpha_composite(sprite, (int(x), int(bottom - sprite.height + 1)))
        layer = Image.new("RGBA", view.size, (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        for row in range(H):
            for col in range(W):
                if not walk[row][col] and (col, row) in owner:
                    ld.rectangle((col * CELL, row * CELL, col * CELL + CELL - 1, row * CELL + CELL - 1), fill=(255, 0, 0, 120))
        for name in FIGHT_SPOTS:
            mx, my = by_name[name]["x"], by_name[name]["y"]
            ld.rectangle((mx - FIGHT_W / 2, my - FIGHT_H / 2, mx + FIGHT_W / 2, my + FIGHT_H / 2), outline=(0, 160, 255, 255))
        ld.rectangle((TOWER_FOOT[0], TOWER_FOOT[1] + OFF, TOWER_FOOT[2], TOWER_FOOT[3] + OFF), outline=(0, 160, 255, 255))
        for m in markers:
            ld.ellipse((m["x"] - 2, m["y"] - 2, m["x"] + 2, m["y"] + 2), fill=(0, 255, 0, 255))
            ld.text((m["x"] + 3, m["y"] - 4), m["name"], fill=(255, 255, 255, 255))
        view.alpha_composite(layer)
        view.convert("RGB").crop((0, 0, OUT_W, OUT_H)).save("/dev/shm/ambar_walk.png")
        for name, info in AREAS.items():
            x0, y0, x1, y1 = info["rect"]
            part = view.crop((x0 - 16, y0 - 16, x1 + 16, y1 + 16)).convert("RGB")
            k = 2 if info.get("wide") else 3
            part.resize((part.width * k, part.height * k), Image.NEAREST).save(f"/dev/shm/ambar_{name}.png")


if __name__ == "__main__":
    main()
