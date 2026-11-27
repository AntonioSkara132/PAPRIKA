#!/usr/bin/python3
"""Build Skrapa, the old KinderYouth school on a granite plateau by the sea (panel D of
art/concepts/ky_school_concept.png), as maps/skrapa.tmj with the art from
tools/create_skrapa_art.py.

One map, five places:
- the plateau, 1024 x 704 at the top: the sea and its grey rock stacks along the north, and the
  school inside a palisade that runs round all of it (watchtower, hall, dormitory, the drill
  yard and the drill store). The only gap is the gate in the east side. The Needle's landing
  patch is outside, south-east of the gate. From outside, nothing says what the school was:
  every prop that tells it is in a room.
- four rooms, 320 x 192 each, far below on the same map (the world script moves whoever goes
  in): the records room at (352, 1040) through the hall's side door, the dormitory at
  (352, 1296), the hall's assembly room at (688, 1040) through its main door, and the drill
  store at (688, 1296).

Where people can walk: the whole plateau from y = 160 down, except the buildings, the palisade
(but not the gate), props, tree trunks and boulders; and the rooms' floors except their
furniture. The sea and its shore band are blocked.

Walking is an 8-px grid in the "Walls" tile layer (1 = blocked). The build fails (unless --debug
is given) if a standing point is more than 40 px from open ground, or if an important place
cannot be reached by a way 16 px wide. With --debug it writes the walk grid over the map to
$CLAUDE_JOB_DIR/tmp or /tmp.
"""
from __future__ import annotations

from collections import deque
import json
import math
import os
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

import create_skrapa_art as a

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets/art/skrapa"
MAPS = ROOT / "maps"
TMP = Path(os.environ.get("CLAUDE_JOB_DIR", "/tmp")) / "tmp"
CELL = 8
MAP_W, MAP_H = a.W, a.MAP_H
W, H = MAP_W // CELL, MAP_H // CELL
RX, RY, RW, RH = a.ROOM

DX, DY, DW, DH = a.DORMROOM
HX, HY, _HW, _HH = a.HALLROOM
SX, SY, _SW, _SH = a.SHEDROOM
ROOM_ORIGINS = {"room": (RX, RY), "dorm": (DX, DY), "hall": (HX, HY), "shed": (SX, SY)}

POINTS = {
    "arrival": (780, 646), "respawn": (780, 646),
    "gate": (704, 444), "gate_back": (724, 476), "ivo_post": (640, 410),
    "guard_2": (300, 352), "guard_3": (612, 352), "guard_4": (176, 352),
    "hall_door": (356, 346), "records_door": (436, 346), "dorm_door": (572, 346), "tower_door": (142, 346), "shed_door": (226, 522),
    "look_cliff": (500, 176), "look_sea": (700, 170),
    "needle": (870, 642),
    "records_in": (516, 1212), "records_out": (436, 348), "letters": (504, 1160), "files": (404, 1118), "look_ledger": (584, 1168),
    "dorm_in": (DX + 164, DY + 172), "dorm_out": (572, 350),
    "dorm_cots": (DX + 96, DY + 80), "dorm_wall": (DX + 58, DY + 162), "dorm_quiet": (DX + 290, DY + 80),
    "dorm_luka": (DX + 222, DY + 78), "look_struggle": (DX + 150, DY + 122), "records_key": (DX + 248, DY + 160),
    "hall_in": (HX + 164, HY + 172), "hall_out": (356, 350),
    "look_slogans": (HX + 62, HY + 68), "look_portrait": (HX + 160, HY + 68), "look_lesson": (HX + 34, HY + 164),
    "dorm_key": (HX + 236, HY + 168),
    "shed_in": (SX + 164, SY + 172), "shed_out": (226, 526),
    "look_racks": (SX + 76, SY + 126), "look_targets": (SX + 214, SY + 128), "look_drill": (SX + 282, SY + 130),
}
WIDE_TARGETS = ("gate", "hall_door", "records_door", "dorm_door", "tower_door", "shed_door", "needle", "look_slogans",
                "look_portrait", "look_lesson", "look_struggle", "look_drill", "look_targets", "look_racks", "records_in",
                "letters", "files", "look_ledger", "dorm_in", "dorm_cots", "dorm_wall", "dorm_quiet", "dorm_luka", "records_key",
                "hall_in", "dorm_key", "shed_in", "ivo_post", "guard_2", "guard_3", "guard_4")

