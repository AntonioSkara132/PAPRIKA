#!/usr/bin/python3
"""Build Ledomat, the frozen harbour on a Breecian ice planet, from the approved concept
(tools/create_ledomat_concept.py and art/concepts/ledomat_concept.png, approved 2026-11-25).

The map is the concept at 1x, 1024 x 704: the same ground picture (create_ledomat_concept.ground)
and the same buildings, ships, crates, lamps and ice huts in the same places. Each thing that
stands up is its own "ledomat_scenery" sprite, sorted by its bottom edge like the actors, with
its footprint blocked on the walk grid. Left out of the concept: the people, the labels, the
numbered circles, the red route, the caption and the falling snow (the world script draws its own).

Where people can walk:
- the street, the snow between the street and the quay, the two lanes, and the quay;
- the two ice ramps across the open channel along the quay;
- the harbour ice south of the channel, except the open water to the east and the huts.
Everything north of the street (the houses and the back row) is blocked. Two ice holes are
added to the concept's three, by the huts where the fight is; the holes stay walkable and are
written to hazards.json, so the world can drop whoever steps in one into the water.

Walking is an 8-px grid in the "Walls" tile layer (1 = blocked). The build fails (unless
--debug is given) if a standing point is more than 40 px from open ground, or if an important
place cannot be reached from the arrival by a way 16 px wide.

Also writes assets/art/ledomat/hazards.json and the three hackers' sprites (bailiff.png,
two_tone.png, sleeper.png, from the hacker sheet's drawings). With --debug it writes the walk
grid over the map to $CLAUDE_JOB_DIR/tmp or /tmp.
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

import create_ledomat_concept as c
from create_breecia_ice_concept import hacker_bailiff, hacker_twins, hacker_sleeper, ICE_DARK

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets/art/ledomat"
MAPS = ROOT / "maps"
TMP = Path(os.environ.get("CLAUDE_JOB_DIR", "/tmp")) / "tmp"
CELL = 8
MAP_W, MAP_H = c.W, c.H
W, H = MAP_W // CELL, MAP_H // CELL

# The concept's holes plus two by the huts: (left, top, half width); each is an ellipse
# 2w wide and w tall, as create_ledomat_concept.ground draws them.
CONCEPT_HOLES = [(70, 560, 14), (330, 650, 10), (400, 540, 18)]
NEW_HOLES = [(222, 584, 12), (118, 628, 11)]
HOLES = CONCEPT_HOLES + NEW_HOLES
EAST_WATER = [(760, c.CHANNEL), (c.W, c.CHANNEL - 10), (c.W, c.H), (880, c.H), (820, 600)]

POINTS = {
    "arrival": (300, 214),  # first, so the flood starts here
    "respawn": (300, 214),
    "inn_door": (232, 198), "office_door": (588, 198), "master_post": (560, 212),
    "captain_post": (540, 400), "gangway": (548, 414),
    "townsman_0": (120, 220), "townsman_1": (420, 226), "townsman_2": (760, 216), "townsman_3": (900, 262),
    "docker_0": (150, 360), "docker_1": (880, 380),
    "ramp_top": (350, 412), "ramp_foot": (350, 486),
    "huts": (196, 610), "fight": (200, 600), "after_fight": (330, 520),
    "bailiff_post": (170, 618), "two_tone_post": (212, 628), "sleeper_post": (272, 602),
    "look_icebreaker": (880, 412), "look_trawler": (200, 412), "look_crane": (680, 384), "look_warehouse": (500, 306),
    "look_channel": (700, 414), "look_notice": (640, 204), "look_holes": (420, 532),
}
STAND = ("arrival", "respawn", "master_post", "captain_post", "gangway", "townsman_", "docker_", "ramp_", "huts", "fight",
         "after_fight", "bailiff_post", "two_tone_post", "sleeper_post", "inn_door", "office_door")
WIDE_TARGETS = ("inn_door", "office_door", "gangway", "ramp_foot", "huts", "fight", "bailiff_post", "two_tone_post",
                "sleeper_post", "after_fight")


def layout():
    """The ground picture and the standing things: (image, left x, bottom, name), placed as the
    concept's main() places them."""
    ground = c.ground()
    d = ImageDraw.Draw(ground)
    for x, y, w in NEW_HOLES:
        d.ellipse((x, y, x + w * 2, y + w), fill=c.WATER, outline=ICE_DARK)
    placed = []
    for x, bottom, ci, w, floors in c.BACK_ROW + c.HOUSES:
        placed.append((c.house(w, floors, c.HOUSE_COLOURS[ci], x), x, bottom, "house"))
    placed.append((c.inn(), c.INN[0], c.INN[1], "house"))
    placed.append((c.office(), c.OFFICE[0], c.OFFICE[1], "house"))
    for i, (x, bottom) in enumerate(c.WAREHOUSES):
        placed.append((c.warehouse(i), x, bottom, "warehouse"))
    placed.append((c.crane(), c.CRANE[0], c.CRANE[1], "crane"))
    for i, (x, b) in enumerate(((200, 330), (380, 400), (600, 330), (740, 400), (960, 340))):
        placed.append((c.crates(i), x, b, "crates"))
    for x in range(40, c.W, 120):
        placed.append((c.lamp(), x, c.STREET[1] - 2, "lamp"))
    for name, (x, b) in c.BERTHS.items():
        pic = {"trawler": c.ship_trawler, "hauler": c.ship_hauler, "icebreaker": c.ship_icebreaker}[name]()
        placed.append((pic, x, b, "ship"))
    for i, (x, b) in enumerate(c.HUTS):
        placed.append((c.ice_hut(i), x, b, "hut"))
    return ground, placed


