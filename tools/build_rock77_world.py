#!/usr/bin/python3
"""Build Rock 77, the small bare rock where Gregorio meets the Sokoli, from the approved
concept (create_rock77_concept.py and its two sheets).

The outside is the concept at 1x, the size the people are drawn at: the Sokoli ship's pad in
the west, the Lasta's pad in the south-west, the Breecian ship's pad in the north-east, the
meeting ground in the middle, the raised watch ledge in the south-east with its steps on the
west side, the mining trench from the meeting ground back to the Sokoli pad, the abandoned
outpost in the north, the beacon in the east and the old mine scrap in the south. The ground
(the rock, the craters, the paths, the pads, the meeting ground, the ledge and the trench) is
one backdrop image, with the crystals' glow and the shadows drawn into it. Every prop is a
separate "rock77_scenery" sprite, sorted by its bottom edge like the actors, with its
footprint cut out of the walk grid. The outpost is cut into its buildings (the dish, the
airlock hut, the mess dome, the container and the lean-to) so people at its door are drawn
in front of the hut and behind the dome.

The separate areas of the levels sheet lie below the outside, each drawn at 1x and shown at
2x, in the middle of its own 320 x 224 slot: the three ship holds and the four rooms of the
outpost. The connections are pairs of markers: using one end puts the party at the other
end's "<name>_at" marker (Rock77World.LINKS):
 1 lasta_ramp / lasta_hold_ramp, 2 sokoli_ramp / sokoli_hold_ramp,
 3 breecia_ramp / breecia_hold_ramp, 5 outpost_door / airlock_outer,
 6 airlock_inner / mess_west, 7 mess_east / container_door, 8 mess_hatch / cold_hatch.
Connections 4 (the ledge steps) and 9 (the trench ramp) are walked on the outside map.

Changes from the concept for play:
- the people, the labels, the numbered circles and the route lines are left out; the world
  script (scripts/world/rock77_world.gd) places the people at markers written here from the
  concept's own positions (characters() in the concept);
- the Sokoli ship is not on the map: the world script places it from sokoli_ship.png at the
  "sokoli_ship_at" marker, since it takes off after the standoff; its footprint is blocked here;
- the Republic ship is not on the map either: it lands during the meeting and leaves after it,
  so the world script draws it (assets/art/smokva/kizaru_ship_side.png) with its bottom-left
  corner at "republic_ship_at", on open ground south of the meeting ground by the mine scrap,
  as the standoff sheet (create_rock77_republic_concept.py) has it;
- the fallen solar panel is drawn into the ground, since it lies flat.

Walking is an 8-pixel grid in the "Walls" tile layer (1 = blocked). The build fails if a
point is more than 40 px from open ground, if a place to use is out of reach of where the
player stands, if an important place cannot be reached by a way at least 16 px wide, or if
the ledge or the trench can be entered anywhere but by the steps and the trench's two ends
(unless --debug is given).

Also writes the people's sprites to assets/art/rock77/: Gregorio, Malko, Stipki, Olgra and
Bojko in their armour (the whole 24 x 36 frame), and the Sokoli ship.

Writes assets/art/rock77/ and maps/rock77*. With --debug it also writes the walk grid over
the map to /dev/shm/rock77_walk.png and each room to /dev/shm/rock77_<area>.png.
"""
from __future__ import annotations

from collections import deque
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

import create_breecia_admins_concept as admins
import create_rock77_concept as c
from create_bavarin_concept import lasta
from create_phoenix_concept import warship

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets/art/rock77"
MAPS = ROOT / "maps"
CELL = 8
SCALE = 2
OUT_W, OUT_H = c.W, c.H
SLOT_W, SLOT_H = 320, 224
ROWS = 2
MAP_W = OUT_W
MAP_H = OUT_H + ROWS * SLOT_H
W, H = MAP_W // CELL, MAP_H // CELL
RING = 3

