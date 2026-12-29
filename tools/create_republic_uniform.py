#!/usr/bin/python3
"""Writes assets/art/player_republic_uniform.png and its inventory icon: the player in a Republic
soldier's uniform, from the food chest of the stolen escort. The figure is the capped soldier with
gold shoulders (artichoke/objects/republic_soldier_6.png) with the player's own hair and blue eye."""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SOLDIER_HAIR, SOLDIER_EYE = (73, 54, 44, 255), (91, 57, 44, 255)
HAIR, EYE = (91, 57, 44, 255), (78, 131, 207, 255)
COLOURS = {"#": (49, 43, 55, 255), "n": (43, 63, 120, 255), "d": (30, 42, 82, 255), "g": (245, 195, 76, 255),
           "b": (169, 134, 79, 255), "t": (78, 111, 184, 255)}
# The cap above the folded jacket with its gold shoulders and buckle.
ICON = """
................
....########....
....#nnngnn#....
....#bbbbbb#....
...##########...
................
..####....####..
.#gggn####nggg#.
.#ggnnn##nnngg#.
.#nn#nnnnnn#nn#.
.###.#ngnn#.###.
.....#nnnn#.....
....#nngnnn#....
....#ddggdd#....
....#nnggnn#....
....########....
""".split()


def main():
    figure = Image.open(ROOT / "assets/art/artichoke/objects/republic_soldier_6.png").convert("RGBA")
    swap = {SOLDIER_HAIR: HAIR, SOLDIER_EYE: EYE}
    figure.putdata([swap.get(pixel, pixel) for pixel in figure.getdata()])
    figure.save(ROOT / "assets/art/player_republic_uniform.png")
    icon = Image.new("RGBA", (16, 16))
    for y, row in enumerate(ICON):
        for x, key in enumerate(row):
            if key in COLOURS:
                icon.putpixel((x, y), COLOURS[key])
    icon.save(ROOT / "assets/art/items/republic_uniform.png")


if __name__ == "__main__":
    main()