PINES = [(18, 250, 66, 1), (52, 330, 58, 2), (24, 410, 72, 3), (44, 520, 60, 4), (20, 590, 66, 5), (88, 652, 58, 6),
         (214, 650, 66, 7), (332, 676, 60, 8), (452, 660, 70, 9), (590, 672, 62, 10), (924, 300, 66, 11), (968, 380, 60, 12),
         (936, 468, 70, 13), (972, 540, 62, 14), (700, 262, 60, 15), (748, 250, 66, 16)]
BOULDERS = [(40, 460, 30, 20, 1), (110, 600, 26, 18, 2), (260, 590, 34, 22, 3), (400, 620, 28, 20, 4), (520, 590, 40, 24, 5),
            (730, 480, 30, 20, 6), (780, 360, 34, 22, 7), (880, 520, 26, 18, 8), (1000, 250, 24, 18, 9), (700, 236, 30, 20, 10),
            (190, 202, 28, 18, 11), (30, 300, 24, 16, 12)]
GORSE = [(120, 296), (80, 380), (210, 600), (580, 640), (700, 560), (820, 440), (930, 600), (60, 540), (410, 590), (760, 250)]
HEATHER = [(150, 560), (300, 630), (480, 640), (660, 610), (830, 330), (900, 420), (40, 610), (610, 240), (340, 220), (110, 230),
           (250, 230), (200, 310), (700, 340), (850, 650), (980, 640)]
FLAGS = [("windsock", 810, 330)]