# The ships, as the concept places them (compose): (left, bottom).
LASTA_AT = (c.LASTA_PAD[0] - 82, c.LASTA_PAD[1] + 22)
SOKOLI_AT = (c.SOK_PAD[0] - 70, c.SOK_PAD[1] + 20)
WARSHIP_SCALE = 0.7
WARSHIP_AT = (c.BREC_PAD[0] - 105, c.BREC_PAD[1] + 28)
# What each ship blocks on the walk grid: its hull and legs, not the ground in front of the ramp.
LASTA_BLOCK = (LASTA_AT[0] + 2, LASTA_AT[1] - 44, LASTA_AT[0] + 162, LASTA_AT[1] - 5)
# The Republic ship lands on open ground south of the meeting ground (bottom-left corner).
REPUBLIC_AT = (392, 716)
SOKOLI_BLOCK = (SOKOLI_AT[0] + 4, SOKOLI_AT[1] - 40, SOKOLI_AT[0] + 132, SOKOLI_AT[1] - 5)
WARSHIP_BLOCK = (WARSHIP_AT[0] + 2, WARSHIP_AT[1] - 46, WARSHIP_AT[0] + 206, WARSHIP_AT[1] - 7)
OUTPOST_LEFT, OUTPOST_BOTTOM = c.OUTPOST_AT[0] - 125, c.OUTPOST_AT[1] + 80
OUTPOST_TOP = OUTPOST_BOTTOM - 150
# The outpost picture cut into buildings: (name, box in the picture, its bottom edge in the
# picture). A pixel goes to the first box that holds it. The solar panel goes into the ground.
OUTPOST_PARTS = [
    ("solar", (4, 116, 54, 150), None),
    ("lean_to", (102, 113, 158, 142), 141),
    ("container", (176, 60, 250, 136), 134),
    ("hut", (48, 48, 104, 112), 111),
    ("dome", (104, 26, 200, 124), 122),
    ("dish", (16, 12, 60, 100), 99),
]
# What the outpost blocks, in the picture.
OUTPOST_BLOCKS = [(50, 78, 102, 111), (100, 70, 112, 86), (108, 72, 198, 122), (102, 114, 158, 141),
                  (178, 84, 248, 134), (34, 90, 46, 100), (8, 120, 50, 146)]

# Points outside, in map pixels. Each connection has the place you use ("x") and the place
# you arrive at from the other end ("x_at").
OUTSIDE_POINTS = {
    "arrival": (250, 744),  # first, so the outside's flood starts here
    "respawn": (250, 744),
    "veki_post": (226, 734),
    "lasta_ramp": (279, 716), "lasta_ramp_at": (279, 730),
    "sokoli_ramp": (202, 354), "sokoli_ramp_at": (202, 370),
    "breecia_ramp": (1040, 282), "breecia_ramp_at": (1040, 296),
    "outpost_door": (422, 202), "outpost_door_at": (422, 216),
    # the arrival layout (characters("arrive") in the concept)
    "sokol_flasta": (538, 410), "sokol_pjeskers": (520, 436), "sokol_cena": (556, 440),
    "gregorio_wait": (790, 428),
    "kud_0": (998, 310), "kud_1": (1024, 314), "kud_2": (1050, 310), "kud_3": (1076, 314),
    # the talk on the meeting ground
    "meet_gregorio": (640, 428), "meet_party": (628, 476),
    "meet_kud_0": (684, 412), "meet_kud_1": (708, 422), "meet_kud_2": (686, 448), "meet_kud_3": (710, 440),
    # the standoff (section 5 of the Republic sheet): the Sokoli stay at sokol_* in the west,
    # Gregorio, the KUD and the party in the north-east, the Republic in the south
    "stand_gregorio": (700, 424), "stand_party": (708, 470),
    "stand_kud_0": (732, 404), "stand_kud_1": (756, 414), "stand_kud_2": (734, 446), "stand_kud_3": (758, 438),
    "rep_sevina": (620, 512), "rep_dvornik": (582, 530), "rep_zvonko": (604, 538), "rep_mladen": (640, 538),
    "rep_misko": (662, 530), "rep_ramp": (652, 704),
    "ledge_party_0": (772, 640), "ledge_party_1": (796, 646), "ledge_party_2": (820, 640),
    "ledge_kud_0": (806, 604), "ledge_kud_1": (832, 608), "ledge_kud_2": (858, 604), "ledge_kud_3": (884, 608),
    "ledge_centre": (832, 628),
    # places to look at
    "beacon": (1118, 598), "crystals_w": (166, 196), "crystals_s": (640, 614), "drill_rig": (540, 772),
    "mine_carts": (612, 804), "dish": (385, 194), "solar_panel": (374, 244), "survey_flag": (606, 366),
    "sokoli_ship": (240, 356), "warship": (1110, 284),
}
# The trench from the meeting ground to the Sokoli pad: the Sokoli's way back (retreat_0 ...).
RETREAT_STEP = 3
# Points that are places to stand, and so are moved to the nearest open cell.
STAND_PREFIXES = ("arrival", "respawn", "veki_post", "sokol_", "gregorio_wait", "kud_", "meet_", "stand_", "rep_", "ledge_",
                  "retreat_")


