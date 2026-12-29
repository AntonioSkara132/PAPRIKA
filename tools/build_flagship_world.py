"""Builds the map of Sevina's flagship, boarded after the fleet battle over Phoenix
(FlagshipWorld): maps/flagship.tmj, flagship_terrain.tsj, flagship_objects.tsj and the art
in assets/art/flagship/.

The flagship is its own world (Main routes "phoenix" there while the boarding is on), so
its rooms are areas laid out on their own map, each drawn at game size (scale 1) by its
approved concept script and made walkable from the same shapes:
- hangar: tools/create_hangar_concept.py. The backdrop is its floor, walls, pads and
  breaches; the escorts, crates and explosives stand on it as scenery sprites that sort
  with the actors ("flagship_scenery"), and the people are actors the world spawns.

Markers ("<name>" points, read by FlagshipWorld) are given in the area's own pixels:
- hangar_mc_at, hangar_donat_at, hangar_opto_at: the party, in the Lasta's breach.
- hangar_malko_at, hangar_stipki_at, hangar_bojko_at, hangar_dvornik_at and
  hangar_breecian_1..4_at: the Breecians, in their warship's breach.
- hangar_w1_at, hangar_w1b_at, hangar_w2_at, hangar_w2b_at, hangar_w3_at, hangar_w3b_at:
  where each wave of the Republic's soldiers comes from.
- hangar_rect_origin / hangar_rect_end: the area (the camera stays in it).
Every "_at" marker must be on open ground, and the area must be one connected piece; the
build fails otherwise. Run with --debug to write /dev/shm/flagship_map.png showing
the blocked cells and the markers.
"""
from __future__ import annotations

from collections import deque
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

import create_armoury_gpt_concept as ar
import create_brain_gpt_concept as br
import create_bridge_gpt_concept as bg
import create_gun_gallery_gpt_concept as gg
import create_hangar_concept as hc

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets/art/flagship"
MAPS = ROOT / "maps"
CELL = 8
MARGIN = 32


class Area:
    def __init__(self, img, walk, points, scenery):
        self.img = img
        self.walk = walk          # "L" image, 255 = open
        self.points = points      # marker -> (x, y) in the area's pixels
        self.scenery = scenery    # [(foot_y, x_left, sprite)]


def hangar() -> Area:
    img = hc.backdrop()
    walk = Image.new("L", img.size, 0)
    wd = ImageDraw.Draw(walk)
    wd.rectangle((8, hc.WALL_H + 2, hc.W - 9, hc.H - 1), fill=255)
    for box in hc.FLAT_BLOCKS:
        wd.rectangle(box, fill=0)
    scenery = []
    for foot_y, x, sprite, block in hc.props():
        wd.rectangle(block, fill=0)
        scenery.append((foot_y, x, sprite))
    for cx in hc.BREACHES.values():          # the torn hull is shut but for the gangway
        wd.polygon([(x, y - 4) for x, y in hc.breach_hole(cx)], fill=0)
        wd.rectangle((cx - 10, hc.H - 40, cx + 10, hc.H - 1), fill=255)
    lasta, breecia = hc.BREACHES["lasta"], hc.BREACHES["breecia"]
    points = {
        "hangar_mc_at": (lasta, 294), "hangar_donat_at": (lasta - 26, 288), "hangar_opto_at": (lasta + 26, 288),
        "hangar_malko_at": (breecia, 294), "hangar_stipki_at": (breecia - 26, 288), "hangar_bojko_at": (breecia + 26, 288),
        "hangar_dvornik_at": (breecia + 66, 304),
        "hangar_breecian_1_at": (breecia - 66, 304), "hangar_breecian_2_at": (breecia - 46, 280),
        "hangar_breecian_3_at": (breecia + 46, 280), "hangar_breecian_4_at": (breecia + 86, 316),
        "hangar_w1_at": (300, 120), "hangar_w1b_at": (300, 196),
        "hangar_w2_at": (128, 194), "hangar_w2b_at": (300, 100),
        "hangar_w3_at": (472, 194), "hangar_w3b_at": (300, 100),
        # The two step-ladders drawn in the hangar: the left one up to the gun deck,
        # the right one up to the armoury.
        "hangar_ladder_gg_at": (203, 178), "hangar_ladder_arm_at": (547, 290),
    }
    return Area(img, walk, points, scenery)


