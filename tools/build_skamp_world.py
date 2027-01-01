#!/usr/bin/python3
"""Build Skamp, the independent fishing village, from the approved concept
(create_skamp_concept.py and its two sheets).

The outside is the concept at 1x, the size the people are drawn at: the meadow where
the Lasta lands in the west, the square with the market in the middle, Opto's house at
the top of its stair lane, the chapel, the tavern on the shore, the harbour with the net
loft and the fish market, and the headland with the Kiwis' ship in the east. The ground
(grass, streets, the square, the quay, the piers, the sea, the fallen leaves) is one
backdrop image. Every house, special building, tree and prop is a separate
"skamp_scenery" sprite, sorted by its bottom edge like the actors, with its footprint
cut out of the walk grid. Leaves that fall on a roof are drawn on that house's sprite.

The separate areas of the levels sheet lie below the outside, each drawn at 1x and shown
at 2x, each in the middle of its own 640 x 400 slot so that the camera, which shows a
whole 640 x 360 screen round a small room, sees nothing of the next one:
- Opto's house: the cellar, the kitchen, the bedrooms and the roof terrace;
- the tavern room and the upper room with the balcony;
- the net loft's boat store and upper loft;
- the rooftop route, the roofs of the row on the upper street.
The connections 1-10 of the levels sheet are pairs of markers: walking up to one end and
using it puts the party at the other end's "<name>_at" marker (SkampWorld.LINKS). There
is no bridge to Opto's terrace and no stairs inside from the cellar; the tavern's upper
room is reached by its outside stairs from the shore street.

Changes from the concept for play:
- the people, the Lasta, the labels, the numbered circles, the red route line and the
  Kiwis' arrow are left out; the world script (scripts/world/skamp_world.gd) places the
  Lasta and the people; the people sweeping leaves are gone, their leaf piles stay;
- the warm light from the west is a CanvasModulate in the world script instead of a
  gradient over the picture, so the rooms get the same light as the outside;
- streets are open at least STREET_OPEN px wide, so that every street, stair lane and
  8 px alley between the blocks is at least two cells of the walk grid across (the
  player's feet are 8 px wide and stick in a one-cell gap); their edges overlap the
  house walls by a few pixels.

Walking is an 8-pixel grid in the "Walls" tile layer (1 = blocked): the alleys and
stair lanes are only 8 to 20 px wide. Points the world script needs are in the
"Markers" layer, each moved to the nearest open cell of its own area; the build fails if
a point is more than 40 px from open ground, if a spot cannot be reached from where the
player stands in that area, or if an area is not one walkable piece. Cells round each
area that nobody can reach are closed; the empty space between the slots stays open
but cannot be reached from any area.

Also writes Opto's and Dalibor's sprites (assets/art/skamp/opto.png and dalibor.png) from
create_skamp_cast_concept.py: Opto A and Dalibor B, and the four Bordeu Kiwis' sprites
(assets/art/skamp/kiwi_*.png, the full 24 x 36 frame) from create_skamp_kiwis_concept.py.

The Kiwis' ship is not part of the scenery: the ship only lands once the party has
arrived (SkampWorld). It is written as assets/art/skamp/kiwi_ship.png with the markers
"kiwi_ship_top_left" and "kiwi_ship_bottom", and the ground under it is the tile layer
"Door kiwi_ship", which the world closes while the ship stands there and opens when it
is gone.

Writes assets/art/skamp/ and maps/skamp*. With --debug it also writes the walk grid
over the map to /dev/shm/skamp_walk.png and each room to /dev/shm/skamp_<area>.png.
"""
from __future__ import annotations

from collections import deque
import json
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

import create_skamp_cast_concept as cast
import create_skamp_concept as c
import create_skamp_kiwis_concept as kiwis

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets/art/skamp"
MAPS = ROOT / "maps"
CELL = 8
SCALE = 2
OUT_W, OUT_H = c.W, c.H
SLOT_W, SLOT_H = 640, 400
MAP_W = OUT_W
MAP_H = OUT_H + 5 * SLOT_H
W, H = MAP_W // CELL, MAP_H // CELL
# Cells round an area that are always closed, so nobody standing in it is ever
# moved out into the empty space round it (TravelParty.move_all looks 30 px out).
RING = 6

ROUTE = c.route_houses()
FIRST, LAST = ROUTE[0], ROUTE[-1]
OX, OB, OW = c.OPTO_HOUSE["x"], c.OPTO_HOUSE["bottom"], c.OPTO_HOUSE["w"]

