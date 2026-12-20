#!/usr/bin/python3
"""Build Kalafat, Breecia's main shipyard and the home port of the flagship, from the approved
concept (tools/create_kalafat_concept.py: art/concepts/kalafat_concept.png and
art/concepts/kalafat_concept_levels.png).

The outside is the concept's town at 1x, 1500 x 896, the size the people are drawn at: the
landing pads and the control tower in the north-west, the arsenal and the fleet berths in the
west, the Admiralty on the north side of the emerald square, the crane yard and the three
building berths in the south, the great dock with the flagship in the north-east, and the civil
harbour on the sea to the east and south. The ground (paving, the dock pit and the flagship in
it, the building berths and the hulls lying on them, the sea) is one backdrop image. Every house,
crane, ship on its landing legs and prop is a separate "kalafat_scenery" sprite, sorted by its
bottom edge like the actors, with its footprint cut out of the walk grid. The ships are scenery
and collision only.

The separate areas of the levels sheet lie below the outside, each drawn here at 1x and shown at
2x (the cradle floor at 1x, so the flagship's hull over it keeps its true size). Each area is a
set of small rooms joined by doorways:
- tower_ground, tower_signal: the control tower's ground room and its signal room;
- arsenal: the weapon store (sword hall, bow room, arrow store, workshop);
- adm_hall: the Admiralty's ground floor (great hall, guardroom, entrance hall, orderlies' room);
- adm_gallery: the first floor (portrait gallery, clerks' room, chart room, reading room, landings);
- adm_maproom: the second floor (round map room, chart store, telescope bay, clock closet);
- skeleton: the deck of the walk-through spaceship skeleton on the north building berth;
- cradle: the cradle floor under the flagship (pump house, tool store, shores, cable trench);
- drain: the service drain tunnel (grate shaft, culvert, sump chamber, valve room, ladder shaft).

The numbered connections of the levels sheet are pairs of places: using one end puts the party
at the other end's "<name>_at" marker (KalafatWorld.LINKS):
 1 tower_entrance / tower_door, 2 tower_stairs / signal_stairs, 3 arsenal_entrance / arsenal_door,
 4 adm_west_entrance / gallery_west_door, 5 adm_front_entrance / hall_front_door,
 6 hall_stairs / gallery_stairs_down, 7 gallery_stairs_up / maproom_stairs,
 8 adm_east_entrance / hall_east_door, 9 skeleton_ladder / deck_ladder,
 10 rim_ladder_w / cradle_ladder_w, 11 rim_ladder_e / cradle_ladder_e,
 12 drain_grate_entrance / drain_grate, 13 drain_hatch / cradle_hatch.

Markers for later story work: party_landing and party_mc ... party_olgra on the lane by the
Lasta's pad, lasta_at, newspaper_seller on the pad lane, hacker_h1 ... hacker_h6 at the sheet's
positions (H6 on the skeleton's deck), bojko on the cradle floor, sentry_* posts, and the main
route's waypoints route_0 ... route_7.

The townspeople and workers (KalafatWorld.PEOPLE) stand on npc_* markers (NPC_OUTSIDE,
NPC_AREAS); seat_* markers are where the seated ones are drawn on their benches. No person or
sentry post may be within 40 px of a connection's place to use or of the marker its far end
lands on (LINK_SPOTS), so the build fails if one is.

Changes from the concept for play:
- the people, the Lasta, the labels, the numbered circles and the route lines are left out; the
  world script places the Lasta (the Otpornik drawing at 0.75, the concept's 165 x 84);
- the rooms are larger than the sheet's plans and split into several small rooms each, with the
  sheet's furniture and connections kept in the same places;
- H5 stands on the open bed beside the ribs-only hull: the hull itself is blocked;
- streets are walkable at least 24 px wide (the 8 px body needs two clear cells).

Walking is an 8-pixel grid in the "Walls" tile layer (1 = blocked). The build fails if a place to
stand is more than 40 px from open ground, if a place to use is out of reach, if an area is not
one walkable piece, or if the main route is broken (unless --debug is given; then the walk grid
is written to /dev/shm/kalafat_walk.png and each area to /dev/shm/kalafat_<area>.png).

Writes assets/art/kalafat/ and maps/kalafat.tmj, maps/kalafat_terrain.tsj, maps/kalafat_objects.tsj.
Deterministic. Run with /usr/bin/python3.
"""
from __future__ import annotations

from collections import deque
import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import create_kalafat_concept as k
import create_phoenix_concept as c

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets/art/kalafat"
MAPS = ROOT / "maps"
CELL = 8
OUT_W, OUT_H = k.W, k.H
RING = 6
STREET_OPEN = 24
INK = k.INK

# ---------------------------------------------------------------------------------------
# the outside
# ---------------------------------------------------------------------------------------

LASTA_TOP_LEFT = (36, 57)                 # the concept's Lasta: 165 x 84, bottom at y 140
LASTA_BLOCK = (54, 126, 184, 140)
QUAY = (596, 806, 770, 826)               # the civil cargo quay on the south shore
GRATE = (597, 746, 611, 756)              # the drain grate in the crane yard (12)