def concept_no_people():
    """The concept's rooms draw a person in each ship hold; these stand-ins draw nobody."""
    empty = Image.new("RGBA", (1, 1), (0, 0, 0, 0))
    c.sprite = lambda _path: empty
    c.pjeskers = lambda: empty
    c.armed = lambda *_args: empty


# The separate areas: what draws each (at 1x), its slot (column, row) below the outside, the
# open floor (boxes; "ellipse" boxes are round), what blocks it, and its points, all at 1x from
# the area's top left. The first point is where the area's flood starts.
AREAS = {
    "lasta_hold": dict(draw=lambda: c.lasta_hold()[0], slot=(0, 0), walk=[(3, 9, 96, 59)],
                       blocked=[(8, 14, 19, 25), (22, 14, 33, 25), (8, 28, 19, 39), (60, 12, 94, 30)],
                       points={"lasta_hold_ramp_at": (50, 50), "lasta_hold_ramp": (50, 59), "lasta_crates": (21, 28),
                               "drive_bench": (77, 34)}),
    "sokoli_hold": dict(draw=lambda: c.sokoli_hold()[0], slot=(1, 0), walk=[(3, 9, 106, 59)],
                        blocked=[(6, 10, 40, 24), (46, 10, 82, 22), (90, 14, 104, 24), (90, 30, 104, 40), (8, 34, 19, 45), (22, 38, 33, 49)],
                        points={"sokoli_hold_ramp_at": (56, 50), "sokoli_hold_ramp": (56, 59), "galley": (28, 28),
                                "hammocks": (86, 27)}),
    "breecia_hold": dict(draw=lambda: c.breecia_hold()[0], slot=(2, 0), walk=[(3, 9, 116, 59)],
                         blocked=[(6, 14, 40, 20), (80, 14, 114, 20), (6, 44, 40, 50), (80, 44, 114, 50), (96, 24, 112, 38)],
                         points={"breecia_hold_ramp_at": (63, 52), "breecia_hold_ramp": (63, 59), "benches": (24, 24),
                                 "gear_rack": (92, 31)}),
    "airlock": dict(draw=lambda: c.room_airlock()[0], slot=(3, 0), walk=[(3, 9, 45, 35)],
                    blocked=[(2, 20, 12, 36), (36, 16, 46, 34), (16, 10, 30, 20)],
                    points={"airlock_outer_at": (18, 28), "airlock_outer": (11, 28), "airlock_inner_at": (30, 26),
                            "airlock_inner": (36, 26), "suit_locker": (23, 22), "helmet": (25, 30)}),
    "mess": dict(draw=lambda: c.room_mess()[0], slot=(0, 1), walk=[("ellipse", 4, 4, 91, 66)],
                 blocked=[(0, 0, 96, 6), (8, 14, 22, 26), (27, 19, 67, 35), (73, 44, 90, 56), (40, 52, 52, 62), (86, 24, 94, 34), (2, 26, 10, 38)],
                 points={"mess_west_at": (16, 32), "mess_west": (9, 32), "mess_east_at": (79, 29), "mess_east": (86, 29),
                         "mess_hatch_at": (46, 46), "mess_hatch": (46, 54), "mess_table": (47, 13), "stove": (24, 30),
                         "cupboards": (68, 48)}),
    "container": dict(draw=lambda: c.room_container()[0], slot=(1, 1), walk=[(3, 9, 67, 31)],
                      blocked=[(6, 12, 20, 22), (24, 12, 38, 22), (44, 12, 52, 22), (58, 9, 68, 22), (0, 16, 6, 28)],
                      points={"container_door_at": (12, 26), "container_door": (5, 22), "bunks": (20, 25), "star_chart": (62, 26)}),
    "cold_store": dict(draw=lambda: c.room_cold_store()[0], slot=(2, 1), walk=[(3, 9, 61, 41)],
                       blocked=[(6, 16, 16, 25), (6, 28, 16, 37), (20, 28, 30, 37), (40, 14, 61, 38)],
                       points={"cold_hatch_at": (30, 18), "cold_hatch": (30, 10), "water_tanks": (36, 26), "cold_crates": (22, 22)}),
}
# Places the build makes sure can be reached from the arrival by a way at least 16 px wide.
WIDE_TARGETS = ("lasta_ramp_at", "sokoli_ramp_at", "breecia_ramp_at", "outpost_door_at", "meet_party", "meet_gregorio",
                "stand_gregorio", "rep_sevina", "rep_ramp", "ledge_party_0", "ledge_kud_3", "gregorio_wait", "kud_0", "sokol_flasta", "beacon", "drill_rig")


