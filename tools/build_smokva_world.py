#!/usr/bin/python3
"""Build Smokva, Krešo's bar on a space rock, from the approved concept (create_smokva_concept.py).

The rock with the yard fills the top of the map; the bar's single room lies in open space
below it, and below that the Lasta's control room (the ship's upper floor, used parked and
in flight), her lower floor and her top deck, and the world script moves the player between them through the bar's door. Both
are drawn at half size and shown at 2x. The Lasta is not part of the backdrop: the world
script places her on the pad.

Walking is a 16-pixel grid in the "Walls" tile layer (1 = blocked). Points the world script
needs are in the "Markers" layer.

Writes assets/art/smokva/ and maps/smokva*.
"""
from __future__ import annotations

from collections import deque
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

import create_otpornik_ship_art as ship_art
import create_smokva_concept as concept
import create_hacker_designs as hackers  # the sprites; SmokvaWorld.ROUTINES places them
import create_parrot_concept as parrots
import create_turtle_boarding_concept as boarding  # the Snow Turtles' boarding fight
import kizaru_interior_map as kizaru  # the inside of Dvornik's Istrator ship

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets/art/smokva"
MAPS = ROOT / "maps"
CELL = 16
SCALE = 2
OUT_W, OUT_H = concept.W, concept.H
IN_W, IN_H = concept.IW, concept.IH
# The room, in map pixels. The gap keeps the rock out of the camera's view while the
# player is inside (SmokvaWorld.ROOM_RECT must match).
ROOM_AT = (280, OUT_H * SCALE + 192)
ROOM_RECT = (ROOM_AT[0], ROOM_AT[1], ROOM_AT[0] + IN_W * SCALE, ROOM_AT[1] + IN_H * SCALE)
# The rooms below the rock are centred on the rock's width; the Istrator ship's decks stand to the
# right of all of them (see KZ_AT), so the old areas keep their places and saved positions.
CENTRE_W = OUT_W * SCALE
# The Istrator ship's three decks (kizaru_interior_map), each as wide as the ship's plan.
KZ_W, KZ_H = kizaru.MW * SCALE, kizaru.MH * SCALE
MAP_W = CENTRE_W + 192 + KZ_W
# The Lasta's control room in flight, below the bar with the same gap, centred across the
# map. upper_floor() gives its art and floor plan at half size (SmokvaWorld must match).
FLIGHT_W, FLIGHT_H = 288 * SCALE, 144 * SCALE
FLIGHT_AT = ((CENTRE_W - FLIGHT_W) // 2, ROOM_RECT[3] + 192)
FLIGHT_RECT = (FLIGHT_AT[0], FLIGHT_AT[1], FLIGHT_AT[0] + FLIGHT_W, FLIGHT_AT[1] + FLIGHT_H)
# The Lasta's lower floor (bunks and store), below the control room with the same gap.
LOWER_W, LOWER_H = 192 * SCALE, 112 * SCALE
LOWER_AT = ((CENTRE_W - LOWER_W) // 2, FLIGHT_RECT[3] + 192)
LOWER_RECT = (LOWER_AT[0], LOWER_AT[1], LOWER_AT[0] + LOWER_W, LOWER_AT[1] + LOWER_H)
# The Lasta's top deck, below the lower floor with the same gap, centred across the map.
DECK_W, DECK_H = 288 * SCALE, (112 + ship_art.DECK_DEPTH) * SCALE
DECK_AT = ((CENTRE_W - DECK_W) // 2, LOWER_RECT[3] + 192)
DECK_RECT = (DECK_AT[0], DECK_AT[1], DECK_AT[0] + DECK_W, DECK_AT[1] + DECK_H)
# The boarding arena (the Lasta's top deck with the Snow Turtles' ship hooked alongside), below
# the top deck with the same gap. boarding.arena() gives its art and floor plan at half size.
BOARD_W, BOARD_H = boarding.ARENA_W * SCALE, boarding.ARENA_H * SCALE
BOARD_AT = ((CENTRE_W - BOARD_W) // 2, DECK_RECT[3] + 192)
BOARD_RECT = (BOARD_AT[0], BOARD_AT[1], BOARD_AT[0] + BOARD_W, BOARD_AT[1] + BOARD_H)
# The Istrator ship's decks, main, upper and lower, stacked to the right of the rock and the
# Lasta's floors rather than below them: actors are drawn in front of each other by a z index of
# 100 + their y, and Godot's z index stops at 4096. Each deck starts on the 16-pixel grid, so one
# walking cell is 8x8 pixels of the plan.
KZ_AT = {}
_kz_top = 0
for _deck in kizaru.DECKS:
    KZ_AT[_deck] = (CENTRE_W + 192, _kz_top)
    _kz_top = (_kz_top + KZ_H + 192 + CELL - 1) // CELL * CELL
KZ_RECT = {deck: (x, y, x + KZ_W, y + KZ_H) for deck, (x, y) in KZ_AT.items()}
# A cell on the ship is open when this share of its plan pixels is floor: the doorways are about
# one cell wide, too narrow for the five-point test the other areas use.
KZ_OPEN_SHARE = 0.6
MAP_H = BOARD_RECT[3] + 192
assert _kz_top - 192 <= MAP_H
W, H = MAP_W // CELL, MAP_H // CELL

# Points outside, at half size.
OUTSIDE_POINTS = {
    "arrival": (124, 202), "respawn": (124, 202),
    "lasta": (96, 194), "veki_post": (58, 202),
    "dock_sign": (66, 124), "bridge": (168, 166), "gate": (210, 166),
    "bar_door": (318, 102), "olive": (262, 206), "swing": (318, 180),
    "fig": (226, 222), "lounge": (418, 166),
    "lasta_ramp": (92, 196),  # at the foot of the parked Lasta's ramp
}
# Points in the room, at half size from its top left.
ROOM_POINTS = {
    "room_entry": (102, 122), "room_door": (102, 130),
    "bar": (150, 52), "couch": (36, 40), "jukebox": (116, 26),
    "darts": (56, 116), "table_soccer": (48, 72), "wc_door": (184, 60),
    "photo": (72, 28),
}
# Points in the control room, at half size from its top left (upper_floor()'s coordinates).
FLIGHT_POINTS = {
    "flight_entry": (168, 106),  # first, so the room's flood starts here
    "flight_helm": (198, 72), "flight_davor": (150, 106), "flight_donat": (186, 106),
    # open floor between the ladder and the map table: 16 px to the wall face above, 40+ px
    # on the other sides
    "flight_dummy": (156, 60),
    "flight_ring_0": (106, 48), "flight_ring_1": (204, 46), "flight_ring_2": (28, 120),
    "flight_ring_3": (206, 96), "flight_ring_4": (92, 122),
    "flight_table": (168, 96), "flight_drive": (100, 76), "flight_posters": (124, 44),
    "flight_airlock": (188, 124), "flight_stairs": (124, 100), "flight_ladder": (132, 66),
}
# Points on the lower floor, at half size from its top left (lower_floor()'s coordinates).
LOWER_POINTS = {
    "lower_entry": (124, 68),  # first, so the floor's flood starts here: at the foot of the stairs
    "lower_stairs": (131, 60), "lower_bunk": (90, 58), "lower_store": (40, 72),
    "lower_locker": (76, 76),  # in front of the row of lockers
}
# The top deck's points come from top_deck() as deck_<name>; deck_entry, the party's
# arrival from the hatch, is added here (half size from the deck's top left).
DECK_ENTRY = (140, 60)
# Krešo stands behind the counter, out of reach of the walk grid.
KRESO_AT = (150, 32)


def lobe_inset(cx, cy, rx, ry, seed, inset):
    return [(cx + (x - cx) * inset, cy + (y - cy) * inset) for x, y in concept.lobe(cx, cy, rx, ry, seed)]


def board_open(board, sx, sy):
    """True when (sx, sy), in the arena's half-size pixels, is inside one of its walk shapes
    (rectangles, and the oval of the Turtles' shell roof) and off its furniture."""
    inside = False
    for kind, (x0, y0, x1, y1) in board["walk"]:
        if kind == "oval":
            cx, cy, rx, ry = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2
            inside = inside or ((sx - cx) / rx) ** 2 + ((sy - cy) / ry) ** 2 <= 1.0
        else:
            inside = inside or (x0 <= sx <= x1 and y0 <= sy <= y1)
    return inside and not any(bx0 <= sx <= bx1 and by0 <= sy <= by1 for bx0, by0, bx1, by1 in board["blocked"])


def outside_walk():
    """Open ground outside: both lobes and the bridge, off the walls, the building, the tree,
    the furniture and the booth."""
    mask = Image.new("L", (OUT_W, OUT_H), 0)
    d = ImageDraw.Draw(mask)
    d.polygon(lobe_inset(86, 174, 80, 82, 1, 0.9), fill=255)
    d.polygon(lobe_inset(300, 150, 168, 134, 2, 0.92), fill=255)
    d.rectangle((140, 160, 204, 172), fill=255)  # the bridge and the gate
    # the dry-stone wall round the yard, open at the gate facing the bridge
    yard = [(204, 178), (198, 206), (206, 236), (236, 258), (270, 268), (304, 264), (334, 272), (372, 262),
            (404, 248), (430, 230), (450, 200), (454, 166), (446, 132), (440, 104), (204, 104), (204, 154)]
    d.line(yard, fill=0, width=6)
    d.line([(376, 134), (378, 160)], fill=0, width=6)
    d.line([(378, 186), (384, 216)], fill=0, width=6)
    x0, y0, x1, y1 = concept.BAR_BOX
    d.rectangle((x0 - 2, y0 - 20, x1 + 2, y1 + 1), fill=0)
    for box in ((426, 64, 448, 90), (408, 78, 428, 101), (386, 54, 409, 79), (182, 70, 200, 82),
                (24, 102, 48, 122), (50, 106, 84, 118), (388, 108, 446, 132), (304, 160, 332, 175),
                (300, 246, 366, 266), (268, 252, 296, 260)):
        d.rectangle(box, fill=0)
    d.ellipse((238, 178, 286, 200), fill=0)  # the olive tree's bed
    for i in range(4):
        cx, cy = 220 + i * 25, y1 + 12 + (i % 2) * 6
        d.rectangle((cx - 9, cy - 4, cx + 9, cy + 8), fill=0)
    for i in range(2):
        cx = 330 + i * 26
        d.rectangle((cx - 9, y1 + 10, cx + 9, y1 + 17), fill=0)
    for x in range(x0 - 4, x1 + 5, 32):  # the terrace columns
        d.rectangle((x - 2, y1 + 31, x + 2, y1 + 37), fill=0)
    for cx, cy in ((312, 214), (348, 200), (290, 236), (350, 228), (402, 148), (430, 152), (408, 180), (432, 196), (404, 206)):
        d.rectangle((cx - 9, cy - 3, cx + 9, cy + 3), fill=0)
    for x, y in ((382, 126), (452, 146), (452, 214), (222, 214)):
        d.rectangle((x - 2, y - 4, x + 2, y), fill=0)
    # the Lasta stands on the pad
    d.rectangle((33, 150, 123, 187), fill=0)
    return mask


def room_walk():
    """The room's floor, off the couch, the bar, the table soccer, the tables, the palms and the dartboard cabinet."""
    mask = Image.new("L", (IN_W, IN_H), 0)
    d = ImageDraw.Draw(mask)
    d.rectangle((7, 21, IN_W - 8, IN_H - 7), fill=255)
    for box in ((6, 18, 66, 34), (112, 18, IN_W - 6, 46), (8, 56, 40, 88), (84, 24, 92, 34), (182, 118, 190, 128),
                (4, 100, 20, 130)):
        d.rectangle(box, fill=0)
    for cx, cy in concept.BAR_TABLES:
        d.rectangle((cx - 11, cy - 4, cx + 11, cy + 5), fill=0)
    return mask


def export_art():
    ASSETS.mkdir(parents=True, exist_ok=True)
    concept.exterior(lasta=False).save(ASSETS / "outside.png")
    concept.interior().save(ASSETS / "room.png")
    concept.kreso().save(ASSETS / "kreso.png")
    (ASSETS / "hackers").mkdir(exist_ok=True)
    for draw, _name, _note in hackers.DESIGNS:
        draw().save(ASSETS / "hackers" / f"{draw.__name__}.png")
    # The Purple Parrots wear the gang's feather; Ruff's decoy uses his plain sprite above.
    for draw in (parrots.puffa, parrots.luster, parrots.ruff):
        draw().save(ASSETS / "hackers" / f"parrot_{draw.__name__}.png")
    parrots.donat().save(ASSETS / "donat.png")


def cut_out_tall_things(ground):
    """Copies of the yard's trees, flags and terrace frame, cut from the finished picture, so each
    can be drawn over whoever is behind it. A picture reaches down to the thing's foot, because
    the map loader sorts a sprite by its bottom edge. Returns (file name, x, y, size) at half size."""
    folder = ASSETS / "tall"
    folder.mkdir(exist_ok=True)
    placed = []
    things = [(name, foot, draw, (0, 0)) for name, foot, draw in concept.tall_things()]
    room_at = (ROOM_AT[0] // SCALE, ROOM_AT[1] // SCALE)
    things.append(("room_palm", 126, lambda d: concept.palm_pot(d, 186, 124), room_at))
    for name, foot, draw, (ox, oy) in things:
        shape = Image.new("1", (OUT_W, OUT_H), 0)
        # A drawn pixel is any that ends up the same over two different grounds.
        layers = [Image.new("RGB", shape.size, c) for c in ((255, 0, 255), (0, 255, 0))]
        for layer in layers:
            draw(ImageDraw.Draw(layer))
        a, b = (layer.load() for layer in layers)
        px = shape.load()
        for y in range(OUT_H):
            for x in range(OUT_W):
                px[x, y] = a[x, y] == b[x, y]
        x0, y0, x1, y1 = shape.getbbox()
        box = (x0, y0, x1, max(y1, foot))
        cut = Image.new("RGBA", (box[2] - box[0], box[3] - box[1]))
        cut.paste(ground.crop((box[0] + ox, box[1] + oy, box[2] + ox, box[3] + oy)), (0, 0), shape.crop(box))
        cut.save(folder / f"{name}.png")
        placed.append((name, box[0] + ox, box[1] + oy, cut.size))
    return placed


def main():
    export_art()
    walk_out = outside_walk()
    walk_in = room_walk()

    full = Image.new("RGBA", (MAP_W // SCALE, MAP_H // SCALE), ship_art.SPACE + (255,))
    fd = ImageDraw.Draw(full)
    # Stars over the rock and bar area keep the pattern they had before the control room
    # was added below; the control room's band gets its own, and so do the Istrator decks, so
    # the stars above them stay where they were when the map grew wider.
    old_w = CENTRE_W // SCALE
    old_h = MAP_H // SCALE
    for top, height, count in ((0, (ROOM_RECT[3] + 192) // SCALE, 700), ((ROOM_RECT[3] + 192) // SCALE, old_h - (ROOM_RECT[3] + 192) // SCALE, 300)):
        for i in range(count):
            x, y = (i * 7919) % old_w, top + (i * 104729) % height
            fd.point((x, y), fill=(ship_art.STAR, ship_art.GLOW, (120, 110, 170))[i % 3])
    for i in range(1200):  # beside the Istrator ship's decks
        x, y = old_w + (i * 7919) % (full.width - old_w), (i * 104729) % full.height
        fd.point((x, y), fill=(ship_art.STAR, ship_art.GLOW, (120, 110, 170))[i % 3])
    full.alpha_composite(Image.open(ASSETS / "outside.png"), (0, 0))
    full.alpha_composite(Image.open(ASSETS / "room.png"), (ROOM_AT[0] // SCALE, ROOM_AT[1] // SCALE))
    flight_img, flight = ship_art.upper_floor(with_machine=False)
    full.alpha_composite(flight_img, (FLIGHT_AT[0] // SCALE, FLIGHT_AT[1] // SCALE))
    lower_img, lower = ship_art.lower_floor()
    full.alpha_composite(lower_img, (LOWER_AT[0] // SCALE, LOWER_AT[1] // SCALE))
    deck_img, deck = ship_art.top_deck(apron=False)
    full.alpha_composite(deck_img, (DECK_AT[0] // SCALE, DECK_AT[1] // SCALE))
    deck_points = {"deck_entry": DECK_ENTRY}  # first, so the deck's flood starts here
    deck_points.update({f"deck_{k}": v for k, v in deck.items() if k not in ("walk", "blocked")})
    board_img, board = boarding.arena()
    full.alpha_composite(board_img, (BOARD_AT[0] // SCALE, BOARD_AT[1] // SCALE))
    board_points = {f"board_{k}": v for k, v in board["points"].items()}
    kz = {}
    for deck_name in kizaru.DECKS:
        art, kz_walk, kz_points = kizaru.deck(deck_name)
        full.alpha_composite(art, (KZ_AT[deck_name][0] // SCALE, KZ_AT[deck_name][1] // SCALE))
        # Which room each plan pixel is in, for the fog over rooms not yet seen (SmokvaWorld.KizaruFog).
        kizaru.fog_ids(deck_name).save(ASSETS / f"kizaru_fog_{deck_name}.png")
        kz[deck_name] = (kz_walk, kz_points)
    full.save(ASSETS / "ground.png")

    walk = [[False] * W for _ in range(H)]

    def open_at(mask, sx, sy):
        return all(0 <= sx + dx < mask.width and 0 <= sy + dy < mask.height and mask.getpixel((sx + dx, sy + dy))
                   for dx, dy in ((0, 0), (-3, 0), (3, 0), (0, -3), (0, 3)))

    for row in range(H):
        for col in range(W):
            x, y = col * CELL + 8, row * CELL + 8
            if x >= KZ_RECT["main"][0]:
                for deck_name, rect in KZ_RECT.items():
                    if rect[0] <= x < rect[2] and rect[1] <= y < rect[3]:
                        sx, sy = (x - 8 - rect[0]) // SCALE, (y - 8 - rect[1]) // SCALE
                        box = kz[deck_name][0].crop((sx, sy, sx + CELL // SCALE, sy + CELL // SCALE))
                        walk[row][col] = sum(box.getdata()) / 255 >= KZ_OPEN_SHARE * box.width * box.height
            elif y < OUT_H * SCALE:
                walk[row][col] = open_at(walk_out, x // SCALE, y // SCALE)
            elif ROOM_RECT[0] <= x < ROOM_RECT[2] and ROOM_RECT[1] <= y < ROOM_RECT[3]:
                walk[row][col] = open_at(walk_in, (x - ROOM_AT[0]) // SCALE, (y - ROOM_AT[1]) // SCALE)
            else:
                if BOARD_RECT[0] <= x < BOARD_RECT[2] and BOARD_RECT[1] <= y < BOARD_RECT[3]:
                    sx, sy = (x - BOARD_AT[0]) / SCALE, (y - BOARD_AT[1]) / SCALE
                    walk[row][col] = board_open(board, sx, sy)
                    continue
                for rect, info in ((FLIGHT_RECT, flight), (LOWER_RECT, lower), (DECK_RECT, deck)):
                    if rect[0] <= x < rect[2] and rect[1] <= y < rect[3]:
                        # Same rule as Otpornik's floors: inside the walk rectangle and the
                        # cell centre not on furniture.
                        sx, sy = (x - rect[0]) / SCALE, (y - rect[1]) / SCALE
                        x0, y0, x1, y1 = info["walk"]
                        walk[row][col] = x0 <= sx <= x1 and y0 <= sy <= y1 and not any(
                            bx0 <= sx <= bx1 and by0 <= sy <= by1 for bx0, by0, bx1, by1 in info["blocked"])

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

    markers = []

    def marker(name, x, y):
        markers.append(dict(id=0, name=name, type="marker", point=True, x=x, y=y, width=0, height=0, visible=True))

    def place(points, origin, reached):
        for name, (px, py) in points.items():
            x, y = origin[0] + px * SCALE, origin[1] + py * SCALE
            cell = min(reached, key=lambda c: (c[0] * 16 + 8 - x) ** 2 + (c[1] * 16 + 8 - y) ** 2)
            distance = abs(cell[0] * 16 + 8 - x) + abs(cell[1] * 16 + 8 - y)
            assert distance <= 40, f"{name} is {distance}px from walkable ground"
            marker(name, cell[0] * 16 + 8, cell[1] * 16 + 8)

    def region(cells_filter, start_point, origin):
        start = ((origin[0] + start_point[0] * SCALE) // CELL, (origin[1] + start_point[1] * SCALE) // CELL)
        assert walk[start[1]][start[0]], f"{start_point} is blocked"
        reached = flood(start)
        everything = {(c, r) for r in range(H) for c in range(CENTRE_W // CELL) if walk[r][c] and cells_filter(r)}
        # Pockets the walls and furniture cut off are closed, so no one walks into them.
        for col, row in everything - reached:
            walk[row][col] = False
        return reached

    outside = region(lambda r: r * CELL < OUT_H * SCALE, OUTSIDE_POINTS["arrival"], (0, 0))
    place(OUTSIDE_POINTS, (0, 0), outside)
    room = region(lambda r: ROOM_RECT[1] <= r * CELL < FLIGHT_RECT[1], ROOM_POINTS["room_entry"], ROOM_AT)
    place(ROOM_POINTS, ROOM_AT, room)
    flight_cells = region(lambda r: FLIGHT_RECT[1] <= r * CELL < LOWER_RECT[1], FLIGHT_POINTS["flight_entry"], FLIGHT_AT)
    place(FLIGHT_POINTS, FLIGHT_AT, flight_cells)
    lower_cells = region(lambda r: LOWER_RECT[1] <= r * CELL < DECK_RECT[1], LOWER_POINTS["lower_entry"], LOWER_AT)
    place(LOWER_POINTS, LOWER_AT, lower_cells)
    deck_cells = region(lambda r: DECK_RECT[1] <= r * CELL < BOARD_RECT[1], DECK_ENTRY, DECK_AT)
    place(deck_points, DECK_AT, deck_cells)
    board_cells = region(lambda r: r * CELL >= BOARD_RECT[1], board["points"]["party_mc"], BOARD_AT)
    place(board_points, BOARD_AT, board_cells)
    kz_cells = {}
    for deck_name, (x0, y0, x1, y1) in KZ_RECT.items():
        # The rooms of a deck join through stairs on other decks, so the flood starts from every point.
        origin = KZ_AT[deck_name]
        points = kz[deck_name][1]
        reached = set()
        for px, py in points.values():
            start = ((origin[0] + px * SCALE) // CELL, (origin[1] + py * SCALE) // CELL)
            near = min(((c, r) for r in range(y0 // CELL, y1 // CELL) for c in range(x0 // CELL, x1 // CELL) if walk[r][c]),
                       key=lambda cell: (cell[0] - start[0]) ** 2 + (cell[1] - start[1]) ** 2)
            if near not in reached:
                reached |= flood(near)
        for r in range(y0 // CELL, y1 // CELL):
            for c in range(x0 // CELL, x1 // CELL):
                if walk[r][c] and (c, r) not in reached:
                    walk[r][c] = False
        place({f"kz_{deck_name}_{k}": v for k, v in points.items()}, origin, reached)
        kz_cells[deck_name] = reached
    # Krešo's place at the wheel, not a place to stand.
    wheel_x, wheel_y = kizaru.POINTS["main"]["bridge_wheel"]
    marker("kz_kreso", KZ_AT["main"][0] + wheel_x * SCALE, KZ_AT["main"][1] + (wheel_y - 15) * SCALE)
    # Top-left corner of the animated drive sprite, not a place to stand.
    marker("flight_machine", FLIGHT_AT[0] + flight["machine"][0] * SCALE, FLIGHT_AT[1] + flight["machine"][1] * SCALE)
    door = next(m for m in markers if m["name"] == "bar_door")
    gate_cells = [c for c in outside if abs(c[0] * 16 + 8 - door["x"]) < 40 and abs(c[1] * 16 + 8 - door["y"]) < 40]
    assert gate_cells, "the bar door cannot be reached from outside"
    marker("kreso", ROOM_AT[0] + KRESO_AT[0] * SCALE, ROOM_AT[1] + KRESO_AT[1] * SCALE)
    for name, (x, y) in (("room_rect_origin", ROOM_AT), ("room_rect_end", ROOM_RECT[2:]),
                         ("flight_rect_origin", FLIGHT_AT), ("flight_rect_end", FLIGHT_RECT[2:]),
                         ("lower_rect_origin", LOWER_AT), ("lower_rect_end", LOWER_RECT[2:]),
                         ("deck_rect_origin", DECK_AT), ("deck_rect_end", DECK_RECT[2:]),
                         ("board_rect_origin", BOARD_AT), ("board_rect_end", BOARD_RECT[2:])):
        marker(name, x, y)
    for deck_name, rect in KZ_RECT.items():
        marker(f"kz_{deck_name}_rect_origin", rect[0], rect[1])
        marker(f"kz_{deck_name}_rect_end", rect[2], rect[3])
    bx0, by0, bx1, by1 = kizaru.BRIDGE
    marker("kz_bridge_rect_origin", KZ_AT["main"][0] + bx0 * SCALE, KZ_AT["main"][1] + by0 * SCALE)
    marker("kz_bridge_rect_end", KZ_AT["main"][0] + bx1 * SCALE, KZ_AT["main"][1] + by1 * SCALE)

    # The two doors the world opens and shuts: their cells stay open in "Walls" and are blocked
    # by a "Door ..." layer of collision tiles instead.
    door_layers = []
    for door_id, door in (("kz_shortcut", kizaru.SHORTCUT_DOOR), ("kz_bridge", kizaru.BRIDGE_DOOR)):
        mask = kizaru.door_mask(door)
        cells = [0] * (W * H)
        origin = KZ_AT["main"]
        for c, r in kz_cells["main"]:
            sx, sy = (c * CELL - origin[0]) // SCALE, (r * CELL - origin[1]) // SCALE
            if mask.crop((sx, sy, sx + CELL // SCALE, sy + CELL // SCALE)).getbbox() is not None:
                cells[r * W + c] = 1
        assert any(cells), f"{door_id} covers no open cell"
        door_layers.append(dict(name="Door " + door_id, type="tilelayer", width=W, height=H, x=0, y=0, opacity=1,
                                visible=True, data=cells))

    blockers = [0 if walk[y][x] else 1 for y in range(H) for x in range(W)]
    Image.new("RGBA", (16, 16)).save(ASSETS / "collision.png")
    backdrop = dict(id=0, name="ground_backdrop", gid=100, x=0, y=MAP_H, width=MAP_W, height=MAP_H, rotation=0, visible=True)
    tiles = [dict(id=0, image="../assets/art/smokva/ground.png", imagewidth=full.width, imageheight=full.height)]
    scenery = []
    for i, (name, x, y, (w, h)) in enumerate(cut_out_tall_things(full), 1):
        tiles.append(dict(id=i, image=f"../assets/art/smokva/tall/{name}.png", imagewidth=w, imageheight=h))
        scenery.append(dict(id=0, name="smokva_scenery", gid=100 + i, x=x * SCALE, y=(y + h) * SCALE,
                            width=w * SCALE, height=h * SCALE, rotation=0, visible=True))
    layers = [dict(id=1, name="Background", type="objectgroup", objects=[backdrop] + scenery, visible=True, opacity=1),
              dict(id=2, name="Walls", type="tilelayer", width=W, height=H, x=0, y=0, opacity=1, visible=True, data=blockers),
              dict(id=3, name="Markers", type="objectgroup", objects=markers, visible=True, opacity=1)]
    for i, layer in enumerate(door_layers):
        layers.insert(2 + i, dict(id=4 + i, **layer))
    everything = [backdrop] + scenery + markers
    for i, item in enumerate(everything, 1):
        item["id"] = i
    terrain = dict(type="tileset", version="1.10", name="smokva_terrain", tilewidth=16, tileheight=16, tilecount=1, columns=1,
                   image="../assets/art/smokva/collision.png", imagewidth=16, imageheight=16, margin=0, spacing=0)
    objectset = dict(type="tileset", version="1.10", name="smokva_objects", tilewidth=MAP_W, tileheight=MAP_H,
                     tilecount=len(tiles), columns=0, tiles=tiles)
    world = dict(type="map", version="1.10", tiledversion="1.11.0", orientation="orthogonal", renderorder="right-down",
                 infinite=False, width=W, height=H, tilewidth=16, tileheight=16, nextlayerid=4 + len(door_layers), nextobjectid=len(everything) + 1,
                 layers=layers, tilesets=[dict(firstgid=1, source="smokva_terrain.tsj"), dict(firstgid=100, source="smokva_objects.tsj")])
    for name, data in (("smokva.tmj", world), ("smokva_terrain.tsj", terrain), ("smokva_objects.tsj", objectset)):
        (MAPS / name).write_text(json.dumps(data, indent=2) + "\n")
    print(f"Smokva: {W}x{H} tiles, {len(outside)} outside cells, {len(room)} room cells, "
          f"{len(flight_cells)} control room cells, {len(lower_cells)} lower floor cells, {len(deck_cells)} deck cells, {len(board_cells)} boarding cells, {len(markers)} markers")
    print("Room rect:", ROOM_RECT)
    print("Control room rect:", FLIGHT_RECT)
    print("Lower floor rect:", LOWER_RECT)
    print("Top deck rect:", DECK_RECT)
    print("Boarding rect:", BOARD_RECT)
    for deck_name, rect in KZ_RECT.items():
        print(f"Istrator {deck_name} rect:", rect, len(kz_cells[deck_name]), "cells")
    for m in markers:
        if m["name"] in ("arrival", "room_entry", "bar_door", "kreso") or m["name"].startswith(("flight_", "lower_", "deck_", "board_", "lasta")):
            print(m["name"], m["x"], m["y"])


if __name__ == "__main__":
    main()