def gun_gallery() -> Area:
    """The gun deck (tools/create_gun_gallery_gpt_concept.py, approved): the hull wall and
    its five cannons along the top, doors at both ends, the shell cart's rail across the
    floor, a railing and the sill along the bottom."""
    img = gg.build().convert("RGBA")
    walk = Image.new("L", img.size, 0)
    wd = ImageDraw.Draw(walk)
    wd.rectangle((20, 70, gg.W - 21, 226), fill=255)                 # the deck
    wd.rectangle((0, 150, gg.W - 1, 183), fill=255)                  # through both doors
    for x in gg.GUNS:                                                 # the guns and their runners
        wd.rectangle((x - 40, 66, x + 40, 84), fill=0)
        for dx in (-25, 25):
            wd.rectangle((x + dx - 3, 84, x + dx + 3, 120), fill=0)
    for box in ((147, 152, 205, 174),                                  # sandbags
                (456, 135, 489, 158), (433, 143, 464, 166),            # crates
                (33, 205, 92, 226), (571, 219, 602, 226),
                (349, 186, 413, 226)):                                 # the shell cart
        wd.rectangle(box, fill=0)
    points = {
        "gg_mc_at": (44, 166), "gg_donat_at": (60, 150), "gg_opto_at": (60, 182),
        "gg_gunner_at": (470, 104), "gg_samurai_at": (390, 150), "gg_bosun_at": (540, 196),
        "gg_w1_at": (300, 104), "gg_w2_at": (560, 150), "gg_exit_at": (626, 166),
        "gg_hatch_at": (300, 218),                                     # the stairwell up from the hangar
    }
    return Area(img, walk, points, [])


def armoury() -> Area:
    """The armoury (tools/create_armoury_gpt_concept.py, approved): weapon racks and the
    blast door to the Brain along the back wall, the door to the gun deck on the left,
    armour stands, stores, a workbench, a grindstone and a locked cage on the floor."""
    img = ar.build().convert("RGBA")
    walk = Image.new("L", img.size, 0)
    wd = ImageDraw.Draw(walk)
    wd.rectangle((22, 74, ar.W - 23, 266), fill=255)                  # the floor
    wd.rectangle((0, 148, 30, 186), fill=255)                         # the door to the gun deck
    for box in ((24, 74, 142, 134),                                    # the armour stands
                (452, 84, 532, 132),                                   # barrels, crates, shells
                (364, 132, 422, 152),                                  # sandbags
                (132, 172, 190, 212),                                  # crates
                (44, 222, 176, 264),                                   # the workbench
                (190, 218, 232, 266),                                  # the grindstone
                (420, 194, 532, 268)):                                 # the cage
        wd.rectangle(box, fill=0)
    points = {
        "arm_door_at": (14, 166), "arm_exit_at": (280, 82),
        "arm_hatch_at": (318, 256),                                    # the stairwell up from the hangar
        "arm_malko_at": (230, 150), "arm_stipki_at": (196, 122), "arm_bojko_at": (250, 192), "arm_dvornik_at": (204, 236),
        "arm_w1_at": (330, 104), "arm_w2_at": (410, 176),
        "arm_maiden_at": (300, 100), "arm_warden_at": (360, 112), "arm_fencer_at": (258, 104),
    }
    return Area(img, walk, points, [])


