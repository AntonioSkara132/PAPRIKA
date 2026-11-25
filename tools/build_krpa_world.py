#!/usr/bin/python3
"""Build Krpa, the cheap independent dock under a patched dome, from the approved concept
(create_krpa_dock_concept.py and art/concepts/krpa_dock_concept.png).

The outside is the concept at 1x: the same ground, the same buildings in the same places
(the concept's placement is repeated here with the same seeds), the Lasta at its west berth.
The map is 64 px wider than the sheet (1344 x 896) so the Republic ship, drawn at its full
size at the east berth, fits on the map. The ground (the rock, the plated floor, the quay,
the alleys, the square, the oil stains, the berth pads and the tubes) is one picture. Every
building and prop that stands up is its own "krpa_scenery" sprite, sorted by its bottom edge
like the actors, with its footprint blocked on the walk grid.

Left out of the concept: the people, the labels, the numbered circles, the dashed crane route,
the caption, the Sokoli ship and the Republic ship. The world script places the two ships
(assets/art/rock77/sokoli_ship.png at "sokoli_ship_at" and assets/art/smokva/kizaru_ship_side.png
at "republic_ship_at", each by its bottom-left corner); their footprints are blocked here.

The dome wall blocks walking. Outside the dome only the four berth pads and the tubes to them
are open; each tube passes through its airlock house into the dome. The tubes are drawn wider
than on the sheet (28 px instead of 12) so a party with children can walk them.

Two interiors lie below the outside, each drawn at 1x and shown at 2x in the middle of its own
320 x 224 slot: "hulk" (the inside of the old ferry where the children are kept) and "cab"
(the owner's crane cab). Each has "<area>_rect_origin" and "<area>_rect_end" markers.

Walking is an 8-px grid in the "Walls" tile layer (1 = blocked). The build fails (unless
--debug is given) if a standing point is more than 40 px from open ground, if a place to use
is out of reach, if an important place cannot be reached from the arrival by a way 16 px wide,
if the quay and the main alleys are not 24 px wide, if a blocker does not cut its way, or if
blocking "quay_east", "north_alley" and "south_alley" together cuts the scrapyard from the
square or the square from the west airlock.

Also writes assets/art/krpa/regions.json, blockers.json, breach.json and kid_0..kid_7.png.
With --debug it writes the walk grid over the map, a plain preview of the outside and each
interior to /home/antonio/.claude/jobs/455da1d7/tmp/.
"""
from __future__ import annotations

from collections import deque
import json
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

import create_krpa_dock_concept as c
import create_krpa_breach_mockup as mock

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets/art/krpa"
MAPS = ROOT / "maps"
TMP = Path("/home/antonio/.claude/jobs/455da1d7/tmp")
CELL = 8
SCALE = 2
OUT_W, OUT_H = 1344, c.H
SLOT_W, SLOT_H = 320, 224
ROWS = 1
MAP_W = OUT_W
MAP_H = OUT_H + ROWS * SLOT_H
W, H = MAP_W // CELL, MAP_H // CELL
RING = 3
INK = c.INK

