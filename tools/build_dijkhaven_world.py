#!/usr/bin/python3
"""Builds the walkable Dijkhaven (DijkhavenWorld) from the approved drawing: maps/dijkhaven.tmj,
dijkhaven_terrain.tsj, dijkhaven_objects.tsj and the art in assets/art/dijkhaven/.

The areas, at the size people are drawn at:
- "dijk": the city (tools/create_dijkhaven_map.py). Open ground: the four islands, the bridges
  between them, the tavern's deck, the harbour's deck and piers, and the Lasta's landing with the
  road to the West Gate. The three bridges out into the polder are shut. What nobody can walk
  near is painted into the ground.
- "inn": inside De Natte Eend (tools/create_dijkhaven_tavern.py).
- "wrap": the packing room behind Mašnica's gift shop (tools/create_masnica_room.py).
- "brig": the brig of Greblo's cruiser, where the Lastans are held after they surrender
  (tools/create_cruiser_brig.py).
- "deck": the rest of the cruiser's deck, the way out after BugBeard's hit
  (tools/create_cruiser_deck.py).
- "escort": inside the stolen escort (tools/create_escort_interior_concept.py).
- "stage": the top of HeeMob's ship, a stage with a giant record (tools/create_heemob_art.py).
New areas go last, so that the earlier ones keep their places in saved games.
Markers: "dijk_*_at", "inn_*_at", "wrap_*_at", "brig_*_at" and "deck_*_at", see POINTS, INN_POINTS, WRAP_POINTS,
BRIG_POINTS and DECK_POINTS. Mill Lane's mill is built
without its sails: the game lays them over it, turning once the mill is cleared
(tools/create_dijkhaven_jobs_art.py). Run with --debug to write /dev/shm/dijkhaven_map.png.
"""
import sys
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_flagship_world as bf  # noqa: E402
import create_dijkhaven_map as dm  # noqa: E402
import create_dijkhaven_tavern as inn  # noqa: E402
import create_masnica_room as wrap  # noqa: E402
import create_cruiser_brig as brig_art  # noqa: E402
import create_cruiser_deck as deck_art  # noqa: E402
import create_escort_interior_concept as escort_art  # noqa: E402
import create_heemob_art as heemob_art  # noqa: E402

ASSETS = dm.ROOT / "assets/art/dijkhaven"
STAGE_POINTS = {"entry": (128, 190), "party": (146, 210), "middle": (292, 184), "heemob": (400, 184)}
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
    # the city's jobs (DijkhavenJobs): who gives them, the clog boat on the tavern's deck, the
    # sailors' rowing boat under the pier, Mevrouw home again, Joost hiding at the Lasta
    "miller": (516, 300), "foreman": (934, 812), "griet": (842, 266), "sander": (896, 272), "boat": (470, 860),
    "plant": (1018, 884), "duck_home": (560, 848), "joost_hide": (56, 544),
    # Mašnica's gift-wrapping shop on the square (the headhunter's front): its window, and her
    "gifts": (922, 438), "masnica": (938, 442),
}
INN_POINTS = {"mc": (192, 206), "donat": (172, 208), "opto": (212, 208), "door": (192, 218), "keeper": (76, 90), "bar": (96, 144),
              "corrie": (266, 152), "huib": (306, 150), "bram": (244, 178), "fenna": (324, 184), "argue": (290, 186),
              "joost": (152, 140), "sailor": (46, 214), "sailor_2": (110, 210), "darts": (276, 96), "stove": (340, 112), "window": (192, 96),
              "night": (176, 150)}
# the brig on Greblo's cruiser: the cell, the interrogation room, the corridor
BRIG_POINTS = {"mc": (116, 140), "opto": (66, 150), "donat": (164, 140), "cell_door": (172, 204), "seat": (428, 158),
               "sevina": (428, 102), "greblo": (476, 146), "guard_1": (394, 202), "guard_2": (454, 202), "guard_3": (532, 236),
               "guard_4": (232, 214), "door_out": (546, 236)}
