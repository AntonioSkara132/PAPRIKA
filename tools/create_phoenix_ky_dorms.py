#!/usr/bin/python3
"""The KinderYouth school's dormitory floor (approved 2026-11-28, art/concepts/ky_dorms_rooms_concept.png,
drawn by create_ky_dorms_concept.py, whose pictures this uses).

One elliptical hall round the crater ("ky_dorms"), the same size as the teachers' hall above it, with the
bridge straight across the crater, and ten rooms, each its own area "ky_dm_<short>". Eight rooms have a
door in the hall: going through it ("kdmh_<short>") moves the party into the room, and the room's own door
("kdmr_<short>") takes it back. The boot room opens off the far stairs and the linen store off the near
stairs, through doors "kdm_<from>_<to>".

The three dormitories' hall doors keep their ids, "kdorm_a", "kdorm_b" and "kdorm_c": they are locked until
Olgra opens them (PhoenixStorm._open_dorm), and after that they lead into the dormitory.

Four doors between areas are bolted, with the ids and flags of the old floor (BOLTS; PhoenixCrater.AREA_BOLTS
mirrors it): "kbolt_" doors are bolted on one side and open from that side only, after which they stay open
(the flag "<id>_open"); "kshut_" doors are bolted on both sides and never open.

The near stairs keep "kdorm_up_w" and "kdorm_yard" (down to the drill yard), the far stairs "kdorm_up_e".

places() returns {area: Place} with the picture, the walk mask and the points at 1x, for build_phoenix_world.py.
"""

import pathlib
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

from create_phoenix_concept import INK
import create_phoenix_ky_wings as kw
import create_phoenix_ky_teachers as kt
import create_ky_dorms_concept as concept

BAND = kw.BAND
Place = kt.Place
HALL_ROOMS = concept.HALL_ROOMS
SIDE_ROOMS = concept.SIDE_ROOMS
# The hall doors that keep their old ids: the dormitories.
HALL_IDS = {"dorm_a": "kdorm_a", "dorm_b": "kdorm_b", "dorm_c": "kdorm_c"}
# The bolted doors: id -> its two spots, the bolt side first ("kshut_" doors: either order).
BOLTS = {
    "kbolt_dorms_1": ("kdmr_matron", "kdmh_matron"),
    "kbolt_dorms_2": ("kdm_linen_cooler", "kdm_cooler_linen"),
    "kshut_dorms_1": ("kdmh_cooler", "kdmr_cooler"),
    "kshut_dorms_2": ("kdm_matron_near_stairs", "kdm_near_stairs_matron"),
}
# Things to look at (PhoenixWorld.SPOTS and LOOKS): room, then its pixel.
LOOKS = {"kdorm_wash": ("wash", (56, 72)), "kdorm_matron": ("matron", (72, 88)), "kdorm_linen": ("linen", (40, 64)),
         "kdorm_cell": ("cooler", (32, 40)), "kdorm_boots": ("boots", (68, 42))}
