#!/usr/bin/python3
"""The art and data of Dijkhaven's jobs (scripts/world/dijkhaven_jobs.gd), in the city's style:

- locust.png: one of BugBeard's locusts, the enemy in the mill and the harbour;
- mevrouw.png: the Wet Duck's duck, brown and white;
- clog_boat.png: the wooden shoe the player rows after her (create_dijkhaven_map.clog_boat);
- mill_sails_00.png to mill_sails_11.png: Mill Lane's sails and hub over a quarter turn, to lay
  over the mill the builder draws without them (frame 00 is the drawing's still sails);
- maps/dijkhaven_canals.json: where the clog boat can float, Mevrouw's route and the bridges.

The canal map is in the city's own pixels (add the "dijk" area's origin in the game). "water" is
one row per CANAL_CELL pixels: [start, end) runs of cells where the boat's middle may be, with
BOAT_MARGIN pixels of water left round it. The decks and the boats painted on the water are not
water. "bridges" are the rectangles the bridges cover: the boat goes under them. The duck's route
is checked against the water here, so she never swims where the player can't follow.

Writes into assets/art/dijkhaven/jobs/, which build_dijkhaven_world.py does not clear.
"""
from pathlib import Path
import json
import math
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
import create_dijkhaven_map as dm  # noqa: E402
import build_dijkhaven_world as world  # noqa: E402
from create_otpornik_concept import INK, WHITE, canvas  # noqa: E402

OUT = dm.ROOT / "assets/art/dijkhaven/jobs"
CANALS = dm.ROOT / "maps/dijkhaven_canals.json"
CANAL_CELL = 4
BOAT_MARGIN = 7
SAIL_FRAMES = 12
LOCUST, LOCUST_LIGHT, LOCUST_DARK, WING = (112, 150, 58), (150, 184, 82), (70, 96, 38), (150, 120, 60)
DUCK_BROWN, DUCK_DARK, BEAK = (150, 100, 60), (104, 66, 44), (246, 170, 60)
# Mevrouw's way from the tavern's deck to the sea locks: east under the tavern island, north
# under the bridge to the works island, round the market island and under the east bridge, then
# up to the locks.
DUCK_ROUTE = [(470, 888), (560, 892), (660, 892), (760, 884), (832, 862), (858, 812), (866, 760), (870, 712),
              (900, 670), (934, 628), (948, 596), (944, 560), (942, 540), (944, 528), (958, 512), (968, 494), (968, 470), (966, 440), (966, 390), (988, 330),
              (996, 270), (1002, 214), (1004, 172)]
BOAT_START = (470, 888)


def locust():
    """A locust the size of a cat: BugBeard breeds them big."""
    img, d = canvas(22, 15)
    d.line((7, 10, 3, 3), fill=INK, width=3)
    d.line((7, 10, 3, 3), fill=LOCUST_DARK, width=1)
    d.line((3, 3, 1, 13), fill=INK, width=2)
    d.ellipse((3, 6, 16, 11), fill=LOCUST, outline=INK)
    d.polygon([(4, 5), (14, 4), (13, 8), (5, 8)], fill=WING, outline=INK)
    d.line((6, 6, 12, 6), fill=(186, 156, 92))
    d.ellipse((14, 4, 20, 10), fill=LOCUST_LIGHT, outline=INK)
    d.point((17, 6), fill=INK)
    d.point((18, 6), fill=(230, 70, 50))
    d.line((17, 4, 20, 0), fill=INK)
    d.line((16, 4, 17, 0), fill=INK)
    for x in (9, 12, 15):
        d.line((x, 11, x - 1, 14), fill=INK)
    return img


def mevrouw():
    """The Wet Duck's duck, swimming: brown back and head, white breast."""
    img, d = canvas(20, 14)
    d.ellipse((2, 6, 15, 13), fill=WHITE, outline=INK)
    d.chord((2, 5, 15, 12), 180, 360, fill=DUCK_BROWN, outline=INK)
    d.line((4, 8, 12, 8), fill=DUCK_DARK)
    d.polygon([(1, 7), (3, 4), (4, 8)], fill=DUCK_DARK, outline=INK)
    d.ellipse((11, 1, 18, 8), fill=DUCK_BROWN, outline=INK)
    d.point((15, 3), fill=INK)
    d.polygon([(17, 4), (20, 5), (17, 6)], fill=BEAK, outline=INK)
    d.line((12, 7, 17, 7), fill=WHITE)
    return img