def brain() -> Area:
    """The Brain (tools/create_brain_gpt_concept.py, approved): the platform over the
    machine, the lamp-block screen and lever bank at its top edge (Misko's), the catwalk
    up from the bottom edge (from the armoury's blast door) and the one to the stairs up
    to the bridge on the right."""
    img = br.build().convert("RGBA")
    walk = Image.new("L", img.size, 0)
    wd = ImageDraw.Draw(walk)
    wd.polygon(br.RIM, fill=255)
    wd.line(br.RIM + [br.RIM[0]], fill=0, width=9)                     # the rail all round
    wd.rectangle((262, br.PB - 8, 298, br.H - 1), fill=255)            # the bottom catwalk, through its gap
    wd.rectangle((br.PR - 8, 158, 552, 188), fill=255)                 # the right catwalk, through its gap
    wd.rectangle((186, 84, 374, 118), fill=0)                          # the lever bank
    b = br.PB
    points = {
        "brain_entry_at": (280, 318), "brain_mc_at": (280, b + 18), "brain_donat_at": (258, b - 14), "brain_opto_at": (302, b - 14),
        "brain_malko_at": (214, b - 18), "brain_stipki_at": (160, b - 14), "brain_bojko_at": (346, b - 18), "brain_dvornik_at": (400, b - 14),
        "brain_a1_at": (120, 130), "brain_a2_at": (440, 130), "brain_a3_at": (210, 160), "brain_a4_at": (350, 160),
        "brain_a5_at": (112, 196), "brain_a6_at": (448, 196), "brain_a7_at": (250, 132), "brain_a8_at": (310, 132),
        "brain_stairs_at": (530, 172), "brain_misko_at": (280, 128),
    }
    return Area(img, walk, points, [])


def bridge() -> Area:
    """The bridge (tools/create_bridge_gpt_concept.py, approved): the floor inside the
    cream galleries, the stairs up from the Brain at the bottom; the dais with the command
    table, the two big screens with their consoles, the console desks, the spear racks,
    the escape pod's hatch and the breach shut the way."""
    img = bg.build().convert("RGBA")
    walk = Image.new("L", img.size, 0)
    wd = ImageDraw.Draw(walk)
    half = [(123, 72), (20, 122), (20, 280), (82, 314)]
    wd.polygon(half + [(bg.W - x, y) for x, y in reversed(half)], fill=255)
    wd.rectangle((252, 300, 308, bg.H - 1), fill=255)                  # the stairs from the Brain
    for box in ((190, 56, 370, 148),                                   # the dais and command table
                (16, 96, 96, 166), (464, 96, 544, 166),                # the big screens
                (112, 104, 180, 136), (380, 104, 448, 136),            # top consoles and stools
                (140, 252, 182, 276), (378, 252, 420, 276),            # lower consoles
                (58, 248, 112, 288), (486, 186, 540, 228),             # spear racks
                (446, 228, 548, 300),                                  # the escape pod's hatch (and the nook beside it)
                (0, 166, 48, 248)):                                    # the breach
        wd.rectangle(box, fill=0)
    points = {
        "bridge_entry_at": (280, 326), "bridge_mc_at": (280, 288), "bridge_sevina_at": (280, 166),
        "bridge_pod_at": (432, 226), "bridge_exit_at": (280, 334),
    }
    return Area(img, walk, points, [])


AREAS = {"hangar": hangar, "gun_gallery": gun_gallery, "armoury": armoury, "brain": brain, "bridge": bridge}


def main():
    build_map(AREAS, ASSETS, "flagship")