# Points outside, in map pixels. Each connection has the place you use ("x") and the
# place you arrive at from the other end ("x_at").
OUTSIDE_POINTS = {
    "arrival": (204, 318),  # first, so the outside's flood starts here
    "respawn": (204, 318),
    "veki_post": (150, 314),
    "lasta_door": (124, 306),
    "opto_door": (OX + 8, OB + 8), "opto_door_at": (OX + 8, OB + 14),
    "opto_stairs": (OX + OW + 14, OB + 6), "opto_stairs_at": (OX + OW + 16, OB + 14),
    "tavern_door": (206, 700), "tavern_door_at": (206, 700),
    "tavern_stairs": (268, 694), "tavern_stairs_at": (276, 698),
    "loft_door": (650, 652), "loft_door_at": (650, 660),
    "roof_ladder": (LAST["x"] + LAST["w"] + 5, LAST["bottom"] + 6), "roof_ladder_at": (LAST["x"] + LAST["w"] + 6, LAST["bottom"] + 12),
    "roof_stairs": (FIRST["x"] - 8, FIRST["bottom"] + 6), "roof_stairs_at": (FIRST["x"] - 14, FIRST["bottom"] + 12),
    # places to look at, and the well on the square
    "well": (564, 452), "nettle_tree": (500, 476), "chapel": (518, 214), "lighthouse": (900, 830),
    "kiwi_ship": (1160, 394), "fish_market": (902, 652), "breakwater": (960, 780),
    "fishing_boat": (740, 744),  # on the west pier, beside the boat with the sail
    # the placeholder figures: at Opto's stall on the square, and in Dalibor's yard
    "opto_stall": (448, 446), "dalibor_yard": (700, 244),
    # where the villagers walk (SkampWorld.VILLAGERS)
    "walk_square_w": (470, 440), "walk_square_e": (566, 470), "walk_square_s": (520, 500),
    "walk_upper_w": (560, 334), "walk_upper_e": (960, 330), "walk_upper_m": (760, 320),
    "walk_middle_w": (640, 470), "walk_middle_e": (930, 492),
    "walk_quay_w": (620, 660), "walk_quay_e": (980, 660), "walk_quay_m": (800, 664),
    "walk_shore_w": (190, 698), "walk_shore_e": (440, 692),
    "walk_chapel": (520, 230), "walk_west_lane": (400, 392), "walk_headland": (1110, 368),
    "walk_tavern_lane": (330, 590), "walk_harbour_stairs": (712, 560),
    # the Kiwis' raid (SkampWorld): where the Kiwis go up into their ship, where the party
    # stands and the Kiwis come at it on the upper street (part a), Burrow and Opto on the
    # square (part b), and Dalibor by the Lasta at the goodbye
    "kiwi_ramp": (1120, 364),
    "raid_a_party": (840, 344),
    "raid_b_party": (500, 446), "raid_b_burrow": (560, 476), "raid_b_opto": (556, 404),
    "dalibor_lasta": (182, 330),
}
# Points that are places to stand, and so are moved to the nearest open cell.
STAND_PREFIXES = ("walk_", "arrival", "respawn", "veki_post", "opto_stall", "dalibor_yard", "kiwi_ramp", "raid_", "dalibor_lasta", "seat_")

# The separate areas: what draws each (at 1x), its slot (column, row) below the outside,
# the open floor (x0, y0, x1, y1), the furniture and walls that block it, and its points,
# all at 1x from the area's top left. The first point is where the area's flood starts.