def layout():
    """(image, left x, bottom y, name, footprints) for each standing thing. Footprints are
    rectangles (x0, y0, x1, y1) blocked on the walk grid."""
    out = []
    for i, (x, bottom, w, h) in enumerate(a.STACKS):
        out.append((a.sea_stack(w, h, 20 + i), x, bottom, "stack", []))
    hx, hy = a.HALL
    out.append((a.hall(), hx, hy, "hall", [(hx + 6, hy - 80, hx + 266, hy)]))
    dx, dy = a.DORM
    out.append((a.dormitory(), dx, dy, "dorm", [(dx + 6, dy - 58, dx + 156, dy)]))
    tx, ty = a.TOWER
    out.append((a.watchtower(), tx, ty, "tower", [(tx + 9, ty - 40, tx + 40, ty)]))
    # The palisade round the whole school, its gate in the east side.
    px0, py0, px1, py1 = a.COMPOUND
    gy0, gy1 = a.GATE_Y
    out.append((a.palisade(px1 - px0), px0, py0, "palisade", [(px0, py0 - 8, px1, py0)]))
    out.append((a.palisade(px1 - px0), px0, py1, "palisade", [(px0, py1 - 8, px1, py1)]))
    out.append((a.palisade(py1 - py0 + 8, True), px0, py1, "palisade", [(px0, py0 - 8, px0 + 8, py1)]))
    out.append((a.palisade(gy0 - py0 + 8, True), px1 - 8, gy0, "palisade", [(px1 - 8, py0 - 8, px1, gy0)]))
    out.append((a.palisade(py1 - gy1, True), px1 - 8, py1, "palisade", [(px1 - 8, gy1, px1, py1)]))
    for y in (gy0 + 2, gy1 + 6):
        out.append((a.gate_post(), px1 - 11, y, "gate", [(px1 - 9, y - 6, px1 + 1, y)]))
    sx, sy = a.SHED
    out.append((a.shed(), sx, sy, "shed", [(sx + 6, sy - 30, sx + 136, sy)]))
    out.append((a.wind_sock(), 810, 340, "sock", [(812, 334, 816, 340)]))
    for x, bottom, h, seed in PINES:
        out.append((a.pine(seed, h), x, bottom, "pine", [(x + 4, bottom - 5, x + 14, bottom)]))
    for x, bottom, w, h, seed in BOULDERS:
        out.append((a.boulder(w, h, seed), x, bottom, "boulder", [(x, bottom - h // 2, x + w + 2, bottom)]))
    for i, (x, y) in enumerate(GORSE):
        out.append((a.gorse(i), x, y, "gorse", []))
    for i, (x, y) in enumerate(HEATHER):
        out.append((a.heather(i), x, y, "heather", []))
    # The records room.
    for i, x in enumerate((RX + 8, RX + 46)):
        out.append((a.cabinet(i), x, RY + 62, "cabinet", [(x, RY + 38, x + 36, RY + 62)]))
    out.append((a.desk(), RX + 110, RY + 112, "desk", [(RX + 112, RY + 90, RX + 192, RY + 112)]))
    out.append((a.stove(), RX + 280, RY + 70, "stove", [(RX + 280, RY + 56, RX + 304, RY + 70)]))
    out.append((a.sacks(), RX + 14, RY + 184, "sacks", [(RX + 14, RY + 170, RX + 52, RY + 184)]))
    out.append((a.ledger_stand(), RX + 222, RY + 118, "ledger", [(RX + 224, RY + 104, RX + 262, RY + 118)]))
    # The dormitory room: four cells and the quiet room along the back wall, a scratched partition,
    # the overturned bench and a shoe under the broken window, the night warden's stool.
    for i in range(4):
        x = DX + 8 + 62 * i
        out.append((a.cubicle(), x, DY + 62, "cubicle", [(x, DY + 38, x + 62, DY + 62)]))
    out.append((a.quiet_door(), DX + 264, DY + 62, "quiet", [(DX + 264, DY + 38, DX + 314, DY + 62)]))
    out.append((a.graffiti_wall(), DX + 10, DY + 150, "graffiti", [(DX + 10, DY + 138, DX + 110, DY + 150)]))
    out.append((a.bench_overturned(), DX + 128, DY + 108, "bench", [(DX + 130, DY + 100, DX + 170, DY + 108)]))
    out.append((a.shoe(), DX + 180, DY + 106, "shoe", []))
    out.append((a.stool(), DX + 234, DY + 180, "stool", [(DX + 236, DY + 172, DX + 264, DY + 180)]))
    # The hall's assembly room: rows of benches facing the portrait, the lesson board, the
    # warden's key board by the door.
    out.append((a.benches(), HX + 62, HY + 158, "benches", [(HX + 62, HY + 96, HX + 262, HY + 156)]))
    out.append((a.lesson_board(), HX + 8, HY + 186, "lesson", [(HX + 16, HY + 176, HX + 52, HY + 186)]))
    out.append((a.key_board(), HX + 222, HY + 186, "keys", [(HX + 224, HY + 178, HX + 314, HY + 186)]))
    # The drill store: practice spears and shields, small uniforms, targets, the orders.
    out.append((a.spear_rack(), SX + 12, SY + 112, "rack", [(SX + 14, SY + 100, SX + 70, SY + 112)]))
    out.append((a.uniform_rail(), SX + 84, SY + 112, "uniforms", [(SX + 86, SY + 102, SX + 146, SY + 112)]))
    out.append((a.straw_target(1), SX + 196, SY + 118, "target", [(SX + 208, SY + 112, SX + 220, SY + 118)]))
    out.append((a.straw_target(2), SX + 232, SY + 100, "target", [(SX + 244, SY + 94, SX + 256, SY + 100)]))
    out.append((a.drill_board(), SX + 252, SY + 118, "drill", [(SX + 260, SY + 112, SX + 304, SY + 118)]))
    return out


def walk_mask(things):
    mask = Image.new("L", (MAP_W, MAP_H), 0)
    md = ImageDraw.Draw(mask)
    md.rectangle((8, a.WALK_TOP, MAP_W - 9, a.H - 8), fill=255)
    for rx0, ry0 in ROOM_ORIGINS.values():
        md.rectangle((rx0 + 6, ry0 + 62, rx0 + RW - 6, ry0 + RH - 6), fill=255)
        md.rectangle((rx0 + 140, ry0 + RH - 8, rx0 + 188, ry0 + RH - 2), fill=255)
    for _img, _x, _b, _name, rects in things:
        for rect in rects:
            md.rectangle(rect, fill=0)
    px, py = a.PATCH_AT
    md.rectangle((px - 70, py - 18, px + 70, py + 14), fill=0)      # the Needle on its patch
    return mask


def main():
    debug = "--debug" in sys.argv
    ASSETS.mkdir(parents=True, exist_ok=True)
    for old in ASSETS.glob("sprite_*.png"):
        old.unlink()
    ground = a.ground()
    things = layout()
    mask = walk_mask(things)

    def open_at(px, py):
        return all(0 <= px + dx < MAP_W and 0 <= py + dy < MAP_H and mask.getpixel((px + dx, py + dy))
                   for dx, dy in ((0, 0), (-2, 0), (2, 0), (0, -2), (0, 2)))

    walk = [[0 < col < W - 1 and 0 < row < H - 1 and open_at(col * CELL + 4, row * CELL + 4) for col in range(W)]
            for row in range(H)]

    def flood(start, grid):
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

    problems = []
    markers = []

    def marker(name, x, y):
        markers.append(dict(id=0, name=name, type="marker", point=True, x=x, y=y, width=0, height=0, visible=True))

    def place_of(px, py):
        for key, (rx0, ry0) in ROOM_ORIGINS.items():
            if rx0 - 8 <= px <= rx0 + RW + 8 and ry0 - 8 <= py <= ry0 + RH + 8:
                return key
        return "plateau"

    starts = {"plateau": cell_of(POINTS["arrival"]), "room": cell_of(POINTS["records_in"]), "dorm": cell_of(POINTS["dorm_in"]),
              "hall": cell_of(POINTS["hall_in"]), "shed": cell_of(POINTS["shed_in"])}
    regions = {}
    for key, cell in starts.items():
        if not walk[cell[1]][cell[0]]:
            raise AssertionError(f"the {key} start is blocked")
        regions[key] = flood(cell, walk)
    reached = set().union(*regions.values())
    for row in range(H):
        for col in range(W):
            if walk[row][col] and (col, row) not in reached:
                walk[row][col] = False
    for name, (px, py) in POINTS.items():
        region = regions[place_of(px, py)]
        best = min(region, key=lambda q: (q[0] * CELL + 4 - px) ** 2 + (q[1] * CELL + 4 - py) ** 2)
        bx, by = best[0] * CELL + 4, best[1] * CELL + 4
        distance = math.hypot(bx - px, by - py)
        if distance > 40:
            problems.append(f"{name} is {distance:.0f}px from open ground")
        marker(name, bx, by)
    named = {m["name"]: (m["x"], m["y"]) for m in markers}
    marker("patch", *a.PATCH_AT)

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

    wide = wide_grid(walk, 2)
    reaches = {}
    for key, cell in starts.items():
        ws = wide_start(wide, (cell[0] * CELL + 4, cell[1] * CELL + 4), 2)
        reaches[key] = flood(ws, wide) if ws else set()
    for target in WIDE_TARGETS:
        region = place_of(*named[target])
        cell = wide_start(wide, named[target], 2)
        if cell is None or cell not in reaches[region]:
            problems.append(f"{target} cannot be reached by a way 16 px wide")

    if problems and not debug:
        raise AssertionError("\n".join(problems))
    for p in problems:
        print("WARNING", p)

    objects, tiles, images = [], [], {}

    def gid(name, img):
        if name not in images:
            images[name] = len(images) + 100
            img.save(ASSETS / name)
            tiles.append(dict(id=len(images) - 1, image=f"../assets/art/skrapa/{name}", imagewidth=img.width, imageheight=img.height))
        return images[name]

    def obj(name, image_name, img, x, bottom):
        objects.append(dict(id=0, name=name, gid=gid(image_name, img), x=x, y=bottom, width=img.width,
                            height=img.height, rotation=0, visible=True))

    obj("ground_backdrop", "ground.png", ground, 0, MAP_H)
    ordered = sorted(things, key=lambda t: t[2])
    for index, (img, x, bottom, _name, _rects) in enumerate(ordered):
        obj("skrapa_scenery", f"sprite_{index:03d}.png", img, x, bottom + 1)
    walls = [0 if walk[y][x] else 1 for y in range(H) for x in range(W)]
    Image.new("RGBA", (CELL, CELL)).save(ASSETS / "collision.png")
    layers = [dict(id=1, name="Background", type="objectgroup", objects=[o for o in objects if o["name"] == "ground_backdrop"], visible=True, opacity=1),
              dict(id=2, name="Walls", type="tilelayer", width=W, height=H, x=0, y=0, opacity=1, visible=True, data=walls),
              dict(id=3, name="Scenery", type="objectgroup", objects=[o for o in objects if o["name"] != "ground_backdrop"], visible=True, opacity=1, draworder="topdown"),
              dict(id=4, name="Markers", type="objectgroup", objects=markers, visible=True, opacity=1)]
    everything = [o for layer in layers if layer["type"] == "objectgroup" for o in layer["objects"]]
    for i, item in enumerate(everything, 1):
        item["id"] = i
    terrain = dict(type="tileset", version="1.10", name="skrapa_terrain", tilewidth=CELL, tileheight=CELL, tilecount=1, columns=1,
                   image="../assets/art/skrapa/collision.png", imagewidth=CELL, imageheight=CELL, margin=0, spacing=0)
    objectset = dict(type="tileset", version="1.10", name="skrapa_objects", tilewidth=MAP_W, tileheight=MAP_H,
                     tilecount=len(tiles), columns=0, tiles=tiles)
    world = dict(type="map", version="1.10", tiledversion="1.11.0", orientation="orthogonal", renderorder="right-down",
                 infinite=False, width=W, height=H, tilewidth=CELL, tileheight=CELL, nextlayerid=5, nextobjectid=len(everything) + 1,
                 layers=layers, tilesets=[dict(firstgid=1, source="skrapa_terrain.tsj"), dict(firstgid=100, source="skrapa_objects.tsj")])
    for name, data in (("skrapa.tmj", world), ("skrapa_terrain.tsj", terrain), ("skrapa_objects.tsj", objectset)):
        (MAPS / name).write_text(json.dumps(data, indent=2) + "\n")
    print(f"Skrapa: {W}x{H} tiles of {CELL} px ({MAP_W}x{MAP_H}), {len(objects)} objects, {sum(walls)} blocked cells, "
          f"{len(reached)} open, {len(markers)} markers")

    if debug:
        TMP.mkdir(parents=True, exist_ok=True)
        view = ground.copy()
        for img, x, bottom, _n, _r in ordered:
            view.alpha_composite(img, (int(x), int(bottom - img.height + 1)))
        layer = Image.new("RGBA", view.size, (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        for row in range(H):
            for col in range(W):
                if not walk[row][col]:
                    ld.rectangle((col * CELL, row * CELL, col * CELL + CELL - 1, row * CELL + CELL - 1), fill=(255, 0, 0, 70))
        for m in markers:
            ld.ellipse((m["x"] - 2, m["y"] - 2, m["x"] + 2, m["y"] + 2), fill=(0, 255, 0, 255))
            ld.text((m["x"] + 3, m["y"] - 4), m["name"], fill=(0, 0, 0, 255))
        view.alpha_composite(layer)
        view.crop((0, 0, MAP_W, a.H)).convert("RGB").save(TMP / "skrapa_walk.png")
        for name, (rx0, ry0) in ROOM_ORIGINS.items():
            view.crop((rx0 - 20, ry0 - 20, rx0 + RW + 20, ry0 + RH + 20)).resize(((RW + 40) * 3, (RH + 40) * 3), Image.NEAREST).convert("RGB").save(TMP / f"skrapa_{name}_walk.png")
        print("debug:", TMP / "skrapa_walk.png")


if __name__ == "__main__":
    main()