def build_map(makers, assets, name, gap=MARGIN * 2, beside=None):
    """Lays out the areas `makers` gives (name -> function returning an Area) one under
    another and writes maps/<name>.tmj, <name>_terrain.tsj, <name>_objects.tsj and the art in
    `assets` (cleared first). Other worlds' builders use it too (build_coyote_raid_world.py).
    `gap`: pixels between two areas; a small room needs more, or the next one shows on the screen.
    `beside`: area -> (another area, pixels between): it lies to the right of that one instead."""
    map_name = name
    debug = "--debug" in sys.argv
    assets.mkdir(parents=True, exist_ok=True)
    for old in assets.glob("*.png"):
        old.unlink()
    areas = {area_name: make() for area_name, make in makers.items()}
    origins, y = {}, MARGIN
    beside = beside or {}
    for name, a in areas.items():                 # one under another, cell-aligned
        if name in beside:
            left, space = beside[name]
            origins[name] = ((origins[left][0] + areas[left].img.width + space) // CELL * CELL, origins[left][1])
            continue
        origins[name] = (MARGIN, y)
        y += (a.img.height + gap) // CELL * CELL
    map_w = (max(origins[n][0] + a.img.width for n, a in areas.items()) + MARGIN + CELL - 1) // CELL * CELL
    map_h = (y + CELL - 1) // CELL * CELL
    assert map_h < 3990, "actors' depth is z_index 100 + y and stops at 4096"
    W, H = map_w // CELL, map_h // CELL

    walk = [[False] * W for _ in range(H)]
    owner = {}
    for row in range(H):
        for col in range(W):
            x, y = col * CELL + CELL // 2, row * CELL + CELL // 2
            for name, a in areas.items():
                ox, oy = origins[name]
                sx, sy = x - ox, y - oy
                if 0 <= sx < a.img.width and 0 <= sy < a.img.height:
                    owner[(col, row)] = name
                    walk[row][col] = all(0 <= sx + dx < a.img.width and 0 <= sy + dy < a.img.height
                                         and a.walk.getpixel((sx + dx, sy + dy))
                                         for dx, dy in ((0, 0), (-2, 0), (2, 0), (0, -2), (0, 2)))
    # A body's 8 x 6 box catches on a one-cell passage: keep only cells in an open 2 x 2.
    wide = [[False] * W for _ in range(H)]
    for row in range(H - 1):
        for col in range(W - 1):
            if walk[row][col] and walk[row][col + 1] and walk[row + 1][col] and walk[row + 1][col + 1]:
                wide[row][col] = wide[row][col + 1] = wide[row + 1][col] = wide[row + 1][col + 1] = True
    walk = wide

    def flood(start):
        seen, todo = {start}, deque([start])
        while todo:
            cx, cy = todo.popleft()
            for n in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                if n not in seen and 0 <= n[0] < W and 0 <= n[1] < H and walk[n[1]][n[0]]:
                    seen.add(n)
                    todo.append(n)
        return seen

    markers, problems = [], []

    def marker(name, x, y):
        markers.append(dict(id=0, name=name, type="marker", point=True, x=x, y=y, width=0, height=0, visible=True))

    for name, a in areas.items():
        ox, oy = origins[name]
        cells = [c for c, o in owner.items() if o == name and walk[c[1]][c[0]]]
        first = next(iter(a.points.values()))
        start = min(cells, key=lambda q: (q[0] * CELL + 4 - ox - first[0]) ** 2 + (q[1] * CELL + 4 - oy - first[1]) ** 2)
        reached = flood(start)
        dropped = [c for c in cells if c not in reached]
        if len(dropped) > 6 and not getattr(a, "pockets", False):
            problems.append(f"{name}: {len(dropped)} open cells are cut off from the rest")
        for c in dropped:
            walk[c[1]][c[0]] = False
        for pname, (px, py) in a.points.items():
            x, y = ox + px, oy + py
            best = min(reached, key=lambda q: (q[0] * CELL + 4 - x) ** 2 + (q[1] * CELL + 4 - y) ** 2)
            bx, by = best[0] * CELL + 4, best[1] * CELL + 4
            if math.hypot(bx - x, by - y) > 24:
                problems.append(f"{pname} is {math.hypot(bx - x, by - y):.0f}px from open ground")
            marker(pname, bx, by + 2)              # the body's box wholly inside the cell
        marker(f"{name}_rect_origin", ox, oy)
        marker(f"{name}_rect_end", ox + a.img.width, oy + a.img.height)
    if problems and not debug:
        raise AssertionError("\n".join(problems))
    for p in problems:
        print("WARNING", p)

    objects, tiles, images = [], [], {}

    def gid(image_name, img):
        if image_name not in images:
            images[image_name] = len(images) + 100
            img.save(assets / image_name)
            tiles.append(dict(id=len(images) - 1, image=f"../assets/art/{assets.name}/{image_name}",
                              imagewidth=img.width, imageheight=img.height))
        return images[image_name]

    def obj(name, image_name, img, x, bottom):
        objects.append(dict(id=0, name=name, gid=gid(image_name, img), x=x, y=bottom, width=img.width,
                            height=img.height, rotation=0, visible=True))

    for name, a in areas.items():
        ox, oy = origins[name]
        obj("ground_backdrop", f"area_{name}.png", a.img, ox, oy + a.img.height)
        for index, (foot_y, x, sprite) in enumerate(sorted(a.scenery, key=lambda t: t[0])):
            obj("flagship_scenery", f"{name}_prop_{index:02d}.png", sprite, ox + x, oy + foot_y)

    blockers = [0 if walk[r][c] else 1 for r in range(H) for c in range(W)]
    Image.new("RGBA", (CELL, CELL)).save(assets / "collision.png")
    layers = [dict(id=1, name="Background", type="objectgroup", objects=[o for o in objects if o["name"] == "ground_backdrop"], visible=True, opacity=1),
              dict(id=2, name="Walls", type="tilelayer", width=W, height=H, x=0, y=0, opacity=1, visible=True, data=blockers),
              dict(id=3, name="Town", type="objectgroup", objects=[o for o in objects if o["name"] != "ground_backdrop"], visible=True, opacity=1, draworder="topdown"),
              dict(id=4, name="Markers", type="objectgroup", objects=markers, visible=True, opacity=1)]
    everything = [o for layer in layers if layer["type"] == "objectgroup" for o in layer["objects"]]
    for i, item in enumerate(everything, 1):
        item["id"] = i
    terrain = dict(type="tileset", version="1.10", name=f"{map_name}_terrain", tilewidth=CELL, tileheight=CELL, tilecount=1, columns=1,
                   image=f"../assets/art/{assets.name}/collision.png", imagewidth=CELL, imageheight=CELL, margin=0, spacing=0)
    objectset = dict(type="tileset", version="1.10", name=f"{map_name}_objects", tilewidth=map_w, tileheight=map_h,
                     tilecount=len(tiles), columns=0, tiles=tiles)
    world = dict(type="map", version="1.10", tiledversion="1.11.0", orientation="orthogonal", renderorder="right-down",
                 infinite=False, width=W, height=H, tilewidth=CELL, tileheight=CELL, nextlayerid=5, nextobjectid=len(everything) + 1,
                 layers=layers, tilesets=[dict(firstgid=1, source=f"{map_name}_terrain.tsj"), dict(firstgid=100, source=f"{map_name}_objects.tsj")])
    for file_name, data in ((f"{map_name}.tmj", world), (f"{map_name}_terrain.tsj", terrain), (f"{map_name}_objects.tsj", objectset)):
        (MAPS / file_name).write_text(json.dumps(data, indent=2) + "\n")
    print(f"{map_name}: {W}x{H} tiles of {CELL} px, {len(objects)} objects, {sum(blockers)} blocked cells, {len(markers)} markers")

    if debug:
        view = Image.new("RGBA", (map_w, map_h), (0, 0, 0, 255))
        for name, a in areas.items():
            ox, oy = origins[name]
            view.alpha_composite(a.img, (ox, oy))
            for foot_y, x, sprite in sorted(a.scenery, key=lambda t: t[0]):
                view.alpha_composite(sprite, (ox + x, oy + foot_y - sprite.height))
        layer = Image.new("RGBA", view.size, (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        for row in range(H):
            for col in range(W):
                if not walk[row][col]:
                    ld.rectangle((col * CELL, row * CELL, col * CELL + CELL - 1, row * CELL + CELL - 1), fill=(255, 0, 0, 80))
        for m in markers:
            ld.ellipse((m["x"] - 2, m["y"] - 2, m["x"] + 2, m["y"] + 2), fill=(0, 255, 0, 255))
            if not m["name"].endswith(("_rect_origin", "_rect_end")):
                ld.text((m["x"] + 3, m["y"] - 4), m["name"].replace("hangar_", ""), fill=(255, 255, 255, 255))
        view.alpha_composite(layer)
        view.convert("RGB").resize((map_w * 2, map_h * 2), Image.NEAREST).save(f"/dev/shm/{map_name}_map.png")


if __name__ == "__main__":
    main()