def sprites_from(placed):
    """(bottom, image, left, name) for each standing thing, cropped to what is drawn. The
    concept pastes each picture with its bottom row on `bottom`."""
    out = []
    for im, x, bottom, name in placed:
        box = im.getbbox()
        if box is None:
            continue
        top = bottom - im.height + 1
        out.append((top + box[3] - 1, im.crop(box), x + box[0], name))
    return out


DEPTH = {"warehouse": 14, "crates": 10, "hut": 10}


def footprints(bottom, spr, x, name):
    if name in ("house", "ship"):
        return []  # north of the street and in the channel: blocked anyway
    if name == "lamp":
        return [(x + 2, bottom - 3, x + 5, bottom)]
    if name == "crane":
        return [(x + 8, bottom - 6, x + 20, bottom)]
    rows = min(DEPTH[name], spr.height)
    low = spr.crop((0, spr.height - rows, spr.width, spr.height)).getbbox()
    if low is None:
        return []
    return [(x + low[0], bottom - rows + 1 + low[1], x + low[2] - 1, bottom)]


def walk_mask(sprites):
    mask = Image.new("L", (MAP_W, MAP_H), 0)
    md = ImageDraw.Draw(mask)
    md.rectangle((4, c.STREET[0] + 6, MAP_W - 5, c.QUAY[1] - 4), fill=255)    # street, snow, lanes, quay
    md.rectangle((4, c.CHANNEL + 4, MAP_W - 5, MAP_H - 5), fill=255)           # the ice
    md.polygon(EAST_WATER, fill=0)
    for x, y in c.RAMPS:                                                         # the ramps over the channel
        md.polygon([(x + 2, y - 6), (x + 38, y - 6), (x + 46, y + 58), (x - 6, y + 58)], fill=255)
    for bottom, spr, x, name in sprites:
        for rect in footprints(bottom, spr, x, name):
            md.rectangle(rect, fill=0)
    return mask


