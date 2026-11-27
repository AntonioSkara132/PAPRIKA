#!/usr/bin/python3
"""Game sprites for the MC confronting Gregorio and the KUD in the council room
(PhoenixConfrontation), from the concept sheet tools/create_phoenix_confrontation_concept.py
(picks of 2026-11-26). Each is a small picture the fighters' scripts show while an item is in use:

- council_chair.png: Gregorio's high-backed seat, red cushion and gold finials, 22 x 30;
- war_pipes.png: Malko's War Pipes, a red tartan bag with three drones, 14 x 14;
- caber.png: Malko's caber, a tree trunk lying on its side, 40 x 10 (it rolls along the floor);
- heavy_lance.png: Bojko's Heavy Lance planted upright in the floor, 8 x 34;
- heavy_ring.png: the heavy ground round the planted lance, a gold and grey ring, 96 x 48;
- hussar_wings.png: Bojko's Hussar Wings, two arcs of white feathers on a wooden frame, 24 x 26;
- bura_bottle.png: Stipki's Bottled Bura, a blue-grey bottle with a cork, 8 x 12;
- bura_gust.png: one streak of the mountain wind, 24 x 6;
- pinning_arrow.png: Stipki's Pinning Arrow standing in the floor, 6 x 14;
- cell_bars.png: the barred door shut across a cell under the arena, 24 x 22.

Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))

from create_otpornik_concept import INK, canvas
from create_phoenix_concept import WHITE, STEEL, GOLD

HERE = Path(__file__).resolve().parent.parent
OUT = HERE / "assets/art/phoenix"

WOOD = (120, 84, 48)
WOOD_D = (84, 58, 34)
WOOD_L = (190, 150, 100)
TARTAN = (150, 40, 44)
TARTAN_D = (100, 26, 30)
CUSHION = (196, 32, 46)
GLASS = (150, 190, 200)
IRON = (70, 70, 82)
IRON_L = (120, 120, 134)


def council_chair():
    """A tall chair seen from the front: the back rises above a seated man's head."""
    img, d = canvas(22, 30)
    d.rectangle((2, 0, 19, 20), fill=WOOD_D, outline=INK)                # the back
    d.rectangle((4, 2, 17, 18), fill=CUSHION, outline=INK)
    for x in (2, 17):
        d.rectangle((x, 0, x + 2, 2), fill=GOLD, outline=INK)            # finials
    d.point((10, 5), fill=GOLD)
    d.point((11, 5), fill=GOLD)
    d.rectangle((0, 18, 21, 23), fill=WOOD, outline=INK)                 # the seat and the arms
    d.rectangle((1, 19, 20, 21), fill=CUSHION)
    for x in (1, 18):
        d.rectangle((x, 23, x + 2, 29), fill=WOOD_D, outline=INK)        # legs
    return img


def war_pipes():
    img, d = canvas(14, 14)
    d.ellipse((1, 6, 10, 13), fill=TARTAN, outline=INK)
    d.line((3, 9, 8, 9), fill=TARTAN_D)
    d.line((5, 7, 5, 12), fill=TARTAN_D)
    for x, top in ((6, 0), (9, 1), (12, 2)):
        d.line((x, top, x - 2, 7), fill=WOOD_D, width=1)
        d.point((x, top), fill=GOLD)
    d.line((2, 12, 0, 13), fill=WOOD_D)
    return img


def caber():
    """A trunk on its side, bark lines along it, the cut end on the right."""
    img, d = canvas(40, 10)
    d.rectangle((0, 1, 35, 8), fill=WOOD, outline=INK)
    for x in range(3, 34, 6):
        d.line((x, 3, x + 3, 3), fill=WOOD_D)
        d.line((x + 2, 6, x + 5, 6), fill=WOOD_D)
    d.ellipse((32, 0, 39, 9), fill=WOOD_L, outline=INK)
    d.ellipse((34, 3, 37, 6), outline=WOOD)
    return img


def heavy_lance():
    """The lance standing in the floor, pennant near the head."""
    img, d = canvas(8, 34)
    d.line((4, 6, 4, 33), fill=WOOD_D, width=2)
    d.polygon([(2, 7), (6, 7), (4, 0)], fill=STEEL, outline=INK)
    d.rectangle((5, 9, 7, 13), fill=CUSHION)
    d.rectangle((2, 30, 6, 33), fill=IRON, outline=INK)                  # the iron foot in the floor
    return img


def heavy_ring():
    """The ring of heavy ground round the planted lance: a dashed gold edge over a grey haze."""
    img, d = canvas(96, 48)
    d.ellipse((0, 0, 95, 47), fill=(90, 90, 100, 70), outline=(200, 160, 60, 220))
    d.ellipse((12, 6, 83, 41), outline=(200, 160, 60, 120))
    return img


def hussar_wings():
    img, d = canvas(24, 26)
    for side in (-1, 1):
        cx = 12 + side * 2
        d.line((cx, 25, cx + side * 8, 2), fill=WOOD_D, width=1)          # the frame
        for k in range(6):
            y = 4 + k * 3
            x = cx + side * (8 - k)
            d.line((x, y, x + side * 3, y - 2), fill=WHITE, width=1)
    return img


def bura_bottle():
    img, d = canvas(8, 12)
    d.rectangle((1, 4, 6, 11), fill=GLASS, outline=INK)
    d.rectangle((2, 0, 5, 4), fill=WOOD, outline=INK)
    d.line((2, 7, 5, 7), fill=WHITE)
    d.line((3, 9, 5, 9), fill=WHITE)
    return img


def bura_gust():
    img, d = canvas(24, 6)
    d.line((0, 3, 17, 3), fill=(230, 240, 250, 200))
    d.arc((14, 0, 23, 6), 180, 90, fill=(230, 240, 250, 200))
    d.line((4, 1, 10, 1), fill=(230, 240, 250, 120))
    return img


def pinning_arrow():
    img, d = canvas(6, 14)
    d.line((3, 4, 3, 13), fill=WOOD_L)
    d.line((1, 0, 3, 4), fill=WHITE)
    d.line((5, 0, 3, 4), fill=WHITE)
    d.line((3, 0, 3, 3), fill=WHITE)
    return img


def cell_bars():
    """An iron door of bars in the doorway of a cell."""
    img, d = canvas(24, 22)
    d.rectangle((0, 0, 23, 21), outline=INK)
    d.rectangle((0, 0, 23, 2), fill=IRON, outline=INK)
    d.rectangle((0, 19, 23, 21), fill=IRON, outline=INK)
    for x in range(2, 23, 4):
        d.line((x, 2, x, 19), fill=IRON_L)
        d.line((x + 1, 2, x + 1, 19), fill=IRON)
    d.rectangle((17, 9, 20, 12), fill=GOLD, outline=INK)                 # the lock
    return img


SPRITES = {
    "council_chair.png": council_chair, "war_pipes.png": war_pipes, "caber.png": caber,
    "heavy_lance.png": heavy_lance, "heavy_ring.png": heavy_ring, "hussar_wings.png": hussar_wings,
    "bura_bottle.png": bura_bottle, "bura_gust.png": bura_gust, "pinning_arrow.png": pinning_arrow,
    "cell_bars.png": cell_bars,
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, make in SPRITES.items():
        img = make()
        img.save(OUT / name)
        print((OUT / name).relative_to(HERE), img.size)


if __name__ == "__main__":
    main()