OUTSIDE_POINTS = {
    "arrival": (60, 178),                 # first, so the outside's flood starts here
    "respawn": (60, 178),
    "party_landing": (60, 178),
    "party_mc": (50, 178), "party_donat": (72, 178), "party_opto": (94, 178), "party_malko": (116, 178), "party_olgra": (138, 178),
    "lasta_ramp": (120, 152),
    "newspaper_seller": (372, 166),
    # the numbered connections that start outdoors
    "tower_entrance": (372, 284), "tower_entrance_at": (372, 296),
    "arsenal_entrance": (174, 400), "arsenal_entrance_at": (174, 412),
    "adm_west_entrance": (556, 210), "adm_west_entrance_at": (544, 214),
    "adm_front_entrance": (720, 252), "adm_front_entrance_at": (720, 264),
    "adm_east_entrance": (886, 244), "adm_east_entrance_at": (898, 248),
    "skeleton_ladder": (766, 624), "skeleton_ladder_at": (766, 636),
    "rim_ladder_w": (944, 138), "rim_ladder_w_at": (928, 130),
    "rim_ladder_e": (1443, 138), "rim_ladder_e_at": (1432, 126),
    "drain_grate_entrance": (604, 758), "drain_grate_entrance_at": (604, 772),
    # the hackers of the sheet (H6 is on the skeleton's deck)
    "hacker_h1": (492, 436), "hacker_h2": (796, 426), "hacker_h3": (564, 686),
    "hacker_h4": (658, 776), "hacker_h5": (852, 664),
    # sentry posts: the Admiralty's doors, the square, the pads, the fleet berths, the dock rims
    "sentry_adm_front_w": (678, 272), "sentry_adm_front_e": (762, 272), "sentry_adm_east": (914, 292),
    "sentry_adm_west": (516, 248), "sentry_square_ne": (870, 306), "sentry_square_sw": (448, 512),
    "sentry_pad_lane": (300, 176), "sentry_pad_tower": (420, 196), "sentry_berths_w": (110, 414),
    "sentry_berths_e": (436, 640), "sentry_rim_n": (1140, 128), "sentry_rim_ne": (1300, 128),
    "sentry_rim_s": (1200, 414), "sentry_rim_sw": (1060, 414),
    # the main route, in order: the pads, the square, the crane yard, the building berths, the dock rim
    "route_0": (60, 178), "route_1": (418, 172), "route_2": (440, 296), "route_3": (630, 470),
    "route_4": (586, 690), "route_5": (720, 690), "route_6": (880, 622), "route_7": (924, 236),
    # places to look at
    "look_statue": (654, 346), "look_notice_board": (850, 342), "look_fountain_w": (484, 438),
    "look_fountain_e": (832, 438), "look_flagship": (1180, 418), "look_cruiser": (180, 556),
    "look_cargo_quay": (680, 818),
}
# The townspeople and workers outdoors (KalafatWorld.PEOPLE). A walker's further
# stops are <id>_1, <id>_2. A seated person's point is on the open ground just
# in front of the bench, and seat_<name> is where the figure is drawn.
NPC_OUTSIDE = {
    # the square: candles at the statue, the notice board, benches, fountains, two strollers
    "npc_ruza": (622, 340), "npc_candles": (688, 340), "npc_lovro": (816, 330),
    "npc_bench_nw": (482, 300), "npc_vesna": (822, 300), "npc_bench_s": (602, 474),
    "npc_bench_se": (742, 504), "npc_bench_sw": (490, 504),
    # where the seated people's feet are drawn, on the bench in front of their point
    "seat_bench_nw": (482, 295), "seat_vesna": (822, 295), "seat_bench_s": (602, 468),
    "seat_bench_se": (742, 500), "seat_bench_sw": (492, 500),
    "npc_fountain_w": (520, 420), "npc_marin": (862, 428),
    "npc_stroll_a": (560, 380), "npc_stroll_a_1": (760, 380), "npc_stroll_a_2": (700, 470),
    "npc_stroll_b": (520, 330), "npc_stroll_b_1": (640, 500), "npc_stroll_b_2": (790, 330),
    # the fleet berths: crews and fuel men
    "npc_niksa": (100, 580), "npc_zarko": (380, 725), "npc_crew_1": (200, 580), "npc_crew_2": (60, 690),
    "npc_fuel_2": (260, 700), "npc_crew_3": (150, 450), "npc_crew_4": (300, 452),
    # the crane yard
    "npc_tonci": (624, 650), "npc_emil": (700, 640), "npc_plates_1": (520, 724), "npc_plates_2": (500, 760),
    "npc_crane_2": (680, 600),
    # the building berths
    "npc_ante": (900, 735), "npc_wright_2": (980, 735), "npc_rivet_2": (960, 625), "npc_plates_3": (1020, 630),
    # the great dock's rim
    "npc_mirko": (1040, 130), "npc_rim_1": (1220, 130), "npc_rim_2": (1370, 130), "npc_rim_3": (1130, 414),
    "npc_rim_4": (1380, 414),
    # the civil harbour
    "npc_frane": (470, 796), "npc_fisher_2": (300, 770), "npc_kata": (560, 796), "npc_luksic": (720, 796),
    "npc_porter_1": (690, 796), "npc_porter_2": (755, 796), "npc_duje": (1410, 462),
}
# The people inside, in each area's own pixels.
NPC_AREAS = {
    "adm_hall": {"npc_vranic": (47, 30), "npc_officer_2": (154, 30), "npc_officer_3": (80, 52), "npc_orderly": (150, 104)},
    "adm_gallery": {"npc_ivica": (30, 30), "npc_clerk_2": (55, 30), "npc_nada": (160, 30)},
    "adm_maproom": {"npc_rukavina": (75, 70), "npc_officer_4": (132, 67)},
    "tower_signal": {"npc_josko": (17, 37)},
    "arsenal": {"npc_mate": (62, 44), "npc_grgo": (124, 70)},
    "skeleton": {"npc_sime": (77, 34), "npc_rivet_3": (129, 16), "npc_rivet_4": (182, 28)},
    "cradle": {"npc_stipe": (360, 250), "npc_cradle_2": (420, 80), "npc_cradle_3": (250, 120)},
}
# The story's places (KalafatWorld.arrival_scene and square_scene). kl_*: Sergeant
# Dragan and two sentries waiting at the landing (Olgra and Malko stand on party_olgra
# and party_malko). sq_*: Bojko at Gregorio's statue with the six hackers behind him,
# Olgra and Malko facing him, the MC, Donat and Opto behind them, and the crowd at the
# square's edges; <npc>_edge is where a square townsperson stands once Bojko is there.
STORY_POINTS = {
    "kl_dragan": (176, 180), "kl_escort_1": (180, 162), "kl_escort_2": (186, 198),
    # The standoff runs across the compass star: Olgra, Malko and the Lastans on
    # the west (left) side, Bojko and his hackers on the east (right) side. The
    # watching townspeople keep back at the square's outer edges.
    "sq_bojko": (712, 376),
    "sq_h1": (740, 350), "sq_h2": (746, 376), "sq_h3": (740, 402),
    "sq_h4": (776, 344), "sq_h5": (782, 376), "sq_h6": (776, 400),
    "sq_olgra": (600, 364), "sq_malko": (600, 390),
    "sq_mc": (568, 378), "sq_donat": (540, 360), "sq_opto": (540, 394),
    "sq_crowd_1": (532, 272), "sq_crowd_2": (446, 330), "sq_crowd_3": (846, 272), "sq_crowd_4": (872, 340),
    "sq_crowd_5": (446, 470), "sq_crowd_6": (600, 522), "sq_crowd_7": (720, 522), "sq_crowd_8": (872, 470),
    "npc_ruza_edge": (452, 300), "npc_candles_edge": (470, 280),
    "npc_stroll_a_edge": (872, 440), "npc_stroll_b_edge": (446, 444),
    "npc_lovro_edge": (872, 300), "npc_fountain_w_edge": (446, 400),
    # Malko's duel with Bojko, in the open middle of the square between the two
    # sides: where each steps out to, and where each pulls back to before Bojko
    # opens his coat.
    "duel_malko": (630, 420), "duel_bojko": (684, 420),
    "duel_west": (604, 444), "duel_east": (712, 444),
}
# The places to use of the numbered connections (KalafatWorld.LINKS). Nobody
# stands within 40 px of one of them or of the marker its far end lands on, so
# the player's nearest thing to use there is always the connection.
LINK_SPOTS = ("tower_entrance", "tower_door", "tower_stairs", "signal_stairs", "arsenal_entrance", "arsenal_door",
              "adm_west_entrance", "gallery_west_door", "adm_front_entrance", "hall_front_door", "hall_stairs",
              "gallery_stairs_down", "gallery_stairs_up", "maproom_stairs", "adm_east_entrance", "hall_east_door",
              "skeleton_ladder", "deck_ladder", "rim_ladder_w", "cradle_ladder_w", "rim_ladder_e", "cradle_ladder_e",
              "drain_grate_entrance", "drain_grate", "drain_hatch", "cradle_hatch")
PEOPLE_PREFIXES = ("npc_", "sentry_", "newspaper_seller", "kl_", "sq_", "duel_")
# Points that are places to stand, and so are moved to the nearest open cell.
STAND_PREFIXES = ("arrival", "respawn", "party_", "lasta_ramp", "newspaper_seller", "hacker_", "sentry_", "route_", "bojko", "npc_", "kl_", "sq_", "duel_")


def tag(name, kind):
    """Wraps a concept drawing function so the sprites it returns carry their kind."""
    f = getattr(k, name)

    def wrapped(*args, **kwargs):
        img = f(*args, **kwargs)
        sp = img[0] if isinstance(img, tuple) else img
        sp.info["kind"] = kind
        if name == "space_ship_side":
            sp.info["ship"] = args[1]
            sp.info["L"] = args[0]
        if name == "jib_crane":
            sp.info["flip"] = kwargs.get("flip", False)
            sp.info["big"] = kwargs.get("big", False)
        return img
    setattr(k, name, wrapped)


for _name, _kind in (("admiralty", "admiralty"), ("tower", "tower"), ("lasta", "lasta"), ("space_ship_side", "ship"),
                     ("flagship", "flagship"), ("gantry_tower", "gantry_tower"), ("fuel_tank", "fuel_tank"),
                     ("statue_gregorio", "statue"), ("fountain", "fountain"), ("bench", "bench"), ("tree_planter", "tree"),
                     ("notice_board", "notice_board"), ("black_flagpole", "pole"), ("gantry", "gantry"),
                     ("jib_crane", "jib"), ("ship_frame", "frame"), ("ferry", "boat"), ("fishing_boat", "boat"),
                     ("cargo_boat", "boat"), ("rowboat", "boat"), ("barge", "boat"), ("lamp", "lamp"), ("bollard", "small"),
                     ("barrel", "small"), ("crate", "small"), ("rope_coil", "small"), ("capstan", "small"),
                     ("timber_pile", "small"), ("plate_stack", "stack"), ("obsidian_block", "small"), ("stall", "small")):
    tag(_name, _kind)


def frame_outline(x, bottom):
    """The hull outline of a ship_frame sprite placed at (x, bottom), in map pixels."""
    top = bottom - 59
    return [(x + px, top + py) for px, py in ((16, 8), (206, 8), (250, 30), (206, 52), (16, 52))]


