#!/usr/bin/python3
"""The KinderYouth school's great hall floor, the top floor round the crater (approved 2026-11-28,
art/concepts/ky_great_hall_rooms_concept.png, drawn by create_ky_great_hall_concept.py, whose pictures
this uses as they are).

One elliptical hall round the crater ("ky_hall"), with no bridge, at the same size and in the same
place as the teachers' hall under it, and ten rooms, each its own area: "ky_gh_<short>", and Opto's
room, which keeps its area "ky_opto". Going through a door in the hall ("kghh_<short>") moves the
party into the room, and the room's door ("kghr_<short>") takes it back; Opto's room uses
"kyh_opto" and "opto_room_door". Doors join some rooms to each other ("kghd_<room>_<other room>"),
and five doors are bolted (PhoenixCrater.AREA_BOLTS): the headmaster's
hall door is bolted on his side, the kitchen's hall door on both sides, the kitchen's door to the
chapel on the kitchen side, the dining hall's door to the far stairs on the dining hall side, and
the trophy room's door to the near stairs on both sides. The trophy room has no hall door.

The near stairs ("kyh_down_w") and the far stairs ("kyh_down_e") go down to the teachers' floor.

places() returns {area: Place} with the picture, the walk mask and the points at 1x, for
build_phoenix_world.py; the hall comes first, then the rooms in the order the build lays them out.
"""

import create_ky_great_hall_concept as ghc
import create_phoenix_ky_teachers as kt

BAND = ghc.BAND
TITLES = {
    "great": "THE GREAT HALL", "headmaster": "THE HEADMASTER'S OFFICE", "trophies": "THE TROPHY ROOM",
    "seniors": "THE SENIORS' CORRIDOR", "near_stairs": "THE NEAR STAIRS", "far_stairs": "THE FAR STAIRS",
    "opto": "OPTO'S ROOM", "chapel": "THE PHOENIX CHAPEL", "kitchen": "THE KITCHEN", "dining": "THE DINING HALL",
}
# The order the build lays the rooms out in: beside the hall, then below it.
ORDER = ["great", "headmaster", "trophies", "seniors", "near_stairs", "far_stairs", "opto", "chapel", "kitchen", "dining"]


def area_of(short):
    return "ky_opto" if short == "opto" else f"ky_gh_{short}"


def hall_door(short):
    """The door into room `short` from the hall, and the room's own door back out."""
    if short == "opto":
        return "kyh_opto", "opto_room_door"
    return f"kghh_{short}", f"kghr_{short}"


def hall_place():
    img, mask, ends = ghc.hall()
    points = {}
    for _num, short, _am, _kind, _bar in ghc.HALL_DOORS:
        spot, stand = ends[short]
        name = hall_door(short)[0]
        points[name + "_at"] = (round(stand[0]), round(stand[1]))
        points[name] = (round(spot[0]), round(spot[1]))
    # The first point is where the build's flood starts: the door to the near stairs.
    first = "kghh_near_stairs_at"
    points = {first: points.pop(first), **points}
    return kt.Place("ky_hall", "THE GREAT HALL FLOOR", img, mask, points)


def room_place(short, doors):
    a = ghc.room(short, doors)
    points = {}
    for lid, (spot, stand, _wall) in a.ends.items():
        if lid[0] == "hall":
            name = hall_door(short)[1]
        else:
            (ra, _wa, _aa), (rb, _wb, _ab), _kind, _bar = ghc.LINKS[lid[1]]
            name = f"kghd_{short}_{rb if short == ra else ra}"
        points[name + "_at"] = stand
        points[name] = spot
    if short in ("near_stairs", "far_stairs"):
        # The flight down, as ghc.stairs draws it: a hole in the floor near the bottom wall.
        x = 18 if short == "near_stairs" else a.w - 44
        y0 = a.h - 54
        name = "kyh_down_w" if short == "near_stairs" else "kyh_down_e"
        points[name] = (x + 13, y0 + 6)
        points[name + "_at"] = (x + 13, y0 - 8)
    elif a.look:
        points[a.look[0]] = a.look[1]
    if short == "opto":
        points["opto_room_desk"] = (38, BAND + 8)
        points["opto_room_sits"] = (a.w - 44, BAND + 20)
    return kt.Place(area_of(short), TITLES[short], a.img, a.mask, points)


def places():
    """{area: Place}: the hall, then the ten rooms."""
    doors = ghc.doors_of()
    out = {"ky_hall": hall_place()}
    for short in ORDER:
        out[area_of(short)] = room_place(short, doors[short])
    return out


if __name__ == "__main__":
    import sys
    from PIL import Image, ImageDraw
    out = sys.argv[1] if len(sys.argv) > 1 else "/tmp/check"
    for key, place in places().items():
        view = place.img.convert("RGB").copy()
        red = Image.new("RGB", view.size, (255, 0, 0))
        view = Image.composite(view, Image.blend(view, red, 0.45), place.mask)
        vd = ImageDraw.Draw(view)
        for name, (x, y) in place.points.items():
            vd.ellipse((x - 1, y - 1, x + 1, y + 1), fill=(0, 255, 0))
            vd.text((x + 2, y - 4), name, fill=(255, 255, 255))
        view.resize((view.width * 3, view.height * 3), Image.NEAREST).save(f"{out}/gh_{key}.png")
    print("ok")