def scenery():
    """The concept's props and ships without the people: (bottom, image, x, kind), and the
    ground picture with the craters, the crystals' glow and the shadows drawn in; also the
    craters as (x, y, rx)."""
    craters = []
    real_crater = c.crater

    def crater(img, x, y, rx, seed, deep=True):
        craters.append((x, y, rx))
        real_crater(img, x, y, rx, seed, deep)

    c.crater = crater
    base, paths, trench = c.ground()
    deco, glows = c.decor(base)
    c.crater = real_crater
    sprites = []
    for bottom, spr, x, _top in deco:
        if spr.size == (250, 150):  # the outpost, cut into its buildings
            continue
        sprites.append((bottom, spr, x, "prop"))
    picture = c.outpost()
    taken = Image.new("L", picture.size, 0)
    for name, box, part_bottom in OUTPOST_PARTS:
        mask = Image.new("L", picture.size, 0)
        ImageDraw.Draw(mask).rectangle(box, fill=255)
        mask = Image.composite(Image.new("L", picture.size, 0), mask, taken)
        taken = Image.composite(Image.new("L", picture.size, 255), taken, mask)
        part = Image.new("RGBA", picture.size, (0, 0, 0, 0))
        part.paste(picture, (0, 0), Image.composite(picture.getchannel("A"), Image.new("L", picture.size, 0), mask))
        bbox = part.getbbox()
        if bbox is None:
            continue
        piece = part.crop(bbox)
        if part_bottom is None:
            base.alpha_composite(piece, (OUTPOST_LEFT + bbox[0], OUTPOST_TOP + bbox[1]))
            continue
        # sorted by the bottom of the building; the picture below that edge is its shadow side
        sprites.append((OUTPOST_TOP + part_bottom, piece, OUTPOST_LEFT + bbox[0], ("outpost", OUTPOST_TOP + bbox[1])))
    la = lasta()
    sprites.append((LASTA_AT[1], la, LASTA_AT[0], "ship"))
    ws = warship()
    ws = ws.resize((int(ws.width * WARSHIP_SCALE), int(ws.height * WARSHIP_SCALE)), Image.NEAREST)
    sprites.append((WARSHIP_AT[1], ws, WARSHIP_AT[0], "ship"))
    c.crystal_glow(base, glows)
    for bottom, spr, x, kind in sorted(sprites, key=lambda s: s[0]):
        if spr.width < 60 and kind == "prop":
            lay = Image.new("RGBA", base.size, (0, 0, 0, 0))
            ImageDraw.Draw(lay).ellipse((x + 2, bottom - 3, x + spr.width - 2, bottom + 3), fill=(20, 12, 24, 90))
            base.alpha_composite(lay)
    # the beacon's lamp glow on the ground around its foot
    lay = Image.new("RGBA", base.size, (0, 0, 0, 0))
    lx, ly = c.BEACON_AT[0], c.BEACON_AT[1] + 40 - 150 + 12
    ImageDraw.Draw(lay).ellipse((lx - 26, ly - 20, lx + 26, ly + 20), fill=(255, 80, 70, 90))
    base.alpha_composite(lay.filter(ImageFilter.GaussianBlur(6)))
    return sprites, base, paths, craters


def sprite_top(bottom, spr, kind):
    return kind[1] if isinstance(kind, tuple) else bottom - spr.height