def sails():
    """Mill Lane's sails turning: they go round against the clock, as Dutch sails do."""
    step = (math.pi / 2) / SAIL_FRAMES
    return [dm.mill_sails(.78 - k * step, 1.15) for k in range(SAIL_FRAMES)]


def water_mask():
    water = ImageChops.subtract(dm.mask_of(dm.RING), dm.LAND)
    d = ImageDraw.Draw(water)
    for x0, y0, x1, y1 in world.DECKS:
        d.rectangle((x0, y0, x1, y1), fill=0)
    # the boats and barges painted on the water, as town() puts them (flat, centred, on their foot)
    for x, foot, s in ((484, 432, dm.clog_boat()), (992, 572, dm.barge(dm.COPPER_DARK, "cheese")), (812, 960, dm.barge(dm.TILES_DARK, "tulips")),
                       (560, 640, dm.barge(dm.BROWN_DARK, "cheese")), (1050, 186, dm.clog_boat()), (1386, 560, dm.clog_boat())):
        left, top = int(x - s.width / 2), foot - s.height
        bx0, by0, bx1, by1 = s.getchannel("A").getbbox()
        d.rectangle((left + bx0, top + by0, left + bx1, top + by1), fill=0)
    return water.filter(ImageFilter.MinFilter(2 * BOAT_MARGIN + 1))


def bridges():
    out = []
    for x, y in ((220, 500), (488, 486), (972, 456), (864, 738), (1366, 462)):
        a, b = dm.spans(x, y, True)
        s = dm.across(b - a + 20)
        out.append([a - 10, y - 26, s.width, s.height])
    for x, y in ((356, 612), (680, 644), (810, 302), (560, 166), (1142, 188)):
        a, b = dm.spans(x, y, False)
        s = dm.draw(b - a + 16)
        out.append([x - 24, b + 8 - s.height, s.width, s.height])
    return out


def runs(mask):
    rows = []
    for cy in range(0, dm.H, CANAL_CELL):
        row, start = [], None
        for cx in range(0, dm.W // CANAL_CELL + 1):
            px = cx * CANAL_CELL + CANAL_CELL // 2
            py = cy + CANAL_CELL // 2
            wet = px < dm.W and py < dm.H and mask.getpixel((px, py)) > 0
            if wet and start is None:
                start = cx
            elif not wet and start is not None:
                row.append([start, cx])
                start = None
        rows.append(row)
    return rows


def wet(rows, x, y):
    """The game's test (DijkhavenJobs.wet): is the cell under (x, y) in a run of water?"""
    row, col = int(y // CANAL_CELL), int(x // CANAL_CELL)
    return 0 <= row < len(rows) and any(a <= col < b for a, b in rows[row])


def check_route(rows):
    for (ax, ay), (bx, by) in zip(DUCK_ROUTE, DUCK_ROUTE[1:]):
        steps = max(1, int(math.hypot(bx - ax, by - ay) / 2))
        for k in range(steps + 1):
            x, y = ax + (bx - ax) * k / steps, ay + (by - ay) * k / steps
            assert wet(rows, x, y), f"the duck's route leaves the water at ({x:.0f}, {y:.0f})"


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    locust().save(OUT / "locust.png")
    mevrouw().save(OUT / "mevrouw.png")
    dm.clog_boat().save(OUT / "clog_boat.png")
    for k, frame in enumerate(sails()):
        frame.save(OUT / f"mill_sails_{k:02d}.png")
    mask = water_mask()
    rows = runs(mask)
    check_route(rows)
    assert wet(rows, *BOAT_START)
    data = {"cell": CANAL_CELL, "water": rows, "bridges": bridges(), "route": [list(p) for p in DUCK_ROUTE],
            "start": list(BOAT_START)}
    CANALS.write_text(json.dumps(data, separators=(",", ":")) + "\n")
    if "--debug" in sys.argv:
        view = Image.open(dm.OUT / "dijkhaven_map_clean.png").convert("RGBA")
        tint = Image.new("RGBA", view.size, (255, 0, 255, 90))
        view.paste(tint, (0, 0), mask)
        dd = ImageDraw.Draw(view)
        dd.line([tuple(p) for p in DUCK_ROUTE], fill=(255, 255, 0), width=2)
        for x, y, w, h in data["bridges"]:
            dd.rectangle((x, y, x + w, y + h), outline=(0, 255, 255))
        view.save("/dev/shm/dijkhaven_canals.png")
    print(f"dijkhaven jobs: {SAIL_FRAMES} sail frames, canal map {len(data['water'])} rows, route of {len(DUCK_ROUTE)} points")


if __name__ == "__main__":
    main()