# The ships the world script places, by their bottom-left corner.
SOKOLI_SIZE = (140, 70)
SOKOLI_AT = (640 - SOKOLI_SIZE[0] // 2, 88)            # as the concept places it
REPUBLIC_AT = (1104, 480)                              # full size, centred on the east pad
# What each ship blocks: the hull's underside and the legs.
SOKOLI_BLOCK = (SOKOLI_AT[0] + 4, SOKOLI_AT[1] - 40, SOKOLI_AT[0] + 132, SOKOLI_AT[1] - 5)
REPUBLIC_BLOCK = (REPUBLIC_AT[0] + 48, REPUBLIC_AT[1] - 44, REPUBLIC_AT[0] + 190, REPUBLIC_AT[1] - 4)
# The Lasta (scenery, as on the sheet): its hull, legs and ramp.
LASTA_CENTRE_BOTTOM = (96, 496)
LASTA_BLOCK = (19, 456, 152, 479)
# The Lasta is sorted by the bottom of its hull; the feet of its legs below that go into the ground.
LASTA_SORT = 481

PADS = [(108, 470, 92, 50, 1), (640, 66, 96, 46, 2), (1192, 440, 82, 58, 3), (470, 850, 110, 40, 4)]
TUBES = [((180, 470), (214, 468)), ((640, 104), (640, 152)), ((1120, 446), (1150, 444)), ((448, 770), (456, 820))]
TUBE_WIDTH = 28
# Through each airlock house: from the tube into the dome, 24 px wide.
PASSAGES = [((176, 468), (252, 468)), ((640, 100), (640, 178)), ((1052, 448), (1160, 444)), ((438, 720), (456, 828))]
PASSAGE_WIDTH = 34
TUBE_WALK_WIDTH = 34
# On the Lasta's pad, from the west tube round the Lasta's nose to the open strip in front of it.
PAD_LINKS = [((198, 464), (150, 500))]
PAD_LINK_WIDTH = 40
WALL_WIDTH = 18

# Points outside, in map pixels.
OUTSIDE_POINTS = {
    "arrival": (136, 504),  # first, so the outside's flood starts here
    "respawn": (136, 504),
    "veki_post": (88, 504),
    "lasta_ramp": (112, 498), "lasta_ramp_at": (112, 506),
    "airlock_west": (248, 468), "airlock_north": (640, 176), "airlock_east": (1090, 452), "airlock_south": (440, 750),
    "market_stall": (556, 496), "bar_listen": (524, 448), "hulk_listen": (916, 688), "hulk_door": (852, 690),
    "crane_climb": (690, 700), "crane_top": (740, 604), "hulk_roof": (805, 630),
    "cab_door": (918, 334), "cab_door_at": (922, 346),
    "sokol_flasta": (500, 462), "sokol_pjeskers": (676, 508), "sokol_cena": (672, 100),
    "misko_post": (622, 508), "dvornik_post": (598, 516),
    "square": (600, 504), "dvornik_fight": (602, 512),
    "ambush_flasta": (752, 646), "ambush_pjeskers": (786, 706), "ambush_cena": (768, 612),
    "cp_hulk": (704, 704), "cp_scrapyard": (812, 600), "cp_square": (600, 530), "cp_breach": (300, 478),
    "docker_0": (360, 490), "docker_1": (520, 520), "docker_2": (760, 470), "docker_3": (850, 460),
    "docker_4": (420, 600), "docker_5": (980, 470), "docker_6": (640, 610), "docker_7": (330, 640),
    "look_bar_sign": (470, 448), "look_workshop": (300, 450), "look_fuel_tanks": (1030, 432),
    "look_air_plant": (470, 716), "look_oxygen_tanks": (392, 730), "look_wreck_north": (850, 566),
    "look_wreck_east": (970, 590), "look_hulk": (820, 686), "look_scrap_heap": (1000, 646),
    "look_bunk_hulls": (560, 646), "look_stalls": (650, 562), "look_sokoli_ship": (610, 100),
    "look_republic_berth": (1136, 480), "republic_door": (1136, 482), "scrap_pad": (470, 848), "look_repair_hoist": (330, 450),
}
# Points that are places to stand, and so are moved to the nearest open cell.
STAND_PREFIXES = ("arrival", "republic_door", "scrap_pad", "respawn", "veki_post", "airlock_", "sokol_", "misko_post", "dvornik_", "square",
                  "ambush_", "cp_", "docker_", "breach_plug", "hulk_guard_")
# Points that are not on walkable ground on purpose (up on the crane, on the Hulk's roof).
FREE_POINTS = ("crane_top", "hulk_roof")
# Dock cameras (on poles and container corners) and the point each one looks at.
CAMERAS = [((262, 440), (282, 480)), ((538, 470), (600, 508)), ((768, 448), (826, 474)),
           ((962, 604), (870, 696)), ((574, 380), (598, 430)), ((352, 560), (388, 622))]
# Places reached from the arrival by a way at least 16 px wide.
WIDE_TARGETS = ("lasta_ramp_at", "republic_door", "scrap_pad", "airlock_west", "airlock_north", "airlock_east", "airlock_south", "square",
                "dvornik_fight", "hulk_door", "hulk_listen", "crane_climb", "cab_door_at", "sokol_cena", "sokol_flasta",
                "cp_hulk", "cp_scrapyard", "cp_square", "cp_breach", "breach_plug", "ambush_flasta", "ambush_pjeskers",
                "ambush_cena", "market_stall", "bar_listen")
# The quay and the main alleys: reached from the west airlock by a way at least 24 px wide.
WIDER_TARGETS = ("square", "airlock_east", "airlock_north", "docker_4", "docker_7", "cp_scrapyard", "hulk_door",
                 "crane_climb", "cp_breach", "breach_plug", "lasta_ramp_at")

# Ways the shells can shut: (name, centre, "across" = which way the fallen thing lies).
# "rows" lies east-west across a way that runs north-south; "cols" lies north-south across the quay.
BLOCKERS = [("north_alley", (594, 404), "rows"), ("quay_east", (1020, 456), "cols"),
            ("scrap_lane", (700, 544), "rows"), ("south_alley", (380, 596), "rows")]


# ---------- the concept's layout, repeated ----------

def tube(d, a, b, width=TUBE_WIDTH):
    """A pressurised walkway like the concept's, wide enough to walk two abreast."""
    d.line((a, b), fill=INK, width=width + 4)
    d.line((a, b), fill=(150, 156, 166), width=width)
    n = int(math.dist(a, b) // 8)
    half = width // 2 - 1
    for i in range(1, n):
        x = a[0] + (b[0] - a[0]) * i / n
        y = a[1] + (b[1] - a[1]) * i / n
        if abs(b[0] - a[0]) > abs(b[1] - a[1]):
            d.line((x, y - half, x, y + half), fill=(110, 116, 126))
        else:
            d.line((x - half, y, x + half, y), fill=(110, 116, 126))


def layout():
    """The ground picture, the dome mask and the standing things: (image, centre x, bottom, name).
    The placement repeats the concept's main() call for call, so the random choices match."""
    c.W = OUT_W  # the concept's ground fills the canvas size it is given
    img = Image.new("RGBA", (OUT_W, OUT_H), c.rgba(c.SPACE))
    dmask = c.ground(img)
    d = ImageDraw.Draw(img)
    for cx, cy, rx, ry, seed in PADS:
        c.pad(img, cx, cy, rx, ry, seed)
    for a, b in TUBES:
        tube(d, a, b)

    blocked = c.way_mask()
    ImageDraw.Draw(blocked).bitmap((0, 0), Image.eval(dmask, lambda v: 255 - v), fill=255)
    placed = []

    def put(im, x, bottom, name, solid=True):
        placed.append((im, x, bottom, name))
        if solid:
            c.take(blocked, c.footprint(x, bottom, im.width))

    rng = random.Random(21)
    ImageDraw.Draw(blocked).rectangle((680, 520, 1040, 770), fill=255)
    ImageDraw.Draw(blocked).rectangle((846, 200, 968, 380), fill=255)
    put(c.hulk(), 860, 680, "hulk")
    put(c.wreck(61, 150, 58), 970, 584, "hull")
    put(c.wreck(62, 140, 56), 850, 560, "hull")
    put(c.tower(), 900, 330, "tower")
    put(c.bar(), 470, 444, "hull")
    put(c.workshop(), 300, 444, "house")
    put(c.pump_house(), 470, 710, "house")
    put(c.tank(18, 46, (120, 140, 150), "O2"), 400, 720, "tank")
    put(c.tank(16, 40, (120, 140, 150)), 340, 700, "tank")
    put(c.tank(20, 40, (176, 146, 70), "GORIVO"), 1010, 424, "tank")
    put(c.tank(14, 34, (176, 146, 70)), 1050, 410, "tank")
    put(c.gantry_crane(), 720, 690, "crane")
    for seed, (x, y) in enumerate(((1000, 640), (950, 516), (760, 560), (1040, 520))):
        put(c.scrap_pile(seed + 40, rng.randint(50, 70), rng.randint(24, 34)), x, y, "scrap")
    put(c.bunk_hull(rng), 700, 770, "hull")
    put(c.bunk_hull(rng), 560, 640, "hull")
    put(c.bunk_hull(rng), 600, 740, "hull")
    for k, (x, y) in enumerate(((556, 486), (650, 488), (560, 552), (650, 556))):
        put(c.stall(((176, 90, 80), (70, 120, 118), (176, 146, 70), (110, 90, 150))[k], rng), x, y, "stall")
    for gate, (x, y) in c.AIRLOCKS.items():
        put(c.airlock_gate(gate in ("west", "east")), x, y + (6 if gate != "north" else 2), "gate", solid=False)

    tries = 0
    while tries < 9000:
        tries += 1
        x = rng.randint(250, 1080)
        y = rng.randint(190, 790)
        if not dmask.getpixel((x, y)):
            continue
        stack = c.container_stack(rng)
        box = c.footprint(x, y, stack.width - 16)
        if c.free(blocked, box) and all(dmask.getpixel((px, py)) for px, py in ((box[0], box[1]), (box[2], box[1]), (box[0], box[3]), (box[2], box[3]))):
            put(stack, x, y, "house")

    for _ in range(140):
        x, y = rng.randint(240, 1090), rng.randint(180, 790)
        if not dmask.getpixel((x, y)):
            continue
        prop = rng.choice((c.crate_pile, c.barrels, lambda r: c.lamp()))(rng)
        box = c.footprint(x, y, prop.width)
        box = (box[0], y - 10, box[2], y)
        if c.free(blocked, box):
            put(prop, x, y, "prop")

    lasta = c.sprite("otpornik/lasta.png", .75)
    placed.append((lasta, LASTA_CENTRE_BOTTOM[0], LASTA_CENTRE_BOTTOM[1], "lasta"))
    placed.append((cables(), None, None, "cables"))
    return img, dmask, placed


def cables():
    """The power cables strung over the quay between stacks, as on the sheet, in one picture."""
    img = Image.new("RGBA", (OUT_W, OUT_H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cable_rng = random.Random(8)
    for x0 in range(330, 1040, 70):
        x1 = x0 + cable_rng.randint(40, 70)
        y0, y1 = cable_rng.randint(420, 440), cable_rng.randint(420, 440)
        mid = ((x0 + x1) / 2, max(y0, y1) + 10)
        d.line([(x0, y0), mid, (x1, y1)], fill=(40, 36, 44), width=1, joint="curve")
    return img


def sprites_from(placed):
    """(bottom, image, left, name) for each standing thing, cropped to what is drawn."""
    out = []
    for im, x, bottom, name in placed:
        if name == "cables":
            box = im.getbbox()
            out.append((box[3], im.crop(box), box[0], name))
            continue
        left, top = int(x - im.width / 2), int(bottom - im.height)
        box = im.getbbox()
        if box is None:
            continue
        piece = im.crop((box[0], box[1], box[2], box[3]))
        out.append((top + box[3], piece, left + box[0], name))
    return out


DEPTH = {"hull": 18, "hulk": 18, "house": 16, "tank": 12, "stall": 10, "scrap": 12, "tower": 8, "prop": 8}


def footprints(bottom, spr, x, name):
    """The ground a standing thing covers, blocked for walking (map rectangles)."""
    if name in ("gate", "cables"):
        return []
    if name == "lasta":
        return [LASTA_BLOCK]
    if name == "crane":  # only the two legs: the scrap lane runs under the beam
        return [(x + 2, bottom - 8, x + 10, bottom - 1), (x + 58, bottom - 8, x + 68, bottom - 1)]
    rows = min(DEPTH[name], max(4, spr.height // 2))
    low = spr.crop((0, spr.height - rows, spr.width, spr.height)).getbbox()
    if low is None:
        return []
    return [(x + low[0], bottom - rows + low[1], x + low[2] - 1, bottom - 1)]


def walk_mask(dmask, sprites):
    """255 where people can walk outside."""
    mask = Image.new("L", (OUT_W, OUT_H), 0)
    mask.paste(dmask, (0, 0))
    md = ImageDraw.Draw(mask)
    dome = c.sblob(c.DOME["cx"], c.DOME["cy"], c.DOME["rx"], c.DOME["ry"], c.DOME["seed"], amp=.03)
    md.line(dome + dome[:1], fill=0, width=WALL_WIDTH)
    for cx, cy, rx, ry, _seed in PADS:
        md.ellipse((cx - rx + 3, cy - ry + 3, cx + rx - 3, cy + ry - 3), fill=255)
    for a, b in TUBES:
        md.line((a, b), fill=255, width=TUBE_WALK_WIDTH)
    for a, b in PASSAGES:
        md.line((a, b), fill=255, width=PASSAGE_WIDTH)
    for a, b in PAD_LINKS:
        md.line((a, b), fill=255, width=PAD_LINK_WIDTH)
    for bottom, spr, x, name in sprites:
        for rect in footprints(bottom, spr, x, name):
            md.rectangle(rect, fill=0)
    for block in (SOKOLI_BLOCK, REPUBLIC_BLOCK):
        md.rectangle(block, fill=0)
    return mask, dome


# ---------- the interiors ----------

WOOD = (132, 96, 66)
WOOD_D = (96, 66, 46)
WOOD_L = (160, 122, 84)
STEEL = (150, 154, 166)
STEEL_D = (100, 104, 116)
IRON = (60, 60, 70)
CREAM = (236, 228, 206)
OLIVE = (96, 120, 86)
GREY = (120, 124, 128)


def hulk_room():
    """The inside of the old ferry: a long steel hold, bow to the west, the stern bulkhead welded
    shut. Rows of mattresses and blankets on the deck for the children, the guards' crate table
    with cards and a lantern, the water drum, the porridge pot and bowls, the slop bucket behind
    a curtain, a ladder up the back wall to the roof hatch, the jammed cargo door in the front
    wall, boarded portholes, chalk drawings and a line of drying smocks."""
    w, h = 156, 96
    img = Image.new("RGBA", (w, h), INK + (255,))
    d = ImageDraw.Draw(img)
    rng = random.Random(14)
    # deck plates
    for y in range(24, 90, 10):
        off = rng.randint(0, 10)
        for x in range(-20 + off, w, 22):
            col = rng.choice(((112, 108, 100), (104, 100, 94), (118, 112, 102)))
            if rng.random() < .1:
                col = (126, 92, 70)
            d.rectangle((x, y, x + 21, y + 9), fill=col, outline=c.shade(col, -12))
            d.point((x + 2, y + 2), fill=c.shade(col, 18))
    # back wall of the hull, with ribs
    wall = (122, 114, 100)
    d.rectangle((0, 0, w - 1, 23), fill=wall)
    d.line((0, 1, w - 1, 1), fill=c.shade(wall, 20))
    d.line((0, 22, w - 1, 22), fill=c.shade(wall, -40))
    for x in range(10, w, 14):
        d.line((x, 2, x, 21), fill=c.shade(wall, -22), width=2)
        for y in (5, 12, 19):
            d.point((x + 2, y), fill=c.shade(wall, 22))
    for x, y, rw in ((92, 4, 10), (30, 14, 8), (130, 15, 12)):  # rust runs and patches
        d.rectangle((x, y, x + rw, y + 4), fill=c.RUST, outline=INK)
    # boarded portholes, one board slipped so a slit of light shows
    for i, x in enumerate(range(44, 148, 18)):
        d.ellipse((x, 4, x + 9, 13), fill=(70, 60, 56), outline=INK)
        d.line((x - 1, 7, x + 10, 7), fill=(150, 110, 70), width=2)
        d.line((x - 1, 11, x + 10, 10), fill=(136, 98, 62), width=2)
        d.point((x, 7), fill=(200, 200, 200))
        d.point((x + 9, 7), fill=(200, 200, 200))
        if i == 3:
            d.line((x + 2, 9, x + 7, 9), fill=c.LIGHT)
    # chalk drawings low on the wall above the mattresses: a house, a sun, a stick family, tally marks
    chalk = (226, 222, 210)
    d.rectangle((100, 16, 106, 20), outline=chalk)
    d.line((99, 16, 103, 13, 107, 16), fill=chalk)
    d.ellipse((112, 14, 116, 18), outline=chalk)
    for x in (122, 126, 129):
        d.point((x, 15), fill=chalk)
        d.line((x, 16, x, 19), fill=chalk)
    for x in range(136, 150, 2):
        d.line((x, 15, x, 19), fill=chalk)
    d.line((136, 17, 149, 16), fill=chalk)
    # a line of drying smocks along the wall
    d.line((40, 3, 92, 3), fill=(200, 200, 190))
    for x in range(44, 88, 9):
        d.rectangle((x, 4, x + 5, 9), fill=OLIVE if (x // 9) % 2 else GREY, outline=INK)
    # the bow: the hull narrows to the west
    d.polygon([(0, 24), (16, 24), (4, 56), (16, 95), (0, 95)], fill=c.shade(wall, -30))
    d.line([(16, 24), (4, 56), (16, 95)], fill=INK, width=2)
    # the stern bulkhead, welded shut
    d.rectangle((w - 6, 24, w - 1, 95), fill=c.shade(wall, -24))
    d.line((w - 6, 24, w - 6, 95), fill=INK, width=2)
    d.rectangle((w - 12, 40, w - 5, 60), fill=IRON, outline=INK)
    for y in range(41, 60, 3):
        d.point((w - 12, y), fill=(240, 190, 90))
    # front wall with the jammed cargo door: knocked crooked, a chain across, a padlock
    d.rectangle((0, 88, w - 1, 95), fill=c.shade(wall, -36))
    d.line((0, 88, w - 1, 88), fill=INK)
    d.polygon([(68, 86), (86, 87), (86, 95), (68, 95)], fill=(52, 46, 52), outline=INK)
    d.line((70, 88, 84, 94), fill=(90, 86, 92))
    d.line((66, 90, 88, 89), fill=(170, 170, 176), width=1)
    for x in range(67, 88, 3):
        d.point((x, 90), fill=(110, 110, 120))
    d.rectangle((76, 90, 79, 93), fill=c.GOLD, outline=INK)
    # the ladder up the back wall to the roof hatch, a little light round the hatch
    d.rectangle((20, 0, 34, 3), fill=(70, 66, 70), outline=INK)
    d.line((21, 1, 33, 1), fill=c.LIGHT)
    for x in (22, 31):
        d.line((x, 3, x, 30), fill=(70, 70, 78), width=2)
    for y in range(6, 30, 4):
        d.line((22, y, 31, y), fill=(150, 150, 160))
    # mattresses and blankets in rows on the deck, a pillow at the wall end of each
    blankets = [(150, 86, 56), (70, 86, 120), (96, 120, 86), (176, 146, 70), (120, 124, 128), (150, 70, 64), (110, 90, 150)]
    for row, y in enumerate((30, 44, 58, 72)):
        for col, x in enumerate(range(92, 146, 14)):
            d.rectangle((x, y, x + 12, y + 10), fill=(196, 184, 156), outline=INK)
            d.rectangle((x + 1, y + 1, x + 4, y + 4), fill=(226, 220, 204))
            b = blankets[(row * 3 + col * 2) % len(blankets)]
            if (row + col) % 3:
                d.polygon([(x + 3, y + 3), (x + 12, y + 2), (x + 12, y + 10), (x + 2, y + 10)], fill=b, outline=INK)
                d.line((x + 4, y + 6, x + 11, y + 6), fill=c.shade(b, -24))
            else:
                d.rectangle((x + 6, y + 6, x + 11, y + 9), fill=b, outline=INK)  # a blanket kicked down
    # a rag doll on one mattress, bowls left on others
    d.rectangle((123, 47, 126, 52), fill=(200, 120, 110), outline=INK)
    d.point((124, 46), fill=(220, 180, 140))
    for x, y in ((104, 42), (132, 56), (96, 84), (118, 84), (146, 70)):
        d.ellipse((x, y, x + 4, y + 2), fill=(214, 206, 190), outline=INK)
    # two bed rolls by the bow for the smallest ones
    for y in (40, 62):
        d.rectangle((14, y, 26, y + 6), fill=(150, 86, 56), outline=INK)
        d.ellipse((24, y, 30, y + 6), fill=(120, 70, 46), outline=INK)
    # the slop bucket behind a hanging blanket in the bow corner
    d.line((12, 72, 32, 72), fill=(90, 86, 80))
    d.rectangle((14, 73, 30, 82), fill=(110, 90, 150))
    d.line((14, 82, 30, 82), fill=INK)
    d.rectangle((22, 80, 29, 87), fill=STEEL_D, outline=INK)
    # the guards' corner: an upturned crate for a table, cards, a lantern, two stools, a spear on the wall
    d.rectangle((40, 28, 56, 38), fill=WOOD, outline=INK)
    d.line((41, 33, 55, 33), fill=WOOD_D)
    d.rectangle((43, 30, 46, 32), fill=CREAM)
    d.rectangle((49, 31, 52, 33), fill=(220, 90, 90))
    d.rectangle((53, 28, 55, 31), fill=c.LIGHT, outline=INK)
    for x, y in ((36, 32), (58, 34)):
        d.rectangle((x, y, x + 3, y + 3), fill=WOOD_D, outline=INK)
    d.line((60, 4, 62, 22), fill=(120, 90, 60), width=1)
    d.polygon([(59, 2), (61, 0), (62, 4)], fill=(200, 204, 210))
    # the water drum, the porridge pot on a camp ring, a stack of bowls and a ladle
    d.rectangle((64, 22, 74, 34), fill=(70, 86, 120), outline=INK)
    d.ellipse((64, 20, 74, 25), fill=(96, 116, 150), outline=INK)
    d.ellipse((78, 26, 90, 34), fill=IRON, outline=INK)
    d.ellipse((80, 26, 88, 30), fill=(214, 200, 160))
    d.line((86, 27, 91, 23), fill=STEEL, width=1)
    for k in range(4):
        d.ellipse((66, 36 - k, 72, 38 - k), fill=(214, 206, 190), outline=INK)
    # a coil of rope and a dropped mitten in the open floor
    d.ellipse((58, 74, 66, 80), outline=(170, 140, 90), width=2)
    d.rectangle((46, 64, 48, 66), fill=(176, 90, 80))
    blocked = [(36, 26, 60, 39), (62, 18, 92, 39), (12, 72, 31, 88), (w - 14, 38, w, 62)]
    walk = [("poly", [(18, 26), (148, 26), (148, 86), (18, 86), (8, 56)])]
    return img, walk, blocked


def cab_room():
    """The owner's crane cab: a cramped steel box painted yellow inside. A window over the dock,
    the monitor wall with the camera pictures (one shows the east berth), the desk under it with
    the rent book open, a stove with a kettle, a cot, shelves of files and bottles, a coat on a
    hook and a calendar with the days crossed off."""
    w, h = 124, 76
    img = Image.new("RGBA", (w, h), INK + (255,))
    d = ImageDraw.Draw(img)
    for y in range(22, 72, 5):  # floor planks
        d.rectangle((0, y, w - 1, y + 4), fill=WOOD if (y // 5) % 2 else c.shade(WOOD, -8))
        for x in range((y * 7) % 23, w, 23):
            d.line((x, y, x, y + 4), fill=WOOD_D)
    d.rectangle((40, 40, 88, 60), fill=(150, 70, 64), outline=INK)  # a worn rug
    d.rectangle((43, 43, 85, 57), outline=(200, 160, 90))
    d.rectangle((60, 54, 70, 60), fill=(120, 56, 50))
    wall = (176, 146, 70)
    d.rectangle((0, 0, w - 1, 21), fill=c.shade(wall, -16))
    d.line((0, 21, w - 1, 21), fill=INK)
    for x in range(0, w, 12):
        d.line((x, 0, x, 20), fill=c.shade(wall, -30))
    # the window over the dock: space, the dome's rim, lit stacks, the boom
    d.rectangle((4, 3, 36, 17), fill=(30, 28, 50), outline=INK)
    for p in ((8, 5), (20, 6), (30, 4), (14, 8)):
        d.point(p, fill=c.STAR)
    d.line((5, 12, 35, 10), fill=c.GLASS)
    for x in range(7, 34, 5):
        d.point((x, 14 - (x % 3)), fill=c.LIGHT)
    d.line((20, 9, 35, 7), fill=wall, width=2)
    d.line((20, 3, 20, 17), fill=INK)
    # the monitor wall: six camera pictures in two rows, cables hanging down
    screens = [(44, 2), (62, 2), (80, 2), (44, 11), (62, 11), (80, 11)]
    for i, (x, y) in enumerate(screens):
        d.rectangle((x, y, x + 16, y + 8), fill=(30, 34, 40), outline=INK)
        d.rectangle((x + 1, y + 1, x + 15, y + 7), fill=(64, 92, 84))
        if i == 2:  # the east berth with the Republic ship's outline
            d.ellipse((x + 3, y + 3, x + 13, y + 7), outline=(150, 190, 170))
            d.line((x + 4, y + 4, x + 12, y + 4), fill=(236, 196, 90))
        elif i == 4:  # the scrapyard: three hulls
            for k in range(3):
                d.line((x + 2 + k * 5, y + 5, x + 5 + k * 5, y + 5), fill=(170, 200, 180))
        else:  # the quay and stacks
            d.line((x + 1, y + 5, x + 15, y + 4), fill=(140, 170, 150))
            d.rectangle((x + 3 + i, y + 2, x + 6 + i, y + 3), fill=(110, 140, 120))
        d.point((x + 14, y + 2), fill=(240, 70, 60))
    d.line((52, 20, 54, 24), fill=IRON)
    d.line((90, 20, 88, 24), fill=IRON)
    # the desk under the monitors: the rent book, a mug, a radio, papers, keys
    d.rectangle((42, 22, 98, 32), fill=WOOD_L, outline=INK)
    d.line((43, 30, 97, 30), fill=WOOD_D)
    d.rectangle((50, 24, 64, 30), fill=CREAM, outline=INK)
    d.line((57, 24, 57, 30), fill=INK)
    for y in (26, 28):
        d.line((51, y, 55, y), fill=(120, 110, 100))
        d.line((59, y, 63, y), fill=(120, 110, 100))
    d.point((61, 28), fill=c.GOLD)
    d.rectangle((68, 24, 71, 27), fill=(220, 220, 220), outline=INK)
    d.rectangle((78, 23, 88, 28), fill=IRON, outline=INK)
    d.point((80, 25), fill=(90, 220, 90))
    d.line((86, 23, 88, 19), fill=IRON)
    d.rectangle((90, 25, 95, 29), fill=CREAM)
    d.point((73, 29), fill=c.GOLD)
    d.point((74, 29), fill=c.GOLD)
    d.rectangle((66, 34, 74, 40), fill=WOOD_D, outline=INK)  # the chair
    # the stove, its pipe through the roof, a kettle, a coal bucket, the glow on the floor
    d.rectangle((102, 2, 106, 14), fill=IRON, outline=INK)
    d.rectangle((100, 14, 120, 32), fill=IRON, outline=INK)
    d.rectangle((104, 22, 116, 30), fill=(40, 34, 40), outline=INK)
    d.rectangle((106, 24, 114, 28), fill=(240, 140, 60))
    d.ellipse((110, 10, 117, 15), fill=STEEL, outline=INK)
    d.rectangle((112, 34, 118, 40), fill=(50, 46, 52), outline=INK)
    d.point((114, 34), fill=(30, 30, 30))
    # the cot with a blanket and boots under it
    d.rectangle((4, 44, 32, 62), fill=(84, 88, 70), outline=INK)
    d.rectangle((5, 45, 11, 61), fill=(226, 220, 204))
    d.polygon([(12, 45), (31, 45), (31, 61), (14, 61)], fill=(110, 90, 150), outline=INK)
    d.rectangle((6, 63, 10, 66), fill=(60, 44, 40))
    d.rectangle((12, 63, 16, 66), fill=(60, 44, 40))
    # shelves of files and bottles, a crate of spare parts
    d.rectangle((102, 42, 120, 64), fill=WOOD_D, outline=INK)
    for y in (48, 56):
        d.line((103, y, 119, y), fill=INK)
    for k, x in enumerate(range(104, 118, 3)):
        d.rectangle((x, 43, x + 2, 47), fill=((176, 90, 80), CREAM, (70, 86, 120), (96, 120, 86), CREAM)[k])
    for x in (104, 109, 114):
        d.rectangle((x, 50, x + 2, 55), fill=(96, 140, 90), outline=INK)
    d.rectangle((105, 58, 117, 63), fill=CREAM, outline=INK)
    d.rectangle((34, 60, 44, 68), fill=WOOD, outline=INK)
    d.line((35, 64, 43, 64), fill=WOOD_D)
    # a coat on a hook, the calendar, papers on the floor, a bottle on its side
    d.rectangle((38, 4, 41, 16), fill=(70, 66, 70), outline=INK)
    d.rectangle((96, 4, 100, 10), fill=CREAM, outline=INK)
    d.line((97, 6, 99, 8), fill=(200, 50, 50))
    for x, y in ((80, 46), (92, 62), (28, 30)):
        d.rectangle((x, y, x + 4, y + 3), fill=CREAM)
    d.rectangle((86, 38, 92, 40), fill=(96, 140, 90), outline=INK)
    # the door down to the tower stair, in the front wall
    d.rectangle((0, 71, w - 1, h - 1), fill=c.shade(wall, -36))
    d.rectangle((54, 69, 68, h - 1), fill=STEEL_D, outline=INK)
    d.point((65, 72), fill=c.GOLD)
    blocked = [(40, 20, 100, 33), (98, 10, 121, 41), (2, 42, 33, 63), (100, 40, 121, 65), (32, 58, 45, 69)]
    walk = [(3, 22, 120, 70)]
    return img, walk, blocked


# The interiors: what draws each (at 1x), its slot (column, row) below the outside, and its
# points, all at 1x from the area's top left. The first point is where the area's flood starts.
KID_SEATS = [(x, y) for y in (34, 48, 62, 76) for x in (96, 104, 112, 120, 128, 136)]
AREAS = {
    "hulk": dict(draw=hulk_room, slot=(0, 0),
                 points={"hulk_hatch_at": (30, 38), "hulk_hatch": (26, 30), "hulk_cargo": (77, 87), "hulk_kids": (118, 56),
                         "hulk_guard_0": (48, 46), "hulk_guard_1": (68, 62),
                         **{f"hulk_kid_{i:02d}": p for i, p in enumerate(KID_SEATS)}}),
    "cab": dict(draw=cab_room, slot=(1, 0),
                points={"cab_exit_at": (61, 62), "cab_exit": (61, 70), "rent_book": (57, 34), "monitor": (84, 34)}),
}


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
        if box[0] == "poly":
            d.polygon(box[1], fill=255)
        else:
            d.rectangle(box, fill=255)
    for box in info["blocked"]:
        d.rectangle(box, fill=0)
    return mask


# ---------- the children ----------

def kids():
    """Eight children in KinderYouth smocks (plain olive or grey), from the player sprite with a
    shorter body, as in the breach mockup; different hair and a small mark each."""
    olive, grey, trousers = (96, 120, 86), (120, 124, 128), (70, 66, 60)
    looks = [((60, 40, 30), olive, None), ((196, 160, 90), grey, None), ((30, 26, 30), olive, "plaster"),
             ((176, 96, 50), grey, "freckles"), ((120, 84, 56), olive, "braid"), ((220, 206, 170), grey, "cap"),
             ((44, 34, 30), grey, "patch"), ((150, 120, 80), olive, "braid")]
    out = []
    for hair, smock, extra in looks:
        k = mock.kid(hair, smock, trousers)
        d = ImageDraw.Draw(k)
        if extra == "plaster":
            d.rectangle((9, 6, 10, 6), fill=(236, 220, 190))
        elif extra == "freckles":
            d.point((6, 8), fill=(170, 110, 80))
            d.point((10, 8), fill=(170, 110, 80))
        elif extra == "braid":  # a bun on top, tied with a red rag
            d.rectangle((6, 0, 9, 1), fill=hair)
            d.point((8, 2), fill=(176, 70, 60))
        elif extra == "cap":
            d.rectangle((4, 1, 12, 3), fill=grey)
            d.line((4, 3, 13, 3), fill=INK)
        elif extra == "patch":
            d.rectangle((6, 12, 8, 13), fill=(150, 86, 56))
        out.append(k)
    return out


# ---------- build ----------

def dist(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])


def main():
    debug = "--debug" in sys.argv
    ASSETS.mkdir(parents=True, exist_ok=True)
    for old in ASSETS.glob("sprite_*.png"):
        old.unlink()
    for i, k in enumerate(kids()):
        k.save(ASSETS / f"kid_{i}.png")

    ground, dmask, placed = layout()
    sprites = sorted(sprites_from(placed), key=lambda s: s[0])
    walk_out, dome = walk_mask(dmask, sprites)
    for name, info in AREAS.items():
        info["image"], info["walk"], info["blocked"] = info["draw"]()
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

    def flood(start, grid=None, window=None):
        grid = grid or walk
        seen = {start}
        todo = deque([start])
        while todo:
            x, y = todo.popleft()
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if (nx, ny) not in seen and 0 <= nx < W and 0 <= ny < H and grid[ny][nx]:
                    if window and not (window[0] <= nx <= window[2] and window[1] <= ny <= window[3]):
                        continue
                    seen.add((nx, ny))
                    todo.append((nx, ny))
        return seen

    def steps(a, b, grid):
        """The length of the shortest walk from cell a to cell b, in cells, or None."""
        seen = {a: 0}
        todo = deque([a])
        while todo:
            x, y = todo.popleft()
            if (x, y) == b:
                return seen[b]
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if (nx, ny) not in seen and 0 <= nx < W and 0 <= ny < H and grid[ny][nx]:
                    seen[(nx, ny)] = seen[(x, y)] + 1
                    todo.append((nx, ny))
        return None

    def cell_of(p):
        return (int(p[0]) // CELL, int(p[1]) // CELL)

    markers = []
    problems = []

    def marker(name, x, y):
        markers.append(dict(id=0, name=name, type="marker", point=True, x=x, y=y, width=0, height=0, visible=True))

    # The breach: the point of the dome wall just south of the quay's west end, and a place to
    # stand just inside it, 22 px toward the dome's middle.
    breach = min((p for p in dome if p[1] > 492 and p[0] < 300), key=lambda p: dist(p, (226, 512)))
    breach = (round(breach[0]), round(breach[1]))
    toward = (c.DOME["cx"] - breach[0], c.DOME["cy"] - breach[1])
    n = math.hypot(*toward)
    plug = (round(breach[0] + toward[0] / n * 22), round(breach[1] + toward[1] / n * 22))
    outside_points = dict(OUTSIDE_POINTS)
    outside_points["breach_plug"] = plug

    def region(name, points, origin, scale):
        first = next(iter(points.values()))
        start = cell_of((origin[0] + first[0] * scale, origin[1] + first[1] * scale))
        if not walk[start[1]][start[0]]:
            raise AssertionError(f"{name}: the first point {first} is blocked")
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
                if distance > 26 and pname not in FREE_POINTS:
                    problems.append(f"{pname} is {distance:.0f}px from the nearest place to stand (the reach is 31)")
                marker(pname, round(x), round(y))
        return reached

    counts = {"outside": len(region("outside", outside_points, (0, 0), 1))}
    for name, info in AREAS.items():
        counts[name] = len(region(name, info["points"], info["origin"], SCALE))
        marker(f"{name}_rect_origin", *info["origin"])
        marker(f"{name}_rect_end", *info["rect"][2:])
    marker("sokoli_ship_at", *SOKOLI_AT)
    marker("republic_ship_at", *REPUBLIC_AT)
    marker("breach_at", *breach)
    for i, (at, look) in enumerate(CAMERAS):
        marker(f"cam_{i}", *at)
        marker(f"cam_{i}_look", *look)
    named = {m["name"]: (m["x"], m["y"]) for m in markers}
    for m in markers:
        if m["name"].endswith("_at") and m["name"] not in ("sokoli_ship_at", "republic_ship_at", "breach_at") \
                and not walk[int(m["y"]) // CELL][int(m["x"]) // CELL]:
            problems.append(f"{m['name']} is on a blocked cell")

    # Ways k cells wide: a k x k block of open cells is a place for a body (k = 2 is 16 px,
    # k = 3 is 24 px), and blocks that overlap are joined.
    def wide_grid(grid, k):
        return [[row + k <= H and col + k <= W and all(grid[row + i][col + j] for i in range(k) for j in range(k))
                 for col in range(W)] for row in range(H)]

    def wide_start(wgrid, p, k):
        col, row = cell_of(p)
        for dc in range(0, -k, -1):
            for dr in range(0, -k, -1):
                if 0 <= row + dr < H and 0 <= col + dc < W and wgrid[row + dr][col + dc]:
                    return (col + dc, row + dr)
        return None

    def reaches(grid, k, a, b):
        wg = wide_grid(grid, k)
        sa, sb = wide_start(wg, named[a], k), wide_start(wg, named[b], k)
        return sa is not None and sb is not None and sb in flood(sa, wg)

    wide = wide_grid(walk, 2)
    start = wide_start(wide, named["arrival"], 2)
    reach = flood(start, wide) if start else set()
    if start is None:
        problems.append("the arrival is in a passage narrower than 16 px")
    for target in WIDE_TARGETS:
        cell = wide_start(wide, named[target], 2)
        if cell is None or cell not in reach:
            problems.append(f"{target} cannot be reached from the arrival by a way 16 px wide")
    for name, info in AREAS.items():
        first = next(iter(info["points"]))
        room_start = wide_start(wide, named[first], 2)
        room_reach = flood(room_start, wide) if room_start else set()
        for pname in info["points"]:
            if pname.endswith("_at") or pname.startswith("hulk_guard"):
                cell = wide_start(wide, named[pname], 2)
                if cell is None or cell not in room_reach:
                    problems.append(f"{pname} cannot be reached in {name} by a way 16 px wide")
    wider = wide_grid(walk, 3)
    wider_start = wide_start(wider, named["airlock_west"], 3)
    wider_reach = flood(wider_start, wider) if wider_start else set()
    for target in WIDER_TARGETS:
        cell = wide_start(wider, named[target], 3)
        if cell is None or cell not in wider_reach:
            problems.append(f"{target} cannot be reached from the west airlock by a way 24 px wide")

    # Blockers: a band two cells thick across the way, running out to the buildings on both
    # sides. Each must cut its way where it lies: with it in place the two sides do not meet
    # inside a window 64 px round it.
    blockers = {}
    for name, (bx, by), across in BLOCKERS:
        col, row = cell_of((bx, by))
        if not walk[row][col]:
            raise AssertionError(f"blocker {name}: its centre {(bx, by)} is on a blocked cell")
        cells = []
        if across == "rows":
            lines = [(row + k, col) for k in (0, 1)]
            for r, c0 in lines:
                for step in (-1, 1):
                    cc = c0 if step == 1 else c0 - 1
                    while 0 < cc < W - 1 and walk[r][cc] and abs(cc - c0) < 20:
                        cells.append((cc, r))
                        cc += step
        else:
            lines = [(col + k, row) for k in (0, 1)]
            for cc, r0 in lines:
                for step in (-1, 1):
                    r = r0 if step == 1 else r0 - 1
                    while 0 < r < OUT_H // CELL - 1 and walk[r][cc] and abs(r - r0) < 20:
                        cells.append((cc, r))
                        r += step
        cells = sorted(set(cells))
        xs, ys = [p[0] for p in cells], [p[1] for p in cells]
        art = [min(xs) * CELL, min(ys) * CELL, (max(xs) - min(xs) + 1) * CELL, (max(ys) - min(ys) + 1) * CELL]
        blockers[name] = {"cells": [list(p) for p in cells], "art": art}
        grid = [r[:] for r in walk]
        for cx, cy in cells:
            grid[cy][cx] = False
        # The cells just before and after the band, where the way crosses it.
        if across == "rows":
            side_a, side_b = (col, row - 1), (col, row + 2)
        else:
            side_a, side_b = (col - 1, row), (col + 2, row)
        window = (min(xs) - 3, min(ys) - 3, max(xs) + 3, max(ys) + 3)
        if not (walk[side_a[1]][side_a[0]] and walk[side_b[1]][side_b[0]]):
            problems.append(f"blocker {name}: the cells either side of it are not open")
        elif side_b in flood(side_a, grid, window):
            problems.append(f"blocker {name} does not cut its way")
        else:
            detour = steps(side_a, side_b, grid)
            print(f"  blocker {name}: {len(cells)} cells, art {art}, "
                  + ("the two sides are no longer joined" if detour is None else f"the way round is {detour * CELL} px"))
    shut = [r[:] for r in walk]
    for name in ("quay_east", "north_alley", "south_alley"):
        for cx, cy in blockers[name]["cells"]:
            shut[cy][cx] = False
    for a, b in (("cp_scrapyard", "square"), ("square", "airlock_west")):
        if not reaches(shut, 2, a, b):
            problems.append(f"with quay_east, north_alley and south_alley shut, {a} cannot reach {b}")

    # The districts for the exploration mask (outside ones do not overlap), and each interior.
    regions = {
        "lasta_berth": {"name": "Lasta berth", "rect": [0, 360, 250, 200]},
        "sokoli_berth": {"name": "Sokoli berth", "rect": [480, 0, 320, 140]},
        "west_stacks": {"name": "West stacks", "rect": [250, 140, 240, 300]},
        "north_alley": {"name": "North alley", "rect": [490, 140, 200, 300]},
        "crane_cab": {"name": "Crane cab and fuel", "rect": [690, 140, 420, 300]},
        "quay_west": {"name": "West quay", "rect": [250, 440, 250, 100]},
        "market": {"name": "Market square", "rect": [500, 440, 180, 140]},
        "quay_east": {"name": "East quay", "rect": [680, 440, 430, 80]},
        "east_berth": {"name": "East berth", "rect": [1110, 340, 234, 200]},
        "south_alley": {"name": "Air plant and south alley", "rect": [250, 540, 250, 260]},
        "bunk_hulls": {"name": "Bunk hulls", "rect": [500, 580, 180, 220]},
        "scrapyard": {"name": "Scrapyard", "rect": [680, 520, 430, 280]},
        "scrap_berth": {"name": "Scrap berth", "rect": [300, 800, 320, 96]},
    }
    for name, info in AREAS.items():
        x0, y0, x1, y1 = info["rect"]
        regions[name] = {"name": {"hulk": "The Hulk", "cab": "Crane cab"}[name], "rect": [x0, y0, x1 - x0, y1 - y0]}
    outside_regions = [r["rect"] for k, r in regions.items() if k not in AREAS]
    for i, a in enumerate(outside_regions):
        for b in outside_regions[i + 1:]:
            if a[0] < b[0] + b[2] and b[0] < a[0] + a[2] and a[1] < b[1] + b[3] and b[1] < a[1] + a[3]:
                problems.append(f"regions {a} and {b} overlap")

    if problems and not debug:
        raise AssertionError("\n".join(problems))
    for p in problems:
        print("WARNING", p)

    wind = [breach[0] - 16, breach[1] - 92, 176, 130]
    (ASSETS / "regions.json").write_text(json.dumps(regions, indent=1) + "\n")
    (ASSETS / "blockers.json").write_text(json.dumps(blockers) + "\n")
    (ASSETS / "breach.json").write_text(json.dumps({"at": list(breach), "plug": list(named["breach_plug"]), "wind": wind}) + "\n")

    objects, tiles, images = [], [], {}

    def gid(name, img):
        if name not in images:
            images[name] = len(images) + 100
            img.save(ASSETS / name)
            tiles.append(dict(id=len(images) - 1, image=f"../assets/art/krpa/{name}", imagewidth=img.width, imageheight=img.height))
        return images[name]

    def obj(name, image_name, img, x, bottom, scale=1):
        objects.append(dict(id=0, name=name, gid=gid(image_name, img), x=x, y=bottom, width=img.width * scale,
                            height=img.height * scale, rotation=0, visible=True))

    for name, info in AREAS.items():
        obj("ground_backdrop", f"area_{name}.png", info["image"], info["origin"][0], info["rect"][3], SCALE)
    for index, (bottom, spr, x, name) in enumerate(sprites):
        if name == "lasta" and bottom > LASTA_SORT:
            below = bottom - LASTA_SORT
            ground.alpha_composite(spr.crop((0, spr.height - below, spr.width, spr.height)), (x, LASTA_SORT))
            spr = spr.crop((0, 0, spr.width, spr.height - below))
            bottom = LASTA_SORT
        obj("krpa_scenery", f"sprite_{index:03d}.png", spr, x, bottom)

    # the ground picture changed above (the Lasta's feet); it goes in last, first in its layer
    obj("ground_backdrop", "ground.png", ground, 0, OUT_H)
    objects.insert(0, objects.pop())
    walls = [0 if walk[y][x] else 1 for y in range(H) for x in range(W)]
    Image.new("RGBA", (CELL, CELL)).save(ASSETS / "collision.png")
    layers = [dict(id=1, name="Background", type="objectgroup", objects=[o for o in objects if o["name"] == "ground_backdrop"], visible=True, opacity=1),
              dict(id=2, name="Walls", type="tilelayer", width=W, height=H, x=0, y=0, opacity=1, visible=True, data=walls),
              dict(id=3, name="Scenery", type="objectgroup", objects=[o for o in objects if o["name"] != "ground_backdrop"], visible=True, opacity=1, draworder="topdown"),
              dict(id=4, name="Markers", type="objectgroup", objects=markers, visible=True, opacity=1)]
    everything = [o for layer in layers if layer["type"] == "objectgroup" for o in layer["objects"]]
    for i, item in enumerate(everything, 1):
        item["id"] = i
    terrain = dict(type="tileset", version="1.10", name="krpa_terrain", tilewidth=CELL, tileheight=CELL, tilecount=1, columns=1,
                   image="../assets/art/krpa/collision.png", imagewidth=CELL, imageheight=CELL, margin=0, spacing=0)
    objectset = dict(type="tileset", version="1.10", name="krpa_objects", tilewidth=MAP_W, tileheight=MAP_H,
                     tilecount=len(tiles), columns=0, tiles=tiles)
    world = dict(type="map", version="1.10", tiledversion="1.11.0", orientation="orthogonal", renderorder="right-down",
                 infinite=False, width=W, height=H, tilewidth=CELL, tileheight=CELL, nextlayerid=5, nextobjectid=len(everything) + 1,
                 layers=layers, tilesets=[dict(firstgid=1, source="krpa_terrain.tsj"), dict(firstgid=100, source="krpa_objects.tsj")])
    for name, data in (("krpa.tmj", world), ("krpa_terrain.tsj", terrain), ("krpa_objects.tsj", objectset)):
        (MAPS / name).write_text(json.dumps(data, indent=2) + "\n")
    print(f"Krpa: {W}x{H} tiles of {CELL} px ({MAP_W}x{MAP_H}), {len(objects)} objects, {sum(walls)} blocked cells, {len(markers)} markers")
    print("  " + ", ".join(f"{k} {v}" for k, v in counts.items()) + " open cells")
    print("  breach", breach, "plug", named["breach_plug"])

    if debug:
        TMP.mkdir(parents=True, exist_ok=True)
        view = Image.new("RGBA", (MAP_W, MAP_H), (0, 0, 0, 255))
        view.alpha_composite(ground)
        for name, info in AREAS.items():
            big = info["image"].resize((info["image"].width * SCALE, info["image"].height * SCALE), Image.NEAREST)
            view.alpha_composite(big, info["origin"])
        ships = [(Image.open(ROOT / "assets/art/rock77/sokoli_ship.png").convert("RGBA"), SOKOLI_AT),
                 (Image.open(ROOT / "assets/art/smokva/kizaru_ship_side.png").convert("RGBA"), REPUBLIC_AT)]
        layered = [(bottom, spr, x) for bottom, spr, x, _n in sprites] + [(at[1], im, at[0]) for im, at in ships]
        for bottom, spr, x in sorted(layered, key=lambda s: s[0]):
            view.alpha_composite(spr, (int(x), int(bottom - spr.height)))
        view.convert("RGB").crop((0, 0, OUT_W, OUT_H)).save(TMP / "krpa_preview.png")
        layer = Image.new("RGBA", view.size, (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        for row in range(H):
            for col in range(W):
                box = (col * CELL, row * CELL, col * CELL + CELL - 1, row * CELL + CELL - 1)
                if not walk[row][col] and (col, row) in owner:
                    ld.rectangle(box, fill=(255, 0, 0, 80))
                elif row < OUT_H // CELL and not any((col - dc, row - dr) in reach for dc in (0, 1) for dr in (0, 1)):
                    ld.rectangle(box, fill=(255, 230, 0, 110))  # open, but not on a way 16 px wide from the arrival
        for name, b in blockers.items():
            for cx, cy in b["cells"]:
                ld.rectangle((cx * CELL, cy * CELL, cx * CELL + CELL - 1, cy * CELL + CELL - 1), fill=(0, 120, 255, 160))
        ld.rectangle((wind[0], wind[1], wind[0] + wind[2], wind[1] + wind[3]), outline=(0, 255, 255, 255))
        for m in markers:
            ld.ellipse((m["x"] - 2, m["y"] - 2, m["x"] + 2, m["y"] + 2), fill=(0, 255, 0, 255))
            if not m["name"].startswith("hulk_kid_"):
                ld.text((m["x"] + 3, m["y"] - 4), m["name"], fill=(255, 255, 255, 255))
        view.alpha_composite(layer)
        view.convert("RGB").crop((0, 0, OUT_W, OUT_H)).save(TMP / "krpa_walk.png")
        for name, info in AREAS.items():
            x0, y0, x1, y1 = info["rect"]
            view.crop((x0 - 16, y0 - 16, x1 + 16, y1 + 16)).convert("RGB").resize(((x1 - x0 + 32) * 2, (y1 - y0 + 32) * 2), Image.NEAREST).save(TMP / f"krpa_{name}.png")


if __name__ == "__main__":
    main()
