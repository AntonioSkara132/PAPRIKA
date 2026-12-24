#!/usr/bin/python3
"""Builds the walkable Dijkhaven (DijkhavenWorld) from the approved drawing: maps/dijkhaven.tmj,
dijkhaven_terrain.tsj, dijkhaven_objects.tsj and the art in assets/art/dijkhaven/.

Two areas, at the size people are drawn at:
- "dijk": the city (tools/create_dijkhaven_map.py). Open ground: the four islands, the bridges
  between them, the tavern's deck, the harbour's deck and piers, and the Lasta's landing with the
  road to the West Gate. The three bridges out into the polder are shut. What nobody can walk
  near is painted into the ground.
- "inn": inside De Natte Eend (tools/create_dijkhaven_tavern.py).
Markers: "dijk_*_at" and "inn_*_at", see POINTS and INN_POINTS. Run with --debug to write
/dev/shm/dijkhaven_map.png.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_flagship_world as bf  # noqa: E402
import create_dijkhaven_map as dm  # noqa: E402
import create_dijkhaven_tavern as inn  # noqa: E402

ASSETS = dm.ROOT / "assets/art/dijkhaven"
# across (x, y, east-west?) the canals inside the ring, and the one to the Lasta
BRIDGES = [(220, 500, True), (488, 486, True), (972, 456, True), (864, 738, True),
           (356, 612, False), (680, 644, False), (810, 302, False)]
DECKS = [(384, 806, 610, 868), (910, 790, 1120, 858), (934, 846, 958, 902), (1006, 846, 1030, 890), (1078, 846, 1102, 902)]
LANDING = [(14, 512), (120, 506), (212, 488), (212, 514), (160, 528), (150, 572), (14, 572)]

POINTS = {
    # the landing
    "mc": (124, 532), "donat": (104, 542), "opto": (144, 540), "veki": (72, 526), "lasta": (108, 514),
    # doors
    "food": (566, 438), "clothes": (872, 436), "forge": (1042, 432), "tavern": (477, 784), "works": (1238, 400),
    "townhall": (706, 446), "chapel": (865, 254), "post": (412, 478), "mill": (484, 292), "board": (588, 464),
    "fountain": (714, 532), "locks": (914, 262), "crane": (966, 834), "gate_out": (232, 502),
    # who stands where
    "kroon": (290, 500), "guard_1": (262, 486), "guard_2": (262, 518), "guard_3": (658, 452), "guard_4": (1262, 408),
    "herring": (786, 550), "tulips": (650, 558), "angler": (1018, 880), "washer": (612, 246), "child": (700, 618),
    "gardener": (640, 612), "smith": (1090, 432), "sailor_1": (1062, 852), "sailor_2": (1080, 862), "sailor_3": (1090, 846),
    "terrace_1": (466, 852), "terrace_2": (528, 852),
    # the rounds people walk
    "carry_1": (606, 474), "carry_2": (540, 790), "carry_3": (780, 744), "carry_4": (1010, 762),
    "roll_1": (1052, 822), "roll_2": (930, 764), "roll_3": (600, 790),
    "crate_1": (946, 872), "crate_2": (1010, 804), "crate_3": (1140, 784),
    "sweep_1": (616, 534), "sweep_2": (706, 566), "sweep_3": (820, 516), "sweep_4": (760, 470),
    "lamp_1": (336, 486), "lamp_2": (452, 494), "lamp_3": (618, 452), "lamp_4": (806, 456), "lamp_5": (776, 272), "lamp_6": (616, 292),
    "post_1": (420, 344), "post_2": (690, 250), "post_3": (850, 440), "post_4": (1080, 460), "post_5": (1180, 592),
    "eng_1": (1180, 438), "eng_2": (1098, 346), "eng_3": (1250, 480),
    "walk_1": (356, 540), "walk_2": (360, 690), "walk_3": (690, 740), "walk_4": (690, 590),
    "east_1": (1240, 640), "east_2": (1120, 744), "east_3": (1140, 470),
}
INN_POINTS = {"mc": (192, 206), "donat": (172, 208), "opto": (212, 208), "door": (192, 218), "keeper": (76, 90), "bar": (96, 144),
              "corrie": (266, 152), "huib": (306, 150), "bram": (244, 178), "fenna": (324, 184), "argue": (290, 186),
              "joost": (152, 140), "sailor": (46, 214), "sailor_2": (110, 210), "darts": (276, 96), "stove": (340, 112), "window": (192, 96)}


def city():
    img, sprites = dm.town()
    walk = dm.LAND.filter(ImageFilter.MinFilter(9))
    d = ImageDraw.Draw(walk)
    d.polygon(LANDING, fill=255)
    for x, y, horizontal in BRIDGES:
        a, b = dm.spans(x, y, horizontal)
        d.rectangle((a - 14, y - 13, b + 14, y + 6) if horizontal else (x - 13, a - 14, x + 13, b + 14), fill=255)
    for x0, y0, x1, y1 in DECKS:
        inset = 3 if x1 - x0 > 40 else 0      # a pier is open to its edges, or two could not pass
        d.rectangle((x0 + inset, y0 + 3, x1 - inset, y1 - 5), fill=255)
    for foot, s, x, _label, flat, solid in sprites:
        if not solid or flat:
            continue
        inset = s.width // 2 - 5 if solid == 6 and s.width >= 28 and s.height >= 40 else 3    # a tree: its trunk
        if solid == 34:                                                                      # a crane: its house, not its arm
            d.rectangle((x + 33, foot - solid, x + 75, foot), fill=0)
            continue
        if s.height > 90 and s.width > 80 and solid == 18:
            inset = s.width // 2 - 20                                                        # the mill: its foot
        d.rectangle((x + inset, foot - solid, x + s.width - 1 - inset, foot), fill=0)
    # what stands where nobody walks is part of the ground
    near = walk.filter(ImageFilter.MaxFilter(21))
    scenery = []
    for foot, s, x, _label, flat, solid in sorted(sprites, key=lambda t: t[0]):
        if solid is None:
            continue                                      # people are the world's
        if not flat:
            dm.shadow(img, x + 2, foot - 4, x + s.width - 2, foot + 4)
        seen = near.crop((max(0, x), max(0, int(foot) - s.height), min(dm.W, x + s.width), min(dm.H, int(foot) + 4)))
        if flat is True or seen.getbbox() is None or x < 0 or foot - s.height < 0:
            img.alpha_composite(s, (max(0, x), max(0, int(foot - s.height))), (max(0, -x), max(0, int(s.height - foot))))
        else:
            scenery.append((int(foot), x, s))
    area = bf.Area(img, walk, {f"dijk_{k}_at": v for k, v in POINTS.items()}, scenery)
    area.pockets = True          # the strips behind the houses may be cut off
    return area


def tavern():
    img = inn.room()
    walk = Image.new("L", img.size, 0)
    d = ImageDraw.Draw(walk)
    d.rectangle((10, inn.WALL + 2, inn.W - 11, inn.H - 10), fill=255)
    d.rectangle((180, inn.H - 20, 204, inn.H - 2), fill=255)
    scenery = []
    for foot, s, x, solid in inn.props():
        if solid:
            d.rectangle((x + 2, foot - solid, x + s.width - 3, foot), fill=0)
        scenery.append((foot, x, s))
    return bf.Area(img, walk, {f"inn_{k}_at": v for k, v in INN_POINTS.items()}, scenery)


if __name__ == "__main__":
    bf.build_map({"dijk": city, "inn": tavern}, ASSETS, "dijkhaven")
