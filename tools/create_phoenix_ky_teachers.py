#!/usr/bin/python3
"""The KinderYouth school's teachers' floor (approved 2026-11-28, art/concepts/ky_teachers_rooms_concept.png).

One elliptical hall round the crater ("ky_classes"), with a bridge straight across the crater from
the near stairs (west) to the far stairs (east), and ten rooms, each its own area, entered through
a door in the hall: going through it moves the party into the room, and the room's own door takes
it back. The rooms are drawn like the first school rooms (create_phoenix_ky_rooms.py): a plain
rectangle with its back wall seen from the front. The crater is drawn at the same angle: through
its rim you see the far inside wall going down past the galleries of the floors below to the lava.

The hall's back wall runs round its upper arc. A room north of the hall has its door in that wall
and its own door at its bottom edge; a room south of the hall is reached through a doorway in the
hall's lower rim and has its door in its back wall; the two stairwells open off the ends of the
bridge, through their side walls. No door on this floor is bolted. On the south side the library opens into
classroom 2, classroom 2 into the map room and the map room into the far stairs room, through closed doors
(SIDE_DOORS).

places() returns {area: Place} with the picture, the walk mask and the points at 1x, for
build_phoenix_world.py. Run it to write the concept sheet.
"""

import math
import pathlib

from PIL import Image, ImageDraw

from create_phoenix_concept import (INK, BASALT, BASALT_LIGHT, BASALT_DARK, LAVA, LAVA_HOT, LAVA_DEEP, GLOW, FLAG,
                                    DOOR, WOOD, WOOD_DARK, ASH, ASH_LIGHT, shade)
import create_phoenix_ky_floors as kf
import create_phoenix_ky_wings as kw