# the deck of Greblo's cruiser, the way out after BugBeard's hit (CruiserEscape)
DECK_POINTS = {"mc": (632, 380), "opto": (652, 366), "donat": (652, 396), "bunks": (690, 230), "catwalk": (792, 188),
               "watch": (1052, 190), "sick": (1430, 290), "veki_side": (1500, 288), "sick_back": (1462, 322),
               "forward": (1600, 364), "galley": (1462, 432), "raja": (1560, 540), "raja_out": (1482, 612),
               "hangar": (1690, 492), "greblo": (1880, 700), "escort": (1740, 662), "stores": (1480, 720),
               "wardroom": (160, 740), "laundry": (440, 600), "pumps": (440, 790), "lower": (690, 640),
               "chart": (1720, 260), "bridge_stairs": (1908, 364)}
# the stolen escort in flight (EscortFlight), in the deck's own pixels
ESCORT_POINTS = {"mc": (176, 156), "opto": (204, 170), "donat": (330, 104), "bunk_side": (296, 100), "helm": (411, 122),
                 "veki_talk": (392, 124), "cards": (268, 104), "greblo": (218, 156), "engines": (82, 120), "rack": (134, 88),
                 "washroom": (262, 168), "gun": (299, 160), "map": (396, 92), "ramp": (168, 180)}
WRAP_POINTS = {"mc": (260, 296), "opto": (238, 298), "donat": (284, 298), "door": (260, 322), "seat": (260, 126), "rug": (260, 196)}


def city():
    dm.MILL_LANE_SAILS = False          # DijkhavenJobs turns them (tools/create_dijkhaven_jobs_art.py)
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


def packing_room():
    img = wrap.room()
    walk = wrap.floor_mask()
    d = ImageDraw.Draw(walk)
    d.rectangle((0, wrap.H - 6, wrap.W, wrap.H), fill=0)
    scenery = []
    for foot, s, x, solid in wrap.props():
        d.rectangle((x + 2, foot - solid, x + s.width - 3, foot), fill=0)
        scenery.append((foot, x, s))
    return bf.Area(img, walk, {f"wrap_{k}_at": v for k, v in WRAP_POINTS.items()}, scenery)


def cruiser_brig():
    walk = brig_art.floor_mask()
    d = ImageDraw.Draw(walk)
    scenery = []
    for foot, s, x, solid in brig_art.props():
        if solid:
            d.rectangle((x + 2, foot - solid, x + s.width - 3, foot), fill=0)
        scenery.append((foot, x, s))
    area = bf.Area(brig_art.room(), walk, {f"brig_{k}_at": v for k, v in BRIG_POINTS.items()}, scenery)
    area.pockets = True          # the cell is locked
    return area


def cruiser_deck():
    walk = deck_art.floor_mask()
    d = ImageDraw.Draw(walk)
    scenery = []
    for foot, s, x, solid in deck_art.props():
        if solid:
            d.rectangle((x + 2, foot - solid, x + s.width - 3, foot), fill=0)
        scenery.append((foot, x, s))
    (dm.ROOT / "maps/dijkhaven_cover.json").write_text(json.dumps(deck_art.hangar_cover(), indent=2) + "\n")
    return bf.Area(deck_art.room(), walk, {f"deck_{k}_at": v for k, v in DECK_POINTS.items()}, scenery)


def stolen_escort():
    walk = escort_art.floor_mask()
    d = ImageDraw.Draw(walk)
    px, py = escort_art.PAD
    scenery = []
    for foot, s, x, solid in escort_art.props():
        d.rectangle((x + px + 2, foot + py - solid, x + px + s.width - 3, foot + py), fill=0)
        scenery.append((foot + py, x + px, s))
    return bf.Area(escort_art.room(), walk, {f"escort_{k}_at": (x + px, y + py) for k, (x, y) in ESCORT_POINTS.items()}, scenery)


def heemob_stage():
    return bf.Area(heemob_art.stage(), heemob_art.stage_floor(), {f"stage_{k}_at": v for k, v in STAGE_POINTS.items()},
                   heemob_art.stage_props())


if __name__ == "__main__":
    bf.build_map({"dijk": city, "inn": tavern, "wrap": packing_room, "brig": cruiser_brig, "deck": cruiser_deck,
                  "escort": stolen_escort, "stage": heemob_stage}, ASSETS, "dijkhaven")