# Furniture the concept draws without blocking it.
EXTRA_BLOCKED = {
    "boots": lambda w, h: [(w // 2 - 10, (BAND + h) // 2 + 4, w // 2 + 10, (BAND + h) // 2 + 12)],    # the polish box
    "wash": lambda w, h: [(w // 2 - 3, BAND + 44, w // 2 + 3, BAND + 52)],                             # the pump
    "linen": lambda w, h: [(w // 2 - 8, h - 26, w // 2 + 8, h - 18)],                                  # the basket
    "cooler": lambda w, h: [(w - 24, h - 24, w - 14, h - 14)],                                         # the bucket
    "matron": lambda w, h: [(22, h - 32, 28, h - 26)],                                                 # the chair
}


def hall_door_at(short, w, h, am):
    """Where a room's hall door is along its wall (as on the concept sheet)."""
    wall = kt.door_wall(am)
    if wall in ("left", "right"):
        return wall, BAND + (h - BAND) // 2
    if short == "dorm_c":
        return wall, w - 34
    if short == "matron":
        return wall, w // 2 + 4
    return wall, w // 2


def doors_of():
    """{room: [(wall, along, state, bolt_here, spot id, the spot it leads to)]} and the hall's doors."""
    doors = {short: [] for short, *_ in HALL_ROOMS + SIDE_ROOMS}
    sizes = {short: size for short, _t, _k, _f, size, *_ in HALL_ROOMS + SIDE_ROOMS}
    hall = []
    for short, _title, _kind, _floor, (w, h), am, state in HALL_ROOMS:
        wall, at = hall_door_at(short, w, h, am)
        outside = HALL_IDS.get(short, f"kdmh_{short}")
        doors[short].append((wall, at, state, state == "shut" or state == "bolt", f"kdmr_{short}", outside))
        hall.append((short, am, state, outside))
    for (ra, wa, sa), (rb, wb, sb), state, bolt_in in concept.LINKS:
        for (r, wall, share), other in (((ra, wa, sa), rb), ((rb, wb, sb), ra)):
            w, h = sizes[r]
            at = int(w * share) if wall in ("back", "front") else int(BAND + (h - BAND) * share)
            doors[r].append((wall, at, state, state == "shut" or bolt_in == r, f"kdm_{r}_{other}", f"kdm_{other}_{r}"))
    return doors, hall


def hall(hall_doors):
    """The dormitory hall: the concept's picture, its walk mask and its points."""
    img, _spots = concept.hall([(am, state, n) for n, (_s, am, state, _id) in enumerate(hall_doors)])
    mask = Image.new("L", img.size, 0)
    m = ImageDraw.Draw(mask)
    cx, cy = kt.CENTRE
    rx, ry = kt.HALL_R
    m.ellipse((cx - rx + 4, cy - ry + 4, cx + rx - 4, cy + ry - 4), fill=255)
    crx, cry = kt.CRATER_R
    m.ellipse((cx - crx - 2, cy - cry - 2, cx + crx + 2, cy + cry + 2), fill=0)
    m.rectangle(kt.BRIDGE, fill=255)
    for am in (-160, -20, 20, 62, 118, 160):                    # the pillars (concept.hall draws them)
        x, y = kt.rim(am, 0.92)
        m.rectangle((x - 5, y - 4, x + 5, y + 6), fill=0)
    points = {}
    for _short, am, _state, name in hall_doors:
        side = kt.side_of(am)
        x, y = kt.rim(am)
        if side == "north":
            points[name], points[name + "_at"] = (x, y + 2), (x, y + 12)
        elif side == "south":
            points[name], points[name + "_at"] = (x, y - 3), (x, y - 12)
        else:
            sx = 1 if side == "east" else -1
            points[name], points[name + "_at"] = (x - sx * 4, y), (x - sx * 14, y)
    # The first point is where the build's flood starts: the door to the near stairs.
    first = "kdmh_near_stairs_at"
    points = {first: points.pop(first), **{k: (round(x), round(y)) for k, (x, y) in points.items()}}
    return Place("ky_dorms", "THE DORMITORY HALL", img, mask, points)


def room(short, title, kind, flr, size, doors):
    """One room as its own place, drawn as on the concept sheet, with its walk mask and points."""
    w, h = size
    a = kw.Area(f"ky_dm_{short}", title, w, h)
    concept.floor(a, flr)
    kw.band(a, kw.WALLS.get(kind, kw.BASALT_DARK))
    skip_back = [at for wall, at, *_ in doors if wall == "back"]
    points = {}
    if short in concept.FLIGHTS:
        for name, (spot, stand) in kw.stairs_flights(a, concept.FLIGHTS[short]).items():
            points[name], points[name + "_at"] = spot, stand
    if kind == "dorm":
        skips = [(wall, at) for wall, at, *_ in doors if wall in ("back", "front")]
        if short == "dorm_a":
            concept.dormitory(a, 6, 6, skip=skips)
        elif short == "dorm_b":
            concept.dormitory(a, 6, 6, small=True, skip=skips)
        else:
            concept.dormitory(a, 4, 4, skip=skips, luka=True)
    else:
        {"wash": lambda: concept.wash_room(a, skip_back), "matron": lambda: concept.matron_room(a),
         "boots": lambda: concept.boot_room(a), "linen": lambda: concept.linen_store(a),
         "cell": lambda: concept.cooler(a), "stairs": lambda: None}[kind]()
    a.blocked += EXTRA_BLOCKED.get(short, lambda _w, _h: [])(w, h)
    decor = {"cell": "", "stairs": "", "boots": "", "dorm": ""}.get(kind, kind)
    kw.wall_decor(a, decor, skip_back)
    concept.wall_extras(a, kind)
    for wall, at, state, bolt_here, name, _to in doors:
        stand = kw.draw_door(a, wall, at, state, bolt_here=bolt_here)
        points[name] = {"back": (at, BAND + 2), "front": (at, h - 4), "left": (3, at), "right": (w - 4, at)}[wall]
        points[name + "_at"] = stand
    ImageDraw.Draw(a.img).rectangle((0, 0, w - 1, h - 1), outline=INK, width=2)
    a.m.rectangle((4, BAND + 2, w - 5, h - 5), fill=255)
    for b in a.blocked:
        a.m.rectangle(b, fill=0)
    for name, (where, at) in LOOKS.items():
        if where == short:
            points[name] = at
    # The first point is where the build's flood starts: the stand point of the door back to the hall,
    # or, for the rooms with no hall door, of their first door.
    first = next(k for k in points if k.endswith("_at") and k.startswith(("kdmr_", "kdm_")))
    points = {first: points.pop(first), **points}
    return Place(a.key, title, a.img, a.mask, points)


def places():
    """{area: Place}: the hall, then the ten rooms."""
    doors, hall_doors = doors_of()
    out = {"ky_dorms": hall(hall_doors)}
    for short, title, kind, flr, size, *_ in HALL_ROOMS + SIDE_ROOMS:
        out[f"ky_dm_{short}"] = room(short, title.upper(), kind, flr, size, doors[short])
    return out


def links():
    """The links between this floor's spots, for PhoenixWorld.LINKS: {spot: the stand point it leads to}."""
    doors, _hall = doors_of()
    out = {}
    for room_doors in doors.values():
        for _wall, _at, _state, _bolt, name, to in room_doors:
            out[name] = to + "_at"
            out[to] = name + "_at"
    return out


if __name__ == "__main__":
    for key, place in places().items():
        print(key, place.img.size, list(place.points))
    for k, v in links().items():
        print(f'"{k}": "{v}",')