BAND = kw.BAND
HALL_R = (212, 140)
FACE = 26                      # the height of the hall's back wall, seen from the front
MARGIN = 8
HALL_W, HALL_H = 2 * HALL_R[0] + 2 * MARGIN, 2 * HALL_R[1] + FACE + 2 * MARGIN
# The crater's centre in the hall's picture (PhoenixCrater.GEOMETRY mirrors it, and CRATER_R and BRIDGE).
CENTRE = (HALL_R[0] + MARGIN, HALL_R[1] + FACE + MARGIN)
# The crater, seen at the rooms' angle: the rim is a flattened ellipse, and through it you see
# the far inside wall going down, the galleries of the floors below as ledges on it, and the
# lava at the bottom. CRATER_DEPTH is how far down the lava shows, in picture pixels.
CRATER_R = (128, 80)
CRATER_DEPTH = 112
LEDGES = (0.3, 0.58)           # the dormitory floor's gallery and the drill yard's edge
BRIDGE_H = 22
BRIDGE = (CENTRE[0] - CRATER_R[0] - 8, CENTRE[1] - BRIDGE_H // 2, CENTRE[0] + CRATER_R[0] + 8, CENTRE[1] + BRIDGE_H // 2)
# The vents on the hall's floor (PhoenixCrater.GEOMETRY mirrors them).
VENTS = ((220, 288), (340, 110), (110, 240))
SIZES = {"class": (190, 112), "study": (140, 100), "library": (156, 112), "maps": (156, 104),
         "records": (104, 104), "store": (104, 104), "stairs": (104, 88)}
# The rooms round the hall: (short name, title, kind, floor, angle). The angle is where the room's door
# is on the hall's rim, in degrees: -90 north, 0 east (the far side), 90 south, 180 west (the near side).
# Each room is the area "ky_cl_<short name>".
ROOMS = [
    ("class1", "CLASSROOM 1", "class", "tile", -90),
    ("study", "TEACHERS' STUDY", "study", "wood", -48),
    ("records", "RECORDS", "records", "plain", -24),
    ("far_stairs", "THE FAR STAIRS", "stairs", "plain", 0),
    ("maps", "THE MAP ROOM", "maps", "wood", 38),
    ("class2", "CLASSROOM 2", "class", "tile", 90),
    ("library", "SCHOOL LIBRARY", "library", "wood", 142),
    ("near_stairs", "THE NEAR STAIRS", "stairs", "plain", 180),
    ("store", "THE STORE", "store", "plain", 204),
    ("instructors", "INSTRUCTORS' ROOM", "study", "wood", 228),
]
STAIRS = {"far_stairs": [("kcl_up_e", True), ("kcl_down_e", False)],
          "near_stairs": [("kcl_up_w", True), ("kcl_down_w", False)]}
# Things to look at in the rooms (PhoenixWorld.SPOTS and LOOKS): room, then a place in it, as a share
# of the floor under the back wall.
LOOKS = {"kcl_classroom": ("class1", .5, 0.0), "kcl_classroom_2": ("class2", .5, 0.0),
         "kcl_teachers": ("study", .5, .45), "kcl_teachers_2": ("instructors", .5, .45),
         "kcl_maps": ("maps", .5, .45), "kcl_library": ("library", .25, .1), "kcl_store": ("store", .5, .5),
         "kcl_records": ("records", .12, .5)}
# Doors between neighbouring rooms (PhoenixWorld.LINKS "kcld_<from>_<to>"): the library's back stacks open
# into classroom 2, classroom 2 into the map room, and the map room into the far stairs room, the way round to
# the far stairs (KyTeachersNight). Each end is (room, wall, where along the wall as a share: of the floor below
# the back wall for a side wall, of the width for the front wall). The library's door stays locked until the
# librarian opens it.
SIDE_DOORS = [(("library", "right", .55), ("class2", "left", .55)),
              (("class2", "right", .55), ("maps", "left", .55)),
              (("maps", "right", .55), ("far_stairs", "front", .3))]


class Place:
    def __init__(self, key, title, img, mask, points):
        self.key, self.title, self.img, self.mask, self.points = key, title, img, mask, points


def side_of(am):
    s = math.sin(math.radians(am))
    return "north" if s < -0.35 else "south" if s > 0.35 else ("east" if math.cos(math.radians(am)) > 0 else "west")


def rim(am, k=1.0):
    a = math.radians(am)
    cx, cy = CENTRE
    return (cx + HALL_R[0] * k * math.cos(a), cy + HALL_R[1] * k * math.sin(a))


def crater(img, centre):
    """Draws the crater on `img`, clipped to its rim, then the rim and the bridge over it."""
    cx, cy = centre
    rx, ry = CRATER_R
    w, h = img.size
    layer = Image.new("RGBA", (w, h))
    ld = ImageDraw.Draw(layer)

    def ell(dy, k=1.0):
        return (cx - rx * k, cy - ry * k + dy, cx + rx * k, cy + ry * k + dy)

    def wall_colour(t, dark_by):
        dark = shade(BASALT_DARK, dark_by)
        glow = max(0.0, (t - 0.55) / 0.45)                       # the lava lights the lowest part red
        return tuple(int(dark[j] * (1 - glow) + (LAVA_DEEP[j] * 0.8) * glow) for j in range(3))

    # The inside wall, top to bottom: each deeper slice is drawn over the one above it, so what
    # stays in sight near the far rim is the top of the wall and the lowest part is the bottom.
    steps = 56
    for i in range(steps + 1):
        t = i / steps
        col = wall_colour(t, int(-10 - 26 * math.sin(math.pi * min(t, 0.9))))
        ld.ellipse(ell(t * CRATER_DEPTH), fill=col)
        if i % 7 == 3:                                           # the strata in the rock
            ld.arc(ell(t * CRATER_DEPTH), 200, 340, fill=shade(col, 12))
    for t in LEDGES:                                             # the galleries of the floors below
        dy = t * CRATER_DEPTH
        ld.ellipse(ell(dy - 3, 1.0), fill=shade(ASH, -8 - int(36 * t)), outline=INK)
        ld.ellipse(ell(dy + 1, 0.93), fill=shade(BASALT_DARK, -20 - int(20 * t)))
        ld.arc(ell(dy + 1, 0.93), 180, 360, fill=shade(ASH_LIGHT, -30 - int(40 * t)))
        for j in range(steps // 2):                              # the wall below each ledge, going on down
            tt = t + (1 - t) * j / (steps // 2)
            ld.ellipse(ell(tt * CRATER_DEPTH + 1, 0.93), fill=wall_colour(tt, int(-20 - 20 * tt)))
    for t in LEDGES:                                             # torches on the far side of each gallery below
        for deg in range(205, 340, 22):
            x = cx + rx * 0.965 * math.cos(math.radians(deg))
            y = cy + ry * 0.965 * math.sin(math.radians(deg)) + t * CRATER_DEPTH - 2
            ld.rectangle((x, y - 3, x, y), fill=WOOD_DARK)
            ld.point((x, y - 4), fill=LAVA_HOT)
            ld.point((x, y - 5), fill=GLOW)
    ld.ellipse(ell(CRATER_DEPTH, 0.86), fill=LAVA_DEEP)          # the lava lake at the bottom
    ld.ellipse(ell(CRATER_DEPTH + 2, 0.7), fill=LAVA)
    ld.ellipse(ell(CRATER_DEPTH + 4, 0.48), fill=LAVA_HOT)
    ld.ellipse(ell(CRATER_DEPTH + 5, 0.24), fill=GLOW)
    clip = Image.new("L", (w, h), 0)
    ImageDraw.Draw(clip).ellipse(ell(0), fill=255)
    img.paste(layer, (0, 0), Image.composite(layer.getchannel("A"), Image.new("L", (w, h), 0), clip))
    d = ImageDraw.Draw(img)
    # The rim: a band of worn stone on the near side shows the gallery floor's thickness.
    d.ellipse(ell(0), outline=INK)
    d.arc(ell(1), 0, 180, fill=ASH_LIGHT, width=3)
    d.arc(ell(4), 10, 170, fill=shade(ASH, -26), width=2)
    d.arc(ell(-1), 180, 360, fill=ASH_LIGHT)
    # The bridge at the rim's level, straight across, with its side showing on the near edge.
    x0, x1 = cx - rx - 8, cx + rx + 8
    y0, y1 = cy - BRIDGE_H // 2, cy + BRIDGE_H // 2
    d.rectangle((x0, y1, x1, y1 + 5), fill=WOOD_DARK, outline=INK)      # the side of the deck
    d.rectangle((x0, y0, x1, y1), fill=WOOD, outline=INK)
    for x in range(x0 + 3, x1, 5):
        d.line((x, y0 + 1, x, y1 - 1), fill=WOOD_DARK)
    for y in (y0, y1):                                           # rope rails on posts, a gap in the middle
        for x in range(x0 + 2, x1, 12):
            if abs(x - cx) > 10:
                d.rectangle((x, y - 5, x + 1, y), fill=WOOD_DARK)
        d.line((x0, y - 4, cx - 10, y - 4), fill=(170, 150, 110))
        d.line((cx + 10, y - 4, x1, y - 4), fill=(170, 150, 110))


def hall():
    """The teachers' hall: its picture, walk mask and points (the doors to the rooms, "kclh_<room>")."""
    img = Image.new("RGBA", (HALL_W, HALL_H))
    d = ImageDraw.Draw(img)
    mask = Image.new("L", img.size, 0)
    m = ImageDraw.Draw(mask)
    cx, cy = CENTRE
    rx, ry = HALL_R
    wall = shade(BASALT_DARK, 6)
    d.ellipse((cx - rx - 3, cy - ry - FACE - 3, cx + rx + 3, cy + ry + 3), fill=INK)
    d.ellipse((cx - rx, cy - ry - FACE, cx + rx, cy + ry), fill=wall)            # the back wall's face
    for am in range(-176, 0, 8):                                                 # its joints
        p = rim(am)
        d.line((p[0], p[1] - FACE + 3, p[0], p[1] - 2), fill=shade(wall, -14))
    stone = kf.texture("stone", 61).crop((0, 0, HALL_W, HALL_H))
    cut = Image.new("L", img.size, 0)
    ImageDraw.Draw(cut).ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=255)
    img.paste(stone, (0, 0), cut)
    carpet = kf.texture("carpet", 62).crop((0, 0, HALL_W, HALL_H))
    cut = Image.new("L", img.size, 0)
    cd = ImageDraw.Draw(cut)
    cd.ellipse((cx - rx * 0.86, cy - ry * 0.86, cx + rx * 0.86, cy + ry * 0.86), fill=255)
    cd.ellipse((cx - rx * 0.75, cy - ry * 0.75, cx + rx * 0.75, cy + ry * 0.75), fill=0)
    img.paste(carpet, (0, 0), cut)
    d.arc((cx - rx, cy - ry, cx + rx, cy + ry), 180, 360, fill=shade(wall, -30))
    crater(img, CENTRE)
    # The floor you can walk on: the ellipse less a strip along its edge, less the crater, plus the bridge.
    m.ellipse((cx - rx + 4, cy - ry + 4, cx + rx - 4, cy + ry - 4), fill=255)
    crx, cry = CRATER_R
    m.ellipse((cx - crx - 2, cy - cry - 2, cx + crx + 2, cy + cry + 2), fill=0)
    m.rectangle(BRIDGE, fill=255)
    points = {}
    # The doors and torches go on a layer clipped to the wall's outline, so a door
    # frame where the wall turns to the side cannot stick out above it.
    under = img.copy()
    d = ImageDraw.Draw(img)
    for short, _title, _kind, _floor, am in ROOMS:
        side = side_of(am)
        x, y = rim(am)
        name = f"kclh_{short}"
        if side == "north":
            d.rectangle((x - 11, y - 22, x + 11, y), fill=shade(wall, 16), outline=INK)   # the frame
            d.rectangle((x - 8, y - 19, x + 8, y), fill=DOOR, outline=INK)
            d.line((x, y - 18, x, y - 1), fill=shade(DOOR, -20))
            d.rectangle((x + 4, y - 10, x + 5, y - 9), fill=GLOW)
            points[name], points[name + "_at"] = (x, y + 2), (x, y + 12)
        elif side == "south":
            d.rectangle((x - 9, y - 4, x + 9, y + 2), fill=INK)                  # a doorway in the near wall
            d.rectangle((x - 9, y - 5, x - 7, y + 2), fill=WOOD_DARK)
            d.rectangle((x + 7, y - 5, x + 9, y + 2), fill=WOOD_DARK)
            points[name], points[name + "_at"] = (x, y - 3), (x, y - 12)
        else:
            sx = 1 if side == "east" else -1
            d.rectangle((x - 3, y - 9, x + 3, y + 9), fill=INK)
            d.rectangle((x - 3, y - 11, x + 3, y - 9), fill=WOOD_DARK)
            d.rectangle((x - 3, y + 9, x + 3, y + 11), fill=WOOD_DARK)
            points[name], points[name + "_at"] = (x - sx * 4, y), (x - sx * 14, y)
    for am in (-172, -114, -66, -36):                                            # torches between the doors
        x, y = rim(am)
        kw.torch(d, int(x), int(y) - 14)
    outline = Image.new("L", img.size, 0)
    ImageDraw.Draw(outline).ellipse((cx - rx - 3, cy - ry - FACE - 3, cx + rx + 3, cy + ry + 3), fill=255)
    img = Image.composite(img, under, outline)
    d = ImageDraw.Draw(img)
    for am in (-98, -82):
        x, y = rim(am)
        d.rectangle((x - 3, y - 22, x + 3, y - 4), fill=FLAG, outline=INK)
        d.ellipse((x - 2, y - 16, x + 2, y - 11), fill=GLOW)
    kw.portrait(d, cx, cy - ry - FACE + 3, big=True)
    for am in (-172, -8, 20, 55, 125, 160):                                      # pillars, clear of the doors
        x, y = rim(am, 0.92)
        d.rectangle((x - 4, y - 7, x + 4, y + 6), fill=BASALT, outline=INK)
        d.rectangle((x - 4, y - 7, x + 4, y - 5), fill=BASALT_LIGHT)
        m.rectangle((x - 5, y - 4, x + 5, y + 6), fill=0)
    for x, y in VENTS:                                                           # the vents (PhoenixCrater draws their glow)
        d.ellipse((x - 4, y - 3, x + 4, y + 3), fill=LAVA_DEEP, outline=INK)
        d.line((x - 3, y, x + 3, y), fill=INK)
    # The first point is where the build's flood starts: the door to the near stairs.
    first = "kclh_near_stairs_at"
    points = {first: points.pop(first), **{k: (round(x), round(y)) for k, (x, y) in points.items()}}
    points["kcl_wait_at"] = (CENTRE[0] - HALL_R[0] + 40, CENTRE[1] + 30)
    return Place("ky_classes", "THE TEACHERS' HALL", img, mask, points)


def desks(a):
    """Rows of pale desks with a stool each, an aisle up the middle, and the teacher's desk under the board."""
    d = a.d
    for y in range(BAND + 26, a.h - 16, 15):
        for x in range(14, a.w - 22, 20):
            if abs(x + 6 - a.w // 2) < 12:
                continue
            d.rectangle((x, y, x + 12, y + 5), fill=(214, 178, 124), outline=INK)
            d.rectangle((x + 4, y + 8, x + 8, y + 10), fill=WOOD_DARK)
            a.blocked.append((x, y, x + 12, y + 5))
    cx = a.w // 2
    d.rectangle((cx + 26, BAND + 6, cx + 50, BAND + 14), fill=(170, 120, 76), outline=INK)
    d.rectangle((cx + 30, BAND + 8, cx + 36, BAND + 12), fill=(240, 232, 214))
    a.blocked.append((cx + 26, BAND + 6, cx + 50, BAND + 14))


def door_wall(am):
    """The wall of a room its door is in: north rooms have the hall below them, south rooms above, side rooms beside."""
    return {"north": "front", "south": "back", "east": "left", "west": "right"}[side_of(am)]


def room(short, title, kind, floor, am):
    """One room as its own place: back wall on top, a plain rectangle, its door "kclr_<short>"."""
    w, h = SIZES[kind]
    a = kw.Area(f"ky_cl_{short}", title, w, h)
    kw.floor_fill(a, kw.FLOORS.get(floor, "plain"), (0, 0, w, h))
    kw.band(a, kw.WALLS.get(kind, BASALT_DARK))
    wall = door_wall(am)
    if wall in ("left", "right"):
        along = (h + BAND) // 2
    elif wall == "back" and kind == "class":
        along = 36                        # off the middle, so the board stays on the wall
    else:
        along = w // 2
    bare = a.img.copy()                   # the floor and the wall before the furniture
    stand = kw.draw_door(a, wall, along, "open")
    spot = {"front": (along, h - 4), "back": (along, BAND + 2), "left": (3, along), "right": (w - 4, along)}[wall]
    flights = {}
    if kind == "stairs":
        flights = kw.stairs_flights(a, STAIRS[short])
    elif kind == "class":
        desks(a)
    else:
        kf.FURNISH[kind](a, kw.Shim((0, BAND, w, h), (8, BAND + 6, w - 9, h - 9)))
    if wall == "back":
        # The shelves or the map along the back wall leave a gap in front of the door.
        gap = (along - kw.DOOR_W // 2 - 4, BAND + 1, along + kw.DOOR_W // 2 + 4, BAND + 16)
        a.img.paste(bare.crop(gap), gap[:2])
        kept = []
        for b in a.blocked:
            if b[1] <= gap[3] and b[3] >= gap[1] and b[0] <= gap[2] and b[2] >= gap[0]:
                kept += [p for p in ((b[0], b[1], gap[0] - 1, b[3]), (gap[2] + 1, b[1], b[2], b[3])) if p[2] > p[0]]
            else:
                kept.append(b)
        a.blocked = kept
    kw.wall_decor(a, "" if kind == "store" else kind, [along] if wall == "back" else [])
    if wall == "back":
        kw.draw_door(a, wall, along, "open")
    side_points = {}
    for pair in SIDE_DOORS:
        for (here, side, share), (there, _s, _f) in (pair, pair[::-1]):
            if here != short:
                continue
            at = int(w * share) if side == "front" else int(BAND + (h - BAND) * share)
            name = f"kcld_{here}_{there}"
            side_points[name + "_at"] = kw.draw_door(a, side, at, "locked")
            side_points[name] = {"left": (3, at), "right": (w - 4, at), "front": (at, h - 4)}[side]
    ImageDraw.Draw(a.img).rectangle((0, 0, w - 1, h - 1), outline=INK, width=2)
    a.m.rectangle((4, BAND + 2, w - 5, h - 5), fill=255)
    for b in a.blocked:
        a.m.rectangle(b, fill=0)
    points = {f"kclr_{short}_at": stand, f"kclr_{short}": spot, **side_points}
    for name, (fspot, fstand) in flights.items():
        points[name] = fspot
        points[name + "_at"] = fstand
    for name, (where, fx, fy) in LOOKS.items():
        if where == short:
            points[name] = (round(8 + (w - 17) * fx), round(BAND + 4 + (h - BAND - 13) * fy))
    return Place(a.key, title, a.img, a.mask, points)


def places():
    """{area: Place}: the hall and the ten rooms."""
    out = {"ky_classes": hall()}
    for short, title, kind, floor, am in ROOMS:
        out[f"ky_cl_{short}"] = room(short, title, kind, floor, am)
    return out


def main():
    """The concept sheet: the hall in the middle, the rooms round it, a dotted line from door to door."""
    W, H = 1180, 880
    sheet = Image.new("RGBA", (W, H), (22, 18, 24, 255))
    every = places()
    hall_place = every["ky_classes"]
    hall_img = hall_place.img
    hx, hy = (W - hall_img.width) // 2, (H - hall_img.height) // 2 + 10
    sheet.paste(hall_img, (hx, hy), hall_img)
    labels = [("THE TEACHERS' HALL", hx + hall_img.width // 2, hy + hall_img.height + 8)]
    lines = []
    for short, title, _kind, _floor, am in ROOMS:
        place = every[f"ky_cl_{short}"]
        img = place.img
        a = math.radians(am)
        x = int(W / 2 + 480 * math.cos(a) - img.width / 2)
        y = int(H / 2 + 10 + 345 * math.sin(a) - img.height / 2)
        sheet.paste(img, (x, y), img)
        labels.append((title.title(), x + img.width // 2, y - 9))
        hd = hall_place.points[f"kclh_{short}"]
        rd = place.points[f"kclr_{short}"]
        lines.append(((hx + hd[0], hy + hd[1]), (x + rd[0], y + rd[1])))
    d = ImageDraw.Draw(sheet)
    for p, q in lines:
        n = int(math.dist(p, q) // 8)
        for i in range(n):                                                      # a dotted line: door to door
            t = (i + 0.5) / n
            px, py = p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t
            d.rectangle((px - 1, py - 1, px, py), fill=(120, 220, 120))
    k = 2
    big = sheet.convert("RGB").resize((W * k, H * k), Image.NEAREST)
    bd = ImageDraw.Draw(big)
    for text, x, y in labels:
        tw = bd.textlength(text)
        bd.rectangle((x * k - tw / 2 - 3, y * k - 8, x * k + tw / 2 + 3, y * k + 6), fill=(22, 18, 24))
        bd.text((x * k - tw / 2, y * k - 7), text, fill=(255, 240, 210))
    bd.text((20, 10), "THE TEACHERS' FLOOR: one big elliptical hall; every room is its own place, entered through its door (dotted lines: which door leads where)", fill=(255, 240, 210))
    bd.text((20, 28), "Each room shows its back wall from the front. Rooms north of the hall are entered at their bottom edge, rooms south of it through their back wall, the stairs from the side.", fill=(200, 190, 175))
    out = pathlib.Path(__file__).resolve().parent.parent / "art" / "concepts" / "ky_teachers_rooms_concept.png"
    big.save(out)
    print(out)


if __name__ == "__main__":
    main()