def footprint(sp, x, bottom):
    """The ground a sprite stands on, blocked for walking: a list of boxes or polygons."""
    kind = sp.info.get("kind")
    w, h = sp.size
    top = bottom - h + 1
    if kind == "house":
        return [(x + c.M, top + 10, x + w - c.M, bottom)]
    if kind == "admiralty":
        return [(x + 8, bottom - 72, x + w - 6, bottom - 1), (x + 96, bottom - 104, x + 240, bottom - 1)]
    if kind == "tower":
        return [(x + 4, bottom - 46, x + 40, bottom - 1)]
    if kind == "ship":
        sp_ = k.SHIP_SPEC[sp.info["ship"]]
        return [(x + 2, bottom - sp_["legs"] - sp_["hh"] // 2, x + 10 + sp.info["L"], bottom - 1)]
    if kind == "gantry_tower":
        return [(x, bottom - 6, x + 17, bottom)]
    if kind == "fuel_tank":
        return [(x + 1, bottom - 14, x + 27, bottom)]
    if kind == "gantry":
        return [(x + 5, bottom - 10, x + 19, bottom), (x + 87, bottom - 10, x + 101, bottom)]
    if kind == "jib":
        s = 1.5 if sp.info.get("big") else 1
        x0, x1 = int(8 * s), int(30 * s)
        if sp.info.get("flip"):
            x0, x1 = w - x1, w - x0
        return [(x + x0, bottom - int(10 * s), x + x1, bottom)]
    if kind == "statue":
        return [(x + 2, bottom - 18, x + 37, bottom)]
    if kind == "fountain":
        return [("ellipse", (x + 2, bottom - 25, x + 58, bottom - 1))]
    if kind == "tree":
        return [(x + 6, bottom - 13, x + 25, bottom)]
    if kind == "notice_board":
        return [(x + 2, bottom - 5, x + 33, bottom)]
    if kind == "bench":
        return [(x + 1, bottom - 9, x + 25, bottom)]
    if kind == "frame":
        return [("poly", frame_outline(x, bottom)), (x + 250, bottom - 59, x + 262, bottom)]
    if kind in ("boat", "flagship", "lasta"):
        return []
    return [(x + 1, bottom - min(h * 0.5, 8), x + w - 1, bottom)]


def scenery():
    """The concept's ground and its sprites without the people: (ground, standing sprites)."""
    ground = Image.new("RGBA", (OUT_W, OUT_H), (0, 0, 0, 255))
    street = k.ground(ground, "red")
    sprites, _, _ = k.sprites_and_props(np.array(street) > 0)
    standing = []
    flat = []
    for bottom, sp, x in sprites:
        if sp.info.get("kind") == "lasta":
            continue
        if sp.info.get("kind") is None and (x, bottom) == (k.ARSENAL_AT[0] - c.M, k.ARSENAL_AT[1]):
            sp.info["kind"] = "house"
        if sp.info.get("under"):
            flat.append((bottom, sp, x))
        else:
            if sp.info.get("kind") is None:
                sp.info["kind"] = "small"
            standing.append((bottom, sp, x))
    for bottom, sp, x in sorted(flat, key=lambda s: s[0]):
        ground.alpha_composite(sp, (x, int(bottom - sp.height + 1)))
    for bottom, sp, x in standing:
        if sp.width < 40 and bottom < 806:
            k.shadow(ground, x + 3, bottom - 3, x + sp.width + 3, bottom + 3)
    d = ImageDraw.Draw(ground)
    d.rectangle(GRATE, fill=INK, outline=k.STEEL)
    for gx in range(GRATE[0] + 2, GRATE[2] - 1, 3):
        d.line((gx, GRATE[1] + 1, gx, GRATE[3] - 1), fill=k.STEEL_DARK)
    k.overlays(ground)
    standing.sort(key=lambda s: (s[0], s[2]))
    return ground, standing


def walk_mask(sprites):
    """255 where people can walk outside."""
    land = k.poly_mask([k.TOWN])
    md = ImageDraw.Draw(land)
    md.polygon(k.SEA_EAST, fill=0)
    md.polygon(k.SEA_SOUTH, fill=0)
    md.rectangle(QUAY, fill=255)
    land_np = np.array(land) > 0
    mask = Image.fromarray((land_np * 255).astype("uint8"))
    md = ImageDraw.Draw(mask)
    for pts, width in k.STREETS:
        wd = max(width, STREET_OPEN)
        md.line(pts, fill=255, width=wd, joint="curve")
        for p in pts:
            md.ellipse((p[0] - wd / 2, p[1] - wd / 2, p[0] + wd / 2, p[1] + wd / 2), fill=255)
    arr = (np.array(mask) > 0) & land_np
    mask = Image.fromarray((arr * 255).astype("uint8"))
    md = ImageDraw.Draw(mask)
    md.rectangle(k.DD_IN, fill=0)                                  # the dock pit and the flagship in it
    md.rectangle((1452, 140, 1462, 400), fill=0)                  # the hangar doors
    md.rectangle(LASTA_BLOCK, fill=0)
    for y in (604, 690, 778):                                      # the stop blocks at the berths' east ends
        md.rectangle((1020, y - 30, 1030, y + 30), fill=0)
    for bottom, sp, x in sprites:
        for fp in footprint(sp, x, bottom):
            if fp and fp[0] == "ellipse":
                md.ellipse(fp[1], fill=0)
            elif fp and fp[0] == "poly":
                md.polygon(fp[1], fill=0)
            else:
                md.rectangle(fp, fill=0)
    for (x, bottom) in ((k.SKELETON_AT[0], k.SKELETON_AT[1]), (770, 719), (770, 807)):
        md.polygon(frame_outline(x, bottom), fill=0)
    return mask


# ---------------------------------------------------------------------------------------
# the separate areas
# ---------------------------------------------------------------------------------------

RF_A, RF_B = k.RF_A, k.RF_B
STONE_A, STONE_B = k.STONEFLOOR, k.STONEFLOOR_B
WOODF_A, WOODF_B = k.WOODFLOOR, k.WOODFLOOR_B
CONCRETE_A, CONCRETE_B = (74, 64, 72), (66, 56, 64)
STEELF_A, STEELF_B = (92, 94, 108), (80, 82, 96)
TUNNEL_A, TUNNEL_B = (64, 70, 82), (56, 62, 74)
WALL_FACE = (122, 70, 64)
WALL_FACE_D = (96, 54, 50)
PLASTER = k.PLASTER
PLASTER_D = k.PLASTER_D


class Room:
    """An area drawn and made walkable together: floors open the walk mask, walls and
    furniture shut it again. Coordinates are the area's own pixels (shown at `scale`)."""

    def __init__(self, w, h, title):
        self.img = Image.new("RGBA", (w, h), INK + (255,))
        self.d = ImageDraw.Draw(self.img)
        self.walk = Image.new("L", (w, h), 0)
        self.wd = ImageDraw.Draw(self.walk)
        self.title = title
        self.points = {}

    def _shape(self, draw, shape, fill):
        kind, geo = shape
        if kind == "rect":
            draw.rectangle(geo, fill=fill)
        elif kind == "ellipse":
            draw.ellipse(geo, fill=fill)
        else:
            draw.polygon(geo, fill=fill)

    def floor(self, shape, ca, cb, step=8, style="tiles"):
        """Paves a shape and opens it for walking."""
        w, h = self.img.size
        layer, ld = k.pcanvas(w, h)
        if style == "planks":
            k.planks(ld, (0, 0, w - 1, h - 1), ca, cb, step)
        else:
            k.tiles(ld, (0, 0, w - 1, h - 1), ca, cb, step)
        m = Image.new("L", (w, h), 0)
        self._shape(ImageDraw.Draw(m), shape, 255)
        self.img.paste(layer, (0, 0), m)
        self._shape(self.wd, shape, 255)

    def back_wall(self, x0, x1, y, depth=5, face=WALL_FACE, line=WALL_FACE_D):
        """The face of a north wall, seen at an angle: drawn and blocked."""
        self.d.rectangle((x0, y, x1, y + depth), fill=face, outline=INK)
        for yy in range(y + 2, y + depth, 2):
            self.d.line((x0 + 1, yy, x1 - 1, yy), fill=line)
        self.block((x0, y, x1, y + depth))

    def wall(self, box):
        self.d.rectangle(box, fill=INK)
        self.block(box)

    def block(self, box):
        self.wd.rectangle(box, fill=0)

    def block_ellipse(self, box):
        self.wd.ellipse(box, fill=0)

    def block_poly(self, pts):
        self.wd.polygon(pts, fill=0)

    def threshold(self, box, color=(120, 80, 60)):
        """A doorway: a lighter sill across a gap in a wall, open for walking."""
        self.d.rectangle(box, fill=color)
        self.d.rectangle(box, outline=k.WHITE_D)
        self.wd.rectangle(box, fill=255)

    def crate(self, x, y, w=10, h=8):
        self.d.rectangle((x, y, x + w, y + h), fill=k.WOOD, outline=INK)
        self.d.line((x, y, x + w, y + h), fill=k.WOOD_DARK)
        self.d.line((x + w, y, x, y + h), fill=k.WOOD_DARK)
        self.block((x, y, x + w, y + h))

    def barrel(self, x, y, color=k.WOOD):
        self.d.ellipse((x, y, x + 6, y + 6), fill=color, outline=INK)
        self.d.ellipse((x + 2, y + 2, x + 4, y + 4), fill=k.shade(color, 24))
        self.block((x, y, x + 6, y + 6))

    def table(self, x, y, w, h, color=k.WOOD, chairs=True):
        k.table(self.d, x, y, w, h, color)
        self.block((x, y, x + w, y + h))
        if chairs:
            for cx in range(x + 2, x + w - 2, 8):
                k.chair(self.d, cx, y - 4)
                k.chair(self.d, cx, y + h + 1)

    def stair(self, x, y, w, h, vertical=True):
        k.stair(self.d, x, y, w, h, vertical)
        self.block((x, y, x + w, y + h))

    def pillar(self, x, y, r=3):
        self.d.ellipse((x - r, y - r, x + r, y + r), fill=k.OBS_MID, outline=INK)
        self.d.point((x - 1, y - 1), fill=k.OBS_SHEEN)
        self.block_ellipse((x - r, y - r, x + r, y + r))

    def plant(self, x, y):
        self.d.rectangle((x, y + 4, x + 6, y + 9), fill=k.OBS_MID, outline=INK)
        self.d.ellipse((x - 1, y - 2, x + 7, y + 5), fill=(74, 112, 70), outline=INK)
        self.block((x, y, x + 6, y + 9))

    def lamp(self, x, y):
        self.d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=k.GLOW, outline=INK)

    def rug(self, box, color=k.FLAG_D):
        self.d.rectangle(box, fill=color)
        self.d.rectangle(box, outline=k.WHITE)


def tower_ground():
    r = Room(100, 76, "TOWER: GROUND ROOM")
    # the duty room, an octagon with cut corners
    r.floor(("poly", [(10, 10), (54, 10), (60, 16), (60, 62), (54, 68), (10, 68), (4, 62), (4, 16)]), STONE_A, STONE_B)
    # the stair hall to the east, and the flag store north of it
    r.floor(("rect", (66, 34, 94, 68)), STONE_A, STONE_B)
    r.floor(("rect", (66, 8, 94, 28)), k.WOODFLOOR, k.WOODFLOOR_B, 4, "planks")
    r.threshold((60, 44, 66, 58))                                 # duty room <-> stair hall
    r.threshold((72, 28, 86, 34))                                 # stair hall <-> flag store
    r.threshold((24, 68, 40, 74))                                 # door 1, out to the landing lane
    r.back_wall(10, 54, 6)
    r.back_wall(66, 94, 4)
    k.table(r.d, 10, 16, 20, 8, k.WOOD_DARK)                     # the duty desk with its ledger
    r.block((10, 16, 30, 24))
    r.d.rectangle((14, 17, 20, 22), fill=k.PAPER, outline=INK)
    k.chair(r.d, 18, 26)
    r.d.rectangle((8, 40, 16, 50), fill=k.WOOD, outline=INK)      # a chest of signal flags
    r.d.rectangle((9, 41, 15, 44), fill=k.FLAG)
    r.block((8, 40, 16, 50))
    r.d.rectangle((40, 50, 48, 58), fill=k.OBSIDIAN, outline=INK)  # a brazier
    r.d.rectangle((42, 52, 46, 55), fill=k.LAVA)
    r.block((40, 50, 48, 58))
    r.d.rectangle((40, 14, 54, 20), fill=k.WOOD, outline=INK)     # a shelf of log books
    for x in range(41, 54, 3):
        r.d.line((x, 15, x, 19), fill=(k.FLAG, k.PAPER, k.STEEL)[x % 3])
    r.block((40, 12, 54, 20))
    r.d.ellipse((24, 32, 40, 44), fill=k.FLAG_D, outline=k.WHITE)  # a round rug
    r.stair(80, 38, 12, 22)                                       # stair 2 up to the signal room
    r.d.rectangle((82, 61, 92, 67), fill=k.HEMP, outline=INK)     # hemp rope bales under the stair
    r.block((82, 61, 92, 67))
    for x in range(68, 92, 6):                                    # signal flags drying on a line
        r.d.rectangle((x, 10, x + 4, 15), fill=(k.FLAG, k.WHITE, k.MOURN)[(x // 6) % 3], outline=INK)
    r.crate(84, 18)
    r.barrel(68, 18)
    r.points = {"tower_door_at": (32, 60), "tower_door": (32, 73),
                "tower_stairs": (78, 50), "tower_stairs_at": (72, 52),
                "look_duty_desk": (20, 30), "look_signal_flags": (78, 24)}
    return r


def tower_signal():
    r = Room(88, 76, "TOWER: SIGNAL ROOM")
    oct_ = [(18, 6), (60, 6), (74, 20), (74, 58), (60, 70), (18, 70), (4, 58), (4, 20)]
    r.floor(("poly", oct_), k.WOODFLOOR, k.WOODFLOOR_B, 4, "planks")
    for (ax, ay), (bx, by) in zip(oct_, oct_[1:] + oct_[:1]):    # the glass round the room
        r.d.line((ax, ay, bx, by), fill=(150, 190, 214), width=3)
        r.d.line((ax, ay, bx, by), fill=INK, width=1)
    r.wd.line(oct_ + [oct_[0]], fill=0, width=5)
    # the lamp on its stand in the middle, with a walk round it
    r.d.ellipse((26, 22, 52, 48), fill=k.OBS_MID, outline=INK)
    r.d.ellipse((32, 28, 46, 42), fill=k.GLOW, outline=INK)
    for a in range(0, 360, 45):
        r.d.line((39 + math.cos(math.radians(a)) * 15, 35 + math.sin(math.radians(a)) * 15,
                  39 + math.cos(math.radians(a)) * 19, 35 + math.sin(math.radians(a)) * 19), fill=k.GLOW)
    r.block_ellipse((26, 22, 52, 48))
    # the log nook in the north-west, behind a low partition
    r.wall((8, 26, 22, 27))
    r.d.rectangle((9, 12, 19, 18), fill=k.WOOD_DARK, outline=INK)
    r.block((9, 12, 19, 18))
    r.d.rectangle((11, 13, 16, 16), fill=k.PAPER)
    r.d.rectangle((60, 54, 72, 68), fill=PLASTER_D, outline=INK)  # stair 2 arrives in the south-east
    k.stair(r.d, 62, 54, 9, 13)
    r.block((60, 54, 72, 68))
    r.d.rectangle((8, 48, 18, 56), fill=k.WOOD, outline=INK)      # the flag locker
    r.d.rectangle((9, 49, 17, 51), fill=k.FLAG)
    r.block((8, 48, 18, 56))
    r.d.line((56, 14, 66, 8), fill=k.STEEL, width=2)              # the telescope on its tripod
    r.d.rectangle((58, 14, 62, 18), fill=k.STEEL_DARK, outline=INK)
    r.block((56, 12, 64, 18))
    r.points = {"signal_stairs": (58, 62), "signal_stairs_at": (52, 60),
                "look_signal_lamp": (39, 52), "look_telescope": (58, 24), "look_log": (14, 22)}
    return r


def arsenal():
    r = Room(156, 96, "ARSENAL: WEAPON STORE")
    rng = random.Random(2)
    r.floor(("rect", (4, 14, 72, 88)), k.WOODFLOOR, k.WOODFLOOR_B, 4, "planks")          # sword hall
    r.floor(("poly", [(78, 14), (112, 14), (116, 18), (116, 50), (78, 50)]), k.WOODFLOOR, k.WOODFLOOR_B, 4, "planks")  # bow room
    r.floor(("poly", [(122, 14), (148, 14), (152, 20), (152, 50), (122, 50)]), STONE_A, STONE_B)  # arrow store
    r.floor(("poly", [(78, 56), (146, 56), (152, 62), (152, 88), (78, 88)]), STONE_A, STONE_B)  # the workshop
    r.threshold((72, 30, 78, 44))
    r.threshold((116, 26, 122, 38))
    r.threshold((72, 66, 78, 80))
    r.threshold((90, 50, 104, 56))
    r.threshold((30, 88, 50, 94))                                  # door 3
    for x0, x1 in ((4, 72), (78, 116), (122, 152)):
        r.back_wall(x0, x1, 8)
    # racks of swords, spears and bows along the north wall
    for x0, x1 in ((6, 70), (80, 114)):
        r.d.rectangle((x0, 14, x1, 20), fill=k.WOOD_DARK, outline=INK)
        for x in range(x0 + 2, x1 - 1, 3):
            kind = rng.choice(("sword", "spear", "bow"))
            col = k.STEEL if kind == "sword" else k.WOOD_LIGHT if kind == "spear" else (220, 214, 200)
            r.d.line((x, 10, x, 19), fill=col)
        r.block((x0, 10, x1, 20))
    for y in (34, 52):                                             # free-standing spear racks in the sword hall
        r.d.rectangle((14, y, 40, y + 4), fill=k.WOOD_DARK, outline=INK)
        for x in range(15, 40, 3):
            r.d.line((x, y - 6, x, y + 3), fill=k.WOOD_LIGHT)
            r.d.point((x, y - 7), fill=k.STEEL)
        r.block((14, y - 2, 40, y + 4))
    r.table(48, 40, 16, 6, k.WOOD_DARK, chairs=False)
    r.d.rectangle((50, 41, 56, 44), fill=k.PAPER)
    r.crate(8, 72)
    r.crate(58, 72)
    for x in (84, 96):                                             # bows hung on pegs, quivers below
        r.d.arc((x, 26, x + 8, 44), 270, 90, fill=(220, 214, 200), width=2)
    r.d.rectangle((84, 40, 110, 46), fill=k.HEMP, outline=INK)
    r.block((84, 38, 110, 46))
    for y in (20, 32):                                             # crates of arrows
        for x in (140,):
            r.crate(x, y, 8, 7)
            r.d.line((x + 2, y + 3, x + 6, y + 3), fill=k.PAPER)
    r.d.ellipse((136, 60, 148, 72), fill=k.STEEL, outline=INK)    # the grindstone
    r.d.ellipse((140, 64, 144, 68), fill=k.STEEL_DARK)
    r.block((134, 58, 150, 72))
    r.d.rectangle((80, 78, 104, 86), fill=k.WOOD_DARK, outline=INK)  # the shield rack
    for x in range(82, 102, 6):
        r.d.ellipse((x, 79, x + 5, 85), fill=k.FLAG, outline=INK)
    r.block((80, 78, 104, 86))
    r.table(110, 58, 14, 6, k.WOOD, chairs=False)                  # a workbench with tongs
    r.d.line((112, 60, 120, 60), fill=k.STEEL)
    r.points = {"arsenal_door_at": (40, 82), "arsenal_door": (40, 93),
                "look_racks": (40, 26), "look_bows": (96, 50), "look_arrows": (136, 44), "look_grindstone": (138, 80)}
    return r


def adm_hall():
    r = Room(204, 118, "ADMIRALTY GROUND FLOOR: OFFICERS' HALL")
    # the great hall, with bays at both ends
    r.floor(("poly", [(30, 12), (174, 12), (180, 18), (200, 18), (200, 58), (174, 64), (30, 64), (4, 58), (4, 18), (24, 18)]), RF_A, RF_B)
    r.floor(("poly", [(8, 72), (70, 72), (70, 110), (14, 110), (8, 104)]), STONE_A, STONE_B)   # guardroom
    r.floor(("poly", [(78, 72), (126, 72), (126, 110), (78, 110)]), RF_A, RF_B)                # entrance hall
    r.floor(("poly", [(134, 72), (196, 72), (196, 104), (190, 110), (134, 110)]), k.WOODFLOOR, k.WOODFLOOR_B, 4, "planks")  # orderlies
    r.threshold((86, 64, 118, 72), RF_A)
    r.threshold((40, 64, 54, 72))
    r.threshold((150, 64, 164, 72))
    r.threshold((70, 82, 78, 96))
    r.threshold((126, 82, 134, 96))
    r.threshold((92, 110, 112, 116))                               # front doors (5)
    r.threshold((196, 80, 202, 96))                                # east door (8)
    r.back_wall(30, 174, 6, 6)
    r.back_wall(4, 30, 12, 6)
    r.back_wall(174, 200, 12, 6)
    k.hearth(r.d, 90, 12, 24)                                      # the hearth in the north wall
    r.block((90, 12, 114, 20))
    for x in (40, 160):
        k.banner_h(r.d, x, 6)
    for x in (66, 136):
        k.black_banner_h(r.d, x, 6)
    r.table(62, 34, 80, 8, k.WOOD_DARK)                            # the long officers' table
    for x, y in ((34, 26), (34, 52), (170, 26), (170, 52)):
        r.pillar(x, y)
    r.stair(8, 22, 16, 24)                                         # the great stair (6), north-west
    r.plant(186, 22)
    r.plant(186, 46)
    # guardroom: weapon rack, two bunks, a table
    for x in range(12, 40, 4):
        r.d.line((x, 74, x, 84), fill=k.STEEL)
    r.d.rectangle((10, 84, 40, 86), fill=k.WOOD, outline=INK)
    r.block((10, 72, 40, 86))
    for y in (92, 100):
        r.d.rectangle((48, y, 66, y + 5), fill=k.WOOD, outline=INK)
        r.d.rectangle((49, y + 1, 54, y + 4), fill=k.PAPER)
        r.block((48, y, 66, y + 5))
    r.table(18, 96, 12, 6, k.WOOD, chairs=False)
    # entrance hall: a red runner to the doors, two sentry niches
    r.rug((96, 74, 108, 110))
    r.pillar(84, 78)
    r.pillar(120, 78)
    # orderlies' room: desks, a pigeon-hole wall, a clerk's stove
    r.table(140, 80, 14, 6)
    r.table(164, 80, 14, 6)
    r.d.rectangle((140, 96, 170, 106), fill=k.WOOD_DARK, outline=INK)
    for x in range(142, 170, 4):
        r.d.line((x, 97, x, 105), fill=INK)
    r.block((140, 96, 170, 106))
    r.d.rectangle((182, 74, 192, 84), fill=k.OBSIDIAN, outline=INK)
    r.block((182, 74, 192, 84))
    r.points = {"hall_front_door_at": (102, 100), "hall_front_door": (102, 115),
                "hall_east_door_at": (190, 90), "hall_east_door": (201, 88),
                "hall_stairs": (16, 50), "hall_stairs_at": (16, 54),
                "look_long_table": (100, 50), "look_hearth": (102, 26), "look_guard_rack": (24, 92), "look_orderlies": (156, 92)}
    return r


def adm_gallery():
    r = Room(204, 108, "ADMIRALTY 1ST FLOOR: PORTRAIT GALLERY")
    rng = random.Random(3)
    r.floor(("rect", (6, 12, 96, 32)), k.WOODFLOOR, k.WOODFLOOR_B, 4, "planks")            # clerks' room
    r.floor(("poly", [(106, 12), (190, 12), (196, 18), (196, 32), (106, 32)]), k.WOODFLOOR, k.WOODFLOOR_B, 4, "planks")  # chart room
    r.floor(("poly", [(4, 40), (200, 40), (200, 66), (4, 66)]), RF_A, RF_B)                # the gallery
    r.floor(("poly", [(4, 74), (40, 74), (40, 102), (10, 102), (4, 96)]), STONE_A, STONE_B)  # west landing (7 up)
    r.floor(("poly", [(48, 74), (156, 74), (156, 102), (48, 102)]), RF_A, RF_B)            # reading room
    r.floor(("poly", [(164, 74), (200, 74), (200, 96), (194, 102), (164, 102)]), STONE_A, STONE_B)  # east landing (6 down)
    r.back_wall(6, 96, 6)
    r.back_wall(106, 196, 6)
    r.threshold((34, 32, 48, 40))
    r.threshold((140, 32, 154, 40))
    r.threshold((16, 66, 30, 74))
    r.threshold((92, 66, 112, 74))
    r.threshold((174, 66, 188, 74))
    r.threshold((0, 46, 4, 60))                                    # the west door (4) to the back stair lane
    # portraits of the old captains on both long walls of the gallery
    for x in range(10, 196, 12):
        if not (30 <= x <= 48 or 136 <= x <= 154):
            k.frame_portrait(r.d, x, 34, rng)
        if x % 24 == 10 and not any(a - 8 <= x + 6 <= b for a, b in ((16, 30), (92, 112), (174, 188))):
            k.frame_portrait(r.d, x + 6, 64, rng)
    r.rug((8, 48, 196, 58))
    r.d.rectangle((96, 44, 108, 54), fill=k.OBS_MID, outline=INK)  # the first admiral's statue
    r.d.ellipse((98, 40, 106, 47), fill=k.OBSIDIAN, outline=INK)
    r.block((96, 42, 108, 54))
    for x in (12, 188):
        k.black_banner_h(r.d, x, 42)
    # clerks: three desks and a filing press
    for x in (12, 36, 60):
        r.table(x, 18, 14, 5, k.WOOD, chairs=False)
        k.chair(r.d, x + 5, 25)
        r.d.rectangle((x + 2, 19, x + 6, 22), fill=k.PAPER)
    r.d.rectangle((80, 14, 94, 26), fill=k.WOOD_DARK, outline=INK)
    r.block((80, 12, 94, 26))
    # chart room: the captains' chart chest and a sloped chart table
    r.d.rectangle((112, 14, 128, 24), fill=PLASTER_D, outline=INK)
    r.block((112, 12, 128, 24))
    r.table(150, 18, 26, 6, k.WOOD_DARK, chairs=False)
    r.d.rectangle((152, 19, 174, 23), fill=k.PAPER)
    r.stair(8, 78, 14, 20)                                         # stair 7 up to the map room
    r.stair(184, 78, 14, 16)                                       # stair 6 down to the officers' hall
    # reading room: shelves, two reading tables, armchairs
    for x in (52, 70, 118, 136):
        r.d.rectangle((x, 76, x + 14, 80), fill=k.WOOD_DARK, outline=INK)
        for xx in range(x + 1, x + 14, 2):
            r.d.line((xx, 77, xx, 79), fill=(k.FLAG, k.PAPER, k.STEEL, k.WOOD_LIGHT)[(xx // 2) % 4])
    r.block((52, 74, 88, 80))
    r.block((116, 74, 152, 80))
    r.table(64, 88, 18, 6, k.WOOD)
    r.table(120, 88, 18, 6, k.WOOD)
    r.points = {"gallery_west_door_at": (14, 54), "gallery_west_door": (2, 52),
                "gallery_stairs_down": (178, 88), "gallery_stairs_down_at": (174, 84),
                "gallery_stairs_up": (26, 90), "gallery_stairs_up_at": (30, 86),
                "look_portraits": (60, 44), "look_admiral": (102, 60), "look_chart_chest": (120, 28), "look_clerks": (40, 28)}
    return r


def adm_maproom():
    r = Room(184, 104, "ADMIRALTY 2ND FLOOR: MAP ROOM")
    r.floor(("ellipse", (34, 6, 150, 98)), RF_A, RF_B)               # the round map room
    r.floor(("rect", (4, 30, 40, 66)), k.WOODFLOOR, k.WOODFLOOR_B, 4, "planks")  # chart store, west
    r.floor(("rect", (4, 72, 44, 100)), STONE_A, STONE_B)            # stair 7 landing, south-west
    r.floor(("rect", (142, 10, 180, 36)), k.WOODFLOOR, k.WOODFLOOR_B, 4, "planks")  # the clock closet
    r.floor(("poly", [(78, 96), (106, 96), (110, 102), (74, 102)]), PLASTER_D, PLASTER)  # the telescope bay
    r.d.arc((34, 6, 150, 98), 200, 340, fill=WALL_FACE, width=5)    # the north curve of the wall
    r.wd.arc((34, 6, 150, 98), 200, 340, fill=0, width=5)
    r.threshold((36, 40, 44, 56))
    r.threshold((34, 74, 48, 86))
    r.threshold((132, 18, 146, 30))
    r.threshold((80, 92, 104, 98))
    for a in range(205, 340, 22):                                    # wall charts round the north curve
        x = 92 + math.cos(math.radians(a)) * 52
        y = 52 + math.sin(math.radians(a)) * 40
        r.d.rectangle((x - 6, y - 2, x + 6, y + 4), fill=PLASTER, outline=INK)
        r.d.line((x - 4, y + 2, x + 3, y), fill=k.FLAG_D)
    # the big round map table with the ship models on it
    r.d.ellipse((60, 32, 124, 72), fill=k.WOOD_DARK, outline=INK)
    r.d.ellipse((64, 35, 120, 68), fill=PLASTER, outline=INK)
    r.d.polygon([(74, 48), (86, 40), (102, 44), (112, 54), (104, 64), (88, 62), (78, 58)], fill=(150, 86, 70), outline=INK)
    r.d.polygon([(84, 48), (94, 46), (98, 54), (88, 56)], fill=k.OBSIDIAN)
    for x, y in ((70, 52), (80, 64), (108, 42), (114, 60)):
        r.d.rectangle((x, y, x + 5, y + 2), fill=k.FLAG, outline=INK)
    r.block_ellipse((60, 32, 124, 72))
    for x, y in ((92, 26), (92, 78), (54, 52), (130, 52)):          # chairs round it
        k.chair(r.d, x - 2, y - 2)
    for y in (34, 46):                                               # pigeon-hole shelves in the chart store
        r.d.rectangle((6, y, 22, y + 8), fill=k.WOOD_DARK, outline=INK)
        for yy in range(y + 2, y + 8, 2):
            r.d.line((7, yy, 21, yy), fill=INK)
        r.block((6, y, 22, y + 8))
    r.stair(6, 76, 14, 20)                                           # stair 7 down to the gallery
    r.d.line((84, 100, 98, 96), fill=k.STEEL, width=2)               # the telescope at the bay window
    r.d.ellipse((82, 98, 86, 102), fill=k.STEEL_DARK, outline=INK)
    r.block((80, 98, 100, 102))
    r.d.rectangle((166, 12, 178, 34), fill=PLASTER_D, outline=INK)   # the ladder up to the clock works
    k.ladder_v(r.d, 169, 13, 33)
    r.block((164, 10, 180, 34))
    r.d.ellipse((146, 12, 158, 24), fill=k.WHITE, outline=INK)       # a spare clock face leaning on the wall
    r.d.line((152, 18, 152, 14), fill=INK)
    r.block((146, 12, 158, 24))
    for x in (46, 132):
        k.black_banner_h(r.d, x, 78)
    r.points = {"maproom_stairs": (24, 88), "maproom_stairs_at": (30, 84),
                "look_map_table": (92, 84), "look_telescope_bay": (92, 92), "look_clock_ladder": (158, 30), "look_charts": (28, 52)}
    return r


def skeleton():
    """The deck of the walk-through skeleton, from above: steel ribs, catwalks along both sides
    and the keel walk, cross beams with gaps between them, the stern's engine bay and the planked
    bow section."""
    r = Room(252, 70, "THE SPACESHIP SKELETON: DECK")
    d = r.d
    d.rectangle((0, 0, 251, 69), fill=(60, 50, 56))                  # the berth bed far below
    for x in range(2, 250, 10):
        d.line((x, 1, x, 68), fill=(70, 58, 62))
    hull = [(14, 8), (196, 8), (246, 35), (196, 62), (14, 62)]
    d.polygon(hull, outline=k.STEEL_DARK)
    # the engine bay at the stern: a plated floor with three engine mounts
    r.floor(("rect", (8, 10, 34, 60)), STEELF_A, STEELF_B, 6)
    for ny in (16, 35, 54):
        d.rectangle((6, ny - 4, 16, ny + 4), fill=k.SHIP_GR_D, outline=INK)
        d.rectangle((8, ny - 2, 14, ny + 2), fill=k.SHIP_GR)
        r.block((6, ny - 4, 16, ny + 4))
    # catwalks along both sides and the keel walk down the middle
    for y0 in (10, 30, 50):
        r.floor(("rect", (34, y0, 178, y0 + 10)), k.WOODFLOOR, k.WOODFLOOR_B, 3, "planks")
    # cross beams joining them, with open gaps (holes down to the bed) between
    for x in range(46, 178, 26):
        r.floor(("rect", (x, 10, x + 10, 60)), STEELF_A, STEELF_B, 5)
    # the ribs over the walkways
    for x in range(36, 196, 10):
        d.line((x, 8, x, 9), fill=k.STEEL)
        d.line((x, 61, x, 62), fill=k.STEEL)
    # the planked bow section and the pointed bow
    r.floor(("poly", [(178, 10), (196, 10), (236, 35), (196, 60), (178, 60)]), (176, 136, 96), (160, 122, 84), 3, "planks")
    d.polygon(hull, outline=k.STEEL)
    r.wd.line(hull + [hull[0]], fill=0, width=3)
    for x, y in ((186, 18), (186, 48)):                              # timber piles left on the planks
        d.rectangle((x, y, x + 10, y + 5), fill=k.WOOD_LIGHT, outline=INK)
        r.block((x, y, x + 10, y + 5))
    r.barrel(206, 30, k.TAR)
    d.rectangle((20, 60, 30, 68), fill=k.WOOD_DARK, outline=INK)     # the gangway and ladder 9
    k.ladder_v(d, 22, 60, 68)
    r.wd.rectangle((18, 56, 32, 66), fill=255)
    r.points = {"deck_ladder": (25, 64), "deck_ladder_at": (25, 56),
                "hacker_h6": (210, 44),
                "look_engine_mounts": (24, 35), "look_gaps": (66, 30), "look_bow": (220, 36)}
    return r


CRADLE_OFF = (930, 130)          # cradle floor pixel = outside pixel - CRADLE_OFF (shown at 1x)


def cradle():
    """The cradle floor under the flagship, at the dock's true size: the north wall the ladders
    come down, the hull overhead, keel beams and timber shores, the cable trench, the pump house
    and the tool store in the west, the hangar doors' drive room in the east, and the hatch from
    the service drain tunnel."""
    r = Room(532, 282, "THE CRADLE FLOOR")
    d = r.d
    ox, oy = CRADLE_OFF
    r.floor(("rect", (8, 60, 520, 268)), CONCRETE_A, CONCRETE_B, 14)
    d.rectangle((8, 10, 520, 60), fill=(104, 78, 78), outline=INK)   # the north wall, seen from above
    for yy in range(14, 60, 8):
        d.line((9, yy, 519, yy), fill=(88, 64, 66))
        for xx in range(8 + (yy // 8 % 2) * 8, 520, 16):
            d.line((xx, yy, xx, yy + 8), fill=(88, 64, 66))
    d.rectangle((8, 60, 520, 63), fill=(40, 34, 42))
    r.block((8, 10, 520, 63))
    for lx in (12, 506):                                             # ladders 10 and 11 down the north wall
        d.rectangle((lx - 2, 10, lx + 9, 64), fill=INK)
        k.ladder_v(d, lx, 10, 64)
        r.wd.rectangle((lx - 2, 58, lx + 9, 66), fill=255)
    d.rectangle((8, 260, 520, 268), fill=k.QUAY, outline=INK)        # the south rim walkway
    for x in range(14, 518, 16):
        d.rectangle((x, 263, x + 3, 266), fill=k.OBSIDIAN, outline=INK)
    # the cable trench along the keel line (dry, walked over)
    d.rectangle((40, 158, 496, 164), fill=(46, 40, 50))
    for x in range(44, 496, 12):
        d.line((x, 159, x + 4, 163), fill=(60, 54, 66))
    # the hangar doors and their drive room in the east
    d.rectangle((522, 10, 531, 270), fill=(96, 98, 112), outline=INK)
    for y in list(range(16, 60, 6)) + list(range(110, 160, 6)) + list(range(220, 266, 6)):
        d.rectangle((522, y, 525, y + 2), fill=k.HAZARD)
    r.wall((480, 92, 482, 140))
    r.wall((480, 180, 482, 230))
    r.wall((482, 92, 520, 94))
    r.wall((482, 228, 520, 230))
    r.floor(("rect", (484, 96, 520, 226)), STEELF_A, STEELF_B, 6)
    r.threshold((480, 140, 482, 180), CONCRETE_A)
    d.rectangle((506, 132, 519, 188), fill=k.STEEL_DARK, outline=INK)  # the door drive
    for y in range(136, 186, 8):
        d.ellipse((509, y, 516, y + 6), fill=k.STEEL, outline=INK)
    r.block((506, 132, 519, 188))
    # the pump house in the south-west and the tool store in the north-west
    r.wall((8, 196, 70, 198))
    r.wall((68, 196, 70, 226))
    r.wall((68, 246, 70, 260))
    r.floor(("rect", (8, 200, 66, 258)), STONE_A, STONE_B)
    r.threshold((68, 226, 70, 246), CONCRETE_A)
    d.ellipse((8, 202, 32, 226), fill=k.STEEL_DARK, outline=INK)    # the pump and its pipes
    d.ellipse((14, 208, 26, 220), fill=k.STEEL)
    d.line((32, 206, 64, 206), fill=k.STEEL, width=3)
    r.block_ellipse((8, 202, 32, 226))
    r.block((32, 200, 64, 208))
    r.d.rectangle((46, 240, 62, 254), fill=k.WOOD_DARK, outline=INK)
    r.block((46, 240, 62, 254))
    r.wall((8, 120, 70, 122))
    r.wall((68, 66, 70, 84))
    r.wall((68, 104, 70, 122))
    r.floor(("rect", (8, 64, 66, 118)), k.WOODFLOOR, k.WOODFLOOR_B, 4, "planks")
    r.wd.rectangle((8, 60, 30, 66), fill=255)
    r.threshold((68, 84, 70, 104), CONCRETE_A)
    for x, y in ((10, 96), (10, 107), (22, 107)):
        r.crate(x, y, 10, 9)
    r.d.rectangle((40, 64, 62, 70), fill=k.WOOD, outline=INK)        # the tool bench
    for x in range(42, 62, 4):
        r.d.line((x, 65, x + 2, 69), fill=k.STEEL)
    r.block((40, 62, 62, 70))
    for x in range(36, 62, 8):                                       # coiled hoses and cable drums
        r.d.ellipse((x, 110, x + 6, 116), fill=k.STEEL_DARK, outline=INK)
        r.block((x, 110, x + 6, 116))
    # the keel beams across the pit, with the timber shores leaning on the hull from both sides
    for x in range(96, 472, 44):
        d.rectangle((x, 104, x + 9, 218), fill=k.WOOD_DARK, outline=INK)
        d.line((x + 2, 106, x + 2, 216), fill=k.WOOD_LIGHT)
        r.block((x, 104, x + 9, 156))
        r.block((x, 166, x + 9, 218))
        for (y0, y1) in ((104, 86), (218, 236)):
            d.line((x + 4, y0, x - 8, y1), fill=INK, width=4)
            d.line((x + 4, y0, x - 8, y1), fill=k.WOOD_LIGHT, width=2)
            d.rectangle((x - 13, y1 - 2, x - 3, y1 + 2), fill=k.WOOD_DARK, outline=INK)
            r.block((x - 13, y1 - 2, x - 3, y1 + 2))
    # the flagship's hull overhead, its outline dashed on the floor plan
    hull = [(30 + 2, 98), (950 + 10 + 403 - ox, 98), (1437 - ox, 160), (950 + 10 + 403 - ox, 224), (30 + 2, 224)]
    for a, b in zip(hull, hull[1:] + hull[:1]):
        k.dashed(d, [a, b], k.WHITE, 6, 4, 1)
    for k_ in range(6):                                              # oil stains
        px, py = 120 + k_ * 64, 240 + (k_ * 17) % 14
        d.ellipse((px, py, px + 22, py + 6), fill=(52, 44, 52))
    # hatch 13 from the service drain tunnel
    hx, hy = 1030 - ox, 380 - oy
    d.rectangle((hx - 8, hy - 5, hx + 8, hy + 5), fill=INK, outline=k.WHITE)
    d.line((hx - 6, hy, hx + 6, hy), fill=k.STEEL)
    r.block((hx - 8, hy - 5, hx + 8, hy + 5))
    for x in (150, 300, 440):                                        # lamps along the south rim
        r.lamp(x, 256)
    r.points = {"cradle_ladder_w": (17, 66), "cradle_ladder_w_at": (24, 72),
                "cradle_ladder_e": (510, 66), "cradle_ladder_e_at": (500, 74),
                "cradle_hatch": (hx, hy + 8), "cradle_hatch_at": (hx, hy + 16),
                "bojko": (1112 - ox, 384 - oy - 6),
                "look_hull": (260, 244), "look_shores": (226, 232), "look_pump": (30, 236),
                "look_tool_store": (40, 92), "look_door_drive": (496, 160), "look_trench": (300, 172)}
    return r


def drain():
    """The service drain tunnel: the grate's shaft, the storm culvert, a bend with a sump
    chamber, a long run with timber props, a valve room off it, and the ladder shaft up to
    the hatch in the cradle floor."""
    r = Room(252, 84, "THE SERVICE DRAIN TUNNEL")
    d = r.d
    rng = random.Random(9)
    for _ in range(400):
        d.point((rng.randint(1, 250), rng.randint(1, 82)), fill=(40, 36, 48))
    path = [(16, 40), (62, 40), (62, 62), (112, 62), (112, 24), (172, 24), (172, 44), (234, 44)]
    m = Image.new("L", r.img.size, 0)
    ImageDraw.Draw(m).line(path, fill=255, width=18, joint="curve")
    for p in path:
        ImageDraw.Draw(m).ellipse((p[0] - 9, p[1] - 9, p[0] + 9, p[1] + 9), fill=255)
    layer, ld = k.pcanvas(*r.img.size)
    k.tiles(ld, (0, 0, 251, 83), TUNNEL_A, TUNNEL_B, 6)
    r.img.paste(layer, (0, 0), m)
    r.wd.bitmap((0, 0), m, fill=255)
    d.line(path, fill=(46, 52, 64), width=4, joint="curve")          # the run-off channel down the middle
    r.floor(("rect", (4, 26, 26, 54)), STONE_A, STONE_B)             # the grate's shaft
    r.floor(("ellipse", (46, 52, 84, 80)), TUNNEL_A, TUNNEL_B, 6)    # the sump chamber
    r.floor(("rect", (126, 4, 156, 16)), STEELF_A, STEELF_B, 5)       # the valve room
    r.floor(("rect", (224, 30, 248, 58)), STONE_A, STONE_B)          # the ladder shaft
    d.ellipse((58, 64, 72, 76), fill=(46, 52, 64), outline=INK)       # the sump
    r.block_ellipse((58, 64, 72, 76))
    for x in range(124, 166, 12):                                     # timber props along the run
        d.rectangle((x, 16, x + 3, 19), fill=k.WOOD_DARK, outline=INK)
        d.rectangle((x, 29, x + 3, 32), fill=k.WOOD_DARK, outline=INK)
        r.block((x, 16, x + 3, 19))
        r.block((x, 29, x + 3, 32))
    for y in (6, 10):                                                 # valve wheels
        d.ellipse((130 + y * 2, 5, 136 + y * 2, 11), outline=k.FLAG, width=1)
    d.line((128, 8, 154, 8), fill=k.STEEL)
    r.block((128, 4, 154, 9))
    d.rectangle((6, 30, 22, 50), fill=INK, outline=k.WHITE)          # under the grate: light falls through
    for x in range(8, 22, 3):
        d.line((x, 31, x, 49), fill=(90, 90, 100))
    r.wd.rectangle((6, 30, 22, 50), fill=255)
    d.rectangle((236, 32, 246, 56), fill=INK, outline=k.WHITE)       # the ladder shaft up to hatch 13
    k.ladder_v(d, 238, 32, 56)
    r.block((236, 30, 248, 58))
    r.points = {"drain_grate": (8, 40), "drain_grate_at": (20, 40),
                "drain_hatch": (236, 44), "drain_hatch_at": (228, 44),
                "look_sump": (66, 60), "look_valves": (140, 14), "look_props": (140, 24)}
    return r


AREA_DRAW = {
    "adm_hall": (adm_hall, 2), "adm_gallery": (adm_gallery, 2), "adm_maproom": (adm_maproom, 2),
    "cradle": (cradle, 1), "tower_ground": (tower_ground, 2), "tower_signal": (tower_signal, 2), "arsenal": (arsenal, 2),
    "skeleton": (skeleton, 2), "drain": (drain, 2),
}
ROW_ORDER = [["adm_hall", "adm_gallery", "adm_maproom"], ["cradle", "tower_ground", "tower_signal", "arsenal"], ["skeleton", "drain"]]
GAP = 64
FIRST_ROW_Y = OUT_H + 64


def layout(areas):
    """Places the areas in rows below the outside: name -> (x, y) of the top-left corner."""
    y = FIRST_ROW_Y
    out = {}
    for row in ROW_ORDER:
        x = 32
        tallest = 0
        for name in row:
            img, scale = areas[name]["room"].img, areas[name]["scale"]
            out[name] = (x // CELL * CELL, y // CELL * CELL)
            x += img.width * scale + GAP
            tallest = max(tallest, img.height * scale)
        y += tallest + GAP
    return out


def main():
    debug = "--debug" in sys.argv
    ASSETS.mkdir(parents=True, exist_ok=True)
    for old in ASSETS.glob("sprite_*.png"):
        old.unlink()
    ground, sprites = scenery()
    walk_out = walk_mask(sprites)
    areas = {}
    for name, (draw, scale) in AREA_DRAW.items():
        areas[name] = {"room": draw(), "scale": scale}
    origins = layout(areas)
    map_w = max(OUT_W, max(origins[n][0] + a["room"].img.width * a["scale"] for n, a in areas.items())) + 32
    map_h = max(origins[n][1] + a["room"].img.height * a["scale"] for n, a in areas.items()) + 32
    map_w, map_h = (map_w + CELL - 1) // CELL * CELL, (map_h + CELL - 1) // CELL * CELL
    assert map_h < 3990, "actors' depth is z_index 100 + y and stops at 4096"
    W, H = map_w // CELL, map_h // CELL
    for name, a in areas.items():
        x, y = origins[name]
        a["origin"] = (x, y)
        a["rect"] = (x, y, x + a["room"].img.width * a["scale"], y + a["room"].img.height * a["scale"])

    def open_out(px, py):
        return all(0 <= px + dx < OUT_W and 0 <= py + dy < OUT_H and walk_out.getpixel((px + dx, py + dy))
                   for dx, dy in ((0, 0), (-2, 0), (2, 0), (0, -2), (0, 2)))

    walk = [[False] * W for _ in range(H)]
    owner = {}
    for row in range(H):
        for col in range(W):
            x, y = col * CELL + CELL // 2, row * CELL + CELL // 2
            if y < OUT_H and x < OUT_W:
                owner[(col, row)] = "outside"
                walk[row][col] = 0 < col < W - 1 and 0 < row < OUT_H // CELL - 1 and open_out(x, y)
                continue
            walk[row][col] = not (y < OUT_H + CELL)
            for name, a in areas.items():
                x0, y0, x1, y1 = a["rect"]
                if x0 - RING * CELL <= x < x1 + RING * CELL and y0 - RING * CELL <= y < y1 + RING * CELL:
                    owner[(col, row)] = name
                    s = a["scale"]
                    sx, sy = (x - x0) // s, (y - y0) // s
                    m = a["room"].walk
                    reach = 1 if s == 2 else 2
                    walk[row][col] = x0 <= x < x1 and y0 <= y < y1 and all(
                        0 <= sx + dx < m.width and 0 <= sy + dy < m.height and m.getpixel((sx + dx, sy + dy))
                        for dx, dy in ((0, 0), (-reach, 0), (reach, 0), (0, -reach), (0, reach)))

    # The body's 8 x 6 box fills a cell exactly and catches on the corners of a
    # one-cell passage, so only cells that are part of an open 2 x 2 square stay open.
    wide = [[False] * W for _ in range(H)]
    for row in range(H - 1):
        for col in range(W - 1):
            if walk[row][col] and walk[row][col + 1] and walk[row + 1][col] and walk[row + 1][col + 1]:
                wide[row][col] = wide[row][col + 1] = wide[row + 1][col] = wide[row + 1][col + 1] = True
    walk = wide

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

    markers = []
    problems = []
    cut_off = set()

    def marker(name, x, y):
        markers.append(dict(id=0, name=name, type="marker", point=True, x=x, y=y, width=0, height=0, visible=True))

    def region(name, points, origin, scale):
        first = next(iter(points.values()))
        start = cell_of((origin[0] + first[0] * scale, origin[1] + first[1] * scale))
        if not walk[start[1]][start[0]]:
            start = min((c_ for c_, o in owner.items() if o == name and walk[c_[1]][c_[0]]),
                        key=lambda q: (q[0] - start[0]) ** 2 + (q[1] - start[1]) ** 2)
        reached = flood(start)
        dropped = [cell for cell, who in owner.items() if who == name and cell not in reached and walk[cell[1]][cell[0]]]
        if len(dropped) > (64 if name == "outside" else 6):
            problems.append(f"{name}: {len(dropped)} open cells are cut off from the rest")
        for cell in dropped:
            walk[cell[1]][cell[0]] = False
            cut_off.add(cell)
        for pname, (px, py) in points.items():
            x, y = origin[0] + px * scale, origin[1] + py * scale
            best = min(reached, key=lambda q: (q[0] * CELL + 4 - x) ** 2 + (q[1] * CELL + 4 - y) ** 2)
            bx, by = best[0] * CELL + 4, best[1] * CELL + 4
            distance = math.hypot(bx - x, by - y)
            if pname.endswith("_at") or pname.startswith(STAND_PREFIXES):
                if distance > 40:
                    problems.append(f"{pname} is {distance:.0f}px from open ground")
                # 2 px below the cell's centre the body's 8 x 6 box (above the feet) lies wholly
                # inside the cell, so the physics never pushes it off the marker.
                marker(pname, bx, by + 2)
            else:
                if distance > 26:
                    problems.append(f"{pname} is {distance:.0f}px from the nearest place to stand (the reach is 31)")
                marker(pname, round(x), round(y))
        return reached

    counts = {"outside": len(region("outside", {**OUTSIDE_POINTS, **NPC_OUTSIDE, **STORY_POINTS}, (0, 0), 1))}
    for name, a in areas.items():
        counts[name] = len(region(name, {**a["room"].points, **NPC_AREAS.get(name, {})}, a["origin"], a["scale"]))
        marker(f"{name}_rect_origin", *a["origin"])
        marker(f"{name}_rect_end", *a["rect"][2:])
    marker("lasta_at", *LASTA_TOP_LEFT)
    marker("outside_rect_end", OUT_W, OUT_H)
    for m in markers:
        if m["name"].endswith("_at") and not walk[int(m["y"]) // CELL][int(m["x"]) // CELL]:
            problems.append(f"{m['name']} is on a blocked cell")
    at = {m["name"]: (m["x"], m["y"]) for m in markers}
    for m in markers:
        if m["name"].startswith(PEOPLE_PREFIXES):
            for link in LINK_SPOTS:
                for end in (link, link + "_at"):
                    distance = math.hypot(at[end][0] - m["x"], at[end][1] - m["y"])
                    if distance < 40:
                        problems.append(f"{m['name']} stands {distance:.0f}px from {end}")
    if problems and not debug:
        raise AssertionError("\n".join(problems))
    for p in problems:
        print("WARNING", p)

    objects, tiles, images = [], [], {}

    def gid(name, img):
        if name not in images:
            images[name] = len(images) + 100
            img.save(ASSETS / name)
            tiles.append(dict(id=len(images) - 1, image=f"../assets/art/kalafat/{name}", imagewidth=img.width, imageheight=img.height))
        return images[name]

    def obj(name, image_name, img, x, bottom, scale=1):
        objects.append(dict(id=0, name=name, gid=gid(image_name, img), x=x, y=bottom, width=img.width * scale,
                            height=img.height * scale, rotation=0, visible=True))

    obj("ground_backdrop", "ground.png", ground, 0, OUT_H)
    for name, a in areas.items():
        obj("ground_backdrop", f"area_{name}.png", a["room"].img, a["origin"][0], a["rect"][3], a["scale"])
    for index, (bottom, sprite, x) in enumerate(sprites):
        obj("kalafat_scenery", f"sprite_{index:03d}.png", sprite, round(x), round(bottom))

    blockers = [0 if walk[y][x] else 1 for y in range(H) for x in range(W)]
    Image.new("RGBA", (CELL, CELL)).save(ASSETS / "collision.png")
    layers = [dict(id=1, name="Background", type="objectgroup", objects=[o for o in objects if o["name"] == "ground_backdrop"], visible=True, opacity=1),
              dict(id=2, name="Walls", type="tilelayer", width=W, height=H, x=0, y=0, opacity=1, visible=True, data=blockers),
              dict(id=3, name="Town", type="objectgroup", objects=[o for o in objects if o["name"] != "ground_backdrop"], visible=True, opacity=1, draworder="topdown"),
              dict(id=4, name="Markers", type="objectgroup", objects=markers, visible=True, opacity=1)]
    everything = [o for layer in layers if layer["type"] == "objectgroup" for o in layer["objects"]]
    for i, item in enumerate(everything, 1):
        item["id"] = i
    terrain = dict(type="tileset", version="1.10", name="kalafat_terrain", tilewidth=CELL, tileheight=CELL, tilecount=1, columns=1,
                   image="../assets/art/kalafat/collision.png", imagewidth=CELL, imageheight=CELL, margin=0, spacing=0)
    objectset = dict(type="tileset", version="1.10", name="kalafat_objects", tilewidth=map_w, tileheight=map_h,
                     tilecount=len(tiles), columns=0, tiles=tiles)
    world = dict(type="map", version="1.10", tiledversion="1.11.0", orientation="orthogonal", renderorder="right-down",
                 infinite=False, width=W, height=H, tilewidth=CELL, tileheight=CELL, nextlayerid=5, nextobjectid=len(everything) + 1,
                 layers=layers, tilesets=[dict(firstgid=1, source="kalafat_terrain.tsj"), dict(firstgid=100, source="kalafat_objects.tsj")])
    for name, data in (("kalafat.tmj", world), ("kalafat_terrain.tsj", terrain), ("kalafat_objects.tsj", objectset)):
        (MAPS / name).write_text(json.dumps(data, indent=2) + "\n")
    print(f"Kalafat: {W}x{H} tiles of {CELL} px, {len(objects)} objects, {sum(blockers)} blocked cells, {len(markers)} markers")
    print("  " + ", ".join(f"{n} {v}" for n, v in counts.items()) + " open cells")

    if debug:
        view = Image.new("RGBA", (map_w, map_h), (0, 0, 0, 255))
        view.alpha_composite(ground)
        for name, a in areas.items():
            img = a["room"].img
            view.alpha_composite(img.resize((img.width * a["scale"], img.height * a["scale"]), Image.NEAREST), a["origin"])
        for bottom, sprite, x in sprites:
            view.alpha_composite(sprite, (int(x), int(bottom - sprite.height + 1)))
        layer = Image.new("RGBA", view.size, (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        for row in range(H):
            for col in range(W):
                if not walk[row][col] and (col, row) in owner:
                    tint = (0, 120, 255, 160) if (col, row) in cut_off else (255, 0, 0, 90)
                    ld.rectangle((col * CELL, row * CELL, col * CELL + CELL - 1, row * CELL + CELL - 1), fill=tint)
        for m in markers:
            ld.ellipse((m["x"] - 2, m["y"] - 2, m["x"] + 2, m["y"] + 2), fill=(0, 255, 0, 255))
            if not m["name"].endswith(("_rect_origin", "_rect_end")):
                ld.text((m["x"] + 3, m["y"] - 4), m["name"], fill=(255, 255, 255, 255))
        view.alpha_composite(layer)
        view.convert("RGB").crop((0, 0, OUT_W, OUT_H)).save("/dev/shm/kalafat_walk.png")
        for name, a in areas.items():
            x0, y0, x1, y1 = a["rect"]
            part = view.crop((x0 - 16, y0 - 16, x1 + 16, y1 + 16)).convert("RGB")
            f = 2 if a["scale"] == 2 else 1
            part.resize((part.width * f, part.height * f), Image.NEAREST).save(f"/dev/shm/kalafat_{name}.png")


if __name__ == "__main__":
    main()