def tbl_boxes(x, y, w=12, h=8, sides=True):
    """A table and its four chairs, as create_skamp_concept.tbl draws them. Without
    `sides` the chairs at its ends are walked past, as they stand in the only ways between
    the tables of the tavern's upper room."""
    chairs = ((x - 4, y + 2), (x + w + 1, y + 2)) if sides else ()
    return [(x, y, x + w, y + h)] + [(cx, cy, cx + 3, cy + 3) for cx, cy in
                                     chairs + ((x + w // 2 - 1, y - 4), (x + w // 2 - 1, y + h + 1))]


def roof_area():
    """The rooftop route's floor: the flat terraces, the planks along the tiled ridges and
    the plank bridges and joins between the roofs (create_skamp_concept.roof_level)."""
    x_start = FIRST["x"] - 24
    top, bottom = c.ROOF_PLANKS[0] + 1, c.ROOF_PLANKS[1]
    walk, blocked = [], []
    for k, h in enumerate(ROUTE):
        x0, x1 = h["x"] - x_start, h["x"] + h["w"] - x_start - 1
        if h["roof"] == "tile":
            walk.append((x0 + 1, top, x1 - 1, bottom))
        else:
            walk.append((x0 + 2, 20, x1 - 2, 64))
            if k % 2 == 0:
                blocked.append((x1 - 14, 22, x1 - 3, 32))  # the water tank
                blocked.append((x0 + 3, 52, x0 + 8, 60))   # the pot
            else:
                blocked.append((x1 - 9, 52, x1 - 4, 60))
    for a, b in zip(ROUTE, ROUTE[1:]):
        xa, xb = a["x"] + a["w"] - x_start, b["x"] - x_start
        walk.append((xa - 4, top, xb + 4, bottom))  # a plank bridge, or where two roofs meet
    ex = LAST["x"] + LAST["w"] - x_start
    sx = FIRST["x"] - x_start
    walk.append((sx - 11, 34, sx + 3, 50))  # the top of the stairs down at the west end
    points = {"roofs_east_at": (ex - 5, 42), "roofs_east": (ex + 5, 40),
              "roofs_west": (sx - 7, 40), "roofs_west_at": (sx + 8, 42)}
    # Where Flaps waits for the party in the last part of the raid: the flat roof nearest
    # the middle of the row.
    flat = [h for h in ROUTE if h["roof"] != "tile"]
    middle = (FIRST["x"] + LAST["x"] + LAST["w"]) / 2
    h = min(flat, key=lambda h: abs(h["x"] + h["w"] / 2 - middle))
    points["raid_c_flaps"] = (h["x"] + h["w"] // 2 - x_start, 42)
    return dict(draw=lambda: c.roof_level(ROUTE, figures=False), slot=(0, 4), wide=True, walk=walk, blocked=blocked, points=points)


AREAS = {
    "cellar": dict(draw=c.opto_cellar, slot=(0, 0), walk=[(2, 9, 67, 49)],
                   blocked=[(4, 10, 44, 22), (48, 10, 66, 22), (6, 30, 32, 41), (50, 26, 64, 34)],
                   points={"cellar_door_at": (35, 42), "cellar_door": (35, 48)}),
    "kitchen": dict(draw=c.opto_kitchen, slot=(1, 0), walk=[(2, 9, 67, 49)],
                    blocked=[(4, 8, 22, 18), (26, 8, 38, 14), (40, 8, 48, 13), (54, 8, 66, 26), (2, 36, 10, 48)] + tbl_boxes(22, 28, 16, 10),
                    points={"kitchen_door_at": (59, 42), "kitchen_door": (59, 48), "kitchen_stairs": (60, 27), "kitchen_stairs_at": (58, 33),
                            # where Opto and Dalibor stand in the kitchen scenes, either side of the table
                            "seat_opto": (15, 32), "seat_dalibor": (46, 32)}),
    # The bed by the door in the middle wall blocks from 2 px in from its left edge, so
    # that the way past it to the door is two cells wide.
    "bedrooms": dict(draw=c.opto_bedrooms, slot=(0, 1), walk=[(2, 9, 67, 49)],
                     blocked=[(32, 8, 34, 31), (32, 43, 34, 50), (4, 10, 14, 26), (43, 36, 52, 48), (18, 10, 28, 16),
                              (4, 38, 12, 46), (38, 10, 52, 18), (54, 8, 66, 26), (54, 36, 64, 44)],
                     points={"bedroom_stairs_at": (58, 31), "bedroom_stairs": (60, 27), "bedroom_hatch": (59, 40), "bedroom_hatch_at": (51, 41)}),
    "terrace": dict(draw=c.opto_terrace, slot=(1, 1), walk=[(3, 9, 66, 48)],
                    blocked=[(14, 20, 30, 26), (47, 38, 64, 46), (50, 8, 64, 20), (54, 26, 64, 34)],
                    points={"terrace_hatch_at": (46, 30), "terrace_hatch": (59, 30), "terrace_pergola": (22, 30)}),
    "tavern_room": dict(draw=c.tavern_room, slot=(0, 2), walk=[(2, 9, 81, 51)],
                        blocked=[(4, 9, 24, 20), (28, 20, 56, 25), (60, 9, 81, 21)] + tbl_boxes(10, 34, sides=False) + tbl_boxes(34, 36, sides=False) + tbl_boxes(60, 34, sides=False),
                        points={"tavern_room_door_at": (52, 47), "tavern_room_door": (42, 50), "tavern_grill": (14, 24), "tavern_counter": (42, 28)}),
    "tavern_upper": dict(draw=c.tavern_upper, slot=(1, 2), walk=[(2, 9, 81, 44)],
                         blocked=tbl_boxes(10, 16, sides=False) + tbl_boxes(36, 16, sides=False) + tbl_boxes(60, 22, sides=False),
                         points={"tavern_upper_door_at": (72, 15), "tavern_upper_door": (80, 17), "tavern_balcony": (40, 41)}),
    "loft_store": dict(draw=c.loft_store, slot=(0, 3), walk=[(2, 9, 67, 49)],
                       blocked=[(12, 21, 48, 33), (12, 33, 14, 38), (38, 33, 42, 38), (50, 10, 67, 28), (57, 32, 64, 48)],
                       points={"store_door_at": (25, 44), "store_door": (25, 49), "store_ladder": (60, 40), "store_ladder_at": (52, 42), "store_boat": (28, 40)}),
    "loft_upper": dict(draw=c.loft_upper, slot=(1, 3), walk=[(2, 9, 67, 49)],
                       blocked=[(4, 14, 52, 24), (4, 28, 52, 38), (54, 36, 64, 44)],
                       points={"upper_loft_hatch_at": (50, 44), "upper_loft_hatch": (59, 40), "loft_hoist": (38, 47)}),
    "roofs": roof_area(),
}

# The kind of each sprite (create_skamp_concept.village) decides its footprint; "lasta"
# and "person" are left out of the map.
LEFT_OUT = ("lasta", "person")
# The Lasta stands on the meadow (placed by the world script, as on Bavarin: the
# Otpornik drawing at 0.75); her hull blocks this strip.
LASTA_TOP_LEFT = (70, 217)
LASTA_BLOCK = (88, 286, 218, 300)
STREET_OPEN = 22
# The walk along the breakwater starts on the quay.
BREAKWATER_PATH = [(1004, 656)] + c.BREAKWATER


def footprint(kind, x, bottom, img):
    """The ground a sprite stands on, blocked for walking: everything you can see of a
    building, the trunk of a tree, the base of a prop."""
    w, h = img.size
    top = bottom - h + 1
    if isinstance(kind, tuple):  # ("house", spec): the facade and the roof, and the stairs or ladder at the side
        s = kind[1]
        feat = s["feat"]
        left = s["x"] - (11 if "stair_left" in feat else 3 if "gallery" in feat else 0)
        right = s["x"] + s["w"] + (11 if "balatura" in feat else 8 if "ladder" in feat else 3 if "gallery" in feat else 0)
        return (left, top + 10, right, bottom)
    if kind == "special":
        return (x + 4, top + 10, x + w - 4, bottom)
    if kind == "kiwi_ship":
        return (x + 14, bottom - 68, x + w - 6, bottom - 18)
    if kind == "tree":
        return (x + w / 2 - 3, bottom - 5, x + w / 2 + 3, bottom)
    if kind in ("flat", "boat"):
        return None
    return (x + 1, bottom - min(h * 0.5, 8), x + w - 1, bottom)


def slot_origin(area):
    info = AREAS[area]
    img = info["image"]
    col, row = info["slot"]
    cx = MAP_W / 2 if info.get("wide") else SLOT_W * col + SLOT_W / 2
    cy = OUT_H + SLOT_H * row + SLOT_H / 2
    return (int(cx - img.width * SCALE / 2) // CELL * CELL, int(cy - img.height * SCALE / 2) // CELL * CELL)


def chimney_smoke(chimneys, sr):
    """The concept's smoke from a few chimneys, one picture per chimney."""
    out = []
    for cx, cy, bottom in chimneys:
        if sr.random() < .45:
            img = Image.new("RGBA", (44, bottom - cy + 40), (0, 0, 0, 0))
            d = ImageDraw.Draw(img)
            ox, oy = cx - 8, cy - 36  # the picture's top left in map pixels
            for k in range(5, -1, -1):
                rr = 3 + k
                px, py = cx + k * 5 - ox, cy + 1 - k * 5 - oy
                d.ellipse((px - rr, py - rr, px + rr, py + rr), fill=c.SMOKE + (230 - k * 30,), outline=(110, 108, 122, 200 - k * 30))
            out.append((img, ox, oy))
    return out


def outside():
    """The outside: the ground picture, the sprites as (bottom, image, x, kind) and the
    walk mask (255 = open)."""
    ground = Image.new("RGBA", (OUT_W, OUT_H), (0, 0, 0, 255))
    sprites, route, houses, leafmask = c.village(ground)
    all_specs = route + [c.OPTO_HOUSE, c.ARCH_HOUSE] + houses
    # the concept's long shadows east of each house
    sh = Image.new("RGBA", (OUT_W, OUT_H))
    sd = ImageDraw.Draw(sh)
    for hs in all_specs:
        ft = hs["bottom"] - hs["floors"] * c.FH
        sd.polygon([(hs["x"] + hs["w"], ft + 4), (hs["x"] + hs["w"] + 10, ft + 10), (hs["x"] + hs["w"] + 10, hs["bottom"] + 2),
                    (hs["x"] + hs["w"], hs["bottom"])], fill=(40, 30, 50, 46))
    ground.alpha_composite(sh)
    sprites.sort(key=lambda s: s[0])
    chimneys = []
    for bottom, sprite, x, kind in sprites:
        if sprite.width < 60 and kind not in LEFT_OUT:
            c.shadow(ground, x + 4, bottom - 3, x + sprite.width + 4, bottom + 3)
        if "chimney" in sprite.info:
            cx, cy = sprite.info["chimney"]
            chimneys.append((int(x) + cx, int(bottom - sprite.height + 1) + cy, int(bottom)))
    # Fallen leaves where the concept has them: those on a roof go on that house's sprite.
    leaves = Image.new("RGBA", (OUT_W, OUT_H), (0, 0, 0, 0))
    c.scatter_leaves(leaves, leafmask, 3200, 51)
    out = []
    ship = None
    for bottom, sprite, x, kind in sprites:
        if kind in LEFT_OUT:
            continue
        if kind == "kiwi_ship":
            ship = (sprite, x, bottom)
            continue
        if isinstance(kind, tuple):
            s = kind[1]
            ft = s["bottom"] - s["floors"] * c.FH
            rh = c.roof_height(s["roof"])
            box = (s["x"] + 2, ft - rh + 2, s["x"] + s["w"] - 1, ft)
            top = int(bottom - sprite.height + 1)
            sprite = sprite.copy()
            on_roof = leaves.crop(box)
            mask = sprite.crop((box[0] - int(x), box[1] - top, box[2] - int(x), box[3] - top)).getchannel("A")
            sprite.paste(on_roof, (box[0] - int(x), box[1] - top), Image.composite(on_roof.getchannel("A"), Image.new("L", on_roof.size, 0), mask))
            ImageDraw.Draw(leaves).rectangle((box[0], box[1], box[2] - 1, box[3] - 1), fill=(0, 0, 0, 0))
        out.append((bottom, sprite, x, kind))
    ground.alpha_composite(leaves)
    sr = random.Random(23)
    for img, ox, oy in chimney_smoke(chimneys, sr):
        out.append((oy + img.height - 1, img, ox, "flat"))
    d = ImageDraw.Draw(ground)
    # leaves floating in the harbour, and a few blowing about, as in the concept
    for _ in range(220):
        x, y = sr.randint(600, 1000), sr.randint(690, 750)
        if ground.getpixel((x, y))[2] > 120:
            d.rectangle((x, y, x + 1, y + 1), fill=sr.choice(c.AUTUMN))
    for _ in range(45):
        x, y = sr.randint(280, 1100), sr.randint(120, 660)
        d.arc((x - 8, y - 3, x, y + 3), 200, 340, fill=(236, 226, 200))
        d.rectangle((x, y, x + 1, y + 1), fill=sr.choice(c.AUTUMN))
    # the plank bridges over the alleys of the rooftop row, drawn over both roofs
    for a, b in zip(route[::-1], route[::-1][1:]):
        ay, by = c.roof_walk(a)[1], c.roof_walk(b)[1]
        gap = a["x"] - (b["x"] + b["w"])
        if gap > 2:
            xa, xb, y = b["x"] + b["w"] - 3, a["x"] + 3, (ay + by) / 2
            bottom = max(a["bottom"], b["bottom"]) + 1
            img = Image.new("RGBA", (int(xb - xa) + 2, int(bottom - (y - 7)) + 1), (0, 0, 0, 0))
            pd = ImageDraw.Draw(img)
            c.plank_bridge(pd, 0, xb - xa, 7)
            for _ in range(4):
                pd.point((3 + sr.randint(-2, gap + 2), 7 + sr.randint(-2, 2)), fill=sr.choice(c.AUTUMN))
            out.append((bottom, img, xa, "flat"))

    mask = Image.new("L", (OUT_W, OUT_H), 0)
    md = ImageDraw.Draw(mask)
    md.polygon([(x, y - 4) for x, y in c.COAST] + [(OUT_W, 0), (0, 0)], fill=255)
    md.polygon(c.QUAY, fill=255)
    for a, b in c.PIERS:
        md.rectangle((a[0], a[1], b[0], b[1]), fill=255)
    md.line(c.BREAKWATER, fill=255, width=16, joint="curve")
    md.rectangle(c.TAVERN_TERRACE, fill=255)
    md.rectangle(LASTA_BLOCK, fill=0)
    for bottom, sprite, x, kind in out:
        rect = footprint(kind, x, bottom, sprite)
        if rect:
            md.rectangle(rect, fill=0)
    # The streets stay open at least STREET_OPEN px wide, through the house walls' edges if
    # need be: a cell is open when its middle and the points 2 px round it are, so a 22 px
    # band opens cells over 18 px, two cells at any angle.
    # The breakwater too, from the quay: the rocks along it are props, but its top is a path.
    for pts, width, _ in c.STREETS + [(BREAKWATER_PATH, STREET_OPEN, "")]:
        md.line(pts, fill=255, width=max(width, STREET_OPEN), joint="curve")
        for p in pts[1:-1]:
            r = max(width, STREET_OPEN) / 2
            md.ellipse((p[0] - r, p[1] - r, p[0] + r, p[1] + r), fill=255)
    # Props that stand on a street are walked round all the same.
    # Only where the prop is drawn: a street that runs past a building's empty corner, as
    # the lane down to the tavern does past its outside stairs, stays open.
    for bottom, sprite, x, kind in out:
        if kind in ("tree", "special"):
            x0, y0, x1, y1 = (int(round(v)) for v in footprint(kind, x, bottom, sprite))
            top = int(bottom - sprite.height + 1)
            drawn = sprite.getchannel("A").point(lambda a: 255 if a > 40 else 0)
            for py in range(y0, y1 + 1):
                for px in range(x0, x1 + 1):
                    sx, sy = px - int(x), py - top
                    if 0 <= sx < sprite.width and 0 <= sy < sprite.height and drawn.getpixel((sx, sy)):
                        mask.putpixel((px, py), 0)
    return ground, out, mask, ship


def area_mask(info):
    img = info["image"]
    mask = Image.new("L", img.size, 0)
    d = ImageDraw.Draw(mask)
    for box in info["walk"]:
        d.rectangle(box, fill=255)
    for box in info["blocked"]:
        d.rectangle(box, fill=0)
    return mask


def main():
    ASSETS.mkdir(parents=True, exist_ok=True)
    for old in ASSETS.glob("sprite_*.png"):
        old.unlink()
    # Opto and Dalibor as the user chose them on the cast sheet (Opto A, the net mender;
    # Dalibor B, the smock), cut from the sheet's 24 x 36 frame to the 16 x 24 game sprite.
    for name, draw in (("opto", cast.opto_fisher), ("dalibor", cast.dalibor_smock)):
        draw().crop((4, 12, 20, 36)).save(ASSETS / f"{name}.png")
    # The Kiwis, in the poses the world uses. The coat, the hat and Burrow's club reach
    # past the 16 px body, so each keeps the concept's whole 24 x 36 frame.
    for name, img in (("flaps", kiwis.flaps()), ("flaps_glide", kiwis.flaps("wings")), ("flaps_point", kiwis.flaps("point")),
                      ("snoot", kiwis.snoot()), ("snoot_sing", kiwis.snoot("sing")), ("burrow", kiwis.burrow()),
                      ("scoot", kiwis.scoot()), ("scoot_bare", kiwis.scoot(shades=False)), ("scoot_whistle", kiwis.scoot("whistle"))):
        img.save(ASSETS / f"kiwi_{name}.png")
    ground, sprites, walk_out, ship = outside()
    ship_img, ship_x, ship_bottom = ship
    ship_img.save(ASSETS / "kiwi_ship.png")
    ship_rect = footprint("kiwi_ship", ship_x, ship_bottom, ship_img)
    for name, info in AREAS.items():
        drawn = info["draw"]()
        info["image"] = drawn[0]
        info["mask"] = area_mask(info)
        info["origin"] = slot_origin(name)
        x, y = info["origin"]
        info["rect"] = (x, y, x + info["image"].width * SCALE, y + info["image"].height * SCALE)

    def open_out(px, py):
        return all(0 <= px + dx < OUT_W and 0 <= py + dy < OUT_H and walk_out.getpixel((px + dx, py + dy))
                   for dx, dy in ((0, 0), (-2, 0), (2, 0), (0, -2), (0, 2)))

    walk = [[False] * W for _ in range(H)]
    owner = {}  # cell -> area name, for every cell that belongs to an area or its ring
    for row in range(H):
        for col in range(W):
            x, y = col * CELL + CELL // 2, row * CELL + CELL // 2
            if y < OUT_H:
                owner[(col, row)] = "outside"
                walk[row][col] = 0 < col < W - 1 and 0 < row < OUT_H // CELL - 1 and open_out(x, y)
                continue
            walk[row][col] = True  # the empty space between the slots
            for name, info in AREAS.items():
                x0, y0, x1, y1 = info["rect"]
                if x0 - RING * CELL <= x < x1 + RING * CELL and y0 - RING * CELL <= y < y1 + RING * CELL:
                    owner[(col, row)] = name
                    sx, sy = (x - x0) // SCALE, (y - y0) // SCALE
                    m = info["mask"]
                    walk[row][col] = x0 <= x < x1 and y0 <= y < y1 and all(
                        0 <= sx + dx < m.width and 0 <= sy + dy < m.height and m.getpixel((sx + dx, sy + dy))
                        for dx, dy in ((0, 0), (-1, 0), (1, 0), (0, -1), (0, 1)))

    # Gaps one cell wide outside, between two houses or between a house and a prop, look
    # like a way through but the player's 8 px feet stick in them: they are closed, and so
    # are notches open on one side only, until none is left. Those on a street or the
    # breakwater are listed, as a prop on the street leaves too little room past it.
    street_band = Image.new("L", (OUT_W, OUT_H), 0)
    sd = ImageDraw.Draw(street_band)
    for pts, width, _ in c.STREETS + [(BREAKWATER_PATH, STREET_OPEN, "")]:
        sd.line(pts, fill=255, width=max(width, STREET_OPEN), joint="curve")
    narrow = []
    changed = True
    while changed:
        changed = False
        for row in range(1, OUT_H // CELL - 1):
            for col in range(1, W - 1):
                if not walk[row][col]:
                    continue
                left, right, up, down = walk[row][col - 1], walk[row][col + 1], walk[row - 1][col], walk[row + 1][col]
                # (A way one cell high is kept: the feet are only 6 px high.)
                if (not left and not right) or left + right + up + down <= 1:
                    if street_band.getpixel((col * CELL + 4, row * CELL + 4)):
                        narrow.append((col * CELL + 4, row * CELL + 4))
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

    def marker(name, x, y):
        markers.append(dict(id=0, name=name, type="marker", point=True, x=x, y=y, width=0, height=0, visible=True))

    def region(name, points, origin, scale):
        """Floods the area from its first point, closes the cells of the area nobody can
        reach and places its points. Returns the reached cells."""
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
            near = lambda q: (q[0] * CELL + 4 - x) ** 2 + (q[1] * CELL + 4 - y) ** 2
            best = min(reached, key=near)
            # A place to stand or arrive at has room round it: the player's feet (8 x 6,
            # their bottom at the middle of the cell) reach into the cells either side and
            # above, so those are open too, and nobody arrives stuck between two walls.
            roomy = [q for q in reached if all((q[0] + dx, q[1] + dy) in reached for dx in (-1, 0, 1) for dy in (-1, 0))]
            if (pname.endswith("_at") or pname.startswith(STAND_PREFIXES)) and roomy:
                best = min(roomy, key=near)
            bx, by = best[0] * CELL + 4, best[1] * CELL + 4
            distance = math.hypot(bx - x, by - y)
            # A spot can stand on furniture (the stairs, a hatch): it only has to be in reach.
            if pname.endswith("_at") or pname.startswith(STAND_PREFIXES):
                if distance > 40:
                    problems.append(f"{pname} is {distance:.0f}px from open ground")
                marker(pname, bx, by)
            else:
                if distance > 26:
                    problems.append(f"{pname} is {distance:.0f}px from the nearest place to stand (the reach is 31)")
                marker(pname, round(x), round(y))
        return reached

    counts = {"outside": len(region("outside", OUTSIDE_POINTS, (0, 0), 1))}
    for name, info in AREAS.items():
        counts[name] = len(region(name, info["points"], info["origin"], SCALE))
        marker(f"{name}_rect_origin", *info["origin"])
        marker(f"{name}_rect_end", *info["rect"][2:])
    marker("lasta_at", *LASTA_TOP_LEFT)
    marker("kiwi_ship_top_left", round(ship_x), round(ship_bottom - ship_img.height + 1))
    marker("kiwi_ship_bottom", round(ship_x + ship_img.width / 2), round(ship_bottom))
    # Each pair's two "_at" points are in different areas and both can be reached.
    for m in markers:
        if m["name"].endswith("_at") and not walk[int(m["y"]) // CELL][int(m["x"]) // CELL]:
            problems.append(f"{m['name']} is on a blocked cell")
    for p in sorted(set(narrow)):
        print(f"closed a one-cell gap or notch on a street at {p}")
    if problems and not debug:
        raise AssertionError("\n".join(problems))
    for p in problems:
        print("WARNING", p)

    # The objects: the outside's ground, each area's floor (shown at 2x), and the sprites.
    objects, tiles, images = [], [], {}

    def gid(name, img):
        if name not in images:
            images[name] = len(images) + 100
            img.save(ASSETS / name)
            tiles.append(dict(id=len(images) - 1, image=f"../assets/art/skamp/{name}", imagewidth=img.width, imageheight=img.height))
        return images[name]

    def obj(name, image_name, img, x, bottom, scale=1):
        objects.append(dict(id=0, name=name, gid=gid(image_name, img), x=x, y=bottom, width=img.width * scale,
                            height=img.height * scale, rotation=0, visible=True))

    obj("ground_backdrop", "ground.png", ground, 0, OUT_H)
    for name, info in AREAS.items():
        obj("ground_backdrop", f"area_{name}.png", info["image"], info["origin"][0], info["rect"][3], SCALE)
    sprites.sort(key=lambda s: s[0])
    for index, (bottom, sprite, x, _kind) in enumerate(sprites):
        obj("skamp_scenery", f"sprite_{index:03d}.png", sprite, round(x), round(bottom))

    blockers = [0 if walk[y][x] else 1 for y in range(H) for x in range(W)]
    # The ground under the ship: open cells only, so opening the door never opens a wall.
    ship_cells = [1 if walk[y][x] and ship_rect[0] <= x * CELL + 4 <= ship_rect[2] and ship_rect[1] <= y * CELL + 4 <= ship_rect[3] else 0
                  for y in range(H) for x in range(W)]
    Image.new("RGBA", (CELL, CELL)).save(ASSETS / "collision.png")
    layers = [dict(id=1, name="Background", type="objectgroup", objects=[o for o in objects if o["name"] == "ground_backdrop"], visible=True, opacity=1),
              dict(id=2, name="Walls", type="tilelayer", width=W, height=H, x=0, y=0, opacity=1, visible=True, data=blockers),
              dict(id=3, name="Village", type="objectgroup", objects=[o for o in objects if o["name"] != "ground_backdrop"], visible=True, opacity=1, draworder="topdown"),
              dict(id=4, name="Markers", type="objectgroup", objects=markers, visible=True, opacity=1),
              dict(id=5, name="Door kiwi_ship", type="tilelayer", width=W, height=H, x=0, y=0, opacity=1, visible=True, data=ship_cells)]
    everything = [o for layer in layers if layer["type"] == "objectgroup" for o in layer["objects"]]
    for i, item in enumerate(everything, 1):
        item["id"] = i
    terrain = dict(type="tileset", version="1.10", name="skamp_terrain", tilewidth=CELL, tileheight=CELL, tilecount=1, columns=1,
                   image="../assets/art/skamp/collision.png", imagewidth=CELL, imageheight=CELL, margin=0, spacing=0)
    objectset = dict(type="tileset", version="1.10", name="skamp_objects", tilewidth=MAP_W, tileheight=MAP_H,
                     tilecount=len(tiles), columns=0, tiles=tiles)
    world = dict(type="map", version="1.10", tiledversion="1.11.0", orientation="orthogonal", renderorder="right-down",
                 infinite=False, width=W, height=H, tilewidth=CELL, tileheight=CELL, nextlayerid=6, nextobjectid=len(everything) + 1,
                 layers=layers, tilesets=[dict(firstgid=1, source="skamp_terrain.tsj"), dict(firstgid=100, source="skamp_objects.tsj")])
    for name, data in (("skamp.tmj", world), ("skamp_terrain.tsj", terrain), ("skamp_objects.tsj", objectset)):
        (MAPS / name).write_text(json.dumps(data, indent=2) + "\n")
    print(f"Skamp: {W}x{H} tiles of {CELL} px, {len(objects)} objects, {sum(blockers)} blocked cells, {sum(ship_cells)} under the ship, {len(markers)} markers")
    print("  " + ", ".join(f"{k} {v}" for k, v in counts.items()) + " open cells")
    for name, info in AREAS.items():
        print(f"  {name}: {info['rect']}")

    if debug:
        view = Image.new("RGBA", (MAP_W, MAP_H), (0, 0, 0, 255))
        view.alpha_composite(ground)
        for name, info in AREAS.items():
            big = info["image"].resize((info["image"].width * SCALE, info["image"].height * SCALE), Image.NEAREST)
            view.alpha_composite(big, info["origin"])
        for bottom, sprite, x, _k in sprites:
            view.alpha_composite(sprite, (int(x), int(bottom - sprite.height + 1)))
        layer = Image.new("RGBA", view.size, (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        for row in range(H):
            for col in range(W):
                if not walk[row][col] and (col, row) in owner:
                    ld.rectangle((col * CELL, row * CELL, col * CELL + CELL - 1, row * CELL + CELL - 1), fill=(255, 0, 0, 120))
        for m in markers:
            ld.ellipse((m["x"] - 2, m["y"] - 2, m["x"] + 2, m["y"] + 2), fill=(0, 255, 0, 255))
            ld.text((m["x"] + 3, m["y"] - 4), m["name"], fill=(255, 255, 255, 255))
        view.alpha_composite(layer)
        view.convert("RGB").crop((0, 0, OUT_W, OUT_H)).save("/dev/shm/skamp_walk.png")
        for name, info in AREAS.items():
            x0, y0, x1, y1 = info["rect"]
            part = view.crop((x0 - 16, y0 - 16, x1 + 16, y1 + 16)).convert("RGB")
            part.resize((part.width * 3, part.height * 3), Image.NEAREST).save(f"/dev/shm/skamp_{name}.png")


if __name__ == "__main__":
    main()