def footprint(bottom, spr, x, kind):
    """The ground a prop stands on, blocked for walking: what is drawn in its lowest rows."""
    if kind != "prop":
        return None
    rows = min(10, spr.height // 2)
    low = spr.crop((0, spr.height - rows, spr.width, spr.height)).getbbox()
    if low is None:
        return None
    return (x + low[0], bottom - rows + low[1], x + low[2] - 1, bottom - 1)


def ledge_shape():
    """The ledge, as drawn by the concept: the whole raised lump with its cliff face, and its top."""
    cx, cy, rx, ry = c.LEDGE
    lump = Image.new("L", (OUT_W, OUT_H), 0)
    ld = ImageDraw.Draw(lump)
    for k in range(0, 23, 2):
        ld.polygon(c.sblob(cx, cy + k, rx + 8, ry + 6, 91), fill=255)
    top = Image.new("L", (OUT_W, OUT_H), 0)
    ImageDraw.Draw(top).polygon(c.sblob(cx, cy, rx - 4, ry - 4, 91), fill=255)
    return lump, top


# The ledge steps (4): from the ground at the foot of the steps up onto the ledge.
STEPS = ((c.LEDGE_STEPS[0] - 16, c.LEDGE_STEPS[1] + 36), (c.LEDGE_STEPS[0] + 18, c.LEDGE_STEPS[1] - 16))
STEPS_WIDTH = 32
TRENCH_WALL = 50
TRENCH_FLOOR = 26


def walk_mask(sprites, paths, craters):
    """255 where people can walk outside."""
    mask = Image.new("L", (OUT_W, OUT_H), 0)
    md = ImageDraw.Draw(mask)
    md.polygon([(c.CX + (x - c.CX) * 0.975, c.CY + (y - c.CY) * 0.97) for x, y in c.ROCK_POLY], fill=255)
    for cx, cy, rx, ry in (c.SOK_PAD, c.LASTA_PAD, c.BREC_PAD):  # the pads reach the rock's edge
        md.ellipse((cx - rx + 6, cy - ry + 4, cx + rx - 6, cy + ry - 4), fill=255)
    rock = mask.copy()
    for x, y, rx in craters:
        ry = rx * 0.6
        md.ellipse((x - rx + 1, y + 2 - ry, x + rx - 1, y + 2 + ry), fill=0)
    for pts in paths:
        md.line(pts, fill=255, width=18, joint="curve")
    mask = Image.composite(mask, Image.new("L", mask.size, 0), rock)
    md = ImageDraw.Draw(mask)
    for bottom, spr, x, kind in sprites:
        rect = footprint(bottom, spr, x, kind)
        if rect:
            md.rectangle(rect, fill=0)
    for box in OUTPOST_BLOCKS:
        md.rectangle((OUTPOST_LEFT + box[0], OUTPOST_TOP + box[1], OUTPOST_LEFT + box[2], OUTPOST_TOP + box[3]), fill=0)
    for block in (LASTA_BLOCK, SOKOLI_BLOCK, WARSHIP_BLOCK):
        md.rectangle(block, fill=0)
    # The ledge: its cliff and rim are walls, its top is open, and the steps join the two.
    lump, top = ledge_shape()
    mask.paste(0, (0, 0), lump)
    mask.paste(255, (0, 0), top)
    md = ImageDraw.Draw(mask)
    cx, cy, rx, ry = c.LEDGE
    for a in range(20, 160, 14):  # the low wall of stacked stones along the front lip
        px, py = cx + math.cos(math.radians(a)) * (rx - 4), cy + math.sin(math.radians(a)) * (ry - 3)
        md.ellipse((px - 5, py - 4, px + 5, py + 3), fill=0)
    md.line(STEPS, fill=255, width=STEPS_WIDTH)
    # The trench: walls on both sides, its floor open from end to end.
    ps = c.TRENCH_PTS
    md.line([(x, y + 3) for x, y in ps], fill=0, width=TRENCH_WALL, joint="curve")
    md.line([(x, y + 3) for x, y in ps], fill=255, width=TRENCH_FLOOR, joint="curve")
    return mask


def retreat_points():
    """Points down the trench floor, from the meeting ground to the Sokoli pad, then to the ramp."""
    ps = c.TRENCH_PTS
    out = [(ps[i][0], ps[i][1] + 3) for i in range(0, len(ps), RETREAT_STEP)]
    if out[-1] != (ps[-1][0], ps[-1][1] + 3):
        out.append((ps[-1][0], ps[-1][1] + 3))
    return {f"retreat_{k:02d}": p for k, p in enumerate(out)}


def slot_origin(area):
    info = AREAS[area]
    img = info["image"]
    col, row = info["slot"]
    cx = SLOT_W * col + SLOT_W / 2
    cy = OUT_H + SLOT_H * row + SLOT_H / 2
    return (int(cx - img.width * SCALE / 2) // CELL * CELL, int(cy - img.height * SCALE / 2) // CELL * CELL)


def area_mask(info):
    img = info["image"]
    mask = Image.new("L", img.size, 0)
    d = ImageDraw.Draw(mask)
    for box in info["walk"]:
        if box[0] == "ellipse":
            d.ellipse(box[1:], fill=255)
        else:
            d.rectangle(box, fill=255)
    for box in info["blocked"]:
        d.rectangle(box, fill=0)
    return mask


def people():
    """The people's sprites, in armour: (name, image)."""
    return [("gregorio", admins.armoured(admins.gregorio, admins.a_gregorio)()),
            ("malko", admins.armoured(admins.highlander, admins.a_highlander)()),
            ("stipki", admins.armoured(admins.lika, admins.a_lika)()),
            ("olgra", admins.armoured(admins.kokoshnik, admins.a_kokoshnik)()),
            ("bojko", admins.armoured(admins.sukmana, admins.a_sukmana)()),
            ("sokoli_ship", c.sokoli_ship())]


def main():
    ASSETS.mkdir(parents=True, exist_ok=True)
    for old in ASSETS.glob("sprite_*.png"):
        old.unlink()
    for name, img in people():
        img.save(ASSETS / f"{name}.png")
    sprites, ground, paths, craters = scenery()
    sprites.sort(key=lambda s: s[0])
    walk_out = walk_mask(sprites, paths, craters)
    concept_no_people()
    for name, info in AREAS.items():
        info["image"] = info["draw"]()
        info["mask"] = area_mask(info)
        info["origin"] = slot_origin(name)
        x, y = info["origin"]
        info["rect"] = (x, y, x + info["image"].width * SCALE, y + info["image"].height * SCALE)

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
            for name, info in AREAS.items():
                x0, y0, x1, y1 = info["rect"]
                if x0 - RING * CELL <= x < x1 + RING * CELL and y0 - RING * CELL <= y < y1 + RING * CELL:
                    owner[(col, row)] = name
                    sx, sy = (x - x0) // SCALE, (y - y0) // SCALE
                    m = info["mask"]
                    walk[row][col] = x0 <= x < x1 and y0 <= y < y1 and all(
                        0 <= sx + dx < m.width and 0 <= sy + dy < m.height and m.getpixel((sx + dx, sy + dy))
                        for dx, dy in ((0, 0), (-1, 0), (1, 0), (0, -1), (0, 1)))

    def flood(start, grid=None):
        grid = grid or walk
        seen = {start}
        todo = deque([start])
        while todo:
            x, y = todo.popleft()
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if (nx, ny) not in seen and 0 <= nx < W and 0 <= ny < H and grid[ny][nx]:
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
            if pname.endswith("_at") or pname.startswith(STAND_PREFIXES):
                if distance > 40:
                    problems.append(f"{pname} is {distance:.0f}px from open ground")
                marker(pname, bx, by)
            else:
                if distance > 26:
                    problems.append(f"{pname} is {distance:.0f}px from the nearest place to stand (the reach is 31)")
                marker(pname, round(x), round(y))
        return reached

    counts = {"outside": len(region("outside", {**OUTSIDE_POINTS, **retreat_points()}, (0, 0), 1))}
    for name, info in AREAS.items():
        counts[name] = len(region(name, info["points"], info["origin"], SCALE))
        marker(f"{name}_rect_origin", *info["origin"])
        marker(f"{name}_rect_end", *info["rect"][2:])
    marker("sokoli_ship_at", SOKOLI_AT[0], SOKOLI_AT[1])
    # the beacon's lamp, for the blinking light
    marker("beacon_lamp", c.BEACON_AT[0] - 30 + 30, c.BEACON_AT[1] + 40 - 150 + 13)
    # the Republic ship's bottom-left corner, and where the camera looks while it lands and
    # while the three groups face each other
    marker("republic_ship_at", REPUBLIC_AT[0], REPUBLIC_AT[1])
    marker("landing_view", 520, 600)
    marker("standoff_view", 640, 470)
    named = {m["name"]: (m["x"], m["y"]) for m in markers}
    for m in markers:
        if m["name"].endswith("_at") and m["name"] not in ("sokoli_ship_at", "republic_ship_at") and not walk[int(m["y"]) // CELL][int(m["x"]) // CELL]:
            problems.append(f"{m['name']} is on a blocked cell")

    # Ways at least 16 px wide: a 2 x 2 block of open cells is a place for a body, and blocks
    # that overlap are joined. Every important place must be reached that way.
    wide = [[row < H - 1 and col < W - 1 and walk[row][col] and walk[row][col + 1] and walk[row + 1][col] and walk[row + 1][col + 1]
             for col in range(W)] for row in range(H)]

    def wide_start(p):
        col, row = cell_of(p)
        for dc, dr in ((0, 0), (-1, 0), (0, -1), (-1, -1)):
            if 0 <= row + dr < H and 0 <= col + dc < W and wide[row + dr][col + dc]:
                return (col + dc, row + dr)
        return None

    start = wide_start(named["arrival"]) if "arrival" in named else None
    reach = set()
    if start is None:
        problems.append("the arrival is in a passage narrower than 16 px")
    else:
        reach = flood(start, wide)
        for target in WIDE_TARGETS + tuple(k for k in named if k.startswith("retreat_")):
            cell = wide_start(named[target])
            if cell is None or cell not in reach:
                problems.append(f"{target} cannot be reached from the arrival by a way 16 px wide")
        for name, info in AREAS.items():
            first = next(iter(info["points"]))
            room_start = wide_start(named[first])
            room_reach = flood(room_start, wide) if room_start else set()
            for pname in info["points"]:
                if pname.endswith("_at"):
                    cell = wide_start(named[pname])
                    if cell is None or cell not in room_reach:
                        problems.append(f"{pname} cannot be reached in {name} by a way 16 px wide")

    # The ledge is entered only by its steps, the trench only at its two ends.
    def without(cells_near, radius):
        grid = [row[:] for row in walk]
        for row in range(OUT_H // CELL):
            for col in range(W):
                x, y = col * CELL + 4, row * CELL + 4
                if any(dist_to_segment((x, y), a, b) < radius for a, b in cells_near):
                    grid[row][col] = False
        return grid

    steps_grid = without([STEPS], STEPS_WIDTH)
    if "arrival" in named and cell_of(named["ledge_centre"]) in flood(cell_of(named["arrival"]), steps_grid):
        problems.append("the ledge can be reached without the steps")
    ps = [(x, y + 3) for x, y in c.TRENCH_PTS]
    trench_ends = [(ps[0], ps[0]), (ps[-1], ps[-1])]
    mid = named.get(f"retreat_{len([k for k in named if k.startswith('retreat_')]) // 2:02d}", (0, 0))
    ends_grid = without(trench_ends, 26)
    if "arrival" in named and cell_of(mid) in flood(cell_of(named["arrival"]), ends_grid):
        problems.append("the trench can be entered between its ends")

    if problems and not debug:
        raise AssertionError("\n".join(problems))
    for p in problems:
        print("WARNING", p)

    objects, tiles, images = [], [], {}

    def gid(name, img):
        if name not in images:
            images[name] = len(images) + 100
            img.save(ASSETS / name)
            tiles.append(dict(id=len(images) - 1, image=f"../assets/art/rock77/{name}", imagewidth=img.width, imageheight=img.height))
        return images[name]

    def obj(name, image_name, img, x, bottom, scale=1):
        objects.append(dict(id=0, name=name, gid=gid(image_name, img), x=x, y=bottom, width=img.width * scale,
                            height=img.height * scale, rotation=0, visible=True))

    obj("ground_backdrop", "ground.png", ground, 0, OUT_H)
    for name, info in AREAS.items():
        obj("ground_backdrop", f"area_{name}.png", info["image"], info["origin"][0], info["rect"][3], SCALE)
    for index, (bottom, spr, x, kind) in enumerate(sprites):
        # A building of the outpost is placed by its top and sorted by its own bottom edge:
        # the object's bottom is the sort edge, so the picture below that edge is cut off into
        # the ground picture first.
        top = sprite_top(bottom, spr, kind)
        if isinstance(kind, tuple):
            below = top + spr.height - bottom
            if below > 0:
                ground.alpha_composite(spr.crop((0, spr.height - below, spr.width, spr.height)), (x, bottom))
                spr = spr.crop((0, 0, spr.width, spr.height - below))
        obj("rock77_scenery", f"sprite_{index:03d}.png", spr, round(x), round(top + spr.height))
    # The ground picture changed above (the outpost's lowest rows); save it again.
    ground.save(ASSETS / "ground.png")

    blockers = [0 if walk[y][x] else 1 for y in range(H) for x in range(W)]
    Image.new("RGBA", (CELL, CELL)).save(ASSETS / "collision.png")
    layers = [dict(id=1, name="Background", type="objectgroup", objects=[o for o in objects if o["name"] == "ground_backdrop"], visible=True, opacity=1),
              dict(id=2, name="Walls", type="tilelayer", width=W, height=H, x=0, y=0, opacity=1, visible=True, data=blockers),
              dict(id=3, name="Rock", type="objectgroup", objects=[o for o in objects if o["name"] != "ground_backdrop"], visible=True, opacity=1, draworder="topdown"),
              dict(id=4, name="Markers", type="objectgroup", objects=markers, visible=True, opacity=1)]
    everything = [o for layer in layers if layer["type"] == "objectgroup" for o in layer["objects"]]
    for i, item in enumerate(everything, 1):
        item["id"] = i
    terrain = dict(type="tileset", version="1.10", name="rock77_terrain", tilewidth=CELL, tileheight=CELL, tilecount=1, columns=1,
                   image="../assets/art/rock77/collision.png", imagewidth=CELL, imageheight=CELL, margin=0, spacing=0)
    objectset = dict(type="tileset", version="1.10", name="rock77_objects", tilewidth=MAP_W, tileheight=MAP_H,
                     tilecount=len(tiles), columns=0, tiles=tiles)
    world = dict(type="map", version="1.10", tiledversion="1.11.0", orientation="orthogonal", renderorder="right-down",
                 infinite=False, width=W, height=H, tilewidth=CELL, tileheight=CELL, nextlayerid=5, nextobjectid=len(everything) + 1,
                 layers=layers, tilesets=[dict(firstgid=1, source="rock77_terrain.tsj"), dict(firstgid=100, source="rock77_objects.tsj")])
    for name, data in (("rock77.tmj", world), ("rock77_terrain.tsj", terrain), ("rock77_objects.tsj", objectset)):
        (MAPS / name).write_text(json.dumps(data, indent=2) + "\n")
    print(f"Rock 77: {W}x{H} tiles of {CELL} px, {len(objects)} objects, {sum(blockers)} blocked cells, {len(markers)} markers")
    print("  " + ", ".join(f"{k} {v}" for k, v in counts.items()) + " open cells")
    print("  arrival", named.get("arrival"))

    if debug:
        view = Image.new("RGBA", (MAP_W, MAP_H), (0, 0, 0, 255))
        view.alpha_composite(ground)
        for name, info in AREAS.items():
            big = info["image"].resize((info["image"].width * SCALE, info["image"].height * SCALE), Image.NEAREST)
            view.alpha_composite(big, info["origin"])
        sok = Image.open(ASSETS / "sokoli_ship.png")
        view.alpha_composite(sok, (SOKOLI_AT[0], SOKOLI_AT[1] - sok.height))
        for o in objects:
            if o["name"] == "rock77_scenery":
                img = Image.open(ASSETS / next(t["image"] for t in tiles if t["id"] == o["gid"] - 100).split("/")[-1])
                view.alpha_composite(img, (int(o["x"]), int(o["y"] - img.height)))
        layer = Image.new("RGBA", view.size, (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        for row in range(H):
            for col in range(W):
                if not walk[row][col] and (col, row) in owner:
                    ld.rectangle((col * CELL, row * CELL, col * CELL + CELL - 1, row * CELL + CELL - 1), fill=(255, 0, 0, 90))
                elif row < OUT_H // CELL and not any((col - dc, row - dr) in reach for dc in (0, 1) for dr in (0, 1)):
                    # open, but not on a way 16 px wide from the arrival
                    ld.rectangle((col * CELL, row * CELL, col * CELL + CELL - 1, row * CELL + CELL - 1), fill=(255, 230, 0, 110))
        for m in markers:
            ld.ellipse((m["x"] - 2, m["y"] - 2, m["x"] + 2, m["y"] + 2), fill=(0, 255, 0, 255))
            ld.text((m["x"] + 3, m["y"] - 4), m["name"], fill=(255, 255, 255, 255))
        view.alpha_composite(layer)
        view.convert("RGB").crop((0, 0, OUT_W, OUT_H)).save("/dev/shm/rock77_walk.png")
        for name, info in AREAS.items():
            x0, y0, x1, y1 = info["rect"]
            part = view.crop((x0 - 16, y0 - 16, x1 + 16, y1 + 16)).convert("RGB")
            part.resize((part.width * 2, part.height * 2), Image.NEAREST).save(f"/dev/shm/rock77_{name}.png")


def dist_to_segment(p, a, b):
    ax, ay = a
    bx, by = b
    px, py = p
    dx, dy = bx - ax, by - ay
    length = dx * dx + dy * dy
    t = 0.0 if length == 0 else max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / length))
    return math.hypot(px - ax - t * dx, py - ay - t * dy)


if __name__ == "__main__":
    main()