def main():
    debug = "--debug" in sys.argv
    ASSETS.mkdir(parents=True, exist_ok=True)
    for old in ASSETS.glob("sprite_*.png"):
        old.unlink()
    for name, build in (("bailiff", hacker_bailiff), ("two_tone", hacker_twins), ("sleeper", hacker_sleeper)):
        im = build()
        im.crop(im.getbbox()).save(ASSETS / f"{name}.png")

    ground, placed = layout()
    sprites = sorted(sprites_from(placed), key=lambda s: s[0])
    mask = walk_mask(sprites)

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

    start = cell_of(POINTS["arrival"])
    if not walk[start[1]][start[0]]:
        raise AssertionError("the arrival is blocked")
    reached = flood(start, walk)
    for row in range(H):
        for col in range(W):
            if walk[row][col] and (col, row) not in reached:
                walk[row][col] = False
    for name, (px, py) in POINTS.items():
        best = min(reached, key=lambda q: (q[0] * CELL + 4 - px) ** 2 + (q[1] * CELL + 4 - py) ** 2)
        bx, by = best[0] * CELL + 4, best[1] * CELL + 4
        distance = math.hypot(bx - px, by - py)
        if name.startswith(STAND):
            if distance > 40:
                problems.append(f"{name} is {distance:.0f}px from open ground")
            marker(name, bx, by)
        else:
            if distance > 26:
                problems.append(f"{name} is {distance:.0f}px from the nearest place to stand")
            marker(name, px, py)
    named = {m["name"]: (m["x"], m["y"]) for m in markers}
    for name, (x, b) in c.BERTHS.items():
        marker(f"{name}_at", x, b)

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
    ws = wide_start(wide, named["arrival"], 2)
    reach = flood(ws, wide) if ws else set()
    for target in WIDE_TARGETS:
        cell = wide_start(wide, named[target], 2)
        if cell is None or cell not in reach:
            problems.append(f"{target} cannot be reached from the arrival by a way 16 px wide")
    for x, y, w in HOLES:
        centre = (x + w, y + w / 2)
        if not walk[int(centre[1]) // CELL][int(centre[0]) // CELL]:
            problems.append(f"the hole at {centre} is on a blocked cell")

    if problems and not debug:
        raise AssertionError("\n".join(problems))
    for p in problems:
        print("WARNING", p)

    hazards = {"holes": [[x + w, y + w / 2, w, w / 2] for x, y, w in HOLES]}
    (ASSETS / "hazards.json").write_text(json.dumps(hazards, indent=1) + "\n")

    objects, tiles, images = [], [], {}

    def gid(name, img):
        if name not in images:
            images[name] = len(images) + 100
            img.save(ASSETS / name)
            tiles.append(dict(id=len(images) - 1, image=f"../assets/art/ledomat/{name}", imagewidth=img.width, imageheight=img.height))
        return images[name]

    def obj(name, image_name, img, x, bottom):
        objects.append(dict(id=0, name=name, gid=gid(image_name, img), x=x, y=bottom, width=img.width,
                            height=img.height, rotation=0, visible=True))

    obj("ground_backdrop", "ground.png", ground, 0, MAP_H)
    for index, (bottom, spr, x, _name) in enumerate(sprites):
        obj("ledomat_scenery", f"sprite_{index:03d}.png", spr, x, bottom + 1)
    walls = [0 if walk[y][x] else 1 for y in range(H) for x in range(W)]
    Image.new("RGBA", (CELL, CELL)).save(ASSETS / "collision.png")
    layers = [dict(id=1, name="Background", type="objectgroup", objects=[o for o in objects if o["name"] == "ground_backdrop"], visible=True, opacity=1),
              dict(id=2, name="Walls", type="tilelayer", width=W, height=H, x=0, y=0, opacity=1, visible=True, data=walls),
              dict(id=3, name="Scenery", type="objectgroup", objects=[o for o in objects if o["name"] != "ground_backdrop"], visible=True, opacity=1, draworder="topdown"),
              dict(id=4, name="Markers", type="objectgroup", objects=markers, visible=True, opacity=1)]
    everything = [o for layer in layers if layer["type"] == "objectgroup" for o in layer["objects"]]
    for i, item in enumerate(everything, 1):
        item["id"] = i
    terrain = dict(type="tileset", version="1.10", name="ledomat_terrain", tilewidth=CELL, tileheight=CELL, tilecount=1, columns=1,
                   image="../assets/art/ledomat/collision.png", imagewidth=CELL, imageheight=CELL, margin=0, spacing=0)
    objectset = dict(type="tileset", version="1.10", name="ledomat_objects", tilewidth=MAP_W, tileheight=MAP_H,
                     tilecount=len(tiles), columns=0, tiles=tiles)
    world = dict(type="map", version="1.10", tiledversion="1.11.0", orientation="orthogonal", renderorder="right-down",
                 infinite=False, width=W, height=H, tilewidth=CELL, tileheight=CELL, nextlayerid=5, nextobjectid=len(everything) + 1,
                 layers=layers, tilesets=[dict(firstgid=1, source="ledomat_terrain.tsj"), dict(firstgid=100, source="ledomat_objects.tsj")])
    for name, data in (("ledomat.tmj", world), ("ledomat_terrain.tsj", terrain), ("ledomat_objects.tsj", objectset)):
        (MAPS / name).write_text(json.dumps(data, indent=2) + "\n")
    print(f"Ledomat: {W}x{H} tiles of {CELL} px ({MAP_W}x{MAP_H}), {len(objects)} objects, {sum(walls)} blocked cells, "
          f"{len(reached)} open, {len(markers)} markers")

    if debug:
        TMP.mkdir(parents=True, exist_ok=True)
        view = ground.copy()
        for bottom, spr, x, _n in sprites:
            view.alpha_composite(spr, (int(x), int(bottom - spr.height + 1)))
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
        view.convert("RGB").save(TMP / "ledomat_walk.png")
        print("debug:", TMP / "ledomat_walk.png")


if __name__ == "__main__":
    main()
